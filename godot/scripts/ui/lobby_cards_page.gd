class_name LobbyCardsPage
extends Control
## Read-only pages over the combat catalog. Browsing never selects or grants a card.

const Art = preload("res://scripts/ui/lobby_page_art.gd")
const Catalog = preload("res://scripts/combat/battle_catalog.gd")
const Card = preload("res://scripts/ui/rune_upgrade_card.gd")
const CARDS_PER_PAGE: int = 3
const CARD_SIZE: Vector2 = Vector2(300, 440)
const CARD_SCALE: float = 280.0 / 300.0
const CARD_ORIGIN: Vector2 = Vector2(194, 158)
const CARD_STEP: float = 306.0
const FLOAT_AMPLITUDE: float = 6.0
const FLOAT_PERIOD: float = 3.0
const FIRST_CARDS: Array[String] = ["basic_damage", "move_speed", "mobility_haste"]

var page_index: int = 0:
	set(value):
		page_index = posmod(value, page_count())
		if is_node_ready():
			_rebuild_cards()

var _definitions: Array[Dictionary] = []
var _cards: Array[RuneUpgradeCard] = []
var _card_layer: Control
var _phase: float = 0.0
var _motion_active: bool = true
var _application_focused: bool = true


func _ready() -> void:
	name = "LobbyCardsPage"
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_definitions = _ordered_catalog()
	page_index = posmod(page_index, page_count())
	_card_layer = Control.new()
	_card_layer.name = "CatalogCards"
	_card_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(_card_layer, self, Rect2(0, 0, 1280, 620))
	var previous: Button = Art.arrow(self, Rect2(91, 318, 72, 82), -1)
	previous.name = "PreviousCards"
	previous.pressed.connect(browse.bind(-1))
	var next: Button = Art.arrow(self, Rect2(1117, 318, 72, 82), 1)
	next.name = "NextCards"
	next.pressed.connect(browse.bind(1))
	_rebuild_cards()


func browse(direction: int) -> void:
	page_index += direction


func page_count() -> int:
	var count: int = _definitions.size() if not _definitions.is_empty() else Catalog.cards().size()
	return maxi(1, ceili(float(count) / CARDS_PER_PAGE))


func visible_cards() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var start: int = page_index * CARDS_PER_PAGE
	# The lobby explains all builds using generic slot names; only battle drafts resolve skills.
	for index: int in range(start, mini(start + CARDS_PER_PAGE, _definitions.size())):
		result.append(_definitions[index].duplicate(true))
	return result


func set_motion_active(active: bool) -> void:
	# Keep the current phase while stopped, so returning to the page resumes smoothly.
	_motion_active = active


func advance(delta: float) -> void:
	if not _motion_active or not _application_focused or not is_visible_in_tree():
		return
	if get_tree() != null and get_tree().paused:
		return
	_phase = fposmod(_phase + maxf(0.0, delta), FLOAT_PERIOD)
	_apply_motion()


func _ordered_catalog() -> Array[Dictionary]:
	var catalog: Array[Dictionary] = Catalog.cards()
	var result: Array[Dictionary] = []
	for id: String in FIRST_CARDS:
		for definition: Dictionary in catalog:
			if str(definition.id) == id:
				result.append(definition)
				break
	for definition: Dictionary in catalog:
		if str(definition.id) not in FIRST_CARDS:
			result.append(definition)
	return result


func _rebuild_cards() -> void:
	if not is_instance_valid(_card_layer):
		return
	for child: Node in _card_layer.get_children():
		_card_layer.remove_child(child)
		child.queue_free()
	_cards.clear()
	for definition: Dictionary in visible_cards():
		var card: RuneUpgradeCard = Card.new()
		card.size = CARD_SIZE
		card.scale = Vector2.ONE * CARD_SCALE
		card.configure(definition)
		# The battle card keeps its native text layout but has no catalog input or tweens.
		card.disabled = true
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.mouse_default_cursor_shape = Control.CURSOR_ARROW
		_card_layer.add_child(card)
		card.set_process(false)
		_cards.append(card)
	_apply_motion()


func _apply_motion() -> void:
	for index: int in range(_cards.size()):
		# Always derive from a fixed origin; repeated browsing cannot accumulate drift.
		_cards[index].position = CARD_ORIGIN + Vector2(index * CARD_STEP, _wave() * FLOAT_AMPLITUDE)
	queue_redraw()


func _wave() -> float:
	return sin(_phase * TAU / FLOAT_PERIOD)


func _draw() -> void:
	for index: int in range(_cards.size()):
		var wave: float = _wave()
		var center: Vector2 = Vector2(CARD_ORIGIN.x + index * CARD_STEP + 140, 590)
		draw_set_transform(center, 0.0, Vector2(1.0, 0.14))
		for layer: int in range(4):
			var radius: float = 108.0 - layer * 13.0 + wave * 2.0
			draw_circle(Vector2.ZERO, radius, Color(0.01, 0.035, 0.02, 0.025 + wave * 0.003))
	draw_set_transform(Vector2.ZERO)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_application_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_application_focused = true
