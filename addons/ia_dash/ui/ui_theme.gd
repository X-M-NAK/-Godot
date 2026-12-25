@tool
extends RefCounted
## Design tokens pulled from the active editor theme, so AI Dash matches any
## editor theme (dark, light, custom accent) and editor scale.

static func theme() -> Theme:
	return EditorInterface.get_editor_theme()


static func s(px: float) -> int:
	return int(round(px * EditorInterface.get_editor_scale()))


static func color(name: String, fallback: Color = Color.MAGENTA) -> Color:
	var t := theme()
	if t and t.has_color(name, "Editor"):
		return t.get_color(name, "Editor")
	return fallback


static func accent() -> Color:
	return color("accent_color", Color("#57b3ff"))


static func base() -> Color:
	return color("base_color", Color("#1d2229"))


static func dark(level: int = 1) -> Color:
	return color("dark_color_%d" % level, Color("#14171c"))


static func font_color() -> Color:
	var t := theme()
	return t.get_color("font_color", "Label") if t else Color.WHITE


static func dim_color() -> Color:
	var c := font_color()
	c.a = 0.62
	return c


static func success() -> Color:
	return color("success_color", Color("#45ff8b"))


static func warning() -> Color:
	return color("warning_color", Color("#ffdd65"))


static func error() -> Color:
	return color("error_color", Color("#ff786b"))


static func is_dark() -> bool:
	return base().get_luminance() < 0.5


static func surface() -> Color:
	# Slightly raised surface for user messages and cards.
	return base().lightened(0.06) if is_dark() else base().darkened(0.06)


static func code_bg() -> Color:
	return dark(2) if is_dark() else base().darkened(0.12)


static func icon(name: String) -> Texture2D:
	var t := theme()
	if t and t.has_icon(name, "EditorIcons"):
		return t.get_icon(name, "EditorIcons")
	return null


static func icon_any(names: Array) -> Texture2D:
	for n: String in names:
		var i := icon(n)
		if i:
			return i
	return null


static func mono_font() -> Font:
	var t := theme()
	if t and t.has_font("source", "EditorFonts"):
		return t.get_font("source", "EditorFonts")
	return null


static func mono_size() -> int:
	var t := theme()
	if t and t.has_font_size("source_size", "EditorFonts"):
		return t.get_font_size("source_size", "EditorFonts")
	return s(13)


static func box(bg: Color, radius: float = 6, pad: float = 8, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(s(radius))
	sb.content_margin_left = s(pad)
	sb.content_margin_right = s(pad)
	sb.content_margin_top = s(pad * 0.75)
	sb.content_margin_bottom = s(pad * 0.75)
	# Default AA feathers a 1 px border over ~2 px, so rounded corners looked
	# thicker and lighter than the straight edges. Keep the feather thin.
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 0.5
	sb.corner_detail = 12
	if border_w > 0:
		# A translucent border over the panel's own fill adds up in the AA ring at
		# the corners. Over an opaque fill, pre-blend it into one opaque color.
		sb.border_color = Color(bg.blend(border), 1.0) if bg.a >= 0.99 else border
		sb.set_border_width_all(border_w)
	return sb


static func md_colors() -> Dictionary:
	return {
		"code_bg": code_bg(),
		"code_fg": color("mono_color", font_color()),
		"link": accent(),
		"dim": dim_color(),
	}


static func flat_icon_button(icon_name: String, tooltip: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.icon = icon(icon_name)
	b.tooltip_text = tooltip
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(s(26), s(26))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = false
	return b


static func rich_label() -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.selection_enabled = true
	r.context_menu_enabled = true
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.focus_mode = Control.FOCUS_NONE
	return r
