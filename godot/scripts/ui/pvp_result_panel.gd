class_name PvpResultPanel
extends Control
## The real network-match result overlay; receives only server-confirmed results.

signal home_requested

const DESIGN_SIZE: Vector2 = Vector2(1280, 720)
const GOLD: Color = Color("f4d080")
const INK: Color = Color("fff0c1")
var stage: Control
var _title: Label
var _eyebrow: Label
var _score: Label
var _reason: Label
var _details: Label
var _seal: ResultSeal
var _data: Dictionary = {}
var _show_requested: bool = false


class ResultSeal extends Control:
	var accent: Color = Color("f4d080")

	func _draw() -> void:
		var center := Vector2(90, 69)
		draw_circle(center, 50, Color(accent, 0.06))
		draw_arc(center, 48, 0, TAU, 64, Color(accent, 0.35), 1.0, true)
		for side: int in [-1, 1]:
			for i: int in range(7):
				var angle: float = -0.28 + float(i) * 0.22
				var point: Vector2 = center + Vector2(side * cos(angle) * 61, sin(angle) * 57)
				var stem: Vector2 = Vector2(side * 8, -11).rotated(side * angle)
				var leaf := PackedVector2Array([point, point + stem + Vector2(side * 2, 8), point + stem * 1.7, point + Vector2(-side * 2, -11)])
				draw_colored_polygon(leaf, Color(accent, 0.72))
		var diamond := PackedVector2Array([center + Vector2(0, -40), center + Vector2(30, 0), center + Vector2(0, 40), center + Vector2(-30, 0), center + Vector2(0, -40)])
		draw_colored_polygon(diamond, Color("25483b"))
		draw_polyline(diamond, accent, 2.0, true)
		draw_line(center + Vector2(0, -23), center + Vector2(0, 22), accent, 5, true)
		draw_line(center + Vector2(-13, 8), center + Vector2(13, 8), accent, 4, true)
		draw_colored_polygon(PackedVector2Array([center + Vector2(0, -33), center + Vector2(5, -21), center + Vector2(-5, -21)]), accent)


func _ready() -> void:
	name = "PvpResultPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.085, 0.07, 0.83)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size = DESIGN_SIZE
	add_child(stage)
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("132d25")
	style.border_color = Color("9d9563")
	style.set_border_width_all(2)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0, 0.025, 0.015, 0.55)
	style.shadow_size = 35
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LobbyPageArt.put(panel, stage, Rect2(310, 49, 660, 622))
	var inset := Panel.new()
	var inset_style := StyleBoxFlat.new()
	inset_style.bg_color = Color(0, 0, 0, 0)
	inset_style.border_color = Color(0.8, 0.74, 0.45, 0.22)
	inset_style.set_border_width_all(1)
	inset_style.set_corner_radius_all(17)
	inset.add_theme_stylebox_override("panel", inset_style)
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LobbyPageArt.put(inset, stage, Rect2(322, 61, 636, 598))
	_eyebrow = LobbyPageArt.label(stage, "FRIEND DUEL  /  好友对战", Rect2(385, 82, 510, 28), 15, Color("b7c8ac"), true)
	_seal = ResultSeal.new()
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LobbyPageArt.put(_seal, stage, Rect2(550, 112, 180, 139))
	_title = LobbyPageArt.label(stage, "胜 利", Rect2(350, 246, 580, 91), 68, GOLD, true)
	_title.name = "PvpResultTitle"
	_reason = LobbyPageArt.label(stage, "三次击杀，胜负已定", Rect2(360, 339, 560, 31), 19, Color("b7c8ac"), true)
	var divider := ColorRect.new()
	divider.color = Color(0.8, 0.74, 0.45, 0.3)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LobbyPageArt.put(divider, stage, Rect2(402, 389, 476, 1))
	_score = LobbyPageArt.label(stage, "3  :  1", Rect2(430, 397, 420, 68), 48, INK, true)
	_score.name = "PvpFinalScore"
	LobbyPageArt.label(stage, "你", Rect2(387, 418, 88, 28), 17, Color("9dd8b2"), true)
	LobbyPageArt.label(stage, "对手", Rect2(805, 418, 88, 28), 17, Color("e0b39a"), true)
	_details = LobbyPageArt.label(stage, "", Rect2(365, 470, 550, 32), 16, Color("a4bba5"), true)
	_details.name = "PvpResultDetails"
	var back: Button = LobbyPageArt.button(stage, "返回首页", Rect2(438, 531, 404, 79), true)
	back.name = "PvpResultHomeButton"
	back.add_theme_font_size_override("font_size", 27)
	back.pressed.connect(func() -> void: home_requested.emit())
	LobbyPageArt.label(stage, "再约一局，不服再战", Rect2(400, 615, 480, 26), 15, Color("91a98f"), true)
	resized.connect(_layout)
	_layout()
	_apply_data()
	visible = _show_requested


func show_result(data: Dictionary) -> void:
	_data = data.duplicate(true)
	_show_requested = true
	if not is_node_ready():
		return
	_apply_data()
	show()


func _apply_data() -> void:
	if not is_instance_valid(_title):
		return
	var outcome: String = str(_data.get("outcome", "victory"))
	_title.text = {"victory": "胜 利", "defeat": "惜 败", "draw": "平 局"}.get(outcome, "战斗结束")
	var accent: Color = GOLD if outcome == "victory" else Color("c7b4a1") if outcome == "defeat" else Color("a8d9d1")
	_title.add_theme_color_override("font_color", accent)
	_seal.accent = accent
	_seal.queue_redraw()
	var reason: String = str(_data.get("reason", ""))
	var descriptions: Dictionary = {
		"three_kills": "三次击杀，胜负已定", "kills": "三次击杀，胜负已定", "kill_limit": "三次击杀，胜负已定",
		"core_destroyed": "核心已毁，战斗结束", "core": "核心已毁，战斗结束",
		"forfeit": "对手已退出战斗", "leave": "对手已退出战斗", "disconnect": "对手离线，战斗结束", "disconnect_timeout": "对手离线，战斗结束", "opponent_left": "对手已退出战斗",
		"draw": "势均力敌，下次再分高下", "simultaneous": "同刻达成目标，本局平局",
	}
	_reason.text = descriptions.get(reason, "战斗结束，感谢这场较量")
	if outcome == "defeat" and reason in ["forfeit", "leave", "disconnect", "disconnect_timeout", "opponent_left"]:
		_reason.text = "本局已结束"
	if outcome == "draw":
		_reason.text = "势均力敌，下次再分高下"
	_score.text = "%d  :  %d" % [int(_data.get("my_kills", 0)), int(_data.get("opponent_kills", 0))]
	var seconds: int = maxi(0, int(float(_data.get("elapsed", 0.0))))
	_details.text = "对战用时 %02d:%02d    ·    房间 %s" % [seconds / 60, seconds % 60, str(_data.get("room_code", "----"))]


func _layout() -> void:
	if not is_instance_valid(stage):
		return
	var factor: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	stage.scale = Vector2.ONE * factor
	stage.position = (size - DESIGN_SIZE * factor) * 0.5
