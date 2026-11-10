extends SceneTree
## Real keyboard/pointer events through production PvP/PvE scenes; no network.

class RecordingClient extends PvpClient:
	var sent: Array[Dictionary] = []
	func _send(message: Dictionary) -> void:
		sent.append(message.duplicate(true))

class ObservedView extends BattleView:
	var preview: Dictionary = {}
	var aiming: bool = false
	func aim_skill(value: Dictionary, active: bool) -> void:
		preview = value.duplicate(true)
		aiming = active
		super.aim_skill(value, active)

var checks: int = 0
var failures: int = 0
var app: PvpApp
var client: RecordingClient
var view: ObservedView

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	for player_id: int in [1, 2]:
		await _make_pvp(player_id)
		_test_pointer_tracking(player_id)
		_test_shapes_and_distance(player_id)
		_test_button_input_and_cancellation(player_id)
		app._clear_input()
		app.queue_free()
		client.queue_free()
		await process_frame
	await _test_pve_casts()
	await create_timer(0.3).timeout
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.1).timeout
	print("Mouse skill aim: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _make_pvp(player_id: int) -> void:
	var loadout: Dictionary = {"damage": "fireball", "buff": "shield", "mobility": "flash"}
	var profiles: Array[Dictionary] = [{"loadout": loadout}, {"loadout": loadout}]
	var battle: PvpBattle = PvpBattle.new(profiles)
	battle.players[player_id - 1].position = Vector2.ZERO
	battle.players[player_id - 1].facing = Vector2.RIGHT
	client = RecordingClient.new()
	client.player_id = player_id
	client.room_code = "1234"
	client.connected = true
	client.in_match = true
	client.latest_state = battle.snapshot(player_id)
	root.add_child(client)
	app = load("res://scenes/app/pvp.tscn").instantiate() as PvpApp
	app.client = client
	app.selected_loadout = loadout
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.hero.set_process(false)
	app.opponent.set_process(false)
	app.battle_view.queue_free()
	view = ObservedView.new()
	view.visual_style = "fresh_adventure"
	view.defer_vfx_warmup = true
	app.world.add_child(view)
	app.battle_view = view
	view.set_process(false)
	view.vfx.set_process(false)
	await process_frame
	app._focused = true
	app.hud.set_combat_input_enabled(true)
	client.sent.clear()

func _test_pointer_tracking(player_id: int) -> void:
	var label: String = "PvP player %d: " % player_id
	var first: Vector2 = Vector2(-3, 1)
	_pointer_world(app.camera, first)
	_key(KEY_1, true)
	app._update_aim()
	_check(view.aiming and _near_direction(view.preview.get("direction", Vector2.ZERO), first), label + "keyboard preview points at the mouse instead of hero facing")
	var latest: Vector2 = Vector2(2, -2)
	_pointer_world(app.camera, latest)
	app._update_aim()
	_check(_near_direction(view.preview.get("direction", Vector2.ZERO), latest), label + "held-key preview follows cursor changes")
	app.movement.position = Vector2(0.6, 0.2)
	app.camera_rig.position += Vector3(0.7, 0, -0.2)
	_pointer_world(app.camera, latest)
	app._update_aim()
	var expected: Vector2 = latest - app.movement.position
	_check(_near_direction(view.preview.get("direction", Vector2.ZERO), expected), label + "camera and hero movement recompute the world-space aim")
	_key(KEY_1, false)
	_check(_casts().size() == 1 and _near_direction(_last_cast_direction(), expected), label + "key release sends the current mouse direction over the real client command path")
	_check(not view.aiming or app._aim_slot.is_empty(), label + "release clears the preview")
	app.movement.position = Vector2.ZERO
	app.camera_rig.position = Vector3(2.1 * app._side, 0, 0)

func _test_shapes_and_distance(player_id: int) -> void:
	var label: String = "PvP player %d: " % player_id
	for shape: String in ["cone", "chain", "line"]:
		app.state.skill_info.damage.shape = shape
		var offset: Vector2 = Vector2(-2, -1)
		_pointer_world(app.camera, offset)
		_key(KEY_1, true)
		app._update_aim()
		_key(KEY_1, false)
		_check(_near_direction(_last_cast_direction(), offset), label + shape + " cast follows cursor")
	app.state.skill_info.damage.shape = "ground"
	app.state.skill_info.damage.range = 8.0
	for distance: float in [2.0, 6.0, 10.0]:
		var offset: Vector2 = Vector2(1, -0.3).normalized() * distance
		_pointer_world(app.camera, offset)
		_key(KEY_1, true)
		app._update_aim()
		var expected: Vector2 = offset.limit_length(8.0)
		_check(Vector2(view.preview.get("endpoint", Vector2.INF)).distance_to(expected) < 0.002, label + "ground preview uses cursor distance clamped to range")
		_key(KEY_1, false)
		_check((_last_cast_direction() * 8.0).distance_to(expected) < 0.002, label + "ground command retains the same near/far/clamped location")
	_test_ground_at_feet(player_id)
	app.state.skill_info.damage.shape = "line"
	_pointer_world(app.camera, Vector2(-2, -1))
	_key(KEY_3, true)
	app._update_aim()
	_key(KEY_3, false)
	_check(_near_direction(_last_cast_direction(), Vector2(-2, -1)), label + "mobility follows cursor despite opposite default facing")
	_key(KEY_2, true)
	_key(KEY_2, false)
	_check(_last_cast_direction().is_zero_approx(), label + "self buff does not acquire a mouse direction")

func _test_ground_at_feet(player_id: int) -> void:
	var label: String = "PvP player %d: " % player_id
	_pointer_world(app.camera, app.movement.position)
	_key(KEY_1, true)
	app._update_aim()
	_check(Vector2(view.preview.get("endpoint", Vector2.INF)).distance_to(app.movement.position) < 0.001, label + "cursor exactly at the hero previews ground damage at the feet")
	_key(KEY_1, false)
	var profiles: Array[Dictionary] = [{"loadout": {"damage": "plague"}}, {"loadout": {"damage": "plague"}}]
	var authoritative: PvpBattle = PvpBattle.new(profiles)
	var caster: Dictionary = authoritative.players[player_id - 1]
	var opponent: Dictionary = authoritative.players[2 - player_id]
	caster.position = app.movement.position
	caster.movement.position = caster.position
	opponent.position = Vector2(caster.position) + Vector2(3, 0)
	opponent.movement.position = opponent.position
	opponent.protection_left = 0.0
	_check(authoritative.cast(player_id, "damage", _last_cast_direction()), label + "server accepts the recorded explicit feet target with an enemy nearby")
	_check(Vector2(caster.pending_cast.get("endpoint", Vector2.INF)).distance_to(caster.position) < 0.001, label + "server does not reinterpret feet targeting as automatic enemy selection")
	authoritative.step(0.2, {1: {"aiming": true}, 2: {"aiming": true}})
	_check(not authoritative.areas.is_empty() and Vector2(authoritative.areas[0].position).distance_to(app.movement.position) < 0.001, label + "authoritative ground area resolves within one millimeter of the feet")

func _test_button_input_and_cancellation(player_id: int) -> void:
	var label: String = "PvP player %d: " % player_id
	var button: BattleSkillButton = app.hud._skill_buttons.damage
	var center: Vector2 = button.get_global_rect().get_center()
	var drag: Vector2 = Vector2(50, 0)
	_touch(center, true)
	var motion: InputEventScreenDrag = InputEventScreenDrag.new()
	motion.index = 4
	motion.position = center + drag
	_send(motion)
	_touch(center + drag, false)
	_check(_near_direction(_last_cast_direction(), app._world_direction(drag)), label + "touch dragging retains screen-axis aiming")
	_touch(center, true)
	_touch(center, false)
	_check(_last_cast_direction().is_zero_approx(), label + "touch tap still requests automatic targeting")
	var count: int = _casts().size()
	_pointer_world(app.camera, Vector2(-2, 1))
	_key(KEY_1, true)
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_key(KEY_1, false)
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_check(_casts().size() == count and app._aim_slot.is_empty(), label + "focus loss cancels held-key cast and stale release")
	_key(KEY_1, true)
	app.hud.toggle_pause()
	_key(KEY_1, false)
	_check(_casts().size() == count and app._aim_slot.is_empty(), label + "exit confirmation cancels keyboard aim without casting")
	app.hud._exit_dialog.hide()

func _test_pve_casts() -> void:
	var training: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	training.visual_style = "fresh_adventure"
	training.selected_loadout = {"damage": "fireball", "buff": "shield", "mobility": "flash"}
	root.add_child(training)
	training.set_process(false)
	training.set_physics_process(false)
	await process_frame
	training.set_window_active(true)
	var offset: Vector2 = Vector2(-2, -1)
	_pointer_world(training.camera, training.movement.position + offset)
	_key(KEY_1, true)
	_key(KEY_1, false)
	_check(not training.battle._pending_cast.is_empty() and _near_direction(training.battle._pending_cast.get("direction", Vector2.ZERO), offset), "PvE accepted fireball uses mouse direction instead of automatic target/facing")
	training.selected_loadout.damage = "plague"
	training.reset_training()
	var point: Vector2 = training.movement.position + Vector2(2, 0.7)
	_pointer_world(training.camera, point)
	_key(KEY_1, true)
	_key(KEY_1, false)
	_check(not training.battle._pending_cast.is_empty() and Vector2(training.battle._pending_cast.get("endpoint", Vector2.INF)).distance_to(point) < 0.002, "PvE accepted ground skill lands at the actual cursor location")
	training._physics_process(0.2)
	var areas: Array = training.battle.snapshot().areas
	_check(not areas.is_empty() and Vector2(areas[0].position).distance_to(point) < 0.002, "PvE resolved damage area matches the keyboard mouse target")
	training.reset_training()
	var feet: Vector2 = training.movement.position
	var nearby_enemy: Dictionary = training.battle._spawn("melee", 1, feet + Vector2(3, 0), 10000, 0, 0.32, 0.9)
	nearby_enemy.cooldown = 1000.0
	_pointer_world(training.camera, feet)
	_key(KEY_1, true)
	_key(KEY_1, false)
	_check(not training.battle._pending_cast.is_empty() and Vector2(training.battle._pending_cast.get("endpoint", Vector2.INF)).distance_to(feet) < 0.001, "PvE feet target stays at the cursor instead of auto-selecting a nearby enemy")
	training._physics_process(0.2)
	areas = training.battle.snapshot().areas
	_check(not areas.is_empty() and Vector2(areas[0].position).distance_to(feet) < 0.001, "PvE ground area resolves within one millimeter of the explicit feet target")
	training._clear_input()
	training.queue_free()
	await process_frame

func _casts() -> Array:
	return client.sent.filter(func(message: Dictionary) -> bool: return message.type == "cast")

func _last_cast_direction() -> Vector2:
	var casts: Array = _casts()
	if casts.is_empty():
		return Vector2.ZERO
	var direction: Array = casts.back().direction
	return Vector2(direction[0], direction[1])

func _near_direction(actual: Vector2, expected: Vector2) -> bool:
	return actual.length() > 0.001 and actual.normalized().dot(expected.normalized()) > 0.9999

func _pointer_world(camera: Camera3D, point: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = camera.unproject_position(Vector3(point.x, 0, point.y))
	motion.global_position = motion.position
	_send(motion)

func _key(code: Key, down: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	_send(event)

func _touch(point: Vector2, down: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = 4
	event.position = point
	event.pressed = down
	_send(event)

func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
