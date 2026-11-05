class_name SkillPreviewPanel
extends PanelContainer
## Debug-only controls; the owner supplies the isolated battle and performs casts.

signal skill_selected(id: String)
signal cast_requested
signal reset_requested
signal closed
signal repeat_toggled(enabled: bool)

const Art = preload("res://scripts/ui/lobby_page_art.gd")
const CATEGORY_NAMES: Dictionary = {"damage": "伤害", "buff": "增益", "mobility": "位移"}
const PANEL_SIZE: Vector2 = Vector2(320, 376)

var selected_id: String = "whirlwind"
var active_category: String = "damage"
var _category_buttons: Dictionary = {}
var _skill_buttons: Dictionary = {}
var _grid: Control
var _selection_label: Label
var _repeat: CheckButton
var _repeat_enabled: bool = false


func _ready() -> void:
	name = "SkillPreviewPanel"
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style: StyleBoxFlat = _style(Color(0.055, 0.13, 0.115, 0.96), Color("cfae69"), 12, 12)
	panel_style.shadow_color = Color(0.01, 0.03, 0.02, 0.35)
	panel_style.shadow_size = 5
	add_theme_stylebox_override("panel", panel_style)
	var body: Control = Control.new()
	body.custom_minimum_size = Vector2(296, 352)
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(body)
	Art.label(body, "技能预览", Rect2(0, 0, 296, 25), 22, Art.INK)
	Art.label(body, "预览不改变装备与进度", Rect2(0, 27, 296, 18), 12, Art.MUTED)
	var index: int = 0
	for category: String in CATEGORY_NAMES:
		var button: Button = _button(body, str(CATEGORY_NAMES[category]), Rect2(index * 101, 51, 94, 30))
		button.name = "PreviewCategory" + category.capitalize()
		button.pressed.connect(_show_category.bind(category))
		_category_buttons[category] = button
		index += 1
	_grid = Control.new()
	_grid.name = "PreviewSkillGrid"
	_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	Art.put(_grid, body, Rect2(0, 89, 296, 164))
	_selection_label = Art.label(body, "", Rect2(0, 259, 296, 20), 14, Art.GOLD, true)
	_selection_label.name = "PreviewSelectedName"
	_repeat = CheckButton.new()
	_repeat.name = "PreviewRepeat"
	_repeat.text = "循环播放"
	_repeat.focus_mode = Control.FOCUS_NONE
	_repeat.add_theme_font_override("font", Art.REGULAR)
	_repeat.add_theme_font_size_override("font_size", 14)
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		_repeat.add_theme_color_override(color_name, Art.INK)
	_repeat.toggled.connect(func(enabled: bool) -> void:
		_repeat_enabled = enabled
		repeat_toggled.emit(enabled)
	)
	Art.put(_repeat, body, Rect2(0, 282, 296, 28))
	set_repeat_enabled(_repeat_enabled)
	var play: Button = _button(body, "释放", Rect2(0, 318, 92, 34), true)
	play.name = "PreviewCastButton"
	play.pressed.connect(func() -> void: cast_requested.emit())
	var reset: Button = _button(body, "重置", Rect2(100, 318, 92, 34))
	reset.name = "PreviewResetButton"
	reset.pressed.connect(func() -> void: reset_requested.emit())
	var back: Button = _button(body, "返回对局", Rect2(200, 318, 96, 34))
	back.name = "PreviewCloseButton"
	back.pressed.connect(func() -> void: closed.emit())
	set_selected(selected_id)


func set_selected(id: String) -> void:
	var definition: Dictionary = BattleCatalog.skill(id)
	if definition.is_empty():
		return
	selected_id = id
	active_category = str(definition.slot)
	if not is_node_ready():
		return
	_selection_label.text = str(definition.name) + "  ·  点击图标即可释放"
	_rebuild_grid()


func set_repeat_enabled(enabled: bool) -> void:
	_repeat_enabled = enabled
	if is_instance_valid(_repeat):
		_repeat.set_pressed_no_signal(enabled)


func _show_category(category: String) -> void:
	if not CATEGORY_NAMES.has(category):
		return
	active_category = category
	_rebuild_grid()


func _rebuild_grid() -> void:
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_skill_buttons.clear()
	for category: String in _category_buttons:
		_style_button(_category_buttons[category], category == active_category)
	var index: int = 0
	for id: String in BattleCatalog.SKILLS:
		var definition: Dictionary = BattleCatalog.skill(id)
		if str(definition.slot) != active_category:
			continue
		var button: Button = _button(_grid, "", Rect2((index % 3) * 101, (index / 3) * 86, 94, 78), id == selected_id)
		button.name = "PreviewSkill_" + id
		button.tooltip_text = str(definition.name)
		Art.picture(button, Art.icon(id), Rect2(21, 2, 52, 52))
		var caption: Label = Art.label(button, str(definition.name), Rect2(2, 54, 90, 22), 15, Art.INK, true)
		caption.add_theme_font_override("font", Art.BOLD)
		button.pressed.connect(_select_and_cast.bind(id))
		_skill_buttons[id] = button
		index += 1


func _select_and_cast(id: String) -> void:
	set_selected(id)
	skill_selected.emit(id)


func _button(parent: Node, text: String, rectangle: Rect2, highlighted: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", Art.BOLD)
	button.add_theme_font_size_override("font_size", 15)
	_style_button(button, highlighted)
	Art.put(button, parent, rectangle)
	return button


func _style_button(button: Button, highlighted: bool) -> void:
	var background: Color = Color("286b49") if highlighted else Color("203e34")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var pressed: bool = state in ["pressed", "hover_pressed"]
		button.add_theme_stylebox_override(state, _style(background.darkened(0.18) if pressed else background, Art.GOLD if highlighted else Color("65816a"), 7, 3))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, Art.INK)


func _style(fill: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style
