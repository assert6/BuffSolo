extends SceneTree
## 原生渲染双风格截图；强制绘制，避免后台窗口暂停绘制导致等待悬挂。

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var app: TrainingApp = (load("res://scenes/app/app.tscn") as PackedScene).instantiate() as TrainingApp
	root.add_child(app)
	for i: int in range(6):
		await process_frame
	app.set_window_active(true)
	await _capture("dark")
	app.get_node("HudLayer/TrainingHud/VisualStyleSwitch").pressed.emit()
	await _capture("fresh")
	app.get_node("HudLayer/TrainingHud/VisualStyleSwitch").pressed.emit()
	app.hero.movement_speed = 5
	app.hero._process(0.13)
	root.size = Vector2i(1024, 576)
	await _capture("dark-compact")
	app.queue_free()
	await process_frame
	quit()

func _capture(label: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	var screenshot: Image = root.get_texture().get_image()
	var error: Error = screenshot.save_png("/tmp/buffsolo-style-" + label + ".png")
	if error != OK:
		push_error("风格截图失败：" + label)
		quit(1)
	print("风格截图：", label)
