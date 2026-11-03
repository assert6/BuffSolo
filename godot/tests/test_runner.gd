extends SceneTree

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_movement()
	await _test_interface_and_input()
	print("\n原型检查：%d 项，失败 %d 项" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_movement() -> void:
	var settings: PrototypeSettings = PrototypeSettings.new()
	var lane: LaneDefinition = LaneDefinition.new()
	var straight: PrototypeMovement = PrototypeMovement.new(settings, lane)
	for i: int in range(60):
		straight.step(Vector2.RIGHT, 1.0 / 60.0)
	var distance: float = straight.position.distance_to(lane.spawn)
	_check(distance > 4.5 and distance <= 5.01, "默认速度每秒约 5 米，包含起步加速")
	straight.step(Vector2.LEFT, 1.0 / 60.0)
	_check(straight.facing == Vector2.LEFT and straight.velocity.x < 4.0, "反向输入立即转身并快速减小前冲")
	var diagonal: PrototypeMovement = PrototypeMovement.new(settings, lane)
	for i: int in range(60):
		diagonal.step(Vector2.ONE, 1.0 / 60.0)
	_check(absf(diagonal.position.distance_to(lane.spawn) - distance) < 0.001, "斜向移动不能比直行更快")
	for i: int in range(30):
		straight.step(Vector2.ZERO, 1.0 / 60.0)
	_check(straight.velocity.length() < 0.001, "松手后停止")
	straight.position = lane.tower_positions[0] - Vector2(3.0, 0.0)
	straight.velocity = Vector2.ZERO
	for i: int in range(180):
		straight.step(Vector2.RIGHT, 1.0 / 60.0)
	_check(straight.position.x < lane.tower_positions[0].x - 1.59, "角色不能穿过敌方外塔")
	_check(straight.position.distance_to(lane.tower_positions[0]) >= 1.59, "角色与塔基保持碰撞间距")
	straight.reset()
	for i: int in range(300):
		straight.step(Vector2.UP, 1.0 / 60.0)
	_check(straight.position.y >= lane.walk_bounds.position.y + settings.player_radius - 0.0001, "不能离开道路边界")
	straight.reset()
	_check(straight.position == lane.spawn and straight.tick == 0 and straight.velocity == Vector2.ZERO, "重置清除移动和时间")
	straight.step(Vector2(NAN, 0.0), 1.0 / 60.0)
	_check(straight.position.is_finite() and straight.tick == 0, "非法输入不会污染位置")


func _test_interface_and_input() -> void:
	var packed: PackedScene = load("res://scenes/app/app.tscn") as PackedScene
	var app: TrainingApp = packed.instantiate() as TrainingApp
	root.add_child(app)
	await process_frame
	var joystick: SoloJoystick = app.hud.joystick
	var center: Vector2 = joystick.get_global_transform_with_canvas() * Vector2(120.0, joystick.size.y * 0.57)
	_touch(joystick, 0, center, true)
	_drag(joystick, 0, center + Vector2(70.0, 0.0))
	_check(joystick.axis.x > 0.8, "主手指拖动摇杆产生移动输入")
	_touch(joystick, 1, center, true)
	_drag(joystick, 1, center + Vector2(-70.0, 0.0))
	_check(joystick.axis.x > 0.8, "第二根手指不能劫持摇杆")
	_touch(joystick, 1, center, false)
	_check(joystick.axis.x > 0.8, "第二根手指松开不影响主手指")
	_touch(joystick, 0, center, false)
	_check(joystick.axis == Vector2.ZERO, "主手指松开立即归零")
	_touch(joystick, 0, center, true)
	_drag(joystick, 0, center + Vector2(2.0, 0.0))
	_check(joystick.axis == Vector2.ZERO, "摇杆死区过滤轻微抖动")
	_drag(joystick, 0, center + Vector2(500.0, 0.0))
	_check(is_equal_approx(joystick.axis.length(), 1.0), "手指滑出摇杆区仍保持所有权并限幅")
	var canceled: InputEventScreenTouch = InputEventScreenTouch.new()
	canceled.index = 0
	canceled.position = center
	canceled.canceled = true
	joystick._input(canceled)
	_check(joystick.axis == Vector2.ZERO, "系统取消触摸时清空输入")
	app.hud.open_settings()
	_check(paused and not joystick.enabled and joystick.axis == Vector2.ZERO, "调参面板暂停世界并清理摇杆")
	app.hud.parameter_changed.emit(&"move_speed", 6.0)
	_check(app.runtime_settings.move_speed == 6.0 and app.prototype_settings.move_speed == 5.0, "调参生效且不修改共享原始 Resource")
	app.set_window_active(false)
	app.hud.close_settings()
	_check(paused, "关闭面板不会误解除窗口失焦的暂停")
	app.set_window_active(true)
	_check(not paused and joystick.enabled and joystick.axis == Vector2.ZERO, "恢复后需要新的触摸输入")
	_touch(joystick, 0, center, true)
	_drag(joystick, 0, center + Vector2(70.0, 0.0))
	app.set_window_active(true)
	_check(joystick.axis.x > 0.8, "重复激活通知不会打断正在使用的摇杆")
	app.set_window_active(false)
	_check(joystick.axis == Vector2.ZERO and app.movement.velocity == Vector2.ZERO, "失焦不留下卡死移动")
	app.set_window_active(true)
	app.reset_training()
	_check(app.movement.position == app.lane_definition.spawn, "界面重置入口恢复出生位置")
	app.queue_free()
	await process_frame
	_check(not paused, "退出原型不会留下全局暂停锁")


func _touch(joystick: SoloJoystick, index: int, point: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	joystick._input(event)


func _drag(joystick: SoloJoystick, index: int, point: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = point
	joystick._input(event)


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", description)
	else:
		_failures += 1
		push_error("FAIL  " + description)
