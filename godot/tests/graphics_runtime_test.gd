extends SceneTree
## Exercises the real settings controls, existing lights, and preview viewports.
## The shared graphics preferences are backed up byte-for-byte and restored.

var checks: int = 0
var failures: int = 0
var manager: Node
var _saved_file: PackedByteArray
var _had_file: bool = false
var _original_quality: String
var _original_shadow: String
var _original_stats: bool
var _audio: Node
var _original_sfx: float


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	manager = root.get_node_or_null("GraphicsManager")
	check(manager != null, "The project installs its graphics runtime autoload")
	if manager == null:
		quit(1)
		return
	_original_quality = GraphicsQuality.choice()
	_original_shadow = ShadowQuality.choice()
	_original_stats = manager.stats_visible
	_audio = root.get_node_or_null("AudioManager")
	if _audio != null:
		_original_sfx = _audio.sfx_volume
		# Button audio is outside this fixture; do not write audio preferences.
		_audio.sfx_volume = 0.0
	_had_file = FileAccess.file_exists(GraphicsQuality.SAVE_PATH)
	if _had_file:
		var file := FileAccess.open(GraphicsQuality.SAVE_PATH, FileAccess.READ)
		if file == null:
			check(false, "Existing graphics preferences can be backed up before testing")
			quit(1)
			return
		_saved_file = file.get_buffer(file.get_length())
		file.close()
	var fixture := ConfigFile.new()
	fixture.set_value("graphics", "quality", "native")
	fixture.set_value("graphics", "shadows", "auto")
	fixture.set_value("graphics", "stats", false)
	fixture.set_value("unrelated", "sentinel", "preserve-me")
	if fixture.save(GraphicsQuality.SAVE_PATH) != OK:
		check(false, "Isolated graphics preference fixture can be saved")
		_finish()
		return
	GraphicsQuality.set_choice("native", false)
	ShadowQuality.set_choice("auto", false)
	manager.set_stats_visible(false, false)
	manager.refresh()
	await _test_lobby_and_live_lights()
	await _test_pause_controls()
	_test_persistence()
	_finish()


func _test_lobby_and_live_lights() -> void:
	var home: HomeLobby = load("res://scenes/home/home.tscn").instantiate() as HomeLobby
	root.add_child(home)
	home.set_motion_enabled(false)
	var map := LaneMap.new()
	root.add_child(map)
	map.build(LaneDefinition.new(), "fresh_adventure")
	var sun: DirectionalLight3D = map.get_node("FreshSun") as DirectionalLight3D
	var fill: DirectionalLight3D = map.get_node("FreshSkyFill") as DirectionalLight3D
	var original_sun_energy: float = sun.light_energy
	var original_fill_energy: float = fill.light_energy
	var preview: SubViewport = home.presentation.viewport
	var camera: Camera3D = preview.get_camera_3d()
	check(camera != null and preview.own_world_3d and preview.transparent_bg, "The real lobby retains its camera and transparent independent world")
	var original_camera_transform: Transform3D = camera.transform
	var original_camera_size: float = camera.size
	var original_preview_size: Vector2i = preview.size
	var original_canvas_size: Vector2i = root.size
	var original_canvas_transform: Transform2D = root.get_final_transform()
	var original_image_rect: Rect2 = home.presentation.image.get_rect()
	var original_hit_rect: Rect2 = (home.presentation.find_child("LobbyHeroButton", true, false) as Button).get_rect()
	var large := SubViewport.new()
	large.size = Vector2i(2560, 1440)
	large.size_2d_override = Vector2i(1280, 720)
	large.size_2d_override_stretch = true
	root.add_child(large)
	large.add_to_group("quality_viewports")
	home.open_settings()
	var quality: Button = home.find_child("GraphicsQualityButton", true, false) as Button
	check(quality != null, "The lobby exposes the shared graphics controls")
	if quality != null:
		_select_quality(quality, "smooth")
		check(not sun.shadow_enabled and sun.is_in_group("quality_shadow_lights"), "Switching an existing battle to smooth immediately disables its registered main shadow")
		check(not fill.shadow_enabled and not fill.is_in_group("quality_shadow_lights"), "The fill light is never registered as a shadow caster")
		check(preview.msaa_3d == Viewport.MSAA_DISABLED and root.msaa_3d == Viewport.MSAA_DISABLED, "The same UI action disables both root and lobby MSAA")
		check(is_equal_approx(large.scaling_3d_scale, 0.5), "Runtime refresh reaches an already-created high-resolution viewport")
		_check_preview_lights(false)
		_select_quality(quality, "balanced")
		check(sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL, "Balanced restores existing main shadows with one cascade")
		_select_quality(quality, "native")
		check(sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "Native restores the desktop automatic shadow configuration")
		check(preview.msaa_3d == int(ProjectSettings.get_setting(GraphicsQuality.MSAA_SETTING)) and large.scaling_3d_scale == 1.0, "Native restores MSAA and full 3D resolution without rebuilding viewports")
		_check_preview_lights(true)
		ShadowQuality.set_choice("high")
		manager.refresh()
		_select_quality(quality, "smooth")
		check(ShadowQuality.choice() == "high" and sun.shadow_enabled, "Changing graphics quality preserves a manual shadow override")
		var shadow: Button = home.find_child("ShadowQualityButton", true, false) as Button
		_select_shadow(shadow, "off")
		check(not sun.shadow_enabled, "The shadow control immediately applies a manual off override")
		_select_shadow(shadow, "auto")
		check(not sun.shadow_enabled, "Returning to automatic follows the current smooth preset")
		_select_quality(quality, "balanced")
		check(sun.shadow_enabled, "Automatic shadows resume following subsequent quality changes")
	check(sun.light_energy == original_sun_energy and fill.light_energy == original_fill_energy and not fill.shadow_enabled, "Live quality changes preserve main and fill illumination")
	check(root.size == original_canvas_size and root.get_final_transform() == original_canvas_transform, "Quality changes preserve the canvas dimensions and input coordinate transform")
	check(preview.size == original_preview_size and large.size == Vector2i(2560, 1440) and large.size_2d_override == Vector2i(1280, 720), "Quality changes preserve preview and UI viewport sizes")
	check(preview.get_camera_3d() == camera and camera.transform == original_camera_transform and camera.size == original_camera_size, "Quality changes preserve the lobby camera framing")
	check(home.presentation.image.get_rect() == original_image_rect and (home.presentation.find_child("LobbyHeroButton", true, false) as Button).get_rect() == original_hit_rect, "Quality changes preserve the displayed preview and its touch target")
	check(home.presentation.image.texture == preview.get_texture() and home.presentation.knight.actor.model != null, "The preview retains its model and ViewportTexture connection")
	home.close_modal()
	home.open_info(&"class")
	var profession_preview: LobbyPresentation = home.modal.content.presentation
	check(profession_preview.viewport.is_in_group("quality_viewports") and profession_preview.viewport.msaa_3d == Viewport.MSAA_DISABLED, "A profession preview created after switching inherits the current quality")
	home.modal.content.show_profession("mage")
	check(profession_preview.knight.actor.character_id == "mage" and profession_preview.viewport.get_camera_3d() != null, "Profession selection still changes the model under reduced quality")
	home.queue_free()
	map.queue_free()
	large.queue_free()
	await process_frame


func _test_pause_controls() -> void:
	var hud := TrainingHud.new()
	root.add_child(hud)
	hud.setup(PrototypeSettings.new())
	hud.toggle_pause()
	paused = true
	var quality: Button = hud._pause_panel.find_child("GraphicsQualityButton", true, false) as Button
	check(quality != null and hud._pause_panel.visible, "The battle pause panel exposes graphics controls")
	if quality != null:
		_select_quality(quality, "smooth")
		check(paused and root.msaa_3d == Viewport.MSAA_DISABLED, "Applying graphics while paused does not resume the battle")
	var toggle: CheckButton = hud._pause_panel.find_child("RenderStatsToggle", true, false) as CheckButton
	check((toggle != null) == BuildConfig.DEBUG_TOOLS_ENABLED, "Performance controls follow the build debug policy")
	if toggle != null:
		toggle.button_pressed = true
		check(manager.stats_visible and manager.process_mode == Node.PROCESS_MODE_ALWAYS, "The stats toggle updates the persistent runtime while the game is paused")
	paused = false
	hud.queue_free()
	await process_frame


func _test_persistence() -> void:
	GraphicsQuality.set_choice("balanced")
	ShadowQuality.set_choice("low")
	manager.set_stats_visible(true)
	GraphicsQuality.set_choice("native")
	var config := ConfigFile.new()
	check(config.load(GraphicsQuality.SAVE_PATH) == OK, "The shared graphics preferences can be reloaded")
	check(config.get_value("graphics", "quality", "") == "native" and config.get_value("graphics", "shadows", "") == "low" and bool(config.get_value("graphics", "stats", false)) == BuildConfig.DEBUG_TOOLS_ENABLED, "Quality, shadow and stats saves preserve one another")
	check(config.get_value("unrelated", "sentinel", "") == "preserve-me", "Each graphics writer preserves unrelated configuration fields")
	GraphicsQuality._choice = ""
	ShadowQuality._choice = ""
	check(GraphicsQuality.choice() == "native" and ShadowQuality.choice() == "low", "A fresh preference read restores both independent selections")


func _select_quality(button: Button, value: String) -> void:
	for attempt: int in range(GraphicsQuality.CHOICES.size()):
		if GraphicsQuality.choice() == value:
			return
		button.pressed.emit()
	check(GraphicsQuality.choice() == value, "The real quality control reaches " + value)


func _select_shadow(button: Button, value: String) -> void:
	check(button != null, "The shared shadow control exists")
	if button == null:
		return
	for attempt: int in range(ShadowQuality.CHOICES.size()):
		if ShadowQuality.choice() == value:
			return
		button.pressed.emit()
	check(ShadowQuality.choice() == value, "The real shadow control reaches " + value)


func _check_preview_lights(enabled: bool) -> void:
	var lights: Array[Node] = get_nodes_in_group("quality_preview_lights")
	check(not lights.is_empty(), "The real preview registers its main light")
	for light: DirectionalLight3D in lights:
		check(light.shadow_enabled == enabled, "Existing preview shadows immediately follow the preset")


func _finish() -> void:
	if _had_file:
		var file := FileAccess.open(GraphicsQuality.SAVE_PATH, FileAccess.WRITE)
		if file == null:
			check(false, "Original graphics preferences can be restored")
		else:
			file.store_buffer(_saved_file)
			file.close()
			check(FileAccess.get_file_as_bytes(GraphicsQuality.SAVE_PATH) == _saved_file, "Original graphics preferences are restored byte-for-byte")
	elif FileAccess.file_exists(GraphicsQuality.SAVE_PATH):
		check(DirAccess.remove_absolute(ProjectSettings.globalize_path(GraphicsQuality.SAVE_PATH)) == OK, "Temporary graphics preferences are removed")
	GraphicsQuality.set_choice(_original_quality, false)
	ShadowQuality.set_choice(_original_shadow, false)
	manager.set_stats_visible(_original_stats, false)
	manager.refresh()
	if _audio != null:
		_audio.sfx_volume = _original_sfx
	print("Graphics runtime: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
