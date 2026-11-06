extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
	else:
		print("PASS ", message)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate()
	app.visual_style = "fresh_adventure"
	root.add_child(app)
	await process_frame
	app.set_physics_process(false)
	app.set_process(false)
	app.set_window_active(true)
	var foot: Vector3 = app.hero.global_position
	var baseline: Vector2 = app.camera.unproject_position(foot)
	var input_direction: Vector2 = app._screen_movement_direction(Vector2(1, -1))
	var target: Dictionary = app.battle._spawn("melee", 1, app.battle.hero_position + Vector2(1.6, 0), 10000.0, 0, 0.32, 0.9)
	target.cooldown = 100
	app._attack_held = true
	for i: int in range(20):
		app._physics_process(1.0 / 60)
	app._update_screen_shake(1.0 / 60)
	var shift: Vector2 = app.camera.unproject_position(foot) - baseline
	check(absf(shift.y) > 0.5 and absf(shift.y) < 4.0 and absf(shift.x) < 0.01, "real basic strike shakes only vertically by a few pixels")
	var offset: Vector2 = Vector2(app.camera.h_offset, app.camera.v_offset)
	check(app._screen_movement_direction(Vector2(1, -1)).is_equal_approx(input_direction), "shake cannot change movement or aiming direction")
	check(Vector2(app.camera.h_offset, app.camera.v_offset).is_equal_approx(offset), "input projection restores visible camera offset")
	app.hud.toggle_pause()
	check(app.camera.h_offset == 0 and app.camera.v_offset == 0, "pause immediately clears camera displacement")
	app.hud.toggle_pause()
	app._update_screen_shake(0.01)
	check(app.camera.h_offset == 0 and app.camera.v_offset == 0, "resume does not replay old shake")
	app.reset_training()
	app._cast_skill("buff", Vector2.ZERO)
	app._update_screen_shake(0.02)
	check(app.camera.h_offset == 0 and app.camera.v_offset == 0, "buff cast does not shake the screen")
	app._cast_skill("damage", Vector2.ZERO)
	app._physics_process(0.17)
	app._update_screen_shake(1.0 / 30)
	shift = app.camera.unproject_position(foot) - baseline
	check(absf(shift.x) > 0.5 and absf(shift.x) < 5.0 and absf(shift.y) < 0.01, "damage skill shakes only horizontally and is visible at 30 FPS")
	app._aim_skill("damage", Vector2.RIGHT, true)
	check(app.camera.h_offset == 0 and app.camera.v_offset == 0, "drag aiming clears shake")
	for fps: int in [30, 60]:
		var shake: CombatScreenShake = CombatScreenShake.new()
		shake.handle_event({"kind": "attack", "source_id": 0})
		var low: float = 0.0
		var high: float = 0.0
		for i: int in range(fps):
			var value: Vector2 = shake.advance(1.0 / fps)
			low = minf(low, value.y)
			high = maxf(high, value.y)
		check(low < -0.5 and high > 0.5 and low >= -3 and high <= 3 and shake.advance(0) == Vector2.ZERO, "bounded up/down impulse settles at %d FPS" % fps)
	app.reset_training()
	check(app.camera.h_offset == 0 and app.camera.v_offset == 0, "retry starts with a stable camera")
	app.queue_free()
	await process_frame
	# Let the final scene-exit crossfade and mixer retire playback references.
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.stop_effects()
		audio.set_context("")
		await create_timer(0.7).timeout
	print("Screen shake failures: ", failures)
	quit(1 if failures else 0)
