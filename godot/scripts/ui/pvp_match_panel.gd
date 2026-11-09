class_name PvpMatchPanel
extends Control
## Four-digit room entry. Codes remain strings so leading zeroes survive.

signal join_requested(code: String)
signal cancel_requested

const GOLD: Color = Color("f4d080")
const INK: Color = Color("fff0c1")
const MUTED: Color = Color("b9cbb2")
const FULLWIDTH_DIGITS: String = "０１２３４５６７８９"

var code_input: LineEdit
var join_button: Button
var cancel_button: Button
var status_label: Label
var state: String = "idle"
var _filtering: bool = false
var _detail: Label


func _ready() -> void:
	name = "PvpMatchPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame: Panel = LobbyPageArt.panel(self, Rect2(Vector2.ZERO, Vector2(342, 404)))
	frame.name = "MatchStoneFrame"
	var ornament := LobbyRuneOrnament.new()
	LobbyPageArt.put(ornament, self, Rect2(0, -20, 342, 122))
	LobbyPageArt.label(self, "好友对战", Rect2(25, 41, 292, 49), 34, INK, true)
	LobbyPageArt.label(self, "约定四位数字，即刻开战", Rect2(24, 103, 294, 30), 17, MUTED, true)
	LobbyPageArt.label(self, "1 V 1  /  房间号", Rect2(28, 141, 286, 27), 15, GOLD, true)
	code_input = LineEdit.new()
	code_input.name = "MatchCodeInput"
	code_input.placeholder_text = "四位数字"
	code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	code_input.max_length = 32
	code_input.select_all_on_focus = true
	code_input.add_theme_font_override("font", LobbyPageArt.BOLD)
	code_input.add_theme_font_size_override("font_size", 37)
	code_input.add_theme_color_override("font_color", INK)
	code_input.add_theme_color_override("font_placeholder_color", Color("859884"))
	code_input.add_theme_color_override("caret_color", GOLD)
	code_input.add_theme_color_override("selection_color", Color("376e59"))
	for style_name: String in ["normal", "focus", "read_only"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("172c27")
		box.border_color = GOLD if style_name == "focus" else Color("8e9162")
		box.set_border_width_all(2 if style_name == "focus" else 1)
		box.set_corner_radius_all(12)
		box.content_margin_left = 10
		box.content_margin_right = 10
		code_input.add_theme_stylebox_override(style_name, box)
	LobbyPageArt.put(code_input, self, Rect2(33, 174, 276, 70))
	code_input.text_changed.connect(_on_text_changed)
	code_input.text_submitted.connect(func(_value: String) -> void: _submit())
	_detail = LobbyPageArt.label(self, "双方输入同号，匹配后自动进入", Rect2(28, 250, 286, 29), 15, MUTED, true)
	join_button = LobbyPageArt.button(self, "寻找对手", Rect2(28, 287, 286, 65), true)
	join_button.name = "JoinPvpButton"
	join_button.pressed.connect(_submit)
	status_label = LobbyPageArt.label(self, "三次击杀 · 或推毁核心", Rect2(22, 354, 298, 28), 15, MUTED, true)
	status_label.name = "MatchStatus"
	cancel_button = Button.new()
	cancel_button.name = "CancelMatchButton"
	cancel_button.text = "取消等待"
	cancel_button.focus_mode = Control.FOCUS_NONE
	cancel_button.add_theme_font_override("font", LobbyPageArt.REGULAR)
	cancel_button.add_theme_font_size_override("font_size", 15)
	for style_name: String in ["normal", "hover", "pressed", "focus"]:
		cancel_button.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		cancel_button.add_theme_color_override(color_name, GOLD)
	LobbyPageArt.put(cancel_button, self, Rect2(89, 355, 164, 30))
	cancel_button.pressed.connect(func() -> void:
		set_status("idle")
		cancel_requested.emit()
	)
	set_status("idle")


func is_busy() -> bool:
	return state in ["connecting", "waiting", "matched"]


func set_status(value: String, message: String = "") -> void:
	state = value
	if not is_instance_valid(code_input):
		return
	var busy: bool = is_busy()
	code_input.editable = not busy
	join_button.disabled = busy or code_input.text.length() != 4
	cancel_button.visible = state in ["connecting", "waiting"]
	status_label.visible = not cancel_button.visible
	_detail.add_theme_color_override("font_color", MUTED)
	match state:
		"connecting":
			join_button.text = "正在连接…"
			_detail.text = "正在寻找同号对手"
		"waiting":
			join_button.text = "等待对手加入…"
			_detail.text = "请好友输入 " + code_input.text + " 加入对战"
		"matched":
			join_button.text = "匹配成功"
			_detail.text = "对手已就位，正在进入战场"
			status_label.text = "准备开战"
		"error":
			join_button.text = "重新匹配"
			_detail.text = message if not message.is_empty() else "连接失败，请重试"
			_detail.add_theme_color_override("font_color", Color("ffb89b"))
			status_label.text = "检查网络后再次尝试"
		_:
			join_button.text = "寻找对手"
			_detail.text = "双方输入同号，匹配后自动进入"
			status_label.text = "三次击杀 · 或推毁核心"
	if busy:
		code_input.release_focus()


func _on_text_changed(value: String) -> void:
	if _filtering:
		return
	var digits: String = ""
	for character: String in value:
		if character >= "0" and character <= "9" and digits.length() < 4:
			digits += character
		elif digits.length() < 4:
			var fullwidth_index: int = FULLWIDTH_DIGITS.find(character)
			if fullwidth_index >= 0:
				digits += str(fullwidth_index)
	if value != digits:
		_filtering = true
		code_input.text = digits
		code_input.caret_column = digits.length()
		_filtering = false
	join_button.disabled = is_busy() or digits.length() != 4
	if state == "error":
		set_status("idle")


func _submit() -> void:
	if is_busy() or code_input.text.length() != 4:
		return
	_on_text_changed(code_input.text)
	if code_input.text.length() != 4:
		return
	var code: String = code_input.text
	set_status("connecting")
	join_requested.emit(code)
