extends SceneTree

func _initialize() -> void:
	var hashes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	for path: String in hashes:
		if FileAccess.get_sha256(path) != hashes[path]:
			push_error("Original pack entry changed: " + path)
			quit(1)
			return
	if FileAccess.file_exists("res://scenes/app/game.tscn.remap") or not FileAccess.file_exists("res://diagnostics/battle_probe.gd"):
		push_error("Diagnostic entry route invalid")
		quit(1)
		return
	print("Verified ", hashes.size(), " original entries byte-identical; diagnostic route valid.")
	quit()
