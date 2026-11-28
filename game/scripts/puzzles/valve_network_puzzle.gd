class_name ValveNetworkPuzzle
extends PuzzleBase
## Lights-out style irrigation valves; each press toggles the cross.

var _size := 3
var _state: Array = []
var _buttons: Array[Button] = []


func build() -> void:
	_size = int(config.get("size", 3))
	var grid := GridContainer.new()
	grid.columns = _size
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for y in _size:
		for x in _size:
			var button := UITheme.button("", 120)
			button.custom_minimum_size = Vector2(120, 84)
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			var index := y * _size + x
			button.pressed.connect(func() -> void: _press(index))
			grid.add_child(button)
			_buttons.append(button)
	add_child(UITheme.mono_label(Loc.t("puzzle.valve_hint"), 13))


func _press(index: int) -> void:
	if done:
		return
	var x := index % _size
	var y := index / _size
	for offset: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx := x + offset.x
		var ny := y + offset.y
		if nx < 0 or ny < 0 or nx >= _size or ny >= _size:
			continue
		var target := ny * _size + nx
		_state[target] = not bool(_state[target])
	AudioManager.play_sfx("sfx_ui", "UI", randf_range(0.9, 1.1))
	_refresh()
	if _all_open():
		mark_solved()


func _all_open() -> bool:
	for value in _state:
		if not bool(value):
			return false
	return true


func _refresh() -> void:
	var opened := 0
	for i in _buttons.size():
		var is_open := bool(_state[i])
		_buttons[i].text = Loc.t("puzzle.open") if is_open else Loc.t("puzzle.shut")
		_buttons[i].add_theme_color_override("font_color", UITheme.CYAN if is_open else UITheme.CORAL)
		if is_open:
			opened += 1
	set_status(Loc.t("puzzle.rows_open", [opened, _state.size()]), UITheme.CYAN if opened == _state.size() else UITheme.MUTED)


func reset_puzzle() -> void:
	done = false
	var initial: Array = config.get("initial", [])
	_state.clear()
	for y in _size:
		for x in _size:
			var value := false
			if y < initial.size() and initial[y] is Array and x < (initial[y] as Array).size():
				value = bool(int(initial[y][x]) != 0)
			_state.append(value)
	_refresh()
