extends Node3D
## 独立 GLB 模块组成的暗黑地图；重复部件按材质实例化。

const ASSETS: String = "res://assets/styles/dark_epic/"
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _material_pack: RefCounted

func build(definition: LaneDefinition, material_test: bool = true) -> void:
	if material_test:
		_material_pack = preload("res://scripts/presentation/material_pack.gd").new()
	_rng.seed = 271828
	_lighting()
	_batch("background_ground", [Transform3D.IDENTITY])
	_build_road(definition, material_test)
	_batch("bridge", [Transform3D(Basis.IDENTITY, Vector3(definition.river_x, 0, 0))])
	WalkSurface.add_box(self, Vector3(definition.river_x, 0.06, 0.0), Vector3(5.6, 0.22, 9.6))
	_water(definition.river_x)
	for variant: int in range(2):
		var trees: Array[Transform3D] = []
		var rocks: Array[Transform3D] = []
		for side: float in [-1.0, 1.0]:
			for i: int in range(14):
				var x: float = -34.0 + float(i) * 5.0 + float(variant) * 2.2
				if absf(x - definition.river_x) < 3.9:
					continue
				var size: float = _rng.randf_range(0.8, 1.35)
				trees.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * size), Vector3(x, 0, side * _rng.randf_range(8.3, 11.0))))
				rocks.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3(_rng.randf_range(0.9, 1.9), _rng.randf_range(0.8, 1.4), 1.2)), Vector3(x, 0, side * _rng.randf_range(6.3, 7.6))))
		_batch("tree_%02d" % (variant + 1), trees)
		_batch("rock_%02d" % (variant + 1), rocks)
	for enemy: bool in [false, true]:
		var positions: Array[Vector2] = definition.tower_positions if enemy else definition.friendly_tower_positions
		for point: Vector2 in positions:
			_structure(point, not enemy, false)
		var point: Vector2 = definition.enemy_core_position if enemy else definition.core_position
		if not enemy or not definition.pve:
			_structure(point, not enemy, true)
	for enemy: bool in [false, true]:
		var banners: Array[Transform3D] = []
		for x: float in ([16.0, 26.0] if enemy else [-26.0, -16.0]):
			for z: float in [-5.9, 5.9]:
				banners.append(Transform3D(Basis.IDENTITY, Vector3(x, 0, z)))
		_batch("banner", banners, enemy)


func _structure(point: Vector2, friendly: bool, core: bool) -> void:
	var structure: FactionStructure = FactionStructure.new()
	structure.name = ("Friendly" if friendly else "Enemy") + ("Core" if core else "Tower")
	structure.friendly = friendly
	structure.core = core
	structure.dark = true
	structure.position = Vector3(point.x, 0, point.y)
	add_child(structure)


func _build_road(definition: LaneDefinition, material_test: bool) -> void:
	# 一条连续网格；河道两侧各一段，桥下不铺石路。
	var stone: Texture2D = load(ASSETS + "ground_tile_stone_albedo.png") as Texture2D
	var earth: Texture2D = load(ASSETS + "ground_tile_earth_albedo.png") as Texture2D
	var stone_normal: Texture2D
	var stone_arm: Texture2D
	var stone_tile_meters: float = 2.0
	if material_test and _material_pack != null:
		var test_stone: StandardMaterial3D = _material_pack.get_material("ground_tile/stone")
		if test_stone != null:
			stone = test_stone.albedo_texture
			stone_normal = test_stone.normal_texture
			stone_arm = test_stone.ao_texture
			stone_tile_meters = 1.0 / test_stone.uv1_scale.x
	var shader: Shader = load(ASSETS + "continuous_road.gdshader") as Shader
	for limits: Vector2 in [Vector2(definition.walk_bounds.position.x - 3.0, definition.river_x - 2.8), Vector2(definition.river_x + 2.8, definition.walk_bounds.end.x + 3.0)]:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("stone_texture", stone)
		material.set_shader_parameter("stone_normal_texture", stone_normal)
		material.set_shader_parameter("stone_arm_texture", stone_arm)
		material.set_shader_parameter("earth_texture", earth)
		material.set_shader_parameter("stone_tile_meters", stone_tile_meters)
		material.set_shader_parameter("use_stone_detail", stone_normal != null and stone_arm != null)
		var road: MeshInstance3D = MeshInstance3D.new()
		road.name = "ContinuousRoad%d" % (0 if limits.x < definition.river_x else 1)
		road.mesh = ContinuousRoad.mesh(limits.x, limits.y, 0.10)
		road.material_override = material
		add_child(road)
		WalkSurface.attach_mesh(road)

func _batch(asset_name: String, transforms: Array, enemy: bool = false) -> void:
	var scene: Node3D = (load(ASSETS + asset_name + ".glb") as PackedScene).instantiate() as Node3D
	var parts: Array[MeshInstance3D] = []
	_collect(scene, parts)
	for part: MeshInstance3D in parts:
		var local: Transform3D = part.transform
		var ancestor: Node = part.get_parent()
		while ancestor is Node3D:
			local = (ancestor as Node3D).transform * local
			ancestor = ancestor.get_parent()
		var mesh: ArrayMesh = ArrayMesh.new()
		for surface: int in range(part.mesh.get_surface_count()):
			var arrays: Array = part.mesh.surface_get_arrays(surface)
			if asset_name in ["ground_tile", "bridge"]:
				arrays = _flat_surface(part.mesh, surface)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var material: StandardMaterial3D = part.get_active_material(surface).duplicate() as StandardMaterial3D
			if _material_pack != null:
				material = _material_pack.resolve(asset_name, material)
			var faction_surface: bool = (asset_name in ["tower", "core"] and material.resource_name == "rune") or (asset_name == "banner" and material.resource_name == "cloth")
			if faction_surface:
				# 原旗布贴图已烘焙蓝灰色；去掉底色贴图，避免乘色污染统一阵营色。
				material.albedo_texture = null
				material.albedo_color = FactionColors.color_for(not enemy)
				if material.emission_enabled:
					material.emission = material.albedo_color
			mesh.surface_set_material(surface, material)
		var multi: MultiMesh = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = transforms.size()
		for i: int in range(transforms.size()):
			multi.set_instance_transform(i, transforms[i] * local)
		var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
		view.set_meta("asset_name", asset_name)
		view.multimesh = multi
		add_child(view)
	scene.free()

func _flat_surface(mesh: Mesh, surface: int) -> Array:
	# 原型 GLB 把顶面与侧面法线平均，导致平面投射在砖面上拉伸。
	# 两组对比均修复法线；顶点位置、轮廓和碰撞保持相同。
	var tool: SurfaceTool = SurfaceTool.new()
	tool.create_from(mesh, surface)
	tool.deindex()
	var arrays: Array = tool.commit_to_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = PackedVector3Array()
	normals.resize(vertices.size())
	for i: int in range(0, vertices.size(), 3):
		var normal: Vector3 = (vertices[i + 2] - vertices[i]).cross(vertices[i + 1] - vertices[i]).normalized()
		for corner: int in range(3):
			normals[i + corner] = normal
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	return arrays

func _collect(node: Node, parts: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		parts.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect(child, parts)

func _lighting() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("151f29")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("abbccc")
	environment.ambient_light_energy = 0.38
	world.environment = environment
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("d8e4f0")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	add_child(sun)

func _water(river_x: float) -> void:
	var water: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(5.5, 69)
	water.mesh = plane
	water.position = Vector3(river_x, -0.02, 0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://assets/styles/dark_epic/river.gdshader") as Shader
	water.material_override = material
	add_child(water)
	for x: float in [-2.7, 2.7]:
		for z: float in [-5.3, 5.3]:
			var light: OmniLight3D = OmniLight3D.new()
			light.position = Vector3(river_x + x, 1.55, z)
			light.light_color = Color("ffc37f")
			light.light_energy = 1.5
			light.omni_range = 3.0
			light.shadow_enabled = false
			add_child(light)
