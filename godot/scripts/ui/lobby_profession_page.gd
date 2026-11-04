class_name LobbyProfessionPage
extends Control
## Content for the shared 1280×720 lobby shell. Previewing a locked profession
## never changes the actual battle profession or substitutes a warrior model.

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
	{
		"id": "tank", "name": "坦克", "icon": "helmet", "health": 1500, "attack": 65,
		"passive": "坚壁", "passive_icon": "shield",
		"description": "单次伤害经过减伤后，不超过自身最大生命的 15%。",
	},
	{
		"id": "archer", "name": "射手", "icon": "bow", "health": 900, "attack": 85,
		"passive": "穿透", "passive_icon": "bow",
		"description": "对非建筑敌人的每第 3 次有效普攻，忽略目标 30% 护甲。",
	},
]

# This remains the real playable profession. Arrows update preview_profession only.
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
	_refresh()


func browse(offset: int) -> void:
	_preview_index = posmod(_preview_index + offset, PROFESSIONS.size())
	_refresh()
	preview_changed.emit(preview_profession)


func show_profession(id: String) -> void:
	for index: int in range(PROFESSIONS.size()):
		if str(PROFESSIONS[index].id) == id:
			_preview_index = index
			if is_node_ready():
				_refresh()
			return


func _refresh() -> void:
	var profession: Dictionary = PROFESSIONS[_preview_index]
	preview_profession = str(profession.id)
	var playable: bool = preview_profession == "warrior"
	presentation.visible = playable
	_future_icon.visible = not playable
	_future_note.visible = not playable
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
	Art.picture(_detail, Art.icon(str(profession.icon)), Rect2(56, 31, 77, 77))
	Art.label(_detail, str(profession.name), Rect2(145, 31, 258, 77), 44, Art.INK)
	_separator(Vector2(49, 119), 366)
	_stat_row("heart", "生命", int(profession.health), 134)
	_stat_row("sword", "攻击", int(profession.attack), 199)
	_separator(Vector2(49, 275), 366)
	Art.picture(_detail, Art.icon(str(profession.passive_icon)), Rect2(56, 296, 78, 78))
	Art.label(_detail, "被动 · " + str(profession.passive), Rect2(155, 292, 260, 36), 26, Art.INK)
	var description: Label = Art.label(_detail, str(profession.description), Rect2(155, 334, 260, 90), 20, Art.INK)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_refresh_motion()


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
	if _motion_active and is_visible_in_tree() and preview_profession == "warrior":
		presentation.advance(delta, true)


func set_motion_active(active: bool) -> void:
	_motion_active = active
	_refresh_motion()


func _refresh_motion() -> void:
	if is_instance_valid(presentation) and is_instance_valid(presentation.viewport):
		presentation.set_active(_motion_active and is_visible_in_tree() and preview_profession == "warrior")


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_refresh_motion()


func _react() -> void:
	if _motion_active and is_visible_in_tree() and preview_profession == "warrior":
		presentation.knight.react()
