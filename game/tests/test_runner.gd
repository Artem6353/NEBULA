extends Node
## Headless regression suite: content graph, saves, puzzle solvability, level building, localization.

var checks := 0
var failures := 0
var holder: Control


func _ready() -> void:
	holder = Control.new()
	add_child(holder)
	await get_tree().process_frame
	_test_content()
	_test_localization()
	_test_save_roundtrip()
	_test_puzzles()
	_test_levels()
	_test_doors()
	await _test_gameplay_smoke()


func _test_gameplay_smoke() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	add_child(main)
	await get_tree().process_frame
	main._start_new_game()
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.player != null, "gameplay: player spawned")
	check(main.world != null, "gameplay: chapter 1 world built")
	check(main.hud != null, "gameplay: HUD created")
	check(main.interactables.size() >= 4, "gameplay: interactables registered")
	check(main.doors.size() >= 2, "gameplay: doors registered")
	check(GameState.chapter_id == "chapter-1", "gameplay: chapter state set")
	var puzzle_node: Interactable = null
	for node_value: Variant in main.interactables:
		var node: Interactable = node_value
		if node.kind == "puzzle":
			puzzle_node = node
			break
	check(puzzle_node != null, "gameplay: a puzzle console exists")
	if puzzle_node != null:
		main._on_interact(puzzle_node)
		await get_tree().process_frame
		var host: PuzzleHost = null
		for child: Node in main.hud._overlay_host.get_children():
			if child is PuzzleHost:
				host = child
		check(host != null, "gameplay: puzzle host opens")
		if host != null and host.puzzle != null:
			host.puzzle.mark_solved()
			await get_tree().process_frame
			check(GameState.solved_puzzles.has(str(puzzle_node.payload.get("puzzle", ""))), "gameplay: solved puzzle recorded")
			await get_tree().create_timer(1.2).timeout
	main._transition_to("chapter-2")
	await get_tree().create_timer(1.0).timeout
	check(GameState.chapter_id == "chapter-2", "gameplay: transition loads chapter 2")
	check(main.world != null, "gameplay: chapter 2 world built")
	main._clear_game()
	remove_child(main)
	main.queue_free()
	await get_tree().process_frame


	print("")
	print("TESTS: %d checks, %d failures" % [checks, failures])
	if failures == 0:
		print("RESULT: PASS")
	else:
		print("RESULT: FAIL")
	await get_tree().process_frame
	get_tree().quit(0 if failures == 0 else 1)


func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS  " + message)
	else:
		failures += 1
		printerr("FAIL  " + message)


func _test_content() -> void:
	check(GameState.characters.size() == 9, "9 characters loaded")
	check(GameState.locations.size() == 10, "10 locations loaded")
	check(GameState.artifacts.size() == 12, "12 artifacts loaded")
	check(GameState.story.size() == 14, "14 story logs loaded")
	check(GameState.encyclopedia.size() == 10, "10 encyclopedia entries loaded")
	check(GameState.puzzles.size() == 8, "8 puzzles loaded")
	check(GameState.chapters.size() == 3, "3 chapters loaded from game.json")
	check(str(GameState.game_info.get("version", "")) != "", "game.json version present")
	var mechanics := {}
	for puzzle_value: Variant in GameState.puzzles:
		mechanics[str((puzzle_value as Dictionary).get("mechanic", ""))] = true
	check(mechanics.size() == 8, "8 distinct puzzle mechanics")
	check(GameState.text({"ru": "тест", "en": "test"}) == "тест", "text() returns active language")


func _flat_keys(source: Dictionary, prefix: String = "") -> Array[String]:
	var keys: Array[String] = []
	for key_value: Variant in source.keys():
		var key := str(key_value)
		var full := key if prefix.is_empty() else prefix + "." + key
		if source[key_value] is Dictionary:
			keys.append_array(_flat_keys(source[key_value] as Dictionary, full))
		else:
			keys.append(full)
	return keys


func _test_localization() -> void:
	var en := Loc._read("en")
	var ru := Loc._read("ru")
	var en_keys := _flat_keys(en)
	var ru_keys := _flat_keys(ru)
	var missing: Array[String] = []
	for key: String in en_keys:
		if not ru_keys.has(key):
			missing.append(key)
	check(missing.is_empty(), "localization parity en/ru (%d keys)" % en_keys.size())
	if not missing.is_empty():
		printerr("  missing in ru: " + ", ".join(missing))
	check(Loc.t("menu.subtitle") != "menu.subtitle", "nested localization key resolves")
	check(Loc.t("hud.echo_found", [3]).find("3") >= 0, "localization argument substitution")


func _test_save_roundtrip() -> void:
	GameState.new_game()
	GameState.set_language("ru")
	GameState.collect_artifact("crew-tag-falk")
	GameState.mark_solved("power-routing")
	GameState.mark_log_read("log-01")
	GameState.play_time = 123.5
	GameState.set_flag("unit_test", true)
	check(SaveManager.save_game(2, {"label": "unit-test"}), "save writes slot 2")
	check(SaveManager.has_save(2), "slot 2 exists on disk")
	GameState.new_game()
	check(SaveManager.load_game(2), "save loads slot 2")
	check(GameState.solved_puzzles.has("power-routing"), "puzzle progress restored")
	check(GameState.collected_artifacts.has("crew-tag-falk"), "artifact progress restored")
	check(GameState.read_logs.has("log-01"), "read logs restored")
	check(absf(GameState.play_time - 123.5) < 0.01, "play time restored")
	check(bool(GameState.get_flag("unit_test", false)), "flags restored")
	check(GameState.language == "ru", "language restored")
	check(SaveManager.delete_slot(2), "slot 2 deleted")
	check(not SaveManager.has_save(2), "slot 2 gone")


func _puzzle_data(mechanic: String) -> Dictionary:
	for puzzle_value: Variant in GameState.puzzles:
		var puzzle: Dictionary = puzzle_value
		if str(puzzle.get("mechanic", "")) == mechanic:
			return puzzle
	return {}


func _begin_puzzle(mechanic: String) -> PuzzleBase:
	for child in holder.get_children():
		child.queue_free()
	var data := _puzzle_data(mechanic)
	if data.is_empty():
		return null
	var puzzle: PuzzleBase = PuzzleFactory.create(mechanic)
	if puzzle == null:
		return null
	holder.add_child(puzzle)
	puzzle.setup(data)
	return puzzle


func _test_puzzles() -> void:
	var grid := _begin_puzzle("rotate-grid") as RotateGridPuzzle
	if grid != null:
		for i in grid._tiles.size():
			var target := int(RotateGridPuzzle.TARGET_ROT[i / 4][i % 4])
			var tile: RotateGridPuzzle.PipeTile = grid._tiles[i]
			tile.rot = target
		check(grid._check(), "rotate-grid target layout connects power to the bus")
		grid.mark_solved()
		check(grid.done, "rotate-grid reports solved")
	else:
		check(false, "rotate-grid instantiates")

	var keypad := _begin_puzzle("sequence-entry") as SequenceEntryPuzzle
	if keypad != null:
		for digit: String in str(keypad.config.get("answer", "")):
			keypad._append(digit)
		keypad._submit()
		check(keypad.done, "sequence-entry accepts the correct code")
	else:
		check(false, "sequence-entry instantiates")

	var sliders := _begin_puzzle("sliders") as SlidersPuzzle
	if sliders != null:
		var bands: Array = sliders.config.get("bands", [])
		for i in bands.size():
			sliders._sliders[i].value = float((bands[i] as Dictionary).get("target", 0))
		check(sliders.done, "sliders solve when bands align")
	else:
		check(false, "sliders instantiates")

	var light := _begin_puzzle("light-mix") as LightMixPuzzle
	if light != null:
		var channels: Array = light.config.get("channels", [])
		for i in channels.size():
			light._sliders[i].value = float((channels[i] as Dictionary).get("target", 0))
		check(light.done, "light-mix solves at target spectrum")
	else:
		check(false, "light-mix instantiates")

	var valves := _begin_puzzle("valve-network") as ValveNetworkPuzzle
	if valves != null:
		var solved := false
		var cells: int = valves._size * valves._size
		for mask in range(1 << cells):
			valves.reset_puzzle()
			for index in cells:
				if mask & (1 << index):
					valves._press(index)
			if valves.done:
				solved = true
				break
		check(solved, "valve-network has a solvable configuration")
	else:
		check(false, "valve-network instantiates")

	var memory := _begin_puzzle("sequence-match") as SequenceMatchPuzzle
	if memory != null:
		memory._input_enabled = true
		memory._entered.clear()
		for step: Variant in memory._sequence:
			memory._choose(int(step))
		check(memory.done, "sequence-match accepts the sequence")
	else:
		check(false, "sequence-match instantiates")

	var rings := _begin_puzzle("rotate-rings") as RotateRingsPuzzle
	if rings != null:
		for i in rings._values.size():
			var target := rings._targets[i]
			var guard := 0
			while rings._values[i] != target and guard < rings._steps * 2:
				rings._rotate(i, 1)
				guard += 1
		check(rings.done, "rotate-rings aligns to targets")
	else:
		check(false, "rotate-rings instantiates")

	var timing := _begin_puzzle("timing") as TimingPuzzle
	if timing != null:
		for hit in range(timing._hits_required):
			timing._progress = 0.5
			timing._attempt()
		check(timing.done, "timing puzzle accepts three centred hits")
	else:
		check(false, "timing instantiates")
	for child in holder.get_children():
		child.queue_free()


func _load_level(chapter_key: String) -> Dictionary:
	var path := "res://data/levels/%s.json" % chapter_key
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _test_levels() -> void:
	for chapter_key in ["chapter-1", "chapter-2", "chapter-3"]:
		var data := _load_level(chapter_key)
		check(not data.is_empty(), "%s JSON loads" % chapter_key)
		if data.is_empty():
			continue
		var builder := LevelBuilder.new()
		var world := builder.build(data)
		check(builder.max_x > builder.min_x, "%s has horizontal extent" % chapter_key)
		check(builder.interactables.size() >= 4, "%s has interactables" % chapter_key)
		check(builder.doors.size() >= 2, "%s has doors" % chapter_key)
		check(builder.triggers.size() >= 1, "%s has triggers" % chapter_key)
		var has_exit := false
		for trigger_value: Variant in builder.triggers:
			if not str((trigger_value as TriggerArea).data.get("next", "")).is_empty():
				has_exit = true
		check(has_exit or chapter_key == "chapter-3", "%s has a chapter transition" % chapter_key)
		var kinds := {}
		for item_value: Variant in builder.interactables:
			kinds[(item_value as Interactable).kind] = true
		check(kinds.has("puzzle"), "%s contains a puzzle console" % chapter_key)
		world.free()


func _test_doors() -> void:
	GameState.new_game()
	var data := _load_level("chapter-1")
	var builder := LevelBuilder.new()
	var world := builder.build(data)
	var locked: StationDoor = null
	for door_value: Variant in builder.doors:
		var door: StationDoor = door_value
		if not door.requires.is_empty():
			locked = door
			break
	check(locked != null, "chapter 1 has a locked door")
	if locked != null:
		check(not locked.is_open, "locked door starts closed")
		check(not locked.try_open(), "locked door refuses to open")
		GameState.mark_solved(locked.requires)
		check(locked.try_open(), "solved puzzle opens the door")
		check(locked.is_open, "door reports open")
	world.free()