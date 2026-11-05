extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var script_path: String = get_script().resource_path.get_base_dir().path_join("logic_benchmark.gd")
	var benchmark = load(script_path)
	var result: Dictionary = benchmark.run()
	var json: String = JSON.stringify(result, "\t")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		DirAccess.make_dir_recursive_absolute(args[0].get_base_dir())
		var file: FileAccess = FileAccess.open(args[0], FileAccess.WRITE)
		if file == null:
			push_error("Cannot write benchmark result: " + args[0])
			quit(1)
			return
		file.store_string(json + "\n")
	print("BUFFSOLO_LOGIC_BENCHMARK=" + JSON.stringify(result))
	quit()
