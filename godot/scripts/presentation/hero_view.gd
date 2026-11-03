class_name HeroView
extends Node3D
## 清新风使用 KayKit 骨骼角色；动画只表现移动，不改变逻辑位置。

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
var _kaykit: KayKitCharacter
var _crimson: CrimsonCharacter
var _ring: MeshInstance3D


func _ready() -> void:
	_build_fresh()


func set_style(value: String) -> void:
	style_id = value
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_cape = null
	_kaykit = null
	_crimson = null
	_ring = null
	if value == "dark_epic":
		_build_dark()
	else:
		_build_fresh()
	_phase = 0.0
	_body.rotation.y = atan2(-facing_direction.x, -facing_direction.y)


func _build_dark() -> void:
	_body = Node3D.new()
	_body.name = "DarkWarriorPivot"
	add_child(_body)
	_crimson = CrimsonCharacter.new()
	_crimson.name = "CrimsonKnight"
	_crimson.rotation.y = PI
	_crimson.position.y = 0.15
	_body.add_child(_crimson)
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.65
	ring.outer_radius = 0.68
	ring.rings = 40
	ring.ring_segments = 4
	_ring = _mesh(self, ring, Vector3(0, 0.035, 0), HeroHealthBar.HEALTH_COLOR, true)


func _build_fresh() -> void:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.67
	ring.outer_radius = 0.71
	ring.rings = 40
	ring.ring_segments = 5
	_ring = _mesh(self, ring, Vector3(0.0, 0.035, 0.0), HeroHealthBar.HEALTH_COLOR, true)
	_body = Node3D.new()
	add_child(_body)
	_kaykit = KayKitCharacter.new()
	_kaykit.name = "KayKitKnight"
	_kaykit.rotation.y = PI
	_kaykit.scale = Vector3.ONE * 0.76
	_kaykit.position.y = 0.15
	_body.add_child(_kaykit)


func set_ring_surface_height(surface_height: float) -> void:
	if is_instance_valid(_ring):
		_ring.position.y = surface_height - position.y + 0.035


func _process(delta: float) -> void:
	if is_instance_valid(_crimson):
		_crimson.locomote(movement_speed, delta)
		var yaw: float = atan2(-facing_direction.x, -facing_direction.y)
		_body.rotation.y = lerp_angle(_body.rotation.y, yaw, 1.0 - exp(-35.0 * delta))
		return
	if is_instance_valid(_kaykit):
		_kaykit.locomote(movement_speed, delta)
		var yaw: float = atan2(-facing_direction.x, -facing_direction.y)
		_body.rotation.y = lerp_angle(_body.rotation.y, yaw, 1.0 - exp(-35.0 * delta))
		return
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
	if is_instance_valid(_crimson):
		_crimson.reset_pose()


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
