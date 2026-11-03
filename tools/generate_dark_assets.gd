extends SceneTree
## 可重复生成的原创暗黑原型美术。GLB 保留角色关节层级，动画由 HeroView 驱动。
## 会覆盖 OUTPUT 中的同名生成资产；正式外部模型请使用独立路径。

const OUTPUT: String = "res://assets/styles/dark_epic/"
var materials: Dictionary = {}
var failed: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for spec: Array in [
		["stone", Color("383c3e"), 0.94, 0.0], ["edge", Color("525655"), 0.88, 0.0],
		["earth", Color("202724"), 1.0, 0.0], ["wood", Color("372b23"), 0.9, 0.0],
		["steel", Color("838d94"), 0.38, 0.75], ["iron", Color("30383d"), 0.65, 0.65],
		["bronze", Color("8c7551"), 0.52, 0.65], ["cloth", Color("243447"), 0.97, 0.0],
		["leather", Color("332c29"), 0.94, 0.0]]:
		materials[spec[0]] = _material(spec[0], spec[1], spec[2], spec[3])
	for spec: Array in [["rune", Color("65c3c3")], ["fire", Color("ffd08c")], ["black", Color("141c22")]]:
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.resource_name = spec[0]
		mat.albedo_color = spec[1]
		if spec[0] != "black":
			mat.emission_enabled = true
			mat.emission = spec[1]
			mat.emission_energy_multiplier = 0.2
		materials[spec[0]] = mat
	var tile: Node3D = Node3D.new()
	_box(tile, Vector3(1.94, 0.14, 1.92), Vector3(0, 0.01, 0), "stone", 0.06)
	# 浅表碎石与嵌入的裂纹，避免规则纯色棋盘。
	_beam(tile, Vector3(-0.93, 0.084, -0.35), Vector3(-0.3, 0.084, 0.15), 0.008, "earth")
	_beam(tile, Vector3(-0.3, 0.084, 0.15), Vector3(-0.02, 0.084, 0.96), 0.007, "earth")
	_export(tile, "ground_tile", true)
	var edge: Node3D = Node3D.new()
	_box(edge, Vector3(1.96, 0.3, 0.32), Vector3(0, 0.05, 0), "edge", 0.05)
	_export(edge, "ground_edge", true)
	var ground: Node3D = Node3D.new()
	_box(ground, Vector3(120, 0.5, 70), Vector3(0, -0.34, 0), "earth")
	_export(ground, "background_ground", true)
	_export(_bridge(), "bridge", true)
	_export(_tower(false), "tower", true)
	_export(_tower(true), "core", true)
	_export(_tree(0), "tree_01", true)
	_export(_tree(1), "tree_02", true)
	_export(_rock(7), "rock_01", true)
	_export(_rock(19), "rock_02", true)
	_export(_banner(), "banner", true)
	_export(_hero(), "warrior", false)
	quit(1 if failed else 0)

func _material(kind: String, base: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 817
	noise.frequency = 0.065
	var image: Image = Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y: int in range(256):
		for x: int in range(256):
			var value: float = noise.get_noise_2d(float(x), float(y))
			var grain: float = noise.get_noise_2d(float(x) * 5.0, float(y) * 5.0)
			if kind == "wood":
				value = noise.get_noise_2d(float(x) * 0.18, float(y) * 3.0)
			elif kind == "cloth":
				grain = (0.2 if (x + y) % 2 == 0 else -0.2)
			var factor: float = 0.92 + value * 0.38 + grain * 0.18
			image.set_pixel(x, y, Color(base.r * factor, base.g * factor, base.b * factor))
	image.generate_mipmaps()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.resource_name = kind
	mat.albedo_texture = ImageTexture.create_from_image(image)
	mat.roughness = roughness
	mat.metallic = metallic
	return mat

func _mesh(parent: Node3D, mesh: Mesh, point: Vector3, material: String) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = point
	node.material_override = materials[material]
	parent.add_child(node)
	return node

func _box(parent: Node3D, size: Vector3, point: Vector3, material: String, bevel: float = 0.0) -> MeshInstance3D:
	if bevel <= 0:
		var box: BoxMesh = BoxMesh.new()
		box.size = size
		return _mesh(parent, box, point, material)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: Vector3 = size * 0.5
	var cut: float = minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.8)
	var ring: Array[Vector2] = [Vector2(-half.x + cut, -half.z), Vector2(half.x - cut, -half.z), Vector2(half.x, -half.z + cut), Vector2(half.x, half.z - cut), Vector2(half.x - cut, half.z), Vector2(-half.x + cut, half.z), Vector2(-half.x, half.z - cut), Vector2(-half.x, -half.z + cut)]
	for i: int in range(8):
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i + 1) % 8]
		_tri(st, Vector3(0, half.y, 0), Vector3(a.x, half.y, a.y), Vector3(b.x, half.y, b.y))
		_tri(st, Vector3(0, -half.y, 0), Vector3(b.x, -half.y, b.y), Vector3(a.x, -half.y, a.y))
		_tri(st, Vector3(a.x, -half.y, a.y), Vector3(b.x, -half.y, b.y), Vector3(b.x, half.y, b.y))
		_tri(st, Vector3(a.x, -half.y, a.y), Vector3(b.x, half.y, b.y), Vector3(a.x, half.y, a.y))
	st.generate_normals()
	return _mesh(parent, st.commit(), point, material)

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for vertex: Vector3 in [a, b, c]:
		st.set_uv(Vector2(vertex.x + vertex.z, vertex.y + vertex.z))
		st.add_vertex(vertex)

func _cylinder(parent: Node3D, top: float, bottom: float, height: float, point: Vector3, material: String, segments: int = 12) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	return _mesh(parent, mesh, point, material)

func _sphere(parent: Node3D, radius: float, point: Vector3, scale_value: Vector3, material: String) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	mesh.radial_segments = 16
	mesh.rings = 8
	var node: MeshInstance3D = _mesh(parent, mesh, point, material)
	node.scale = scale_value
	return node

func _beam(parent: Node3D, start: Vector3, end: Vector3, radius: float, material: String) -> void:
	var node: MeshInstance3D = _cylinder(parent, radius * 0.7, radius, start.distance_to(end), (start + end) * 0.5, material, 7)
	node.quaternion = Quaternion(Vector3.UP, (end - start).normalized())

func _bridge() -> Node3D:
	var root: Node3D = Node3D.new()
	for i: int in range(15):
		_box(root, Vector3(0.35, 0.22, 9.6), Vector3(-2.62 + float(i) * 0.375, 0.06, 0), "wood", 0.025)
		for z: float in [-4.5, 4.5]:
			_cylinder(root, 0.036, 0.036, 0.025, Vector3(-2.62 + float(i) * 0.375, 0.185, z), "iron", 8)
	for z: float in [-5.3, 5.3]:
		_box(root, Vector3(5.8, 0.16, 0.18), Vector3(0, 1.03, z), "wood", 0.03)
		_box(root, Vector3(5.8, 0.11, 0.11), Vector3(0, 0.5, z), "iron", 0.02)
		for x: float in [-2.7, 0.0, 2.7]:
			_box(root, Vector3(0.27, 1.25, 0.27), Vector3(x, 0.5, z), "wood", 0.03)
			_box(root, Vector3(0.31, 0.13, 0.31), Vector3(x, 0.94, z), "iron", 0.02)
			if x != 0:
				_lantern(root, Vector3(x, 1.13, z))
	return root

func _lantern(parent: Node3D, point: Vector3) -> void:
	_box(parent, Vector3(0.31, 0.07, 0.31), point, "iron", 0.02)
	_box(parent, Vector3(0.18, 0.3, 0.18), point + Vector3.UP * 0.2, "fire")
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.13, 0.13]:
			_box(parent, Vector3(0.035, 0.36, 0.035), point + Vector3(x, 0.2, z), "iron")
	_cylinder(parent, 0.0, 0.23, 0.22, point + Vector3.UP * 0.47, "iron", 4)

func _tower(core: bool) -> Node3D:
	var root: Node3D = Node3D.new()
	var radius: float = 1.45 if core else 1.12
	_cylinder(root, radius, radius, 0.22, Vector3(0, 0.13, 0), "stone", 8)
	_cylinder(root, radius * 0.82, radius * 0.94, 0.2, Vector3(0, 0.34, 0), "edge", 8)
	_cylinder(root, 0.48, 0.68, 1.7, Vector3(0, 1.25, 0), "stone", 8)
	for y: float in [0.52, 1.15, 1.9]:
		_cylinder(root, 0.68, 0.71, 0.1, Vector3(0, y, 0), "edge", 8)
	for i: int in range(4):
		var angle: float = float(i) * PI * 0.5 + PI * 0.25
		var dir: Vector3 = Vector3(cos(angle), 0, sin(angle))
		_beam(root, dir * radius * 0.75 + Vector3.UP * 0.4, dir * 0.45 + Vector3.UP * 2.2, 0.16, "stone")
		_cylinder(root, 0.0, 0.16, 0.66, dir * 0.76 + Vector3.UP * 2.15, "bronze", 5)
		_box(root, Vector3(0.035, 0.38, 0.035), dir * 0.63 + Vector3.UP * 1.42, "rune")
	_cylinder(root, 0.8, 0.59, 0.21, Vector3(0, 2.08, 0), "bronze", 8)
	var crystal: MeshInstance3D = _cylinder(root, 0.0, 0.34, 0.95, Vector3(0, 2.7, 0), "rune", 5)
	crystal.rotation.z = 0.1
	_cylinder(root, 0.34, 0.0, 0.3, Vector3(0, 2.08, 0), "rune", 5)
	return root

func _tree(variant: int) -> Node3D:
	var root: Node3D = Node3D.new()
	var lean: float = 0.3 if variant == 0 else -0.5
	_beam(root, Vector3.ZERO, Vector3(lean, 1.5, 0.1), 0.26, "wood")
	_beam(root, Vector3(lean, 1.5, 0.1), Vector3(lean + 0.25, 3.5, 0), 0.15, "wood")
	for i: int in range(5):
		var angle: float = float(i) * 2.4 + float(variant)
		var start: Vector3 = Vector3(lean, 1.3 + float(i) * 0.28, 0)
		var end: Vector3 = start + Vector3(cos(angle), 0.6, sin(angle)) * 1.25
		_beam(root, start, end, 0.09, "wood")
		_beam(root, end, end + Vector3(0.2, 0.7, -0.1), 0.035, "wood")
		_beam(root, Vector3(0, 0.1, 0), Vector3(cos(angle), -0.03, sin(angle)) * 0.65, 0.1, "wood")
	return root

func _rock(seed_value: int) -> Node3D:
	var root: Node3D = Node3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.8
	sphere.height = 1.6
	sphere.radial_segments = 9
	sphere.rings = 5
	var arrays: Array = sphere.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 3.0
	for i: int in range(vertices.size()):
		var p: Vector3 = vertices[i]
		vertices[i] *= 1.0 + noise.get_noise_3dv(p) * 0.28
		vertices[i].y *= 0.75
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh(root, mesh, Vector3(0, 0.22, 0), "stone")
	return root

func _banner() -> Node3D:
	var root: Node3D = Node3D.new()
	_cylinder(root, 0.04, 0.06, 2.9, Vector3(0, 1.4, 0), "iron")
	_cylinder(root, 0, 0.12, 0.35, Vector3(0, 3.0, 0), "bronze", 4)
	_box(root, Vector3(0.82, 1.05, 0.035), Vector3(0.4, 2.1, 0), "cloth")
	_box(root, Vector3(0.04, 0.7, 0.05), Vector3(0.4, 2.1, -0.01), "bronze")
	_box(root, Vector3(0.34, 0.04, 0.05), Vector3(0.4, 2.2, -0.01), "bronze")
	return root

func _joint(parent: Node3D, name_value: String, point: Vector3) -> Node3D:
	var node: Node3D = Node3D.new()
	node.name = name_value
	node.position = point
	parent.add_child(node)
	return node

func _hero() -> Node3D:
	var root: Node3D = Node3D.new()
	var body: Node3D = _joint(root, "Rig", Vector3.ZERO)
	# 人体比例：胸甲、腰带与裙甲独立叠层，头盔缩小至成年战士比例。
	_sphere(body, 0.31, Vector3(0, 1.26, 0), Vector3(1, 1.28, 0.66), "steel")
	_box(body, Vector3(0.48, 0.07, 0.33), Vector3(0, 0.99, 0), "leather", 0.03)
	_box(body, Vector3(0.12, 0.08, 0.04), Vector3(0, 1.0, -0.18), "bronze", 0.02)
	for side: float in [-1.0, 1.0]:
		for i: int in range(3):
			var plate: MeshInstance3D = _box(body, Vector3(0.23, 0.12, 0.38), Vector3(side * 0.135, 0.94 - float(i) * 0.075, 0), "steel", 0.03)
			plate.rotation.z = side * 0.12
	_cylinder(body, 0.135, 0.18, 0.16, Vector3(0, 1.58, 0), "iron")
	_sphere(body, 0.21, Vector3(0, 1.79, -0.005), Vector3(0.88, 1.16, 1.0), "steel")
	_box(body, Vector3(0.31, 0.028, 0.065), Vector3(0, 1.82, -0.19), "black", 0.008)
	_box(body, Vector3(0.04, 0.21, 0.04), Vector3(0, 1.79, -0.215), "bronze", 0.01)
	for x: float in [-0.09, -0.045, 0.045, 0.09]:
		_box(body, Vector3(0.012, 0.055, 0.015), Vector3(x, 1.7, -0.19), "black")
	var cape: Node3D = _joint(body, "Cape", Vector3(0, 1.49, 0.16))
	for i: int in range(7):
		var strip: MeshInstance3D = _box(cape, Vector3(0.095, 1.12 - float(i % 3) * 0.04, 0.035), Vector3((float(i) - 3.0) * 0.081, -0.5, 0.11 + absf(float(i) - 3.0) * 0.018), "cloth")
		strip.rotation.x = -0.15
	for side: int in [-1, 1]:
		var leg: Node3D = _joint(body, "LeftLeg" if side == -1 else "RightLeg", Vector3(float(side) * 0.14, 0.86, 0))
		_sphere(leg, 0.13, Vector3(0, -0.2, 0), Vector3(0.85, 1.8, 0.95), "iron")
		_sphere(leg, 0.13, Vector3(0, -0.37, -0.035), Vector3(0.95, 0.8, 0.9), "steel")
		_cylinder(leg, 0.105, 0.085, 0.28, Vector3(0, -0.56, 0), "steel")
		_box(leg, Vector3(0.21, 0.14, 0.34), Vector3(0, -0.72, -0.06), "iron", 0.035)
		var arm: Node3D = _joint(body, "LeftArm" if side == -1 else "RightArm", Vector3(float(side) * 0.35, 1.48, 0))
		_sphere(arm, 0.19, Vector3(0, -0.02, 0), Vector3(1.05, 0.68, 1.0), "steel")
		_cylinder(arm, 0.1, 0.08, 0.3, Vector3(0, -0.22, 0), "iron")
		_cylinder(arm, 0.12, 0.08, 0.25, Vector3(0, -0.45, -0.015), "steel")
		_sphere(arm, 0.08, Vector3(0, -0.61, -0.015), Vector3.ONE, "leather")
		if side == -1:
			var shield: MeshInstance3D = _sphere(arm, 0.3, Vector3(-0.08, -0.35, -0.13), Vector3(0.95, 1.38, 0.2), "iron")
			shield.rotation.y = -0.18
			_box(arm, Vector3(0.035, 0.6, 0.035), Vector3(-0.08, -0.35, -0.2), "bronze", 0.01)
			_box(arm, Vector3(0.36, 0.035, 0.035), Vector3(-0.08, -0.27, -0.2), "bronze", 0.01)
		else:
			_box(arm, Vector3(0.045, 0.22, 0.045), Vector3(0, -0.59, -0.16), "leather")
			_box(arm, Vector3(0.26, 0.045, 0.075), Vector3(0, -0.48, -0.16), "bronze", 0.015)
			var sword: MeshInstance3D = _cylinder(arm, 0, 0.055, 0.83, Vector3(0, -0.03, -0.16), "steel", 4)
			sword.scale.z = 0.32
	return root

func _merge(source: Node3D) -> Node3D:
	var groups: Dictionary = {}
	_gather(source, Transform3D.IDENTITY, groups)
	var result: Node3D = Node3D.new()
	for mat: Material in groups:
		var surface: SurfaceTool = groups[mat]
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = surface.commit()
		node.material_override = mat
		result.add_child(node)
	return result

func _gather(node: Node3D, parent_transform: Transform3D, groups: Dictionary) -> void:
	var transform_value: Transform3D = parent_transform * node.transform
	if node is MeshInstance3D:
		var instance: MeshInstance3D = node as MeshInstance3D
		var mat: Material = instance.material_override
		if not groups.has(mat):
			var surface: SurfaceTool = SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[mat] = surface
		for surface_index: int in range(instance.mesh.get_surface_count()):
			groups[mat].append_from(instance.mesh, surface_index, transform_value)
	for child: Node in node.get_children():
		if child is Node3D:
			_gather(child, transform_value, groups)

func _export(original: Node3D, asset_name: String, merge: bool) -> void:
	var scene: Node3D = _merge(original) if merge else original
	scene.name = asset_name
	var document: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	var result: Error = document.append_from_scene(scene, state)
	if result == OK:
		result = document.write_to_filesystem(state, OUTPUT + asset_name + ".glb")
	if result != OK:
		failed = true
		push_error("暗黑模型导出失败：" + asset_name)
	else:
		print("已生成：", asset_name)
	if scene != original:
		scene.free()
	original.free()
