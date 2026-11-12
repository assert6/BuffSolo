extends SceneTree
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var destination: String = args[0]
	var paths: PackedStringArray = args.slice(1) if args.size() > 1 else PackedStringArray(["scripts/app/training_app.gd", "scripts/ui/battle_skill_button.gd", "scripts/ui/hero_health_bar.gd", "scripts/app/graphics_runtime.gd"])
	for relative: String in paths:
		var path: String = destination.path_join("godot").path_join(relative)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(FileAccess.get_file_as_bytes("res://" + relative))
	print("Extracted ", paths.size(), " scripts from the tested source pack.")
	quit()
