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
	state.skill_info.damage.id = "ice_arrow"
	state.skill_info.damage.name = "寒冰箭"
	hud.update_battle(state)
	check(button.icon_id == "ice_arrow" and button.tooltip_text.begins_with("寒冰箭"), "snapshot skill changes must replace the icon and accessible name")
	state.skill_info.damage.cooldown = 0.01
	hud.update_battle(state)
	check(button._cooldown_label.text == "1", "last fraction must not show zero before ready")
	state.skill_info.damage.cooldown = 0.0
	hud.update_battle(state)
	check(button._cooldown_label.text.is_empty() and button._cooldown_material.get_shader_parameter("cooling_down") == false and button._hotkey_label.visible, "ready restores color and hotkey, removing timer")
	button._input(press)
	press.pressed = false
	button._input(press)
	check(casts == 1, "ready icon still dispatches the selected skill")
	hud.queue_free()
	await process_frame
	print("SKILL BUTTON: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
