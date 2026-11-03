extends SceneTree
## Real renderer captures at the bridge, including all three terrain materials.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	root.add_child(app)
	app.set_visual_style("fresh_adventure")
	app.set_window_active(true)
	app.set_process(false)
	app.set_physics_process(false)
	app.movement.position = Vector2(-4, 0)
	app.movement.previous_position = app.movement.position
	app.hero.position = Vector3(-4, 0, 0)
	app.hero.reset_pose()
	app.camera_rig.position = Vector3(-1.9, 0, 0)
	app.hud.hero_health_bar.follow_world_point(app.camera, app.hero.position + Vector3.UP * 2.2)
	for moving: bool in [false, true]:
		app.hero.movement_speed = 5.0 if moving else 0.0
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var filename: String = "/tmp/buffsolo-kaykit-" + ("running" if moving else "terrain") + ".png"
		if root.get_texture().get_image().save_png(filename) != OK:
			push_error("KayKit screenshot failed")
			quit(1)
			return
	app.queue_free()
	await process_frame
	print("KayKit visual smoke passed")
	quit()
