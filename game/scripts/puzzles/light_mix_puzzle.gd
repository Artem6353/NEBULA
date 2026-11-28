class_name LightMixPuzzle
extends PuzzleBase
## RGB grow-light mixer: match the recipe from the chart.

var _sliders: Array[HSlider] = []
var _channels: Array = []
var _tolerance := 12
var _preview: ColorRect
var _target_swatch: ColorRect
var _readouts: Array[Label] = []


func build() -> void:
	_channels = config.get("channels", [])
	_tolerance = int(config.get("tolerance", 12))

	var swatches := HBoxContainer.new()
	swatches.add_theme_constant_override("separation", 20)
	swatches.add_child(_swatch_box(Loc.t("puzzle.goal"), true))
	swatches.add_child(_swatch_box(Loc.t("puzzle.current"), false))
	add_child(swatches)

	for channel_value: Variant in _channels:
		var channel: Dictionary = channel_value
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var label_text := str(channel.get("label", "?"))
		var key_text := str(channel.get("key", "")).to_upper()
		if key_text != "" and key_text != label_text.to_upper():
			label_text += "  " + key_text
		var name_label := UITheme.mono_label(label_text, 16, UITheme.PAPER)
		name_label.custom_minimum_size = Vector2(90, 0)
		row.add_child(name_label)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 255
		slider.step = 1
		slider.value = float(channel.get("start", 128))
		slider.custom_minimum_size = Vector2(700, 26)
		var index := _sliders.size()
		slider.value_changed.connect(func(_value: float) -> void: _check())
		row.add_child(slider)
		var readout := UITheme.mono_label("%d" % int(channel.get("start", 128)), 15, UITheme.MUTED)
		readout.custom_minimum_size = Vector2(46, 0)
		_readouts.append(readout)
		row.add_child(readout)
		_sliders.append(slider)
		add_child(row)

	_check()


func _swatch_box(caption: String, is_target: bool) -> Control:
	var column := VBoxContainer.new()
	column.add_child(UITheme.mono_label(caption, 12, UITheme.MUTED))
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(180, 64)
	swatch.color = Color(0, 0, 0)
	column.add_child(swatch)
	if is_target:
		_target_swatch = swatch
		var target: Array = [int(_channels[0].get("target", 0)), int(_channels[1].get("target", 0)), int(_channels[2].get("target", 0))]
		swatch.color = Color8(target[0], target[1], target[2])
	else:
		_preview = swatch
	return column


func _current() -> Array:
	return [int(_sliders[0].value), int(_sliders[1].value), int(_sliders[2].value)]


func _check() -> void:
	if _preview == null:
		return
	var current := _current()
	_preview.color = Color8(current[0], current[1], current[2])
	var matched := 0
	for i in _channels.size():
		var channel: Dictionary = _channels[i]
		var target := int(channel.get("target", 0))
		var delta := absi(current[i] - target)
		_readouts[i].text = "%d" % current[i]
		_readouts[i].add_theme_color_override("font_color", UITheme.CYAN if delta <= _tolerance else UITheme.MUTED)
		if delta <= _tolerance:
			matched += 1
	set_status(Loc.t("puzzle.channels_in_range", [matched]), UITheme.CYAN if matched == 3 else UITheme.MUTED)
	if matched == 3 and not done:
		mark_solved()


func reset_puzzle() -> void:
	done = false
	for i in _sliders.size():
		var channel: Dictionary = _channels[i]
		_sliders[i].set_value_no_signal(float(channel.get("start", 128)))
	set_status("", UITheme.MUTED)
	_check()
