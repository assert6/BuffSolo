class_name SkillPreview
extends Control
## 仅用于布局预览，没有绑定攻击或技能行为。

var title: String = ""
var slot_text: String = ""
var icon_kind: int = 0
var accent: Color = Color("94cdbd")
var large: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(0.0, size.y - 23.0)
	label.size = Vector2(size.x, 22.0)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("b1c7bf"))
	add_child(label)
	if not slot_text.is_empty():
		var slot: Label = Label.new()
		slot.text = slot_text
		slot.position = Vector2(8.0, 1.0)
		slot.add_theme_font_size_override("font_size", 12)
		slot.add_theme_color_override("font_color", Color("8caaa1"))
		add_child(slot)
	queue_redraw()


func _draw() -> void:
	var r: float = size.x * 0.44
	var c: Vector2 = Vector2(size.x * 0.5, r + 3.0)
	draw_circle(c + Vector2(0.0, 4.0), r + 4.0, Color(0.02, 0.07, 0.08, 0.22))
	draw_circle(c, r, Color(0.055, 0.12, 0.14, 0.82))
	draw_arc(c, r, 0.0, TAU, 64, Color(accent, 0.4), 2.0, true)
	draw_arc(c, r - 5.0, -PI * 0.75, PI * 0.5, 40, Color(accent, 0.16), 1.0, true)
	var color: Color = Color(accent, 0.65)
	var w: float = 3.0 if large else 2.0
	match icon_kind:
		0:
			draw_line(c + Vector2(-14.0, 14.0), c + Vector2(14.0, -14.0), color, w + 1.0, true)
			draw_line(c + Vector2(-10.0, 4.0), c + Vector2(-2.0, 12.0), color, w, true)
			draw_line(c + Vector2(5.0, -15.0), c + Vector2(15.0, -15.0), color, w, true)
			draw_line(c + Vector2(15.0, -15.0), c + Vector2(15.0, -5.0), color, w, true)
		1:
			draw_arc(c, 16.0, -PI * 0.8, PI * 0.6, 28, color, w, true)
			draw_arc(c, 8.0, 0.0, PI * 1.7, 28, color, w, true)
			draw_line(c + Vector2(10.0, -16.0), c + Vector2(17.0, -11.0), color, w, true)
		2:
			var shield: PackedVector2Array = PackedVector2Array([c + Vector2(0.0, -18.0), c + Vector2(15.0, -11.0), c + Vector2(12.0, 8.0), c + Vector2(0.0, 18.0), c + Vector2(-12.0, 8.0), c + Vector2(-15.0, -11.0), c + Vector2(0.0, -18.0)])
			draw_polyline(shield, color, w, true)
			draw_line(c + Vector2(0.0, -7.0), c + Vector2(0.0, 7.0), color, w, true)
		3:
			for offset: float in [-7.0, 4.0]:
				draw_polyline(PackedVector2Array([c + Vector2(offset - 7.0, -12.0), c + Vector2(offset + 5.0, 0.0), c + Vector2(offset - 7.0, 12.0)]), color, w, true)
