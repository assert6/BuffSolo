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
	_check(config.VISUAL_STYLES == ["fresh_adventure"] and config.DEFAULT_VISUAL_STYLE == "fresh_adventure", "WeChat only enables fresh adventure")
	for path: String in ["assets/styles/dark_epic", "assets/characters/crimson_knight", "tests"]:
		_check(not DirAccess.dir_exists_absolute("res://" + path), "unused directory excluded: " + path)
	for path: String in ["crimson_character.gd", "dark_lane.gd", "material_pack.gd"]:
		_check(not ResourceLoader.exists("res://scripts/presentation/" + path), "dark implementation excluded: " + path)
	_check(not FileAccess.file_exists("res://tests/test_runner.gd"), "test runner excluded")
	if not debug:
		for path: String in ["debug", "scripts/debug", "scenes/debug", "assets/debug"]:
			_check(not DirAccess.dir_exists_absolute("res://" + path), "debug resources excluded: " + path)
	var shell = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(shell)
	await process_frame
	_check(shell.screen.name == "HomeLobby", "exported game starts at lobby")
	_check(shell.screen.find_child("StartTrainingButton", true, false) != null, "lobby has working floor-climbing entry")
	shell.screen.enter_training()
	await create_timer(0.8).timeout
	await process_frame
	await process_frame
	var app = shell.screen
	var hud = app.hud
	_check(app.visual_style == "fresh_adventure" and app.hero.style_id == "fresh_adventure", "battle starts with fresh map and hero")
	_check(app.map_view.find_child("FreshGrassGround", true, false) != null, "fresh terrain loaded")
	_check(app.map_view.find_child("KayKitFoliage", true, false) != null, "fresh foliage loaded")
	_check(app.hero.find_child("KayKitKnight", true, false) != null, "fresh character loaded")
	_check(hud.find_child("VisualStyleSwitch", true, false) == null, "single-style build has no style switch")
	app.set_visual_style("dark_epic")
	_check(app.visual_style == "fresh_adventure", "excluded style cannot be selected")
	_check(hud.find_child("HealthPreviewSlider", true, false) == null, "battle has no health preview slider in either mode")
	_check(hud.find_child("MaxHealthPreviewSlider", true, false) == null, "battle has no max-health preview slider in either mode")
	_check((hud.find_child("DebugSettingsButton", true, false) != null) == debug, "settings button matches mode")
	_check(is_instance_valid(hud._settings_panel) == debug, "settings panel is not constructed in release")
	_check(is_instance_valid(hud._speed_label) == debug, "speed readout matches mode")
	app.battle.hero_hp = 500.0
	app._update_battle()
	hud.set_preview_health(400.0)
	hud.set_preview_max_health(2000.0)
	_check(app.battle.hero_hp == 500.0 and hud.hero_health_bar.current_health == 500.0, "legacy health preview cannot alter battle health")
	_check(hud.hero_health_bar.max_health == app.battle.max_hp, "battle state owns maximum health in both modes")
	var initial_move_speed: float = app.runtime_settings.move_speed
	var initial_camera_size: float = app.runtime_settings.camera_size
	hud.parameter_changed.emit(&"move_speed", 7.0)
	hud.parameter_changed.emit(&"camera_size", 20.0)
	_check(app.runtime_settings.move_speed == (7.0 if debug else initial_move_speed), "movement tuning entry guarded")
	_check(app.runtime_settings.camera_size == (20.0 if debug else initial_camera_size), "camera tuning entry guarded")
	hud.open_settings()
	_check(paused == debug, "settings entry guarded")
	hud.close_settings()
	hud.toggle_pause()
	_check(paused and not hud.joystick.enabled, "normal pause works in both modes")
	hud.toggle_pause()
	_check(not paused and hud.joystick.enabled, "normal resume works in both modes")
	app.reset_training()
	_check(hud.hero_health_bar.current_health == hud.hero_health_bar.max_health, "retry restores battle health")
	_check(app.movement.position == app.lane_definition.spawn, "retry restores spawn position")
	app.movement.step(Vector2.RIGHT, 1.0 / 60.0)
	_check(app.movement.velocity.length() > 0.0, "movement works in both modes")
	hud.toggle_pause()
	hud.home_requested.emit()
	await process_frame
	await process_frame
	_check(shell.screen.name == "HomeLobby" and not paused, "return to lobby clears pause in both modes")
	shell.queue_free()
	await process_frame
	# Stop persistent audio before exiting the headless fixture so the audio server
	# has time to release active stream playback resources.
	var audio := root.get_node_or_null("AudioManager")
	if audio != null:
		for child: Node in audio.get_children():
			if child is AudioStreamPlayer:
				child.stop()
				child.stream = null
		audio.queue_free()
		await create_timer(0.1).timeout
	print("Pack mode checks: %s, failures: %d" % [expected, failures])
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
