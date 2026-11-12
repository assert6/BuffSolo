extends SceneTree

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_movement()
	await _test_interface_and_input()
	await _test_lobby_flow()
	# Let the audio thread release the lobby/battle decoders before SceneTree
	# exits. Quitting immediately can report live MP3/Ogg playback resources.
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.1).timeout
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
	_check(app.hud.find_children("*", "LaneMinimap", true, false).is_empty(), "训练 HUD 不显示多余的小地图")
	app.hero.position = Vector3(-4.0, 0.0, 0.0)
	app._update_visual_surface()
	_check(absf(app.hero.position.y - 0.10) < 0.005, "暗黑道路高度来自地面碰撞查询")
	app.hero.position = Vector3(0.0, 0.0, 0.0)
	app._update_visual_surface()
	_check(absf(app.hero.position.y - 0.17) < 0.005 and app.hero._ring.global_position.y > 0.19, "暗黑桥面角色与圆圈位于桥板上方")
	app.set_visual_style("fresh_adventure")
	app.hero.position = Vector3(0.0, 0.0, 0.0)
	app._update_visual_surface()
	_check(absf(app.hero.position.y - 0.205) < 0.005 and app.hero._ring.global_position.y > 0.22, "清新桥面角色与圆圈位于桥板上方")
	app.movement.position = Vector2.ZERO
	app.movement.previous_position = Vector2.ZERO
	app.set_window_active(false)
	_check(absf(app.hero.position.y - 0.205) < 0.005, "桥上失焦暂停不使角色落回地面")
	app.set_window_active(true)
	app.hero.position = Vector3(-3.1, 0.0, 0.0)
	app._update_visual_surface()
	_check(app.hero._ring.global_position.y > app.hero.position.y + 0.15, "靠近桥沿时圆圈不钻进较高的桥面")
	app.set_visual_style("dark_epic")
	app.reset_training()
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


func _test_lobby_flow() -> void:
	var shell: GameShell = load("res://scenes/app/game.tscn").instantiate() as GameShell
	root.add_child(shell)
	await process_frame
	var home: HomeLobby = shell.screen as HomeLobby
	_check(home != null, "启动默认进入主界面")
	_check(home.presentation.viewport.own_world_3d and home.presentation.viewport.transparent_bg, "大厅使用独立透明 3D 展示视口")
	var hero_button: Button = home.find_child("LobbyHeroButton", true, false) as Button
	hero_button.pressed.emit()
	await create_timer(0.12).timeout
	_check(home.presentation.knight.reaction_left > 0.0 and home.presentation.knight.phase > 0.0, "点击骑士触发回应且待机时间推进")
	var friend: Button = home.find_child("FriendDuelButton", true, false) as Button
	_check(friend == null, "主界面已移除好友对战入口")
	home.open_info(&"skills")
	home.enter_training()
	await process_frame
	_check(shell.screen == home and is_instance_valid(home.modal), "弹窗阻挡进入训练场")
	home.close_modal()
	home.open_settings()
	var toggle: CheckButton = home.find_child("LobbyMotionToggle", true, false) as CheckButton
	toggle.button_pressed = false
	_check(not home.motion_enabled, "设置开关可关闭界面动效")
	home.close_modal()
	var frozen: float = home.presentation.knight.phase
	var frozen_sky: float = home.atmosphere.phase
	await create_timer(0.12).timeout
	_check(home.presentation.knight.phase == frozen and home.atmosphere.phase == frozen_sky, "关闭动效后角色与背景同时停止")
	_check(home.presentation.viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "静态模式不持续刷新 3D 视口")
	home.enter_training()
	home.enter_training()
	await _wait_for_training(shell)
	_check(shell.screen is TrainingApp and (shell.screen as TrainingApp).is_prepared() and shell.get_child_count() == 2 and shell.get_node_or_null("PvpClient") != null, "重复点击只创建一个准备完成的训练场，保留网络客户端")
	_check(not is_instance_valid(home), "进入训练场后释放主界面")
	var training: TrainingApp = shell.screen as TrainingApp
	if training == null or not training.is_prepared():
		shell.queue_free()
		await process_frame
		return
	training.hud.toggle_pause()
	_check(paused, "训练场暂停后可返回主界面")
	var back: Button = training.hud.find_child("ReturnHomeButton", true, false) as Button
	back.pressed.emit()
	await process_frame
	await process_frame
	_check(shell.screen is HomeLobby and not paused, "返回主界面清除全局暂停")
	_check(not is_instance_valid(training), "返回时释放旧训练场")
	(shell.screen as HomeLobby).enter_training()
	(shell.screen as HomeLobby).enter_training()
	_check(shell.screen is HomeLobby, "开启动效时先播放出发动作")
	await create_timer(0.8).timeout
	# 大厅离场与训练场分帧准备都完成后，才检查可操作状态。
	await _wait_for_training(shell)
	training = shell.screen as TrainingApp
	if training == null or not training.is_prepared():
		_check(false, "大厅离场与训练场准备应在限定帧数内完成")
		shell.queue_free()
		await process_frame
		return
	training.set_window_active(true)
	_check(training.movement.position == training.lane_definition.spawn and training.hud.joystick.enabled, "再次进入训练场从出生点正常开始")
	shell.queue_free()
	await process_frame


func _wait_for_training(shell: GameShell) -> void:
	for attempt: int in range(360):
		if shell.screen is TrainingApp and (shell.screen as TrainingApp).is_prepared() and not shell._switching:
			return
		await process_frame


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
