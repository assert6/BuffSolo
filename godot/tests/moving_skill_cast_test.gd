extends SceneTree
## End-to-end input regression: native HUD input -> TrainingApp -> battle -> presentation.
## The observer only copies delivered events; it does not change battle or presentation behavior.

class ObservedBattle extends PveBattle:
	var delivered: Array[Dictionary] = []
	func consume_events() -> Array[Dictionary]:
		var output: Array[Dictionary] = super.consume_events()
		delivered.append_array(output.duplicate(true))
		return output

const DT: float = 1.0 / 60.0
var app: TrainingApp
var battle: ObservedBattle
var target: Dictionary
var initial_position: Vector2
var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	app = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	app.visual_style = "fresh_adventure"
	root.add_child(app)
	await process_frame
	app.set_physics_process(false)
	app.set_process(false)
	app.hero.set_process(false)
	app.battle_view.set_process(false)
	app.battle_view.vfx.set_process(false)
	app.set_window_active(true)
	battle = ObservedBattle.new()
	app.battle = battle
	_test_keyboard_move_and_cast()
	_test_mouse_move_and_cast()
	_test_touch_move_and_cast()
	_test_move_during_windup()
	_test_effect_uses_current_position()
	_test_cancel_aim()
	_test_basic_attack_survives_movement()
	_test_interruptible_definition(false)
	_test_interruptible_definition(true)
	_release_inputs()
	app.queue_free()
	await process_frame
	_check(not paused, "test scene cleanup leaves the tree unpaused")
	await create_timer(0.3).timeout
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.1).timeout
	print("Moving skill cast: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _prepare() -> void:
	_release_inputs()
	app.hud.reset_modals()
	battle.restart(1)
	battle.auto_attack_enabled = false
	battle.delivered.clear()
	battle.stats.crit = 0.0
	app.movement.reset()
	app.hero.reset_pose()
	app.battle_view.clear()
	app.runtime_settings.move_speed = 5.0
	app.runtime_settings.acceleration = 28.0
	battle.hero_position = app.movement.position
	initial_position = app.movement.position
	# A stationary, non-attacking target isolates hero damage without mocking the combat.
	target = _target(initial_position + Vector2(1.6, -1.0))
	app._update_battle()

func _target(point: Vector2) -> Dictionary:
	var unit: Dictionary = battle._spawn("ranged", 1, point, 10000.0, 0.0, 0.32, 99.0)
	unit.cooldown = 100.0
	return unit

func _test_keyboard_move_and_cast() -> void:
	_prepare()
	_key(KEY_D, true)
	_tick(3)
	_key(KEY_1, true)
	_check(app._aim_slot == "damage" and battle.cooldowns.damage == 0.0, "key-down previews whirlwind while movement stays held")
	_key(KEY_1, false)
	_check(is_equal_approx(float(battle.cooldowns.damage), 6.0), "key release accepts one cast and starts cooldown")
	_tick(12)
	_assert_single_whirlwind("keyboard + key release")
	_check(Input.is_action_pressed("move_right"), "skill key release does not release movement key")
	_assert_repeat_does_not_replay()

func _test_mouse_move_and_cast() -> void:
	_prepare()
	_key(KEY_D, true)
	_tick(3)
	var point: Vector2 = _skill_button().get_global_rect().get_center()
	_mouse(point, true)
	_check(app._aim_slot == "damage", "mouse down reaches real skill-button aiming")
	_mouse(point, false)
	_tick(12)
	_assert_single_whirlwind("keyboard + mouse click")
	_check(Input.is_action_pressed("move_right"), "mouse skill release preserves keyboard movement")

func _test_touch_move_and_cast() -> void:
	_prepare()
	var joystick: SoloJoystick = app.hud.joystick
	var base: Vector2 = joystick.get_global_rect().get_center()
	_touch(0, base, true)
	_drag(0, base + Vector2(70, 0))
	# Desktop touch-to-mouse emulation may assign -2 before the touch callback.
	# In either path the first input keeps ownership until its own release.
	var moving_owner: int = joystick._pointer
	_check(joystick.axis.length() > 0.5 and moving_owner != -1, "first touch drives the actual joystick")
	_tick(3)
	var point: Vector2 = _skill_button().get_global_rect().get_center()
	_touch(1, point, true)
	_touch(1, point, false)
	_tick(12)
	_assert_single_whirlwind("joystick + second touch")
	_check(joystick._pointer == moving_owner and joystick.axis.length() > 0.5, "skill touch cannot consume the moving finger")
	_touch(0, base + Vector2(70, 0), false)
	_check(joystick.axis == Vector2.ZERO, "moving finger release still stops the joystick")

func _test_move_during_windup() -> void:
	_prepare()
	_key(KEY_1, true)
	_key(KEY_1, false)
	_tick(3)
	_check(float(target.hp) == 10000.0 and not battle._pending_cast.is_empty(), "stationary cast waits through its real windup")
	_key(KEY_D, true)
	_tick(12)
	_assert_single_whirlwind("movement begins during windup")

func _test_effect_uses_current_position() -> void:
	_prepare()
	battle.units.erase(target)
	app.runtime_settings.move_speed = 8.0
	app.runtime_settings.acceleration = 1000.0
	var direction: Vector2 = app._screen_movement_direction(Vector2.RIGHT).normalized()
	var entering: Dictionary = _target(initial_position + direction * 3.5)
	var leaving: Dictionary = _target(initial_position - direction * 2.0)
	_key(KEY_D, true)
	_key(KEY_1, true)
	_key(KEY_1, false)
	_tick(12)
	_check(is_equal_approx(float(entering.hp), 9865.0), "moving whirlwind hits a target outside its original center but inside its impact center")
	_check(is_equal_approx(float(leaving.hp), 10000.0), "moving whirlwind does not hit a target left behind outside its impact radius")
	var casts: Array[Dictionary] = _events("cast", "whirlwind")
	_check(casts.size() == 1 and Vector2(casts[0].position).distance_to(initial_position) > 0.8, "cast event anchors VFX at the actual moving impact position")

func _test_cancel_aim() -> void:
	_prepare()
	_key(KEY_D, true)
	var point: Vector2 = _skill_button().get_global_rect().get_center()
	var cancel_point: Vector2 = point + Vector2(0, -135)
	_mouse(point, true)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = cancel_point
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	_send(motion)
	_mouse(cancel_point, false)
	_tick(12)
	_check(battle.cooldowns.damage == 0.0 and float(target.hp) == 10000.0, "dragging to the cancel zone while moving spends no cooldown and deals no damage")
	_check(_events("attack_start", "whirlwind").is_empty() and _events("cast", "whirlwind").is_empty() and app.battle_view.vfx.active_count() == 0, "canceling aim never starts an animation or impact effect")
	_check(app.movement.position.distance_to(initial_position) > 0.2, "canceling aim does not interrupt movement")
	_touch(1, point, true)
	_touch(1, point, false, true)
	_tick(12)
	_check(battle.cooldowns.damage == 0.0 and _events("cast", "whirlwind").is_empty(), "system-canceled skill touch also spends no cooldown")

func _test_basic_attack_survives_movement() -> void:
	_prepare()
	_key(KEY_SPACE, true)
	_tick(1)
	_key(KEY_SPACE, false)
	_check(_events("attack_start", "sword").size() == 1, "stationary basic attack starts its ordinary windup")
	_key(KEY_D, true)
	_tick(24)
	_check(is_equal_approx(float(target.hp), 9910.0) and _events("attack", "sword").size() == 1, "moving during a basic attack preserves one real hit")
	_check(_events("action_cancel").is_empty() and battle._basic_left > 0.0, "movement does not cancel or bypass the ordinary attack interval")
	_check(app.battle_view.vfx.active_count() > 0 and app.hero._combat_visual == "sword", "moving basic attack produces its strike visual and combat pose")
	_check(app.movement.position.distance_to(initial_position) > 0.2, "accepted basic attack keeps movement responsive")

func _test_interruptible_definition(explicit_false: bool) -> void:
	_prepare()
	# Substitute only per-battle data; the immutable catalog must remain untouched.
	var definition: Dictionary = battle.skill_definitions.damage.duplicate(true)
	if explicit_false:
		definition["cast_while_moving"] = false
	else:
		definition.erase("cast_while_moving")
	battle.skill_definitions.damage = definition
	_key(KEY_1, true)
	_key(KEY_1, false)
	_tick(3)
	_key(KEY_D, true)
	_tick(12)
	var label: String = "explicit false" if explicit_false else "missing movement-cast flag"
	_check(float(target.hp) == 10000.0 and _events("cast", "whirlwind").is_empty(), label + " preserves movement interruption")
	_check(_events("action_cancel").size() == 1 and float(battle.cooldowns.damage) > 5.7, label + " spends cooldown once without refunding an interrupted cast")
	_check(app.battle_view.vfx.active_count() == 0 and app.hero._combat_visual.is_empty(), label + " cancels pose without showing an impact")

func _assert_single_whirlwind(label: String) -> void:
	_check(is_equal_approx(float(target.hp), 9865.0), label + ": one 135-damage whirlwind hit")
	_check(_events("attack_start", "whirlwind").size() == 1 and _events("cast", "whirlwind").size() == 1, label + ": exactly one windup and one cast event")
	var target_hits: int = 0
	for event: Dictionary in _events("hit"):
		if int(event.get("target_id", -1)) == int(target.id):
			target_hits += 1
	_check(target_hits == 1 and _events("action_cancel").is_empty(), label + ": one hit event with no movement cancellation")
	_check(app.hero._combat_visual == "whirlwind" and app.hero._combat_stage == "active", label + ": hero receives the actual cast animation")
	_check(app.battle_view.vfx.active_count() > 0, label + ": actual impact creates VFX")
	_check(app.movement.position.distance_to(initial_position) > 0.2 and app.movement.velocity.length() > 0.5, label + ": movement continues through the skill")
	_check(float(battle.cooldowns.damage) > 5.7 and float(battle.cooldowns.damage) < 6.0 and is_equal_approx(_skill_button().cooldown, float(battle.cooldowns.damage)), label + ": live HUD displays the single running cooldown")

func _assert_repeat_does_not_replay() -> void:
	var hp: float = target.hp
	app.hero._process(0.07)
	app.battle_view.vfx.advance(0.07)
	var pose_time: float = app.hero._combat_time
	var effect_count: int = app.battle_view.vfx.active_count()
	var cooldown: float = battle.cooldowns.damage
	_key(KEY_1, false)
	_key(KEY_1, true)
	_key(KEY_1, false)
	_check(_events("cast", "whirlwind").size() == 1 and float(target.hp) == hp, "duplicate release and cooldown-rejected cast cannot replay damage")
	_check(app.hero._combat_time == pose_time and app.battle_view.vfx.active_count() == effect_count, "rejected repeat cannot restart animation or duplicate VFX")
	_check(is_equal_approx(float(battle.cooldowns.damage), cooldown) and is_equal_approx(_skill_button().cooldown, cooldown), "rejected repeat cannot restart the world or HUD cooldown")
	app.hero._process(0.7)
	app.battle_view.vfx.advance(0.7)
	_check(float(target.hp) == hp and _events("cast", "whirlwind").size() == 1, "finishing animation and effects never re-applies combat damage")

func _events(kind: String, visual: String = "") -> Array[Dictionary]:
	var matches: Array[Dictionary] = []
	for event: Dictionary in battle.delivered:
		if str(event.kind) == kind and int(event.get("source_id", -1)) == 0 and (visual.is_empty() or str(event.get("visual", "")) == visual):
			matches.append(event)
	return matches

func _skill_button() -> BattleSkillButton:
	return app.hud._skill_buttons.damage

func _tick(count: int) -> void:
	for index: int in range(count):
		app._physics_process(DT)
		app.flush_battle_presentation()

func _key(code: Key, down: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	_send(event)

func _mouse(point: Vector2, down: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.position = point
	event.pressed = down
	_send(event)

func _touch(index: int, point: Vector2, down: bool, canceled: bool = false) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	event.canceled = canceled
	_send(event)

func _drag(index: int, point: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = point
	_send(event)

func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _release_inputs() -> void:
	for code: Key in [KEY_D, KEY_1, KEY_SPACE]:
		_key(code, false)
	if is_instance_valid(app) and app.is_node_ready():
		app._clear_input()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
