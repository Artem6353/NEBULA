extends Node
## Three manual slots plus one autosave, written atomically as JSON.

signal game_saved(slot: int)
signal game_loaded(slot: int)
signal save_failed(slot: int, reason: String)

const SAVE_DIR := "user://saves"
const SLOT_COUNT := 3
const AUTOSAVE := -1


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func slot_path(slot: int) -> String:
	if slot == AUTOSAVE:
		return SAVE_DIR.path_join("autosave.json")
	return SAVE_DIR.path_join("slot_%d.json" % slot)


func save_game(slot: int, extra: Dictionary = {}) -> bool:
	var payload := GameState.to_dict()
	payload["saved_at"] = Time.get_datetime_string_from_system(false, true)
	payload["saved_unix"] = Time.get_unix_time_from_system()
	payload["label"] = extra.get("label", "")
	payload["position"] = extra.get("position", [])
	payload.merge(extra, true)
	var path := slot_path(slot)
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		save_failed.emit(slot, "cannot open %s" % tmp)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	file.close()
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		save_failed.emit(slot, "no save directory")
		return false
	if dir.file_exists(path.get_file()):
		dir.remove(path.get_file())
	var err := dir.rename(tmp.get_file(), path.get_file())
	if err != OK:
		save_failed.emit(slot, "rename failed %d" % err)
		return false
	game_saved.emit(slot)
	return true


func load_game(slot: int) -> bool:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		push_warning("Corrupt save: " + path)
		return false
	if not GameState.from_dict(parsed):
		return false
	game_loaded.emit(slot)
	return true


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func slot_info(slot: int) -> Dictionary:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return {}
	var data: Dictionary = parsed
	var chapter := GameState.chapter(str(data.get("chapter_id", "chapter-1")))
	return {
		"slot": slot,
		"exists": true,
		"chapter": GameState.text(chapter.get("title", {})),
		"chapter_id": str(data.get("chapter_id", "")),
		"saved_at": str(data.get("saved_at", "")),
		"play_time": float(data.get("play_time", 0.0)),
		"artifacts": (data.get("collected_artifacts", []) as Array).size(),
		"puzzles": (data.get("solved_puzzles", []) as Array).size(),
		"ending": str(data.get("ending", "")),
	}


func delete_slot(slot: int) -> bool:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return false
	return dir.remove(path.get_file()) == OK


func any_save_exists() -> bool:
	for slot in range(SLOT_COUNT):
		if has_save(slot):
			return true
	return has_save(AUTOSAVE)
