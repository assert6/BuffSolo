extends Node
## Applies live presets without changing the canvas or touch coordinate system.

var stats_visible: bool = false
var _layer: CanvasLayer
var _label: Label
var _sample_start: int = 0
var _frames: int = 0
var _draws: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	config.load("user://graphics.cfg")
	stats_visible = BuildConfig.DEBUG_TOOLS_ENABLED and bool(config.get_value("graphics", "stats", ProjectSettings.get_setting("application/config/wechat_minigame", false)))
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_label = Label.new()
	_label.name = "RenderStats"
	# Keep the readout clear of the landscape phone notch and combat buttons.
	_label.position = Vector2(96, 245)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.03, 0.9))
	_label.add_theme_constant_override("outline_size", 5)
	_layer.add_child(_label)
	_layer.visible = stats_visible
	get_viewport().size_changed.connect(refresh)
	refresh()


func refresh() -> void:
	GraphicsQuality.apply(get_viewport())
	for viewport: SubViewport in get_tree().get_nodes_in_group("quality_viewports"):
		GraphicsQuality.apply(viewport)
	for light: DirectionalLight3D in get_tree().get_nodes_in_group("quality_shadow_lights"):
		ShadowQuality.apply(light)
	for light: DirectionalLight3D in get_tree().get_nodes_in_group("quality_preview_lights"):
		light.shadow_enabled = ShadowQuality.resolved() != "off"
	if is_instance_valid(_label):
		_label.text = _stats_text(-1, -1)
	_sample_start = Time.get_ticks_usec()
	_frames = 0
	_draws = 0.0


func set_stats_visible(value: bool, persist: bool = true) -> void:
	stats_visible = value and BuildConfig.DEBUG_TOOLS_ENABLED
	_layer.visible = stats_visible
	_label.text = _stats_text(-1, -1)
	_sample_start = Time.get_ticks_usec()
	_frames = 0
	_draws = 0.0
	if persist:
		var config := ConfigFile.new()
		config.load("user://graphics.cfg")
		config.set_value("graphics", "stats", stats_visible)
		var error: Error = config.save("user://graphics.cfg")
		if error != OK:
			push_warning("Could not save render stats preference: " + error_string(error))


func _process(_delta: float) -> void:
	if not stats_visible:
		return
	var elapsed: float = float(Time.get_ticks_usec() - _sample_start) / 1000000.0
	_frames += 1
	_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	if elapsed < 1.0:
		return
	_label.text = _stats_text(float(_frames) / elapsed, roundi(_draws / _frames))
	_sample_start = Time.get_ticks_usec()
	_frames = 0
	_draws = 0.0


func _stats_text(fps: float, draws: int) -> String:
	var canvas_size: Vector2i = Vector2i(get_viewport().get_texture().get_size())
	var target: Viewport = get_viewport()
	var target_name: String = "battle"
	if target.get_camera_3d() == null:
		for preview: SubViewport in get_tree().get_nodes_in_group("quality_viewports"):
			if preview.get_camera_3d() != null:
				target = preview
				target_name = "preview"
				break
	var pixels: Vector2i = Vector2i(target.get_texture().get_size() * target.scaling_3d_scale)
	return "FPS %s | Draw %s (avg)\nCanvas %dx%d | 3D ~%dx%d %s\n%s | Shadow %s | MSAA %s" % [
		"%.0f" % fps if fps >= 0 else "--", str(draws) if draws >= 0 else "--", canvas_size.x, canvas_size.y, pixels.x, pixels.y, target_name,
		GraphicsQuality.resolved(), ShadowQuality.resolved(), "off" if target.msaa_3d == Viewport.MSAA_DISABLED else "on"]
