class_name BattleSkillButton
extends Control
## Input-only view. Cast acceptance, targeting, damage and cooldown live in simulation.

signal held_changed(held: bool)
signal released(direction: Vector2)
signal aiming(direction: Vector2, active: bool)

var title: String = ""
var hotkey: String = ""
var hold_action: bool = false
var accent: Color = Color("91e7c9")
var cooldown: float = 0.0
var cooldown_duration: float = 0.0
var icon_id: String = "sword"
var enabled: bool = true
var _pointer: int = -99
var _origin: Vector2
var _drag: Vector2
var _cancelled: bool = false
var _title_label: Label
var _cooldown_label: Label
var _hotkey_label: Label
var _cooldown_material: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cooldown_material = ShaderMaterial.new()
	_cooldown_material.shader = preload("res://assets/shaders/skill_button_cooldown.gdshader")
	material = _cooldown_material
	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 15)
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
	_hotkey_label.add_theme_font_size_override("font_size", 11)
	_hotkey_label.add_theme_color_override("font_outline_color", Color("101b1e"))
	_hotkey_label.add_theme_constant_override("outline_size", 4)
	add_child(_hotkey_label)
	refresh()


func refresh() -> void:
	if is_instance_valid(_title_label):
		_title_label.text = "取消" if _cancelled else ""
		_cooldown_label.text = str(ceili(cooldown)) if cooldown > 0.0 else ""
		_hotkey_label.text = hotkey
		_hotkey_label.position = Vector2(0, size.y - 20)
		_hotkey_label.size = Vector2(size.x, 16)
		_hotkey_label.visible = cooldown <= 0.0 and not _cancelled
		_cooldown_material.set_shader_parameter("cooling_down", cooldown > 0.0)
		tooltip_text = title + (" · " + hotkey if not hotkey.is_empty() else "")
	queue_redraw()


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


func cancel() -> void:
	if _pointer != -99:
		if hold_action:
			held_changed.emit(false)
		aiming.emit(Vector2.ZERO, false)
	_pointer = -99
	_drag = Vector2.ZERO
	_cancelled = false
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
	if _pointer != -99 or not get_global_rect().has_point(point) or cooldown > 0.0:
		return
	_pointer = pointer
	_origin = point
	_drag = Vector2.ZERO
	_cancelled = false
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
		aiming.emit(_drag.normalized() if _drag.length() > 12.0 else Vector2.ZERO, not _cancelled)
	refresh()
	get_viewport().set_input_as_handled()


func _finish(point: Vector2, system_cancel: bool) -> void:
	_move(point)
	var direction: Vector2 = _drag.normalized() if _drag.length() > 12.0 else Vector2.ZERO
	var accepted: bool = not system_cancel and not _cancelled
	cancel()
	if not hold_action and accepted:
		released.emit(direction)
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.48
	draw_circle(center + Vector2(0, 4), radius, Color(0, 0, 0, 0.22))
	draw_circle(center, radius, Color("17313a") if _pointer == -99 else Color("31594d"))
	var icon_size: Vector2 = Vector2.ONE * radius * 1.65
	draw_texture_rect(LobbyPageArt.icon(icon_id), Rect2(center - icon_size * 0.5, icon_size), false, Color(1, 1, 1, 0.3 if _cancelled else 1.0))
	if cooldown > 0.0:
		draw_colored_polygon(cooldown_sector(center, radius - 2), Color(0, 0, 0, 0.64))
		var angle: float = -PI * 0.5 + TAU * cooldown_progress()
		draw_line(center, center + Vector2.from_angle(angle) * (radius - 2), Color(1, 1, 1, 0.4), 1, true)
		if cooldown_progress() > 0.0:
			draw_arc(center, radius, -PI * 0.5, angle, 64, Color("d5dedc"), 2, true)
	draw_arc(center, radius, 0, TAU, 64, Color(accent, 0.35 if cooldown > 0.0 else 0.9), 2, true)
	if _pointer != -99 and not hold_action:
		var cancel_point: Vector2 = center + Vector2(0, -135)
		draw_circle(cancel_point, 38, Color(0.5, 0.12, 0.12, 0.85))
		draw_line(cancel_point - Vector2(10, 10), cancel_point + Vector2(10, 10), Color.WHITE, 3, true)
		draw_line(cancel_point - Vector2(10, -10), cancel_point + Vector2(10, -10), Color.WHITE, 3, true)
		if _drag.length() > 12 and not _cancelled:
			draw_line(center, center + _drag.limit_length(90), accent, 3, true)
