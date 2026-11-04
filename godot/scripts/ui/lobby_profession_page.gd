class_name LobbyProfessionPage
extends Control
## Browsing an available profession selects its model, attributes and passive.

signal preview_changed(profession: String)

const Art = preload("res://scripts/ui/lobby_page_art.gd")
const PROFESSIONS: Array[Dictionary] = [
	{
		"id": "warrior", "name": "战士", "icon": "warrior", "health": 1100, "attack": 90,
		"passive": "嗜血", "passive_icon": "blood",
		"description": "普攻对非建筑敌人造成生命伤害后，恢复已损生命的 2%。",
	},
	{
		"id": "assassin", "name": "刺客", "icon": "daggers", "health": 800, "attack": 105,
		"passive": "暗影", "passive_icon": "daggers",
		"description": "连续 3 秒未造成且未受到敌方伤害，下次有效普攻必定暴击。",
	},
	{
		"id": "mage", "name": "法师", "icon": "wand", "health": 850, "attack": 95,
		"passive": "共鸣", "passive_icon": "wand",
		"description": "连续命中同一敌人，后续伤害逐层增加，最高增加 25%。",
	},
	# 坦克暂不开放；模型与职业实现就绪后再加入选择列表。
	# {"id": "tank", "name": "坦克", "icon": "helmet", "passive_icon": "shield"},
	{
		"id": "archer", "name": "射手", "icon": "bow", "health": 900, "attack": 85,
		"passive": "穿透", "passive_icon": "bow",
		"description": "对非建筑敌人的每第 3 次有效普攻，忽略目标 30% 护甲。",
	},
]

# Current selection is propagated through the lobby shell into the next battle.
var selected_profession: String = "warrior"
var preview_profession: String = "warrior"
var presentation: LobbyPresentation
var _preview_index: int = 0
var _motion_active: bool = true
var _detail: Control
var _future_icon: TextureRect
var _future_note: Label
var _name_label: Label


func _ready() -> void:
	name = "LobbyProfessionPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280, 720)
	presentation = LobbyPresentation.new()
	presentation.name = "ProfessionWarriorModel"
	Art.put(presentation, self, Rect2(167, 113, 530, 495))
	presentation.hero_pressed.connect(_react)
	_future_icon = Art.picture(self, Art.icon("warrior"), Rect2(301, 220, 264, 264))
	_future_icon.name = "ProfessionFutureIcon"
	_future_note = Art.label(self, "职业预览 · 尚未开放", Rect2(230, 487, 405, 40), 21, Art.INK, true)
	_future_note.name = "ProfessionPreviewNote"
	Art.picture(self, LobbyRuneArt.bar(), Rect2(304, 552, 258, 62))
	_name_label = Art.label(self, "战士", Rect2(324, 559, 218, 47), 33, Art.INK, true)
	var previous: Button = Art.arrow(self, Rect2(91, 320, 72, 82), -1)
	previous.name = "PreviousProfessionButton"
	previous.tooltip_text = "查看上一个职业"
	previous.pressed.connect(browse.bind(-1))
	var next: Button = Art.arrow(self, Rect2(678, 320, 72, 82), 1)
	next.name = "NextProfessionButton"
	next.tooltip_text = "查看下一个职业"
	next.pressed.connect(browse.bind(1))
	for index: int in range(PROFESSIONS.size()):
		if str(PROFESSIONS[index].id) == selected_profession:
			_preview_index = index
			break
	_refresh()


func browse(offset: int) -> void:
	_preview_index = posmod(_preview_index + offset, PROFESSIONS.size())
	_refresh()


func show_profession(id: String) -> void:
	for index: int in range(PROFESSIONS.size()):
		if str(PROFESSIONS[index].id) == id:
			_preview_index = index
			if is_node_ready():
				_refresh()
			else:
				selected_profession = id
			return


func _refresh() -> void:
	var profession: Dictionary = PROFESSIONS[_preview_index].duplicate(true)
	var rules: Dictionary = ProfessionCatalog.definition(str(profession.id))
	profession.name = rules.name
	profession.health = rules.base.max_hp
	profession.attack = rules.base.attack
	profession.passive = rules.passive
	profession.description = LobbySkillCatalog.current_slot("passive", str(profession.id)).description
	preview_profession = str(profession.id)
	var has_model: bool = LobbyPresentation.supports_profession(preview_profession)
	presentation.visible = has_model
	if has_model:
		presentation.show_profession(preview_profession)
	_future_icon.visible = not has_model
	_future_note.hide()
	_future_icon.texture = Art.icon(str(profession.icon))
	_name_label.text = str(profession.name)
	if is_instance_valid(_detail):
		remove_child(_detail)
		_detail.queue_free()
	_detail = Control.new()
	_detail.name = "ProfessionDetails"
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(_detail, self, Rect2(750, 140, 464, 455))
	Art.panel(_detail, Rect2(0, 0, 464, 455))
	var title_width: float = Art.BOLD.get_string_size(str(profession.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x + 4.0
	var title_left: float = (464.0 - (77.0 + 12.0 + title_width)) * 0.5
	Art.picture(_detail, Art.icon(str(profession.icon)), Rect2(title_left, 31, 77, 77))
	Art.label(_detail, str(profession.name), Rect2(title_left + 89.0, 31, title_width, 77), 44, Art.INK)
	_separator(Vector2(49, 119), 366)
	_stat_row("heart", "生命", int(profession.health), 134)
	_stat_row("sword", "攻击", int(profession.attack), 199)
	_separator(Vector2(49, 275), 366)
	Art.picture(_detail, Art.icon(str(profession.passive_icon)), Rect2(56, 288, 64, 64))
	Art.label(_detail, "被动 · " + str(profession.passive), Rect2(140, 298, 275, 36), 26, Art.INK)
	var description: Label = Art.label(_detail, "", Rect2(56, 355, 352, 80), 18, Art.INK)
	description.name = "ProfessionPassiveDescription"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	description.text = str(profession.description)
	description.size = Vector2(352, 80)
	_detail.tooltip_text = str(rules.passive_description)
	_refresh_motion()
	if selected_profession != preview_profession:
		selected_profession = preview_profession
		preview_changed.emit(selected_profession)


func _stat_row(icon_key: String, title: String, value: int, y: float) -> void:
	var bar: TextureRect = Art.picture(_detail, LobbyRuneArt.bar(), Rect2(39, y, 387, 60))
	bar.stretch_mode = TextureRect.STRETCH_SCALE
	Art.picture(_detail, Art.icon(icon_key), Rect2(62, y + 9, 42, 42))
	Art.label(_detail, title, Rect2(115, y + 6, 132, 47), 27, Art.INK)
	var number: Label = Art.label(_detail, str(value), Rect2(263, y + 6, 134, 47), 31, Art.INK)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _separator(point: Vector2, width: float) -> void:
	var left: ColorRect = ColorRect.new()
	left.color = Color(Art.GOLD, 0.65)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(left, _detail, Rect2(point, Vector2(width, 1)))
	var diamond: ColorRect = ColorRect.new()
	diamond.color = Art.GOLD
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(diamond, _detail, Rect2(point + Vector2(width * 0.5 - 4, -4), Vector2(8, 8)))
	diamond.pivot_offset = Vector2(4, 4)
	diamond.rotation = PI * 0.25


func advance(delta: float) -> void:
	if _motion_active and is_visible_in_tree() and presentation.visible:
		presentation.advance(delta, true)


func set_motion_active(active: bool) -> void:
	_motion_active = active
	_refresh_motion()


func _refresh_motion() -> void:
	if is_instance_valid(presentation) and is_instance_valid(presentation.viewport):
		presentation.set_active(_motion_active and is_visible_in_tree() and presentation.visible)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_refresh_motion()


func _react() -> void:
	if _motion_active and is_visible_in_tree() and presentation.visible:
		presentation.knight.react()
