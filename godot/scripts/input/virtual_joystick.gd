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
	# Touch has its own pointer owner; its emulated mouse must not claim the stick.
	if event is InputEventMouse and event.device == -1:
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
	var accent: Color = Color(0.98, 0.84, 0.51, opacity)
	draw_circle(_base + Vector2(0, 5), radius + 13.0, Color(0.015, 0.06, 0.045, 0.27 * opacity))
	draw_circle(_base, radius + 8.0, Color(0.1, 0.2, 0.16, 0.72 * opacity))
	draw_circle(_base, radius, Color(0.08, 0.18, 0.15, 0.68 * opacity))
	draw_arc(_base, radius + 6.0, 0.0, TAU, 64, Color(0.94, 0.75, 0.39, 0.75 * opacity), 2.0, true)
	draw_arc(_base, radius - 7.0, 0.0, TAU, 64, Color(0.58, 0.75, 0.54, 0.32 * opacity), 1.0, true)
	draw_arc(_base, radius * 0.65, 0.0, TAU, 48, Color(0.78, 0.87, 0.63, 0.17 * opacity), 1.0, true)
	for i: int in range(4):
		var direction: Vector2 = Vector2.from_angle(float(i) * PI * 0.5)
		draw_line(_base + direction * (radius - 7.0), _base + direction * (radius + 4.0), Color(1.0, 0.86, 0.55, 0.8 * opacity), 2.0, true)
	if active:
		draw_line(_base, _base + _thumb, Color(0.88, 0.95, 0.65, 0.55), 3.0, true)
		draw_arc(_base, radius + 4.0, _thumb.angle() - 0.4, _thumb.angle() + 0.4, 16, accent, 3.0, true)
	var knob_radius: float = radius * 0.37
	draw_circle(_base + _thumb + Vector2(0.0, 4.0), knob_radius + 3.0, Color(0.0, 0.03, 0.025, 0.35 * opacity))
	draw_circle(_base + _thumb, knob_radius, Color(0.26, 0.48, 0.35, 0.92 * opacity) if active else Color(0.21, 0.37, 0.29, 0.9 * opacity))
	draw_arc(_base + _thumb, knob_radius, 0.0, TAU, 40, accent, 2.0, true)
	draw_circle(_base + _thumb, 3.0, Color(0.91, 1.0, 0.79, opacity))
