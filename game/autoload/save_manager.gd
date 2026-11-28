extends Node
## Three manual slots plus one autosave, written atomically as JSON.
## A previous valid version is kept as .bak and is used if the primary file is corrupt.

signal game_saved(slot: int)
signal game_loaded(slot: int)
signal save_failed(slot: int, reason: String)

const SAVE_DIR := "user://saves"
const SLOT_COUNT := 3
const AUTOSAVE := -1
const BACKUP_SUFFIX := ".bak"
const TMP_SUFFIX := ".tmp"

## Tests can point this at an isolated directory; production keeps the default.
var save_root := SAVE_DIR


func _ready() -> void:
	_ensure_save_dir()


func _ensure_save_dir() -> bool:
	if DirAccess.dir_exists_absolute(save_root):
		return true
	var err := DirAccess.make_dir_recursive_absolute(save_root)
	return err == OK and DirAccess.dir_exists_absolute(save_root)


func _valid_slot(slot: int) -> bool:
	return slot == AUTOSAVE or (slot >= 0 and slot < SLOT_COUNT)


func slot_path(slot: int) -> String:
	if slot == AUTOSAVE:
		return save_root.path_join("autosave.json")
	return save_root.path_join("slot_%d.json" % slot)


func backup_path(slot: int) -> String:
	return slot_path(slot) + BACKUP_SUFFIX


func save_game(slot: int, extra: Dictionary = {}) -> bool:
	if not _valid_slot(slot):
		save_failed.emit(slot, "invalid slot %d" % slot)
		return false
	if not _ensure_save_dir():
		save_failed.emit(slot, "cannot create save directory")
		return false

	var payload := GameState.to_dict()
	payload["saved_at"] = Time.get_datetime_string_from_system(false, true)
	payload["saved_unix"] = Time.get_unix_time_from_system()
	payload["label"] = extra.get("label", "")
	payload["position"] = extra.get("position", [])
	payload.merge(extra, false)
	if not GameState.validate_save(payload):
		save_failed.emit(slot, "invalid save payload")
		return false

	var path := slot_path(slot)
	var tmp := path + TMP_SUFFIX
	var backup := backup_path(slot)
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		save_failed.emit(slot, "cannot open %s" % tmp)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		_remove_file(tmp)
		save_failed.emit(slot, "write failed %d" % write_error)
		return false
	if _read_valid_save(tmp).is_empty():
		_remove_file(tmp)
		save_failed.emit(slot, "temporary save did not validate")
		return false

	# Keep the last valid primary as a fallback before replacing it.
	if FileAccess.file_exists(path) and not _refresh_backup(path, backup):
		_remove_file(tmp)
		save_failed.emit(slot, "could not preserve previous save")
		return false

	var dir := DirAccess.open(save_root)
	if dir == null:
		_remove_file(tmp)
		save_failed.emit(slot, "no save directory")
		return false
	if dir.file_exists(path.get_file()):
		var remove_err := dir.remove(path.get_file())
		if remove_err != OK:
			_remove_file(tmp)
			save_failed.emit(slot, "could not replace previous save %d" % remove_err)
			return false
	var rename_err := dir.rename(tmp.get_file(), path.get_file())
	if rename_err != OK:
		_remove_file(tmp)
		var restored := _restore_backup(path, backup)
		save_failed.emit(slot, "rename failed %d; previous restored=%s" % [rename_err, restored])
		return false
	if _read_valid_save(path).is_empty():
		_restore_backup(path, backup)
		save_failed.emit(slot, "new save failed validation; previous restored")
		return false
	game_saved.emit(slot)
	return true


func load_game(slot: int) -> bool:
	if not _valid_slot(slot):
		return false
	var path := slot_path(slot)
	var data := _read_valid_save(path)
	if not data.is_empty() and GameState.from_dict(data):
		game_loaded.emit(slot)
		return true

	var backup := backup_path(slot)
	var backup_data := _read_valid_save(backup)
	if not backup_data.is_empty() and GameState.from_dict(backup_data):
		push_warning("Recovered save from backup: " + backup)
		# Best effort: repair the primary without deleting the known-good backup.
		_restore_backup(path, backup)
		game_loaded.emit(slot)
		return true
	return false


func has_save(slot: int) -> bool:
	if not _valid_slot(slot):
		return false
	return not _read_valid_save(slot_path(slot)).is_empty() or not _read_valid_save(backup_path(slot)).is_empty()


func slot_info(slot: int) -> Dictionary:
	if not _valid_slot(slot):
		return {}
	var data := _read_valid_save(slot_path(slot))
	var recovered := false
	if data.is_empty():
		data = _read_valid_save(backup_path(slot))
		recovered = not data.is_empty()
	if data.is_empty():
		return {}
	var chapter := GameState.chapter(str(data.get("chapter_id", "chapter-1")))
	return {
		"slot": slot,
		"exists": true,
		"recovered": recovered,
		"chapter": GameState.text(chapter.get("title", {})),
		"chapter_id": str(data.get("chapter_id", "")),
		"saved_at": str(data.get("saved_at", "")),
		"play_time": float(data.get("play_time", 0.0)),
		"artifacts": (data.get("collected_artifacts", []) as Array).size(),
		"puzzles": (data.get("solved_puzzles", []) as Array).size(),
		"ending": str(data.get("ending", "")),
	}


func delete_slot(slot: int) -> bool:
	if not _valid_slot(slot):
		return false
	var removed := false
	for path in [slot_path(slot), backup_path(slot), slot_path(slot) + TMP_SUFFIX]:
		if FileAccess.file_exists(path):
			removed = _remove_file(path) or removed
	return removed


func any_save_exists() -> bool:
	for slot in range(SLOT_COUNT):
		if has_save(slot):
			return true
	return has_save(AUTOSAVE)


func _read_valid_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	if not (parser.data is Dictionary):
		return {}
	var data: Dictionary = parser.data
	if not GameState.validate_save(data):
		return {}
	return data


func _refresh_backup(path: String, backup: String) -> bool:
	# Never overwrite a good backup with a corrupt primary; preserve the old one.
	if _read_valid_save(path).is_empty():
		return FileAccess.file_exists(backup)
	var backup_tmp := backup + TMP_SUFFIX
	_remove_file(backup_tmp)
	var dir := DirAccess.open(save_root)
	if dir == null:
		return false
	if dir.copy(path, backup_tmp) != OK:
		_remove_file(backup_tmp)
		return false
	if _read_valid_save(backup_tmp).is_empty():
		_remove_file(backup_tmp)
		return false
	if dir.file_exists(backup.get_file()) and dir.remove(backup.get_file()) != OK:
		_remove_file(backup_tmp)
		return false
	if dir.rename(backup_tmp.get_file(), backup.get_file()) != OK:
		_remove_file(backup_tmp)
		return false
	return true


func _restore_backup(path: String, backup: String) -> bool:
	if not FileAccess.file_exists(backup):
		return false
	var dir := DirAccess.open(save_root)
	if dir == null:
		return false
	if dir.file_exists(path.get_file()) and dir.remove(path.get_file()) != OK:
		return false
	if dir.copy(backup, path) != OK:
		return false
	return not _read_valid_save(path).is_empty()


func _remove_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(path) == OK
