extends SceneTree
## Real profession/buff selection alongside future skill previews and card browsing.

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
	var catalog_before: Array[Dictionary] = BattleCatalog.cards()
	var skills_before: Dictionary = BattleCatalog.SKILLS.duplicate(true)
	var loadout_before: Dictionary = BattleCatalog.warrior_loadout()
	var shell: GameShell = load("res://scenes/app/game.tscn").instantiate() as GameShell
	root.add_child(shell)
	var home: HomeLobby = shell.screen as HomeLobby
	home.set_process(false)
	home.set_motion_enabled(true)
	home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var forest: TextureRect = _forest(home)
	_check(forest != null, "The real lobby has its forest backdrop before opening a page")
	var forest_id: int = forest.get_instance_id() if forest != null else 0
	_press(home, "Nav_cards")
	var pages: LobbyPages = home.modal as LobbyPages
	_check(pages != null and pages.active_section == &"cards", "The home catalog button opens the shared page shell")
	if pages == null:
		shell.queue_free()
		await process_frame
		quit(1)
		return
	var shell_id: int = pages.get_instance_id()
	var title_plate: Node = pages.find_child("TitlePlate", true, false)
	var title: Label = pages.find_child("PageTitle", true, false) as Label
	var return_art: Node = pages.find_child("ReturnButtonArt", true, false)
	var navigation: Node = pages.find_child("PageNavigation", true, false)
	_check(title_plate != null and title != null and return_art != null and navigation != null, "The page has one shared title, return artwork and bottom navigation")
	var title_texture: Texture2D = _texture(title_plate)
	var return_texture: Texture2D = _texture(return_art)
	_check(title_texture != null and return_texture != null, "Shared title and return controls use the approved textured artwork")
	_check(not _visible(home, "ChallengePanel") and not _visible(home, "LobbySkillsPanel") and not _visible(home, "StartTrainingButton"), "Opening a page hides the home interaction panels")
	_check(forest != null and forest.is_visible_in_tree(), "The same forest remains visible behind the content page")
	home.enter_training()
	_check(shell.screen == home and not home._entering, "A page blocks the underlying start action")
	_test_cards(home, pages)
	var cached_cards: LobbyCardsPage = pages.content as LobbyCardsPage
	cached_cards.browse(1)
	var hidden_card_positions: Array[Vector2] = _card_positions(cached_cards)

	_press(pages, "PageNav_skills")
	_check(home.modal == pages and pages.active_section == &"skills" and pages.content is LobbySkillsPage, "Bottom navigation swaps content inside the existing shell")
	pages.advance(0.4)
	_check(not cached_cards.is_visible_in_tree() and _positions_equal(_card_positions(cached_cards), hidden_card_positions), "Switching tabs stops the cached catalog without advancing its hidden animation")
	_test_skills(pages.content as LobbySkillsPage)
	_check(_texture(pages.find_child("TitlePlate", true, false)) == title_texture and _texture(pages.find_child("ReturnButtonArt", true, false)) == return_texture, "Skills reuse the same title and return textures")
	_press(pages, "PageNav_cards")
	_check(pages.content == cached_cards and cached_cards.page_index == 1 and _positions_equal(_card_positions(cached_cards), hidden_card_positions), "Returning to the catalog preserves its page and paused phase")

	_press(pages, "PageNav_class")
	_check(pages.active_section == &"class" and pages.content is LobbyProfessionPage, "The profession tab opens its real content page")
	await _test_professions(home, pages, pages.content as LobbyProfessionPage)
	_check(pages.get_instance_id() == shell_id and pages.find_child("TitlePlate", true, false) == title_plate and pages.find_child("PageNavigation", true, false) == navigation, "All three pages retain the original shell nodes")
	_check(_texture(pages.find_child("TitlePlate", true, false)) == title_texture and _texture(pages.find_child("ReturnButtonArt", true, false)) == return_texture, "Profession uses the same shared header artwork")
	_check(_forest(home).get_instance_id() == forest_id, "Navigating all three pages never reconstructs the forest")
	_check(BattleCatalog.cards() == catalog_before and BattleCatalog.SKILLS == skills_before and BattleCatalog.warrior_loadout() == loadout_before, "Browsing every catalog preserves immutable combat definitions and warrior loadout")

	_press(pages, "CloseLobbyModalButton")
	_check(not is_instance_valid(home.modal) and _visible(home, "ChallengePanel") and _visible(home, "LobbySkillsPanel") and _visible(home, "StartTrainingButton"), "Return closes the page and restores the original home controls")
	_check(_forest(home).get_instance_id() == forest_id, "Returning preserves the original forest node")
	home.open_info(&"skills")
	var escape: InputEventKey = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	home._unhandled_key_input(escape)
	_check(not is_instance_valid(home.modal) and _visible(home, "StartTrainingButton"), "Escape returns from a content page and restores the home")

	# Choosing a profession applies immediately; future skill previews remain read-only.
	home.open_info(&"class")
	((home.modal as LobbyPages).content as LobbyProfessionPage).show_profession("mage")
	home.close_modal()
	_check(home.selected_profession == "mage" and home.presentation.profession_id == "mage" and home.presentation.knight.actor.character_id == "mage", "Returning from profession selection updates the actual home character")
	var selected_loadout: Dictionary = home.selected_loadout.duplicate(true)
	home.set_motion_enabled(false)
	home.enter_training()
	for _frame: int in range(360):
		await process_frame
		if shell.screen is TrainingApp and (shell.screen as TrainingApp).is_prepared() and not shell._switching:
			break
	var app: TrainingApp = shell.screen as TrainingApp
	_check(app != null, "The normal start action still enters a playable battle after browsing")
	if app != null:
		app.set_physics_process(false)
		app.set_process(false)
		_check(app.profession_id == "mage" and app.battle.profession_id == "mage" and app.battle.loadout == selected_loadout and app.battle.loadout.buff == "shield" and is_equal_approx(app.battle.max_hp, 850.0) and is_equal_approx(float(app.battle.stats.attack), 95.0), "Selected mage enters combat with its own attributes and the selected buff")
		_check(app.battle.modifiers.counts.is_empty() and app.battle.draft_options.is_empty() and app.battle.level == 1, "Catalog card presses grant no upgrades, levels or pending draft to the battle")
	shell.queue_free()
	await process_frame
	_check(not paused, "Closing the integration flow leaves no global pause lock")
	print("Lobby pages: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _test_cards(home: HomeLobby, pages: LobbyPages) -> void:
	var cards: LobbyCardsPage = pages.content as LobbyCardsPage
	_check(cards != null, "Catalog content is the three-card browsing page")
	if cards == null:
		return
	var first: Array[String] = _card_ids(cards)
	_check(first == ["basic_damage", "move_speed", "mobility_haste"], "The first catalog group matches the approved sword, boots and dash cards")
	_check("位移技能冷却缩短30%" in "".join(_label_texts(cards)).replace(" ", ""), "Lobby cards display generic skill categories")
	_check("飞踢冷却缩短30%" not in "".join(_label_texts(cards)).replace(" ", ""), "Lobby card descriptions do not resolve equipped skill names")
	var expected: Dictionary = {}
	for definition: Dictionary in BattleCatalog.cards():
		expected[str(definition.id)] = str(definition.description)
	_check(expected.size() == 14 and not expected.has("shield") and not expected.has("burn") and cards.page_count() == 5, "The catalog contains fourteen cards over five pages without the removed shield or burn cards")
	var seen: Array[String] = []
	var descriptions_match: bool = true
	var read_only: bool = true
	for _page: int in range(cards.page_count()):
		var current: Array[Dictionary] = cards.visible_cards()
		for definition: Dictionary in current:
			var id: String = str(definition.id)
			seen.append(id)
			var card: RuneUpgradeCard = cards.find_child("Card_" + id, true, false) as RuneUpgradeCard
			descriptions_match = descriptions_match and card != null and str(expected.get(id, "")) in _label_texts(card)
			read_only = read_only and card != null and card.disabled and card.focus_mode == Control.FOCUS_NONE and card.mouse_filter == Control.MOUSE_FILTER_IGNORE and card.get_signal_connection_list("pressed").is_empty()
			if card != null:
				card.pressed.emit()
		_press(cards, "NextCards")
	var unique: Dictionary = {}
	for id: String in seen:
		unique[id] = true
	_check(seen.size() == expected.size() and unique.size() == expected.size(), "One full arrow cycle exposes every current catalog card exactly once")
	_check(cards.page_index == 0 and _card_ids(cards) == first, "Forward navigation wraps from the final group to the first")
	_check(descriptions_match, "Every rendered card description comes from the real combat catalog")
	_check(read_only, "Catalog cards have no selection input or upgrade callback")
	_press(cards, "PreviousCards")
	_check(cards.page_index == cards.page_count() - 1, "Previous wraps from the first group to the final group")
	_press(cards, "NextCards")
	var visible_copy: Array[Dictionary] = cards.visible_cards()
	visible_copy[0].description = "changed outside the page"
	_check(cards.visible_cards()[0].description != visible_copy[0].description and BattleCatalog.cards()[0].description != visible_copy[0].description, "Consumers cannot mutate the displayed or shared catalog through a returned preview")

	var start_positions: Array[Vector2] = _card_positions(cards)
	pages.advance(0.25)
	_check(_card_positions(cards) != start_positions, "The live page shell advances the floating card motion")
	var initial: Array[Vector2] = _card_positions(cards)
	for _cycle: int in range(60):
		pages.advance(3.0)
	_check(_positions_equal(_card_positions(cards), initial), "Sixty complete breathing cycles return to the same positions without drift")
	var lows: Array[float] = [INF, INF, INF]
	var highs: Array[float] = [-INF, -INF, -INF]
	for _sample: int in range(24):
		pages.advance(0.125)
		var positions: Array[Vector2] = _card_positions(cards)
		for index: int in range(positions.size()):
			lows[index] = minf(lows[index], positions[index].y)
			highs[index] = maxf(highs[index], positions[index].y)
	var bounded: bool = true
	for index: int in range(3):
		bounded = bounded and highs[index] - lows[index] >= 10.0 and highs[index] - lows[index] <= 14.1
	_check(bounded, "Each card floats through a subtle 5–7 pixel amplitude")
	var phases: Array[Vector2] = _card_positions(cards)
	_check(is_equal_approx(phases[0].y, phases[1].y) and is_equal_approx(phases[1].y, phases[2].y), "All three cards float together in the same phase")

	home.set_motion_enabled(false)
	var frozen: Array[Vector2] = _card_positions(cards)
	pages.advance(0.4)
	_check(_positions_equal(_card_positions(cards), frozen), "The home motion preference freezes catalog motion")
	home.set_motion_enabled(true)
	pages.advance(0.2)
	_check(not _positions_equal(_card_positions(cards), frozen), "Re-enabling motion resumes the existing card phase")
	home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	frozen = _card_positions(cards)
	pages.advance(0.4)
	_check(_positions_equal(_card_positions(cards), frozen), "Losing application focus freezes the page motion")
	home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	pages.advance(0.2)
	_check(not _positions_equal(_card_positions(cards), frozen), "Regaining focus resumes page motion")
	paused = true
	frozen = _card_positions(cards)
	pages.advance(0.4)
	paused = false
	_check(_positions_equal(_card_positions(cards), frozen), "A paused scene cannot advance card animation even through an explicit tick")
	cards.hide()
	pages.advance(0.4)
	_check(_positions_equal(_card_positions(cards), frozen), "Hidden content stops floating")
	cards.show()
	pages.advance(0.2)
	var resumed: bool = not _positions_equal(_card_positions(cards), frozen)
	# Synchronous sine motion can revisit the same height across its turning point.
	pages.advance(0.2)
	_check(resumed or not _positions_equal(_card_positions(cards), frozen), "Showing the page resumes its frozen motion")


func _test_skills(skills: LobbySkillsPage) -> void:
	_check(skills != null, "Skill navigation creates the browsable skill content")
	if skills == null:
		return
	_check(str(skills.current_preview().id) == "whirlwind", "Skill page initially previews the current damage skill")
	var numbers: Array[String] = _label_texts(skills)
	_check("150% 攻击力" in numbers and "半径 2.5 码  ·  冷却 6 秒" in numbers, "Whirlwind shows the real coefficient, radius and cooldown")
	_press(skills, "NextSkill")
	_check(str(skills.current_preview().id) == "fireball" and skills.selected_loadout.damage == "fireball" and "火球术" in _label_texts(skills.find_child("CurrentSkillSlots", true, false)), "Browsing an implemented damage skill immediately equips it in the current slot")
	_press(skills, "SkillSlotBuff")
	_check(str(skills.current_preview().id) == "rage", "The buff slot browses its own current skill")
	_press(skills, "NextSkill")
	_check(str(skills.current_preview().id) == "shield" and skills.selected_loadout.buff == "shield" and "护盾" in _label_texts(skills.find_child("CurrentSkillSlots", true, false)), "Browsing an implemented buff immediately equips it in the current slot")
	_press(skills, "SkillSlotMobility")
	_check(str(skills.current_preview().id) == "flying_kick", "The mobility slot begins with the real equipped kick")
	_press(skills, "NextSkill")
	_check(str(skills.current_preview().id) == "flash" and skills.selected_loadout.mobility == "flash" and "闪现" in _label_texts(skills.find_child("CurrentSkillSlots", true, false)), "Browsing an implemented mobility skill immediately equips it in the current slot")
	_press(skills, "SkillSlotPassive")
	_check(str(skills.current_preview().name) == "嗜血" and (skills.find_child("NextSkill", true, false) as Button).disabled, "The passive slot shows the warrior's blood recovery without fictitious alternatives")
	_press(skills, "SkillSlotDamage")
	_check(str(skills.current_preview().id) == "fireball", "Switching slots preserves the independent browsing position")


func _test_professions(home: HomeLobby, pages: LobbyPages, professions: LobbyProfessionPage) -> void:
	_check(professions != null and professions.preview_profession == "warrior" and professions.presentation.visible, "Profession browsing begins with the real warrior model")
	if professions == null:
		return
	var actor: KayKitCharacter = professions.presentation.knight.actor
	var actor_id: int = actor.get_instance_id()
	var expected_models: Dictionary = {"assassin": "Rogue.glb", "mage": "Mage.glb", "archer": "Ranger.glb"}
	var seen: Dictionary = {professions.preview_profession: true}
	var selection_applies: bool = true
	for _index: int in range(3):
		var old_model: WeakRef = weakref(actor.model)
		_press(professions, "NextProfessionButton")
		await process_frame
		seen[professions.preview_profession] = true
		var id: String = professions.preview_profession
		selection_applies = selection_applies and professions.selected_profession == id and home.selected_profession == id and pages.selected_profession == id and not _visible(professions, "ProfessionPreviewNote")
		_check(professions.presentation.visible and not _visible(professions, "ProfessionFutureIcon") and professions.presentation.profession_id == id, id + " shows its own 3D presentation instead of a placeholder icon")
		_check(actor.character_id == id and actor.model.scene_file_path.ends_with(str(expected_models[id])), id + " loads the corresponding KayKit character scene")
		_check(actor.get_instance_id() == actor_id and old_model.get_ref() == null and actor.get_child_count() == 1, id + " replaces and frees the old model without duplicating the persistent actor")
		_check(actor.skeleton != null and actor.skeleton.get_bone_count() > 20 and actor.animation_player.has_animation("Idle_B") and actor.animation_player.has_animation("Interact"), id + " retains a real skeleton and authored idle/interaction clips")
		var idle_pose: Array[Transform3D] = _actor_pose(actor)
		pages.advance(0.24)
		_check(actor.animation_player.current_animation == "Idle_B" and not _same_pose(_actor_pose(actor), idle_pose), id + " advances its actual idle skeleton")
		_press(professions.presentation, "LobbyHeroButton")
		_check(actor.animation_player.current_animation == "Interact" and professions.presentation.knight.reaction_left > 0.0, id + " responds to the real character button with Interact")
		pages.advance(0.2)
		var reaction_pose: Array[Transform3D] = _actor_pose(actor)
		var reaction_position: float = actor.animation_player.current_animation_position
		home.set_motion_enabled(false)
		pages.advance(0.3)
		_check(_same_pose(_actor_pose(actor), reaction_pose) and is_equal_approx(actor.animation_player.current_animation_position, reaction_position), id + " freezes the actual pose and clip time when motion is disabled")
		home.set_motion_enabled(true)
		pages.advance(0.15)
		_check(not _same_pose(_actor_pose(actor), reaction_pose), id + " resumes the existing interaction pose after re-enabling motion")
		pages.advance(actor.animation_player.get_animation("Interact").length + 0.1)
		_check(actor.animation_player.current_animation == "Idle_B", id + " returns from Interact to its own idle clip")
	_check(seen.size() == 4 and not seen.has("tank") and selection_applies, "The four available professions select immediately and never expose the disabled tank")
	var previous_model: WeakRef = weakref(actor.model)
	_press(professions, "NextProfessionButton")
	await process_frame
	_check(professions.preview_profession == "warrior" and professions.presentation.visible and actor.character_id == "warrior" and actor.model.scene_file_path.ends_with("Knight.glb"), "Profession arrows wrap back to the actual warrior model")
	_check(previous_model.get_ref() == null and actor.get_child_count() == 1 and actor.get_instance_id() == actor_id, "Returning to warrior releases the last preview model without retaining extra actors")
	for id: String in ["mage", "assassin", "archer", "warrior", "mage", "assassin", "archer", "warrior"]:
		professions.show_profession(id)
		await process_frame
	_check(actor.get_child_count() == 1 and actor.find_children("*", "Skeleton3D", true, false).size() == 1 and actor.find_children("*", "AnimationPlayer", true, false).size() == 1, "Repeated profession switches keep one model, skeleton and animation player")
	professions.show_profession("mage")
	await process_frame
	pages.advance(0.25)
	var pose: Array[Transform3D] = _actor_pose(actor)
	var clip_position: float = actor.animation_player.current_animation_position
	home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	pages.advance(0.4)
	_check(_same_pose(_actor_pose(actor), pose) and is_equal_approx(actor.animation_player.current_animation_position, clip_position), "Application focus loss freezes the preview model and animation time")
	home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	pages.advance(0.15)
	_check(not _same_pose(_actor_pose(actor), pose), "Application focus recovery resumes the preview model")
	pose = _actor_pose(actor)
	_press(pages, "PageNav_skills")
	pages.advance(0.3)
	_check(not professions.visible and _same_pose(_actor_pose(actor), pose), "Switching away from professions does not animate its cached model")
	_press(pages, "PageNav_class")
	pages.advance(0.15)
	_check(pages.content == professions and not _same_pose(_actor_pose(actor), pose), "Returning to professions resumes the same cached preview")
	professions.show_profession("warrior")
	await process_frame


func _actor_pose(actor: KayKitCharacter) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for bone: int in range(actor.skeleton.get_bone_count()):
		result.append(actor.skeleton.get_bone_pose(bone))
	return result


func _same_pose(first: Array[Transform3D], second: Array[Transform3D]) -> bool:
	if first.size() != second.size():
		return false
	for index: int in range(first.size()):
		if not first[index].is_equal_approx(second[index]):
			return false
	return true


func _press(parent: Node, child_name: String) -> void:
	var button: Button = parent.find_child(child_name, true, false) as Button
	if button == null:
		_check(false, "Missing real UI button: " + child_name)
		return
	button.pressed.emit()


func _forest(home: HomeLobby) -> TextureRect:
	for child: TextureRect in home.find_children("*", "TextureRect", true, false):
		if child.texture != null and child.texture.resource_path.ends_with("home_forest_empty.jpg"):
			return child
	return null


func _texture(node: Node) -> Texture2D:
	if node is TextureRect:
		return node.texture
	if node is Panel:
		var style: StyleBox = node.get_theme_stylebox("panel")
		return style.texture if style is StyleBoxTexture else null
	return null


func _visible(parent: Node, child_name: String) -> bool:
	var control: Control = parent.find_child(child_name, true, false) as Control
	return control != null and control.is_visible_in_tree()


func _label_texts(parent: Node) -> Array[String]:
	var result: Array[String] = []
	if parent == null:
		return result
	for label: Label in parent.find_children("*", "Label", true, false):
		result.append(label.text)
	return result


func _card_ids(cards: LobbyCardsPage) -> Array[String]:
	var result: Array[String] = []
	for definition: Dictionary in cards.visible_cards():
		result.append(str(definition.id))
	return result


func _card_positions(cards: LobbyCardsPage) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for id: String in _card_ids(cards):
		var card: Control = cards.find_child("Card_" + id, true, false) as Control
		result.append(card.position)
	return result


func _positions_equal(first: Array[Vector2], second: Array[Vector2]) -> bool:
	if first.size() != second.size():
		return false
	for index: int in range(first.size()):
		if not first[index].is_equal_approx(second[index]):
			return false
	return true
