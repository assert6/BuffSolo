class_name LobbyKnight
extends Node3D
## Lightweight articulated showcase model. Does not change the battle hero.

const IVORY: Color = Color("eee5c7")
const GOLD: Color = Color("d6a84b")
const TEAL: Color = Color("157f83")
const DARK: Color = Color("354a4a")

var body: Node3D
var head: Node3D
var sword_arm: Node3D
var shield_arm: Node3D
var cape: MeshInstance3D
var plume: Node3D
var eyes: Array[Node3D] = []
var phase: float = 0.0
var reaction_left: float = 0.0
var departing: bool = false
var departure_time: float = 0.0
var _cape_vertices: PackedVector3Array
var _materials: Dictionary = {}


func _ready() -> void:
	var base: CylinderMesh = CylinderMesh.new()
	base.top_radius = 0.92
	base.bottom_radius = 1.0
	base.height = 0.15
	base.radial_segments = 32
	_mesh(self, base, Vector3(0, -0.08, 0), Color("d7d6b7"))
	body = _pivot(self, Vector3.ZERO)
	body.rotation.y = -0.18
	# Boots, greaves and knee plates.
	for side: float in [-1.0, 1.0]:
		var x: float = side * 0.27
		_sphere(body, Vector3(x, 0.15, -0.09), Vector3(0.26, 0.16, 0.37), DARK)
		_sphere(body, Vector3(x, 0.43, 0.02), Vector3(0.22, 0.34, 0.23), IVORY)
		_sphere(body, Vector3(x, 0.68, -0.19), Vector3(0.23, 0.19, 0.10), GOLD)
		_sphere(body, Vector3(x, 0.83, 0.03), Vector3(0.22, 0.23, 0.21), DARK)
	_sphere(body, Vector3(0, 1.22, 0), Vector3(0.53, 0.52, 0.34), IVORY)
	_sphere(body, Vector3(0, 1.3, -0.27), Vector3(0.39, 0.30, 0.10), GOLD)
	_sphere(body, Vector3(0, 1.32, -0.33), Vector3(0.32, 0.24, 0.075), IVORY)
	_box(body, Vector3(0.91, 0.15, 0.62), Vector3(0, 0.99, 0), Color("71553d"))
	_box(body, Vector3(0.24, 0.21, 0.08), Vector3(0, 0.99, -0.35), GOLD)
	_box(body, Vector3(0.13, 0.11, 0.03), Vector3(0, 0.99, -0.4), DARK)
	for side: float in [-1.0, 1.0]:
		var skirt: MeshInstance3D = _box(body, Vector3(0.38, 0.33, 0.16), Vector3(side * 0.26, 0.81, -0.26), IVORY)
		skirt.rotation.z = side * -0.13
	_sphere(body, Vector3(0, 1.64, 0), Vector3(0.49, 0.19, 0.40), TEAL)
	# A large open helmet and expressive face, readable at lobby scale.
	head = _pivot(body, Vector3(0, 2.05, -0.01))
	_sphere(head, Vector3(0, 0.05, 0.04), Vector3(0.60, 0.58, 0.51), IVORY)
	_sphere(head, Vector3(0, -0.12, -0.34), Vector3(0.45, 0.39, 0.28), Color("f2c99b"))
	for side: float in [-1.0, 1.0]:
		var cheek: MeshInstance3D = _box(head, Vector3(0.17, 0.40, 0.28), Vector3(side * 0.48, -0.18, -0.29), IVORY)
		cheek.rotation.z = side * -0.13
		_sphere(head, Vector3(side * 0.58, -0.02, -0.02), Vector3(0.10, 0.16, 0.16), GOLD)
		var eye: MeshInstance3D = _sphere(head, Vector3(side * 0.18, -0.08, -0.607), Vector3(0.052, 0.092, 0.018), Color("242c30"))
		eyes.append(eye)
		var brow: MeshInstance3D = _box(head, Vector3(0.16, 0.045, 0.025), Vector3(side * 0.18, 0.047, -0.61), Color("554331"))
		brow.rotation.z = side * 0.3
		_sphere(head, Vector3(side * 0.31, -0.19, -0.565), Vector3(0.055, 0.025, 0.01), Color("df9d7e"))
	_rod(head, Vector3(-0.10, -0.27, -0.59), Vector3(0, -0.30, -0.59), 0.013, Color("7d4932"))
	_rod(head, Vector3(0, -0.30, -0.59), Vector3(0.10, -0.27, -0.59), 0.013, Color("7d4932"))
	for i: int in range(12):
		var a: float = lerpf(-1.10, 1.10, float(i) / 11.0)
		var b: float = lerpf(-1.10, 1.10, float(i + 1) / 11.0)
		_rod(head, Vector3(sin(a) * 0.57, 0.14, -cos(a) * 0.53), Vector3(sin(b) * 0.57, 0.14, -cos(b) * 0.53), 0.045, GOLD)
	for x: float in [-0.23, 0.0, 0.23]:
		var slit: MeshInstance3D = _box(head, Vector3(0.055, 0.17, 0.025), Vector3(x, 0.32, -0.445), DARK)
		slit.rotation.x = -0.4
	plume = _pivot(head, Vector3(0, 0.53, 0.02))
	_sphere(plume, Vector3(0, 0.09, 0.0), Vector3(0.16, 0.12, 0.27), GOLD)
	for i: int in range(5):
		var feather: MeshInstance3D = _sphere(plume, Vector3(-i * 0.075, 0.25 + sin(i * 0.5) * 0.09, 0.06 + i * 0.08), Vector3(0.15 - i * 0.012, 0.30 - i * 0.025, 0.16), TEAL.lightened(i * 0.045))
		feather.rotation.x = 0.3 + i * 0.20
		feather.rotation.z = -i * 0.12
	sword_arm = _arm(-1.0)
	shield_arm = _arm(1.0)
	_build_sword(sword_arm)
	_build_shield(shield_arm)
	_build_cape()
	pose()


func react() -> void:
	if not departing and reaction_left <= 0.0:
		reaction_left = 1.05


func advance(delta: float, ambient: bool) -> void:
	if ambient:
		phase += delta
		reaction_left = maxf(0.0, reaction_left - delta)
		if departing:
			departure_time += delta
	pose()


func pose() -> void:
	var breath: float = sin(phase * 2.0)
	var flourish: float = sin((1.05 - reaction_left) / 1.05 * PI) if reaction_left > 0.0 else 0.0
	var departure: float = smoothstep(0.0, 0.6, departure_time) if departing else 0.0
	body.position.y = breath * 0.023
	body.rotation.y = -0.32 + sin(phase * 0.55) * 0.045 - flourish * 0.16 - departure * 0.20
	head.rotation = Vector3(sin(phase * 0.8) * 0.025 - flourish * 0.08, sin(phase * 0.6) * 0.07, sin(phase) * 0.018)
	sword_arm.rotation.z = 0.12 - flourish * 0.9 - departure * 0.45
	sword_arm.rotation.x = -flourish * 0.2
	shield_arm.rotation.z = -0.12 + breath * 0.025
	plume.rotation.x = sin(phase * 2.2) * 0.09
	var blink: float = fmod(phase, 4.6)
	for eye: Node3D in eyes:
		eye.scale.y = 0.011 if blink > 4.36 and blink < 4.51 else 0.092
	(cape.material_override as ShaderMaterial).set_shader_parameter("phase", phase)


func _arm(side: float) -> Node3D:
	var pivot: Node3D = _pivot(body, Vector3(side * 0.55, 1.50, 0))
	_sphere(pivot, Vector3(side * 0.04, -0.01, 0), Vector3(0.31, 0.28, 0.31), GOLD)
	_sphere(pivot, Vector3(side * 0.05, 0.06, -0.02), Vector3(0.27, 0.23, 0.28), IVORY)
	_sphere(pivot, Vector3(0, -0.34, 0), Vector3(0.19, 0.27, 0.21), IVORY)
	_sphere(pivot, Vector3(0, -0.56, -0.03), Vector3(0.19, 0.16, 0.20), DARK)
	return pivot


func _build_sword(parent: Node3D) -> void:
	var sword: Node3D = _pivot(parent, Vector3(-0.04, -0.56, -0.16))
	sword.rotation.z = -0.36
	_rod(sword, Vector3(0, 0.14, 0), Vector3(0, -0.13, 0), 0.07, Color("75543a"))
	_box(sword, Vector3(0.50, 0.10, 0.12), Vector3(0, -0.17, 0), GOLD)
	var blade: PrismMesh = PrismMesh.new()
	blade.size = Vector3(0.26, 1.10, 0.08)
	var instance: MeshInstance3D = _mesh(sword, blade, Vector3(0, -0.75, 0), Color("e3ebed"))
	instance.rotation.z = PI
	_box(sword, Vector3(0.035, 0.75, 0.088), Vector3(0, -0.60, 0), Color("c0cdd0"))


func _build_shield(parent: Node3D) -> void:
	var shield: Node3D = _pivot(parent, Vector3(0.12, -0.38, -0.20))
	shield.rotation.y = -0.12
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.46
	mesh.bottom_radius = 0.46
	mesh.height = 0.11
	mesh.radial_segments = 6
	var border: MeshInstance3D = _mesh(shield, mesh, Vector3.ZERO, GOLD)
	border.rotation.x = PI / 2.0
	border.scale.z = 1.18
	var face: CylinderMesh = mesh.duplicate() as CylinderMesh
	face.top_radius = 0.38
	face.bottom_radius = 0.38
	var plate: MeshInstance3D = _mesh(shield, face, Vector3(0, 0, -0.08), Color("6f9170"))
	plate.rotation.x = PI / 2.0
	plate.scale.z = 1.18
	var emblem: PrismMesh = PrismMesh.new()
	emblem.size = Vector3(0.28, 0.37, 0.04)
	_mesh(shield, emblem, Vector3(0, 0.01, -0.15), GOLD)


func _build_cape() -> void:
	_cape_vertices = PackedVector3Array()
	for row: int in range(5):
		var y1: float = 1.62 - row * 0.23
		var y2: float = y1 - 0.23
		var w1: float = 0.36 + row * 0.08
		var w2: float = w1 + 0.08
		var z1: float = 0.30 + row * 0.07
		var z2: float = z1 + 0.07
		_cape_vertices.append_array(PackedVector3Array([Vector3(-w1, y1, z1), Vector3(w1, y1, z1), Vector3(-w2, y2, z2), Vector3(w1, y1, z1), Vector3(w2, y2, z2), Vector3(-w2, y2, z2)]))
	cape = MeshInstance3D.new()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://assets/shaders/lobby_cape.gdshader") as Shader
	cape.material_override = material
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex: Vector3 in _cape_vertices:
		surface.add_vertex(vertex)
	surface.generate_normals()
	cape.mesh = surface.commit()
	body.add_child(cape)


func _pivot(parent: Node, point: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	parent.add_child(pivot)
	pivot.position = point
	return pivot


func _sphere(parent: Node, point: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	var instance: MeshInstance3D = _mesh(parent, mesh, point, color)
	instance.scale = dimensions
	return instance


func _box(parent: Node, dimensions: Vector3, point: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = dimensions
	return _mesh(parent, mesh, point, color)


func _rod(parent: Node, start: Vector3, end: Vector3, radius: float, color: Color) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = start.distance_to(end)
	mesh.radial_segments = 8
	var instance: MeshInstance3D = _mesh(parent, mesh, (start + end) * 0.5, color)
	instance.quaternion = Quaternion(Vector3.UP, (end - start).normalized())


func _mesh(parent: Node, mesh: Mesh, point: Vector3, color: Color) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(color)
	parent.add_child(instance)
	instance.position = point
	return instance


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.72
		_materials[color] = material
	return _materials[color] as StandardMaterial3D
