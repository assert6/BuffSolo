class_name LobbyRuneOrnament
extends Control
## Faceted emerald and gold separator, sized with the surrounding panel.

var crystal: bool = true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var center: Vector2 = Vector2(size.x * 0.5, size.y - 8)
	var gold: Color = Color("e2c172")
	draw_line(center + Vector2(-84, 0), center + Vector2(-12, 0), gold, 1.3, true)
	draw_line(center + Vector2(12, 0), center + Vector2(84, 0), gold, 1.3, true)
	draw_colored_polygon(PackedVector2Array([center + Vector2(0, -5), center + Vector2(5, 0), center + Vector2(0, 5), center + Vector2(-5, 0)]), gold)
	if not crystal:
		return
	var p: Vector2 = Vector2(size.x * 0.5, 18)
	for i: int in range(3):
		draw_circle(p, 20 + i * 6, Color(0.4, 1.0, 0.65, 0.035))
	var top: Vector2 = p + Vector2(0, -25)
	var bottom: Vector2 = p + Vector2(0, 25)
	var left: Vector2 = p + Vector2(-14, 0)
	var right: Vector2 = p + Vector2(14, 0)
	draw_colored_polygon(PackedVector2Array([top, left, p]), Color("ceffc5"))
	draw_colored_polygon(PackedVector2Array([top, p, right]), Color("87e699"))
	draw_colored_polygon(PackedVector2Array([left, bottom, p]), Color("54bb7b"))
	draw_colored_polygon(PackedVector2Array([p, bottom, right]), Color("25875a"))
