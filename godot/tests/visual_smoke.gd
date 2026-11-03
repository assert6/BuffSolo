extends SceneTree
## 开发用真实渲染/输入冒烟检查；会短暂打开窗口，截图后自动退出。

var _app: TrainingApp
var _output: String = "/tmp/buffsolo-prototype"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			_output = argument.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(_output)
	root.size = Vector2i(1280, 720)
	root.title = "不服Solo · 原型画面检查"
	var scene: PackedScene = load("res://scenes/app/app.tscn") as PackedScene
	_app = scene.instantiate() as TrainingApp
	root.add_child(_app)
	for i: int in range(5):
		await process_frame
	# 等原生窗口完成首次激活，避免系统初始化焦点事件打断合成触摸。
	await create_timer(0.6).timeout
	_app.set_window_active(true)
	_app.reset_training()
	# 用相同的一米线段验证近大远小，避免地图随机美术尺寸掩盖投影问题。
	var foot: Vector3 = _app.hero.global_position
	var half_width: Vector3 = _app.camera.global_basis.x * 0.5
	var near_point: Vector3 = foot - Vector3.RIGHT * 4.0
	var far_point: Vector3 = foot + Vector3.RIGHT * 4.0
	var near_width: float = _app.camera.unproject_position(near_point + half_width).distance_to(_app.camera.unproject_position(near_point - half_width))
	var far_width: float = _app.camera.unproject_position(far_point + half_width).distance_to(_app.camera.unproject_position(far_point - half_width))
	if _app.camera.projection != Camera3D.PROJECTION_PERSPECTIVE or near_width < far_width * 1.1:
		push_error("透视检查失败：左下近处应比右上远处大")
		quit(1)
		return
	print("同尺寸物体投影：左下近处 %.1f px，右上远处 %.1f px" % [near_width, far_width])
	await _capture("training.png")
	var health_slider: HSlider = _app.hud.find_child("HealthPreviewSlider", true, false) as HSlider
	health_slider.value = 500.0
	await _capture("health-debug.png")
	health_slider.value = 1100.0
	var max_health_slider: HSlider = _app.hud.find_child("MaxHealthPreviewSlider", true, false) as HSlider
	max_health_slider.value = 2500.0
	await _capture("health-max-debug.png")
	max_health_slider.value = 500.0
	await _capture("health-max-clamp.png")
	max_health_slider.value = 1100.0
	health_slider.value = 1100.0
	var joystick: SoloJoystick = _app.hud.joystick
	var center: Vector2 = joystick.get_global_transform_with_canvas() * Vector2(120.0, joystick.size.y * 0.57)
	_touch(0, center, true)
	Input.flush_buffered_events()
	await process_frame
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.index = 0
	drag.position = center + Vector2(72.0, 0.0)
	root.push_input(drag, true)
	Input.flush_buffered_events()
	await process_frame
	var start: Vector2 = _app.movement.position
	for i: int in range(32):
		await physics_frame
	# 镜头旋转后世界 X 不再等于屏幕横向，直接验屏幕投影方向。
	var screen_start: Vector2 = _app.camera.unproject_position(Vector3(start.x, 0.0, start.y))
	var screen_end: Vector2 = _app.camera.unproject_position(Vector3(_app.movement.position.x, 0.0, _app.movement.position.y))
	var screen_motion: Vector2 = screen_end - screen_start
	if screen_motion.x < 30.0 or absf(screen_motion.y) > 2.0:
		print("位移检查：start=", start, " end=", _app.movement.position, " tick=", _app.movement.tick, " axis=", joystick.axis, " paused=", paused)
		push_error("实际输入链路未驱动角色向右移动")
		quit(1)
		return
	var origin: Vector2 = _app.camera.unproject_position(Vector3.ZERO)
	var forward: Vector2 = _app.camera.unproject_position(Vector3.RIGHT * 4.0)
	if forward.x <= origin.x or forward.y >= origin.y:
		push_error("中路投影不是左下到右上")
		quit(1)
		return
	await _capture("moving.png")
	_touch(0, center, false)
	for i: int in range(15):
		await physics_frame
	if _app.movement.velocity.length() > 0.01:
		push_error("真实输入链路松手后未停止")
		quit(1)
		return
	# 低俯角下，等量右/上摇杆输入的屏幕投影应为 45°。
	_app.reset_training()
	_touch(0, center, true)
	drag.position = center + Vector2(52.0, -52.0)
	root.push_input(drag, true)
	start = _app.movement.position
	for i: int in range(24):
		await physics_frame
	screen_start = _app.camera.unproject_position(Vector3(start.x, 0.0, start.y))
	screen_end = _app.camera.unproject_position(Vector3(_app.movement.position.x, 0.0, _app.movement.position.y))
	screen_motion = screen_end - screen_start
	if screen_motion.x < 10.0 or screen_motion.y > -10.0 or absf(screen_motion.x + screen_motion.y) > 2.0:
		push_error("低角度镜头下斜向摇杆没有保持屏幕方向：" + str(screen_motion))
		quit(1)
		return
	_touch(0, center, false)
	_app.reset_training()
	await _press_button("调手感")
	await _capture("settings.png")
	if not paused:
		push_error("调手感按钮没有打开暂停面板")
		quit(1)
		return
	await _press_button("继续训练")
	root.size = Vector2i(1024, 576)
	for i: int in range(4):
		await process_frame
	await _capture("compact.png")
	print("实际窗口验证：透视近大远小、中路左下→右上、水平/斜向输入与屏幕方向一致、松手停止、调参按钮与两种窗口尺寸通过。")
	_app.queue_free()
	await process_frame
	quit(0)


func _capture(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var error: Error = image.save_png(_output.path_join(filename))
	if error != OK:
		push_error("截图保存失败：" + filename)
		quit(1)
	print("截图：", _output.path_join(filename))


func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)


func _press_button(title: String) -> void:
	for node: Node in _app.hud.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.text == title and button.is_visible_in_tree():
			var point: Vector2 = button.get_global_rect().get_center()
			var motion: InputEventMouseMotion = InputEventMouseMotion.new()
			motion.position = point
			motion.global_position = point
			motion.window_id = root.get_window_id()
			root.push_input(motion, true)
			for pressed: bool in [true, false]:
				var event: InputEventMouseButton = InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
				event.position = point
				event.global_position = point
				event.window_id = root.get_window_id()
				event.pressed = pressed
				root.push_input(event, true)
			# 在同一输入批次派发按下/抬起，避免系统鼠标焦点事件夹入合成点击。
			await process_frame
			return
	push_error("未找到可见按钮：" + title)
