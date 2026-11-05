class_name LobbySkillsPage
extends Control
## A browsable skill carousel: profession passive plus the three current active skills.

signal loadout_selected(loadout: Dictionary)

const Catalog = preload("res://scripts/ui/lobby_skill_catalog.gd")
const Art = preload("res://scripts/ui/lobby_page_art.gd")
const GoldOutline: Shader = preload("res://assets/shaders/lobby_stone_gold_outline.gdshader")
const CREAM: Color = Color("fff5d4")
const GOLD: Color = Color("ffda79")
const MUTED: Color = Color("d6dfb8")
const FLOAT_AMPLITUDE: float = LobbyCardsPage.FLOAT_AMPLITUDE
const FLOAT_PERIOD: float = LobbyCardsPage.FLOAT_PERIOD

var active_slot: String = "damage"
var profession_id: String = "warrior"
var selected_loadout: Dictionary = BattleCatalog.warrior_loadout()
var preview_index: int = 0
var _items: Array[Dictionary] = []
var _carousel: Control
var _slots: Control
var _motion_active: bool = true
var _phase: float = 0.0
var _application_focused: bool = true
var _transition: float = 1.0
var _transition_direction: int = 1
var _center: Control
var _left: Control
var _right: Control
var _slot_buttons: Dictionary = {}
var _slot_indices: Dictionary = {"passive": 0, "damage": 0, "buff": 0, "mobility": 0}

func _ready() -> void:
	selected_loadout = BattleCatalog.sanitize_loadout(selected_loadout)
	_sync_equipped_indices()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "LobbySkillsPage"
	_carousel = Control.new()
	_carousel.name = "SkillCarousel"
	_carousel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(_carousel, self, Rect2(0, 0, 1280, 620))
	_slots = Control.new()
	_slots.name = "CurrentSkillSlots"
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(_slots, self, Rect2(0, 0, 1280, 620))
	_rebuild()

func set_motion_active(active: bool) -> void:
	_motion_active = active
	if not active:
		_transition = 1.0
		_apply_motion()

func set_profession(id: String) -> void:
	if profession_id == id or not ProfessionCatalog.is_available(id):
		return
	profession_id = id
	if is_node_ready():
		_rebuild()

func set_loadout(value: Dictionary) -> void:
	var sanitized: Dictionary = BattleCatalog.sanitize_loadout(value)
	if selected_loadout == sanitized:
		return
	selected_loadout = sanitized
	_sync_equipped_indices()
	if is_node_ready():
		_rebuild()

func _sync_equipped_indices() -> void:
	for slot: String in ["damage", "buff", "mobility"]:
		var items: Array[Dictionary] = Catalog.slot_items(slot, profession_id, selected_loadout)
		for index: int in range(items.size()):
			if str(items[index].id) == str(selected_loadout[slot]):
				_slot_indices[slot] = index
				if active_slot == slot:
					preview_index = index
				break

func advance(delta: float) -> void:
	if not _motion_active or not _application_focused or not is_visible_in_tree():
		return
	if get_tree() != null and get_tree().paused:
		return
	_phase = fposmod(_phase + maxf(0.0, delta), FLOAT_PERIOD)
	_transition = minf(1.0, _transition + maxf(0.0, delta) * 5.5)
	_apply_motion()

func select_slot(slot: String, show_equipped: bool = false) -> void:
	if slot not in ["passive", "damage", "buff", "mobility"]:
		return
	_slot_indices[active_slot] = preview_index
	active_slot = slot
	if show_equipped:
		_sync_equipped_indices()
	preview_index = int(_slot_indices.get(slot, 0))
	_transition = 0.0 if _motion_active else 1.0
	_transition_direction = 1
	_rebuild()

func browse(direction: int) -> void:
	if _items.size() <= 1:
		return
	preview_index = posmod(preview_index + direction, _items.size())
	_slot_indices[active_slot] = preview_index
	_transition = 0.0 if _motion_active else 1.0
	_transition_direction = direction
	_apply_preview_selection()
	_rebuild_carousel()
	_rebuild_slots()

func _apply_preview_selection() -> void:
	# Implemented choices apply immediately; future carousel items stay read-only.
	if active_slot not in ["damage", "buff", "mobility"] or bool(_items[preview_index].get("preview", true)):
		return
	var candidate: Dictionary = selected_loadout.duplicate(true)
	candidate[active_slot] = str(_items[preview_index].id)
	candidate = BattleCatalog.sanitize_loadout(candidate)
	if candidate == selected_loadout:
		return
	selected_loadout = candidate
	_items = Catalog.slot_items(active_slot, profession_id, selected_loadout)
	loadout_selected.emit(selected_loadout.duplicate(true))

func current_preview() -> Dictionary:
	return _items[preview_index].duplicate(true) if not _items.is_empty() else {}

func _rebuild() -> void:
	_items = Catalog.slot_items(active_slot, profession_id, selected_loadout)
	preview_index = posmod(preview_index, _items.size())
	_rebuild_carousel()
	_rebuild_slots()

func _rebuild_carousel() -> void:
	_clear_children(_carousel)
	var previous: Button = Art.arrow(_carousel, Rect2(89, 263, 69, 78), -1)
	previous.name = "PreviousSkill"
	previous.disabled = _items.size() <= 1
	previous.pressed.connect(func() -> void: browse(-1))
	var next: Button = Art.arrow(_carousel, Rect2(1122, 263, 69, 78), 1)
	next.name = "NextSkill"
	next.disabled = _items.size() <= 1
	next.pressed.connect(func() -> void: browse(1))
	_center = _detail_card(_items[preview_index])
	_left = null
	_right = null
	if _items.size() > 1:
		_left = _preview_card(_items[posmod(preview_index - 1, _items.size())], Rect2(190, 184, 205, 244), -1)
		_right = _preview_card(_items[posmod(preview_index + 1, _items.size())], Rect2(885, 184, 205, 244), 1)
		_carousel.move_child(_center, _carousel.get_child_count() - 1)
	_apply_motion()

func _detail_card(item: Dictionary) -> Control:
	var panel: Panel = Art.panel(_carousel, Rect2(420, 125, 440, 340))
	panel.name = "SelectedSkillCard"
	var outline: TextureRect = Art.picture(panel, LobbyRuneArt.PANEL, Rect2(0, 0, 440, 340))
	outline.name = "SelectedSkillGoldOutline"
	outline.stretch_mode = TextureRect.STRETCH_SCALE
	var outline_material: ShaderMaterial = ShaderMaterial.new()
	outline_material.shader = GoldOutline
	outline.material = outline_material
	Art.picture(panel, _texture(item), Rect2(20, 28, 160, 160))
	var title_size: int = 35 if str(item.name).length() <= 3 else 30
	var title: Label = Art.label(panel, _spaced(str(item.name)), Rect2(194, 30, 225, 51), title_size, CREAM)
	title.name = "SkillName"
	_badge(panel, str(item.badge), Rect2(195, 91, 184, 38), true)
	var tags: Array = item.tags
	for index: int in range(mini(2, tags.size())):
		_badge(panel, str(tags[index]), Rect2(195 + index * 108, 143, 99, 35), false)
	if bool(item.get("preview", false)):
		var marker: Label = Art.label(panel, "预览", Rect2(358, 8, 58, 22), 15, MUTED, true)
		marker.name = "PreviewMarker"
	Art.divider(panel, Rect2(27, 194, 386, 10))
	var stats: Label = Art.label(panel, str(item.stats), Rect2(20, 203, 400, 34), 22, CREAM, true)
	stats.name = "SkillStats"
	Art.divider(panel, Rect2(27, 246, 386, 8))
	# Establish wrapping before text so intrinsic line width cannot resize the card.
	# Two bold CJK lines need 62 px including spacing; leave 18 px inside the frame.
	var description: Label = Art.label(panel, "", Rect2(26, 258, 388, 64), 19, CREAM, true)
	description.name = "SkillDescription"
	description.add_theme_font_override("font", Art.BOLD)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	description.max_lines_visible = 2
	description.clip_text = true
	description.text = str(item.description)
	description.size = Vector2(388, 64)
	return panel

func _preview_card(item: Dictionary, rectangle: Rect2, direction: int) -> Control:
	var panel: Panel = Art.panel(_carousel, rectangle)
	panel.name = "PreviousSkillCard" if direction < 0 else "NextSkillCard"
	Art.picture(panel, _texture(item), Rect2(34, 22, 137, 137))
	Art.label(panel, item.name, Rect2(10, 159, 185, 39), 27 if str(item.name).length() < 4 else 24, CREAM, true)
	var tags: Array = item.tags
	for index: int in range(mini(2, tags.size())):
		_badge(panel, str(tags[index]), Rect2(18 + index * 87, 205, 81, 29), false)
	# The whole small card browses; its label and image remain purely decorative.
	var target: Button = Button.new()
	target.flat = true
	target.focus_mode = Control.FOCUS_NONE
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		target.add_theme_stylebox_override(state, empty)
	Art.put(target, panel, Rect2(0, 0, rectangle.size.x, rectangle.size.y))
	target.pressed.connect(func() -> void: browse(direction))
	return panel

func _rebuild_slots() -> void:
	_clear_children(_slots)
	_slot_buttons.clear()
	var definitions: Array[Dictionary] = [
		{"slot": "passive", "label": "被动"},
		{"slot": "damage", "label": "伤害"},
		{"slot": "buff", "label": "增益"},
		{"slot": "mobility", "label": "位移"},
	]
	for index: int in range(definitions.size()):
		var slot: String = definitions[index].slot
		var current: Dictionary = Catalog.current_slot(slot, profession_id, selected_loadout)
		var rectangle: Rect2 = Rect2(238 + index * 209, 493, 188, 88)
		var button: Button = Art.button(_slots, "", rectangle, slot == active_slot)
		button.name = "SkillSlot" + slot.capitalize()
		button.pressed.connect(func() -> void: select_slot(slot))
		Art.picture(button, _texture(current), Rect2(4, 6, 76, 76))
		Art.label(button, str(definitions[index].label), Rect2(82, 7, 99, 27), 20, CREAM, true)
		_slot_divider(button, Vector2(109, 41), 46.0)
		var current_name: Label = Art.label(button, str(current.name), Rect2(81, 46, 101, 30), 22, CREAM, true)
		current_name.name = "CurrentSlotName"
		_slot_buttons[slot] = button

func _badge(parent: Control, value: String, rectangle: Rect2, gold_fill: bool) -> void:
	if gold_fill:
		var badge: LobbySkillBadge = LobbySkillBadge.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Art.put(badge, parent, rectangle)
		Art.label(badge, value, Rect2(5, -1, rectangle.size.x - 10, rectangle.size.y + 1), 24, Color("233629"), true)
		return
	var panel: Panel = Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("e6bd64") if gold_fill else Color("294235")
	style.border_color = Color("ffdf88")
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.shadow_color = Color(0.02, 0.08, 0.04, 0.28)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 2)
	panel.add_theme_stylebox_override("panel", style)
	Art.put(panel, parent, rectangle)
	var font_size: int = 24 if gold_fill else (18 if rectangle.size.y < 32 else 21)
	Art.label(panel, value, Rect2(3, -1, rectangle.size.x - 6, rectangle.size.y + 1), font_size, Color("233629") if gold_fill else CREAM, true)

func _spaced(value: String) -> String:
	var spaced: String = ""
	for index: int in range(value.length()):
		if index > 0:
			spaced += " "
		spaced += value[index]
	return spaced

func _slot_divider(parent: Control, point: Vector2, width: float) -> void:
	var left: ColorRect = ColorRect.new()
	left.color = GOLD
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(left, parent, Rect2(point, Vector2(width * 0.5 - 4.0, 1.0)))
	var right: ColorRect = ColorRect.new()
	right.color = GOLD
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(right, parent, Rect2(point + Vector2(width * 0.5 + 4.0, 0), Vector2(width * 0.5 - 4.0, 1.0)))
	var diamond: ColorRect = ColorRect.new()
	diamond.color = GOLD
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(diamond, parent, Rect2(point + Vector2(width * 0.5 - 3.0, -3.0), Vector2(6, 6)))
	diamond.pivot_offset = Vector2(3, 3)
	diamond.rotation = PI * 0.25

func _texture(item: Dictionary) -> Texture2D:
	return Art.icon(str(item.icon)) if item.has("icon") else Art.rune_icon(int(item.get("rune", 0)))

func _apply_motion() -> void:
	if not is_instance_valid(_center):
		return
	var remaining: float = pow(1.0 - _transition, 3.0)
	var float_offset: float = sin(_phase * TAU / FLOAT_PERIOD) * FLOAT_AMPLITUDE
	_center.position = Vector2(420 + remaining * 24.0 * _transition_direction, 125 + float_offset)
	_center.modulate.a = 1.0 - remaining * 0.35
	if is_instance_valid(_left):
		_left.position = Vector2(190 + remaining * 12.0 * _transition_direction, 184 + float_offset)
		_left.modulate.a = 1.0 - remaining * 0.25
	if is_instance_valid(_right):
		_right.position = Vector2(885 + remaining * 12.0 * _transition_direction, 184 + float_offset)
		_right.modulate.a = 1.0 - remaining * 0.25

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_application_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_application_focused = true

func _clear_children(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
