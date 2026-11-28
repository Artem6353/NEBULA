class_name TimingPuzzle
extends PuzzleBase
## Resonance sync: press while the marker crosses the window.

var _hits_required := 3
var _period := 1.7
var _window := 0.26
var _progress := 0.0
var _elapsed := 0.0
var _hits := 0
var _bar: Control
var _counter: Label
var _button: Button


class TimingBar:
	extends Control
	var progress := 0.0
	var window_fraction := 0.15
	var accent := Color("#ff7a59")

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.03, 0.06, 0.09, 0.95))
		draw_rect(rect, Color(0.16, 0.24, 0.32), false, 2.0)
		var zone_left := size.x * (0.5 - window_fraction)
		var zone_width := size.x * window_fraction * 2.0
		draw_rect(Rect2(zone_left, 0, zone_width, size.y), Color(accent.r, accent.g, accent.b, 0.22))
		draw_line(Vector2(size.x * 0.5, 0), Vector2(size.x * 0.5, size.y), accent, 2.0)
		var marker_x := size.x * progress
		draw_rect(Rect2(marker_x - 3.0, 0, 6.0, size.y), Color(1, 1, 1, 0.95))


func build() -> void:
	_hits_required = int(config.get("hits", 3))
	_period = float(config.get("period", 1.7))
	_window = float(config.get("window", 0.26))

	_bar = TimingBar.new()
	_bar.custom_minimum_size = Vector2(820, 90)
	(_bar as TimingBar).window_fraction = _window / _period
	add_child(_bar)

	_counter = UITheme.mono_label("", 16, UITheme.CYAN)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_counter)

	_button = UITheme.button(Loc.t("puzzle.sync"), 240)
	_button.custom_minimum_size = Vector2(240, 64)
	_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.pressed.connect(_attempt)
	add_child(_button)

	set_process(true)


func _process(delta: float) -> void:
	if done or _bar == null:
		return
	_elapsed = fmod(_elapsed + delta, _period)
	_progress = 1.0 - absf(_elapsed / _period * 2.0 - 1.0)
	(_bar as TimingBar).progress = _progress
	(_bar as TimingBar).queue_redraw()


func _attempt() -> void:
	if done:
		return
	var distance := absf(_progress - 0.5)
	if distance <= _window / _period:
		_hits += 1
		AudioManager.play_sfx("sfx_pickup", "UI", 1.0 + float(_hits) * 0.1)
		_counter.text = Loc.t("puzzle.locked_count", [_hits, _hits_required])
		if _hits >= _hits_required:
			mark_solved()
	else:
		fail_feedback(Loc.t("puzzle.phase_drift"))
		AudioManager.play_sfx("sfx_error", "UI", 0.9)


func reset_puzzle() -> void:
	done = false
	_hits = 0
	_elapsed = 0.0
	_progress = 0.0
	_counter.text = Loc.t("puzzle.locked_count", [0, _hits_required])
	set_status("", UITheme.MUTED)
