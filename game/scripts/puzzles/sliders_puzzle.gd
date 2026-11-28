class_name SlidersPuzzle
extends PuzzleBase
## Three-band receiver calibration.

var _sliders: Array[HSlider] = []
var _readouts: Array[Label] = []
var _targets: Array[int] = []
var _tolerance := 3


func build() -> void:
	var bands: Array = config.get("bands", [])
	_tolerance = int(config.get("tolerance", 3))
	for band_value: Variant in bands:
		var band: Dictionary = band_value
		_targets.append(int(band.get("target", 50)))
		var row := VBoxContainer.new()
		var head := HBoxContainer.new()
		head.add_child(UITheme.label(GameState.text(band.get("label", {})), 18))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(spacer)
		var readout := UITheme.mono_label("%d" % int(band.get("start", 50)), 18, UITheme.CYAN)
		_readouts.append(readout)
		head.add_child(readout)
		row.add_child(head)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.custom_minimum_size = Vector2(820, 30)
		slider.value = float(band.get("start", 50))
		var index := _sliders.size()
		slider.value_changed.connect(func(value: float) -> void:
			_readouts[index].text = "%d" % int(value)
			_check())
		row.add_child(slider)
		_sliders.append(slider)
		add_child(row)


func _check() -> void:
	if done:
		return
	var aligned := 0
	for i in _targets.size():
		if absf(_sliders[i].value - float(_targets[i])) <= float(_tolerance):
			aligned += 1
			_readouts[i].add_theme_color_override("font_color", UITheme.CYAN)
		else:
			_readouts[i].add_theme_color_override("font_color", UITheme.MUTED)
	set_status(Loc.t("puzzle.bands_aligned", [aligned, _targets.size()]), UITheme.CYAN if aligned == _targets.size() else UITheme.MUTED)
	if aligned == _targets.size():
		mark_solved()


func reset_puzzle() -> void:
	done = false
	var bands: Array = config.get("bands", [])
	for i in _sliders.size():
		var band: Dictionary = bands[i]
		_sliders[i].set_value_no_signal(float(band.get("start", 50)))
		_readouts[i].text = "%d" % int(band.get("start", 50))
	set_status("", UITheme.MUTED)
	_check()
