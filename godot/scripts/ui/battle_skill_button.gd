class_name BattleSkillButton
extends Control
## Input-only view. Cast acceptance, targeting, damage and cooldown live in simulation.

signal held_changed(held: bool)
signal released(direction: Vector2)
signal aiming(direction: Vector2, active: bool)

const ATTACK_ART: Texture2D = preload("res://assets/ui/battle/basic-attack-emerald.png")
const PRESSED_SCALE: float = 0.90
const RELEASE_TIME: float = 0.14

var title: String = ""
var hotkey: String = ""
var hold_action: bool = false
var distance_aim: bool = false
const AIM_DEADZONE: float = 12.0
const AIM_RADIUS: float = 90.0
var accent: Color = Color("91e7c9")
var cooldown: float = 0.0
var cooldown_duration: float = 0.0
var secondary_available: bool = false
var secondary_remaining: float = 0.0
var secondary_duration: float = 2.0
var icon_id: String = "sword"
var enabled: bool = true
var _pointer: int = -99
var _origin: Vector2
var _drag: Vector2
var _cancelled: bool = false
var _title_label: Label
var _cooldown_label: Label
var _hotkey_label: Label
var _name_plate: PanelContainer
var _name_label: Label
var _cooldown_material: ShaderMaterial
var _press_scale: float = 1.0
var _press_tween: Tween
var _last_refresh: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cooldown_material = ShaderMaterial.new()
	_cooldown_material.shader = preload("res://assets/shaders/skill_button_cooldown.gdshader")
	material = _cooldown_material
	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 15)
	_title_label.add_theme_color_override("font_color", Color.WHITE)
	_title_label.add_theme_color_override("font_outline_color", Color("142b30"))
	_title_label.add_theme_constant_override("outline_size", 5)
	add_child(_title_label)
	_title_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cooldown_label = Label.new()
	_cooldown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cooldown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cooldown_label.add_theme_font_override("font", LobbyPageArt.BOLD)
	_cooldown_label.add_theme_font_size_override("font_size", 28)
	_cooldown_label.add_theme_color_override("font_color", Color.WHITE)
	_cooldown_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.04, 0.95))
	_cooldown_label.add_theme_constant_override("outline_size", 6)
	add_child(_cooldown_label)
	_cooldown_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hotkey_label = Label.new()
	_hotkey_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hotkey_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hotkey_label.add_theme_font_override("font", LobbyPageArt.BOLD)
	_hotkey_label.add_theme_font_size_override("font_size", 11)
	_hotkey_label.add_theme_color_override("font_color", Color("fff0bf"))
	_hotkey_label.add_theme_color_override("font_outline_color", Color("101b1e"))
	_hotkey_label.add_theme_constant_override("outline_size", 4)
	add_child(_hotkey_label)
	_name_plate = PanelContainer.new()
	_name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag: StyleBoxFlat = StyleBoxFlat.new()
	tag.bg_color = Color("18382d")
	tag.border_color = Color("f3cf78")
	tag.set_border_width_all(2)
	tag.set_corner_radius_all(6)
	tag.content_margin_left = 5
	tag.content_margin_right = 5
	tag.content_margin_top = 1
	tag.content_margin_bottom = 1
	_name_plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if hold_action else tag)
	add_child(_name_plate)
	_name_label = Label.new()
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.add_theme_font_override("font", LobbyPageArt.BOLD)
	_name_label.add_theme_color_override("font_color", Color("fff0c7"))
	_name_label.add_theme_color_override("font_shadow_color", Color("123325"))
	_name_label.add_theme_constant_override("shadow_offset_y", 2)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_plate.add_child(_name_label)
	resized.connect(refresh)
	refresh()


func refresh() -> void:
	# Physics can update the same cooldown/label several times before a draw.
	# Avoid rebuilding font/theme/layout and CanvasItem commands for unchanged UI.
	var state: Array = [title, icon_id, hold_action, size, accent, cooldown,
		cooldown_duration, secondary_available, secondary_remaining,
		secondary_duration, _pointer, _drag, _cancelled, _press_scale]
	if state == _last_refresh:
		return
	_last_refresh = state
	if is_instance_valid(_title_label):
		_title_label.text = "取消" if _cancelled else ("返回" if secondary_available else "")
		var title_size: int = 20 if secondary_available else 15
		if _title_label.get_theme_font_size("font_size") != title_size:
			_title_label.add_theme_font_size_override("font_size", title_size)
		_cooldown_label.text = str(ceili(cooldown)) if cooldown > 0.0 and not secondary_available else ""
		_hotkey_label.text = "%.1f 秒" % maxf(0.0, secondary_remaining) if secondary_available else ""
		_hotkey_label.position = Vector2(0, size.y * 0.64)
		_hotkey_label.size = Vector2(size.x, 22)
		_hotkey_label.visible = secondary_available and not _cancelled
		_name_label.text = title
		var name_size: int = 25 if hold_action else 17
		if _name_label.get_theme_font_size("font_size", "") != name_size:
			_name_label.add_theme_font_size_override("font_size", name_size)
		if hold_action:
			_name_plate.position = Vector2(size.x * 0.17, size.y * 0.68)
			_name_plate.size = Vector2(size.x * 0.66, 33)
		else:
			_name_plate.position = Vector2((size.x - 78.0) * 0.5, size.y - 8.0)
			_name_plate.size = Vector2(78.0, 27.0)
		_cooldown_material.set_shader_parameter("cooling_down", cooldown > 0.0 and not secondary_available)
		_apply_press_transform()
	queue_redraw()


func _set_press_scale(value: float) -> void:
	_press_scale = value
	_apply_press_transform()
	queue_redraw()


func _apply_press_transform() -> void:
	# Scale artwork and labels around the button center, keeping its input rect
	# and the drag/cancel coordinates fixed throughout the animation.
	for item: Control in [_title_label, _cooldown_label, _hotkey_label, _name_plate]:
		if is_instance_valid(item):
			item.pivot_offset = size * 0.5 - item.position
			item.scale = Vector2.ONE * _press_scale


func _stop_press_tween() -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	_press_tween = null


func _release_press_feedback(animated: bool) -> void:
	_stop_press_tween()
	if not animated:
		_set_press_scale(1.0)
		return
	# Even a press/release within one frame gets a visible compression and rebound.
	_set_press_scale(PRESSED_SCALE)
	_press_tween = create_tween()
	_press_tween.tween_method(_set_press_scale, PRESSED_SCALE, 1.0, RELEASE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func cooldown_progress() -> float:
	if cooldown <= 0.0:
		return 1.0
	if cooldown_duration <= 0.0:
		return 0.0
	return clampf(1.0 - cooldown / cooldown_duration, 0.0, 1.0)


func cooldown_sector(center: Vector2, radius: float) -> PackedVector2Array:
	# Screen Y grows down: increasing angles sweep clockwise from twelve o'clock.
	var start: float = -PI * 0.5 + TAU * cooldown_progress()
	var remaining: float = TAU * (1.0 - cooldown_progress())
	var steps: int = maxi(2, ceili(remaining / TAU * 64.0))
	var points: PackedVector2Array = PackedVector2Array([center])
	for i: int in range(steps + 1):
		points.append(center + Vector2.from_angle(start + remaining * float(i) / steps) * radius)
	return points


func cancel(animate_release: bool = false) -> void:
	if _pointer != -99:
		if hold_action:
			held_changed.emit(false)
		aiming.emit(Vector2.ZERO, false)
	_pointer = -99
	_drag = Vector2.ZERO
	_cancelled = false
	_release_press_feedback(animate_release)
	refresh()


func _input(event: InputEvent) -> void:
	if not enabled or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			if _pointer == event.index:
				_finish(event.position, true)
		elif event.pressed:
			_start(event.index, event.position)
		elif _pointer == event.index:
			_finish(event.position, false)
	elif event is InputEventScreenDrag and _pointer == event.index:
		_move(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
		if event.pressed:
			_start(-1, event.position)
		elif _pointer == -1:
			_finish(event.position, false)
	elif event is InputEventMouseMotion and _pointer == -1:
		_move(event.position)


func _start(pointer: int, point: Vector2) -> void:
	if _pointer != -99 or not get_global_rect().has_point(point) or (cooldown > 0.0 and not secondary_available):
		return
	_pointer = pointer
	_origin = point
	_drag = Vector2.ZERO
	_cancelled = false
	_stop_press_tween()
	_set_press_scale(PRESSED_SCALE)
	if hold_action:
		held_changed.emit(true)
	else:
		aiming.emit(Vector2.ZERO, true)
	refresh()
	get_viewport().set_input_as_handled()


func _move(point: Vector2) -> void:
	_drag = point - _origin
	# Cancel region is visibly drawn above the button while aiming.
	_cancelled = point.distance_to(get_global_rect().get_center() + Vector2(0, -135)) < 38.0
	if not hold_action:
		aiming.emit(_aim_vector(), not _cancelled)
	refresh()
	get_viewport().set_input_as_handled()


func _finish(point: Vector2, system_cancel: bool) -> void:
	_move(point)
	var direction: Vector2 = _aim_vector()
	var accepted: bool = not system_cancel and not _cancelled
	cancel(accepted)
	if not hold_action and accepted:
		released.emit(direction)
	get_viewport().set_input_as_handled()


func _aim_vector() -> Vector2:
	if _drag.length() <= AIM_DEADZONE:
		return Vector2.ZERO
	return _drag.limit_length(AIM_RADIUS) / AIM_RADIUS if distance_aim else _drag.normalized()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.45
	draw_set_transform(center * (1.0 - _press_scale), 0.0, Vector2.ONE * _press_scale)
	if hold_action:
		var pressed_tint: Color = Color.WHITE if _pointer == -99 else Color(0.78, 0.88, 0.78)
		draw_texture_rect(ATTACK_ART, Rect2(Vector2.ZERO, size), false, pressed_tint)
	else:
		draw_circle(center + Vector2(0, 5), radius + 5.0, Color(0.01, 0.05, 0.035, 0.4))
		draw_circle(center, radius + 4.0, Color("345740"))
		draw_circle(center, radius, Color("102b29") if _pointer == -99 else Color("2a5340"))
		draw_arc(center, radius + 2.0, 0, TAU, 64, Color("ffe39a"), 3.0, true)
		draw_arc(center, radius - 3.0, 0, TAU, 64, Color(accent, 0.45), 1.0, true)
		var icon_size: Vector2 = Vector2.ONE * radius * 1.65
		var icon_center: Vector2 = center + Vector2(0, -3)
		draw_texture_rect(LobbyPageArt.icon(icon_id), Rect2(icon_center - icon_size * 0.5, icon_size), false, Color(1, 1, 1, 0.3 if _cancelled else 1.0))
	if cooldown > 0.0 and not secondary_available:
		draw_colored_polygon(cooldown_sector(center, radius - 3), Color(0, 0, 0, 0.68))
		var angle: float = -PI * 0.5 + TAU * cooldown_progress()
		draw_line(center, center + Vector2.from_angle(angle) * (radius - 3), Color(1, 1, 1, 0.4), 1, true)
		if cooldown_progress() > 0.0:
			draw_arc(center, radius - 1.0, -PI * 0.5, angle, 64, Color("f9df9d"), 2, true)
	if not hold_action:
		draw_arc(center, radius, -PI * 0.5, PI * 0.2, 32, Color(accent, 0.35 if cooldown > 0.0 and not secondary_available else 0.95), 3, true)
	if secondary_available:
		var window_ratio: float = clampf(secondary_remaining / maxf(0.01, secondary_duration), 0.0, 1.0)
		draw_arc(center, radius + 2.0, -PI / 2.0, -PI / 2.0 + TAU * window_ratio, 64, Color("a9dcff"), 3, true)
	draw_set_transform(Vector2.ZERO)
	if _pointer != -99 and not hold_action:
		var cancel_point: Vector2 = center + Vector2(0, -135)
		draw_circle(cancel_point, 38, Color(0.5, 0.12, 0.12, 0.85))
		draw_line(cancel_point - Vector2(10, 10), cancel_point + Vector2(10, 10), Color.WHITE, 3, true)
		draw_line(cancel_point - Vector2(10, -10), cancel_point + Vector2(10, -10), Color.WHITE, 3, true)
		if _drag.length() > AIM_DEADZONE and not _cancelled:
			draw_line(center, center + _drag.limit_length(AIM_RADIUS), accent, 3, true)
