extends SceneTree
## Reproduce portrait canvas stretching against the real battle's world camera.

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	root.content_scale_size = Vector2i(1280, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size = Vector2i(1280, 720)
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate()
	app.visual_style = "fresh_adventure"
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.set_window_active(true)
	await process_frame
	var bar: HeroHealthBar = app.hud.hero_health_bar
	bar.set_health(600.0, 1200.0)
	bar.set_shield(50.0, 100.0)
	bar.set_level(3)
	bar.set_experience(10, 40)
	var anchor: Vector3 = app.hero.health_bar_anchor()
	var reference_ratio: float = 0.0
	var reference_width: float = 0.0
	for window_size: Vector2i in [Vector2i(1280, 720), Vector2i(390, 844), Vector2i(844, 390), Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = window_size
		for frame: int in range(3):
			await process_frame
		bar.follow_world_point(app.camera, anchor)
		var measurement: Dictionary = _measure(bar, app.camera, anchor)
		if reference_ratio == 0.0:
			reference_ratio = measurement.ratio
			reference_width = measurement.width
			check(absf(reference_width - 146.0) < 8.0, "Normal 720p preserves the approved hero bar size")
		check(absf(float(measurement.ratio) / reference_ratio - 1.0) < 0.01, "Hero and minion bar sizes keep the same proportion at %s" % window_size)
		check(float(measurement.anchor_error) < 1.5, "The whole bar stays centered above the same world point at %s" % window_size)
		print("Health bars %s: hero %.2f px, minion %.2f px, ratio %.4f" % [window_size, measurement.width, measurement.unit_width, measurement.ratio])
	check(absf(float(_measure(bar, app.camera, anchor).width) - reference_width) < 0.1, "Returning to landscape does not accumulate scale")
	check(bar.current_health == 600.0 and bar.max_health == 1200.0 and bar.current_shield == 50.0 and bar.max_shield == 100.0, "Resizing preserves health and shield values")
	check(bar._level_label.text == "3" and is_equal_approx(bar.experience_ratio, 0.25), "Resizing preserves the level badge and experience ring")
	app.hud.scale = Vector2(0.8, 0.8)
	bar.follow_world_point(app.camera, anchor)
	var scaled_parent: Dictionary = _measure(bar, app.camera, anchor)
	check(absf(float(scaled_parent.ratio) / reference_ratio - 1.0) < 0.01 and float(scaled_parent.anchor_error) < 1.5, "An independently scaled HUD cannot shrink or displace the world annotation")
	app.hud.scale = Vector2.ONE
	var original_camera: Transform3D = app.camera.global_transform
	app.camera.global_position += app.camera.global_basis.z * 4.0
	bar.follow_world_point(app.camera, anchor)
	var zoomed: Dictionary = _measure(bar, app.camera, anchor)
	check(float(zoomed.width) < reference_width and absf(float(zoomed.ratio) / reference_ratio - 1.0) < 0.01, "Camera distance scales hero and minion annotations together")
	app.camera.global_transform = original_camera
	bar.follow_world_point(app.camera, app.camera.global_position + app.camera.global_basis.z)
	check(not bar.visible, "A point behind the camera hides its hero bar")
	bar.follow_world_point(app.camera, anchor)
	check(bar.visible, "Returning in front of the camera restores the hero bar")
	app.battle.hero_hp = 0.0
	app._update_battle()
	app._process(0.0)
	check(app.hero.dead and not bar.visible, "The live battle keeps the bar hidden while the hero is dead")
	app.battle.hero_hp = app.battle.max_hp
	app._update_battle()
	app._process(0.0)
	check(not app.hero.dead and bar.visible, "The live battle restores the bar when the hero is alive again")
	app.queue_free()
	await process_frame
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.set_context("")
		await create_timer(0.7).timeout
	print("Hero health bar resize: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _measure(bar: HeroHealthBar, camera: Camera3D, point: Vector3) -> Dictionary:
	var to_viewport: Transform2D = bar.get_global_transform_with_canvas()
	var to_screen: Transform2D = root.get_final_transform()
	var left: Vector2 = to_screen * to_viewport * Vector2(HeroHealthBar.VISUAL_BOUNDS.position.x, 0.0)
	var right: Vector2 = to_screen * to_viewport * Vector2(HeroHealthBar.VISUAL_BOUNDS.end.x, 0.0)
	# The existing minion shader faces its 1.25-world-unit quad toward the camera.
	var unit_left: Vector2 = to_screen * camera.unproject_position(point - camera.global_basis.x * 0.625)
	var unit_right: Vector2 = to_screen * camera.unproject_position(point + camera.global_basis.x * 0.625)
	var anchor_in_bar: Vector2 = Vector2(HeroHealthBar.VISUAL_BOUNDS.get_center().x, HeroHealthBar.BAR.end.y + 10.0)
	var expected: Vector2 = to_screen * camera.unproject_position(point)
	var actual: Vector2 = to_screen * to_viewport * anchor_in_bar
	var width: float = left.distance_to(right)
	var unit_width: float = unit_left.distance_to(unit_right)
	return {"width": width, "unit_width": unit_width, "ratio": width / unit_width, "anchor_error": actual.distance_to(expected)}
