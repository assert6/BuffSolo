class_name LobbyIcon
extends Control
## Resolution-independent icons for the forest lobby.

var kind: StringName = &"sword"
var ink: Color = Color("476b36")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var factor: float = minf(size.x, size.y) / 48.0
	draw_set_transform((size - Vector2.ONE * 48.0 * factor) * 0.5, 0.0, Vector2.ONE * factor)
	match kind:
		&"shield", &"class":
			draw_colored_polygon(PackedVector2Array([Vector2(24, 4), Vector2(42, 12), Vector2(38, 32), Vector2(24, 44), Vector2(10, 32), Vector2(6, 12)]), ink)
			var accent: Color = Color("476b36") if ink.get_luminance() > 0.6 else Color("fff5d9")
			draw_line(Vector2(24, 13), Vector2(24, 34), accent, 4, true)
			draw_line(Vector2(16, 21), Vector2(32, 21), accent, 4, true)
		&"book":
			_line([Vector2(24, 12), Vector2(10, 7), Vector2(5, 9), Vector2(5, 37), Vector2(12, 35), Vector2(24, 40), Vector2(36, 35), Vector2(43, 37), Vector2(43, 9), Vector2(38, 7), Vector2(24, 12), Vector2(24, 40)])
			for y: int in [18, 25]:
				draw_line(Vector2(11, y), Vector2(18, y + 2), ink, 2.5, true)
				draw_line(Vector2(30, y + 2), Vector2(37, y), ink, 2.5, true)
		&"cards":
			_line([Vector2(10, 35), Vector2(4, 11), Vector2(27, 5), Vector2(30, 10)])
			_line([Vector2(15, 13), Vector2(40, 13), Vector2(40, 42), Vector2(15, 42), Vector2(15, 13)])
			draw_colored_polygon(PackedVector2Array([Vector2(27, 20), Vector2(33, 28), Vector2(27, 35), Vector2(21, 28)]), ink)
		&"target":
			draw_arc(Vector2(23, 26), 17, 0, TAU, 40, ink, 3.5, true)
			draw_arc(Vector2(23, 26), 9, 0, TAU, 28, ink, 3, true)
			draw_line(Vector2(23, 26), Vector2(42, 6), ink, 4, true)
			_line([Vector2(35, 6), Vector2(42, 6), Vector2(42, 13)])
		&"dash":
			_line([Vector2(21, 9), Vector2(36, 24), Vector2(21, 39)], 5)
			_line([Vector2(7, 14), Vector2(17, 24), Vector2(7, 34)], 4)
		&"gear":
			draw_arc(Vector2(24, 24), 12, 0, TAU, 32, ink, 7, true)
			for i: int in range(8):
				var axis: Vector2 = Vector2.from_angle(float(i) * TAU / 8.0)
				draw_line(Vector2(24, 24) + axis * 12, Vector2(24, 24) + axis * 20, ink, 7, true)
		&"lock":
			draw_arc(Vector2(24, 19), 9, PI, TAU, 20, ink, 4, true)
			draw_style_box(_rounded(ink), Rect2(11, 20, 26, 22))
			draw_line(Vector2(24, 28), Vector2(24, 34), Color("fff5d9"), 3, true)
		_:
			draw_colored_polygon(PackedVector2Array([Vector2(33, 5), Vector2(42, 5), Vector2(42, 14), Vector2(20, 36), Vector2(12, 28)]), ink)
			draw_line(Vector2(9, 25), Vector2(23, 39), ink, 5, true)
			draw_line(Vector2(15, 33), Vector2(7, 42), ink, 6, true)


func _line(points: Array[Vector2], width: float = 3.0) -> void:
	draw_polyline(PackedVector2Array(points), ink, width, true)


func _rounded(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	return style
