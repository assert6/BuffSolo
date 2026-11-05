extends SceneTree
## Real lobby-to-battle selection and lifecycle, without writing the player's progress file.

class MemoryProgress extends ClimbProgress:
	func _init() -> void:
		highest = 1
		records.clear()

	func complete(floor_number: int, seconds: float) -> bool:
		highest = maxi(highest, mini(floor_number + 1, 10))
		records[str(floor_number)] = seconds
		return true

const EXPECTED: Dictionary = {
	"warrior": {"model": "Knight.glb", "max_hp": 1100.0, "attack": 90.0, "armor": 80.0, "attack_speed": 1.0, "move_speed": 4.0, "basic_range": 1.8},
	"assassin": {"model": "Rogue.glb", "max_hp": 800.0, "attack": 105.0, "armor": 50.0, "attack_speed": 1.15, "move_speed": 4.4, "basic_range": 1.8},
	"mage": {"model": "Mage.glb", "max_hp": 850.0, "attack": 95.0, "armor": 50.0, "attack_speed": 0.9, "move_speed": 4.0, "basic_range": 6.0},
	"archer": {"model": "Ranger.glb", "max_hp": 900.0, "attack": 85.0, "armor": 60.0, "attack_speed": 1.25, "move_speed": 4.1, "basic_range": 6.5},
}

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok:
		print("PASS ", message)
	else:
		failures += 1
		push_error(message)


func _run() -> void:
	var original_skills: Dictionary = BattleCatalog.SKILLS.duplicate(true)
	var original_cards: Array[Dictionary] = BattleCatalog.cards()
	for id: String in EXPECTED:
		await _test_profession(id)
	_check(BattleCatalog.SKILLS == original_skills and BattleCatalog.cards() == original_cards, "Selecting and replaying professions does not mutate shared skill or card definitions")
	_check(not paused, "Profession lifecycle checks leave no global pause lock")
	print("Profession selection: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _test_profession(id: String) -> void:
	var shell: GameShell = load("res://scenes/app/game.tscn").instantiate() as GameShell
	shell.progress = MemoryProgress.new()
	root.add_child(shell)
	var home: HomeLobby = shell.screen as HomeLobby
	home.set_process(false)
	home.set_motion_enabled(false)
	home.open_info(&"class")
	var pages: LobbyPages = home.modal as LobbyPages
	var professions: LobbyProfessionPage = pages.content as LobbyProfessionPage
	for _step: int in range(4):
		if professions.selected_profession == id:
			break
		_press(professions, "NextProfessionButton")
	_check(professions.selected_profession == id and home.selected_profession == id and pages.selected_profession == id, id + ": the actual profession arrow immediately updates the selected character")
	_check(home._profession_label.text == str(ProfessionCatalog.definition(id).name), id + ": the home profession label follows selection")
	_check(_home_skill_icons_match(home), id + ": home skill icons show the equipped damage, buff and mobility skills")
	_check(professions.presentation.profession_id == id and professions.presentation.knight.actor.model.scene_file_path.ends_with(str(EXPECTED[id].model)), id + ": profession selection displays the matching model")
	_press(pages, "CloseLobbyModalButton")
	_check(home.presentation.profession_id == id and home.presentation.knight.actor.character_id == id, id + ": returning to the home shows the selected model")
	home.open_info(&"class")
	professions = (home.modal as LobbyPages).content as LobbyProfessionPage
	_check(professions.selected_profession == id and professions.preview_profession == id, id + ": reopening the profession page retains the selection")
	home.close_modal()

	home.open_info(&"skills")
	var skills: LobbySkillsPage = (home.modal as LobbyPages).content as LobbySkillsPage
	_press(skills, "SkillSlotPassive")
	var definition: Dictionary = ProfessionCatalog.definition(id)
	_check(str(skills.current_preview().name) == str(definition.passive), id + ": the skill page shows the selected profession's passive")
	_press(skills, "SkillSlotDamage")
	_press(skills, "NextSkill")
	_check(str(skills.current_preview().id) != "whirlwind", id + ": future active skills can still be browsed")
	home.close_modal()
	_check(_home_skill_icons_match(home), id + ": browsing an available skill updates the equipped home icon")
	var equipped_loadout: Dictionary = home.selected_loadout.duplicate(true)
	home.enter_training()
	await process_frame
	await process_frame
	var app: TrainingApp = shell.screen as TrainingApp
	_check(app != null, id + ": the normal lobby start action creates a battle")
	if app == null:
		shell.queue_free()
		await process_frame
		return
	app.set_physics_process(false)
	app.set_process(false)
	app.hero.set_process(false)
	app.set_window_active(true)
	_check(shell.selected_profession == id and app.profession_id == id and app.battle.profession_id == id, id + ": shell, scene and authoritative battle agree on the profession")
	_check(_matching_model(app, id), id + ": the actual combat hero uses the selected KayKit model")
	for stat: String in ["max_hp", "attack", "armor", "attack_speed", "move_speed", "basic_range"]:
		_check(is_equal_approx(float(app.battle.stats.get(stat, -1.0)), float(EXPECTED[id][stat])), "%s: live %s uses the profession's design value" % [id, stat])
	_check(is_equal_approx(app.battle.max_hp, float(EXPECTED[id].max_hp)) and is_equal_approx(app.runtime_settings.move_speed, float(EXPECTED[id].move_speed)), id + ": real health and movement configuration use profession attributes")
	_check(app.battle.loadout == equipped_loadout and app.battle.effective_skill("damage").id == equipped_loadout.damage and app.battle.effective_skill("buff").id == equipped_loadout.buff and app.battle.effective_skill("mobility").id == equipped_loadout.mobility, id + ": the selected skills enter combat")
	_check(app.battle.modifiers.counts.is_empty() and app.battle.level == 1, id + ": new battle starts without borrowed progression or catalog rewards")
	_check(app.hud.hero_health_bar._profession_id == id, id + ": overhead health tracks the selected profession")
	_check(app.hud.hero_health_bar._level_label.text == "1", id + ": the overhead badge shows the starting level")
	app.hud.hero_health_bar.set_level(2)
	_check(app.hud.hero_health_bar._level_label.text == "2" and app.hud.hero_health_bar._profession_id == id, id + ": single-argument level updates preserve the profession")
	app.hud.update_battle(app.battle.snapshot())

	# A genuine result button resets run state while retaining the selected profession.
	app.battle.level = 3
	app.battle.hero_hp = 50.0
	app.battle.modifiers.counts["attack"] = 1
	app.battle.result = "timeout"
	app._update_battle()
	_check(_matching_labels(app, str(definition.name), 3), id + ": level changes update both profession labels from the battle snapshot")
	_check(paused and app.hud._battle_modal_kind == "result", id + ": ending the battle opens a real result panel")
	_press_text(app.hud, "重试本层")
	_check(not paused and app.battle.profession_id == id and app.profession_id == id and app.battle.level == 1 and app.battle.modifiers.counts.is_empty() and is_equal_approx(app.battle.hero_hp, float(EXPECTED[id].max_hp)), id + ": retry retains the profession but resets health, level and upgrades")
	_check(_matching_model(app, id), id + ": retry retains the selected model")
	_check(_matching_labels(app, str(definition.name), 1), id + ": retry resets both labels to level one without reverting the profession")

	app.battle.result = "victory"
	app._update_battle()
	_press_text(app.hud, "挑战下一层")
	_check(app.floor_number == 2 and app.battle.floor_number == 2 and app.battle.profession_id == id and app.battle.level == 1 and app.battle.modifiers.counts.is_empty() and is_equal_approx(app.battle.max_hp, float(EXPECTED[id].max_hp)), id + ": the next floor retains profession attributes without carrying run upgrades")
	_check(_matching_model(app, id), id + ": next-floor reset retains the selected model")
	_check(_matching_labels(app, str(definition.name), 1), id + ": next floor retains the profession on HUD and overhead labels")
	_press(app.hud, "BattlePauseButton")
	_check(paused and app.hud._manual_pause, id + ": the battle pause button opens the pause menu")
	_press_text(app.hud, "重试本层")
	_check(not paused and app.floor_number == 2 and app.battle.result.is_empty(), id + ": retry remains available from the pause menu")
	_press(app.hud, "BattlePauseButton")
	_press(app.hud, "ReturnHomeButton")
	await process_frame
	await process_frame
	var returned: HomeLobby = shell.screen as HomeLobby
	_check(returned != null and not paused, id + ": the pause-menu return restores a usable home")
	if returned != null:
		returned.set_process(false)
		returned.set_motion_enabled(false)
		_check(returned.selected_profession == id and shell.selected_profession == id and returned.presentation.profession_id == id and returned.presentation.knight.actor.character_id == id, id + ": returning from combat retains the profession and matching home model")
		_check(returned._profession_label.text == str(definition.name), id + ": returning from combat shows the selected profession on the home label")
		_check(_home_skill_icons_match(returned), id + ": returning from combat restores the equipped skill icons")
		returned.open_info(&"class")
		var selected: LobbyProfessionPage = (returned.modal as LobbyPages).content as LobbyProfessionPage
		_check(selected.selected_profession == id and selected.preview_profession == id, id + ": the profession page also retains selection after a complete battle lifecycle")
		returned.close_modal()
	shell.queue_free()
	await process_frame


func _matching_model(app: TrainingApp, id: String) -> bool:
	return app.hero.profession_id == id and is_instance_valid(app.hero._kaykit) and app.hero._kaykit.character_id == id and app.hero._kaykit.model.scene_file_path.ends_with(str(EXPECTED[id].model))


func _home_skill_icons_match(home: HomeLobby) -> bool:
	for slot: String in ["damage", "buff", "mobility"]:
		var skill: Dictionary = LobbySkillCatalog.current_slot(slot, home.selected_profession, home.selected_loadout)
		var icon: TextureRect = home._skill_icons.get(slot) as TextureRect
		if not is_instance_valid(icon) or icon.texture != LobbyPageArt.icon(str(skill.icon)):
			return false
	return true


func _matching_labels(app: TrainingApp, profession_name: String, level: int) -> bool:
	return ProfessionCatalog.definition(app.hud.hero_health_bar._profession_id).name == profession_name and app.hud.hero_health_bar._level_label.text == str(level)


func _press(parent: Node, node_name: String) -> void:
	var button: Button = parent.find_child(node_name, true, false) as Button
	if button == null:
		_check(false, "Missing real UI button: " + node_name)
		return
	button.pressed.emit()


func _press_text(parent: Node, text: String) -> void:
	for button: Button in parent.find_children("*", "Button", true, false):
		if button.text == text and button.is_visible_in_tree():
			button.pressed.emit()
			return
	_check(false, "Missing visible result action: " + text)
