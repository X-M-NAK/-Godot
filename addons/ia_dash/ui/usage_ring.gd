@tool
extends Control
## Small circular usage indicator with the provider's icon in the middle.
## The ring shows the plan/rate limit when the provider reports one, otherwise
## how full the context window is. Hover for details.

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")
const Settings := preload("res://addons/ia_dash/core/settings.gd")

## Provider id -> [icon file in icons/providers/, fallback letter, brand color].
## A null color means "monochrome logo": it is drawn in the editor's text color.
const BRANDS := {
	"anthropic": ["claude", "C", Color("#d97757")],
	"claude_code": ["claude", "C", Color("#d97757")],
	"openai": ["openai", "O", null],
	"codex": ["openai", "O", null],
	"gemini": ["gemini", "G", Color("#8e75b2")],
	"gemini_cli": ["gemini", "G", Color("#8e75b2")],
	"openrouter": ["openrouter", "R", null],
	"ollama": ["ollama", "L", null],
	"custom": ["", "A", null],
}

var provider_id := "":
	set(v):
		provider_id = v
		_icon = _load_icon(v)
		queue_redraw()
var usage: Dictionary = {}:
	set(v):
		usage = v
		queue_redraw()

## False = just the logo (used in onboarding cards).
var draw_track := true
var _icon: Texture2D


func _init() -> void:
	custom_minimum_size = Vector2(UI.s(28), UI.s(28))
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = " "  # needed for _make_custom_tooltip to run


## 0..1, or -1 when nothing is known yet.
func ring_value() -> float:
	var limit: Variant = usage.get("limit")
	if limit is Dictionary:
		return float(limit.get("used", 0.0))
	var last: Variant = usage.get("last")
	var window := int(usage.get("context_window", 0))
	if last is Dictionary and window > 0:
		return clampf(float(last.get("input", 0)) / window, 0.0, 1.0)
	return -1.0


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - UI.s(2)
	var w := maxf(2.0, UI.s(2.5))
	if draw_track:
		draw_arc(c, r, 0.0, TAU, 48, UI.dim_color() * Color(1, 1, 1, 0.35), w, true)
	var f := ring_value() if draw_track else -1.0
	if f > 0.0:
		var col := _level_color(f)
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * maxf(f, 0.03), 48, col, w, true)
	var inner := (r - w - UI.s(1)) if draw_track else r * 0.82
	var brand: Array = BRANDS.get(provider_id, BRANDS.custom)
	var tint: Color = brand[2] if brand[2] != null else UI.font_color()
	if _icon:
		var s := inner * 1.6
		draw_texture_rect(_icon, Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)), false, tint)
	else:
		draw_circle(c, inner, brand[2] if brand[2] != null else Color("#8a8a8a"))
		var font := get_theme_default_font()
		var fs := int(inner * 1.2)
		var letter: String = brand[1]
		var ts := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, Vector2(c.x - ts.x / 2.0, c.y + font.get_ascent(fs) / 2.0 - UI.s(1)), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


static func _level_color(f: float) -> Color:
	if f >= 0.9:
		return UI.error()
	if f >= 0.75:
		return UI.warning()
	return UI.accent()


## Rows for the tooltip: [label, value, value color].
func rows() -> Array:
	var out: Array = []
	var limit: Variant = usage.get("limit")
	if limit is Dictionary:
		for w: Dictionary in limit.get("windows", []):
			var v := "%d%%" % roundi(float(w.used) * 100.0)
			if int(w.get("resets_at", 0)) > 0:
				v += "  ·  resets " + _when(int(w.resets_at))
			elif not str(w.get("resets_in", "")).is_empty():
				v += "  ·  resets in " + str(w.resets_in)
			out.append([str(w.name), v, _level_color(float(w.used))])
	var last: Variant = usage.get("last")
	var window := int(usage.get("context_window", 0))
	if last is Dictionary and window > 0:
		out.append(["Context", "%s of %s" % [_n(int(last.get("input", 0))), _n(window)], UI.font_color()])
	if int(usage.get("requests", 0)) > 0:
		var v2 := "%s tokens" % _n(int(usage.get("input", 0)) + int(usage.get("output", 0)))
		if float(usage.get("cost", -1.0)) >= 0.0:
			v2 += "  ·  $%.2f" % float(usage.cost)
		out.append(["This chat", v2, UI.font_color()])
	return out


func _make_custom_tooltip(_for_text: String) -> Object:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UI.s(6))
	var title := Label.new()
	var p := Settings.provider_preset(provider_id) if not provider_id.is_empty() else {}
	title.text = str(p.get("short", p.get("label", "AI provider")))
	var model := str(usage.get("model", ""))
	if not model.is_empty():
		title.text += "  ·  " + model
	title.add_theme_font_override("font", get_theme_font("bold", "EditorFonts"))
	box.add_child(title)
	var list := rows()
	if list.is_empty():
		var none := Label.new()
		none.text = "No usage yet"
		none.add_theme_color_override("font_color", UI.dim_color())
		box.add_child(none)
		return box
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.s(14))
	grid.add_theme_constant_override("v_separation", UI.s(3))
	for r: Array in list:
		var k := Label.new()
		k.text = r[0]
		k.add_theme_color_override("font_color", UI.dim_color())
		grid.add_child(k)
		var v := Label.new()
		v.text = r[1]
		v.add_theme_color_override("font_color", r[2])
		grid.add_child(v)
	box.add_child(grid)
	return box


static func _n(v: int) -> String:
	if v >= 1000000:
		return "%.2fM" % (v / 1000000.0)
	if v >= 1000:
		return "%.1fk" % (v / 1000.0)
	return str(v)


## Local time of a unix timestamp, e.g. "at 23:14" or "Mon 15, 09:00".
static func _when(unix: int) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var t := Time.get_datetime_dict_from_unix_time(unix + bias)
	var now := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + bias)
	var hm := "%02d:%02d" % [t.hour, t.minute]
	if t.day == now.day and t.month == now.month:
		return "at " + hm
	var days := ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
	return "%s %d, %s" % [days[int(t.weekday)], t.day, hm]


static func _load_icon(id: String) -> Texture2D:
	var brand: Array = BRANDS.get(id, BRANDS.custom)
	if str(brand[0]).is_empty():
		return null
	for ext: String in ["svg", "png"]:
		var path := "res://addons/ia_dash/icons/providers/%s.%s" % [brand[0], ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null
