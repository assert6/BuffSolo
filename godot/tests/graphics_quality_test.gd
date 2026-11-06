extends SceneTree

const Quality = preload("res://scripts/app/graphics_quality.gd")

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var original_choice: String = Quality.choice()
	var had_wechat: bool = ProjectSettings.has_setting(Quality.WECHAT_SETTING)
	var original_wechat: Variant = ProjectSettings.get_setting(Quality.WECHAT_SETTING, false)
	var original_msaa: Variant = ProjectSettings.get_setting(Quality.MSAA_SETTING, Viewport.MSAA_DISABLED)
	_test_scale()
	ProjectSettings.set_setting(Quality.WECHAT_SETTING, true)
	check(Quality.resolved("auto") == "smooth", "WeChat automatic quality selects smooth")
	check(Quality.resolved("native") == "native", "an explicit native choice overrides the platform default")
	check(Quality.shadow_mode("auto") == "off", "WeChat automatic quality disables automatic shadows")
	ProjectSettings.set_setting(Quality.WECHAT_SETTING, false)
	var default_mode: String = "balanced" if OS.has_feature("web") or (OS.has_feature("ios") and not OS.has_feature("android")) else "native"
	check(Quality.resolved("auto") == default_mode, "other platforms retain their own automatic quality")
	check(Quality.shadow_mode("balanced") == "low" and Quality.shadow_mode("native").is_empty(), "balanced requests low shadows and native leaves the old policy intact")
	Quality.set_choice("balanced", false)
	check(Quality.choice() == "balanced" and Quality.resolved() == "balanced", "temporary choice applies without writing preferences")
	Quality.set_choice("invalid", false)
	check(Quality.choice() == "balanced", "invalid choices do not replace the user's selection")
	await _test_viewport()
	Quality.set_choice(original_choice, false)
	ProjectSettings.set_setting(Quality.MSAA_SETTING, original_msaa)
	if had_wechat:
		ProjectSettings.set_setting(Quality.WECHAT_SETTING, original_wechat)
	else:
		ProjectSettings.clear(Quality.WECHAT_SETTING)
	print("Graphics quality failures: ", failures)
	quit(1 if failures else 0)


func _test_scale() -> void:
	check(is_equal_approx(Quality.render_scale(Vector2i(2560, 1440), "smooth"), 0.5), "smooth limits a 1440p display to 1280x720")
	check(is_equal_approx(Quality.render_scale(Vector2i(2560, 1440), "balanced"), 0.625), "balanced limits a 1440p display to 1600x900")
	check(is_equal_approx(Quality.render_scale(Vector2i(3000, 1000), "smooth"), 1280.0 / 3000.0), "ultrawide displays respect the long-edge cap")
	check(is_equal_approx(Quality.render_scale(Vector2i(1200, 1200), "smooth"), 0.6), "square displays respect the short-edge cap")
	for mode: String in ["smooth", "balanced", "native"]:
		check(Quality.render_scale(Vector2i(640, 360), mode) == 1.0, mode + " never enlarges a low-resolution viewport")
		check(is_equal_approx(Quality.render_scale(Vector2i(2400, 1080), mode), Quality.render_scale(Vector2i(1080, 2400), mode)), mode + " keeps the same cap when the screen rotates")
		check(Quality.render_scale(Vector2i.ZERO, mode) == 1.0, mode + " safely handles a viewport not sized yet")
	check(Quality.render_scale(Vector2i(3840, 2160), "native") == 1.0, "native retains every output pixel")


func _test_viewport() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(2560, 1440)
	viewport.size_2d_override = Vector2i(1280, 720)
	viewport.size_2d_override_stretch = true
	root.add_child(viewport)
	await process_frame
	var ui := Control.new()
	viewport.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ui_size: Vector2 = ui.size
	ProjectSettings.set_setting(Quality.MSAA_SETTING, Viewport.MSAA_4X)
	Quality.apply(viewport, "smooth")
	check(is_equal_approx(viewport.scaling_3d_scale, 0.5) and viewport.msaa_3d == Viewport.MSAA_DISABLED, "smooth scales actual render pixels and disables MSAA")
	Quality.apply(viewport, "balanced")
	check(is_equal_approx(viewport.scaling_3d_scale, 0.625) and viewport.msaa_3d == Viewport.MSAA_DISABLED, "balanced applies its own render cap")
	Quality.apply(viewport, "native")
	check(viewport.scaling_3d_scale == 1.0 and viewport.msaa_3d == Viewport.MSAA_4X, "native restores the project's original MSAA and full resolution")
	check(viewport.size == Vector2i(2560, 1440) and viewport.size_2d_override == Vector2i(1280, 720) and viewport.size_2d_override_stretch and ui.size == ui_size, "quality changes leave the UI viewport and control geometry unchanged")
	viewport.size = Vector2i(1440, 2560)
	await process_frame
	Quality.apply(viewport, "smooth")
	check(is_equal_approx(viewport.scaling_3d_scale, 0.5), "reapplying after rotation uses the new render dimensions")
	viewport.queue_free()
	await process_frame


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
