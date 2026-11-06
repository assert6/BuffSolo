class_name ShadowQuality
extends RefCounted
## Saved shadow override; automatic follows the selected graphics preset.

const CHOICES: Array[String] = ["auto", "high", "low", "off"]
const TITLES: Array[String] = ["自动", "精细", "轻量", "关闭"]
const SAVE_PATH: String = "user://graphics.cfg"
static var _choice: String = ""


static func choice() -> String:
	if _choice.is_empty():
		var config := ConfigFile.new()
		var saved: String = "auto"
		if config.load(SAVE_PATH) == OK:
			saved = str(config.get_value("graphics", "shadows", "auto"))
		_choice = saved if saved in CHOICES else "auto"
	return _choice


static func set_choice(value: String, persist: bool = true) -> void:
	if value not in CHOICES:
		return
	_choice = value
	if persist:
		var config := ConfigFile.new()
		config.load(SAVE_PATH)
		config.set_value("graphics", "shadows", value)
		var error: Error = config.save(SAVE_PATH)
		if error != OK:
			push_warning("Could not save graphics settings: " + error_string(error))


static func resolved(value: String = "") -> String:
	if value.is_empty():
		value = choice()
	if value == "auto":
		var preset: String = GraphicsQuality.shadow_mode()
		if not preset.is_empty():
			return preset
	var mobile_or_web: bool = OS.has_feature("web") or OS.has_feature("android") or OS.has_feature("ios")
	return ("low" if mobile_or_web else "high") if value == "auto" else value


static func apply(light: DirectionalLight3D, value: String = "") -> void:
	light.add_to_group("quality_shadow_lights")
	var mode: String = resolved(value)
	light.shadow_enabled = mode != "off"
	# Keep the overhead camera's near battlefield covered, without rendering
	# the same troops into four cascades. High retains the original settings.
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if mode == "low" else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	light.directional_shadow_max_distance = 32.0 if mode == "low" else 65.0
