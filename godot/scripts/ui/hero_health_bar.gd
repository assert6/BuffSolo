class_name HeroHealthBar
extends Control
## 2D 绘制的头顶血条，大小跟随世界投影；每 100 点最大生命一个刻度。

const HEALTH_PER_SEGMENT: float = 100.0
const HEALTH_COLOR: Color = Color("5cd93f")
const BAR: Rect2 = Rect2(34.0, 20.0, 112.0, 10.0)
const BADGE_CENTER: Vector2 = Vector2(18.0, 25.0)
const BADGE_RADIUS: float = 15.0
const VISUAL_BOUNDS: Rect2 = Rect2(2.0, 9.0, 146.0, 32.0)
const WORLD_WIDTH: float = 2.2
const EXPERIENCE_COLOR: Color = Color("f2cd58")
const SHIELD_COLOR: Color = Color("7bcfff")

var current_health: float = 1100.0
var max_health: float = 1100.0
var current_shield: float = 0.0
var max_shield: float = 0.0
var _profession_id: String = "warrior"
var _level: int = 1
var _level_label: Label
var experience_ratio: float = 0.0
var _fill_texture: GradientTexture2D
var _tick_max_health: float = -1.0
var _tick_lines: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	custom_minimum_size = Vector2(148.0, 42.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([HEALTH_COLOR.lightened(0.2), HEALTH_COLOR, HEALTH_COLOR.darkened(0.22)])
	_fill_texture = GradientTexture2D.new()
	_fill_texture.gradient = gradient
	_fill_texture.width = 2
	_fill_texture.height = 32
	_fill_texture.fill_from = Vector2.ZERO
	_fill_texture.fill_to = Vector2(0.0, 1.0)
	_level_label = Label.new()
	_level_label.name = "LevelNumber"
	# Center the visible digit ink, accounting for this font's bearings/baseline.
	_level_label.position = BADGE_CENTER - Vector2(14, 14) + Vector2(1.0, 0.0)
	_level_label.size = Vector2(28, 28)
	_level_label.text = str(_level)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level_label.add_theme_font_override("font", preload("res://assets/fonts/buffsolo_ui_bold.ttf"))
	_level_label.add_theme_font_size_override("font_size", 17)
	_level_label.add_theme_color_override("font_color", Color("fff6d9"))
	_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_level_label)
	set_health(current_health, max_health)


func set_health(current: float, maximum: float) -> void:
	var next_max: float = maxf(maximum, 1.0)
	var next_current: float = clampf(current, 0.0, next_max)
	if max_health == next_max and current_health == next_current:
		return
	max_health = next_max
	current_health = next_current
	queue_redraw()


func set_shield(current: float, maximum: float) -> void:
	var next_max: float = maxf(0.0, maximum)
	var next_current: float = clampf(current, 0.0, next_max)
	if max_shield == next_max and current_shield == next_current:
		return
	max_shield = next_max
	current_shield = next_current
	queue_redraw()


func follow_world_point(camera: Camera3D, point: Vector3) -> void:
	visible = not camera.is_position_behind(point)
	if visible:
		var canvas_transform: Transform2D = get_parent().get_global_transform_with_canvas()
		var projected: Vector2 = camera.unproject_position(point)
		# Match the world-sized billboard bars: HUD stretch alone shrinks this bar
		# in portrait while the 3D camera still keeps its vertical field of view.
		var right: Vector3 = camera.global_basis.x.normalized() * WORLD_WIDTH
		var projected_width: float = projected.distance_to(camera.unproject_position(point + right))
		var canvas_scale: Vector2 = canvas_transform.get_scale().abs()
		scale = Vector2.ONE * (projected_width / VISUAL_BOUNDS.size.x) / canvas_scale
		var screen_point: Vector2 = canvas_transform.affine_inverse() * projected
		# Center the complete visible group: experience badge plus health strip.
		position = (screen_point - Vector2(VISUAL_BOUNDS.get_center().x, BAR.end.y + 10.0) * scale).round()


func _draw() -> void:
	if current_shield > 0.0:
		var shield_bar: Rect2 = Rect2(BAR.position + Vector2(0, -6), Vector2(BAR.size.x, 3))
		draw_rect(shield_bar.grow(1.0), Color("142737"))
		draw_rect(Rect2(shield_bar.position, Vector2(shield_bar.size.x * current_shield / maxf(max_shield, 1.0), 3)), SHIELD_COLOR)
	draw_rect(BAR.grow(3.0), Color("282e23"))
	draw_rect(BAR.grow(2.0), Color("e8c66b"))
	draw_rect(BAR, Color("233b2d"))
	if current_health > 0.0 and _fill_texture != null:
		draw_texture_rect(_fill_texture, Rect2(BAR.position, Vector2(BAR.size.x * current_health / max_health, BAR.size.y)), false)
	# Cache by maximum HP, merge opaque ticks landing on the same pixel, and
	# submit one batch. Work stays bounded by the bar width, even at huge HP.
	if _tick_max_health != max_health:
		_tick_lines = health_tick_lines(max_health)
		_tick_max_health = max_health
	if not _tick_lines.is_empty():
		draw_multiline(_tick_lines, Color("24433c"), 1.0)
	# The level badge and experience track share one circular outline.
	draw_circle(BADGE_CENTER, BADGE_RADIUS + 1.0, Color("282e23"), true, -1.0, true)
	draw_circle(BADGE_CENTER, BADGE_RADIUS, Color("17372c"), true, -1.0, true)
	var experience_radius: float = BADGE_RADIUS - 1.5
	draw_arc(BADGE_CENTER, experience_radius, -PI / 2.0, TAU - PI / 2.0, 64, Color("63705a"), 2.5, true)
	if experience_ratio > 0.0:
		# Godot's screen Y axis points down: increasing angles fill clockwise.
		draw_arc(BADGE_CENTER, experience_radius, -PI / 2.0, -PI / 2.0 + TAU * experience_ratio, maxi(2, ceili(64.0 * experience_ratio)), EXPERIENCE_COLOR, 2.5, true)


static func health_tick_lines(maximum: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if not is_finite(maximum) or maximum <= HEALTH_PER_SEGMENT:
		return points
	var last: int = ceili(maximum / HEALTH_PER_SEGMENT) - 1
	var columns: int = roundi(BAR.size.x)
	if last <= columns:
		# Preserve every 100-HP tick and every fifth full-height tick at normal HP.
		for index: int in range(1, last + 1):
			var x: float = roundf(BAR.position.x + BAR.size.x * float(index) * HEALTH_PER_SEGMENT / maximum)
			points.append(Vector2(x, BAR.position.y))
			points.append(Vector2(x, BAR.end.y if index % 5 == 0 else BAR.position.y + BAR.size.y * 2.0 / 3.0))
		return points
	var per_pixel: float = maximum / (BAR.size.x * HEALTH_PER_SEGMENT)
	for column: int in range(columns + 1):
		var first_index: int = maxi(1, ceili((float(column) - 0.5) * per_pixel))
		var last_index: int = mini(last, ceili((float(column) + 0.5) * per_pixel) - 1)
		if first_index > last_index:
			continue
		# The longest line wins; overdraw had the same opaque color.
		var major: bool = ceili(float(first_index) / 5.0) * 5 <= last_index
		var x: float = BAR.position.x + column
		points.append(Vector2(x, BAR.position.y))
		points.append(Vector2(x, BAR.end.y if major else BAR.position.y + BAR.size.y * 2.0 / 3.0))
	return points


func set_level(value: int, profession_id: String = "") -> void:
	var next_profession: String = _profession_id if profession_id.is_empty() else (profession_id if ProfessionCatalog.supports(profession_id) else "warrior")
	if _level == value and _profession_id == next_profession:
		return
	_level = value
	_profession_id = next_profession
	if is_instance_valid(_level_label):
		_level_label.text = str(_level)


func set_experience(current: int, required: int, at_level_cap: bool = false) -> void:
	var next_ratio: float = 1.0 if at_level_cap else clampf(float(current) / maxf(float(required), 1.0), 0.0, 1.0)
	if experience_ratio == next_ratio:
		return
	experience_ratio = next_ratio
	queue_redraw()
