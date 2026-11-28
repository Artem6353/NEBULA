class_name UITheme
extends RefCounted
## One visual language for every 2D surface: dark glass, cyan edge, mono readouts.

const BG := Color("#05080f")
const PANEL := Color("#0b1a2a")
const PANEL_SOFT := Color("#101f30")
const BORDER := Color("#2a3b4d")
const CYAN := Color("#63d6c4")
const AMBER := Color("#f2b544")
const CORAL := Color("#ff7a59")
const PAPER := Color("#e8eef5")
const MUTED := Color("#8aa0b8")


static func stylebox(fill: Color, border: Color, radius: int = 10, border_width: int = 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", PAPER)
	theme.set_color("font_color", "Button", PAPER)
	theme.set_color("font_hover_color", "Button", CYAN)
	theme.set_color("font_focus_color", "Button", CYAN)
	theme.set_color("font_pressed_color", "Button", Color("#04141a"))
	theme.set_stylebox("normal", "Button", stylebox(PANEL, BORDER, 8))
	theme.set_stylebox("hover", "Button", stylebox(PANEL_SOFT, CYAN, 8))
	theme.set_stylebox("pressed", "Button", stylebox(CYAN, CYAN, 8))
	theme.set_stylebox("focus", "Button", stylebox(Color(0, 0, 0, 0), AMBER, 8, 2))
	theme.set_stylebox("disabled", "Button", stylebox(Color("#0a141d"), Color("#1b2a38"), 8))
	theme.set_color("font_disabled_color", "Button", Color("#41586b"))
	theme.set_stylebox("panel", "PanelContainer", stylebox(Color(0.043, 0.102, 0.165, 0.94), BORDER, 12))
	theme.set_stylebox("panel", "Panel", stylebox(Color(0.043, 0.102, 0.165, 0.94), BORDER, 12))
	theme.set_color("default_color", "RichTextLabel", PAPER)
	theme.set_font_size("font_size", "RichTextLabel", 20)
	return theme


static func label(text_value: String, size: int = 18, color: Color = PAPER) -> Label:
	var node := Label.new()
	node.text = text_value
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node


static func mono_label(text_value: String, size: int = 15, color: Color = MUTED) -> Label:
	var node := label(text_value, size, color)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "DejaVu Sans Mono"])
	node.add_theme_font_override("font", font)
	return node


static func button(text_value: String, min_width: int = 260) -> Button:
	var node := Button.new()
	node.text = text_value
	node.custom_minimum_size = Vector2(min_width, 46)
	node.focus_mode = Control.FOCUS_ALL
	node.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return node


static func panel(margin: int = 24) -> PanelContainer:
	var node := PanelContainer.new()
	var box := MarginContainer.new()
	box.add_theme_constant_override("margin_left", margin)
	box.add_theme_constant_override("margin_right", margin)
	box.add_theme_constant_override("margin_top", margin - 6)
	box.add_theme_constant_override("margin_bottom", margin - 6)
	node.add_child(box)
	return node


static func spacer(height: int = 12) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, height)
	return node
