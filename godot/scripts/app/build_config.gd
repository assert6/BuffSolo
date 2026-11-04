class_name BuildConfig
extends RefCounted
## Editor defaults. The build script replaces this file only in its temporary copy.

const MODE: String = "debug"
const DEBUG_TOOLS_ENABLED: bool = true
const VERBOSE_LOGGING: bool = true
const VISUAL_STYLES: Array[String] = ["fresh_adventure", "dark_epic"]
const DEFAULT_VISUAL_STYLE: String = "dark_epic"


static func debug_log(message: String) -> void:
	if VERBOSE_LOGGING:
		print(message)
