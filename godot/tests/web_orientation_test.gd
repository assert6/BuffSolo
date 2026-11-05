extends SceneTree
## Rotation must compose with existing pause/focus state and clear held input.

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)


func _run() -> void:
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.visual_style = "fresh_adventure"
	root.add_child(app)
	await process_frame
	app.set_window_active(true)
	app._attack_held = true
	app.movement.step(Vector2.RIGHT, 0.1)
	app._set_web_portrait(true)
	_check(paused and not app.hud.joystick.enabled, "portrait pauses battle and disables touch input")
	_check(not app._attack_held and app.movement.velocity == Vector2.ZERO, "rotation clears held attack and movement")
	var elapsed: float = app.battle.elapsed
	await create_timer(0.1).timeout
	_check(app.battle.elapsed == elapsed, "battle clock does not advance behind rotation overlay")
	app._set_web_portrait(false)
	_check(not paused and app.hud.joystick.enabled, "landscape resumes active battle")
	app.hud.toggle_pause()
	app._set_web_portrait(true)
	app._set_web_portrait(false)
	_check(paused and app.hud.is_modal_open(), "rotation does not dismiss manual pause")
	app.hud.toggle_pause()
	app.set_window_active(false)
	app._set_web_portrait(true)
	app._set_web_portrait(false)
	_check(paused, "rotation cannot resume an unfocused game")
	app.set_window_active(true)
	_check(not paused, "focus resumes after returning to landscape")
	app._set_web_portrait(true)
	app.reset_training()
	_check(paused and not app.hud.joystick.enabled, "retry cannot bypass the orientation pause")
	app._set_web_portrait(false)
	_check(not paused, "retry can resume in landscape")
	app.queue_free()
	await process_frame
	var audio: Node = root.get_node("AudioManager")
	for child: Node in audio.get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
	audio.queue_free()
	await create_timer(0.1).timeout
	print("Web orientation: 9 checks, %d failures" % failures)
	quit(1 if failures else 0)
