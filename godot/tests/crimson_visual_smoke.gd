extends SceneTree
## 实际引擎渲染：爬层场景与近景，便于检查贴图、骨骼和脚底。

func _initialize() -> void:
	call_deferred("_run")

func _capture(label: String) -> void:
	for i: int in range(8):
		await process_frame
	RenderingServer.force_draw(false)
	var error: Error = root.get_texture().get_image().save_png("/tmp/buffsolo-crimson-" + label + ".png")
	assert(error == OK)
	print("骑士截图：", label)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	root.add_child(app)
	app.set_window_active(true)
	app.set_process(false)
	app.set_physics_process(false)
	app.hero.set_process(false)
	app.movement.position = Vector2(-4, 0)
	app.movement.previous_position = app.movement.position
	app.hero.position = Vector3(-4, 0, 0)
	app._update_visual_surface()
	app.hero.reset_pose()
	app.camera_rig.position = Vector3(-1.9, 0, 0)
	app.hud.hero_health_bar.follow_world_point(app.camera, app.hero.position + Vector3.UP * 2.2)
	app.hud.update_state(0, 0)
	await _capture("training")
	app.get_node("HudLayer").hide()
	app.camera.global_position = app.hero.position + Vector3(3.8, 2.6, 4.3)
	app.camera.look_at(app.hero.position + Vector3.UP)
	app.camera.size = 3.6
	var actor: CrimsonCharacter = app.hero.find_child("CrimsonKnight", true, false) as CrimsonCharacter
	await _capture("idle")
	# 为整个摆剑周期留出空间，避免近景截图裁切武器。
	app.camera.look_at(app.hero.position + Vector3.UP * 1.4)
	app.camera.size = 4.4
	for i: int in range(36):
		actor.locomote(5.0, 0.015)
	await _capture("run-left")
	for i: int in range(24):
		actor.locomote(5.0, 0.015)
	await _capture("run-right")
	app.camera.global_position = app.hero.position + Vector3(0, 2.2, 5)
	app.camera.look_at(app.hero.position + Vector3.UP * 1.4)
	await _capture("run-side")
	if "--motion" in OS.get_cmdline_user_args():
		for view: String in ["front", "back"]:
			var directory: String = "/tmp/crimson-motion-" + view
			DirAccess.make_dir_recursive_absolute(directory)
			app.camera.global_position = app.hero.position + Vector3(3.8 if view == "front" else -3.8, 2.6, 4.3)
			app.camera.look_at(app.hero.position + Vector3.UP * 1.1)
			app.camera.size = 4.4
			actor.animation_player.play("run", 0.0)
			for frame: int in range(36):
				actor.animation_player.seek(0.72 * float(frame) / 36.0, true)
				await process_frame
				RenderingServer.force_draw(false)
				var error: Error = root.get_texture().get_image().save_png(directory + "/%03d.png" % frame)
				assert(error == OK)
			print("动画帧已保存：", directory)
	app.queue_free()
	await process_frame
	quit()
