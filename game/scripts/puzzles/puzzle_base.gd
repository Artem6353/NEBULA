class_name PuzzleBase
extends VBoxContainer
## Contract for every puzzle: build a body, expose reset, report success once.

signal solved

var data: Dictionary = {}
var config: Dictionary = {}
var done := false
var status_label: Label


func setup(puzzle_data: Dictionary) -> void:
	data = puzzle_data
	config = puzzle_data.get("config", {}) as Dictionary
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 16)
	build()
	status_label = UITheme.mono_label("", 15, UITheme.MUTED)
	add_child(status_label)
	reset_puzzle()


func build() -> void:
	pass


func focus_first() -> void:
	pass


func reset_puzzle() -> void:
	pass


func set_status(text_value: String, color: Color = UITheme.MUTED) -> void:
	if status_label == null:
		return
	status_label.text = text_value
	status_label.add_theme_color_override("font_color", color)


func mark_solved() -> void:
	if done:
		return
	done = true
	set_status(Loc.t("puzzle.solved"), UITheme.CYAN)
	solved.emit()


func fail_feedback(text_value: String) -> void:
	set_status(text_value, UITheme.CORAL)
	AudioManager.play_sfx("sfx_error", "UI")
