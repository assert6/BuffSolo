class_name SoloJoystick
extends Control
## 触点所有权持续到松手/取消；第二根手指不能劫持移动摇杆。

signal axis_changed(axis: Vector2)

var axis: Vector2 = Vector2.ZERO
var radius: float = 78.0
var deadzone: float = 0.15
var enabled: bool = true
var _pointer: int = -1
var _base: Vector2 = Vector2.ZERO
var _thumb: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base = _resting_center()
	queue_redraw()


func configure(config: PrototypeSettings) -> void:
	cancel()
	radius = config.joystick_radius
	deadzone = config.joystick_deadzone
	_base = _resting_center()
	queue_redraw()


func cancel() -> void:
	_pointer = -1
	_thumb = Vector2.ZERO
	_base = _resting_center()
	axis = Vector2.ZERO
	axis_changed.emit(axis)
	queue_redraw()


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		cancel()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _pointer == -1:
		_base = _resting_center()
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not enabled or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.index == _pointer and (not touch.pressed or touch.canceled):
			cancel()
			get_viewport().set_input_as_handled()
		elif touch.pressed and not touch.canceled and _pointer == -1 and get_global_rect().has_point(touch.position):
			_begin(touch.index, touch.position)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == _pointer:
			_update_pointer(drag.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed and _pointer == -1 and get_global_rect().has_point(button.position):
			_begin(-2, button.position)
		elif not button.pressed and _pointer == -2:
			cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _pointer == -2:
		_update_pointer((event as InputEventMouseMotion).position)
		get_viewport().set_input_as_handled()


func _begin(pointer: int, screen_point: Vector2) -> void:
	_pointer = pointer
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * screen_point
	var margin: float = radius + 12.0
	_base = Vector2(clampf(local.x, margin, size.x - margin), clampf(local.y, margin, size.y - margin))
	_update_pointer(screen_point)
	get_viewport().set_input_as_handled()


func _update_pointer(screen_point: Vector2) -> void:
	var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * screen_point
	_thumb = (local - _base).limit_length(radius)
	var amount: float = _thumb.length() / radius
	if amount <= deadzone:
		axis = Vector2.ZERO
	else:
		axis = _thumb.normalized() * clampf((amount - deadzone) / (1.0 - deadzone), 0.0, 1.0)
	axis_changed.emit(axis)
	queue_redraw()


func _resting_center() -> Vector2:
	return Vector2(minf(120.0, size.x * 0.5), size.y * 0.57)


func _draw() -> void:
	var active: bool = _pointer != -1 and enabled
	var opacity: float = 1.0 if enabled else 0.35
	var accent: Color = Color(0.59, 0.95, 0.83, opacity)
	draw_circle(_base, radius + 11.0, Color(0.035, 0.09, 0.1, 0.32 * opacity))
	draw_circle(_base, radius, Color(0.08, 0.16, 0.18, 0.58 * opacity))
	draw_arc(_base, radius, 0.0, TAU, 64, Color(0.69, 0.85, 0.79, 0.4 * opacity), 1.5, true)
	draw_arc(_base, radius * 0.65, 0.0, TAU, 48, Color(0.55, 0.8, 0.72, 0.1 * opacity), 1.0, true)
	for i: int in range(4):
		var direction: Vector2 = Vector2.from_angle(float(i) * PI * 0.5)
		draw_line(_base + direction * (radius - 8.0), _base + direction * (radius - 2.0), Color(0.69, 0.85, 0.79, 0.5 * opacity), 2.0, true)
	if active:
		draw_line(_base, _base + _thumb, Color(0.55, 0.94, 0.8, 0.45), 3.0, true)
		draw_arc(_base, radius + 4.0, _thumb.angle() - 0.4, _thumb.angle() + 0.4, 16, accent, 3.0, true)
	var knob_radius: float = radius * 0.37
	draw_circle(_base + _thumb + Vector2(0.0, 4.0), knob_radius + 1.0, Color(0.0, 0.03, 0.04, 0.25 * opacity))
	draw_circle(_base + _thumb, knob_radius, Color(0.33, 0.51, 0.5, 0.85 * opacity) if active else Color(0.31, 0.43, 0.44, 0.8 * opacity))
	draw_arc(_base + _thumb, knob_radius, 0.0, TAU, 40, accent if active else Color(0.7, 0.85, 0.79, 0.55 * opacity), 1.5, true)
	draw_circle(_base + _thumb, 3.0, accent)
