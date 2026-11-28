extends Node
## Headless regression suite: content graph, saves, puzzle solvability, level building, localization.

var checks := 0
var failures := 0
var holder: Control
var _original_save_root := ""
var _original_language := ""

const TEST_SAVE_ROOT := "user://nebula_test_saves"


func _ready() -> void:
	holder = Control.new()
	add_child(holder)
	await get_tree().process_frame
	# Never let a test run overwrite a player's real saves or language.
	_original_save_root = SaveManager.save_root
	_original_language = GameState.language
	SaveManager.save_root = TEST_SAVE_ROOT
	SaveManager._ensure_save_dir()
	_test_content()
	_test_localization()
	_test_input_bindings()
	_test_save_roundtrip()
	_test_save_failures()
	_test_menu_delete_confirmation()
	_test_puzzles()
	_test_levels()
	_test_doors()
	await _test_gameplay_smoke()
	_finish_suite()


func _test_gameplay_smoke() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	add_child(main)
	await get_tree().process_frame
	main._start_new_game()
	await get_tree().create_timer(0.6).timeout
	check(main.player != null, "gameplay: player spawned")
	check(main.world != null, "gameplay: chapter 1 world built")
	check(main.hud != null, "gameplay: HUD created")
	check(main.interactables.size() >= 4, "gameplay: interactables registered")
	check(main.doors.size() >= 2, "gameplay: doors registered")
	check(GameState.chapter_id == "chapter-1", "gameplay: chapter state set")
	check(main.player.is_on_floor() and main.player.global_position.y > -0.5, "physics: new game spawns grounded")

	# Real input-driven movement, not just a node count.
	var start_x: float = main.player.global_position.x
	Input.action_press("move_right")
	await get_tree().create_timer(0.45).timeout
	Input.action_release("move_right")
	await get_tree().physics_frame
	check(main.player.global_position.x > start_x + 0.25, "gameplay: player moves under move_right input")
	await _test_093_regressions(main)

	var terminal := _find_interactable(main, "terminal")
	check(terminal != null, "gameplay: terminal exists")
	if terminal != null:
		main._on_interact(terminal)
		await get_tree().process_frame
		var dialogue := _find_dialogue(main.hud)
		check(dialogue != null, "gameplay: terminal opens dialogue")
		if dialogue != null:
			dialogue._advance()
			await get_tree().process_frame
		check(GameState.read_logs.has(str(terminal.payload.get("log", ""))), "gameplay: terminal records log")

	var artifact := _find_interactable(main, "artifact")
	check(artifact != null, "gameplay: artifact exists")
	if artifact != null:
		var artifact_id := str(artifact.payload.get("artifact", ""))
		artifact.reveal_for_echo()
		check(absf(artifact._reveal_left - 4.0) < 0.01, "gameplay: echo reveal lasts four seconds")
		main._on_interact(artifact)
		await get_tree().process_frame
		check(GameState.collected_artifacts.has(artifact_id), "gameplay: artifact collected")

	var charges: int = main.player.charges
	main.player.try_pulse()
	await get_tree().process_frame
	check(main.player.charges == charges - 1, "gameplay: echo pulse consumes a charge")
	main.player.recharge()
	check(main.player.charges == main.player.max_charges, "gameplay: echo node recharge restores charges")

	var journal: JournalPanel = main.hud.open_journal()
	await get_tree().process_frame
	check(journal != null, "gameplay: journal opens")
	if journal != null:
		check(journal._tabs.get_tab_count() == 2, "gameplay: journal exposes logs and artifacts")
		check(journal._artifact_list != null, "gameplay: journal artifact list exists")
		journal._tabs.current_tab = 1
		journal._rebuild_list()
		await get_tree().process_frame
		check(journal._artifact_list.get_child_count() >= 1, "gameplay: journal renders a collected artifact")
		var artifact_count := journal._artifact_list.get_child_count()
		journal._rebuild_list()
		check(journal._artifact_list.get_child_count() == artifact_count, "gameplay: journal rebuild replaces its list")
		journal._close()
		await get_tree().process_frame

	# Let any synthetic-input jump from the regression block finish before asserting
	# chapter grounding; the spawn itself is checked separately above.
	await _wait_for_ground(main.player)
	for chapter_index in 3:
		var chapter_key := "chapter-%d" % (chapter_index + 1)
		check(GameState.chapter_id == chapter_key, "gameplay: %s active" % chapter_key)
		check(main.world != null and main.player != null and main.hud != null, "gameplay: %s scene wired" % chapter_key)
		await _wait_for_ground(main.player)
		check(main.player.is_on_floor() and main.player.global_position.y > -0.5, "physics: %s player is grounded (y=%.2f floor=%s)" % [chapter_key, main.player.global_position.y, main.player.is_on_floor()])
		await _solve_puzzles(main, chapter_key)
		for door_value: Variant in main.doors:
			var door := door_value as StationDoor
			if door != null and not door.requires.is_empty():
				check(door.is_open == GameState.is_solved(door.requires), "gameplay: %s door state follows puzzle" % door.door_id)
		if chapter_index < 2:
			var exit_trigger := _find_exit_trigger(main)
			check(exit_trigger != null, "gameplay: %s has a transition trigger" % chapter_key)
			if exit_trigger != null:
				main.player.global_position = Vector3(exit_trigger.global_position.x, 1.4, 0.0)
				await get_tree().physics_frame
				await get_tree().process_frame
				await get_tree().create_timer(1.1).timeout
				check(GameState.chapter_id == "chapter-%d" % (chapter_index + 2), "gameplay: %s transitions forward" % chapter_key)
		else:
			var finale := _find_interactable(main, "finale")
			check(finale != null, "gameplay: finale interactable exists")
			if finale != null:
				main._on_interact(finale)
				await get_tree().process_frame
				var choice_panel := _find_dialogue(main.hud)
				check(choice_panel != null, "gameplay: finale opens ending dialogue")
				check(choice_panel._options.size() == 3, "gameplay: finale offers three endings")
				if choice_panel != null:
					choice_panel._advance()
					choice_panel._advance()
					await get_tree().process_frame
					check(choice_panel._choices.get_child_count() == 3, "gameplay: ending choices are clickable buttons")
					choice_panel._choose(0)
					await get_tree().process_frame
					var endings: Array = GameState.game_info.get("endings", [])
					check(GameState.ending == str((endings[0] as Dictionary).get("id", "")), "gameplay: first ending selected through UI")
					check(bool(GameState.get_flag("ending_" + GameState.ending, false)), "gameplay: ending flag written")
					check(SaveManager.has_save(SaveManager.AUTOSAVE), "gameplay: ending autosaved")
					for ending_index in range(1, endings.size()):
						var ending_data: Dictionary = endings[ending_index]
						main._on_ending_choice(ending_index)
						await get_tree().process_frame
						check(GameState.ending == str(ending_data.get("id", "")), "gameplay: ending %d selectable" % ending_index)

	main._clear_game()
	remove_child(main)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_093_regressions(main: Node3D) -> void:
	var player: Player = main.player
	var sprite: Sprite3D = player._sprite
	var foot_row := _sprite_foot_row(sprite)
	if foot_row >= 0:
		var frame_h := float(sprite.texture.get_height())
		var foot_world := player.global_position.y + sprite.position.y + (frame_h * 0.5 - float(foot_row)) * sprite.pixel_size
		check(absf(foot_world - (player.global_position.y + 0.1)) < 0.03, "physics: sprite feet align with the capsule foot")
	else:
		check(false, "physics: sprite foot row is readable")
	check(sprite.pixel_size <= 0.01, "physics: character sprite is scaled to capsule height")
	var lowest_foot := INF
	for key: String in player._strips.keys():
		var texture: Texture2D = player._strips[key]
		var frame_count := int(player.ANIMS[key]["frames"])
		for frame in frame_count:
			var row := _texture_foot_row(texture, frame, frame_count)
			if row >= 0:
				var foot_y := player.global_position.y + sprite.position.y + (float(texture.get_height()) * 0.5 - float(row)) * sprite.pixel_size
				lowest_foot = minf(lowest_foot, foot_y)
	check(lowest_foot > -0.002, "physics: no sprite animation frame sinks below the floor")

	# Jump and walk across the chapter's room seams without losing the floor.
	var lowest := player.global_position.y
	var lost_floor := false
	Input.action_press("move_right")
	for i in 150:
		await get_tree().physics_frame
		lowest = minf(lowest, player.global_position.y)
		if player.global_position.y < -0.5:
			lost_floor = true
		if i % 50 == 0 and player.is_on_floor():
			Input.action_press("jump")
			await get_tree().physics_frame
			Input.action_release("jump")
	Input.action_release("move_right")
	await get_tree().create_timer(0.9).timeout
	check(not lost_floor and lowest > -0.5, "physics: walking and jumping never drop below the floor")
	check(player.is_on_floor(), "physics: player lands after jump input")

	for seam_x in [-12.01, 0.0, 11.99]:
		player.global_position = Vector3(seam_x, 1.4, 0.0)
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.45).timeout
		check(player.is_on_floor() and player.global_position.y > -0.5, "physics: floor holds at seam %.2f" % seam_x)

	var hud: HUD = main.hud
	hud.show_chapter_card("INTRO", "TEST")
	await get_tree().process_frame
	hud.open_pause()
	await get_tree().create_timer(0.9).timeout
	check(hud._chapter_card.modulate.a < 0.01, "pause: chapter intro cannot fade in behind the dimmer")
	check(get_tree().paused and hud.is_paused(), "pause: opens and pauses the tree")
	check(hud._overlay_host.mouse_filter == Control.MOUSE_FILTER_IGNORE, "pause: empty overlay host does not eat pointer input")
	var resume: Button = hud._pause_resume
	if DisplayServer.get_name() == "headless":
		# Headless has no pointer dispatch; the windowed run exercises the click path.
		resume.pressed.emit()
		await get_tree().process_frame
		check(not get_tree().paused and not hud.is_paused(), "pause: Resume button resumes the game")
	else:
		var center := resume.get_global_rect().get_center()
		var window_size := Vector2(DisplayServer.window_get_size())
		var ui_scale := window_size / hud._root.size if window_size.x > 0.0 and hud._root.size.x > 0.0 else Vector2.ONE
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = center * ui_scale
		Input.parse_input_event(click)
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.pressed = false
		release.position = center * ui_scale
		Input.parse_input_event(release)
		await get_tree().process_frame
		await get_tree().process_frame
		check(not get_tree().paused and not hud.is_paused(), "pause: Resume accepts a real pointer click")

	hud.open_pause()
	await get_tree().process_frame
	hud.open_settings()
	await get_tree().process_frame
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().paused and hud.is_paused(), "pause: Escape from settings keeps the game paused")
	check(hud._overlay_host.get_child_count() == 0, "pause: Escape closes the settings overlay first")
	check(get_viewport().gui_get_focus_owner() == hud._pause_settings, "pause: focus returns to Settings after closing it")
	hud.close_pause()
	await get_tree().process_frame

	var was_input_locked := player.input_locked
	player.input_locked = true
	var host: PuzzleHost = hud.show_puzzle(GameState.puzzle("power-routing"))
	await get_tree().process_frame
	await get_tree().process_frame
	var panel := _find_panel(host)
	var goal := _find_label_prefix(host, Loc.t("puzzle.goal").to_upper())
	check(goal != null and goal.size.y >= 20.0, "puzzle UI: goal line has enough height to render")
	if panel != null:
		check(panel.size.y + 0.5 >= panel.get_combined_minimum_size().y, "puzzle UI: panel is at least its combined minimum height")
		check(panel.get_global_rect().end.y <= host.size.y + 0.5, "puzzle UI: panel fits the logical viewport")
	var grid := host.puzzle as RotateGridPuzzle
	if grid != null and not grid._tiles.is_empty():
		var tile: RotateGridPuzzle.PipeTile = grid._tiles[0]
		tile.grab_focus()
		await get_tree().process_frame
		check(tile.has_focus(), "puzzle UI: rotate-grid tile can take keyboard focus")
		var before := tile.rot
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.physical_keycode = KEY_ENTER
		key.pressed = true
		Input.parse_input_event(key)
		await get_tree().process_frame
		await get_tree().process_frame
		check(tile.rot == (before + 1) % 4, "puzzle UI: focused rotate-grid tile responds to Enter")
		key.pressed = false
		Input.parse_input_event(key)
		var right := InputEventKey.new()
		right.keycode = KEY_RIGHT
		right.physical_keycode = KEY_RIGHT
		right.pressed = true
		Input.parse_input_event(right)
		await get_tree().process_frame
		await get_tree().process_frame
		var focused := get_viewport().gui_get_focus_owner()
		check(focused == grid._tiles[1], "puzzle UI: arrow keys move focus across rotate-grid tiles")
		if focused is RotateGridPuzzle.PipeTile:
			var second := focused as RotateGridPuzzle.PipeTile
			var second_before := second.rot
			var joy := InputEventJoypadButton.new()
			joy.device = 0
			joy.button_index = JOY_BUTTON_A
			joy.pressed = true
			Input.parse_input_event(joy)
			await get_tree().process_frame
			await get_tree().process_frame
			check(second.rot == (second_before + 1) % 4, "puzzle UI: focused tile responds to gamepad accept")
			joy.pressed = false
			Input.parse_input_event(joy)
		right.pressed = false
		Input.parse_input_event(right)
	else:
		check(false, "puzzle UI: rotate-grid tiles are present")
	# Let the synthetic press/release events drain before gameplay resumes.
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("jump")
	Input.action_release("move_right")
	host._close()
	player.input_locked = was_input_locked
	await get_tree().process_frame
	await get_tree().process_frame


func _wait_for_ground(player: Player) -> void:
	for i in 150:
		if player.is_on_floor():
			return
		await get_tree().physics_frame


func _sprite_foot_row(sprite: Sprite3D) -> int:
	return _texture_foot_row(sprite.texture, sprite.frame, sprite.hframes)


func _texture_foot_row(texture: Texture2D, frame: int, hframes: int) -> int:
	var img: Image = texture.get_image()
	var frame_width := img.get_width() / maxi(1, hframes)
	var frame_x := (frame % hframes) * frame_width
	for y in range(img.get_height() - 1, -1, -1):
		for x in range(frame_x, frame_x + frame_width):
			if img.get_pixel(x, y).a > 0.05:
				return y
	return -1


func _find_panel(root: Node) -> PanelContainer:
	if root is PanelContainer:
		return root as PanelContainer
	for child in root.get_children():
		var found := _find_panel(child)
		if found != null:
			return found
	return null


func _find_label_prefix(root: Node, prefix: String) -> Label:
	if root is Label and (root as Label).text.begins_with(prefix):
		return root as Label
	for child in root.get_children():
		var found := _find_label_prefix(child, prefix)
		if found != null:
			return found
	return null


func _find_button(node: Node, text_value: String) -> Button:
	if node is Button and (node as Button).text == text_value:
		return node as Button
	for child: Node in node.get_children():
		var found := _find_button(child, text_value)
		if found != null:
			return found
	return null


func _find_confirmation(node: Node) -> ConfirmationDialog:
	if node is ConfirmationDialog:
		return node as ConfirmationDialog
	for child: Node in node.get_children():
		var found := _find_confirmation(child)
		if found != null:
			return found
	return null


func _test_menu_delete_confirmation() -> void:
	GameState.new_game()
	check(SaveManager.save_game(1), "menu delete: fixture save writes")
	var menu := MainMenu.new()
	add_child(menu)
	await get_tree().process_frame
	menu.open_load_panel()
	await get_tree().process_frame
	var delete_button := _find_button(menu, "×")
	check(delete_button != null, "menu delete: slot has a delete control")
	if delete_button != null:
		delete_button.pressed.emit()
		await get_tree().process_frame
		check(SaveManager.has_save(1), "menu delete: first click asks instead of deleting")
		var dialog := _find_confirmation(menu)
		check(dialog != null, "menu delete: confirmation dialog is shown")
		if dialog != null:
			dialog.confirmed.emit()
			await get_tree().process_frame
			check(not SaveManager.has_save(1), "menu delete: confirmed click deletes the slot")
	menu.queue_free()
	await get_tree().process_frame
	SaveManager.delete_slot(1)


func _find_interactable(main: Node3D, kind: String) -> Interactable:
	for node_value: Variant in main.interactables:
		var node := node_value as Interactable
		if node != null and node.kind == kind:
			return node
	return null


func _find_exit_trigger(main: Node3D) -> TriggerArea:
	for trigger_value: Variant in main.triggers:
		var trigger := trigger_value as TriggerArea
		if trigger != null and not str(trigger.data.get("next", "")).is_empty():
			return trigger
	return null


func _find_puzzle_host(hud: HUD) -> PuzzleHost:
	for child: Node in hud._overlay_host.get_children():
		if child is PuzzleHost:
			return child as PuzzleHost
	return null


func _find_dialogue(hud: HUD) -> DialoguePanel:
	for child: Node in hud._overlay_host.get_children():
		if child is DialoguePanel:
			return child as DialoguePanel
	return null


func _solve_puzzles(main: Node3D, chapter_key: String) -> void:
	var puzzle_count := 0
	for node_value: Variant in main.interactables:
		var node := node_value as Interactable
		if node == null or node.kind != "puzzle":
			continue
		puzzle_count += 1
		var puzzle_id := str(node.payload.get("puzzle", ""))
		main._on_interact(node)
		await get_tree().process_frame
		var host := _find_puzzle_host(main.hud)
		check(host != null, "gameplay: %s puzzle host opens" % puzzle_id)
		if host == null:
			continue
		check(host.size.x >= 640.0 and host.size.y >= 360.0, "gameplay: %s puzzle host fills the viewport" % puzzle_id)
		check(host.puzzle != null, "gameplay: %s mechanic instantiated" % puzzle_id)
		if host.puzzle != null:
			host.puzzle.mark_solved()
			await get_tree().process_frame
			check(GameState.is_solved(puzzle_id), "gameplay: %s recorded solved" % puzzle_id)
			await get_tree().create_timer(1.25).timeout
	check(puzzle_count >= 2, "gameplay: %s has multiple puzzles" % chapter_key)


func _test_save_failures() -> void:
	GameState.new_game()
	GameState.set_flag("save-a", true)
	check(SaveManager.save_game(0, {"label": "A"}), "save failure suite: first save")
	GameState.set_flag("save-b", true)
	check(SaveManager.save_game(0, {"label": "B"}), "save failure suite: second save")
	check(FileAccess.file_exists(SaveManager.backup_path(0)), "save failure suite: previous save backed up")

	var backup_data := _read_json(SaveManager.backup_path(0))
	check(not backup_data.is_empty(), "save failure suite: backup parses")
	check(bool((backup_data.get("flags", {}) as Dictionary).get("save-a", false)), "save failure suite: backup holds previous state")
	check(not bool((backup_data.get("flags", {}) as Dictionary).get("save-b", false)), "save failure suite: backup is not the new save")

	_write_text(SaveManager.slot_path(0), "{corrupt")
	GameState.new_game()
	check(SaveManager.load_game(0), "save failure suite: corrupt primary recovers from backup")
	check(bool(GameState.get_flag("save-a", false)), "save failure suite: recovered state is previous save")
	check(not bool(GameState.get_flag("save-b", false)), "save failure suite: corrupt new state rejected")
	check(not _read_json(SaveManager.slot_path(0)).is_empty(), "save failure suite: primary repaired from backup")

	GameState.set_flag("save-c", true)
	check(SaveManager.save_game(0, {"label": "C"}), "save failure suite: third save")
	DirAccess.remove_absolute(SaveManager.slot_path(0))
	GameState.new_game()
	check(SaveManager.load_game(0), "save failure suite: missing primary recovers from backup")
	check(bool(GameState.get_flag("save-a", false)), "save failure suite: missing primary uses last backup")

	_write_text(SaveManager.slot_path(0), "{corrupt")
	_write_text(SaveManager.backup_path(0), "{corrupt")
	GameState.new_game()
	check(not SaveManager.load_game(0), "save failure suite: two corrupt files fail closed")
	check(GameState.solved_puzzles.is_empty() and GameState.chapter_id == "chapter-1", "save failure suite: failed load leaves state unchanged")
	check(not SaveManager.has_save(0), "save failure suite: corrupt save is not advertised")

	check(SaveManager.delete_slot(0), "save failure suite: corrupt slot can be deleted")
	check(not FileAccess.file_exists(SaveManager.slot_path(0)) and not FileAccess.file_exists(SaveManager.backup_path(0)), "save failure suite: delete removes primary and backup")
	check(not SaveManager.save_game(99), "save failure suite: invalid slot rejected")

	var blocked := "user://blocked_save_root"
	DirAccess.remove_absolute(blocked)
	var blocker := FileAccess.open(blocked, FileAccess.WRITE)
	if blocker != null:
		blocker.store_string("not a directory")
		blocker.close()
	var previous_root := SaveManager.save_root
	SaveManager.save_root = blocked
	check(not SaveManager.save_game(0), "save failure suite: unwritable root fails without crashing")
	SaveManager.save_root = previous_root
	DirAccess.remove_absolute(blocked)

	var old_save := GameState.to_dict()
	old_save["version"] = 2
	old_save.erase("visited_locations")
	_write_text(SaveManager.slot_path(1), JSON.stringify(old_save))
	GameState.new_game()
	check(SaveManager.load_game(1), "save failure suite: version 2 save loads")
	check(GameState.visited_locations.is_empty(), "save failure suite: old missing fields default safely")
	check(SaveManager.delete_slot(1), "save failure suite: old save cleanup")

	var malformed := GameState.to_dict()
	malformed["solved_puzzles"] = "not-an-array"
	_write_text(SaveManager.slot_path(1), JSON.stringify(malformed))
	GameState.new_game()
	check(not SaveManager.load_game(1), "save failure suite: malformed field rejected")
	check(SaveManager.delete_slot(1), "save failure suite: malformed save cleanup")


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _clear_test_saves() -> void:
	var dir := DirAccess.open(TEST_SAVE_ROOT)
	if dir != null:
		for name: String in dir.get_files():
			dir.remove(name)
	DirAccess.remove_absolute(TEST_SAVE_ROOT)


func _finish_suite() -> void:
	AudioManager.shutdown()
	await get_tree().create_timer(0.4).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	_clear_test_saves()
	SaveManager.save_root = _original_save_root
	if GameState.language != _original_language:
		GameState.set_language(_original_language)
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
	check(GameState.text({"ru": "С‚РµСЃС‚", "en": "test"}) == "С‚РµСЃС‚", "text() returns active language")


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
	var puzzle_keys := [
		"puzzle.power_in", "puzzle.airlock_bus", "puzzle.rotate_hint", "puzzle.power_offline",
		"puzzle.current", "puzzle.channels_in_range", "puzzle.bands_aligned", "puzzle.replay_fragment",
		"puzzle.watch", "puzzle.your_turn", "puzzle.repeat_symbols", "puzzle.fragment_slipped",
		"puzzle.sync", "puzzle.locked_count", "puzzle.phase_drift", "puzzle.valve_hint",
		"puzzle.open", "puzzle.shut", "puzzle.rows_open", "puzzle.rings_aligned", "puzzle.ring_hint",
	]
	var unresolved: Array[String] = []
	for key: String in puzzle_keys:
		if not Loc.has(key):
			unresolved.append(key)
	check(unresolved.is_empty(), "all puzzle UI strings are localized")
	check(Loc.t("puzzle.channels_in_range", [2]).find("2") >= 0, "puzzle status argument substitution")


func _test_input_bindings() -> void:
	var action := "jump"
	var original: Array[InputEvent] = []
	for event: InputEvent in InputMap.action_get_events(action):
		original.append(event)
	SettingsPanel.replace_joypad_binding(action, JOY_BUTTON_B)
	SettingsPanel.replace_joypad_binding(action, JOY_BUTTON_A)
	var joy_buttons: Array[int] = []
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			joy_buttons.append(int((event as InputEventJoypadButton).button_index))
	check(joy_buttons.size() == 1 and joy_buttons[0] == JOY_BUTTON_A, "joypad rebind replaces the previous button")

	var settings_path := GameState.SETTINGS_PATH
	var had_settings := FileAccess.file_exists(settings_path)
	var original_file: PackedByteArray = FileAccess.get_file_as_bytes(settings_path) if had_settings else PackedByteArray()
	var original_settings := GameState.settings.duplicate(true)
	var original_language := GameState.language
	InputMap.action_erase_events(action)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = KEY_F
	InputMap.action_add_event(action, key_event)
	SettingsPanel.replace_joypad_binding(action, JOY_BUTTON_A)
	var panel := SettingsPanel.new()
	panel._save_bindings()
	panel.free()
	GameState.save_settings()
	var saved := ConfigFile.new()
	var load_error := saved.load(settings_path)
	check(load_error == OK and saved.has_section("bindings"), "settings survive a binding save")
	check(load_error == OK and int(saved.get_value("joy_bindings", action, -1)) == JOY_BUTTON_A, "gamepad binding is stored")
	InputMap.load_from_project_settings()
	SettingsPanel.apply_saved_bindings()
	var reapplied_key := false
	var reapplied_joy := false
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey and int((event as InputEventKey).physical_keycode) == KEY_F:
			reapplied_key = true
		if event is InputEventJoypadButton and int((event as InputEventJoypadButton).button_index) == JOY_BUTTON_A:
			reapplied_joy = true
	check(reapplied_key, "saved keyboard binding reapplies")
	check(reapplied_joy, "saved gamepad binding reapplies")

	if had_settings:
		var file := FileAccess.open(settings_path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(original_file)
			file.close()
	else:
		DirAccess.remove_absolute(settings_path)
	GameState.settings = original_settings
	GameState.language = original_language
	InputMap.load_from_project_settings()
	for event: InputEvent in original:
		InputMap.action_erase_events(action)
	for event: InputEvent in original:
		InputMap.action_add_event(action, event)


func _test_save_roundtrip() -> void:
	GameState.new_game()
	GameState.set_language("ru")
	GameState.collect_artifact("crew-tag-falk")
	GameState.mark_solved("power-routing")
	GameState.mark_log_read("log-01")
	GameState.play_time = 123.5
	GameState.set_flag("unit_test", true)
	check(SaveManager.save_game(2, {"label": "unit-test", "chapter_id": "chapter-3", "solved_puzzles": []}), "save writes slot 2")
	check(SaveManager.has_save(2), "slot 2 exists on disk")
	GameState.new_game()
	check(SaveManager.load_game(2), "save loads slot 2")
	check(GameState.chapter_id == "chapter-1", "extra save fields cannot override progress")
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
		var channel_texts: Array[String] = []
		for label_value in light.find_children("*", "Label", true, false):
			channel_texts.append((label_value as Label).text)
		check(not channel_texts.has("R  R") and not channel_texts.has("G  G") and not channel_texts.has("B  B"), "light-mix channel headers do not duplicate labels")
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
		timing.reset_puzzle()
		timing._process(0.25)
		check(absf(timing._elapsed - 0.25) < 0.02, "timing puzzle advances from frame delta, not wall clock")
		timing.reset_puzzle()
		check(timing._elapsed == 0.0, "timing puzzle reset rewinds the phase")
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
	var trigger_ids := {}
	var duplicate_trigger := false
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
			var trigger := trigger_value as TriggerArea
			var trigger_id := str(trigger.data.get("id", ""))
			if trigger_ids.has(trigger_id):
				duplicate_trigger = true
			trigger_ids[trigger_id] = true
			if not str(trigger.data.get("next", "")).is_empty():
				has_exit = true
		check(has_exit or chapter_key == "chapter-3", "%s has a chapter transition" % chapter_key)
		var kinds := {}
		for item_value: Variant in builder.interactables:
			kinds[(item_value as Interactable).kind] = true
		check(kinds.has("puzzle"), "%s contains a puzzle console" % chapter_key)
		world.free()
	check(not duplicate_trigger, "level trigger ids are unique across chapters")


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
