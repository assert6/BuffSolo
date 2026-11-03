extends SceneTree
## Runs against the exported pack, never ships inside the game.

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var expected: String = OS.get_cmdline_user_args()[0]
	var debug: bool = expected == "debug"
	var config = load("res://scripts/app/build_config.gd")
	_check(config.MODE == expected, "pack mode matches requested mode")
	_check(config.DEBUG_TOOLS_ENABLED == debug and config.VERBOSE_LOGGING == debug, "debug flags match mode")
	_check(not FileAccess.file_exists("res://tests/test_runner.gd"), "test runner excluded")
	if not debug:
		for path: String in ["debug", "scripts/debug", "scenes/debug", "assets/debug"]:
			_check(not DirAccess.dir_exists_absolute("res://" + path), "debug resources excluded: " + path)
	var shell = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(shell)
	await process_frame
	_check(shell.screen.name == "HomeLobby", "exported game starts at lobby")
	_check(shell.screen.find_child("StartTrainingButton", true, false) != null, "lobby has working training entry")
	shell.screen.enter_training()
	await create_timer(0.8).timeout
	await process_frame
	await process_frame
	var app = shell.screen
	var hud = app.hud
	_check((hud.find_child("HealthPreviewSlider", true, false) != null) == debug, "health debug UI matches mode")
	_check((hud.find_child("MaxHealthPreviewSlider", true, false) != null) == debug, "max health debug UI matches mode")
	_check((hud.find_child("DebugSettingsButton", true, false) != null) == debug, "settings button matches mode")
	_check(is_instance_valid(hud._settings_panel) == debug, "settings panel is not constructed in release")
	_check(is_instance_valid(hud._speed_label) == debug, "speed readout matches mode")
	hud.set_preview_health(400.0)
	hud.set_preview_max_health(2000.0)
	_check(hud.hero_health_bar.current_health == (400.0 if debug else 1100.0), "health debug entry guarded")
	_check(hud.hero_health_bar.max_health == (2000.0 if debug else 1100.0), "max health debug entry guarded")
	hud.parameter_changed.emit(&"move_speed", 7.0)
	hud.parameter_changed.emit(&"camera_size", 20.0)
	_check(app.runtime_settings.move_speed == (7.0 if debug else 5.0), "movement tuning entry guarded")
	_check(app.runtime_settings.camera_size == (20.0 if debug else 12.0), "camera tuning entry guarded")
	hud.open_settings()
	_check(paused == debug, "settings entry guarded")
	hud.close_settings()
	hud.toggle_pause()
	_check(paused and not hud.joystick.enabled, "normal pause works in both modes")
	hud.toggle_pause()
	_check(not paused and hud.joystick.enabled, "normal resume works in both modes")
	app.reset_training()
	_check(hud.hero_health_bar.current_health == hud.hero_health_bar.max_health, "normal reset restores health")
	_check(app.movement.position == app.lane_definition.spawn, "normal reset restores position")
	app.movement.step(Vector2.RIGHT, 1.0 / 60.0)
	_check(app.movement.velocity.length() > 0.0, "movement works in both modes")
	hud.toggle_pause()
	hud.home_requested.emit()
	await process_frame
	await process_frame
	_check(shell.screen.name == "HomeLobby" and not paused, "return to lobby clears pause in both modes")
	shell.queue_free()
	await process_frame
	print("Pack mode checks: %s, failures: %d" % [expected, failures])
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
