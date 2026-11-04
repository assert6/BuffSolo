class_name ClimbProgress
extends RefCounted
## Versioned local unlocks; combat attributes never enter the save.

const PATH: String = "user://climb_progress.json"
var highest: int = 1
var records: Dictionary = {}
var saved: bool = true

func _init() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if value is Dictionary and value.get("version") == 1 and value.get("highest") is float:
		highest = clampi(int(value.highest), 1, 10)
		if value.get("records") is Dictionary:
			records = value.records

func complete(floor_number: int, seconds: float) -> bool:
	highest = maxi(highest, mini(floor_number + 1, 10))
	var key: String = str(floor_number)
	if not records.has(key) or not (records[key] is float or records[key] is int) or seconds < float(records[key]):
		records[key] = seconds
	var file: FileAccess = FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		saved = false
		return false
	file.store_string(JSON.stringify({"version": 1, "highest": highest, "records": records}))
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		saved = false
		return false
	saved = DirAccess.rename_absolute(PATH + ".tmp", PATH) == OK
	return saved
