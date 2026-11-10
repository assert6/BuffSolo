extends SceneTree
## Production PvP scene + real input events, with transport recorded locally.

class RecordingClient extends PvpClient:
	var sent: Array[Dictionary] = []
	func _send(message: Dictionary) -> void:
		sent.append(message.duplicate(true))

var checks: int = 0
var failures: int = 0
var app: PvpApp
var client: RecordingClient
var battle: PvpBattle
var draft_options: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	await _make_pvp()
	await _test_keyboard_movement()
	await _test_touch_movement(true)
	await _test_touch_movement(false)
	await _test_server_lifecycle()
	await _test_animation_layouts()
	app._clear_input()
	app.queue_free()
	client.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.1).timeout
	print("PvP draft controls: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _make_pvp() -> void:
	var loadout: Dictionary = {"damage": "fireball", "buff": "shield", "mobility": "flash"}
	var profiles: Array[Dictionary] = [{"loadout": loadout}, {"loadout": loadout}]
	battle = PvpBattle.new(profiles)
	battle.players[0].position = Vector2.ZERO
	battle.players[0].movement.position = Vector2.ZERO
	draft_options = BattleCatalog.cards().slice(0, 3)
	client = RecordingClient.new()
	client.player_id = 1
	client.room_code = "1234"
	client.connected = true
	client.in_match = true
	client.latest_state = battle.snapshot(1)
	root.add_child(client)
	app = load("res://scenes/app/pvp.tscn").instantiate() as PvpApp
	app.client = client
	app.selected_loadout = loadout
	root.add_child(app)
	# Keep network cadence deterministic without replacing the actual input path.
	app.set_process(false)
	app.set_physics_process(false)
	app.hero.set_process(false)
	app.opponent.set_process(false)
	app.battle_view.set_process(false)
	app.battle_view.vfx.set_process(false)
	await process_frame
	app._focused = true
	app.hud.set_combat_input_enabled(true)
	client.sent.clear()

func _test_keyboard_movement() -> void:
	var keys: Array[Key] = [KEY_W, KEY_A, KEY_S, KEY_D]
	var actions: Array[StringName] = [&"move_up", &"move_left", &"move_down", &"move_right"]
	for index: int in range(keys.size()):
		var label: String = "Keyboard %s: " % OS.get_keycode_string(keys[index])
		_close_draft()
		client.sent.clear()
		_key(keys[index], true)
		_step_input()
		var before: Vector2 = _last_move()
		_check(before.length() > 0.9, label + "real held key sends movement before draft")
		_open_draft(10 + index)
		await process_frame
		_check(app.draft.visible and not paused and not app.hud.is_modal_open() and not app.hud._exit_dialog.visible, label + "draft leaves world and combat nonmodal")
		_step_input()
		_check(Input.is_action_pressed(actions[index]) and _last_move().dot(before) > 0.99, label + "draft arrival preserves held key and movement command")
		var start: Vector2 = app.movement.position
		_click(_bounds(app.draft._cards[1]).get_center())
		_check(_choices().size() == 1 and int(_choices()[0].draft_id) == 10 + index and str(_choices()[0].card_id) == str(draft_options[1].id), label + "mouse choice immediately uses the real client command path")
		for _frame: int in range(4):
			_step_input()
		_check(Input.is_action_pressed(actions[index]) and _last_move().dot(before) > 0.99 and app.movement.position.distance_to(start) > 0.01, label + "clicking a card keeps local movement and outgoing movement running")
		_click(_bounds(app.draft._cards[0]).get_center())
		_check(_choices().size() == 1, label + "extra click cannot submit another card")
		_key(keys[index], false)
		_step_input()
		_check(not Input.is_action_pressed(actions[index]) and _last_move().is_zero_approx(), label + "key release stops instead of leaving auto movement")
	_open_draft(20)
	_key(KEY_W, true)
	_step_input()
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(_last_move().is_zero_approx() and not Input.is_action_pressed(&"move_up") and not app.hud.joystick.enabled, "Focus loss clears held movement even while draft remains open")
	_key(KEY_W, false)
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_step_input()
	_check(_last_move().is_zero_approx(), "Regaining focus does not resume a stale movement command")

func _test_touch_movement(emulate: bool) -> void:
	_close_draft()
	client.sent.clear()
	var emulate_mouse: bool = Input.emulate_mouse_from_touch
	Input.emulate_mouse_from_touch = emulate
	var label: String = "Touch (mouse emulation=%s): " % emulate
	var joystick: SoloJoystick = app.hud.joystick
	var center: Vector2 = _bounds(joystick).get_center()
	_touch(4, center, true)
	_drag(4, center + Vector2(70, 0))
	_step_input()
	var before: Vector2 = _last_move()
	_check(joystick._pointer == 4 and joystick.axis.x > 0.8 and before.length() > 0.8, label + "first finger owns joystick and sends movement before draft (pointer=%d, axis=%s, move=%s)" % [joystick._pointer, joystick.axis, before])
	var held_axis: Vector2 = joystick.axis
	var synthetic_motion: InputEventMouseMotion = InputEventMouseMotion.new()
	synthetic_motion.device = -1
	synthetic_motion.position = center - Vector2(70, 0)
	synthetic_motion.global_position = synthetic_motion.position
	_send(synthetic_motion)
	var synthetic_release: InputEventMouseButton = InputEventMouseButton.new()
	synthetic_release.device = -1
	synthetic_release.button_index = MOUSE_BUTTON_LEFT
	synthetic_release.position = center
	synthetic_release.global_position = center
	synthetic_release.pressed = false
	_send(synthetic_release)
	_check(joystick._pointer == 4 and joystick.axis.is_equal_approx(held_axis), label + "emulated mouse motion and release cannot alter the owned touch")
	_open_draft(30)
	await process_frame
	_step_input()
	_check(joystick._pointer == 4 and _last_move().dot(before) > 0.6, label + "draft appearance preserves the existing joystick touch")
	var card_center: Vector2 = _bounds(app.draft._cards[2]).get_center()
	_touch(8, card_center, true)
	_touch(8, card_center, false)
	_step_input()
	_check(_choices().size() == 1 and str(_choices()[0].card_id) == str(draft_options[2].id), label + "second finger selects a card through normal GUI touch input")
	_check(joystick._pointer == 4 and joystick.axis.x > 0.8 and _last_move().dot(before) > 0.6, label + "card touch cannot steal or cancel the moving finger")
	_drag(4, center + Vector2(0, -70))
	_step_input()
	_check(joystick._pointer == 4 and joystick.axis.y < -0.8 and _last_move().dot(app._world_direction(joystick.axis)) > 0.6, label + "original finger can still steer after the card selection")
	_touch(4, center + Vector2(0, -70), false)
	_step_input()
	_check(joystick._pointer == -1 and joystick.axis.is_zero_approx() and _last_move().is_zero_approx(), label + "releasing moving finger stops the axis and outgoing movement")
	Input.emulate_mouse_from_touch = emulate_mouse

func _test_server_lifecycle() -> void:
	client.sent.clear()
	_open_draft(40)
	await process_frame
	_click(_bounds(app.draft._cards[0]).get_center())
	_send_snapshot()
	await process_frame
	_click(_bounds(app.draft._cards[1]).get_center())
	_check(_choices().size() == 1 and app.draft._cards[0].disabled, "Repeated server snapshot does not re-enable a submitted choice")
	_open_draft(41)
	await process_frame
	_check(not app.draft._cards[0].disabled, "A new server draft unlocks choices even with the same card options")
	_click(_bounds(app.draft._cards[1]).get_center())
	_check(_choices().size() == 2 and int(_choices()[1].draft_id) == 41, "New draft sends a separate command with its new identifier")
	_close_draft()
	_check(not app.draft.visible, "Server clearing options closes the draft immediately")
	_open_draft(42, 0.05)
	var choice_count: int = _choices().size()
	battle.step(0.1)
	_send_snapshot()
	_check(battle.players[0].draft_options.is_empty() and not app.draft.visible and _choices().size() == choice_count, "Authoritative timeout auto-selects and closes without a duplicate client command")
	battle.players[0].hp = 0.0
	battle.players[0].respawn_left = 5.0
	_open_draft(43)
	await process_frame
	_check(app.draft.visible and not app.hud.joystick.enabled and not paused, "Death disables movement while keeping the non-pausing draft available")
	_click(_bounds(app.draft._cards[2]).get_center())
	var commands: Array[Dictionary] = _choices()
	_check(commands.size() == choice_count + 1 and int(commands[-1].draft_id) == 43, "Dead player can still submit a card from the displayed draft")
	_check(battle.choose_card(1, str(draft_options[2].id), 43), "Server accepts the recorded selection during respawn")
	_send_snapshot()
	_check(not app.draft.visible, "Server acknowledgement closes the dead player's selected draft")
	battle.players[0].hp = battle.players[0].stats.max_hp
	battle.players[0].respawn_left = 0.0
	_send_snapshot()

func _test_animation_layouts() -> void:
	for window_size: Vector2i in [Vector2i(1280, 720), Vector2i(1024, 576)]:
		root.size = window_size
		root.content_scale_size = window_size
		await process_frame
		_check(root.get_visible_rect().size.is_equal_approx(Vector2(window_size)), "Layout test uses actual %s logical viewport (actual=%s)" % [window_size, root.get_visible_rect().size])
		_open_draft(50 + window_size.x)
		await process_frame
		var cards: Array = app.draft._cards
		_check(cards.all(func(card: Button) -> bool: return card is RuneUpgradeCard), "%s uses the single-player rune card visuals" % window_size)
		var entrance_clear: bool = _layout_clear()
		for card: RuneUpgradeCard in cards:
			card.set_process(false)
			card._motion.pause()
		for _sample: int in range(20):
			for card: RuneUpgradeCard in cards:
				card._motion.custom_step(0.02)
			entrance_clear = _layout_clear() and entrance_clear
		_check(entrance_clear, "%s entrance animation never overlaps joystick or skill controls" % window_size)
		for card: RuneUpgradeCard in cards:
			card._process(RuneUpgradeCard.BREATH_PERIOD * 0.25)
		var breathing_clear: bool = _layout_clear()
		for card: RuneUpgradeCard in cards:
			card._process(RuneUpgradeCard.BREATH_PERIOD * 0.5)
		_check(breathing_clear and _layout_clear(), "%s breathing animation extremes stay clear of controls" % window_size)
		_click(_bounds(cards[1]).get_center())
		var selection_clear: bool = _layout_clear()
		for card: RuneUpgradeCard in cards:
			card._motion.pause()
		for _sample: int in range(20):
			for card: RuneUpgradeCard in cards:
				card._motion.custom_step(0.02)
			selection_clear = _layout_clear() and selection_clear
		_check(selection_clear, "%s selected-card enlargement stays inside the viewport and clear of controls" % window_size)
		_close_draft()

func _layout_clear() -> bool:
	var controls: Array[Control] = [app.hud.joystick]
	for button: BattleSkillButton in app.hud._skill_buttons.values():
		controls.append(button)
	for card: Button in app.draft._cards:
		var rect: Rect2 = _bounds(card)
		if not root.get_visible_rect().encloses(rect):
			return false
		for control: Control in controls:
			if rect.intersects(_bounds(control)):
				return false
	return true

func _bounds(control: Control) -> Rect2:
	var transform: Transform2D = control.get_global_transform_with_canvas()
	var rect: Rect2 = Rect2(transform * Vector2.ZERO, Vector2.ZERO)
	for point: Vector2 in [Vector2(control.size.x, 0), control.size, Vector2(0, control.size.y)]:
		rect = rect.expand(transform * point)
	return rect

func _open_draft(id: int, remaining: float = 8.0) -> void:
	battle.players[0].draft_options = draft_options.duplicate(true)
	battle.players[0].draft_id = id
	battle.players[0].draft_remaining = remaining
	_send_snapshot()

func _close_draft() -> void:
	battle.players[0].draft_options = []
	battle.players[0].draft_remaining = 0.0
	_send_snapshot()

func _send_snapshot() -> void:
	client.latest_state = battle.snapshot(1)
	client.snapshot_received.emit(client.latest_state, [])

func _step_input() -> void:
	# Snapshots normally refresh this at 20 Hz; isolate input from wall-clock load.
	app._last_snapshot_ms = Time.get_ticks_msec()
	app._send_left = 0.0
	app._physics_process(1.0 / 30.0)

func _choices() -> Array[Dictionary]:
	return client.sent.filter(func(message: Dictionary) -> bool: return message.get("type") == "choose_card")

func _last_move() -> Vector2:
	for index: int in range(client.sent.size() - 1, -1, -1):
		if client.sent[index].get("type") == "input":
			var move: Array = client.sent[index].move
			return Vector2(float(move[0]), float(move[1]))
	return Vector2.INF

func _key(code: Key, down: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	_send(event)

func _click(point: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	_send(motion)
	for down: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		_send(event)

func _touch(pointer: int, point: Vector2, down: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = pointer
	event.position = point
	event.pressed = down
	_send(event)

func _drag(pointer: int, point: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = pointer
	event.position = point
	_send(event)

func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
