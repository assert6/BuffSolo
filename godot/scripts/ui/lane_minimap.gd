class_name LaneMinimap
extends Control

var hero_x: float = -5.0
var definition: LaneDefinition = LaneDefinition.new()
var lane_direction: Vector2 = Vector2(1.0, -0.8).normalized()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var half_span: float = minf(
		(size.x - 32.0) * 0.5 / maxf(absf(lane_direction.x), 0.001),
		(size.y - 12.0) * 0.5 / maxf(absf(lane_direction.y), 0.001)
	)
	var start: Vector2 = size * 0.5 - lane_direction * half_span
	var end: Vector2 = size * 0.5 + lane_direction * half_span
	draw_line(start, end, Color("415b57"), 8.0, true)
	draw_line(start, end, Color("83938a"), 2.0, true)
	var river: Vector2 = start.lerp(end, _ratio(definition.river_x))
	var across: Vector2 = Vector2(-lane_direction.y, lane_direction.x)
	draw_line(river - across * 13.0, river + across * 13.0, Color("59acbb"), 5.0, true)
	for friendly: bool in [true, false]:
		var color: Color = Color("72d9c0") if friendly else Color("daaa7c")
		var core_position: Vector2 = definition.core_position if friendly else definition.enemy_core_position
		var core: Vector2 = start.lerp(end, _ratio(core_position.x))
		draw_rect(Rect2(core - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), color)
		var towers: Array[Vector2] = definition.friendly_tower_positions if friendly else definition.tower_positions
		for tower: Vector2 in towers:
			var p: Vector2 = start.lerp(end, _ratio(tower.x))
			draw_rect(Rect2(p - Vector2(3.0, 4.0), Vector2(6.0, 8.0)), color)
	var hero: Vector2 = start.lerp(end, _ratio(hero_x))
	draw_circle(hero, 8.0, Color(0.45, 0.96, 0.8, 0.14))
	draw_circle(hero, 4.0, Color("a2f4d4"))


func _ratio(x: float) -> float:
	return clampf(inverse_lerp(definition.walk_bounds.position.x, definition.walk_bounds.end.x, x), 0.0, 1.0)
