class_name SettingsPanel
extends Control
## Audio, display, language and remappable controls; writes through GameState.settings.

signal closed

const ACTIONS := {
	"move_left": "Move left",
	"move_right": "Move right",
	"jump": "Jump",
	"interact": "Interact",
	"echo_pulse": "Echo pulse",
	"inventory": "Inventory",
	"journal": "Journal",
	"pause": "Pause",
}

var _awaiting_action := ""
var _binding_buttons: Dictionary = {}
var _status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 640)
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	var title := UITheme.label(Loc.t("ui.settings"), 28)
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close_button := UITheme.button(Loc.t("ui.close"), 120)
	close_button.pressed.connect(_close)
	header.add_child(close_button)
	close_button.call_deferred("grab_focus")
	layout.add_child(header)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(tabs)
	tabs.add_child(_build_audio())
	tabs.add_child(_build_display())
	tabs.add_child(_build_controls())
	tabs.add_child(_build_language())
	tabs.set_tab_title(0, Loc.t("ui.audio"))
	tabs.set_tab_title(1, Loc.t("ui.accessibility"))
	tabs.set_tab_title(2, Loc.t("ui.controls"))
	tabs.set_tab_title(3, Loc.t("ui.language"))

	_status = UITheme.mono_label("", 14)
	layout.add_child(_status)


func _slider_row(section: VBoxContainer, key: String, label_text: String) -> void:
	var row := VBoxContainer.new()
	var head := HBoxContainer.new()
	head.add_child(UITheme.label(label_text, 18))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var value_label := UITheme.mono_label("%d%%" % int(float(GameState.settings.get(key, 0.8)) * 100.0), 15)
	head.add_child(value_label)
	row.add_child(head)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = float(GameState.settings.get(key, 0.8))
	slider.custom_minimum_size = Vector2(0, 24)
	slider.value_changed.connect(func(value: float) -> void:
		GameState.set_setting(key, value)
		value_label.text = "%d%%" % int(value * 100.0))
	row.add_child(slider)
	section.add_child(row)
	section.add_child(UITheme.spacer(6))


func _build_audio() -> Control:
	var section := VBoxContainer.new()
	section.name = "Audio"
	section.add_theme_constant_override("separation", 10)
	_slider_row(section, "master", Loc.t("settings.master"))
	_slider_row(section, "music", Loc.t("settings.music"))
	_slider_row(section, "sfx", Loc.t("settings.sfx"))
	_slider_row(section, "ambience", Loc.t("settings.ambience"))
	return section


func _build_display() -> Control:
	var section := VBoxContainer.new()
	section.name = "Display"
	section.add_theme_constant_override("separation", 14)

	var scale_row := HBoxContainer.new()
	scale_row.add_child(UITheme.label(Loc.t("settings.text_scale"), 18))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_row.add_child(spacer)
	var option := OptionButton.new()
	option.add_item(Loc.t("settings.small"), 0)
	option.add_item(Loc.t("settings.medium"), 1)
	option.add_item(Loc.t("settings.large"), 2)
	option.selected = GameState.TEXT_SCALES.find(float(GameState.settings.get("text_scale", 1.0)))
	option.item_selected.connect(func(index: int) -> void:
		GameState.set_setting("text_scale", GameState.TEXT_SCALES[index])
		get_tree().reload_current_scene())
	scale_row.add_child(option)
	section.add_child(scale_row)

	for entry in [
		["subtitles", Loc.t("settings.subtitles")],
		["reduced_motion", Loc.t("settings.reduced_motion")],
		["fullscreen", Loc.t("settings.fullscreen")],
	]:
		var check := CheckButton.new()
		check.text = str(entry[1])
		check.button_pressed = bool(GameState.settings.get(str(entry[0]), false))
		check.toggled.connect(func(pressed: bool) -> void:
			GameState.set_setting(str(entry[0]), pressed)
			if str(entry[0]) == "fullscreen":
				GameState.apply_window_mode())
		section.add_child(check)
	return section


func _build_controls() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "Controls"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var section := VBoxContainer.new()
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section.add_theme_constant_override("separation", 8)
	scroll.add_child(section)

	var hint := UITheme.label(Loc.t("settings.press_key"), 15, UITheme.MUTED)
	section.add_child(hint)
	section.add_child(UITheme.spacer(8))

	for action: String in ACTIONS.keys():
		var row := HBoxContainer.new()
		var name_label := UITheme.label(Loc.t("controls." + action), 18)
		name_label.custom_minimum_size = Vector2(260, 0)
		row.add_child(name_label)
		var button := UITheme.button(_binding_text(action), 260)
		button.pressed.connect(func() -> void: _start_rebind(action, button))
		row.add_child(button)
		_binding_buttons[action] = button
		section.add_child(row)

	section.add_child(UITheme.spacer(14))
	var reset_button := UITheme.button(Loc.t("settings.reset_bindings"), 320)
	reset_button.pressed.connect(_reset_bindings)
	section.add_child(reset_button)
	return scroll


func _build_language() -> Control:
	var section := VBoxContainer.new()
	section.name = "Language"
	section.add_theme_constant_override("separation", 16)
	var row := HBoxContainer.new()
	for code in ["ru", "en"]:
		var button := UITheme.button("Русский" if code == "ru" else "English", 220)
		button.disabled = GameState.language == code
		button.pressed.connect(func() -> void:
			GameState.set_language(code)
			get_tree().reload_current_scene())
		row.add_child(button)
	section.add_child(row)
	section.add_child(UITheme.label(Loc.t("ui.language") + ": " + GameState.language.to_upper(), 16, UITheme.MUTED))
	return section


func _binding_text(action: String) -> String:
	var events := InputMap.action_get_events(action)
	for event: InputEvent in events:
		if event is InputEventKey:
			return OS.get_keycode_string((event as InputEventKey).physical_keycode)
	return "—"


func _start_rebind(action: String, button: Button) -> void:
	_awaiting_action = action
	button.text = Loc.t("settings.press_key")
	grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _awaiting_action.is_empty():
		if event.is_action_pressed("pause"):
			_close()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		if key == KEY_ESCAPE:
			_awaiting_action = ""
			_refresh_bindings()
			get_viewport().set_input_as_handled()
			return
		_apply_binding(_awaiting_action, key)
		_awaiting_action = ""
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		_apply_joy_binding(_awaiting_action, (event as InputEventJoypadButton).button_index)
		_awaiting_action = ""
		get_viewport().set_input_as_handled()


func _apply_binding(action: String, key: Key) -> void:
	var kept: Array[InputEvent] = []
	for event: InputEvent in InputMap.action_get_events(action):
		if not (event is InputEventKey):
			kept.append(event)
	InputMap.action_erase_events(action)
	for event: InputEvent in kept:
		InputMap.action_add_event(action, event)
	var new_event := InputEventKey.new()
	new_event.physical_keycode = key
	InputMap.action_add_event(action, new_event)
	_save_bindings()
	_refresh_bindings()
	if _status:
		_status.text = "%s → %s" % [Loc.t("controls." + action), OS.get_keycode_string(key)]


static func replace_joypad_binding(action: String, button_index: int) -> void:
	var kept: Array[InputEvent] = []
	for event: InputEvent in InputMap.action_get_events(action):
		if not (event is InputEventJoypadButton):
			kept.append(event)
	InputMap.action_erase_events(action)
	for event: InputEvent in kept:
		InputMap.action_add_event(action, event)
	var new_event := InputEventJoypadButton.new()
	new_event.button_index = button_index
	InputMap.action_add_event(action, new_event)


func _apply_joy_binding(action: String, button_index: int) -> void:
	replace_joypad_binding(action, button_index)
	_save_bindings()
	_refresh_bindings()


func _save_bindings() -> void:
	var config := ConfigFile.new()
	if FileAccess.file_exists(GameState.SETTINGS_PATH):
		var load_error := config.load(GameState.SETTINGS_PATH)
		if load_error != OK:
			push_warning("Could not read settings for bindings: %d" % load_error)
			return
	for action: String in ACTIONS.keys():
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				config.set_value("bindings", action, int((event as InputEventKey).physical_keycode))
				break
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				config.set_value("joy_bindings", action, int((event as InputEventJoypadButton).button_index))
				break
	var err := config.save(GameState.SETTINGS_PATH)
	if err != OK:
		push_warning("Could not save bindings: %d" % err)


static func apply_saved_bindings() -> void:
	var config := ConfigFile.new()
	if config.load(GameState.SETTINGS_PATH) != OK:
		return
	if config.has_section("bindings"):
		for action: String in config.get_section_keys("bindings"):
			if not InputMap.has_action(action):
				continue
			var key := int(config.get_value("bindings", action, 0))
			if key == 0:
				continue
			var kept: Array[InputEvent] = []
			for event: InputEvent in InputMap.action_get_events(action):
				if not (event is InputEventKey):
					kept.append(event)
			InputMap.action_erase_events(action)
			for event: InputEvent in kept:
				InputMap.action_add_event(action, event)
			var new_event := InputEventKey.new()
			new_event.physical_keycode = key as Key
			InputMap.action_add_event(action, new_event)
	if config.has_section("joy_bindings"):
		for action: String in config.get_section_keys("joy_bindings"):
			if not InputMap.has_action(action):
				continue
			var button_index := int(config.get_value("joy_bindings", action, -1))
			if button_index < 0:
				continue
			replace_joypad_binding(action, button_index)


func _reset_bindings() -> void:
	InputMap.load_from_project_settings()
	var config := ConfigFile.new()
	if FileAccess.file_exists(GameState.SETTINGS_PATH):
		if config.load(GameState.SETTINGS_PATH) != OK:
			push_warning("Could not read settings for a binding reset")
			return
	if config.has_section("bindings"):
		config.erase_section("bindings")
	if config.has_section("joy_bindings"):
		config.erase_section("joy_bindings")
	config.save(GameState.SETTINGS_PATH)
	_refresh_bindings()
	if _status:
		_status.text = Loc.t("settings.reset_bindings")


func _refresh_bindings() -> void:
	for action: String in _binding_buttons.keys():
		var button: Button = _binding_buttons[action]
		button.text = _binding_text(action)


func _close() -> void:
	AudioManager.play_sfx("sfx_ui", "UI")
	closed.emit()
	queue_free()
