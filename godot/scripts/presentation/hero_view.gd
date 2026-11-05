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
var _leap_state: Dictionary = {}
var _stealthed: bool = false
var _stealth_materials: Array[Dictionary] = []
var _motion_ghosts: Array[Dictionary] = []
var _return_ghost: Node3D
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
	_clear_mobility_visuals()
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


func health_bar_anchor() -> Vector3:
	# The animated head can lean away from the character's ground pivot.
	if is_instance_valid(_kaykit) and is_instance_valid(_kaykit.skeleton):
		var head: int = _kaykit.skeleton.find_bone("head")
		if head >= 0:
			return _kaykit.skeleton.to_global(_kaykit.skeleton.get_bone_global_pose(head).origin) + Vector3.UP * 0.95
	return global_position + Vector3.UP * 2.2


func set_ring_surface_height(surface_height: float) -> void:
	if is_instance_valid(_ring):
		_ring.position.y = surface_height - position.y + 0.035


func _process(delta: float) -> void:
	if is_inside_tree() and get_tree().paused:
		return
	if dead:
		advance_death(delta)
		return
	_advance_motion_ghosts(delta)
	if is_instance_valid(_crimson):
		_crimson.locomote(movement_speed, delta)
	elif is_instance_valid(_kaykit):
		_kaykit.locomote(movement_speed, delta)
	else:
		return
	_advance_combat(delta)


func sync_mobility(state: Dictionary) -> void:
	var alive: bool = float(state.get("hero_hp", 1.0)) > 0.0
	_set_stealthed(alive and float(state.get("hero_stealth_left", 0.0)) > 0.0)
	_leap_state = state.get("mobility_state", {}).duplicate() if alive else {}
	var shadow: Dictionary = state.get("shadow_return", {}) if alive else {}
	if shadow.is_empty():
		_remove_motion_ghost(_return_ghost)
		_return_ghost = null
	elif not is_instance_valid(_return_ghost):
		_return_ghost = _motion_ghost(shadow.position, Color(0.61, 0.78, 1.0, 0.3))
	if is_instance_valid(_return_ghost):
		_set_ghost_opacity(_return_ghost, minf(1.0, float(shadow.get("remaining", 0.0)) * 3.0))
	if is_instance_valid(_body) and not dead:
		_advance_combat(0.0)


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
	if kind == "mobility_start" and str(event.get("visual", "")) == "leap_strike":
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
	if visual in ["fireball", "chain_lightning", "plague"]:
		visual = "spell_cast"
	if visual in ["shield", "empower", "regeneration", "rapid_strikes", "bloodlust"]:
		visual = "rage"
	if visual in ["flash", "shadow_step", "shadow_veil"]:
		if visual != "shadow_step" or bool(event.get("secondary", false)):
			var origin: Vector2 = event.get("origin", event.get("start_position", Vector2(global_position.x, global_position.z)))
			var tint: Color = Color(0.73, 0.91, 1.0, 0.26) if visual == "flash" else Color(0.66, 0.56, 0.91, 0.3)
			var ghost: Node3D = _motion_ghost(origin, tint)
			if is_instance_valid(ghost):
				while _motion_ghosts.size() >= 6:
					_remove_motion_ghost(_motion_ghosts.pop_front().node)
				_motion_ghosts.append({"node": ghost, "remaining": 0.24, "duration": 0.24})
		visual = "blink"
	elif visual == "leap_strike":
		visual = "leap_land"
	if visual not in ["sword", "whirlwind", "rage", "flying_kick", "magic_shot", "bow_shot", "blink", "leap_land", "spell_cast", "earth_slash"]:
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
	var defaults: Dictionary = {"sword": 0.30, "whirlwind": 0.52, "rage": 0.45, "flying_kick": 0.38, "magic_shot": 0.28, "bow_shot": 0.24, "blink": 0.18, "leap_land": 0.2, "spell_cast": 0.32, "earth_slash": 0.42}
	_combat_duration = maxf(0.06, float(event.get("duration", defaults[visual])))
	var direction: Vector2 = event.get("direction", facing_direction)
	_combat_direction = direction.normalized() if direction.is_finite() and direction.length_squared() > 0.0001 else facing_direction

func set_alive(alive: bool) -> void:
	if alive == not dead:
		return
	if alive:
		reset_pose()
		return
	_clear_mobility_visuals()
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
			if _combat_stage == "windup" and visual in ["magic_shot", "bow_shot", "spell_cast", "earth_slash"]:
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
					"blink": lift = -sin(phase * PI) * 0.04
					"leap_land": lift = -sin(phase * PI) * 0.12
					"earth_slash":
						lift = -sin(phase * PI) * 0.1
						pitch = sin(phase * PI) * 0.14
	if not _leap_state.is_empty() and str(_leap_state.get("id", "")) == "leap_strike":
		var progress: float = clampf(float(_leap_state.get("progress", 0.0)), 0.0, 1.0)
		var travel: Vector2 = Vector2(_leap_state.target) - Vector2(_leap_state.origin)
		if travel.length_squared() > 0.0001:
			direction = travel.normalized()
		lift = sin(progress * PI) * 0.9
		pitch = -sin(progress * PI) * 0.16
		dash_offset = Vector3.ZERO
		if is_instance_valid(_kaykit):
			_kaykit.apply_combat_pose("leap_strike", progress)
	var yaw: float = atan2(-direction.x, -direction.y)
	_facing_yaw = lerp_angle(_facing_yaw, yaw, 1.0 - exp(-35.0 * maxf(0.0, delta)))
	_hit_left = maxf(0.0, _hit_left - delta)
	var recoil: float = sin((_hit_left / 0.13) * PI) * 0.10
	_body.position = dash_offset + Vector3(0, lift, 0)
	_body.rotation = Vector3(pitch, _facing_yaw + spin, recoil)


func reset_pose() -> void:
	_clear_mobility_visuals()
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


func _set_stealthed(active: bool) -> void:
	if active == _stealthed:
		return
	_stealthed = active
	if not active:
		for saved: Dictionary in _stealth_materials:
			if is_instance_valid(saved.mesh):
				if int(saved.surface) < 0:
					saved.mesh.material_override = saved.original
				else:
					saved.mesh.set_surface_override_material(int(saved.surface), saved.original)
		_stealth_materials.clear()
		return
	if not is_instance_valid(_body):
		return
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_override is BaseMaterial3D:
			var material: BaseMaterial3D = mesh.material_override.duplicate() as BaseMaterial3D
			_stealth_materials.append({"mesh": mesh, "surface": -1, "original": mesh.material_override})
			_make_translucent(material, 0.3)
			mesh.material_override = material
			continue
		for surface: int in range(mesh.mesh.get_surface_count()):
			var source: BaseMaterial3D = mesh.get_active_material(surface) as BaseMaterial3D
			if source == null:
				continue
			var material: BaseMaterial3D = source.duplicate() as BaseMaterial3D
			_stealth_materials.append({"mesh": mesh, "surface": surface, "original": mesh.get_surface_override_material(surface)})
			_make_translucent(material, 0.3)
			mesh.set_surface_override_material(surface, material)


func _make_translucent(material: BaseMaterial3D, alpha: float) -> void:
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var color: Color = material.albedo_color
	color.a *= alpha
	material.albedo_color = color


func _motion_ghost(point: Vector2, color: Color) -> Node3D:
	if not is_instance_valid(_kaykit) or not is_instance_valid(_kaykit.model) or not is_instance_valid(get_parent()):
		return null
	var ghost: Node3D = _kaykit.model.duplicate(0) as Node3D
	ghost.name = "MotionAfterimage"
	ghost.process_mode = Node.PROCESS_MODE_DISABLED
	get_parent().add_child(ghost)
	for animation: AnimationPlayer in ghost.find_children("*", "AnimationPlayer", true, false):
		animation.stop()
	# Stopping a cloned player can reset its sampled transforms; freeze the
	# source's actual pose after stopping so the afterimage keeps its facing.
	ghost.global_transform = _kaykit.model.global_transform
	ghost.global_position += Vector3(point.x - global_position.x, 0.0, point.y - global_position.z)
	var skeleton: Skeleton3D = ghost.get_node_or_null(_kaykit.model.get_path_to(_kaykit.skeleton)) as Skeleton3D
	if skeleton != null:
		for bone: int in range(mini(skeleton.get_bone_count(), _kaykit.skeleton.get_bone_count())):
			skeleton.set_bone_pose(bone, _kaykit.skeleton.get_bone_pose(bone))
	var materials: Array[Dictionary] = []
	for mesh: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface: int in range(mesh.mesh.get_surface_count()):
			var source: BaseMaterial3D = mesh.get_active_material(surface) as BaseMaterial3D
			if source == null:
				continue
			var material: BaseMaterial3D = source.duplicate() as BaseMaterial3D
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color = color
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.set_surface_override_material(surface, material)
			materials.append({"material": material, "alpha": color.a})
	ghost.set_meta("ghost_materials", materials)
	return ghost


func _set_ghost_opacity(ghost: Node3D, opacity: float) -> void:
	for saved: Dictionary in ghost.get_meta("ghost_materials", []):
		var material: BaseMaterial3D = saved.material
		var color: Color = material.albedo_color
		color.a = float(saved.alpha) * opacity
		material.albedo_color = color


func _advance_motion_ghosts(delta: float) -> void:
	for index: int in range(_motion_ghosts.size() - 1, -1, -1):
		var ghost: Dictionary = _motion_ghosts[index]
		ghost.remaining = float(ghost.remaining) - delta
		if float(ghost.remaining) <= 0.0:
			_remove_motion_ghost(ghost.node)
			_motion_ghosts.remove_at(index)
		else:
			_set_ghost_opacity(ghost.node, float(ghost.remaining) / float(ghost.duration))


func _remove_motion_ghost(ghost: Node3D) -> void:
	if is_instance_valid(ghost):
		if ghost.get_parent() != null:
			ghost.get_parent().remove_child(ghost)
		ghost.queue_free()


func _clear_mobility_visuals() -> void:
	_set_stealthed(false)
	_leap_state.clear()
	_remove_motion_ghost(_return_ghost)
	_return_ghost = null
	for ghost: Dictionary in _motion_ghosts:
		_remove_motion_ghost(ghost.node)
	_motion_ghosts.clear()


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
