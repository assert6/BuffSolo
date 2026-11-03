class_name LobbyAtmosphere
extends Control
## Separate sky clouds and foreground leaves; no per-frame texture allocations.

var phase: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func advance(delta: float) -> void:
	phase += delta
	queue_redraw()


func _draw() -> void:
	# Slow translucent clouds in the sky, rendered before the hero and menu.
	for i: int in range(3):
		var x: float = fmod(phase * (5.0 + i) + i * 410.0, 1600.0) - 180.0
		var y: float = 100.0 + i * 36.0
		draw_set_transform(Vector2(x, y), 0, Vector2(1.8, 0.40))
		for j: int in range(4):
			draw_circle(Vector2(j * 22, sin(j * 2.0) * 8), 31.0 - j * 3, Color(1, 1, 1, 0.055), true, -1, true)
	# Sparse windblown leaves at different speeds to give depth.
	for i: int in range(8):
		var progress: float = fmod(phase * (0.035 + i * 0.003) + i * 0.127, 1.0)
		var point: Vector2 = Vector2(80 + progress * 1190, 90 + progress * 470 + sin(phase + i) * 28)
		var angle: float = phase * 0.8 + i
		draw_set_transform(point, angle, Vector2(1.0, 0.6 + sin(phase * 1.3 + i) * 0.2))
		var color: Color = Color("a9be45") if i % 2 == 0 else Color("d6ce68")
		color.a = 0.7
		draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(-2, -4), Vector2(7, -2), Vector2(9, 0), Vector2(1, 5), Vector2(-5, 3)]), color)
		draw_line(Vector2(-7, 1), Vector2(7, 0), Color("71894f"), 1.0, true)
	draw_set_transform(Vector2.ZERO)
