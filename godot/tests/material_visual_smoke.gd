extends SceneTree
## 同一镜头和角色位置的实际引擎截图，不使用概念图合成。

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var app: TrainingApp = (load("res://scenes/app/app.tscn") as PackedScene).instantiate() as TrainingApp
	root.add_child(app)
	app.set_window_active(true)
	app.set_process(false)
	app.set_physics_process(false)
	app.movement.position = Vector2(-4.0, 0.0)
	app.movement.previous_position = app.movement.position
	app.hero.position = Vector3(-4.0, 0.0, 0.0)
	app.hero.reset_pose()
	app.camera_rig.position = Vector3(-1.9, 0.0, 0.0)
	app.hud.hero_health_bar.follow_world_point(app.camera, app.hero.position + Vector3.UP * 2.2)
	app.hud.update_state(0, 0)
	for enabled: bool in [false, true]:
		app.set_material_test(enabled)
		for i: int in range(12):
			await process_frame
		RenderingServer.force_draw(false)
		var label: String = "after" if enabled else "before"
		var error: Error = root.get_texture().get_image().save_png("/tmp/buffsolo-material-" + label + ".png")
		if error != OK:
			push_error("材质截图失败")
			quit(1)
			return
		print("材质截图：", label)
	app.queue_free()
	await process_frame
	quit()
