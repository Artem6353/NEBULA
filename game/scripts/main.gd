extends Node3D
## Application shell: menus, chapter loading, world wiring, progression and endings.

const LEVEL_DIR := "res://data/levels/"

var world: Node3D
var hud: HUD
var player: Player
var camera: CameraRig
var level: Dictionary = {}
var doors: Array = []
var interactables: Array = []
var triggers: Array = []
var nearest: Interactable = null
var menu_layer: CanvasLayer
var menu: MainMenu
var _loading := false


func _ready() -> void:
	Router.register_main(self)
	SettingsPanel.apply_saved_bindings()
	AudioManager.play_ambience("amb_ring")
	show_menu()


func _process(delta: float) -> void:
	if player == null or hud == null:
		return
	if get_tree().paused:
		return
	if not hud.has_overlay():
		GameState.play_time += delta
	hud.set_charges(player.charges, player.max_charges)
	_update_nearest()


func _update_nearest() -> void:
	var best: Interactable = null
	var best_distance := 3.2
	for node_value: Variant in interactables:
		if not (node_value is Interactable):
			continue
		var node: Interactable = node_value
		if not is_instance_valid(node) or not node.is_revealed():
			continue
		var offset := node.global_position - player.global_position
		if absf(offset.y) > 2.8:
			continue
		var distance := absf(offset.x)
		if distance < best_distance:
			best_distance = distance
			best = node
	if best != nearest:
		nearest = best
		if hud:
			hud.set_prompt(_prompt_for(nearest) if nearest != null else "")


func _prompt_for(node: Interactable) -> String:
	var label := Loc.t("hud.interact")
	match node.kind:
		"terminal":
			label = GameState.text(GameState.log_entry(str(node.payload.get("log", ""))).get("title", {}))
		"artifact":
			label = GameState.text(GameState.artifact(str(node.payload.get("artifact", ""))).get("name", {}))
		"puzzle":
			label = GameState.text(GameState.puzzle(str(node.payload.get("puzzle", ""))).get("title", {}))
		"echo_node":
			label = Loc.t("hud.recharge")
		"finale":
			label = Loc.t("hud.finale")
	return "[%s] %s" % [_key_hint("interact"), label]


func _key_hint(action: String) -> String:
	var events := InputMap.action_get_events(action)
	for event: InputEvent in events:
		if event is InputEventKey:
			return OS.get_keycode_string((event as InputEventKey).physical_keycode)
		if event is InputEventJoypadButton:
			return "PAD"
	return "E"


func show_menu() -> void:
	_clear_game()
	get_tree().paused = false
	if menu_layer != null and is_instance_valid(menu_layer):
		menu_layer.queue_free()
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 5
	add_child(menu_layer)
	menu = MainMenu.new()
	menu_layer.add_child(menu)
	menu.new_game_requested.connect(_start_new_game)
	menu.continue_requested.connect(_continue_game)
	menu.load_requested.connect(_load_slot)
	menu.quit_requested.connect(_quit_game)
	AudioManager.play_ambience("amb_ring")


func _clear_menu() -> void:
	if menu_layer != null and is_instance_valid(menu_layer):
		menu_layer.queue_free()
	menu_layer = null
	menu = null


func _start_new_game() -> void:
	_clear_menu()
	GameState.new_game()
	load_chapter("chapter-1")


func _continue_game() -> void:
	if SaveManager.load_game(SaveManager.AUTOSAVE):
		_clear_menu()
		load_chapter(GameState.chapter_id)
	else:
		_start_new_game()


func _load_slot(slot: int) -> void:
	if SaveManager.load_game(slot):
		_clear_menu()
		load_chapter(GameState.chapter_id)


func _quit_game() -> void:
	GameState.save_settings()
	AudioManager.shutdown()
	# Give the audio server one mix to release stopped playbacks before exit.
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()


func _clear_game() -> void:
	for node_value: Node in [world, player, camera, hud]:
		if node_value != null and is_instance_valid(node_value):
			if node_value.get_parent() != null:
				node_value.get_parent().remove_child(node_value)
			node_value.queue_free()
	world = null
	player = null
	camera = null
	hud = null
	nearest = null
	interactables.clear()
	doors.clear()
	triggers.clear()
	level = {}


func load_chapter(chapter_key: String) -> void:
	if _loading:
		return
	_loading = true
	var path := LEVEL_DIR + chapter_key + ".json"
	if not FileAccess.file_exists(path):
		push_error("Missing level: " + path)
		_loading = false
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		push_error("Broken level JSON: " + path)
		_loading = false
		return
	_clear_game()
	level = parsed as Dictionary
	GameState.chapter_id = chapter_key
	GameState.checkpoint_id = chapter_key
	var builder := LevelBuilder.new()
	world = builder.build(level)
	add_child(world)
	doors = builder.doors
	interactables = builder.interactables
	triggers = builder.triggers
	for trigger_value: Variant in triggers:
		(trigger_value as TriggerArea).fired.connect(_on_trigger)
	for item_value: Variant in interactables:
		(item_value as Interactable).activated.connect(_on_interact)
	_spawn_player()
	_spawn_camera()
	_build_hud()
	_enter_chapter(chapter_key)
	_loading = false


func _spawn_player() -> void:
	var spawn: Dictionary = level.get("spawn", {}) as Dictionary
	player = Player.new()
	player.name = "Player"
	player.position = Vector3(float(spawn.get("x", 0.0)), float(spawn.get("y", 1.1)), 0.0)
	add_child(player)
	player.interact_pressed.connect(_on_interact_input)
	player.pulse_used.connect(_on_pulse)
	player.pulse_empty.connect(_on_pulse_empty)


func _spawn_camera() -> void:
	var camera_data: Dictionary = level.get("camera", {}) as Dictionary
	camera = CameraRig.new()
	add_child(camera)
	camera.setup(player, float(camera_data.get("height", 3.4)), float(camera_data.get("distance", 13.0)))
	camera.current = true


func _build_hud() -> void:
	hud = HUD.new()
	add_child(hud)
	hud.save_requested.connect(_on_save_requested)
	hud.menu_requested.connect(_on_menu_requested)


func _enter_chapter(chapter_key: String) -> void:
	var chapter := GameState.chapter(chapter_key)
	var chapter_title := GameState.text(chapter.get("name", level.get("title", {})))
	var chapter_subtitle := GameState.text(level.get("subtitle", {}))
	hud.show_chapter_card(chapter_title, chapter_subtitle)
	hud.set_objective(GameState.text(level.get("objective", {})))
	hud.fade_in(1.0)
	AudioManager.play_ambience(str(level.get("ambience", "amb_ring")))
	for location_value: Variant in chapter.get("locations", []):
		GameState.visit(str(location_value))
	SaveManager.save_game(SaveManager.AUTOSAVE, {"label": chapter_key})
func _unhandled_input(event: InputEvent) -> void:
	if player == null or hud == null or get_tree().paused:
		return
	if event.is_action_pressed("journal") or event.is_action_pressed("inventory"):
		if hud.has_overlay():
			return
		player.input_locked = true
		var panel := hud.open_journal()
		panel.closed.connect(_on_overlay_closed)
		get_viewport().set_input_as_handled()


func _on_overlay_closed() -> void:
	await get_tree().process_frame
	if player != null and hud != null and not hud.has_overlay():
		player.input_locked = false


func _on_interact_input() -> void:
	if hud == null or hud.has_overlay() or hud.is_paused():
		return
	if nearest != null and is_instance_valid(nearest):
		nearest.activate()


func _on_interact(node: Interactable) -> void:
	match node.kind:
		"terminal":
			_read_terminal(node)
		"artifact":
			_collect_artifact(node)
		"puzzle":
			_open_puzzle(node)
		"echo_node":
			_recharge_echo(node)
		"finale":
			_open_finale()


func _read_terminal(node: Interactable) -> void:
	var log_id := str(node.payload.get("log", ""))
	var entry := GameState.log_entry(log_id)
	if entry.is_empty():
		return
	GameState.mark_log_read(log_id)
	if player != null:
		player.input_locked = true
	var speaker := GameState.text(entry.get("speaker", {}))
	var date := GameState.text(entry.get("date", {}))
	var body := GameState.text(entry.get("body", {}))
	var panel := hud.show_dialogue("%s · %s" % [speaker, date], [body])
	panel.finished.connect(_on_overlay_closed)
	AudioManager.play_sfx("sfx_dialogue", "UI")
	SaveManager.save_game(SaveManager.AUTOSAVE, {"label": GameState.chapter_id})


func _collect_artifact(node: Interactable) -> void:
	var artifact_id := str(node.payload.get("artifact", ""))
	var entry := GameState.artifact(artifact_id)
	if entry.is_empty():
		return
	GameState.collect_artifact(artifact_id)
	AudioManager.play_sfx("sfx_pickup", "UI")
	hud.notify(Loc.t("hud.artifact") + ": " + GameState.text(entry.get("name", {})), UITheme.CYAN)
	interactables.erase(node)
	nearest = null
	hud.set_prompt("")
	SaveManager.save_game(SaveManager.AUTOSAVE, {"label": GameState.chapter_id})
	node.queue_free()


func _open_puzzle(node: Interactable) -> void:
	var puzzle_id := str(node.payload.get("puzzle", ""))
	var puzzle_data := GameState.puzzle(puzzle_id)
	if puzzle_data.is_empty():
		puzzle_data = {
			"id": puzzle_id,
			"chapter": GameState.chapter_id,
			"mechanic": str(node.payload.get("mechanic", "sliders")),
			"title": {"en": puzzle_id, "ru": puzzle_id},
			"brief": {"en": "", "ru": ""},
			"hint": {"en": "", "ru": ""},
			"config": {},
		}
	if player != null:
		player.input_locked = true
	hud.set_prompt("")
	var host := hud.show_puzzle(puzzle_data)
	host.solved.connect(_on_puzzle_solved)
	host.closed.connect(_on_overlay_closed)


func _on_puzzle_solved(puzzle_id: String) -> void:
	for door_value: Variant in doors:
		var door: StationDoor = door_value as StationDoor
		if door != null and door.requires == puzzle_id:
			door.try_open()
			AudioManager.play_sfx("sfx_door", "SFX")
	hud.notify(Loc.t("hud.solved"), UITheme.CYAN)
	SaveManager.save_game(SaveManager.AUTOSAVE, {"label": GameState.chapter_id})


func _recharge_echo(_node: Interactable) -> void:
	if player == null:
		return
	player.recharge()
	AudioManager.play_sfx("sfx_pickup", "UI", 1.25)
	hud.notify(Loc.t("hud.recharged"), UITheme.CYAN)


func _on_pulse(origin: Vector3, radius: float) -> void:
	if camera != null and not bool(GameState.settings.get("reduced_motion", false)):
		camera.shake(0.35)
	var revealed := 0
	for node_value: Variant in interactables:
		var node: Interactable = node_value as Interactable
		if node == null or not is_instance_valid(node):
			continue
		if node.global_position.distance_to(origin) <= radius:
			node.reveal_for_echo(Interactable.ECHO_REVEAL_SECONDS)
			revealed += 1
	if revealed > 0 and hud != null:
		hud.notify(Loc.t("hud.echo_found", [revealed]), UITheme.CYAN)
	_spawn_pulse_ring(origin, radius)


func _on_pulse_empty() -> void:
	if camera != null and not bool(GameState.settings.get("reduced_motion", false)):
		camera.shake(0.2)
	if hud != null:
		hud.notify(Loc.t("hud.no_charge"), UITheme.CORAL)


func _spawn_pulse_ring(origin: Vector3, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 8
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.39, 0.84, 0.77, 0.9)
	mat.emission_enabled = true
	mat.emission = Color(0.39, 0.84, 0.77)
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.rotation_degrees = Vector3(90, 0, 0)
	ring.position = origin + Vector3(0, 1.0, 0.3)
	add_child(ring)
	if bool(GameState.settings.get("reduced_motion", false)):
		ring.scale = Vector3.ONE * radius
		ring.transparency = 0.35
		get_tree().create_timer(0.55).timeout.connect(ring.queue_free)
		return
	var tween := create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * radius, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "transparency", 1.0, 0.85)
	tween.tween_callback(ring.queue_free).set_delay(0.9)


func _on_trigger(data: Dictionary) -> void:
	var text_value := GameState.text(data.get("text", {}))
	if not text_value.is_empty() and hud != null:
		hud.notify(text_value, UITheme.AMBER if str(data.get("style", "note")) == "chapter" else UITheme.CYAN)
	var next_id := str(data.get("next", ""))
	if not next_id.is_empty():
		_transition_to(next_id)


func _transition_to(chapter_key: String) -> void:
	if _loading:
		return
	if player != null:
		player.input_locked = true
	if hud != null:
		hud.fade_out(0.5)
	AudioManager.play_sfx("sfx_door", "SFX")
	await get_tree().create_timer(0.6).timeout
	load_chapter(chapter_key)


func _open_finale() -> void:
	if player != null:
		player.input_locked = true
	hud.set_prompt("")
	var endings: Array = GameState.game_info.get("endings", [])
	var options: Array = []
	for ending_value: Variant in endings:
		var ending_data: Dictionary = ending_value
		options.append({"label": GameState.text(ending_data.get("name", {})), "id": str(ending_data.get("id", ""))})
	var lines := [Loc.t("finale.ar1"), Loc.t("finale.ar2"), Loc.t("finale.ar3")]
	var panel := hud.show_dialogue("ARIA", lines, options)
	panel.choice_selected.connect(_on_ending_choice)


func _on_ending_choice(index: int) -> void:
	var endings: Array = GameState.game_info.get("endings", [])
	if index < 0 or index >= endings.size():
		return
	var ending_data: Dictionary = endings[index]
	var ending_key := str(ending_data.get("id", ""))
	GameState.ending = ending_key
	GameState.set_flag("ending_" + ending_key, true)
	SaveManager.save_game(SaveManager.AUTOSAVE, {"label": "ending-" + ending_key})
	AudioManager.play_sfx("sfx_solve", "UI")
	hud.show_ending(ending_key, GameState.text(ending_data.get("name", {})), GameState.text(ending_data.get("body", {})))


func _on_save_requested() -> void:
	SaveManager.save_game(0, {"label": GameState.chapter_id})
	if hud != null:
		hud.notify(Loc.t("hud.saved"), UITheme.CYAN)


func _on_menu_requested() -> void:
	if hud != null:
		SaveManager.save_game(SaveManager.AUTOSAVE, {"label": GameState.chapter_id})
	show_menu()
