extends SceneTree
## Damage selection plus real ground-aim controls, application transforms and accepted casts.

class MemoryProgress extends ClimbProgress:
	func _init() -> void:
		highest = 1
		records.clear()
	func complete(floor_number: int, seconds: float) -> bool:
		highest = maxi(highest, mini(floor_number + 1, 10))
		records[str(floor_number)] = seconds
		return true

const EXPECTED: Dictionary = {
	"whirlwind": {"name": "旋风斩", "cooldown": 6.0, "shape": "circle"},
	"fireball": {"name": "火球术", "cooldown": 5.0, "shape": "line"},
	"chain_lightning": {"name": "闪电链", "cooldown": 8.0, "shape": "chain"},
	"plague": {"name": "毒疫", "cooldown": 8.0, "shape": "ground"},
	"earth_slash": {"name": "地裂斩", "cooldown": 8.0, "shape": "cone"},
}
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var shell: GameShell = load("res://scenes/app/game.tscn").instantiate() as GameShell
	shell.progress = MemoryProgress.new()
	shell.selected_loadout = {"damage": "whirlwind", "buff": "empower", "mobility": "shadow_step"}
	root.add_child(shell)
	for id: String in EXPECTED:
		await _selection(shell, id)
	shell.queue_free()
	await process_frame
	await _plague_aiming()
	_check(BattleCatalog.warrior_loadout().damage == "whirlwind" and not paused, "Damage selection leaves global defaults and pause state intact")
	await create_timer(0.3).timeout
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.1).timeout
	print("DAMAGE SKILL SELECTION: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _selection(shell: GameShell, id: String) -> void:
	var home: HomeLobby = shell.screen as HomeLobby
	home.set_process(false)
	home.set_motion_enabled(false)
	await process_frame
	await _click_named(home, "Nav_skills")
	var pages: LobbyPages = home.modal as LobbyPages
	var skills: LobbySkillsPage = pages.content as LobbySkillsPage
	for attempt: int in range(6):
		if skills.current_preview().id == id:
			break
		await _click_named(skills, "NextSkill")
	_check(skills.current_preview().id == id and not bool(skills.current_preview().get("preview", true)), id + ": real carousel reaches an implemented damage skill")
	_check(home.selected_loadout.damage == id and pages.selected_loadout.damage == id and shell.selected_loadout.damage == id, id + ": browsing equips through the complete lobby pipeline")
	_check(home.selected_loadout.buff == "empower" and home.selected_loadout.mobility == "shadow_step", id + ": damage selection preserves both other slots")
	_check(skills._slot_buttons.damage.find_child("CurrentSlotName", true, false).text == EXPECTED[id].name and home._skill_icons.damage.texture == LobbyPageArt.icon(id), id + ": current-slot text and home icon follow equipment")
	var label: Label = skills.find_child("SkillDescription", true, false) as Label
	_check(label.get_line_count() <= 2 and label.get_visible_line_count() == label.get_line_count(), id + ": description remains completely visible")
	await _click_named(pages, "CloseLobbyModalButton")
	await _click_named(home, "Nav_skills")
	pages = home.modal as LobbyPages
	skills = pages.content as LobbySkillsPage
	_check(skills.current_preview().id == id, id + ": reopening the default damage page shows the actual selected skill")
	await _click_named(pages, "CloseLobbyModalButton")
	await _click_named(home, "StartTrainingButton")
	# Production startup now warms resources over several frames under a cover.
	var deadline: int = Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		if shell.screen is TrainingApp and shell.screen.is_prepared() and not shell._switching:
			break
		await process_frame
	var app: TrainingApp = shell.screen as TrainingApp
	_check(app != null and app.is_prepared(), id + ": normal start finishes battle preparation")
	if app == null or not app.is_prepared():
		return
	_freeze(app)
	app.reset_training()
	var target: Dictionary = _target(app, Vector2(1.5, 0))
	var button: BattleSkillButton = app.hud._skill_buttons.damage
	_check(app.battle.loadout.damage == id and app.selected_loadout.damage == id and button.title == EXPECTED[id].name and button.icon_id == id, id + ": authoritative battle and combat button equip the same skill")
	_check(is_equal_approx(float(app.battle.effective_skill("damage").cooldown), float(EXPECTED[id].cooldown)), id + ": equipped skill uses the correct real cooldown")
	_check(button.distance_aim == (id == "plague"), id + ": only ground-target skills preserve drag distance")
	await _click(button)
	_check(float(app.battle.cooldowns.damage) > 0.0, id + ": real pointer release starts an accepted cast")
	app.hud.joystick.axis = Vector2.RIGHT
	app._physics_process(0.2)
	_check(app.battle._pending_cast.is_empty() and float(app.battle.cooldowns.damage) > 0.0, id + ": movement does not cancel the accepted damage skill")
	app.hud.joystick.axis = Vector2.ZERO
	app._physics_process(0.6)
	_check(float(target.hp) < float(target.max_hp), id + ": the selected skill causes real target damage")
	app.hud.retry_requested.emit()
	_check(app.battle.loadout.damage == id and is_zero_approx(float(app.battle.cooldowns.damage)), id + ": retry retains equipment and resets cooldown")
	app.battle.result = "victory"
	app._update_battle()
	var next_floor: int = app.floor_number + 1
	app.hud.next_floor_requested.emit()
	_check(app.battle.loadout.damage == id and app.battle.floor_number == next_floor and app.hud._skill_buttons.damage.icon_id == id, id + ": next floor retains the chosen damage skill")
	app.hud.home_requested.emit()
	await process_frame
	await process_frame
	home = shell.screen as HomeLobby
	home.set_process(false)
	home.set_motion_enabled(false)
	_check(home.selected_loadout.damage == id, id + ": return home retains the damage choice")
	# Previous/next traverses only implemented damage skills after removing ice arrow.
	if id == "fireball":
		await _click_named(home, "Nav_skills")
		pages = home.modal as LobbyPages
		skills = pages.content as LobbySkillsPage
		await _click_named(skills, "PreviousSkill")
		_check(skills.current_preview().id == "whirlwind" and home.selected_loadout.damage == "whirlwind", "Fireball previous selects whirlwind without an ice-arrow placeholder")
		await _click_named(skills, "NextSkill")
		_check(skills.current_preview().id == "fireball" and home.selected_loadout.damage == "fireball", "Whirlwind next selects fireball directly")
		await _click_named(pages, "CloseLobbyModalButton")

func _plague_aiming() -> void:
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	app.visual_style = "fresh_adventure"
	app.progress = MemoryProgress.new()
	app.selected_loadout = {"damage": "plague", "buff": "empower", "mobility": "shadow_step"}
	root.add_child(app)
	_freeze(app)
	await process_frame
	for ratio: float in [0.25, 0.75, 1.5]:
		app.reset_training()
		var button: BattleSkillButton = app.hud._skill_buttons.damage
		var center: Vector2 = button.get_global_rect().get_center()
		var screen_axis: Vector2 = _world_right_on_screen(app)
		var point: Vector2 = center + screen_axis * (90.0 * ratio)
		_mouse_button(center, true)
		_mouse_motion(point)
		var world_aim: Vector2 = app._screen_skill_direction("damage", app._aim_direction)
		var preview: Dictionary = app.battle.preview_skill("damage", world_aim)
		_check(is_equal_approx(world_aim.length(), minf(1.0, ratio)), "Application screen-to-world conversion preserves the ground-distance ratio")
		_check(is_equal_approx(Vector2(preview.origin).distance_to(preview.endpoint), 8.0 * minf(1.0, ratio)), "Ground preview supports near, far and clamped maximum distance")
		_mouse_button(point, false)
		app._physics_process(0.16)
		var areas: Array = app.battle.snapshot().areas
		_check(areas.size() == 1 and Vector2(areas[0].position).distance_to(preview.endpoint) < 0.001, "Accepted plague area lands at exactly the displayed preview point")
	app.reset_training()
	var smart_target: Dictionary = _target(app, Vector2(3.0, 0.7))
	var smart_point: Vector2 = smart_target.position
	var ground_button: BattleSkillButton = app.hud._skill_buttons.damage
	await _click(ground_button)
	app._physics_process(0.16)
	_check(Vector2(app.battle.snapshot().areas[0].position).distance_to(smart_point) < 0.001, "Tap without dragging targets the nearby enemy's accepted position")
	app.reset_training()
	smart_target = _target(app, Vector2(2.0, -0.5))
	smart_point = smart_target.position
	_mouse_motion(app.camera.unproject_position(Vector3(smart_point.x, 0, smart_point.y)))
	_key(KEY_1, true)
	_check(app._aim_slot == "damage", "Keyboard press previews the ground skill at the mouse")
	_key(KEY_1, false)
	app._physics_process(0.16)
	_check(Vector2(app.battle.snapshot().areas[0].position).distance_to(smart_point) < 0.001, "Keyboard release casts at the cursor's ground location")
	app.reset_training()
	ground_button = app.hud._skill_buttons.damage
	var origin: Vector2 = ground_button.get_global_rect().get_center()
	_mouse_button(origin, true)
	_mouse_motion(origin + Vector2(0, -135))
	_mouse_button(origin + Vector2(0, -135), false)
	_check(app._aim_slot.is_empty() and is_zero_approx(float(app.battle.cooldowns.damage)), "Cancel-region release creates no area and consumes no cooldown")
	_mouse_button(origin, true)
	_mouse_motion(origin + Vector2(30, 0))
	app.set_window_active(false)
	_mouse_button(origin + Vector2(30, 0), false)
	app.set_window_active(true)
	_check(app._aim_slot.is_empty() and is_zero_approx(float(app.battle.cooldowns.damage)), "Focus loss discards a pending ground target and stale release")
	_key(KEY_1, false)
	_check(is_zero_approx(float(app.battle.cooldowns.damage)), "A key release without a prior press cannot cast")
	app.queue_free()
	await process_frame

func _freeze(app: TrainingApp) -> void:
	app.set_process(false)
	app.set_physics_process(false)
	app.hero.set_process(false)
	app.battle_view.set_process(false)
	app.battle_view.vfx.set_process(false)
	app.set_window_active(true)

func _target(app: TrainingApp, offset: Vector2) -> Dictionary:
	var target: Dictionary = app.battle._spawn("melee", 1, app.battle.hero_position + offset, 10000.0, 0.0, 0.32, 0.9)
	target.cooldown = 100.0
	app._update_battle()
	return target

func _world_right_on_screen(app: TrainingApp) -> Vector2:
	var foot: Vector3 = Vector3(app.movement.position.x, 0, app.movement.position.y)
	return (app.camera.unproject_position(foot + Vector3.RIGHT) - app.camera.unproject_position(foot)).normalized()

func _click_named(parent: Node, name: String) -> void:
	var control: Control = parent.find_child(name, true, false) as Control
	_check(control != null, "Find real control " + name)
	if control != null:
		await _click(control)

func _click(control: Control) -> void:
	var point: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	_mouse_motion(point)
	_mouse_button(point, true)
	_mouse_button(point, false)
	await process_frame

func _mouse_button(point: Vector2, down: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.position = point
	event.global_position = point
	event.pressed = down
	root.push_input(event, true)

func _mouse_motion(point: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _key(code: int, down: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event, true)
