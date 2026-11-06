class_name PvpDraftPanel
extends Control
## Compact non-modal drafting: only the cards consume input; combat keeps running.

signal card_selected(id: String, draft_id: int)

var _stage: Control
var _countdown: Label
var _cards: Array[Button] = []
var _draft_id: int = -1
var _signature: String = ""
var _submitted: bool = false


func _ready() -> void:
	name = "PvpDraftPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.size = Vector2(654, 169)
	add_child(_stage)
	_countdown = LobbyPageArt.label(_stage, "", Rect2(0, 0, 654, 30), 17, Color("fff0c1"), true)
	_countdown.name = "PvpDraftCountdown"
	resized.connect(_layout)
	_layout()
	hide()


func update_draft(options: Array, draft_id: int, remaining: float) -> void:
	if not is_node_ready():
		return
	if options.is_empty():
		hide()
		_signature = ""
		_draft_id = -1
		return
	var ids: PackedStringArray = []
	for option: Dictionary in options:
		ids.append(str(option.get("id", "")))
	var signature: String = str(draft_id) + ":" + ",".join(ids)
	if signature != _signature:
		_signature = signature
		_draft_id = draft_id
		_submitted = false
		_build_cards(options)
	_countdown.text = "选择强化 · 战斗继续    %d 秒后自动选择" % maxi(0, int(ceil(remaining)))
	if _submitted:
		_countdown.text = "正在确认强化 · 战斗继续"
	show()


func _build_cards(options: Array) -> void:
	for card: Button in _cards:
		_stage.remove_child(card)
		card.queue_free()
	_cards.clear()
	for index: int in range(mini(3, options.size())):
		var option: Dictionary = options[index]
		var button := Button.new()
		button.name = "PvpDraft_" + str(option.get("id", index))
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		for style_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color("18392f") if style_name != "pressed" else Color("2c5540")
			box.border_color = Color("c8b876") if style_name != "disabled" else Color("71816c")
			box.set_border_width_all(1)
			box.set_corner_radius_all(10)
			box.shadow_color = Color(0, 0, 0, 0.3)
			box.shadow_size = 5
			button.add_theme_stylebox_override(style_name, box)
		LobbyPageArt.put(button, _stage, Rect2(index * 220, 37, 214, 124))
		var icon: TextureRect = LobbyPageArt.picture(button, LobbyPageArt.rune_icon(RuneUpgradeCard._icon_for(str(option.get("id", "")))), Rect2(10, 10, 45, 45))
		icon.modulate = Color(1, 1, 1, 0.95)
		LobbyPageArt.label(button, str(option.get("name", "强化")), Rect2(58, 13, 145, 34), 21, Color("fff0c1"))
		var detail: Label = LobbyPageArt.label(button, str(option.get("description", "")), Rect2(14, 57, 187, 56), 15, Color("ccdac0"))
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		button.pressed.connect(_select.bind(str(option.get("id", ""))))
		_cards.append(button)


func _select(id: String) -> void:
	if _submitted or not visible or _draft_id < 0:
		return
	_submitted = true
	for card: Button in _cards:
		card.disabled = true
	card_selected.emit(id, _draft_id)


func _layout() -> void:
	if not is_instance_valid(_stage):
		return
	var factor: float = minf(1.0, size.x / 1280.0)
	_stage.scale = Vector2.ONE * factor
	_stage.position = Vector2((size.x - 654 * factor) * 0.5, 150 * minf(factor, size.y / 720.0))
