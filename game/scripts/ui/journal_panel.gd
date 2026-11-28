class_name JournalPanel
extends Control
## Recovered logs and artifacts, the narrative memory of the run.

signal closed

var _list: VBoxContainer
var _artifact_list: VBoxContainer
var _detail_title: Label
var _detail_body: RichTextLabel
var _tabs: TabContainer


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
	panel.custom_minimum_size = Vector2(1080, 680)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	header.add_child(UITheme.label(Loc.t("journal.title"), 26))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close_button := UITheme.button(Loc.t("ui.close"), 120)
	close_button.pressed.connect(_close)
	header.add_child(close_button)
	close_button.call_deferred("grab_focus")
	layout.add_child(header)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	layout.add_child(body)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(420, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(func(_index: int) -> void: _rebuild_list())
	left.add_child(_tabs)
	var log_scroll := ScrollContainer.new()
	log_scroll.name = "Logs"
	log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_scroll.add_child(_list)
	_tabs.add_child(log_scroll)
	var art_scroll := ScrollContainer.new()
	art_scroll.name = "Artifacts"
	art_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_artifact_list = VBoxContainer.new()
	_artifact_list.name = "ArtifactList"
	_artifact_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_scroll.add_child(_artifact_list)
	_tabs.add_child(art_scroll)
	_tabs.set_tab_title(0, Loc.t("journal.logs"))
	_tabs.set_tab_title(1, Loc.t("journal.artifacts"))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	_detail_title = UITheme.label("", 22, UITheme.CYAN)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_detail_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(scroll)
	_detail_body = RichTextLabel.new()
	_detail_body.bbcode_enabled = true
	_detail_body.fit_content = true
	_detail_body.custom_minimum_size = Vector2(520, 0)
	_detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_detail_body)
	right.add_child(UITheme.mono_label(Loc.t("journal.close_hint"), 13))

	_rebuild_list()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("journal") or event.is_action_pressed("pause") or event.is_action_pressed("inventory"):
		_close()
		get_viewport().set_input_as_handled()


func _rebuild_list() -> void:
	if _list == null or _artifact_list == null:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for child in _artifact_list.get_children():
		_artifact_list.remove_child(child)
		child.queue_free()
	var artifact_list := _artifact_list

	var is_logs := _tabs.current_tab == 0
	if is_logs:
		for log_value: Variant in GameState.story:
			var entry: Dictionary = log_value
			var log_id := str(entry.get("id", ""))
			if not GameState.read_logs.has(log_id):
				continue
			var speaker := GameState.text(entry.get("speaker", {}))
			_list.add_child(_entry_button("%s — %s" % [log_id.to_upper(), speaker], func() -> void: _show_log(entry), 360))
		if _list.get_child_count() == 0:
			_list.add_child(UITheme.label(Loc.t("journal.empty"), 16, UITheme.MUTED))
	else:
		for artifact_value: Variant in GameState.artifacts:
			var entry: Dictionary = artifact_value
			var artifact_id := str(entry.get("id", ""))
			if not GameState.collected_artifacts.has(artifact_id):
				continue
			artifact_list.add_child(_entry_button(GameState.text(entry.get("name", {})), func() -> void: _show_artifact(entry), 360))
		if artifact_list.get_child_count() == 0:
			artifact_list.add_child(UITheme.label(Loc.t("journal.empty"), 16, UITheme.MUTED))


func _entry_button(text_value: String, callback: Callable, width: int) -> Button:
	var button := UITheme.button(text_value, width)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(callback)
	return button


func _show_log(entry: Dictionary) -> void:
	AudioManager.play_sfx("sfx_ui", "UI")
	_detail_title.text = GameState.text(entry.get("title", {}))
	var date := GameState.text(entry.get("date", {}))
	_detail_body.text = "[color=#8aa0b8]%s · %s[/color]\n\n%s" % [date, GameState.text(entry.get("speaker", {})), GameState.text(entry.get("body", {}))]


func _show_artifact(entry: Dictionary) -> void:
	AudioManager.play_sfx("sfx_ui", "UI")
	_detail_title.text = GameState.text(entry.get("name", {}))
	var origin := GameState.text(entry.get("origin", {}))
	_detail_body.text = "[color=#8aa0b8]%s · %s[/color]\n\n%s" % [origin, GameState.text(entry.get("chapter", {})), GameState.text(entry.get("description", {}))]


func _close() -> void:
	closed.emit()
	queue_free()
