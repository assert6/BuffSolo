class_name LobbyRuneSlot
extends Control
## Small beveled stone recesses remain crisp at any window scale.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var button: Button = get_parent() as Button
	for event: Signal in [button.mouse_entered, button.mouse_exited, button.focus_entered, button.focus_exited, button.button_down, button.button_up]:
		event.connect(queue_redraw)

func _outline(inset: float) -> PackedVector2Array:
	var edge: float = 12
	return PackedVector2Array([Vector2(inset + edge, inset), Vector2(size.x - inset - edge, inset), Vector2(size.x - inset, inset + edge), Vector2(size.x - inset, size.y - inset - edge), Vector2(size.x - inset - edge, size.y - inset), Vector2(inset + edge, size.y - inset), Vector2(inset, size.y - inset - edge), Vector2(inset, inset + edge)])

func _draw() -> void:
	var button: Button = get_parent() as Button
	var lit: bool = button.is_hovered() or button.has_focus()
	var outer: PackedVector2Array = _outline(1)
	var inner: PackedVector2Array = _outline(8)
	draw_colored_polygon(outer, Color("d1bd7e") if lit else Color("7a8266"))
	for i: int in range(8):
		var shade: Color = Color("667468") if i < 2 or i == 7 else Color("344039")
		if lit:
			shade = shade.lightened(0.13)
		draw_colored_polygon(PackedVector2Array([outer[i], outer[(i + 1) % 8], inner[(i + 1) % 8], inner[i]]), shade)
	draw_colored_polygon(inner, Color("1e332e") if button.is_pressed() else Color("2b4039"))
	var edge: PackedVector2Array = PackedVector2Array([outer[7], outer[0], outer[1], outer[2]])
	draw_polyline(edge, Color("d1bd7e") if lit else Color("9b9e78"), 1.2, true)
