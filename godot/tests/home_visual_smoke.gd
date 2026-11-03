extends SceneTree

var shell: GameShell
var output: String = "/tmp/buffsolo-home"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
	shell = load("res://scenes/app/game.tscn").instantiate() as GameShell
	root.add_child(shell)
	await create_timer(0.5).timeout
	await _capture("home.png")
	await _click(shell.screen.find_child("LobbyHeroButton", true, false) as Control)
	await create_timer(0.35).timeout
	await _capture("hero-react.png")
	await _click(shell.screen.find_child("Nav_skills", true, false) as Control)
	await _capture("skills.png")
	await _click(shell.screen.find_child("CloseLobbyModalButton", true, false) as Control)
	await _click(shell.screen.find_child("LobbySettingsButton", true, false) as Control)
	await _capture("home-settings.png")
	await _click(shell.screen.find_child("CloseLobbyModalButton", true, false) as Control)
	root.size = Vector2i(1560, 720)
	await create_timer(0.2).timeout
	await _capture("home-wide.png")
	root.size = Vector2i(1024, 576)
	await create_timer(0.2).timeout
	await _capture("home-compact.png")
	await _click(shell.screen.find_child("StartTrainingButton", true, false) as Control)
	await create_timer(0.8).timeout
	await process_frame
	if not shell.screen is TrainingApp:
		push_error("主界面开始按钮未进入训练场")
		quit(1)
		return
	(shell.screen as TrainingApp).set_window_active(true)
	(shell.screen as TrainingApp).hud.toggle_pause()
	await _capture("return-menu.png")
	await _click(shell.screen.find_child("ReturnHomeButton", true, false) as Control)
	await process_frame
	if not shell.screen is HomeLobby or paused:
		push_error("返回主界面失败")
		quit(1)
		return
	await _capture("home-returned.png")
	print("Home visual/input smoke passed")
	shell.queue_free()
	await process_frame
	quit()


func _capture(filename: String) -> void:
	await process_frame
	# A paused static scene may not schedule another frame; render explicitly for capture.
	RenderingServer.force_draw(false)
	var error: Error = root.get_texture().get_image().save_png(output.path_join(filename))
	if error != OK:
		push_error("Screenshot failed")
		quit(1)


func _click(control: Control) -> void:
	var point: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame
