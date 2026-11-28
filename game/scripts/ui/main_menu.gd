class_name MainMenu
extends Control
## Title screen: continue, new run, slot loading, settings and credits.

signal new_game_requested
signal continue_requested
signal load_requested(slot: int)
signal quit_requested

var _overlay: Control
var _first_button: Button


func _ready() -> void:
	theme = UITheme.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_background()
	_build_content()
	if _first_button and not _first_button.disabled:
		_first_button.grab_focus()


func _build_background() -> void:
	var background := ColorRect.new()
	background.color = Color("#05080f")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var art_path := "res://assets/textures/locations/observation-deck.png"
	if ResourceLoader.exists(art_path):
		var texture := TextureRect.new()
		texture.texture = load(art_path)
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		texture.modulate = Color(1, 1, 1, 0.6)
		add_child(texture)
	var scrim := ColorRect.new()
	scrim.color = Color(0.01, 0.02, 0.04, 0.55)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)
	var left_scrim := ColorRect.new()
	left_scrim.color = Color(0.01, 0.02, 0.04, 0.72)
	left_scrim.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_scrim.offset_right = 760
	add_child(left_scrim)


func _build_content() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 96)
	margin.add_theme_constant_override("margin_top", 90)
	margin.add_theme_constant_override("margin_bottom", 70)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(column)
	column.add_child(UITheme.mono_label(Loc.t("menu.station"), 14, UITheme.AMBER))
	column.add_child(UITheme.label("NEBULA", 104, UITheme.PAPER))
	column.add_child(UITheme.label(Loc.t("menu.subtitle").to_upper(), 22, UITheme.CYAN))
	var tagline := UITheme.label(Loc.t("menu.tagline"), 17, UITheme.MUTED)
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.custom_minimum_size = Vector2(560, 0)
	column.add_child(tagline)
	column.add_child(UITheme.spacer(34))

	var has_autosave := SaveManager.has_save(SaveManager.AUTOSAVE)
	var continue_button := _menu_button(Loc.t("ui.continue"), _on_continue)
	continue_button.disabled = not has_autosave
	if has_autosave:
		_first_button = continue_button
	column.add_child(continue_button)
	var new_button := _menu_button(Loc.t("ui.new_game"), func() -> void: new_game_requested.emit())
	if _first_button == null:
		_first_button = new_button
	column.add_child(new_button)
	column.add_child(_menu_button(Loc.t("ui.load"), _open_load_panel))
	column.add_child(_menu_button(Loc.t("ui.settings"), _open_settings))
	column.add_child(_menu_button(Loc.t("ui.credits"), _open_credits))
	column.add_child(_menu_button(Loc.t("ui.quit"), func() -> void: quit_requested.emit()))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	column.add_child(UITheme.mono_label("NEBULA %s · GODOT 4.7.2" % str(GameState.game_info.get("version", "0.9.3-rc1")), 12))


func _menu_button(text_value: String, callback: Callable) -> Button:
	var button := UITheme.button(text_value, 380)
	button.custom_minimum_size = Vector2(380, 52)
	button.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_ui", "UI")
		callback.call())
	return button


func _on_continue() -> void:
	continue_requested.emit()


func _open_overlay() -> Control:
	if _overlay and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	return _overlay


func _open_load_panel() -> void:
	open_load_panel()


func open_load_panel() -> void:
	var overlay := _open_overlay()
	var center := overlay.get_node("Center") as CenterContainer
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	column.add_child(UITheme.label(Loc.t("ui.load"), 28, UITheme.CYAN))
	column.add_child(UITheme.mono_label(Loc.t("menu.continue_hint"), 13))
	column.add_child(UITheme.spacer(10))

	for slot in range(SaveManager.SLOT_COUNT):
		var info := SaveManager.slot_info(slot)
		var label := Loc.t("menu.empty_slot")
		if not info.is_empty():
			label = "%s · %s · %s" % [Loc.t("menu.slot", [slot + 1]), str(info.get("chapter", "")), Loc.t("menu.minutes", [int(float(info.get("play_time", 0.0)) / 60.0)])]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var load_button := UITheme.button(label, 560)
		load_button.disabled = info.is_empty()
		var slot_index := slot
		load_button.pressed.connect(func() -> void: _load_slot(slot_index))
		row.add_child(load_button)
		if not info.is_empty():
			var delete_button := UITheme.button("×", 60)
			delete_button.custom_minimum_size = Vector2(60, 46)
			delete_button.tooltip_text = Loc.t("ui.delete")
			var slot_to_delete := slot
			delete_button.pressed.connect(func() -> void: _delete_slot(slot_to_delete))
			row.add_child(delete_button)
		column.add_child(row)

	column.add_child(UITheme.spacer(10))
	var back := UITheme.button(Loc.t("ui.back"), 200)
	back.pressed.connect(func() -> void: _close_overlay())
	column.add_child(back)


func _load_slot(slot: int) -> void:
	load_requested.emit(slot)
	_close_overlay()


func _delete_slot(slot: int) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = Loc.t("ui.delete")
	dialog.dialog_text = Loc.t("menu.delete_confirm", [Loc.t("menu.slot", [slot + 1])])
	dialog.ok_button_text = Loc.t("ui.delete")
	dialog.cancel_button_text = Loc.t("ui.cancel")
	dialog.confirmed.connect(func() -> void:
		SaveManager.delete_slot(slot)
		open_load_panel())
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered()


func _close_overlay() -> void:
	if _overlay and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


func _open_settings() -> void:
	var overlay := _open_overlay()
	var panel := SettingsPanel.new()
	panel.closed.connect(func() -> void: _close_overlay())
	overlay.add_child(panel)


func _open_credits() -> void:
	var overlay := _open_overlay()
	var center := overlay.get_node("Center") as CenterContainer
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	column.add_child(UITheme.label("NEBULA — " + Loc.t("menu.subtitle"), 24, UITheme.CYAN))
	column.add_child(UITheme.label(Loc.t("credits.design"), 16))
	column.add_child(UITheme.label(Loc.t("credits.engine"), 16))
	column.add_child(UITheme.label(Loc.t("credits.audio"), 16))
	column.add_child(UITheme.spacer(12))
	column.add_child(UITheme.mono_label(Loc.t("credits.disclaimer"), 13))
	column.add_child(UITheme.spacer(12))
	var back := UITheme.button(Loc.t("ui.back"), 200)
	back.pressed.connect(func() -> void: _close_overlay())
	column.add_child(back)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _overlay:
		_close_overlay()
		get_viewport().set_input_as_handled()
