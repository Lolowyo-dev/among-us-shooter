class_name StorageService
extends RefCounted

const LEADERBOARD_PATH: String = "user://leaderboard.json"
const SAVE_PATH: String = "user://savegame.json"

static func load_leaderboard() -> Array[Dictionary]:
	var raw: Variant = _read_json(LEADERBOARD_PATH, [])
	var result: Array[Dictionary] = []
	if raw is Array:
		for item: Variant in raw:
			if item is Dictionary:
				result.append(item)
	return result

static func save_leaderboard(entries: Array[Dictionary]) -> void:
	_write_json(LEADERBOARD_PATH, entries)

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

static func save_run(data: Dictionary) -> void:
	_write_json(SAVE_PATH, data)

static func load_run() -> Dictionary:
	var raw: Variant = _read_json(SAVE_PATH, {})
	return raw if raw is Dictionary else {}

static func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)

static func _write_json(path: String, data: Variant) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("StorageService: nie można otworzyć pliku do zapisu: %s" % path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true

static func _read_json(path: String, default_value: Variant) -> Variant:
	if not FileAccess.file_exists(path):
		return default_value
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("StorageService: nie można odczytać pliku: %s" % path)
		return default_value
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed != null else default_value
