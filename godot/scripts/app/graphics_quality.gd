class_name GraphicsQuality
extends RefCounted
## Limits the 3D render target while keeping the viewport and UI at native size.

const CHOICES: Array[String] = ["auto", "smooth", "balanced", "native"]
const TITLES: Array[String] = ["自动", "流畅", "均衡", "原画"]
const SAVE_PATH: String = "user://graphics.cfg"
const WECHAT_SETTING: String = "application/config/wechat_minigame"
const MSAA_SETTING: String = "rendering/anti_aliasing/quality/msaa_3d"
static var _choice: String = ""


static func choice() -> String:
	if _choice.is_empty():
		var config := ConfigFile.new()
		var saved: String = "auto"
		if config.load(SAVE_PATH) == OK:
			saved = str(config.get_value("graphics", "quality", "auto"))
		_choice = saved if saved in CHOICES else "auto"
	return _choice


static func set_choice(value: String, persist: bool = true) -> void:
	if value not in CHOICES:
		return
	_choice = value
	if not persist:
		return
	var config := ConfigFile.new()
	var error: Error = config.load(SAVE_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("Could not load graphics settings: " + error_string(error))
		return
	# Shadow quality shares this file; preserve it and any other saved fields.
	config.set_value("graphics", "quality", value)
	error = config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save graphics settings: " + error_string(error))


static func resolved(value: String = "") -> String:
	if value.is_empty():
		value = choice()
	if value not in CHOICES:
		value = "auto"
	if value != "auto":
		return value
	if bool(ProjectSettings.get_setting(WECHAT_SETTING, false)):
		return "smooth"
	# Browsers use balanced even when they run on an Android device.
	if OS.has_feature("web"):
		return "balanced"
	if OS.has_feature("android"):
		return "native"
	if OS.has_feature("ios"):
		return "balanced"
	return "native"


static func render_scale(size: Vector2i, value: String = "") -> float:
	var mode: String = resolved(value)
	if mode == "native" or size.x <= 0 or size.y <= 0:
		return 1.0
	var long_limit: float = 1280.0 if mode == "smooth" else 1600.0
	var short_limit: float = 720.0 if mode == "smooth" else 900.0
	var long_side: float = float(maxi(size.x, size.y))
	var short_side: float = float(mini(size.x, size.y))
	return minf(1.0, minf(long_limit / long_side, short_limit / short_side))


static func apply(viewport: Viewport, value: String = "") -> void:
	if not is_instance_valid(viewport):
		return
	# Texture dimensions describe actual output pixels, including high-DPI
	# windows. get_visible_rect may instead describe a stretched UI canvas.
	var size := Vector2i(viewport.get_texture().get_size())
	if size.x <= 0 or size.y <= 0:
		size = Vector2i(viewport.get_visible_rect().size)
	var mode: String = resolved(value)
	viewport.scaling_3d_scale = render_scale(size, mode)
	viewport.msaa_3d = int(ProjectSettings.get_setting(MSAA_SETTING, Viewport.MSAA_DISABLED)) as Viewport.MSAA if mode == "native" else Viewport.MSAA_DISABLED


static func shadow_mode(value: String = "") -> String:
	match resolved(value):
		"smooth":
			return "off"
		"balanced":
			return "low"
	return "" # Native retains ShadowQuality's existing automatic policy.
