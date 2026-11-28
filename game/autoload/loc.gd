extends Node
## UI localization. Content strings come from content JSON via GameState.text().

const LANG_DIR := "res://localization/"

var strings: Dictionary = {}
var fallback: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_language(GameState.language)
	GameState.language_changed.connect(load_language)


func load_language(code: String) -> void:
	fallback = _read("en")
	strings = _read(code) if code != "en" else fallback.duplicate(true)


func _read(code: String) -> Dictionary:
	var path := LANG_DIR + code + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _lookup(dictionary: Dictionary, key: String) -> Variant:
	var current: Variant = dictionary
	for part: String in key.split("."):
		if not (current is Dictionary) or not (current as Dictionary).has(part):
			return null
		current = (current as Dictionary)[part]
	return current


func t(key: String, args: Array = []) -> String:
	var value: Variant = _lookup(strings, key)
	if value == null:
		value = _lookup(fallback, key)
	if value == null:
		value = key
	var text_value := str(value)
	for i in args.size():
		text_value = text_value.replace("{%d}" % i, str(args[i]))
	return text_value


func has(key: String) -> bool:
	return _lookup(strings, key) != null or _lookup(fallback, key) != null
