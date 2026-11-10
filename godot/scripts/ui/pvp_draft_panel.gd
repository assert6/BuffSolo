class_name PvpDraftPanel
extends Control
## The same rune cards as solo play, with non-modal input and immediate submission.

signal card_selected(id: String, draft_id: int)

const STAGE_SIZE: Vector2 = Vector2(1000, 538)
const CARD_SIZE: Vector2 = Vector2(300, 438)
const CARD_TOP: float = 100.0
const CARD_GAP: float = 24.0
# Reserve entrance travel and selection growth, even when selected during entrance.
const ANIMATED_BOTTOM: float = CARD_TOP + 24.0 + CARD_SIZE.y * 1.03

var _stage: Control
var _countdown: Label
var _cards: Array[RuneUpgradeCard] = []
var _draft_id: int = -1
var _signature: String = ""
var _submitted: bool = false


func _ready() -> void:
	name = "PvpDraftPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.size = STAGE_SIZE
	add_child(_stage)
	var title: Label = LobbyPageArt.label(_stage, "升级！", Rect2(350, 0, 300, 48), 42, RuneUpgradeCard.INK, true)
	title.name = "PvpDraftTitle"
	title.add_theme_font_override("font", RuneUpgradeCard.BOLD)
	_countdown = LobbyPageArt.label(_stage, "", Rect2(0, 52, 1000, 34), 27, RuneUpgradeCard.INK, true)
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
	for card: RuneUpgradeCard in _cards:
		_stage.remove_child(card)
		card.queue_free()
	_cards.clear()
	var count: int = mini(3, options.size())
	var start: float = (STAGE_SIZE.x - count * CARD_SIZE.x - (count - 1) * CARD_GAP) * 0.5
	for index: int in range(count):
		var card := RuneUpgradeCard.new()
		# PvP keeps the battlefield visible, so use larger text within the scaled card.
		card.configure(options[index], 34, 24)
		card.name = "PvpDraft_" + card.card_id
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.focus_mode = Control.FOCUS_NONE
		card.position = Vector2(start + index * (CARD_SIZE.x + CARD_GAP), CARD_TOP)
		card.size = CARD_SIZE
		card.pressed.connect(_select.bind(card.card_id))
		_stage.add_child(card)
		_cards.append(card)
		card.enter()


func _select(id: String) -> void:
	if _submitted or not visible or _draft_id < 0:
		return
	_submitted = true
	_countdown.text = "正在确认强化 · 战斗继续"
	for card: RuneUpgradeCard in _cards:
		card.resolve(card.card_id == id)
	# The server, not the animation, confirms this choice and closes the draft.
	card_selected.emit(id, _draft_id)


func _layout() -> void:
	if not is_instance_valid(_stage):
		return
	var viewport_factor: float = minf(1.0, minf(size.x / 1280.0, size.y / 720.0))
	# The scoreboard keeps its logical height even when the viewport is smaller.
	var top: float = 106.0
	# HUD controls are bottom anchored. Keep the entire animated card above the
	# buff button / joystick on small logical viewports as well as stretched windows.
	var bottom: float = size.y - 294.0
	var factor: float = minf(0.59 * viewport_factor, maxf(0.1, (bottom - top) / ANIMATED_BOTTOM))
	_stage.scale = Vector2.ONE * factor
	_stage.position = Vector2((size.x - STAGE_SIZE.x * factor) * 0.5, top)
