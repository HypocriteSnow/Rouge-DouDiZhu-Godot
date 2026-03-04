class_name Persistence
extends RefCounted

static func _save_path() -> String:
	return "user://rouge_doudizhu_save_v%d.json" % Constants.get_save_version()

static func save_snapshot(snapshot: Dictionary) -> void:
	var file := FileAccess.open(_save_path(), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(snapshot))

static func load_snapshot() -> Variant:
	var path := _save_path()
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var raw := file.get_as_text()
	var parsed = JSON.parse_string(raw)
	if parsed == null or typeof(parsed) != TYPE_DICTIONARY:
		return null
	if int(parsed.get("version", -1)) != Constants.get_save_version():
		return null
	if not parsed.has("run_state"):
		return null
	return parsed

static func clear_snapshot() -> void:
	var path := _save_path()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
