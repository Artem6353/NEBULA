class_name DialoguePanel
extends Control
## Visual-novel style dialogue with optional branching choices.

signal finished
signal choice_selected(index: int)

var _speaker: Label
var _body: RichTextLabel
var _choices: VBoxContainer
var _continue: Button
var _lines: Array = []
var _index := 0
var _options: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -360
	bottom.offset_left = 80
	bottom.offset_right = -80
	bottom.offset_bottom = -48
	add_child(bottom)

	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)
	_speaker = UITheme.label("", 20, UITheme.AMBER)
	layout.add_child(_speaker)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.custom_minimum_size = Vector2(0, 110)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_body)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 6)
	layout.add_child(_choices)
	_continue = UITheme.button(Loc.t("dialogue.continue"), 200)
	_continue.pressed.connect(_advance)
	layout.add_child(_continue)


func show_dialogue(speaker: String, lines: Array, options: Array = []) -> void:
	_lines = lines
	_options = options
	_index = 0
	_speaker.text = speaker
	_render()


func _render() -> void:
	for child in _choices.get_children():
		child.queue_free()
	if _index >= _lines.size():
		_finish()
		return
	_body.text = str(_lines[_index])
	_continue.visible = _options.is_empty() and _index == _lines.size() - 1
	_continue.text = Loc.t("dialogue.end") if _continue.visible else Loc.t("dialogue.continue")
	if _index == _lines.size() - 1 and not _options.is_empty():
		var first_option: Button = null
		for i in _options.size():
			var option: Dictionary = _options[i]
			var button := UITheme.button(str(option.get("label", "")), 520)
			var index := i
			button.pressed.connect(func() -> void: _choose(index))
			_choices.add_child(button)
			if first_option == null:
				first_option = button
		if first_option != null:
			first_option.grab_focus()


func _advance() -> void:
	AudioManager.play_sfx("sfx_dialogue", "UI")
	if _continue.visible:
		_finish()
		return
	_index += 1
	_render()


func _choose(index: int) -> void:
	AudioManager.play_sfx("sfx_ui", "UI")
	choice_selected.emit(index)
	_finish()


func _finish() -> void:
	finished.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("jump"):
		if _options.is_empty():
			_advance()
			get_viewport().set_input_as_handled()
