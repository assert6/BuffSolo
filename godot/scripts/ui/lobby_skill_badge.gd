class_name LobbySkillBadge
extends Control
## Beveled gold badge with a brighter center for the selected skill's power.

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cut: float = minf(11.0, h * 0.28)
	var outer: PackedVector2Array = _hex(0.0, w, h, cut)
	var inner: PackedVector2Array = _hex(2.5, w, h, cut)
	draw_colored_polygon(outer, Color("70471c"))
	draw_colored_polygon(inner, Color("fbe083"))
	var center: Vector2 = Vector2(w * 0.5, h * 0.45)
	for i: int in range(6):
		var a: Vector2 = inner[i]
		var b: Vector2 = inner[(i + 1) % 6]
		var edge_color: Color = Color("e7aa3f") if a.x < w * 0.32 or a.x > w * 0.68 else Color("f5ce68")
		draw_polygon(PackedVector2Array([center, a, b]), PackedColorArray([Color("fff3b9"), edge_color, edge_color]))
	draw_line(Vector2(cut + 5, 3), Vector2(w - cut - 5, 3), Color("fff1ae", 0.9), 1.5)
	draw_line(Vector2(cut + 5, h - 3), Vector2(w - cut - 5, h - 3), Color("8d5722", 0.75), 1.0)

func _hex(inset: float, w: float, h: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cut + inset, inset), Vector2(w - cut - inset, inset),
		Vector2(w - inset, h * 0.5), Vector2(w - cut - inset, h - inset),
		Vector2(cut + inset, h - inset), Vector2(inset, h * 0.5),
	])
