class_name PuzzleHost
extends Control
## Full-screen frame that runs one puzzle and reports the result to the world.

signal closed
signal solved(puzzle_id: String)

var data: Dictionary = {}
var puzzle: PuzzleBase
var _closed := false
var _hint_label: Label
var _content: PanelContainer

const GOAL_KEYS := {
	"rotate-grid": "puzzle.power_goal",
	"sequence-entry": "puzzle.code_goal",
	"sliders": "puzzle.calibration_goal",
	"light-mix": "puzzle.spectrum_goal",
	"valve-network": "puzzle.valve_goal",
	"sequence-match": "puzzle.weave_goal",
	"rotate-rings": "puzzle.array_goal",
	"timing": "puzzle.sync_goal",
}


func open(puzzle_data: Dictionary) -> void:
	data = puzzle_data
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_spawn()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.005, 0.01, 0.02, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	# 700 clipped the goal line; let the content define the height and keep room.
	panel.custom_minimum_size = Vector2(980, 760)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var kicker := UITheme.mono_label(str(data.get("mechanic", "system")).to_upper() + " · " + str(data.get("id", "")).to_upper(), 12, UITheme.AMBER)
	column.add_child(kicker)
	var title := UITheme.label(GameState.text(data.get("title", {})), 32, UITheme.CYAN)
	column.add_child(title)
	var brief := UITheme.label(GameState.text(data.get("brief", {})), 18, UITheme.PAPER)
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brief.custom_minimum_size = Vector2(900, 0)
	column.add_child(brief)
	var mechanic_key := str(data.get("mechanic", ""))
	var goal_key := str(GOAL_KEYS.get(mechanic_key, "puzzle.goal"))
	var goal := UITheme.mono_label(Loc.t("puzzle.goal").to_upper() + ": " + Loc.t(goal_key), 16, UITheme.PAPER)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.custom_minimum_size = Vector2(900, 24)
	column.add_child(goal)

	_content = PanelContainer.new()
	_content.custom_minimum_size = Vector2(920, 420)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_stylebox_override("panel", UITheme.stylebox(Color(0.02, 0.05, 0.08, 0.9), UITheme.BORDER, 10))
	column.add_child(_content)

	_hint_label = UITheme.label(GameState.text(data.get("hint", {})), 15, UITheme.AMBER)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Autowrap without a width reports a one-character column (1672 px tall) and
	# compresses the header before the hint is ever shown.
	_hint_label.custom_minimum_size = Vector2(900, 0)
	_hint_label.visible = false
	column.add_child(_hint_label)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	column.add_child(footer)
	var hint := UITheme.button(Loc.t("puzzle.hint"), 150)
	hint.pressed.connect(_toggle_hint)
	footer.add_child(hint)
	var reset := UITheme.button(Loc.t("puzzle.reset"), 150)
	reset.pressed.connect(func() -> void:
		if puzzle:
			puzzle.reset_puzzle())
	footer.add_child(reset)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var close := UITheme.button(Loc.t("puzzle.close"), 170)
	close.pressed.connect(_close)
	footer.add_child(close)


func _spawn() -> void:
	puzzle = PuzzleFactory.create(str(data.get("mechanic", "")))
	if puzzle == null:
		var error_label := UITheme.label("Unknown mechanic: " + str(data.get("mechanic", "")), 18, UITheme.CORAL)
		_content.add_child(error_label)
		return
	_content.add_child(puzzle)
	puzzle.setup(data)
	puzzle.solved.connect(_on_solved)
	puzzle.focus_first()


func _on_solved() -> void:
	var puzzle_id := str(data.get("id", ""))
	GameState.mark_solved(puzzle_id)
	AudioManager.play_sfx("sfx_solve", "UI")
	solved.emit(puzzle_id)
	await get_tree().create_timer(1.1).timeout
	if is_inside_tree():
		_close()


func _toggle_hint() -> void:
	_hint_label.visible = not _hint_label.visible
	AudioManager.play_sfx("sfx_ui", "UI")


func _close() -> void:
	if _closed:
		return
	_closed = true
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_close()
		get_viewport().set_input_as_handled()
