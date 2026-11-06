extends SceneTree

var errors: int = 0
var cast_count: int = 0
var last_slot: String = ""
var selected: String = ""
var attack_held: bool = false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1

func run() -> void:
	var hud = load("res://scripts/ui/training_hud.gd").new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(hud)
	hud.size = Vector2(1280, 720)
	hud.setup(PrototypeSettings.new())
	hud.skill_requested.connect(func(slot: String, _direction: Vector2) -> void:
		cast_count += 1
		last_slot = slot
	)
	hud.card_selected.connect(func(id: String) -> void: selected = id)
	hud.attack_changed.connect(func(held: bool) -> void: attack_held = held)
	var timer_battle: PveBattle = PveBattle.new()
	hud.update_battle(timer_battle.snapshot())
	check("Boss 登场 01:01" in hud._timer_label.text, "Before the Boss, the timer shows actual appearance time including its landing warning")
	timer_battle.elapsed = 30.0
	hud.update_battle(timer_battle.snapshot())
	check("Boss 登场 00:31" in hud._timer_label.text, "Boss countdown follows elapsed battle time")
	timer_battle.boss_state = "warning"
	timer_battle._boss_warning_left = 0.5
	hud.update_battle(timer_battle.snapshot())
	check("Boss 登场 00:01" in hud._timer_label.text, "Early landing warning uses its own remaining second")
	timer_battle.boss_state = "active"
	hud.update_battle(timer_battle.snapshot())
	check("挑战剩余 04:30" in hud._timer_label.text, "Boss appearance switches to the original five-minute deadline without resetting it")
	timer_battle.restart()
	hud.update_battle(timer_battle.snapshot())
	check("Boss 登场 01:01" in hud._timer_label.text, "Retry restores the appearance countdown")
	timer_battle.elapsed = PveBattle.LIMIT
	timer_battle.result = "timeout"
	hud.update_battle(timer_battle.snapshot())
	check("挑战剩余 00:00" in hud._timer_label.text, "A finished challenge never retains a pending Boss countdown")
	hud.update_battle({"floor_number": 3, "hero_hp": 600.0, "max_hp": 1200.0, "core_hp": 1000, "core_max_hp": 2000, "level": 2, "skill_info": {"damage": {"name": "旋风斩", "cooldown": 0.0}}})
	check(hud.hero_health_bar.current_health == 600.0, "Snapshot HP not shown")
	check(hud.find_child("HealthPreviewSlider", true, false) == null, "Live battle must not expose HP cheat")
	hud.update_battle({"level": 2, "xp": 15, "xp_needed": 30})
	check(hud.hero_health_bar._level_label.text == "2" and is_equal_approx(hud.hero_health_bar.experience_ratio, 0.5), "Badge shows actual level and half-filled experience")
	hud.update_battle({"level": 3, "xp": 5, "xp_needed": 40})
	check(hud.hero_health_bar._level_label.text == "3" and is_equal_approx(hud.hero_health_bar.experience_ratio, 0.125), "Level-up ring uses leftover XP and the new threshold")
	hud.update_battle({"level": 12, "level_cap": 12, "xp": 999, "xp_needed": 130})
	check(is_equal_approx(hud.hero_health_bar.experience_ratio, 1.0), "Max-level badge remains full with overflow XP")
	hud.update_battle({"level": 1, "xp": 0, "xp_needed": 20, "respawn_left": 3.0})
	check(is_zero_approx(hud.hero_health_bar.experience_ratio) and hud._respawn_label.visible, "Reset clears experience and death still shows respawn countdown")
	hud.update_battle({"level": 1, "xp": 0, "xp_needed": 20})
	check(not hud._respawn_label.visible and hud._respawn_label.text.is_empty(), "Living hero has no old top-left progression text")
	var camera: Camera3D = Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0, 4, 8)
	camera.look_at(Vector3.ZERO)
	var head: Vector3 = Vector3(1, 2, 0)
	for ui_scale: float in [1.0, 0.8]:
		hud.scale = Vector2.ONE * ui_scale
		hud.hero_health_bar.follow_world_point(camera, head)
		var group_center: Vector2 = hud.hero_health_bar.get_global_transform_with_canvas() * HeroHealthBar.VISUAL_BOUNDS.get_center()
		check(absf(group_center.x - camera.unproject_position(head).x) < 1.0, "Experience badge and health strip stay centered as a whole over the head")
	hud.scale = Vector2.ONE
	camera.queue_free()
	var button: BattleSkillButton = hud._skill_buttons.damage
	var press: InputEventScreenTouch = InputEventScreenTouch.new()
	press.index = 2
	press.pressed = true
	press.position = button.get_global_rect().get_center()
	button._input(press)
	var wrong: InputEventScreenTouch = InputEventScreenTouch.new()
	wrong.index = 3
	wrong.pressed = false
	wrong.position = press.position
	button._input(wrong)
	check(cast_count == 0 and button._pointer == 2, "Touch ownership stolen")
	var release: InputEventScreenTouch = InputEventScreenTouch.new()
	release.index = 2
	release.pressed = false
	release.position = press.position
	button._input(release)
	check(cast_count == 1 and last_slot == "damage", "Tap skill did not dispatch")
	button._input(press)
	release.position = press.position + Vector2(0, -135)
	button._input(release)
	check(cast_count == 1, "Cancel region still dispatched cast")
	button._input(press)
	var space: InputEventKey = InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	hud._unhandled_key_input(space)
	check(attack_held, "Keyboard hold not dispatched")
	hud.show_card_choices([{"id": "attack", "name": "攻击强化", "description": "攻击 +15%", "preview": "90 → 103.5"}])
	check(not attack_held, "Opening draft left keyboard attack held")
	check(button._pointer == -99 and hud.is_modal_open() and not button.enabled, "Draft did not cancel input")
	var card: Button = hud.find_child("Card_attack", true, false)
	check(card != null, "Card choice missing")
	card.pressed.emit()
	check(selected.is_empty() and card.disabled, "Card must lock input before the selection animation")
	card.pressed.emit()
	await create_timer(0.5).timeout
	check(selected == "attack" and card.disabled, "Animated card dispatch or duplicate guard failed")
	hud.hide_battle_modal()
	check(not hud.is_modal_open() and button.enabled, "Draft close did not restore controls")
	selected = ""
	hud.show_card_choices([{"id": "health", "name": "强健", "description": "最大生命增加 20%，补充新增生命"}])
	(hud.find_child("Card_health", true, false) as Button).pressed.emit()
	hud.reset_modals()
	await create_timer(0.5).timeout
	check(selected.is_empty(), "Closing the draft must cancel a pending animation callback")
	var skill_key: InputEventKey = InputEventKey.new()
	skill_key.physical_keycode = KEY_1
	skill_key.pressed = false
	hud._unhandled_key_input(skill_key)
	check(cast_count == 1, "Orphaned key release cast a skill")
	skill_key.pressed = true
	hud._unhandled_key_input(skill_key)
	hud.set_combat_input_enabled(false)
	hud.update_battle({"hero_hp": 1100, "max_hp": 1100})
	check(not button.enabled and not hud.joystick.enabled, "Snapshot undid focus input lock")
	hud.set_combat_input_enabled(true)
	skill_key.pressed = false
	hud._unhandled_key_input(skill_key)
	check(cast_count == 1, "Focus recovery released a stale skill")
	skill_key.pressed = true
	hud._unhandled_key_input(skill_key)
	skill_key.pressed = false
	hud._unhandled_key_input(skill_key)
	check(cast_count == 2, "New post-focus key press/release did not cast")
	hud.show_result(true, 1, "victory")
	check(hud.is_modal_open(), "Result must block combat")
	hud.reset_modals()
	check(not hud.is_modal_open(), "Retry modal reset failed")
	hud.queue_free()
	await process_frame
	print("CLIMB UI: ", "PASS" if errors == 0 else "FAIL")
	quit(errors)
