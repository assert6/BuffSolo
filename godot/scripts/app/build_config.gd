class_name BuildConfig
extends RefCounted
## Editor defaults. The build script replaces this file only in its temporary copy.

const MODE: String = "debug"
const DEBUG_TOOLS_ENABLED: bool = true
const VERBOSE_LOGGING: bool = true


static func debug_log(message: String) -> void:
	if VERBOSE_LOGGING:
		print(message)
