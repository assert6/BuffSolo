extends SceneTree

func _initialize() -> void:
	var report: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	for path: String in report.entries:
		if FileAccess.get_sha256(path) != report.entries[path]:
			push_error("Pack entry mismatch: " + path)
			quit(1)
			return
	print("Verified every optimized pack entry: ", report.entries.size())
	quit()
