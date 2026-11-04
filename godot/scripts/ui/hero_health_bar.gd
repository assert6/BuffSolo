class_name HeroHealthBar
extends Control
## 屏幕空间的头顶血条，每 100 点最大生命一个刻度；由战斗快照提供生命值。

const HEALTH_PER_SEGMENT: float = 100.0
const HEALTH_COLOR: Color = Color("5cd93f")
const BAR: Rect2 = Rect2(1.0, 21.0, 112.0, 10.0)

var current_health: float = 1100.0
var max_health: float = 1100.0
var _profession_id: String = "warrior"
var _level: int = 1
var _title_label: Label
var _value_label: Label
var _fill_texture: GradientTexture2D


func _ready() -> void:
	custom_minimum_size = Vector2(114.0, 33.0)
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
	var title: Label = Label.new()
	_title_label = title
	title.text = "%s Lv. %d" % [ProfessionCatalog.definition(_profession_id).name, _level]
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("e4ede2"))
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color("142c2b"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	_value_label = Label.new()
	_value_label.position = Vector2(54.0, 0.0)
	_value_label.size = Vector2(60.0, 18.0)
	_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_value_label.add_theme_font_size_override("font_size", 10)
	_value_label.add_theme_constant_override("outline_size", 4)
	_value_label.add_theme_color_override("font_outline_color", Color("142c2b"))
	_value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_value_label)
	set_health(current_health, max_health)


func set_health(current: float, maximum: float) -> void:
	max_health = maxf(maximum, 1.0)
	current_health = clampf(current, 0.0, max_health)
	if is_instance_valid(_value_label):
		_value_label.text = "%d/%d" % [int(current_health), int(max_health)]
	queue_redraw()


func follow_world_point(camera: Camera3D, point: Vector3) -> void:
	visible = not camera.is_position_behind(point)
	if visible:
		var screen_point: Vector2 = get_parent().get_global_transform_with_canvas().affine_inverse() * camera.unproject_position(point)
		position = (screen_point - Vector2(size.x * 0.5, size.y + 8.0)).round()


func _draw() -> void:
	draw_rect(BAR.grow(2.0), Color("152c2a"))
	draw_rect(BAR, Color("304c48"))
	if current_health > 0.0 and _fill_texture != null:
		draw_texture_rect(_fill_texture, Rect2(BAR.position, Vector2(BAR.size.x * current_health / max_health, BAR.size.y)), false)
	# 刻度跟最大生命值对应，剩余不足 100 的最后一格按实际比例显示。
	for index: int in range(1, ceili(max_health / HEALTH_PER_SEGMENT)):
		var x: float = roundf(BAR.position.x + BAR.size.x * float(index) * HEALTH_PER_SEGMENT / max_health)
		var bottom: float = BAR.end.y if index % 5 == 0 else BAR.position.y + BAR.size.y * 2.0 / 3.0
		draw_line(Vector2(x, BAR.position.y), Vector2(x, bottom), Color("24433c"), 1.0)


func set_level(value: int, profession_id: String = "") -> void:
	_level = value
	if not profession_id.is_empty():
		_profession_id = profession_id if ProfessionCatalog.supports(profession_id) else "warrior"
	if is_instance_valid(_title_label):
		_title_label.text = "%s Lv. %d" % [ProfessionCatalog.definition(_profession_id).name, _level]
