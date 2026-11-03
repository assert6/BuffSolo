class_name HeroView
extends Node3D
## 程序化占位战士；动画只表现移动，不改变逻辑位置。

var movement_speed: float = 0.0
var facing_direction: Vector2 = Vector2.RIGHT
var _body: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _phase: float = 0.0
var _cape: Node3D
var style_id: String = "fresh_adventure"


func _ready() -> void:
	_build_fresh()


func set_style(value: String) -> void:
	style_id = value
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_cape = null
	if value == "dark_epic":
		_build_dark()
	else:
		_build_fresh()
	_phase = 0.0
	_body.rotation.y = atan2(-facing_direction.x, -facing_direction.y)


func _build_dark() -> void:
	var model: Node3D = (load("res://assets/styles/dark_epic/warrior.glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	_body = model.find_child("Rig", true, false) as Node3D
	_left_leg = model.find_child("LeftLeg", true, false) as Node3D
	_right_leg = model.find_child("RightLeg", true, false) as Node3D
	_left_arm = model.find_child("LeftArm", true, false) as Node3D
	_right_arm = model.find_child("RightArm", true, false) as Node3D
	_cape = model.find_child("Cape", true, false) as Node3D
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.65
	ring.outer_radius = 0.68
	ring.rings = 40
	ring.ring_segments = 4
	_mesh(self, ring, Vector3(0, 0.17, 0), Color("73c4c3"), true)


func _build_fresh() -> void:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.67
	ring.outer_radius = 0.71
	ring.rings = 40
	ring.ring_segments = 5
	_mesh(self, ring, Vector3(0.0, 0.17, 0.0), Color("8bf5da"), true)
	var shadow: CylinderMesh = CylinderMesh.new()
	shadow.top_radius = 0.6
	shadow.bottom_radius = 0.6
	shadow.height = 0.013
	_mesh(self, shadow, Vector3(0.0, 0.145, 0.0), Color("405b54"))
	_body = Node3D.new()
	add_child(_body)
	_body.rotation.y = -PI / 2.0
	var torso: CapsuleMesh = CapsuleMesh.new()
	torso.radius = 0.32
	torso.height = 0.92
	torso.radial_segments = 8
	torso.rings = 3
	_mesh(_body, torso, Vector3(0.0, 1.02, 0.0), Color("438c92"))
	_box(_body, Vector3(0.42, 0.47, 0.11), Vector3(0.0, 1.11, -0.28), Color("b6d4cc"))
	_box(_body, Vector3(0.58, 0.1, 0.48), Vector3(0.0, 0.8, 0.0), Color("263e47"))
	var helmet: SphereMesh = SphereMesh.new()
	helmet.radius = 0.29
	helmet.height = 0.57
	helmet.radial_segments = 10
	helmet.rings = 5
	_mesh(_body, helmet, Vector3(0.0, 1.62, -0.015), Color("d0ded0"))
	_box(_body, Vector3(0.38, 0.12, 0.09), Vector3(0.0, 1.62, -0.265), Color("233c43"))
	_box(_body, Vector3(0.25, 0.035, 0.025), Vector3(0.0, 1.63, -0.32), Color("9bf4dc"), true)
	_box(_body, Vector3(0.1, 0.31, 0.39), Vector3(0.0, 1.92, 0.025), Color("48b1ae"))
	var cape: MeshInstance3D = _box(_body, Vector3(0.53, 0.78, 0.07), Vector3(0.0, 0.98, 0.3), Color("234f62"))
	cape.rotation.x = -0.12
	_left_leg = _limb(Vector3(-0.19, 0.73, 0.0), true)
	_right_leg = _limb(Vector3(0.19, 0.73, 0.0), true)
	_left_arm = _limb(Vector3(-0.43, 1.31, 0.0), false)
	_right_arm = _limb(Vector3(0.43, 1.31, 0.0), false)
	_box(_left_arm, Vector3(0.12, 0.46, 0.42), Vector3(-0.1, -0.23, -0.02), Color("b4cfc0"))
	var blade: MeshInstance3D = _box(_right_arm, Vector3(0.09, 0.78, 0.08), Vector3(0.04, -0.13, -0.36), Color("e3ece1"))
	blade.rotation.x = -0.35
	_box(_right_arm, Vector3(0.32, 0.075, 0.14), Vector3(0.04, -0.48, -0.24), Color("d5ba78"))
	# 朝向标记。
	var triangle: ImmediateMesh = ImmediateMesh.new()
	triangle.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	triangle.surface_add_vertex(Vector3(-0.16, 0.18, -0.91))
	triangle.surface_add_vertex(Vector3(0.0, 0.18, -1.13))
	triangle.surface_add_vertex(Vector3(0.16, 0.18, -0.91))
	triangle.surface_end()
	_mesh(_body, triangle, Vector3.ZERO, Color("a9f4dc"), true)


func _process(delta: float) -> void:
	var amount: float = clampf(movement_speed / 5.0, 0.0, 1.5)
	_phase += delta * 10.0 * maxf(0.3, amount)
	var stride: float = sin(_phase) * 0.53 * minf(amount, 1.0)
	_left_leg.rotation.x = stride
	_right_leg.rotation.x = -stride
	_left_arm.rotation.x = -stride * 0.5
	_right_arm.rotation.x = stride * 0.5
	_body.position.y = absf(sin(_phase)) * 0.045 * minf(amount, 1.0)
	if is_instance_valid(_cape):
		_cape.rotation.x = -0.08 - absf(stride) * 0.2
		_cape.rotation.z = sin(_phase) * 0.035 * minf(amount, 1.0)
	var yaw: float = atan2(-facing_direction.x, -facing_direction.y)
	_body.rotation.y = lerp_angle(_body.rotation.y, yaw, 1.0 - exp(-35.0 * delta))


func reset_pose() -> void:
	_phase = 0.0
	movement_speed = 0.0
	facing_direction = Vector2.RIGHT
	if is_instance_valid(_body):
		_body.rotation.y = -PI / 2.0


func _limb(point: Vector3, leg: bool) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.position = point
	_body.add_child(pivot)
	var dimensions: Vector3 = Vector3(0.22, 0.5, 0.25) if leg else Vector3(0.24, 0.44, 0.27)
	_box(pivot, dimensions, Vector3(0.0, -0.22, 0.0), Color("385963") if leg else Color("b3c8bc"))
	if leg:
		_box(pivot, Vector3(0.26, 0.2, 0.4), Vector3(0.0, -0.46, -0.07), Color("243c45"))
	return pivot


func _box(parent: Node3D, dimensions: Vector3, point: Vector3, color: Color, unshaded: bool = false) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = dimensions
	return _mesh(parent, mesh, point, color, unshaded)


func _mesh(parent: Node3D, mesh: Mesh, point: Vector3, color: Color, unshaded: bool = false) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = point
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.material_override = material
	parent.add_child(instance)
	return instance
