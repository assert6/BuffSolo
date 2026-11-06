class_name HomeLobby
extends Control
## Forest lobby: artwork is decorative; every interactive element is native UI.

signal training_requested
signal profession_selected(id: String)
signal loadout_selected(loadout: Dictionary)
signal pvp_join_requested(code: String)
signal pvp_cancel_requested
signal server_url_changed(url: String)

const INK: Color = Color("fff0c1")
const MUTED: Color = Color("c6c8ac")
const CREAM: Color = Color("fff8e6")
const DESIGN_SIZE: Vector2 = Vector2(1280, 720)

var stage: Control
var modal: Control
var motion_enabled: bool = true
var _phase: float = 0.0
var _motes: Array[ColorRect] = []
var _entering: bool = false
var presentation: LobbyPresentation
var atmosphere: LobbyAtmosphere
var _forest_material: ShaderMaterial
var _departure_left: float = 0.0
var _focused: bool = true
var _floor_label: Label
var _profession_label: Label
var _skill_icons: Dictionary = {}
var _skill_labels: Dictionary = {}
var selected_floor: int = 1
var selected_profession: String = "warrior"
var selected_loadout: Dictionary = BattleCatalog.warrior_loadout()
var _highest_floor: int = 1
var _previous_floor: Button
var _next_floor: Button
var _page_hidden_controls: Array[CanvasItem] = []
var server_url: String = PvpClient.DEFAULT_ENDPOINT
var match_panel: PvpMatchPanel


func _ready() -> void:
	selected_loadout = BattleCatalog.sanitize_loadout(selected_loadout)
	var ui_theme: Theme = Theme.new()
	ui_theme.default_font = load("res://assets/fonts/buffsolo_ui_bold.ttf") as Font
	ui_theme.default_font_size = 18
	theme = ui_theme
	var backdrop: TextureRect = TextureRect.new()
	backdrop.texture = load("res://assets/ui/home_forest_empty.jpg") as Texture2D
	_forest_material = ShaderMaterial.new()
	_forest_material.shader = load("res://assets/shaders/lobby_forest.gdshader") as Shader
	backdrop.material = _forest_material
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Control.new()
	stage.name = "LobbyStage"
	stage.size = DESIGN_SIZE
	add_child(stage)
	atmosphere = LobbyAtmosphere.new()
	_put(atmosphere, stage, Rect2(Vector2.ZERO, DESIGN_SIZE))
	presentation = LobbyPresentation.new()
	presentation.name = "LobbyPresentation"
	_put(presentation, stage, Rect2(370, 118, 530, 495))
	presentation.hero_pressed.connect(_on_hero_pressed)
	presentation.show_profession(selected_profession)
	_build_header()
	_build_challenge()
	_build_skills()
	_build_navigation()
	_build_motes()
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if not is_instance_valid(stage):
		return
	# Center a 16:9 safe canvas, leaving extra room for notches on ultrawide phones.
	var factor: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	stage.scale = Vector2.ONE * factor
	stage.position = (size - DESIGN_SIZE * factor) * 0.5


func _process(delta: float) -> void:
	if _entering and _departure_left > 0.0:
		_departure_left -= delta
		if _departure_left <= 0.0:
			training_requested.emit()
	if not motion_enabled or not _focused or is_instance_valid(modal):
		if motion_enabled and _focused and modal is LobbyPages:
			modal.advance(delta)
		return
	_phase += delta
	atmosphere.advance(delta)
	presentation.advance(delta, true)
	_forest_material.set_shader_parameter("phase", _phase)
	for i: int in range(_motes.size()):
		var mote: ColorRect = _motes[i]
		mote.position.y = 540.0 - fmod(_phase * (7.0 + i) + float(i) * 53.0, 380.0)
		mote.position.x = 425.0 + float(i) * 58.0 + sin(_phase * 0.7 + i) * 14.0
		mote.modulate.a = 0.25 + sin(_phase + i) * 0.15


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
	else:
		return
	if is_instance_valid(presentation):
		_refresh_motion()


func _on_hero_pressed() -> void:
	if motion_enabled and not _entering and not is_instance_valid(modal):
		presentation.knight.react()


func set_motion_enabled(enabled: bool) -> void:
	motion_enabled = enabled
	for mote: ColorRect in _motes:
		mote.visible = enabled
	_refresh_motion()


func set_profession(id: String) -> void:
	if not ProfessionCatalog.is_available(id):
		return
	var changed: bool = selected_profession != id
	selected_profession = id
	if is_instance_valid(_profession_label):
		_profession_label.text = str(ProfessionCatalog.definition(id).name)
	_refresh_skill_icons()
	if is_instance_valid(presentation):
		presentation.show_profession(id)
	if modal is LobbyPages:
		modal.set_profession(id)
	_refresh_motion()
	if changed:
		profession_selected.emit(id)


func _refresh_motion() -> void:
	presentation.set_active(motion_enabled and _focused and not is_instance_valid(modal))
	if modal is LobbyPages:
		modal.set_motion_active(motion_enabled and _focused)


func set_loadout(value: Dictionary) -> void:
	var sanitized: Dictionary = BattleCatalog.sanitize_loadout(value)
	if selected_loadout == sanitized:
		return
	selected_loadout = sanitized
	_refresh_skill_icons()
	if modal is LobbyPages:
		modal.set_loadout(selected_loadout)
	loadout_selected.emit(selected_loadout.duplicate(true))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and is_instance_valid(modal):
		close_modal()
		get_viewport().set_input_as_handled()


func _build_header() -> void:
	var logo: TextureRect = TextureRect.new()
	logo.name = "LobbyLogo"
	logo.texture = load("res://assets/ui/home_logo.png") as Texture2D
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(logo, stage, Rect2(44, 28, 356, 128))
	var settings: Button = _button(stage, "", Rect2(1172, 28, 76, 76), false)
	settings.name = "LobbySettingsButton"
	_stone_slot(settings)
	_art_icon(settings, 3, Rect2(15, 15, 46, 46))
	settings.pressed.connect(open_settings)


func _build_challenge() -> void:
	match_panel = preload("res://scripts/ui/pvp_match_panel.gd").new()
	_put(match_panel, stage, Rect2(36, 170, 342, 404))
	match_panel.join_requested.connect(func(code: String) -> void:
		set_match_status("connecting")
		pvp_join_requested.emit(code)
	)
	match_panel.cancel_requested.connect(func() -> void:
		set_match_status("idle")
		pvp_cancel_requested.emit()
	)
	# Retain the existing single-player entry and floor selection below the skill tablet.
	var card: Panel = _panel(stage, Rect2(824, 592, 420, 108), CREAM, 20)
	card.name = "ChallengePanel"
	_label(card, "单人秘境", Rect2(20, 12, 138, 27), 17, MUTED, true)
	_previous_floor = _button(card, "", Rect2(17, 43, 38, 43), false)
	_flat_button(_previous_floor)
	_art_icon(_previous_floor, 5, Rect2(5, 7, 28, 28))
	_previous_floor.pressed.connect(func() -> void: _select_floor(selected_floor - 1))
	_floor_label = _label(card, "01", Rect2(51, 37, 72, 53), 32, INK, true)
	_next_floor = _button(card, "", Rect2(121, 43, 38, 43), false)
	_flat_button(_next_floor)
	_art_icon(_next_floor, 4, Rect2(5, 7, 28, 28))
	_next_floor.pressed.connect(func() -> void: _select_floor(selected_floor + 1))
	_select_floor(selected_floor)
	var tag: Panel = _panel(stage, Rect2(542, 550, 196, 48), CREAM, 20)
	_profession_label = _label(tag, str(ProfessionCatalog.definition(selected_profession).name), Rect2(28, 2, 140, 42), 25, INK, true)
	_profession_label.name = "HomeProfessionLabel"
	var connection: Button = _button(stage, "连接设置", Rect2(558, 614, 164, 36), false)
	connection.name = "PvpConnectionSettingsButton"
	connection.add_theme_font_size_override("font_size", 15)
	_flat_button(connection)
	connection.pressed.connect(open_connection_settings)


func _build_skills() -> void:
	# The skill tablet occupies the old duel entry as well, matching the left tablet.
	var card: Panel = _stone_panel(stage, Rect2(840, 170, 404, 404))
	card.name = "LobbySkillsPanel"
	_ornament(card, Rect2(0, -20, 404, 122))
	_label(card, "准备你的招式", Rect2(27, 41, 350, 52), 34, INK, true)
	_label(card, "三个技能位，无限种可能", Rect2(28, 111, 348, 32), 18, MUTED, true)
	var slots: Array[String] = ["damage", "buff", "mobility"]
	for i: int in range(slots.size()):
		var button: Button = _button(card, "", Rect2(27 + i * 120, 181, 110, 110), false)
		button.name = "SkillSlot%d" % i
		_stone_slot(button)
		var icon: TextureRect = LobbyPageArt.picture(button, _current_skill_icon(slots[i]), Rect2(2, 2, 106, 106))
		icon.name = "HomeSkillIcon" + slots[i].capitalize()
		_skill_icons[slots[i]] = icon
		var skill: Dictionary = LobbySkillCatalog.current_slot(slots[i], selected_profession, selected_loadout)
		var caption: Label = _label(card, str(skill.name), Rect2(27 + i * 120, 300, 110, 40), 24, INK, true)
		caption.name = "HomeSkillName" + slots[i].capitalize()
		_skill_labels[slots[i]] = caption
		button.pressed.connect(open_skill_slot.bind(slots[i]))


func _refresh_skill_icons() -> void:
	for slot: String in _skill_icons:
		var icon: TextureRect = _skill_icons[slot] as TextureRect
		if is_instance_valid(icon):
			icon.texture = _current_skill_icon(slot)
		var caption: Label = _skill_labels.get(slot) as Label
		if is_instance_valid(caption):
			caption.text = str(LobbySkillCatalog.current_slot(slot, selected_profession, selected_loadout).name)


func _current_skill_icon(slot: String) -> Texture2D:
	var skill: Dictionary = LobbySkillCatalog.current_slot(slot, selected_profession, selected_loadout)
	return LobbyPageArt.icon(str(skill.icon)) if skill.has("icon") else LobbyPageArt.rune_icon(int(skill.get("rune", 0)))


func _build_navigation() -> void:
	_panel(stage, Rect2(36, 598, 414, 104), CREAM, 28)
	var items: Array[String] = ["职业", "技能", "强化卡"]
	var keys: Array[StringName] = [&"class", &"skills", &"cards"]
	for i: int in range(3):
		var button: Button = _button(stage, "", Rect2(53 + i * 130, 606, 120, 88), false)
		button.name = "Nav_" + keys[i]
		_flat_button(button)
		_art_icon(button, i, Rect2(33, -2, 54, 54))
		_label(button, items[i], Rect2(0, 46, 120, 30), 22, INK, true)
		button.pressed.connect(open_info.bind(keys[i]))
	var start: Button = _button(stage, "开始爬塔", Rect2(988, 603, 244, 82), true)
	start.name = "StartTrainingButton"
	start.add_theme_font_size_override("font_size", 28)
	start.pressed.connect(enter_training)


func set_match_status(status: String, message: String = "") -> void:
	if not is_instance_valid(match_panel):
		return
	match_panel.set_status(status, message)
	var locked: bool = match_panel.is_busy()
	for button_name: String in ["Nav_class", "Nav_skills", "Nav_cards", "SkillSlot0", "SkillSlot1", "SkillSlot2", "StartTrainingButton", "PvpConnectionSettingsButton"]:
		var button: Button = find_child(button_name, true, false) as Button
		if button != null:
			button.disabled = locked


func open_connection_settings() -> void:
	if _entering or (is_instance_valid(match_panel) and match_panel.is_busy()):
		return
	var box: Panel = _open_modal("连接设置", "同一场对战的双方连接同一个服务器。")
	var description: Label = box.get_child(1) as Label
	if description != null:
		description.size.y = 48
	var address := LineEdit.new()
	address.name = "PvpServerAddressInput"
	address.text = server_url
	address.placeholder_text = PvpClient.DEFAULT_ENDPOINT
	address.select_all_on_focus = true
	address.add_theme_font_size_override("font_size", 18)
	_put(address, box, Rect2(38, 155, 444, 52))
	_label(box, "已默认连接线上服务，双方使用同一地址", Rect2(38, 217, 444, 35), 16, MUTED, true)
	var save: Button = box.find_child("CloseLobbyModalButton", true, false) as Button
	save.text = "保存并返回"
	save.pressed.disconnect(close_modal)
	save.pressed.connect(func() -> void:
		var value: String = address.text.strip_edges()
		if value.begins_with("ws://") or value.begins_with("wss://"):
			server_url = value
			server_url_changed.emit(value)
			close_modal()
		else:
			address.placeholder_text = "请以 ws:// 或 wss:// 开头"
			address.text = ""
	)


func _art_icon(parent: Node, index: int, rectangle: Rect2, skill: bool = false) -> void:
	var icon: TextureRect = TextureRect.new()
	icon.texture = LobbyRuneArt.icon(index, skill)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(icon, parent, rectangle)


func _ornament(parent: Node, rectangle: Rect2, crystal: bool = true) -> void:
	var decoration: LobbyRuneOrnament = LobbyRuneOrnament.new()
	decoration.crystal = crystal
	_put(decoration, parent, rectangle)


func _stone_panel(parent: Node, rectangle: Rect2) -> Panel:
	var panel: Panel = Panel.new()
	panel.add_theme_stylebox_override("panel", LobbyRuneArt.style(LobbyRuneArt.PANEL))
	_put(panel, parent, rectangle)
	return panel


func _flat_button(button: Button) -> void:
	for state: String in ["normal", "disabled", "hover", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state: String in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, _style(Color(0.7, 0.8, 0.6, 0.08), 8, Color(0.9, 0.8, 0.5, 0.35), false))


func _stone_slot(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var slot: LobbyRuneSlot = LobbyRuneSlot.new()
	_put(slot, button, Rect2(Vector2.ZERO, button.size))


func _build_motes() -> void:
	for i: int in range(7):
		var mote: ColorRect = ColorRect.new()
		mote.color = Color("fff5b4")
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(mote, stage, Rect2(430 + i * 58, 400, 3, 3))
		_motes.append(mote)


func enter_training() -> void:
	if _entering or is_instance_valid(modal):
		return
	_entering = true
	if motion_enabled and _focused:
		presentation.knight.react()
		presentation.knight.departing = true
		_departure_left = 0.65
		var start: Button = find_child("StartTrainingButton", true, false) as Button
		start.text = "准备出发…"
	else:
		training_requested.emit()


func open_skill_slot(slot: String) -> void:
	if _entering or slot not in ["damage", "buff", "mobility"]:
		return
	open_info(&"skills")
	if modal is LobbyPages:
		modal.show_skill_slot(slot)


func open_info(section: StringName) -> void:
	if _entering:
		return
	if modal is LobbyPages:
		modal.show_section(section)
		return
	close_modal()
	for child: Node in stage.get_children():
		if child is CanvasItem and child.visible:
			_page_hidden_controls.append(child)
			child.hide()
	var pages: LobbyPages = LobbyPages.new()
	pages.active_section = section
	pages.selected_profession = selected_profession
	pages.selected_loadout = selected_loadout.duplicate(true)
	pages.profession_selected.connect(set_profession)
	pages.loadout_selected.connect(set_loadout)
	modal = pages
	_put(pages, stage, Rect2(Vector2.ZERO, DESIGN_SIZE))
	pages.closed.connect(close_modal)
	_refresh_motion()


func open_settings() -> void:
	if _entering:
		return
	var box: Panel = _open_modal("设置", "在森林里，按自己的节奏出发。")
	box.position.y = 80
	box.size.y = 560
	box.find_child("CloseLobbyModalButton", true, false).position.y = 477
	var motion: CheckButton = CheckButton.new()
	motion.focus_mode = Control.FOCUS_NONE
	motion.name = "LobbyMotionToggle"
	motion.text = "背景与角色动效"
	motion.button_pressed = motion_enabled
	for color_key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		motion.add_theme_color_override(color_key, INK)
	for state: String in ["normal", "pressed", "hover", "hover_pressed"]:
		motion.add_theme_stylebox_override(state, _style(Color("253e35"), 14, Color("7e9269"), false))
	_put(motion, box, Rect2(36, 124, 448, 54))
	motion.toggled.connect(set_motion_enabled)
	var audio_settings: VBoxContainer = preload("res://scripts/ui/audio_settings.gd").new()
	_put(audio_settings, box, Rect2(38, 188, 444, 100))
	var graphics: VBoxContainer = preload("res://scripts/ui/graphics_settings.gd").new()
	_put(graphics, box, Rect2(36, 310, 448, 124))


func _open_modal(title: String, body: String) -> Panel:
	close_modal()
	modal = Control.new()
	modal.name = "LobbyModal"
	_put(modal, stage, Rect2(Vector2.ZERO, DESIGN_SIZE))
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.08, 0.16, 0.11, 0.55)
	_put(shade, modal, Rect2(Vector2.ZERO, DESIGN_SIZE))
	var box: Panel = _stone_panel(modal, Rect2(380, 164, 520, 392))
	_label(box, title, Rect2(48, 32, 424, 50), 26, INK, true)
	var detail: Label = _label(box, body, Rect2(36, 91, 448, 192), 19, MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var close: Button = _button(box, "返回营地", Rect2(36, 309, 448, 54), true)
	close.name = "CloseLobbyModalButton"
	close.pressed.connect(close_modal)
	_refresh_motion()
	return box


func close_modal() -> void:
	if is_instance_valid(modal):
		stage.remove_child(modal)
		modal.queue_free()
		modal = null
		for control: CanvasItem in _page_hidden_controls:
			if is_instance_valid(control):
				control.show()
		_page_hidden_controls.clear()
		_refresh_motion()


func _put(node: Control, parent: Node, rectangle: Rect2) -> void:
	parent.add_child(node)
	node.position = rectangle.position
	node.size = rectangle.size


func _label(parent: Node, text: String, rectangle: Rect2, font_size: int, color: Color, centered: bool = false) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	if font_size >= 23:
		label.add_theme_font_override("font", load("res://assets/fonts/buffsolo_ui_bold.ttf") as Font)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(label, parent, rectangle)
	return label


func _panel(parent: Node, rectangle: Rect2, _fill: Color, _radius: int) -> Panel:
	var panel: Panel = Panel.new()
	panel.add_theme_stylebox_override("panel", LobbyRuneArt.style(LobbyRuneArt.bar()))
	_put(panel, parent, rectangle)
	return panel


func _button(parent: Node, title: String, rectangle: Rect2, primary: bool) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.text = title
	button.add_theme_font_size_override("font_size", 20)
	if primary:
		button.add_theme_font_override("font", load("res://assets/fonts/buffsolo_ui_bold.ttf") as Font)
	var texture: Texture2D = LobbyRuneArt.bar(primary)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var tint: Color = Color.WHITE
		if state in ["pressed", "hover_pressed"]:
			tint = Color(0.82, 0.88, 0.84)
		elif state == "disabled":
			tint = Color(0.55, 0.60, 0.55)
		button.add_theme_stylebox_override(state, LobbyRuneArt.style(texture, tint))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	button.add_theme_constant_override("shadow_offset_y", 2)
	_put(button, parent, rectangle)
	return button


func _style(fill: Color, radius: int, border: Color, shadow: bool = true) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(2)
	if shadow:
		style.shadow_color = Color(0.15, 0.25, 0.09, 0.19)
		style.shadow_size = 5
		style.shadow_offset = Vector2(0, 5)
	return style


func set_progress(highest: int) -> void:
	_highest_floor = clampi(highest, 1, 10)
	_select_floor(_highest_floor)


func _select_floor(value: int) -> void:
	selected_floor = clampi(value, 1, _highest_floor)
	if is_instance_valid(_floor_label):
		_floor_label.text = "%02d" % selected_floor
	if is_instance_valid(_previous_floor):
		_previous_floor.disabled = selected_floor <= 1
		_previous_floor.modulate = Color(1, 1, 1, 0.35 if _previous_floor.disabled else 1.0)
	if is_instance_valid(_next_floor):
		_next_floor.disabled = selected_floor >= _highest_floor
		_next_floor.modulate = Color(1, 1, 1, 0.35 if _next_floor.disabled else 1.0)
