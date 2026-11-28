class_name HUD
extends CanvasLayer
## Diegetic heads-up display, pause menu, journal, dialogue and puzzle hosting.

signal resume_requested
signal save_requested
signal menu_requested
signal settings_closed

var _root: Control
var _chapter_card: Control
var _chapter_tween: Tween
var _chapter_title: Label
var _chapter_sub: Label
var _objective: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _charges: Label
var _toasts: VBoxContainer
var _caption: Label
var _caption_serial := 0
var _fade: ColorRect
var _pause_layer: Control
var _pause_resume: Button
var _pause_settings: Button
var _pause_journal: Button
var _overlay_host: Control
var _ending_layer: Control
var _charge_value := 0
var _charge_max := 2
var _ui_scale := 1.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ui_scale = float(GameState.settings.get("text_scale", 1.0))
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.make_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_chapter_card()
	_build_hud()
	_build_fade()
	_build_pause()
	AudioManager.caption_requested.connect(_on_caption_requested)

	_overlay_host = Control.new()
	_overlay_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Empty host must not eat clicks intended for the pause layer below it.
	_overlay_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_overlay_host)


func _fs(size: int) -> int:
	return int(round(float(size) * _ui_scale))


func _build_chapter_card() -> void:
	_chapter_card = Control.new()
	_chapter_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chapter_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_card.modulate = Color(1, 1, 1, 0)
	_root.add_child(_chapter_card)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = -120
	_chapter_card.add_child(center)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	_chapter_title = UITheme.label("", _fs(44), UITheme.CYAN)
	_chapter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_chapter_title)
	_chapter_sub = UITheme.label("", _fs(20), UITheme.MUTED)
	_chapter_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_chapter_sub)


func _build_hud() -> void:
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 36
	top.offset_right = -36
	top.offset_top = 26
	_root.add_child(top)

	var objective_box := VBoxContainer.new()
	objective_box.add_child(UITheme.mono_label(Loc.t("hud.objective").to_upper(), 13, UITheme.AMBER))
	_objective = UITheme.label("", _fs(18), UITheme.PAPER)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.custom_minimum_size = Vector2(620, 0)
	objective_box.add_child(_objective)
	top.add_child(objective_box)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	var charge_box := VBoxContainer.new()
	charge_box.alignment = BoxContainer.ALIGNMENT_END
	var charge_title := UITheme.mono_label(Loc.t("hud.pulse").to_upper(), 13, UITheme.CYAN)
	charge_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	charge_box.add_child(charge_title)
	_charges = UITheme.label("◈◈", _fs(24), UITheme.CYAN)
	_charges.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	charge_box.add_child(_charges)
	top.add_child(charge_box)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.offset_left = -220
	_prompt_panel.offset_right = 220
	_prompt_panel.offset_top = -140
	_prompt_panel.offset_bottom = -84
	_prompt_panel.visible = false
	_root.add_child(_prompt_panel)
	_prompt_label = UITheme.label("", _fs(18), UITheme.PAPER)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt_label)

	_caption = UITheme.label("", _fs(16), UITheme.PAPER)
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.offset_left = -380
	_caption.offset_right = 380
	_caption.offset_top = -214
	_caption.offset_bottom = -176
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.03, 1.0))
	_caption.add_theme_constant_override("outline_size", 5)
	_caption.visible = false
	_root.add_child(_caption)

	_toasts = VBoxContainer.new()
	_toasts.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_toasts.offset_left = 36
	_toasts.offset_top = -320
	_toasts.offset_bottom = -40
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.add_theme_constant_override("separation", 6)
	_root.add_child(_toasts)


func _build_fade() -> void:
	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.02, 0.03, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_fade.modulate.a = 1.0


func _build_pause() -> void:
	_pause_layer = Control.new()
	_pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.visible = false
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_root.add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.68)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := UITheme.label(Loc.t("hud.paused"), _fs(30), UITheme.CYAN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(UITheme.spacer(10))

	var resume := UITheme.button(Loc.t("ui.resume"), 360)
	resume.pressed.connect(close_pause)
	column.add_child(resume)
	_pause_resume = resume
	var save := UITheme.button(Loc.t("ui.save"), 360)
	save.pressed.connect(func() -> void: save_requested.emit())
	column.add_child(save)
	var settings := UITheme.button(Loc.t("ui.settings"), 360)
	settings.pressed.connect(open_settings)
	column.add_child(settings)
	_pause_settings = settings
	var journal := UITheme.button(Loc.t("journal.title"), 360)
	journal.pressed.connect(open_journal)
	column.add_child(journal)
	_pause_journal = journal
	var menu := UITheme.button(Loc.t("ui.exit_to_menu"), 360)
	menu.pressed.connect(func() -> void: menu_requested.emit())
	column.add_child(menu)
	column.add_child(UITheme.spacer(8))
	var version := UITheme.mono_label("NEBULA %s · Godot 4.7.2" % str(GameState.game_info.get("version", "0.9.3-rc1")), 12)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(version)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _pause_layer.visible:
			# Settings/journal close themselves first; this is the fallback.
			if _close_top_overlay():
				get_viewport().set_input_as_handled()
				return
			close_pause()
		elif _overlay_host.get_child_count() == 0:
			open_pause()
		get_viewport().set_input_as_handled()


func _close_top_overlay() -> bool:
	for index in range(_overlay_host.get_child_count() - 1, -1, -1):
		var panel := _overlay_host.get_child(index)
		if panel == null or panel.is_queued_for_deletion():
			continue
		if panel is SettingsPanel:
			(panel as SettingsPanel)._close()
			return true
		if panel is JournalPanel:
			(panel as JournalPanel)._close()
			return true
		return false
	return false


func show_chapter_card(title: String, subtitle: String) -> void:
	_chapter_title.text = title
	_chapter_sub.text = subtitle
	_chapter_card.modulate.a = 0.0
	if _chapter_tween != null and _chapter_tween.is_valid():
		_chapter_tween.kill()
	_chapter_tween = create_tween()
	_chapter_tween.tween_property(_chapter_card, "modulate:a", 1.0, 0.8)
	_chapter_tween.tween_interval(2.4)
	_chapter_tween.tween_property(_chapter_card, "modulate:a", 0.0, 1.0)


func set_objective(text_value: String) -> void:
	_objective.text = text_value


func set_prompt(text_value: String) -> void:
	if text_value.is_empty():
		_prompt_panel.visible = false
		return
	_prompt_panel.visible = true
	_prompt_label.text = text_value


func set_charges(current: int, maximum: int) -> void:
	_charge_value = current
	_charge_max = maximum
	var filled := ""
	for i in maximum:
		filled += "◈" if i < current else "◇"
	_charges.text = filled
	_charges.add_theme_color_override("font_color", UITheme.CYAN if current > 0 else UITheme.CORAL)


func _on_caption_requested(caption_key: String) -> void:
	if not bool(GameState.settings.get("subtitles", true)):
		return
	show_caption(Loc.t(caption_key))


func show_caption(text_value: String) -> void:
	if _caption == null or not bool(GameState.settings.get("subtitles", true)):
		return
	_caption.text = text_value
	_caption.visible = true
	_caption_serial += 1
	var serial := _caption_serial
	await get_tree().create_timer(2.6).timeout
	if serial == _caption_serial and _caption != null:
		_caption.visible = false


func notify(text_value: String, accent: Color = UITheme.CYAN) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.stylebox(Color(0.03, 0.08, 0.12, 0.95), accent, 8))
	var label := UITheme.label(text_value, _fs(16), accent)
	panel.add_child(label)
	_toasts.add_child(panel)
	var tween := create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(panel, "modulate:a", 0.0, 0.6)
	tween.tween_callback(panel.queue_free)


func fade_in(duration: float = 0.8) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 0.0, duration)


func fade_out(duration: float = 0.6) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, duration)


func open_pause() -> void:
	if _pause_layer.visible or _overlay_host.get_child_count() > 0:
		return
	AudioManager.play_sfx("sfx_ui", "UI")
	_pause_layer.visible = true
	get_tree().paused = true
	set_prompt("")
	# Chapter intros are transient; kill the tween so it cannot fade back in over the dimmer.
	if _chapter_tween != null and _chapter_tween.is_valid():
		_chapter_tween.kill()
	if _chapter_card != null:
		_chapter_card.modulate.a = 0.0
	if _caption != null:
		_caption.visible = false
	if _pause_resume != null:
		_pause_resume.grab_focus()


func close_pause() -> void:
	_pause_layer.visible = false
	get_tree().paused = false
	resume_requested.emit()


func is_paused() -> bool:
	return _pause_layer.visible


func open_settings() -> void:
	var panel := SettingsPanel.new()
	panel.closed.connect(func() -> void:
		settings_closed.emit()
		if _pause_settings != null and _pause_settings.is_inside_tree():
			_pause_settings.grab_focus())
	_overlay_host.add_child(panel)


func open_journal() -> JournalPanel:
	set_prompt("")
	var panel := JournalPanel.new()
	panel.closed.connect(func() -> void:
		if _pause_journal != null and _pause_journal.is_inside_tree():
			_pause_journal.grab_focus())
	_overlay_host.add_child(panel)
	return panel


func show_dialogue(speaker: String, lines: Array, options: Array = []) -> DialoguePanel:
	var panel := DialoguePanel.new()
	_overlay_host.add_child(panel)
	panel.show_dialogue(speaker, lines, options)
	return panel


func show_puzzle(puzzle_data: Dictionary) -> PuzzleHost:
	var host := PuzzleHost.new()
	_overlay_host.add_child(host)
	host.open(puzzle_data)
	return host


func show_ending(ending_key: String, title: String, body: String) -> void:
	if _ending_layer:
		_ending_layer.queue_free()
	_ending_layer = Control.new()
	_ending_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_ending_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.008, 0.016, 0.03, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_layer.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(760, 0)
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)
	var kicker := UITheme.mono_label(Loc.t("ending.title").to_upper() + " · " + ending_key.to_upper(), 14, UITheme.AMBER)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(kicker)
	var label := UITheme.label(title, _fs(48), UITheme.CYAN)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	var body_label := UITheme.label(body, _fs(20), UITheme.PAPER)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(body_label)
	column.add_child(UITheme.spacer(18))
	var retry := UITheme.button(Loc.t("ending.restart"), 320)
	retry.pressed.connect(func() -> void: menu_requested.emit())
	column.add_child(retry)
	retry.grab_focus()
	var thanks := UITheme.mono_label(Loc.t("ending.thanks"), 14)
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(thanks)


func has_overlay() -> bool:
	if _pause_layer and _pause_layer.visible:
		return true
	return _overlay_host != null and _overlay_host.get_child_count() > 0


func clear_overlays() -> void:
	for child in _overlay_host.get_children():
		child.queue_free()
	set_prompt("")