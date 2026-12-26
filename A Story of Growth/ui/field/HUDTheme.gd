class_name HUDTheme
extends RefCounted

const COLORS: Dictionary = {
	"panel": Color("#17241f"),
	"border": Color("#716543"),
	"gold": Color("#e1c47b"),
	"text": Color("#eee8d7"),
	"muted": Color("#aeb8ac"),
	"hp": Color("#72d27c"),
	"exp": Color("#6fa8dc"),
	"hp_low": Color("#dc6c5a"),
	"bar_bg": Color("#252b32"),
	"toast": Color("#ffe9a8"),
	"command": Color("#ffe08a"),
}

static func flat_style(bg: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1 if border != Color.TRANSPARENT else 0)
	return style

static func make_label(caption: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label

static func make_bar(color: Color) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(48, 8)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", flat_style(COLORS["bar_bg"]))
	bar.add_theme_stylebox_override("fill", flat_style(color))
	return bar

static func make_panel(pos: Vector2, panel_size: Vector2) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.position = pos
	panel.size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", flat_style(COLORS["panel"], COLORS["border"]))
	return panel
