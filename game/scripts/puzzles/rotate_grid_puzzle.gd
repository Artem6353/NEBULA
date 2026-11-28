class_name RotateGridPuzzle
extends PuzzleBase
## Cable routing: rotate sections until power reaches the bus.

const BASE_CONNECTIONS := {"i": [0, 2], "l": [0, 1], ".": []}
const LAYOUT := [
	["l", "i", "l", "l"],
	["i", "l", "i", "i"],
	["l", "i", "l", "i"],
]
const TARGET_ROT := [
	[1, 1, 2, 2],
	[0, 0, 0, 0],
	[3, 1, 0, 1],
]

var _tiles: Array = []
var _grid: GridContainer


class PipeTile:
	extends Control
	signal clicked(index: int)

	var type := "i"
	var rot := 0
	var index := 0
	var accent := Color("#63d6c4")

	const DIRS := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]

	func connections() -> Array:
		var out: Array = []
		for direction: int in RotateGridPuzzle.BASE_CONNECTIONS.get(type, []):
			out.append((direction + rot) % 4)
		return out

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.03, 0.07, 0.1, 0.95))
		draw_rect(rect, Color(0.16, 0.24, 0.32), false, 2.0)
		var center := size * 0.5
		for direction: int in connections():
			draw_line(center, center + DIRS[direction] * size * 0.5, accent, 9.0)
		draw_circle(center, 9.0, accent)
		if has_focus():
			draw_rect(rect.grow(-3.0), Color("#f2b544"), false, 3.0)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			clicked.emit(index)
		elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
			accept_event()
			clicked.emit(index)
		elif event.is_action_pressed("ui_accept"):
			accept_event()
			clicked.emit(index)


func build() -> void:
	var header := HBoxContainer.new()
	header.add_child(UITheme.mono_label(Loc.t("puzzle.power_in"), 12, UITheme.CYAN))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.add_child(UITheme.mono_label(Loc.t("puzzle.airlock_bus"), 12, UITheme.AMBER))
	add_child(header)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_grid)

	var index := 0
	for y in LAYOUT.size():
		for x in LAYOUT[y].size():
			var tile := PipeTile.new()
			tile.type = str(LAYOUT[y][x])
			tile.rot = int(TARGET_ROT[y][x])
			tile.index = index
			tile.custom_minimum_size = Vector2(104, 104)
			tile.accent = UITheme.CYAN if y == 2 else Color("#3f5f74")
			tile.clicked.connect(_rotate)
			_grid.add_child(tile)
			_tiles.append(tile)
			index += 1

	for y in 3:
		for x in 4:
			var tile: PipeTile = _tiles[y * 4 + x]
			if x > 0:
				tile.focus_neighbor_left = tile.get_path_to(_tiles[y * 4 + x - 1])
			if x < 3:
				tile.focus_neighbor_right = tile.get_path_to(_tiles[y * 4 + x + 1])
			if y > 0:
				tile.focus_neighbor_top = tile.get_path_to(_tiles[(y - 1) * 4 + x])
			if y < 2:
				tile.focus_neighbor_bottom = tile.get_path_to(_tiles[(y + 1) * 4 + x])

	var note := UITheme.mono_label(Loc.t("puzzle.rotate_hint"), 13)
	add_child(note)


func reset_puzzle() -> void:
	done = false
	for tile: PipeTile in _tiles:
		tile.rot = (int(TARGET_ROT[tile.index / 4][tile.index % 4]) + 1) % 4
		tile.queue_redraw()
	set_status(Loc.t("puzzle.power_offline"), UITheme.MUTED)
	_check()


func _rotate(index: int) -> void:
	if done:
		return
	var tile: PipeTile = _tiles[index]
	tile.rot = (tile.rot + 1) % 4
	tile.queue_redraw()
	AudioManager.play_sfx("sfx_ui", "UI", 0.9)
	if _check():
		mark_solved()
	else:
		set_status(Loc.t("puzzle.power_offline"), UITheme.MUTED)


func focus_first() -> void:
	if not _tiles.is_empty():
		(_tiles[0] as PipeTile).grab_focus()


func _connection(cell: Vector2i) -> Array:
	var width := 4
	var index := cell.y * width + cell.x
	if index < 0 or index >= _tiles.size() or cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= 3:
		return []
	return (_tiles[index] as PipeTile).connections()


func _check() -> bool:
	var source := Vector2i(0, 2)
	if not _connection(source).has(3):
		return false
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = [source]
	visited[source] = true
	var reached_sink := false
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if cell == Vector2i(3, 2) and _connection(cell).has(1):
			reached_sink = true
		for direction: int in _connection(cell):
			var delta := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][direction] as Vector2i
			var neighbor: Vector2i = cell + delta
			if neighbor.x < 0 or neighbor.y < 0 or neighbor.x >= 4 or neighbor.y >= 3:
				continue
			if visited.has(neighbor):
				continue
			if _connection(neighbor).has((direction + 2) % 4):
				visited[neighbor] = true
				queue.append(neighbor)
	return reached_sink
