extends SceneTree
## Offline asset packing; full-size generated originals stay outside the runtime project.
## Godot --headless --path godot --script ../tools/build_skill_atlas.gd -- /absolute/project/root

const IDS: Array[String] = ["shield", "empower", "regeneration", "rapid_strikes", "bloodlust", "flash", "shadow_step", "leap_strike", "shadow_veil"]
const DAMAGE_IDS: Array[String] = ["chain_lightning", "plague", "earth_slash"]
const CELL: int = 256
const GUTTER: int = 8

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.size() != 1:
		push_error("Pass the absolute BuffSolo project root after --")
		quit(1)
		return
	var project_root: String = arguments[0]
	var source_dir: String = project_root.path_join("source/清新冒险风/UI/技能图标")
	var output: String = project_root.path_join("godot/assets/ui/skills/skill-icons.webp")
	if not _pack(source_dir, output, IDS, 3):
		quit(1)
		return
	if not _pack(source_dir, output.get_base_dir().path_join("damage-icons.webp"), DAMAGE_IDS, 3):
		quit(1)
		return
	quit()

func _pack(source_dir: String, output: String, ids: Array[String], columns: int) -> bool:
	var rows: int = ceili(float(ids.size()) / columns)
	var atlas: Image = Image.create(CELL * columns, CELL * rows, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for index: int in range(ids.size()):
		var original: Image = Image.load_from_file(source_dir.path_join(ids[index] + ".png"))
		if original == null or original.is_empty() or original.is_invisible():
			push_error("Missing skill source: " + ids[index])
			return false
		original.convert(Image.FORMAT_RGBA8)
		# Preserve the authored square and transparent breathing room; never crop the artwork.
		original.resize(CELL - GUTTER * 2, CELL - GUTTER * 2, Image.INTERPOLATE_LANCZOS)
		atlas.blit_rect(original, Rect2i(Vector2i.ZERO, original.get_size()), Vector2i(index % columns, index / columns) * CELL + Vector2i(GUTTER, GUTTER))
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var error: Error = atlas.save_webp(output, true, 0.9)
	if error != OK:
		push_error("Cannot write skill atlas: " + error_string(error))
		return false
	var file: FileAccess = FileAccess.open(output, FileAccess.READ)
	print("Packed %d transparent skill icons into %dx%d: %d bytes (%s)" % [ids.size(), atlas.get_width(), atlas.get_height(), file.get_length(), output.get_file()])
	return true
