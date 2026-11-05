extends SceneTree
## Equip real mobility choices through UI and verify the live application integration.

class MemoryProgress extends ClimbProgress:
	func _init() -> void:
		highest = 1
		records.clear()
	func complete(floor_number: int, seconds: float) -> bool:
		highest = maxi(highest, mini(floor_number + 1, 10))
		records[str(floor_number)] = seconds
		return true

const EXPECTED: Dictionary = {
	"flying_kick": {"name": "飞踢", "range": 4.0, "cooldown": 8.0},
	"flash": {"name": "闪现", "range": 4.0, "cooldown": 10.0},
	"shadow_step": {"name": "回溯", "range": 3.0, "cooldown": 12.0},
	"leap_strike": {"name": "跳斩", "range": 3.0, "cooldown": 10.0},
	"shadow_veil": {"name": "影遁", "range": 4.0, "cooldown": 9.0},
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
	shell.selected_loadout = {"damage": "whirlwind", "buff": "empower", "mobility": "flying_kick"}
	root.add_child(shell)
	for id: String in EXPECTED:
		await _test_selection(shell, id)
	_check(BattleCatalog.warrior_loadout().mobility == "flying_kick", "Mobility browsing does not change the global default")
	_check(not paused, "Mobility lifecycle leaves no pause lock")
	shell.queue_free()
	await process_frame
	print("MOBILITY SKILL SELECTION: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _test_selection(shell: GameShell, id: String) -> void:
	var home: HomeLobby = shell.screen as HomeLobby
	home.set_process(false)
	home.set_motion_enabled(false)
	await process_frame
	await _click_named(home, "Nav_skills")
	var pages: LobbyPages = home.modal as LobbyPages
	var skills: LobbySkillsPage = pages.content as LobbySkillsPage
	await _click_named(skills, "SkillSlotMobility")
	for attempt: int in range(6):
		if skills.current_preview().id == id:
			break
		await _click_named(skills, "NextSkill")
	_check(skills.current_preview().id == id and not bool(skills.current_preview().get("preview", true)), id + ": actual carousel offers an implemented choice")
	_check(home.selected_loadout.mobility == id and shell.selected_loadout.mobility == id and pages.selected_loadout.mobility == id, id + ": selection propagates immediately")
	_check(home.selected_loadout.buff == "empower", id + ": mobility choice preserves the independent buff slot")
	_check(skills._slot_buttons.mobility.find_child("CurrentSlotName", true, false).text == EXPECTED[id].name, id + ": visible current-slot name is correct")
	var label: Label = skills.find_child("SkillDescription", true, false) as Label
	_check(label.get_line_count() <= 2 and label.get_visible_line_count() == label.get_line_count(), id + ": complete description fits without clipping")
	_check(home._skill_icons.mobility.texture == LobbyPageArt.icon(id), id + ": home icon follows the equipped mobility")
	await _click_named(pages, "CloseLobbyModalButton")
	await _click_named(home, "StartTrainingButton")
	await process_frame
	await process_frame
	var app: TrainingApp = shell.screen as TrainingApp
	_check(app != null, id + ": normal lobby start enters the battle")
	if app == null:
		return
	app.set_process(false)
	app.set_physics_process(false)
	app.hero.set_process(false)
	app.set_window_active(true)
	app.reset_training()
	var definition: Dictionary = app.battle.effective_skill("mobility")
	_check(app.selected_loadout.mobility == id and app.battle.loadout.mobility == id and definition.id == id, id + ": real battle equips the chosen mobility")
	_check(is_equal_approx(float(definition.range), float(EXPECTED[id].range)) and is_equal_approx(float(definition.cooldown), float(EXPECTED[id].cooldown)), id + ": live range and cooldown match the design")
	_check(app.battle.loadout.buff == "empower" and app.hud._skill_buttons.mobility.title == EXPECTED[id].name, id + ": battle retains buff and displays correct mobility")
	var origin: Vector2 = app.movement.position
	var preview: Vector2 = app.battle.preview_position(Vector2.ZERO)
	await _click(app.hud._skill_buttons.mobility)
	_check(float(app.battle.cooldowns.mobility) > 0.0, id + ": real combat pointer release casts the selected skill")
	if id == "leap_strike":
		_check(app._motion_locked and bool(app.battle.snapshot().motion_locked), "Jump movement lock reaches the application immediately")
		app.movement.velocity = Vector2(99, 0)
		app._physics_process(0.1)
		_check(app.movement.velocity.is_zero_approx() and app.movement.position.distance_to(origin) <= 3.01, "Jump ignores stale movement velocity while advancing the accepted path")
		app._physics_process(0.3)
		_check(not app._motion_locked and app.movement.position.distance_to(preview) < 0.05, "Jump landing releases movement at the previewed endpoint")
	else:
		_check(app.movement.position.distance_to(preview) < 0.05, id + ": untargeted click lands at the same default-direction preview")
		_check(Vector2(app.hero.position.x, app.hero.position.z).distance_to(app.movement.position) < 0.001, id + ": teleport moves the visible hero in the same accepted-cast frame")
	if id == "shadow_veil":
		_check(app.movement.position.x < origin.x - 3.5 and float(app.battle.snapshot().hero_stealth_left) > 0.0, "Shadow veil tap preserves ZERO direction so it retreats and becomes invisible")
	app.hud.retry_requested.emit()
	_check(app.battle.loadout.mobility == id and not app._motion_locked and is_zero_approx(float(app.battle.cooldowns.mobility)), id + ": retry keeps equipment and clears motion/cooldown")
	if id == "shadow_veil":
		app.battle.result = "victory"
		app._update_battle()
		app.hud.next_floor_requested.emit()
		_check(app.floor_number == 2 and app.battle.loadout.mobility == id and app.battle.loadout.buff == "empower", "Next floor retains the independent mobility and buff choices")
	app.hud.home_requested.emit()
	await process_frame
	await process_frame
	home = shell.screen as HomeLobby
	home.set_process(false)
	home.set_motion_enabled(false)
	_check(home.selected_loadout.mobility == id and home.selected_loadout.buff == "empower", id + ": return home keeps both equipped choices")
	await _click_named(home, "Nav_skills")
	pages = home.modal as LobbyPages
	skills = pages.content as LobbySkillsPage
	await _click_named(skills, "SkillSlotMobility")
	_check(skills.current_preview().id == id, id + ": reopening mobility starts at the actual equipment")
	# With roll removed, the carousel wraps directly to the first implemented skill.
	if id == "shadow_veil":
		await _click_named(skills, "NextSkill")
		_check(skills.current_preview().id == "flying_kick" and home.selected_loadout.mobility == "flying_kick", "Shadow veil next wraps directly to flying kick and equips it")
	await _click_named(pages, "CloseLobbyModalButton")

func _click_named(parent: Node, name: String) -> void:
	var control: Control = parent.find_child(name, true, false) as Control
	_check(control != null, "Find real control " + name)
	if control != null:
		await _click(control)

func _click(control: Control) -> void:
	var point: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame
