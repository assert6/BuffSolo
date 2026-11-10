class_name PvpApp
extends Node
## Network-only battle view. No damage, XP or result is decided on this client.

const MouseSkillAim = preload("res://scripts/app/mouse_skill_aim.gd")

signal home_requested

@export var prototype_settings: PrototypeSettings
@export var lane_definition: LaneDefinition
@onready var world: Node3D = $World
@onready var map_view: LaneMap = $World/LaneMap
@onready var hero: HeroView = $World/Hero
@onready var ground_ray: RayCast3D = $World/GroundRay
@onready var camera_rig: Node3D = $World/CameraRig
@onready var camera: Camera3D = $World/CameraRig/Camera3D
@onready var hud: PvpHud = $HudLayer/PvpHud

var client: PvpClient
var profession_id: String = "warrior"
var selected_loadout: Dictionary = {}
var battle_view: BattleView
var opponent: HeroView
var opponent_bar: HeroHealthBar
var draft: PvpDraftPanel
var result_panel: PvpResultPanel
var movement: PrototypeMovement
var runtime_settings: PrototypeSettings
var state: Dictionary = {}
var _focused: bool = true
var _attack_held: bool = false
var _aim_slot: String = ""
var _aim_direction: Vector2 = Vector2.ZERO
var _aim_with_mouse: bool = false
var _send_left: float = 0.0
var _first_snapshot: bool = true
var _finished: bool = false
var _last_event: int = 0
var _own_id: int = 1
var _other_id: int = 2
var _side: float = 1.0
var _opponent_target: Vector2 = Vector2.ZERO
var _unit_targets: Dictionary = {}
var _render_offset: Vector2 = Vector2.ZERO
var _last_snapshot_ms: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	_own_id = client.player_id
	_other_id = 3 - _own_id
	_side = 1.0 if _own_id == 1 else -1.0
	_register_input()
	runtime_settings = prototype_settings.duplicate(true)
	lane_definition = lane_definition.duplicate(true)
	lane_definition.pve = false
	lane_definition.spawn = Vector2(-26 * _side, 0)
	movement = PrototypeMovement.new(runtime_settings, lane_definition)
	var visual_lane: LaneDefinition = lane_definition.duplicate(true)
	if _own_id == 2:
		visual_lane.core_position = Vector2(30, 0)
		visual_lane.enemy_core_position = Vector2(-30, 0)
		visual_lane.friendly_tower_positions = [Vector2(10, 0), Vector2(20, 0)]
		visual_lane.tower_positions = [Vector2(-10, 0), Vector2(-20, 0)]
	map_view.build(visual_lane, "fresh_adventure")
	hero.set_profession(profession_id)
	opponent = HeroView.new()
	opponent.name = "OpponentHero"
	opponent.style_id = "fresh_adventure"
	world.add_child(opponent)
	opponent.visible = false
	battle_view = BattleView.new()
	battle_view.visual_style = "fresh_adventure"
	battle_view.defer_vfx_warmup = true
	world.add_child(battle_view)
	hud.player_id = _own_id
	hud.room_code = client.room_code
	hud.setup(runtime_settings)
	hud.home_requested.connect(func() -> void: home_requested.emit())
	hud.attack_changed.connect(_on_attack)
	hud.skill_requested.connect(_cast)
	hud.skill_aimed.connect(_aim)
	opponent_bar = HeroHealthBar.new()
	hud.add_child(opponent_bar)
	opponent_bar._fill_texture.gradient.colors = PackedColorArray([Color("ffa18c"), Color("e66362"), Color("ae393e")])
	draft = PvpDraftPanel.new()
	hud.add_child(draft)
	draft.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draft.card_selected.connect(func(id: String, draft_id: int) -> void: client.choose_card(id, draft_id))
	result_panel = PvpResultPanel.new()
	hud.add_child(result_panel)
	result_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_panel.hide()
	result_panel.home_requested.connect(func() -> void: home_requested.emit())
	camera.fov = runtime_settings.camera_fov_degrees
	_camera_pose()
	client.snapshot_received.connect(_apply_snapshot)
	client.status_changed.connect(_status)
	get_node("/root/AudioManager").begin_battle()
	_status("matched", "")
	if not client.latest_state.is_empty():
		_apply_snapshot(client.latest_state, [])

func _physics_process(delta: float) -> void:
	if movement == null or state.is_empty() or _finished:
		return
	var axis: Vector2 = hud.joystick.axis
	if axis.length_squared() < 0.0001:
		axis = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var can_move: bool = _focused and client.connected and not _finished and float(state.get("hero_hp", 0.0)) > 0.0 and not bool(state.get("motion_locked", false)) and not hud._exit_dialog.visible
	if not can_move or Time.get_ticks_msec() - _last_snapshot_ms > 750:
		axis = Vector2.ZERO
	var direction: Vector2 = _world_direction(axis)
	runtime_settings.move_speed = float(state.get("move_speed", state.get("stats", {}).get("move_speed", 4.0)))
	if can_move:
		movement.step(direction, delta)
	else:
		movement.stop()
	_send_left -= delta
	if _send_left <= 0.0:
		_send_left = 1.0 / 30.0
		client.send_input(direction, _attack_held and can_move, not can_move or not _aim_slot.is_empty())

func _process(delta: float) -> void:
	if battle_view == null:
		return
	if not battle_view.vfx.is_prepared():
		battle_view.vfx.prepare_step()
	if state.is_empty():
		return
	_render_offset = _render_offset.lerp(Vector2.ZERO, 1.0 - exp(-18.0 * delta))
	var point: Vector2 = movement.position + _render_offset
	hero.position = Vector3(point.x, 0.0, point.y)
	hero.movement_speed = movement.velocity.length()
	_place_on_surface(hero)
	var previous: Vector2 = Vector2(opponent.position.x, opponent.position.z)
	var remote: Vector2 = previous.lerp(_opponent_target, 1.0 - exp(-18.0 * delta))
	opponent.position = Vector3(remote.x, 0.0, remote.y)
	opponent.movement_speed = previous.distance_to(remote) / maxf(delta, 0.001)
	_place_on_surface(opponent)
	for id in _unit_targets:
		if battle_view.bodies.has(id):
			var body: Node3D = battle_view.bodies[id]
			body.position = body.position.lerp(_unit_targets[id], 1.0 - exp(-20.0 * delta))
	var target: Vector3 = Vector3(clampf(point.x + 2.1 * _side, -27.0, 27.0), 0, point.y * 0.55)
	camera_rig.position = camera_rig.position.lerp(target, 1.0 - exp(-runtime_settings.camera_follow * delta))
	hud.hero_health_bar.follow_world_point(camera, hero.health_bar_anchor())
	opponent_bar.follow_world_point(camera, opponent.health_bar_anchor())
	if hero.dead:
		hud.hero_health_bar.hide()
	if opponent.dead or not opponent.visible:
		opponent_bar.hide()
	_update_aim()
	if client.connected and not _finished:
		hud.connection_label.text = "房间 %s  ·  %d ms" % [client.room_code, client.latency_ms]

func _apply_snapshot(next_state: Dictionary, events: Array) -> void:
	state = next_state
	_last_snapshot_ms = Time.get_ticks_msec()
	var authoritative: Vector2 = state.get("hero_position", movement.position)
	var previous_visible: Vector2 = movement.position + _render_offset
	var teleport: bool = _first_snapshot or movement.position.distance_to(authoritative) > 2.5 or float(state.get("hero_hp", 0.0)) <= 0.0 or bool(state.get("motion_locked", false))
	movement.position = authoritative
	movement.previous_position = authoritative
	_render_offset = Vector2.ZERO if teleport else (previous_visible - authoritative).limit_length(0.7)
	if teleport:
		movement.stop()
	if state.has("velocity"):
		movement.velocity = state.velocity
	hero.facing_direction = state.get("hero_facing", Vector2.RIGHT * _side)
	hero.set_alive(float(state.get("hero_hp", 0.0)) > 0.0)
	hero.sync_mobility(state)
	hud.update_battle(state)
	var options: Array = state.get("draft_options", [])
	draft.update_draft(options, int(state.get("draft_id", 0)), float(state.get("draft_remaining", 0.0)))
	for player: Dictionary in state.get("players", []):
		if int(player.id) != _other_id:
			continue
		opponent.set_profession(str(player.profession_id))
		opponent.set_alive(float(player.hp) > 0.0)
		opponent.facing_direction = player.get("facing", Vector2.LEFT * _side)
		opponent.sync_mobility({"hero_hp": player.hp, "hero_stealth_left": player.get("stealth_left", 0.0), "mobility_state": player.get("mobility_state", {}), "shadow_return": player.get("shadow_return", {})})
		_opponent_target = player.position
		opponent.visible = float(player.get("stealth_left", player.get("hero_stealth_left", 0.0))) <= 0.0
		if _first_snapshot or Vector2(opponent.position.x, opponent.position.z).distance_to(_opponent_target) > 3.0:
			opponent.position = Vector3(_opponent_target.x, 0, _opponent_target.y)
		opponent_bar.set_health(float(player.hp), float(player.max_hp))
		opponent_bar.set_level(int(player.level), str(player.profession_id))
		opponent_bar.set_shield(float(player.get("hero_shield", 0.0)), float(player.get("shield_max", 0.0)))
		if is_instance_valid(opponent._ring):
			(opponent._ring.material_override as StandardMaterial3D).albedo_color = Color("ed6b66")
	var view_state: Dictionary = state.duplicate(true)
	var old_positions: Dictionary = {}
	for id in battle_view.bodies:
		old_positions[id] = battle_view.bodies[id].position
	for unit: Dictionary in view_state.get("units", []):
		unit.team = 0 if int(unit.team) == _own_id - 1 else 1
	battle_view.sync(view_state)
	_unit_targets.clear()
	for id in battle_view.bodies:
		var body: Node3D = battle_view.bodies[id]
		_unit_targets[id] = body.position
		if old_positions.has(id) and Vector3(old_positions[id]).distance_to(body.position) < 3.0:
			body.position = old_positions[id]
	_sync_structures()
	for event: Dictionary in events:
		var event_id: int = int(event.get("event_id", 0))
		if event_id <= _last_event:
			continue
		_last_event = event_id
		var source: int = int(event.get("source_id", -1))
		var recipient: int = int(event.get("target_id", -1)) if str(event.get("kind", "")) in ["hit", "death", "respawn"] else source
		if recipient == _own_id:
			hero.play_combat(event)
		elif recipient == _other_id:
			opponent.play_combat(event)
		var visual_event: Dictionary = event.duplicate(true)
		if int(visual_event.get("source_id", -1)) == _own_id:
			visual_event.source_id = 0
		# Keep PvP projectile visuals alive after a death; snapshots own their lifetime.
		if int(visual_event.get("target_id", -1)) == _own_id and str(event.get("kind", "")) != "death":
			visual_event.target_id = 0
		visual_event.team = 0 if int(event.get("team", 0)) == _own_id - 1 else 1
		battle_view.handle_event(visual_event)
		get_node("/root/AudioManager").handle_battle_event(visual_event, authoritative)
	if _first_snapshot:
		_first_snapshot = false
		hero.position = Vector3(authoritative.x, 0, authoritative.y)
		camera_rig.position = Vector3(clampf(authoritative.x + 2.1 * _side, -27, 27), 0, authoritative.y * 0.55)
	if int(state.get("winner_id", 0)) != 0 and not _finished:
		_show_result()

func _sync_structures() -> void:
	lane_definition.friendly_tower_positions.clear()
	lane_definition.tower_positions.clear()
	battle_view.structures.clear()
	for unit: Dictionary in state.get("units", []):
		if unit.kind == "tower" and float(unit.hp) > 0.0:
			if int(unit.team) == 0:
				lane_definition.friendly_tower_positions.append(unit.position)
			else:
				lane_definition.tower_positions.append(unit.position)
		if unit.kind not in ["tower", "core"]:
			continue
		for structure: FactionStructure in map_view.find_children("*", "FactionStructure", true, false):
			if (unit.kind == "core") == structure.core and Vector2(structure.position.x, structure.position.z).is_equal_approx(unit.position):
				battle_view.structures[int(unit.id)] = structure
				structure.set_alive(float(unit.hp) > 0.0, not _first_snapshot)
				break

func _show_result() -> void:
	_finished = true
	_clear_input()
	draft.hide()
	var my_kills: int = 0
	var other_kills: int = 0
	for player: Dictionary in state.get("players", []):
		if int(player.id) == _own_id:
			my_kills = int(player.get("kills", 0))
		else:
			other_kills = int(player.get("kills", 0))
	var winner: int = int(state.winner_id)
	var outcome: String = "draw" if winner == -1 else ("victory" if winner == _own_id else "defeat")
	result_panel.show_result({"outcome": outcome, "my_kills": my_kills, "opponent_kills": other_kills, "elapsed": state.elapsed, "reason": state.result, "room_code": client.room_code, "profession_id": profession_id})
	get_node("/root/AudioManager").play_result(outcome == "victory")

func _status(status: String, message: String) -> void:
	if hud == null:
		return
	if status in ["reconnecting", "error"]:
		_clear_input()
		hud.set_combat_input_enabled(false)
		hud.connection_label.text = message
	elif status == "matched":
		hud.set_combat_input_enabled(_focused and not _finished)
		hud.connection_label.text = "房间 %s" % client.room_code

func _on_attack(held: bool) -> void:
	_attack_held = held and _focused and not _finished
	# Send the press edge immediately, including short taps between physics frames.
	client.send_input(_world_direction(hud.joystick.axis), _attack_held, not _focused or hud._exit_dialog.visible or not _aim_slot.is_empty())

func _aim(slot: String, direction: Vector2, active: bool) -> void:
	_aim_slot = slot if active else ""
	_aim_direction = direction
	_aim_with_mouse = active and hud.skill_input_uses_mouse

func _cast(slot: String, screen_direction: Vector2) -> void:
	if _focused and not _finished and client.connected and float(state.get("hero_hp", 0.0)) > 0.0 and not hud.is_modal_open():
		client.cast(slot, _screen_skill_direction(slot, screen_direction, hud.skill_input_uses_mouse))

func _screen_skill_direction(slot: String, screen_direction: Vector2, mouse_aim: bool = false) -> Vector2:
	if mouse_aim:
		var foot: Vector3 = Vector3(movement.position.x, 0.0, movement.position.y)
		return MouseSkillAim.direction(camera, foot, get_viewport().get_mouse_position(), state.get("skill_info", {}).get(slot, {}))
	return _world_direction(screen_direction)

func _update_aim() -> void:
	if _aim_slot.is_empty() or not state.get("skill_info", {}).has(_aim_slot):
		battle_view.aim_skill({}, false)
		return
	var info: Dictionary = state.skill_info[_aim_slot]
	var direction: Vector2 = _screen_skill_direction(_aim_slot, _aim_direction, _aim_with_mouse)
	if direction.is_zero_approx():
		direction = state.get("hero_facing", Vector2.RIGHT * _side)
	var origin: Vector2 = movement.position
	var distance: float = float(info.get("range", 3.0))
	var shape: String = str(info.get("shape", "circle"))
	if shape == "cone":
		distance = float(info.get("radius", distance))
	var endpoint: Vector2 = origin + direction.normalized() * distance * (direction.length() if shape == "ground" else 1.0)
	battle_view.aim_skill({"origin": origin, "endpoint": endpoint, "direction": direction.normalized(), "shape": shape, "range": distance, "length": distance, "radius": float(info.get("radius", 2.5)), "angle": float(info.get("angle", 70.0)), "valid": true}, true)

func _world_direction(axis: Vector2) -> Vector2:
	if axis.length_squared() < 0.0001:
		return Vector2.ZERO
	var foot: Vector3 = Vector3(movement.position.x, 0, movement.position.y)
	var screen_target: Vector2 = camera.unproject_position(foot) + axis.normalized()
	var origin: Vector3 = camera.project_ray_origin(screen_target)
	var ray: Vector3 = camera.project_ray_normal(screen_target)
	if ray.y >= -0.0001:
		return Vector2.ZERO
	var point: Vector3 = origin - ray * (origin.y / ray.y)
	return Vector2(point.x - foot.x, point.z - foot.z).normalized() * axis.limit_length().length()

func _camera_pose() -> void:
	var angle: float = deg_to_rad(runtime_settings.camera_azimuth_degrees) + (PI if _own_id == 2 else 0.0)
	var elevation: float = deg_to_rad(runtime_settings.camera_elevation_degrees)
	var distance: float = runtime_settings.camera_size / (2.0 * tan(deg_to_rad(camera.fov) * 0.5))
	camera.position = Vector3(-sin(angle) * distance * cos(elevation), sin(elevation) * distance, cos(angle) * distance * cos(elevation))
	camera.look_at(camera_rig.global_position, Vector3.UP)

func _place_on_surface(view: HeroView) -> void:
	ground_ray.position = Vector3(view.position.x, 3, view.position.z)
	ground_ray.force_raycast_update()
	if ground_ray.is_colliding():
		view.position.y = ground_ray.get_collision_point().y
	view.set_ring_surface_height(view.position.y)

func _clear_input() -> void:
	_attack_held = false
	_aim_slot = ""
	_aim_direction = Vector2.ZERO
	_aim_with_mouse = false
	if is_instance_valid(hud):
		hud.clear_combat_input()
		if is_instance_valid(hud.joystick):
			hud.joystick.cancel()
	client.send_input(Vector2.ZERO, false, true)
	if movement != null:
		movement.stop()
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)

func _notification(what: int) -> void:
	if what not in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		return
	_focused = what == NOTIFICATION_APPLICATION_FOCUS_IN
	if is_instance_valid(hud) and client != null:
		_clear_input()
		hud.set_combat_input_enabled(_focused and client.connected and not _finished)

func _register_input() -> void:
	var keys: Dictionary = {"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN]}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: int in keys[action]:
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)

func _exit_tree() -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.leave_battle()
