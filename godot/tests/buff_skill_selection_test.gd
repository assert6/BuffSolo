extends SceneTree
## Real controls carry an equipped buff through the lobby and every battle restart path.

class MemoryProgress extends ClimbProgress:
	func _init() -> void:
		highest = 1
		records.clear()
	func complete(floor_number: int, seconds: float) -> bool:
		highest = maxi(highest, mini(floor_number + 1, 10))
		records[str(floor_number)] = seconds
		return true

const EXPECTED: Dictionary = {
	"rage": {"name": "狂暴", "cooldown": 12.0},
	"shield": {"name": "护盾", "cooldown": 10.0},
	"empower": {"name": "强化", "cooldown": 10.0},
	"regeneration": {"name": "再生", "cooldown": 15.0},
	"rapid_strikes": {"name": "速击", "cooldown": 10.0},
	"bloodlust": {"name": "渴血", "cooldown": 10.0},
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
	var original_skills: Dictionary = BattleCatalog.SKILLS.duplicate(true)
	var items: Array[Dictionary] = LobbySkillCatalog.slot_items("buff")
	_check(items.size() == 6, "The buff carousel contains exactly six implemented choices")
	for item: Dictionary in items:
		_check(EXPECTED.has(item.id) and not bool(item.get("preview", true)), "No retired mana_surge or preview-only buff remains")
	for id: String in EXPECTED:
		await _test_selection(id)
	_check(BattleCatalog.SKILLS == original_skills, "Selecting and restarting buffs never mutates immutable skill definitions")
	_check(BattleCatalog.warrior_loadout().buff == "rage", "Browsing does not overwrite the default loadout")
	_check(not paused, "All selection and result modals leave no pause lock")
	var audio := root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.7).timeout
	print("BUFF SKILL SELECTION: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _test_selection(id: String) -> void:
	var shell: GameShell = load("res://scenes/app/game.tscn").instantiate() as GameShell
	shell.progress = MemoryProgress.new()
	root.add_child(shell)
	var home: HomeLobby = shell.screen as HomeLobby
	home.set_process(false)
	home.set_motion_enabled(false)
	await process_frame
	await _click_named(home, "Nav_skills")
	var pages: LobbyPages = home.modal as LobbyPages
	var skills: LobbySkillsPage = pages.content as LobbySkillsPage
	await _click_named(skills, "SkillSlotBuff")
	for attempt: int in range(6):
		if str(skills.current_preview().id) == id:
			break
		await _click_named(skills, "NextSkill")
	_check(str(skills.current_preview().id) == id, id + ": real carousel control reaches the buff")
	_check(skills.selected_loadout.buff == id and pages.selected_loadout.buff == id and home.selected_loadout.buff == id and shell.selected_loadout.buff == id, id + ": browsing immediately selects the buff through every lobby layer")
	_check(str(LobbySkillCatalog.current_slot("buff", home.selected_profession, home.selected_loadout).name) == str(EXPECTED[id].name), id + ": current slot resolves the selected skill name")
	var slot_label: Label = skills._slot_buttons.buff.find_child("CurrentSlotName", true, false) as Label
	_check(slot_label.text == EXPECTED[id].name, id + ": the current slot's visible name updates immediately")
	_check(skills.find_child("PreviewMarker", true, false) == null, id + ": implemented buff is not marked as a future preview")
	var description: Label = skills.find_child("SkillDescription", true, false) as Label
	_check(description.get_line_count() <= 2 and description.get_visible_line_count() == description.get_line_count(), id + ": the complete description fits the two-line card")
	_check(home._skill_icons.buff.texture == LobbyPageArt.icon(id), id + ": home tablet follows the selected buff icon")
	# Cycling mobility keeps the independently selected buff.
	await _click_named(skills, "SkillSlotMobility")
	await _click_named(skills, "PreviousSkill")
	_check(skills.current_preview().id == "shadow_veil" and home.selected_loadout.mobility == "shadow_veil" and home.selected_loadout.buff == id, id + ": previous wraps to shadow veil without changing the buff")
	await _click_named(skills, "NextSkill")
	await _click_named(skills, "SkillSlotBuff")
	_check(skills.current_preview().id == id, id + ": returning to the buff slot shows its current selection")
	# A profession change must preserve the independent active loadout.
	await _click_named(pages, "PageNav_class")
	await _click_named(pages, "NextProfessionButton")
	_check(home.selected_profession == "assassin" and home.selected_loadout.buff == id, id + ": changing profession retains the loadout")
	await _click_named(pages, "CloseLobbyModalButton")
	await _click_named(home, "Nav_skills")
	pages = home.modal as LobbyPages
	skills = pages.content as LobbySkillsPage
	await _click_named(skills, "SkillSlotBuff")
	_check(skills.current_preview().id == id and skills.selected_loadout.buff == id, id + ": reopening the page restores the selected buff")
	await _click_named(pages, "CloseLobbyModalButton")
	await _click_named(home, "StartTrainingButton")
	var deadline: int = Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		if shell.screen is TrainingApp and shell.screen.is_prepared() and not shell._switching:
			break
		await process_frame
	var app: TrainingApp = shell.screen as TrainingApp
	_check(app != null and app.is_prepared(), id + ": the normal start button completes battle preparation")
	if app == null or not app.is_prepared():
		shell.queue_free()
		await process_frame
		return
	app.set_process(false)
	app.set_physics_process(false)
	app.hero.set_process(false)
	app.set_window_active(true)
	app.reset_training()
	_check(app.selected_loadout.buff == id and app.battle.loadout.buff == id and app.battle.effective_skill("buff").id == id, id + ": battle equips the lobby choice")
	_check(app.profession_id == "assassin", id + ": selected profession also reaches battle")
	_check(is_equal_approx(float(app.battle.effective_skill("buff").cooldown), float(EXPECTED[id].cooldown)), id + ": selected skill uses its real cooldown")
	var button: BattleSkillButton = app.hud._skill_buttons.buff
	_check(button.title == EXPECTED[id].name and button.icon_id == id, id + ": combat button uses the selected skill name and icon")
	await _click(button)
	_check(app.battle.snapshot().active_buffs.has(id) and float(app.battle.cooldowns.buff) > 0.0, id + ": clicking the combat button actually casts the selected buff")
	app.hud.retry_requested.emit()
	_check(app.battle.loadout.buff == id and app.battle.snapshot().active_buffs.is_empty() and is_zero_approx(float(app.battle.cooldowns.buff)), id + ": retry retains equipment while clearing live effects and cooldown")
	# Offer the real buff-haste card from a deterministic test catalog.
	app.battle.card_definitions.clear()
	for card: Dictionary in BattleCatalog.cards():
		if card.id == "buff_haste":
			app.battle.card_definitions.append(card)
	app.battle._pending_drafts = 1
	app.battle._open_draft()
	_check(app.battle.draft_options.size() == 1 and str(app.battle.draft_options[0].description).begins_with(str(EXPECTED[id].name)), id + ": real draft wording uses the equipped buff name")
	app.hud.retry_requested.emit()
	app.battle.result = "victory"
	app._update_battle()
	app.hud.next_floor_requested.emit()
	_check(app.floor_number == 2 and app.battle.floor_number == 2 and app.battle.loadout.buff == id and app.hud._skill_buttons.buff.title == EXPECTED[id].name, id + ": next floor retains the selected buff and button")
	app.hud.home_requested.emit()
	await process_frame
	await process_frame
	home = shell.screen as HomeLobby
	home.set_process(false)
	home.set_motion_enabled(false)
	_check(home.selected_loadout.buff == id and shell.selected_loadout.buff == id, id + ": returning home retains equipment")
	await _click_named(home, "Nav_skills")
	pages = home.modal as LobbyPages
	skills = pages.content as LobbySkillsPage
	await _click_named(skills, "SkillSlotBuff")
	_check(skills.current_preview().id == id, id + ": the returning lobby opens on the retained buff")
	# Input dictionaries are copied, so external mutation cannot corrupt equipment.
	var request: Dictionary = {"buff": id, "damage": "shield", "mobility": "missing"}
	home.set_loadout(request)
	request.buff = "missing"
	_check(home.selected_loadout.buff == id and home.selected_loadout.damage == "whirlwind" and home.selected_loadout.mobility == "flying_kick", id + ": invalid slots and caller mutation cannot corrupt equipment")
	shell.queue_free()
	await process_frame

func _click_named(parent: Node, child_name: String) -> void:
	var control: Control = parent.find_child(child_name, true, false) as Control
	_check(control != null, "Find real control " + child_name)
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
