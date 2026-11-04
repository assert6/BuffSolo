class_name HeroView
extends Node3D
## 职业模型共享动作时序；所有跳跃、旋转和出手仅影响表现。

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
var profession_id: String = "warrior"
var _kaykit: KayKitCharacter
var _crimson: Node3D
var _ring: MeshInstance3D
var _combat_visual: String = ""
var _combat_stage: String = ""
var _combat_time: float = 0.0
var _combat_duration: float = 0.3
var _combat_direction: Vector2 = Vector2.RIGHT
var _facing_yaw: float = -PI / 2.0
var _hit_left: float = 0.0
var _dash_visual_offset: Vector3 = Vector3.ZERO
var dead: bool = false
var death_time: float = 0.0
var _death_base: Transform3D


func _ready() -> void:
	set_style(style_id)


func set_profession(value: String) -> void:
	if not KayKitCharacter.supports_character(value) or profession_id == value:
		return
	profession_id = value
	if is_node_ready():
		set_style(style_id)


func set_style(value: String) -> void:
	if value not in BuildConfig.VISUAL_STYLES:
		value = "fresh_adventure"
	cancel_combat()
	style_id = value
	if not is_inside_tree():
		return
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_cape = null
	_kaykit = null
	_crimson = null
	_ring = null
	if value == "dark_epic" and profession_id == "warrior":
		_build_dark()
	else:
		_build_fresh()
	_phase = 0.0
	_facing_yaw = atan2(-facing_direction.x, -facing_direction.y)
	_body.rotation.y = _facing_yaw
	if dead:
		_death_base = _body.transform
		_ring.hide()
		_apply_death()


func _build_dark() -> void:
	_body = Node3D.new()
	_body.name = "DarkWarriorPivot"
	add_child(_body)
	_crimson = load("res://scripts/presentation/crimson_character.gd").new()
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
	_kaykit.character_id = profession_id
	_kaykit.name = "KayKitKnight" if profession_id == "warrior" else "KayKit_" + profession_id
	_kaykit.rotation.y = PI
	_kaykit.scale = Vector3.ONE * 0.76
	_kaykit.position.y = 0.15
	_body.add_child(_kaykit)


func set_ring_surface_height(surface_height: float) -> void:
	if is_instance_valid(_ring):
		_ring.position.y = surface_height - position.y + 0.035


func _process(delta: float) -> void:
	if is_inside_tree() and get_tree().paused:
		return
	if dead:
		advance_death(delta)
		return
	if is_instance_valid(_crimson):
		_crimson.locomote(movement_speed, delta)
	elif is_instance_valid(_kaykit):
		_kaykit.locomote(movement_speed, delta)
	else:
		return
	_advance_combat(delta)


func play_combat(event: Dictionary) -> void:
	var kind: String = str(event.get("kind", ""))
	if kind == "death":
		set_alive(false)
		return
	if kind == "respawn":
		reset_pose()
		return
	if dead:
		return
	if kind == "action_cancel":
		cancel_combat()
		return
	if kind == "hit":
		_hit_left = 0.13
		return
	if kind not in ["attack_start", "attack", "cast"]:
		return
	var visual: String = str(event.get("visual", "sword" if kind.begins_with("attack") else ""))
	if visual == "projectile":
		visual = "bow_shot" if str(event.get("profession_id", profession_id)) == "archer" else "magic_shot"
	if visual not in ["sword", "whirlwind", "rage", "flying_kick", "magic_shot", "bow_shot"]:
		return
	_dash_visual_offset = Vector3.ZERO
	if visual == "flying_kick":
		var origin: Vector2 = event.get("start_position", event.get("origin", Vector2.ZERO))
		var endpoint: Vector2 = event.get("target_position", event.get("position", origin))
		if origin.is_finite() and endpoint.is_finite():
			_dash_visual_offset = Vector3(origin.x - endpoint.x, 0, origin.y - endpoint.y)
	_combat_visual = visual
	_combat_stage = "windup" if kind == "attack_start" else "active"
	_combat_time = 0.0
	var defaults: Dictionary = {"sword": 0.30, "whirlwind": 0.52, "rage": 0.45, "flying_kick": 0.38, "magic_shot": 0.28, "bow_shot": 0.24}
	_combat_duration = maxf(0.06, float(event.get("duration", defaults[visual])))
	var direction: Vector2 = event.get("direction", facing_direction)
	_combat_direction = direction.normalized() if direction.is_finite() and direction.length_squared() > 0.0001 else facing_direction

func set_alive(alive: bool) -> void:
	if alive == not dead:
		return
	if alive:
		reset_pose()
		return
	cancel_combat()
	dead = true
	death_time = 0.0
	movement_speed = 0.0
	_death_base = _body.transform
	_ring.hide()
	show()
	_apply_death()

func advance_death(delta: float) -> void:
	if not dead:
		return
	death_time = minf(DeathMotion.DURATION, death_time + maxf(0.0, delta))
	_apply_death()

func _apply_death() -> void:
	DeathMotion.apply(_body, _death_base, death_time)


func cancel_combat() -> void:
	_combat_visual = ""
	_combat_stage = ""
	_combat_time = 0.0
	_hit_left = 0.0
	_dash_visual_offset = Vector3.ZERO
	if is_instance_valid(_kaykit):
		_kaykit.clear_combat_pose()
	if is_instance_valid(_crimson):
		_crimson.clear_combat_pose()
	if is_instance_valid(_body):
		_body.position = Vector3.ZERO
		_body.rotation = Vector3(0, _facing_yaw, 0)


func _advance_combat(delta: float) -> void:
	var spin: float = 0.0
	var lift: float = 0.0
	var pitch: float = 0.0
	var dash_offset: Vector3 = Vector3.ZERO
	var direction: Vector2 = facing_direction
	if not _combat_visual.is_empty():
		_combat_time += maxf(0.0, delta)
		var phase: float = clampf(_combat_time / _combat_duration, 0.0, 1.0)
		if _combat_stage == "active" and phase >= 1.0:
			_combat_visual = ""
			_combat_stage = ""
		else:
			direction = _combat_direction
			var visual: String = _combat_visual
			var pose_phase: float = phase
			if _combat_stage == "windup" and visual in ["magic_shot", "bow_shot"]:
				visual += "_ready"
			elif _combat_stage == "windup":
				# The last part of the accepted windup crosses the blade into the
				# hit pose. The damage event continues from there into recovery.
				visual = "sword_ready" if phase <= 0.7 else "sword"
				pose_phase = phase / 0.7 if phase <= 0.7 else 0.45 * smoothstep(0.7, 1.0, phase)
			elif visual == "sword":
				pose_phase = lerpf(0.45, 1.0, phase)
			if is_instance_valid(_kaykit):
				_kaykit.apply_combat_pose(visual, pose_phase)
			if is_instance_valid(_crimson):
				_crimson.apply_combat_pose(visual, pose_phase)
			if _combat_stage == "active":
				match _combat_visual:
					"whirlwind": spin = TAU * smoothstep(0.0, 1.0, phase)
					"flying_kick":
						dash_offset = _dash_visual_offset * (1.0 - smoothstep(0.0, minf(0.18, _combat_duration), _combat_time))
						lift = sin(phase * PI) * 0.36
						pitch = -sin(phase * PI) * 0.13
					"rage": lift = -sin(phase * PI) * 0.06
	var yaw: float = atan2(-direction.x, -direction.y)
	_facing_yaw = lerp_angle(_facing_yaw, yaw, 1.0 - exp(-35.0 * maxf(0.0, delta)))
	_hit_left = maxf(0.0, _hit_left - delta)
	var recoil: float = sin((_hit_left / 0.13) * PI) * 0.10
	_body.position = dash_offset + Vector3(0, lift, 0)
	_body.rotation = Vector3(pitch, _facing_yaw + spin, recoil)


func reset_pose() -> void:
	dead = false
	death_time = 0.0
	show()
	if is_instance_valid(_body):
		_body.show()
	if is_instance_valid(_ring):
		_ring.show()
	cancel_combat()
	_phase = 0.0
	movement_speed = 0.0
	facing_direction = Vector2.RIGHT
	_facing_yaw = -PI / 2.0
	if is_instance_valid(_body):
		_body.position = Vector3.ZERO
		_body.rotation = Vector3(0, _facing_yaw, 0)
	if is_instance_valid(_crimson):
		_crimson.reset_pose()
	if is_instance_valid(_kaykit):
		_kaykit.reset_pose()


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
