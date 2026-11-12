extends SceneTree
## Replace explicitly listed scripts; retain every other exported entry.
var entries: Array[String] = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var replacements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	var additions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[3])) if args.size() > 3 else {}
	var removals: Array = JSON.parse_string(FileAccess.get_file_as_string(args[4])) if args.size() > 4 else []
	var packer := PCKPacker.new()
	assert(packer.pck_start(args[0]) == OK)
	_collect("res://")
	for path: String in removals:
		assert(entries.has(path) and not replacements.has(path) and not additions.has(path))
	var expected: Dictionary = {}
	var changes: Dictionary = {}
	for path: String in entries:
		if removals.has(path):
			continue
		var source: String = replacements.get(path, path)
		expected[path] = FileAccess.get_sha256(source)
		if replacements.has(path):
			changes[path] = {"before": FileAccess.get_sha256(path), "after": expected[path]}
		assert(packer.add_file(path, source) == OK)
	assert(changes.size() == replacements.size())
	for path: String in additions:
		assert(not expected.has(path))
		expected[path] = FileAccess.get_sha256(additions[path])
		assert(packer.add_file(path, additions[path]) == OK)
	assert(packer.flush() == OK)
	var file := FileAccess.open(args[2], FileAccess.WRITE)
	file.store_string(JSON.stringify({"entries": expected, "changes": changes, "added": additions.keys(), "removed": removals}, "  "))
	print("Optimized pack: ", expected.size(), " entries; ", changes.size(), " resource replacements; ", additions.size(), " additions.")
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
