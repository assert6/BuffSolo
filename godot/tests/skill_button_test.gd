extends SceneTree

var failures: int = 0
var checks: int = 0
var casts: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var hud: TrainingHud = TrainingHud.new()
	root.add_child(hud)
	hud.size = Vector2(1280, 720)
	hud.setup(PrototypeSettings.new())
	hud.skill_requested.connect(func(_slot: String, _direction: Vector2) -> void: casts += 1)
	var released: Array[Vector2] = []
	var aims: Array[Dictionary] = []
	hud.skill_requested.connect(func(_slot: String, direction: Vector2) -> void: released.append(direction))
	hud.skill_aimed.connect(func(_slot: String, direction: Vector2, active: bool) -> void: aims.append({"direction": direction, "active": active}))
	var battle: PveBattle = PveBattle.new()
	var state: Dictionary = battle.snapshot()
	hud.update_battle(state)
	for slot: String in battle.loadout:
		check(hud._skill_buttons[slot].icon_id == battle.loadout[slot], "equipped skill icon: " + slot)
	var button: BattleSkillButton = hud._skill_buttons.damage
	battle.cast("damage", Vector2.RIGHT)
	hud.update_battle(battle.snapshot())
	check(button.cooldown_progress() == 0.0 and button._cooldown_label.text == "6", "cast starts full cooldown with centered whole seconds")
	check(button._cooldown_material.get_shader_parameter("cooling_down") == true, "cooling skill must be grayscale")
	var press: InputEventScreenTouch = InputEventScreenTouch.new()
	press.index = 0
	press.position = button.get_global_rect().get_center()
	press.pressed = true
	button._input(press)
	check(button._pointer == -99 and casts == 0, "cooldown cannot accept touches")
	battle.cooldowns.damage = 4.5
	hud.update_battle(battle.snapshot())
	var sector: PackedVector2Array = button.cooldown_sector(Vector2.ZERO, 30)
	check(is_equal_approx(button.cooldown_progress(), 0.25) and sector[1].is_equal_approx(Vector2(30, 0)), "quarter cooldown clears clockwise from top to right")
	battle.cooldowns.damage = 1.5
	hud.update_battle(battle.snapshot())
	sector = button.cooldown_sector(Vector2.ZERO, 30)
	check(sector[1].is_equal_approx(Vector2(-30, 0)), "three-quarter cooldown reaches left edge")
	check(button._cooldown_label.text == "2", "remaining fractional seconds round upward")
	# Presentation gets its timer from simulation snapshots, including card reductions.
	state = battle.snapshot()
	state.skill_info.damage.duration = 3.0
	state.skill_info.damage.cooldown = 1.5
	hud.update_battle(state)
	check(is_equal_approx(button.cooldown_progress(), 0.5), "cooldown denominator must follow effective skill duration")
	state.skill_info.damage.id = "fireball"
	state.skill_info.damage.name = "火球术"
	hud.update_battle(state)
	check(button.icon_id == "fireball" and button.title == "火球术" and button.tooltip_text.is_empty(), "snapshot skill changes must replace the icon and title without a hover tooltip")
	state.skill_info.damage.cooldown = 0.01
	hud.update_battle(state)
	check(button._cooldown_label.text == "1", "last fraction must not show zero before ready")
	state.skill_info.damage.cooldown = 0.0
	hud.update_battle(state)
	check(button._cooldown_label.text.is_empty() and button._cooldown_material.get_shader_parameter("cooling_down") == false and not button._hotkey_label.visible, "ready restores color without a numeric hotkey badge or cooldown timer")
	button._input(press)
	press.pressed = false
	button._input(press)
	check(casts == 1, "ready icon still dispatches the selected skill")
	var ground: PveBattle = PveBattle.new(1, "warrior", {"damage": "plague"})
	hud.update_battle(ground.snapshot())
	check(button.distance_aim, "Ground targeting is enabled by the equipped skill's snapshot shape")
	var center: Vector2 = button.get_global_rect().get_center()
	_touch(button, 7, center, true)
	_drag(button, 8, center + Vector2(90, 0))
	check(button._drag == Vector2.ZERO and button._pointer == 7, "Another touch cannot move the owned ground aim")
	_drag(button, 7, center + Vector2(27, 0))
	check(aims[-1].active and is_equal_approx(Vector2(aims[-1].direction).length(), 0.3), "Ground preview preserves short-drag distance")
	_touch(button, 8, center + Vector2(90, 0), false)
	check(casts == 1 and button._pointer == 7, "Another touch release cannot cast the owned ground skill")
	_touch(button, 7, center + Vector2(27, 0), false)
	check(casts == 2 and released[-1].is_equal_approx(Vector2(0.3, 0)), "Ground release preserves the exact preview distance")
	_touch(button, 7, center, true)
	_touch(button, 7, center + Vector2(180, 0), false)
	check(released[-1].is_equal_approx(Vector2.RIGHT), "Ground aim clamps to one full range")
	_touch(button, 7, center, true)
	_touch(button, 7, center + Vector2(5, 0), false)
	check(released[-1] == Vector2.ZERO, "A tap within the deadzone requests smart targeting")
	var before_cancel: int = casts
	_touch(button, 7, center, true)
	_touch(button, 7, center + Vector2(0, -135), false)
	check(casts == before_cancel and button._pointer == -99 and not aims[-1].active, "The existing cancel region clears ground targeting without casting")
	_touch(button, 7, center, true)
	_touch(button, 7, center + Vector2(45, 0), false, true)
	check(casts == before_cancel and button._pointer == -99, "OS touch cancellation never casts a ground skill")
	_touch(button, 7, center, true)
	_drag(button, 7, center + Vector2(45, 0))
	hud.clear_combat_input()
	_touch(button, 7, center + Vector2(45, 0), false)
	check(casts == before_cancel and button._pointer == -99, "Clearing input prevents a stale release after focus loss")
	var directed: PveBattle = PveBattle.new(1, "warrior", {"damage": "fireball"})
	hud.update_battle(directed.snapshot())
	check(not button.distance_aim, "Switching from ground to a directional skill removes distance targeting")
	_touch(button, 7, center, true)
	_touch(button, 7, center + Vector2(27, 0), false)
	check(released[-1].is_equal_approx(Vector2.RIGHT), "Directional skills retain normalized short-drag behavior")
	var keyboard_slots: Array[String] = []
	hud.skill_requested.connect(func(slot: String, _direction: Vector2) -> void: keyboard_slots.append(slot))
	for physical_key: int in [KEY_1, KEY_2, KEY_3]:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = physical_key
		key.pressed = true
		hud._unhandled_key_input(key)
		key.pressed = false
		hud._unhandled_key_input(key)
	check(keyboard_slots == ["damage", "buff", "mobility"], "Removing number badges preserves keyboard bindings for all three skills")
	hud.queue_free()
	await process_frame
	print("SKILL BUTTON: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _touch(button: BattleSkillButton, pointer: int, point: Vector2, down: bool, canceled: bool = false) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = pointer
	event.position = point
	event.pressed = down
	event.canceled = canceled
	button._input(event)

func _drag(button: BattleSkillButton, pointer: int, point: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = pointer
	event.position = point
	button._input(event)
