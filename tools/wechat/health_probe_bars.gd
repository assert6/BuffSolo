extends RefCounted
## Both variants time only redraw callbacks; retained Canvas commands still cost
## render time on frames without a redraw. Legacy draws the original V8 body.
class LegacyBar extends HeroHealthBar:
	var draw_usec: int = 0
	var draw_count: int = 0
	func _draw() -> void:
		var started: int = Time.get_ticks_usec()
		if current_shield > 0.0:
			var shield_bar: Rect2 = Rect2(BAR.position + Vector2(0, -6), Vector2(BAR.size.x, 3))
			draw_rect(shield_bar.grow(1.0), Color("142737"))
			draw_rect(Rect2(shield_bar.position, Vector2(shield_bar.size.x * current_shield / maxf(max_shield, 1.0), 3)), SHIELD_COLOR)
		draw_rect(BAR.grow(3.0), Color("282e23"))
		draw_rect(BAR.grow(2.0), Color("e8c66b"))
		draw_rect(BAR, Color("233b2d"))
		if current_health > 0.0 and _fill_texture != null:
			draw_texture_rect(_fill_texture, Rect2(BAR.position, Vector2(BAR.size.x * current_health / max_health, BAR.size.y)), false)
		# 刻度跟最大生命值对应，剩余不足 100 的最后一格按实际比例显示。
		for index: int in range(1, ceili(max_health / HEALTH_PER_SEGMENT)):
			var x: float = roundf(BAR.position.x + BAR.size.x * float(index) * HEALTH_PER_SEGMENT / max_health)
			var bottom: float = BAR.end.y if index % 5 == 0 else BAR.position.y + BAR.size.y * 2.0 / 3.0
			draw_line(Vector2(x, BAR.position.y), Vector2(x, bottom), Color("24433c"), 1.0)
		# The level badge and experience track share one circular outline.
		draw_circle(BADGE_CENTER, BADGE_RADIUS + 1.0, Color("282e23"), true, -1.0, true)
		draw_circle(BADGE_CENTER, BADGE_RADIUS, Color("17372c"), true, -1.0, true)
		var experience_radius: float = BADGE_RADIUS - 1.5
		draw_arc(BADGE_CENTER, experience_radius, -PI / 2.0, TAU - PI / 2.0, 64, Color("63705a"), 2.5, true)
		if experience_ratio > 0.0:
			# Godot's screen Y axis points down: increasing angles fill clockwise.
			draw_arc(BADGE_CENTER, experience_radius, -PI / 2.0, -PI / 2.0 + TAU * experience_ratio, maxi(2, ceili(64.0 * experience_ratio)), EXPERIENCE_COLOR, 2.5, true)
		draw_usec += Time.get_ticks_usec() - started
		draw_count += 1

class CachedBar extends HeroHealthBar:
	var draw_usec: int = 0
	var draw_count: int = 0
	func _draw() -> void:
		var started: int = Time.get_ticks_usec()
		super._draw()
		draw_usec += Time.get_ticks_usec() - started
		draw_count += 1
