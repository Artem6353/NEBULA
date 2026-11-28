extends Node
## Single owner of runtime progress, content data and player settings.
## Every other system reads from here; nothing writes content back to disk at runtime.

signal artifact_collected(artifact_id: String)
signal log_read(log_id: String)
signal puzzle_solved(puzzle_id: String)
signal language_changed(language_code: String)
signal settings_changed
signal progress_reset

const DATA_DIR := "res://data/"
const SETTINGS_PATH := "user://settings.cfg"
const LANGUAGES := ["ru", "en"]
const TEXT_SCALES := [1.0, 1.15, 1.3]
const SAVE_VERSION := 3

var chapters: Array = []
var characters: Array = []
var locations: Array = []
var artifacts: Array = []
var story: Array = []
var encyclopedia: Array = []
var puzzles: Array = []
var game_info: Dictionary = {}

var language := "ru"
var chapter_id := "chapter-1"
var checkpoint_id := "chapter-1"
var solved_puzzles: Array[String] = []
var collected_artifacts: Array[String] = []
var read_logs: Array[String] = []
var visited_locations: Array[String] = []
var flags: Dictionary = {}
var play_time := 0.0
var ending := ""
var echo_max_charges := 2

var settings := {
	"master": 0.9,
	"music": 0.6,
	"sfx": 0.8,
	"ambience": 0.65,
	"text_scale": 1.0,
	"subtitles": true,
	"reduced_motion": false,
	"fullscreen": false,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_content()
	load_settings()
	apply_window_mode()


func load_content() -> void:
	characters = _load_array("characters.json")
	locations = _load_array("locations.json")
	artifacts = _load_array("artifacts.json")
	story = _load_array("story.json")
	encyclopedia = _load_array("encyclopedia.json")
	puzzles = _load_array("puzzles.json")
	game_info = _load_dict("game.json")
	chapters = game_info.get("chapters", []) as Array


func _load_array(file_name: String) -> Array:
	var value: Variant = _read_json(DATA_DIR + file_name)
	if value is Array:
		return value
	push_warning("Content file missing or invalid: " + file_name)
	return []


func _load_dict(file_name: String) -> Dictionary:
	var value: Variant = _read_json(DATA_DIR + file_name)
	if value is Dictionary:
		return value
	return {}


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		push_error("Cannot parse JSON: " + path)
	return parsed


## Returns the string for the active language from a {"ru": ..., "en": ...} value.
func text(value: Variant) -> String:
	if value is Dictionary:
		var dict: Dictionary = value
		if dict.has(language):
			return str(dict[language])
		if dict.has("en"):
			return str(dict["en"])
		return ""
	if value == null:
		return ""
	return str(value)


func set_language(code: String) -> void:
	if not LANGUAGES.has(code) or code == language:
		return
	language = code
	save_settings()
	language_changed.emit(language)


func toggle_language() -> void:
	set_language("en" if language == "ru" else "ru")


func find_entry(list: Array, entry_id: String) -> Dictionary:
	for entry: Variant in list:
		if entry is Dictionary and str(entry.get("id", "")) == entry_id:
			return entry
	return {}


func artifact(artifact_id: String) -> Dictionary:
	return find_entry(artifacts, artifact_id)


func character(character_id: String) -> Dictionary:
	return find_entry(characters, character_id)


func location(location_id: String) -> Dictionary:
	return find_entry(locations, location_id)


func log_entry(log_id: String) -> Dictionary:
	return find_entry(story, log_id)


func puzzle(puzzle_id: String) -> Dictionary:
	return find_entry(puzzles, puzzle_id)


func chapter(chapter_key: String) -> Dictionary:
	return find_entry(chapters, chapter_key)


func collect_artifact(artifact_id: String) -> bool:
	if artifact_id.is_empty() or collected_artifacts.has(artifact_id):
		return false
	collected_artifacts.append(artifact_id)
	artifact_collected.emit(artifact_id)
	return true


func mark_log_read(log_id: String) -> bool:
	if log_id.is_empty() or read_logs.has(log_id):
		return false
	read_logs.append(log_id)
	log_read.emit(log_id)
	return true


func mark_solved(puzzle_id: String) -> bool:
	if puzzle_id.is_empty() or solved_puzzles.has(puzzle_id):
		return false
	solved_puzzles.append(puzzle_id)
	puzzle_solved.emit(puzzle_id)
	return true


func is_solved(puzzle_id: String) -> bool:
	return solved_puzzles.has(puzzle_id)


func visit(location_id: String) -> void:
	if not visited_locations.has(location_id):
		visited_locations.append(location_id)


func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value


func get_flag(key: String, fallback: Variant = false) -> Variant:
	return flags.get(key, fallback)


func new_game() -> void:
	chapter_id = "chapter-1"
	checkpoint_id = "chapter-1"
	solved_puzzles.clear()
	collected_artifacts.clear()
	read_logs.clear()
	visited_locations.clear()
	flags.clear()
	play_time = 0.0
	ending = ""
	echo_max_charges = 2
	progress_reset.emit()


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"chapter_id": chapter_id,
		"checkpoint_id": checkpoint_id,
		"solved_puzzles": solved_puzzles,
		"collected_artifacts": collected_artifacts,
		"read_logs": read_logs,
		"visited_locations": visited_locations,
		"flags": flags,
		"play_time": play_time,
		"ending": ending,
		"language": language,
		"echo_max_charges": echo_max_charges,
	}


func from_dict(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	if int(data.get("version", 0)) > SAVE_VERSION:
		push_warning("Save was written by a newer build; loading best-effort.")
	chapter_id = str(data.get("chapter_id", "chapter-1"))
	checkpoint_id = str(data.get("checkpoint_id", chapter_id))
	solved_puzzles.assign(data.get("solved_puzzles", []))
	collected_artifacts.assign(data.get("collected_artifacts", []))
	read_logs.assign(data.get("read_logs", []))
	visited_locations.assign(data.get("visited_locations", []))
	flags = data.get("flags", {}) as Dictionary
	play_time = float(data.get("play_time", 0.0))
	ending = str(data.get("ending", ""))
	echo_max_charges = int(data.get("echo_max_charges", 2))
	var saved_language := str(data.get("language", language))
	if LANGUAGES.has(saved_language):
		language = saved_language
	return true


func save_settings() -> void:
	var config := ConfigFile.new()
	for key: String in settings.keys():
		config.set_value("settings", key, settings[key])
	config.set_value("settings", "language", language)
	var err := config.save(SETTINGS_PATH)
	if err != OK:
		push_warning("Could not save settings: %d" % err)
	settings_changed.emit()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for key: String in settings.keys():
		if config.has_section_key("settings", key):
			settings[key] = config.get_value("settings", key)
	var saved_language := str(config.get_value("settings", "language", language))
	if LANGUAGES.has(saved_language):
		language = saved_language


func set_setting(key: String, value: Variant) -> void:
	if not settings.has(key):
		return
	settings[key] = value
	save_settings()


func apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if bool(settings.get("fullscreen", false)) else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
