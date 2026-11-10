extends SceneTree
## Real keyboard/mouse/touch controls through the fresh-adventure app and battle.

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
var start: Vector2
var checks: int = 0
var failures: int = 0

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
	_test_quick_taps()
	_test_hold_and_release()
	_test_touch_attack()
	_test_stationary_auto()
	_test_aim_and_pause()
	_test_moving_skills()
	if OS.get_cmdline_user_args().has("--capture"):
		await _capture_controls()
	_release_inputs()
	app.queue_free()
	await process_frame
	_check(not paused, "cleanup restores the scene tree")
	print("Player controls: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _prepare(loadout: Dictionary = {}) -> void:
	_release_inputs()
	app.hud.reset_modals()
	app.set_window_active(true)
	battle.restart(1, "warrior", loadout if not loadout.is_empty() else BattleCatalog.warrior_loadout())
	battle.auto_attack_enabled = true
	battle.stats.crit = 0.0
	battle.units.assign(battle.units.filter(func(unit: Dictionary) -> bool: return unit.kind == "core"))
	battle.events.clear()
	battle.delivered.clear()
	app.movement.reset()
	app.hero.reset_pose()
	app.battle_view.clear()
	app.runtime_settings.move_speed = 4.0
	app.runtime_settings.acceleration = 28.0
	battle.hero_position = app.movement.position
	start = app.movement.position
	var forward: Vector2 = app._screen_movement_direction(Vector2.RIGHT).normalized()
	target = battle._spawn("ranged", 1, start + forward * 1.7, 10000.0, 0.0, 0.32, 99.0)
	target.cooldown = 100.0
	app._update_battle()

func _test_quick_taps() -> void:
	for input_kind: String in ["keyboard", "mouse"]:
		_prepare()
		_key(KEY_D, true)
		_tick(3)
		var position_before: Vector2 = app.movement.position
		if input_kind == "keyboard":
			_key(KEY_SPACE, true)
			_key(KEY_SPACE, false)
		else:
			var point: Vector2 = _button("attack").get_global_rect().get_center()
			_mouse(point, true)
			_mouse(point, false)
		_check(_events("attack_start", "sword").size() == 1 and not app._attack_held, input_kind + ": same-frame press/release immediately accepts one basic attack")
		_check(app.hero._combat_visual == "sword", input_kind + ": press immediately displays the attack windup")
		_tick(20)
		_check(is_equal_approx(float(target.hp), 9910.0) and _events("attack", "sword").size() == 1, input_kind + ": quick moving tap causes exactly one real hit")
		_check(_events("action_cancel").is_empty() and app.movement.position.distance_to(position_before) > 0.3, input_kind + ": movement continues without canceling the attack")
		_check(Input.is_action_pressed("move_right"), input_kind + ": attack release preserves the movement key")

func _test_hold_and_release() -> void:
	_prepare()
	app.runtime_settings.move_speed = 0.2
	_key(KEY_D, true)
	_key(KEY_SPACE, true)
	_tick(85)
	_check(_events("attack_start", "sword").size() == 2 and _events("attack", "sword").size() == 2, "holding attack during movement repeats at the real attack interval")
	_key(KEY_SPACE, false)
	var hits: int = _events("attack", "sword").size()
	_tick(70)
	_check(_events("attack", "sword").size() == hits, "releasing manual attack while moving stops subsequent attacks")
	_check(app.movement.position.distance_to(start) > 0.3, "held attack never pins the hero to the ground")

func _test_touch_attack() -> void:
	_prepare()
	var joystick: SoloJoystick = app.hud.joystick
	var base: Vector2 = joystick.get_global_rect().get_center()
	_touch(0, base, true)
	_drag(0, base + Vector2(70, 0))
	var owner: int = joystick._pointer
	_tick(3)
	var point: Vector2 = _button("attack").get_global_rect().get_center()
	_touch(1, point, true)
	_touch(1, point, false)
	_tick(20)
	_check(owner != -1 and joystick._pointer == owner and joystick.axis.length() > 0.5, "second-finger attack preserves first-finger joystick ownership")
	_check(is_equal_approx(float(target.hp), 9910.0) and _events("attack", "sword").size() == 1, "joystick plus a quick second-finger tap causes one moving attack")
	_check(app.movement.position.distance_to(start) > 0.3 and not app._attack_held, "touch attack release preserves movement and clears the held attack")
	_touch(0, base + Vector2(70, 0), false)
	_check(joystick.axis.is_zero_approx(), "the movement finger still releases normally after attacking")

func _test_stationary_auto() -> void:
	_prepare()
	_tick(85)
	_check(_events("attack_start", "sword").size() == 2 and _events("attack", "sword").size() == 2, "standing without any attack input automatically repeats against a nearby enemy")
	_check(app.movement.position.is_equal_approx(start) and is_equal_approx(float(target.hp), 9820.0), "automatic attacks do damage without moving the player")
	app.runtime_settings.move_speed = 0.2
	_key(KEY_D, true)
	var started: int = _events("attack_start", "sword").size()
	_tick(75)
	_check(_events("attack_start", "sword").size() == started, "movement input stops new automatic attacks even while the enemy remains in range")
	_key(KEY_D, false)
	_tick(22)
	_check(_events("attack_start", "sword").size() == started + 1 and _events("attack", "sword").size() == 3, "releasing movement resumes automatic attacks without an attack tap")
	_prepare()
	target.position = start + Vector2(5, 0)
	_tick(90)
	_check(_events("attack_start", "sword").is_empty() and app.movement.position.is_equal_approx(start), "out-of-range enemies do not trigger attacks or automatic chasing")
	_prepare()
	battle.apply_hero_root(2.0)
	app._update_battle()
	_key(KEY_D, true)
	_tick(60)
	_check(app.movement.position.is_equal_approx(start) and _events("attack_start", "sword").is_empty(), "rooted movement intent is not mistaken for an automatic-attack idle state")
	_key(KEY_SPACE, true)
	_key(KEY_SPACE, false)
	_tick(20)
	_check(is_equal_approx(float(target.hp), 9910.0), "a rooted player can still manually attack while holding a movement key")

func _test_aim_and_pause() -> void:
	_prepare()
	_key(KEY_1, true)
	_tick(90)
	_check(battle.auto_attack_suspended and _events("attack_start", "sword").is_empty(), "holding a skill preview suppresses new automatic attacks")
	_key(KEY_1, false)
	_tick(12)
	_check(not battle.auto_attack_suspended and _events("cast", "whirlwind").size() == 1, "releasing aim casts the skill and restores automatic eligibility")
	_check(_events("attack_start", "sword").is_empty(), "automatic attack leaves the released skill animation time to play")
	_tick(40)
	_check(_events("attack", "sword").size() == 1, "automatic attack resumes after the skill has resolved")
	_prepare()
	app.hud.toggle_pause()
	_key(KEY_SPACE, true)
	_key(KEY_SPACE, false)
	var point: Vector2 = _button("attack").get_global_rect().get_center()
	_mouse(point, true)
	_mouse(point, false)
	_tick(30)
	_check(paused and battle.elapsed == 0.0 and battle.delivered.is_empty() and not app._attack_held, "paused keyboard and mouse input cannot start or queue an attack")
	app.hud.toggle_pause()
	_key(KEY_D, true)
	_tick(10)
	_check(_events("attack_start", "sword").is_empty(), "resuming while moving does not replay a paused attack tap")
	_prepare()
	_key(KEY_1, true)
	app.set_window_active(false)
	_key(KEY_SPACE, true)
	_key(KEY_SPACE, false)
	_tick(30)
	_check(paused and battle.elapsed == 0.0 and not app._attack_held and app._aim_slot.is_empty(), "focus loss clears aiming and rejects attack input")
	app.set_window_active(true)
	_key(KEY_D, true)
	_tick(10)
	_check(not battle.auto_attack_suspended and _events("attack_start", "sword").is_empty(), "focus restoration has no held attack or stale aiming suppression")

func _test_moving_skills() -> void:
	for id: String in BattleCatalog.SKILLS:
		var definition: Dictionary = BattleCatalog.skill(id)
		var slot: String = str(definition.slot)
		var loadout: Dictionary = BattleCatalog.warrior_loadout()
		loadout[slot] = id
		_prepare(loadout)
		_key(KEY_D, true)
		_tick(3)
		var key: Key = {"damage": KEY_1, "buff": KEY_2, "mobility": KEY_3}[slot]
		# Desktop skill keys aim at the cursor, independently of nearby targets.
		var cursor: InputEventMouseMotion = InputEventMouseMotion.new()
		cursor.position = app.camera.unproject_position(Vector3(target.position.x, 0, target.position.y))
		cursor.global_position = cursor.position
		_send(cursor)
		_key(key, true)
		_key(key, false)
		_check(float(battle.cooldowns[slot]) > 0.0, id + ": real skill key release accepts the cast while movement stays held")
		_tick(45)
		_check(not _events("cast", str(definition.visual)).is_empty() and _events("action_cancel").is_empty(), id + ": the moving cast resolves rather than merely spending cooldown")
		_check(Input.is_action_pressed("move_right") and app.movement.position.distance_to(start) > 0.3, id + ": skill resolution preserves movement input")
		if slot == "damage":
			_check(float(target.hp) < float(target.max_hp), id + ": moving damage skill reaches a real enemy")
		if slot == "buff":
			_check(not battle.snapshot().active_buffs.is_empty(), id + ": moving buff produces its real status")

func _events(kind: String, visual: String = "") -> Array[Dictionary]:
	var matches: Array[Dictionary] = []
	for event: Dictionary in battle.delivered:
		if str(event.kind) == kind and int(event.get("source_id", -1)) == 0 and (visual.is_empty() or str(event.get("visual", "")) == visual):
			matches.append(event)
	return matches

func _capture_controls() -> void:
	var directory: String = "/tmp/buffsolo-player-controls"
	DirAccess.make_dir_recursive_absolute(directory)
	for moving: bool in [true, false]:
		_prepare()
		if moving:
			_key(KEY_D, true)
			_key(KEY_SPACE, true)
			_key(KEY_SPACE, false)
		for frame: int in range(24):
			app._physics_process(DT)
			app.hero._process(DT)
			app.battle_view._process(DT)
			app.battle_view.vfx.advance(DT)
			app._process(DT)
		var rig: KayKitCharacter = app.hero._kaykit
		var arm: int = rig.skeleton.find_bone("upperarm.r")
		var pose_changed: bool = not rig._combat_base.is_empty() and not rig.skeleton.get_bone_pose(arm).is_equal_approx(rig._combat_base[arm])
		var label: String = "moving-basic" if moving else "stationary-auto"
		_check(app.hero._combat_visual == "sword" and app.hero._combat_stage == "active" and pose_changed, label + ": actual sword-arm animation overrides the locomotion pose")
		_check(float(target.hp) < 10000.0 and app.battle_view.vfx.active_count() > 0, label + ": rendered strike corresponds to real damage and impact effects")
		for frame: int in range(3):
			await process_frame
		RenderingServer.force_draw(false)
		_check(root.get_texture().get_image().save_png(directory.path_join(label + ".png")) == OK, label + ": native screenshot saved")

func _button(slot: String) -> BattleSkillButton:
	return app.hud._skill_buttons[slot]

func _tick(count: int) -> void:
	for index: int in range(count):
		app._physics_process(DT)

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

func _touch(index: int, point: Vector2, down: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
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
	for code: Key in [KEY_D, KEY_1, KEY_2, KEY_3, KEY_SPACE]:
		_key(code, false)
	if is_instance_valid(app) and app.is_node_ready():
		app._clear_input()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
