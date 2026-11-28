class_name RotateRingsPuzzle
extends PuzzleBase
## Array alignment: spin three rings until their markers share the axis.

var _values: Array[int] = []
var _targets: Array[int] = []
var _steps := 8
var _views: Array = []
var _labels: Array[Label] = []


class RingView:
	extends Control
	var value := 0
	var steps := 8
	var accent := Color("#9c7bff")

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.42
		draw_arc(center, radius, 0, TAU, 64, Color(0.18, 0.22, 0.32), 6.0)
		draw_arc(center, radius * 0.72, 0, TAU, 48, Color(0.14, 0.18, 0.26), 2.0)
		var angle := -PI * 0.5 + TAU * float(value) / float(steps)
		var marker := center + Vector2(cos(angle), sin(angle)) * radius
		draw_circle(marker, 9.0, accent)
		draw_line(center, marker, Color(accent.r, accent.g, accent.b, 0.35), 2.0)
		draw_circle(center, 4.0, accent)


func build() -> void:
	_steps = int(config.get("steps", 8))
	var rings: Array = config.get("rings", [])
	for ring_value: Variant in rings:
		var ring: Dictionary = ring_value
		_targets.append(int(ring.get("target", 0)))
		_values.append(int(ring.get("start", 0)))

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		var index := _values.size() - 1
		var left := UITheme.button("◀", 70)
		left.pressed.connect(func() -> void: _rotate(index, -1))
		row.add_child(left)
		var view := RingView.new()
		view.custom_minimum_size = Vector2(120, 120)
		view.steps = _steps
		view.value = _values[index]
		_views.append(view)
		row.add_child(view)
		var right := UITheme.button("▶", 70)
		right.pressed.connect(func() -> void: _rotate(index, 1))
		row.add_child(right)
		var readout := UITheme.mono_label(GameState.text(ring.get("label", {})), 16, UITheme.PAPER)
		readout.custom_minimum_size = Vector2(220, 0)
		_labels.append(readout)
		row.add_child(readout)
		add_child(row)

	add_child(UITheme.mono_label("0 / %d steps = axis marker at the top." % _steps, 13))


func _rotate(index: int, delta: int) -> void:
	if done:
		return
	_values[index] = posmod(_values[index] + delta, _steps)
	(_views[index] as RingView).value = _values[index]
	(_views[index] as RingView).queue_redraw()
	AudioManager.play_sfx("sfx_ui", "UI", 1.0 + float(index) * 0.12)
	_check()


func _check() -> void:
	if done:
		return
	var aligned := 0
	for i in _values.size():
		if _values[i] == _targets[i]:
			aligned += 1
	set_status("%d / %d rings aligned" % [aligned, _values.size()], UITheme.CYAN if aligned == _values.size() else UITheme.MUTED)
	if aligned == _values.size():
		mark_solved()


func reset_puzzle() -> void:
	done = false
	var rings: Array = config.get("rings", [])
	for i in _values.size():
		var ring: Dictionary = rings[i]
		_values[i] = int(ring.get("start", 0))
		(_views[i] as RingView).value = _values[i]
		(_views[i] as RingView).queue_redraw()
	set_status("", UITheme.MUTED)
	_check()
