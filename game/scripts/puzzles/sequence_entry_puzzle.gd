class_name SequenceEntryPuzzle
extends PuzzleBase
## Numeric airlock keypad.

var _entered := ""
var _slots: Array[Label] = []
var _display: HBoxContainer


func build() -> void:
	var answer_length := int(config.get("length", 4))
	_display = HBoxContainer.new()
	_display.alignment = BoxContainer.ALIGNMENT_CENTER
	_display.add_theme_constant_override("separation", 14)
	add_child(_display)
	for i in answer_length:
		var slot := UITheme.mono_label("—", 46, UITheme.CYAN)
		slot.custom_minimum_size = Vector2(84, 84)
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_theme_stylebox_override("normal", UITheme.stylebox(Color(0.03, 0.08, 0.12), UITheme.BORDER, 8))
		_display.add_child(slot)
		_slots.append(slot)

	var keypad := GridContainer.new()
	keypad.columns = 3
	keypad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keypad.add_theme_constant_override("h_separation", 10)
	keypad.add_theme_constant_override("v_separation", 10)
	add_child(keypad)
	for digit in range(1, 10):
		keypad.add_child(_digit_button(str(digit)))
	keypad.add_child(_action_button(Loc.t("puzzle.clear"), _clear))
	keypad.add_child(_digit_button("0"))
	keypad.add_child(_action_button(Loc.t("puzzle.enter"), _submit))


func _digit_button(digit: String) -> Button:
	var button := UITheme.button(digit, 100)
	button.custom_minimum_size = Vector2(100, 64)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(func() -> void: _append(digit))
	return button


func _action_button(label_text: String, callback: Callable) -> Button:
	var button := UITheme.button(label_text, 100)
	button.custom_minimum_size = Vector2(100, 64)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(callback)
	return button


func _append(digit: String) -> void:
	if done or _entered.length() >= _slots.size():
		return
	_entered += digit
	AudioManager.play_sfx("sfx_ui", "UI", 1.1)
	_refresh()


func _clear() -> void:
	_entered = ""
	AudioManager.play_sfx("sfx_ui", "UI", 0.8)
	_refresh()


func _refresh() -> void:
	for i in _slots.size():
		_slots[i].text = _entered[i] if i < _entered.length() else "—"


func _submit() -> void:
	if done:
		return
	if _entered == str(config.get("answer", "")):
		mark_solved()
	else:
		fail_feedback(Loc.t("puzzle.failed"))
		_entered = ""
		_refresh()


func reset_puzzle() -> void:
	done = false
	_entered = ""
	_refresh()
	set_status(Loc.t("puzzle.code_hint"), UITheme.MUTED)
