class_name HomeLobby
extends Control
## Forest lobby: artwork is decorative; every interactive element is native UI.

signal training_requested

const INK: Color = Color("294c32")
const MUTED: Color = Color("718264")
const CREAM: Color = Color("fff8e6")
const GREEN: Color = Color("689b37")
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


func _ready() -> void:
	var ui_theme: Theme = Theme.new()
	ui_theme.default_font = load("res://assets/fonts/buffsolo_ui.ttf") as Font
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
	_put(presentation, stage, Rect2(370, 100, 530, 495))
	presentation.hero_pressed.connect(_on_hero_pressed)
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


func _refresh_motion() -> void:
	presentation.set_active(motion_enabled and _focused and not is_instance_valid(modal))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and is_instance_valid(modal):
		close_modal()
		get_viewport().set_input_as_handled()


func _build_header() -> void:
	var logo: Label = _label(stage, "不服", Rect2(48, 28, 145, 80), 58, CREAM)
	logo.add_theme_color_override("font_outline_color", INK)
	logo.add_theme_constant_override("outline_size", 12)
	logo.add_theme_constant_override("shadow_offset_y", 4)
	logo.add_theme_color_override("font_shadow_color", Color("304628"))
	var solo: Label = _label(stage, "SOLO", Rect2(195, 34, 220, 70), 52, Color("ffdc6b"))
	solo.add_theme_color_override("font_outline_color", INK)
	solo.add_theme_constant_override("outline_size", 10)
	var subtitle: Label = _label(stage, "觉 醒 之 森  /  冒 险 从 这 里 开 始", Rect2(52, 109, 360, 30), 15, Color("fff8da"))
	subtitle.add_theme_color_override("font_outline_color", Color("49623a"))
	subtitle.add_theme_constant_override("outline_size", 4)
	_panel(stage, Rect2(1040, 68, 160, 34), Color("fff8e6e8"), 17)
	_label(stage, "操作原型 · 自由训练", Rect2(1040, 68, 160, 34), 13, INK, true)
	var settings: Button = _button(stage, "", Rect2(1184, 118, 52, 52), false)
	settings.name = "LobbySettingsButton"
	settings.tooltip_text = "设置"
	_icon(settings, &"gear", Rect2(12, 12, 28, 28), INK)
	settings.pressed.connect(open_settings)


func _build_challenge() -> void:
	var card: Panel = _panel(stage, Rect2(48, 196, 314, 332), CREAM, 28)
	_icon(card, &"target", Rect2(24, 25, 38, 38), GREEN)
	_label(card, "秘境挑战", Rect2(74, 22, 218, 46), 30, INK)
	_label(card, "向更高处，发起下一次挑战", Rect2(26, 73, 274, 30), 15, MUTED)
	_panel(card, Rect2(22, 118, 270, 100), Color("e6edc4"), 20)
	_label(card, "第", Rect2(46, 139, 38, 56), 25, INK, true)
	_label(card, "01", Rect2(91, 122, 118, 88), 63, INK, true)
	_label(card, "层", Rect2(215, 139, 38, 56), 25, INK, true)
	_label(card, "首层秘境 · 即将开放", Rect2(26, 229, 262, 28), 17, INK, true)
	_label(card, "先去训练场，找到你的手感", Rect2(26, 268, 262, 28), 15, MUTED, true)
	var tag: Panel = _panel(stage, Rect2(546, 534, 180, 44), Color("fff8e6ee"), 22)
	_icon(tag, &"class", Rect2(18, 9, 26, 26), GREEN)
	_label(tag, "战士", Rect2(50, 4, 112, 36), 23, INK, true)
	_label(stage, "点击战士 · 和他打个招呼", Rect2(500, 580, 280, 25), 13, INK, true)


func _build_skills() -> void:
	_panel(stage, Rect2(910, 244, 322, 222), Color("fff8e6f2"), 26)
	_label(stage, "准备你的招式", Rect2(932, 259, 278, 40), 25, INK)
	_label(stage, "三个技能位，无限种可能", Rect2(934, 302, 276, 26), 14, MUTED)
	var titles: Array[String] = ["伤害", "增益", "位移"]
	var kinds: Array[StringName] = [&"sword", &"shield", &"dash"]
	var colors: Array[Color] = [Color("ce703b"), Color("71a24b"), Color("428cae")]
	for i: int in range(3):
		var button: Button = _button(stage, "", Rect2(932 + i * 96, 343, 84, 96), false)
		button.name = "SkillSlot%d" % i
		button.add_theme_stylebox_override("normal", _style(colors[i], 18, colors[i].lightened(0.35)))
		button.add_theme_stylebox_override("hover", _style(colors[i].lightened(0.12), 18, CREAM))
		button.add_theme_stylebox_override("pressed", _style(colors[i].darkened(0.12), 18, CREAM))
		_icon(button, kinds[i], Rect2(24, 12, 36, 36), CREAM)
		_label(button, titles[i], Rect2(0, 56, 84, 30), 18, CREAM, true)
		button.pressed.connect(open_info.bind(&"skills"))
	var duel: Button = _button(stage, "好友对战   ·   敬请期待", Rect2(910, 484, 322, 58), false)
	duel.name = "FriendDuelButton"
	duel.disabled = true
	duel.add_theme_stylebox_override("disabled", _style(Color("e5e7dc"), 22, Color("f7f6ec")))
	duel.add_theme_color_override("font_disabled_color", Color("858d7d"))


func _build_navigation() -> void:
	_panel(stage, Rect2(48, 606, 650, 80), CREAM, 28)
	var items: Array[String] = ["职业", "技能", "强化图鉴", "训练场"]
	var keys: Array[StringName] = [&"class", &"skills", &"cards", &"training"]
	var icons: Array[StringName] = [&"class", &"book", &"cards", &"target"]
	for i: int in range(4):
		var button: Button = _button(stage, "", Rect2(58 + i * 160, 613, 150, 66), false)
		button.name = "Nav_" + keys[i]
		button.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0), 18, Color(0, 0, 0, 0), false))
		_icon(button, icons[i], Rect2(16, 17, 32, 32), GREEN)
		_label(button, items[i], Rect2(55, 0, 93, 66), 19, INK, true)
		if keys[i] == &"training":
			button.pressed.connect(enter_training)
		else:
			button.pressed.connect(open_info.bind(keys[i]))
	_label(stage, "当前开放：移动与操作体验", Rect2(874, 561, 358, 30), 16, CREAM, true).add_theme_constant_override("outline_size", 3)
	var start: Button = _button(stage, "进入训练场   ›", Rect2(870, 600, 362, 86), true)
	start.name = "StartTrainingButton"
	start.add_theme_font_size_override("font_size", 33)
	start.pressed.connect(enter_training)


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


func open_info(section: StringName) -> void:
	if _entering:
		return
	var title: String
	var body: String
	match section:
		&"class":
			title = "战士 · 无畏向前"
			body = "当前训练角色为战士。\n\n挥剑、走位，找到适合自己的战斗节奏。\n更多职业与专属被动将在后续开放。"
		&"skills":
			title = "技能 · 自由搭配"
			body = "伤害 / 增益 / 位移，三个主动技能位。\n\n技能搭配与施法将在后续开放。\n当前训练场可体验移动、转向与地图。"
		_:
			title = "强化图鉴 · 构筑你的流派"
			body = "升级后从三张强化卡中选择一张。\n\n更快的冷却、更广的范围、更强的招式。\n强化卡与秘境战斗即将开放。"
	_open_modal(title, body)


func open_settings() -> void:
	if _entering:
		return
	var box: Panel = _open_modal("设置", "在森林里，按自己的节奏出发。")
	var motion: CheckButton = CheckButton.new()
	motion.name = "LobbyMotionToggle"
	motion.text = "背景与角色动效"
	motion.button_pressed = motion_enabled
	for color_key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		motion.add_theme_color_override(color_key, INK)
	for state: String in ["normal", "pressed", "hover", "hover_pressed"]:
		motion.add_theme_stylebox_override(state, _style(Color("e6edc4"), 14, Color("d5e2ac"), false))
	_put(motion, box, Rect2(36, 124, 448, 54))
	motion.toggled.connect(set_motion_enabled)
	_label(box, "可随时通过训练场的暂停菜单返回这里。", Rect2(38, 195, 444, 64), 17, MUTED)


func _open_modal(title: String, body: String) -> Panel:
	close_modal()
	modal = Control.new()
	modal.name = "LobbyModal"
	_put(modal, stage, Rect2(Vector2.ZERO, DESIGN_SIZE))
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.08, 0.16, 0.11, 0.55)
	_put(shade, modal, Rect2(Vector2.ZERO, DESIGN_SIZE))
	var box: Panel = _panel(modal, Rect2(380, 164, 520, 392), CREAM, 28)
	_label(box, title, Rect2(34, 24, 452, 50), 26, INK)
	var detail: Label = _label(box, body, Rect2(36, 91, 448, 192), 19, MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var close: Button = _button(box, "返回营地", Rect2(36, 309, 448, 54), true)
	close.name = "CloseLobbyModalButton"
	close.pressed.connect(close_modal)
	close.grab_focus()
	_refresh_motion()
	return box


func close_modal() -> void:
	if is_instance_valid(modal):
		stage.remove_child(modal)
		modal.queue_free()
		modal = null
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


func _icon(parent: Node, kind: StringName, rectangle: Rect2, color: Color) -> void:
	var icon: LobbyIcon = LobbyIcon.new()
	icon.kind = kind
	icon.ink = color
	_put(icon, parent, rectangle)


func _panel(parent: Node, rectangle: Rect2, fill: Color, radius: int) -> Panel:
	var panel: Panel = Panel.new()
	panel.add_theme_stylebox_override("panel", _style(fill, radius, Color("fffdf2")))
	_put(panel, parent, rectangle)
	return panel


func _button(parent: Node, title: String, rectangle: Rect2, primary: bool) -> Button:
	var button: Button = Button.new()
	button.text = title
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 20)
	if primary:
		button.add_theme_font_override("font", load("res://assets/fonts/buffsolo_ui_bold.ttf") as Font)
	var fill: Color = GREEN if primary else CREAM
	var border: Color = Color("c5e78b") if primary else Color("fffdf2")
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var shade: Color = fill.lightened(0.08) if state == "hover" else fill
		if state == "pressed":
			shade = fill.darkened(0.08)
		button.add_theme_stylebox_override(state, _style(shade, 24, border))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, CREAM if primary else INK)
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
