extends SceneTree
## 实际渲染桥中央与桥沿的角色脚圈。

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	root.add_child(app)
	app.set_window_active(true)
	app.set_process(false)
	app.set_physics_process(false)
	for style: String in ["dark_epic", "fresh_adventure"]:
		app.set_visual_style(style)
		for point: float in [0.0, -3.1]:
			app.movement.position = Vector2(point, 0.0)
			app.movement.previous_position = app.movement.position
			app.hero.position = Vector3(point, 0.0, 0.0)
			app.hero.reset_pose()
			app._update_visual_surface()
			app.camera_rig.position = Vector3(point + 2.1, 0.0, 0.0)
			app.hud.hero_health_bar.follow_world_point(app.camera, app.hero.global_position + Vector3.UP * 2.2)
			await create_timer(0.2).timeout
			await RenderingServer.frame_post_draw
			var suffix: String = "center" if point == 0.0 else "edge"
			var filename: String = "/tmp/buffsolo-bridge-ring-%s-%s.png" % [style, suffix]
			if root.get_texture().get_image().save_png(filename) != OK:
				push_error("桥面圆圈截图失败：" + filename)
				quit(1)
				return
			print("截图：", filename)
	app.queue_free()
	await process_frame
	quit()
