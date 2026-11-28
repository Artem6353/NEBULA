extends Node
## Temporary release performance probe. Excluded from the Windows export by tests/*.

var main: Node3D
var _active := false
var _frame_times: Array[float] = []
var _results: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().create_timer(1.5).timeout
	await _sample("menu", 4.0)
	main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	await _sample("chapter-1-idle", 6.0)
	main.player.try_pulse()
	await _sample("chapter-1-pulse", 2.0)
	main.load_chapter("chapter-2")
	await get_tree().create_timer(2.0).timeout
	await _sample("chapter-2-idle", 6.0)
	main.load_chapter("chapter-3")
	await get_tree().create_timer(2.0).timeout
	await _sample("chapter-3-idle", 6.0)
	main.hud.open_journal()
	await get_tree().create_timer(0.4).timeout
	await _sample("journal", 2.0)
	if main.hud._overlay_host.get_child_count() > 0:
		main.hud._overlay_host.get_child(0).queue_free()
	await get_tree().create_timer(0.3).timeout
	_write_snapshot()
	get_tree().quit()

func _process(delta: float) -> void:
	if _active:
		_frame_times.append(delta)

func _sample(label: String, seconds: float) -> void:
	_frame_times.clear()
	_active = true
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < int(seconds * 1000.0):
		await get_tree().process_frame
	_active = false
	var times := _frame_times.duplicate()
	times.sort()
	var total := 0.0
	for value: float in times:
		total += value
	var count := times.size()
	var p50: float = float(times[int(float(count - 1) * 0.50)]) if count > 0 else 0.0
	var p95: float = float(times[int(float(count - 1) * 0.95)]) if count > 0 else 0.0
	var p99: float = float(times[int(float(count - 1) * 0.99)]) if count > 0 else 0.0
	_results[label] = {
		"frames": count,
		"seconds": total,
		"average_fps": (float(count) / total) if total > 0.0 else 0.0,
		"engine_fps": Engine.get_frames_per_second(),
		"p50_ms": p50 * 1000.0,
		"p95_ms": p95 * 1000.0,
		"p99_ms": p99 * 1000.0,
		"max_ms": (times[count - 1] * 1000.0) if count > 0 else 0.0,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"static_memory_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
	}
	_write_snapshot()
	print("PERF_SAMPLE:" + label + ":" + JSON.stringify(_results[label]))

func _write_snapshot() -> void:
	var output := {
		"engine": Engine.get_version_info(),
		"renderer": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"window": DisplayServer.window_get_size(),
		"vsync": DisplayServer.window_get_vsync_mode(),
		"samples": _results,
	}
	var file := FileAccess.open("user://perf_probe.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(output, "\t"))
		file.close()
	print("PERF_JSON:" + JSON.stringify(output))
