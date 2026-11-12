extends SceneTree
## Repack a mounted export; never reimport or re-export the original assets.

var entries: Array[String] = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var output: String = args[0]
	var script_source: String = args[1]
	var scene_source: String = args[2]
	var report_path: String = args[3]
	_collect("res://")
	var packer := PCKPacker.new()
	if packer.pck_start(output) != OK:
		quit(1)
		return
	var hashes: Dictionary = {}
	for path: String in entries:
		# The exported entry scene is remapped to an imported binary scene.
		# Keep that original binary, but replace its route with our diagnostic scene.
		if path == "res://scenes/app/game.tscn.remap":
			continue
		hashes[path] = FileAccess.get_sha256(path)
		if packer.add_file(path, path) != OK:
			push_error("Cannot pack " + path)
			quit(1)
			return
	if args.size() > 4:
		if packer.add_file("res://diagnostics/probe_meter.gd", args[4]) != OK:
			quit(1)
			return
	if packer.add_file("res://diagnostics/battle_probe.gd", script_source) != OK or packer.add_file("res://scenes/app/game.tscn", scene_source) != OK or packer.flush() != OK:
		quit(1)
		return
	var report := FileAccess.open(report_path, FileAccess.WRITE)
	report.store_string(JSON.stringify(hashes, "  "))
	print("Repacked with ", hashes.size(), " original entries preserved; only entry route replaced and diagnostic script added.")
	quit()

func _collect(path: String) -> void:
	var directory := DirAccess.open(path)
	directory.include_hidden = true
	directory.list_dir_begin()
	var name: String = directory.get_next()
	while not name.is_empty():
		if directory.current_is_dir():
			_collect(path.path_join(name))
		else:
			entries.append(path.path_join(name))
		name = directory.get_next()
	directory.list_dir_end()
