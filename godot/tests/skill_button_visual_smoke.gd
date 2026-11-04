extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_window_active(true)
	app.battle.cooldowns.damage = 3.2
	app.battle.cooldowns.buff = 9.0
	app._update_battle()
	for frame: int in range(8):
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("/tmp/buffsolo-skill-buttons.png")
	app.queue_free()
	await process_frame
	quit()
