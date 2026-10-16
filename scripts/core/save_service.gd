class_name SaveService
extends RefCounted
## Versioned JSON save in user:// with temp-file write and a validated backup.

const PRIMARY := "user://save.json"
const BACKUP := "user://save.backup.json"
const TEMP := "user://save.tmp.json"


static func save(data: Dictionary, path: String = PRIMARY) -> bool:
	var temp := path.get_basename() + ".tmp.json"
	var backup := path.get_basename() + ".backup.json"
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if f == null:
		push_error("SaveService: cannot write %s" % temp)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if _read_valid(temp).is_empty():
		return false
	if not _read_valid(path).is_empty():
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(backup))
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path))
	return err == OK


## Returns the primary save, falling back to the backup when the primary is corrupt.
static func load_data(path: String = PRIMARY) -> Dictionary:
	var data := _read_valid(path)
	if data.is_empty():
		data = _read_valid(path.get_basename() + ".backup.json")
		if not data.is_empty():
			push_warning("SaveService: primary save invalid, restored backup")
	return data


static func delete_all(path: String = PRIMARY) -> void:
	for p in [path, path.get_basename() + ".backup.json", path.get_basename() + ".tmp.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


static func _read_valid(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var parsed: Variant = json.data
	if not parsed is Dictionary or not parsed.has("schema_version"):
		return {}
	var version: Variant = parsed.schema_version
	if not Progress._is_number(version) or float(version) != floor(float(version)) or int(version) < 1 or int(version) > Progress.SCHEMA_VERSION:
		return {}
	return parsed
