extends SceneTree
## Render controlled battle states; does not write player progress.
var app: TrainingApp
var output: String = "/tmp/buffsolo-climb-review"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
	app = load("res://scenes/app/app.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	await create_timer(0.5).timeout
	app.set_window_active(true)
	app.battle.elapsed = 59.99
	for i: int in range(62):
		app.battle.step(1.0 / 60, Vector2(4, -3), Vector2.RIGHT, false, false)
		app.battle.take_motion_request()
	app.movement.position = Vector2(4, -3)
	app.movement.stop()
	app.hero.position = Vector3(4, 0, -3)
	app.camera_rig.position = app._camera_target()
	app._update_battle()
	app._aim_skill("damage", Vector2.ZERO, true)
	await capture("battle.png")
	app._aim_skill("damage", Vector2.ZERO, false)
	app.battle.award_xp(20)
	app.battle.step(1.0 / 60, app.movement.position, Vector2.RIGHT, false, false)
	app._update_battle()
	await capture("cards.png")
	root.size = Vector2i(1024, 576)
	await capture("cards-compact.png")
	app.reset_training()
	app.battle.elapsed = 299.99
	app._physics_process(1.0 / 60)
	await capture("result.png")
	app.queue_free()
	await process_frame
	quit()

func capture(file: String) -> void:
	for i: int in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(file))
	print("Battle screenshot: ", output.path_join(file))
