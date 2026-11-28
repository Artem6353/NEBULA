class_name SequenceMatchPuzzle
extends PuzzleBase
## Memory weave: watch the fragment, then repeat it.

var _sequence: Array = []
var _symbols: Array = []
var _entered: Array = []
var _preview: Label
var _input_enabled := false
var _playback := 0
var _reveal_ms := 620
var _gap_ms := 260


func build() -> void:
	_sequence = config.get("sequence", [])
	_symbols = config.get("symbols", [])
	_reveal_ms = int(config.get("reveal_ms", 620))
	_gap_ms = int(config.get("gap_ms", 260))

	_preview = UITheme.label("·", 52, UITheme.CYAN)
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview.custom_minimum_size = Vector2(0, 90)
	add_child(_preview)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	for i in _symbols.size():
		var symbol: Dictionary = _symbols[i]
		var button := UITheme.button(GameState.text(symbol.get("label", {})), 170)
		button.custom_minimum_size = Vector2(170, 70)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var index := i
		button.pressed.connect(func() -> void: _choose(index))
		row.add_child(button)

	var replay := UITheme.button(Loc.t("puzzle.replay_fragment"), 220)
	replay.pressed.connect(func() -> void: _start_playback())
	add_child(replay)


func reset_puzzle() -> void:
	done = false
	_entered.clear()
	_start_playback()


func _start_playback() -> void:
	if done:
		return
	_playback += 1
	_play_sequence(_playback)


func _play_sequence(token: int) -> void:
	_input_enabled = false
	_preview.text = Loc.t("puzzle.watch")
	_entered.clear()
	await get_tree().create_timer(0.6).timeout
	for step: int in _sequence:
		if token != _playback or not is_inside_tree():
			return
		var symbol: Dictionary = _symbols[step]
		_preview.text = GameState.text(symbol.get("label", {}))
		_preview.add_theme_color_override("font_color", UITheme.AMBER)
		AudioManager.play_sfx("sfx_dialogue", "UI", 0.8 + float(step) * 0.08)
		await get_tree().create_timer(float(_reveal_ms) / 1000.0).timeout
		if token != _playback or not is_inside_tree():
			return
		_preview.text = "·"
		_preview.add_theme_color_override("font_color", UITheme.CYAN)
		await get_tree().create_timer(float(_gap_ms) / 1000.0).timeout
	if token != _playback or not is_inside_tree():
		return
	_input_enabled = true
	_preview.text = Loc.t("puzzle.your_turn")
	set_status(Loc.t("puzzle.repeat_symbols", [_sequence.size()]), UITheme.MUTED)


func _choose(index: int) -> void:
	if not _input_enabled or done:
		return
	_entered.append(index)
	AudioManager.play_sfx("sfx_ui", "UI", 1.0 + float(index) * 0.1)
	var position := _entered.size() - 1
	if int(_sequence[position]) != index:
		fail_feedback(Loc.t("puzzle.fragment_slipped"))
		_start_playback()
		return
	if _entered.size() == _sequence.size():
		mark_solved()
