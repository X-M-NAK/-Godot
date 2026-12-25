@tool
extends VBoxContainer
## First-run page. Keeps it to one clear action: the AIs that are ready
## (or the one to set up first), with everything else folded under "Other options".

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")
const Settings := preload("res://addons/ia_dash/core/settings.gd")
const Detector := preload("res://addons/ia_dash/core/ai_detector.gd")
const UsageRing := preload("res://addons/ia_dash/ui/usage_ring.gd")

signal use_provider(id: String)
signal configure_provider(id: String)
signal closed

## One short line for the main card when nothing is ready yet.
const NEXT_STEP := {
	"login": "Run  claude  in a terminal and log in, then press Check again.",
	"missing": "Install it and log in with your Claude account. No API key needed.",
}

## Short how-to shown as a tooltip on "Other options" rows.
const HOWTO := {
	"claude_code": "Run 'claude' in a terminal and log in.",
	"codex": "Run 'codex login' in a terminal.",
	"gemini_cli": "Run 'gemini' in a terminal and sign in with Google.",
	"ollama": "Start Ollama and pull a model, e.g. 'ollama pull qwen3-coder'.",
	"gemini": "Same models as Antigravity.",
}

const STATUS_WORD := {
	"key": "Needs a key",
	"missing": "Not installed",
	"login": "Installed, not logged in",
	"offline": "Not ready",
}

var _detector: Detector
var _content: VBoxContainer


func _init() -> void:
	add_theme_constant_override("separation", 0)


func _ready() -> void:
	_detector = Detector.new()
	add_child(_detector)
	_detector.finished.connect(_show_results)

	# Only a close button up top; the page itself carries the message.
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_END
	add_child(head)
	var close := UI.flat_icon_button("Close", "Close")
	close.pressed.connect(func() -> void: closed.emit())
	head.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, UI.s(12))
	pad.add_theme_constant_override("margin_bottom", UI.s(16))
	scroll.add_child(pad)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", UI.s(6))
	pad.add_child(_content)


func refresh() -> void:
	_clear()
	_content.add_child(_spacer(40))
	_content.add_child(_center(_label("Checking this computer…", 13, UI.dim_color())))
	_detector.detect()


func _clear() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()


## Groups shown on the page, in order.
const GROUPS := [
	["Use your AI subscription", ["claude_code", "codex", "gemini_cli"]],
	["Use an API key", ["anthropic", "openai", "gemini", "openrouter"]],
	["Run on this computer", ["ollama"]],
]

## Terminal command to log in, per CLI.
const LOGIN_CMD := {"claude_code": "claude", "codex": "codex login", "gemini_cli": "gemini"}


func _show_results(r: Dictionary) -> void:
	_clear()
	var ready := Detector.recommended(r)
	_content.add_child(_spacer(12))
	var logos := HBoxContainer.new()
	logos.alignment = BoxContainer.ALIGNMENT_CENTER
	logos.add_theme_constant_override("separation", UI.s(8))
	for id: String in ["claude_code", "openai", "gemini", "openrouter", "ollama"]:
		logos.add_child(_badge(id, 26))
	_content.add_child(logos)
	_content.add_child(_spacer(8))
	_content.add_child(_center(_label("Connect an AI" if ready.is_empty() else "Choose your AI", 17)))
	var sub := "Pick one below. You can switch anytime." if ready.is_empty() else "Ready ones are marked. You can switch anytime."
	_content.add_child(_center(_label(sub, 13, UI.dim_color())))
	for g: Array in GROUPS:
		_content.add_child(_spacer(14))
		var head := _label(str(g[0]), 12, UI.dim_color())
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_content.add_child(head)
		var group := _group()
		for id: String in g[1]:
			_add_row(group.get_child(0), id, r.get(id, {}), id == ready)
		_content.add_child(group)


# --- List -------------------------------------------------------------------

## A rounded box whose rows are split by hairlines. Rows go in get_child(0).
func _group() -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := UI.box(UI.surface(), 8, 0, Color(UI.font_color(), 0.08), 1)
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	panel.add_theme_stylebox_override("panel", sb)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	panel.add_child(rows)
	return panel


func _add_row(rows: VBoxContainer, id: String, info: Dictionary, primary: bool = false) -> void:
	var state := str(info.get("state", "missing"))
	if rows.get_child_count() > 0:
		var line := ColorRect.new()
		line.color = Color(UI.font_color(), 0.07)
		line.custom_minimum_size.y = 1
		rows.add_child(line)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", UI.s(10))
	m.add_theme_constant_override("margin_right", UI.s(6))
	m.add_theme_constant_override("margin_top", UI.s(6))
	m.add_theme_constant_override("margin_bottom", UI.s(6))
	m.tooltip_text = str(HOWTO.get(id, ""))
	rows.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.s(10))
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_child(row)
	row.add_child(_logo(id, 30))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", -UI.s(2))
	text.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(text)
	var sub := str(info.get("detail", "")) if state == "ready" else str(STATUS_WORD.get(state, ""))
	for l: Label in [_label(str(Settings.provider_preset(id).short), 13), _label(sub, 11, UI.dim_color())]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.add_child(l)

	if state == "login" and LOGIN_CMD.has(id):
		var cmd_m := MarginContainer.new()
		cmd_m.add_theme_constant_override("margin_left", UI.s(50))
		cmd_m.add_theme_constant_override("margin_bottom", UI.s(8))
		var cmd_row := HBoxContainer.new()
		cmd_row.add_theme_constant_override("separation", UI.s(8))
		var hint := _label("Log in once in a terminal:", 11, UI.dim_color())
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		cmd_row.add_child(hint)
		cmd_row.add_child(_command(str(LOGIN_CMD[id])))
		cmd_m.add_child(cmd_row)
		rows.add_child(cmd_m)

	var b: Button
	match state:
		"ready":
			b = _primary_button("Use", func() -> void: use_provider.emit(id)) if primary else _soft_button("Use", func() -> void: use_provider.emit(id))
		"key":
			b = _soft_button("Add key", func() -> void: configure_provider.emit(id))
		"missing":
			b = _soft_button("Get it", func() -> void: OS.shell_open(str(Detector.LINKS.get(id, ""))))
		_:
			b = _soft_button("Check" if state != "login" else "Done", refresh)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size.x = UI.s(80)
	row.add_child(b)


# --- Small pieces -----------------------------------------------------------

func _logo(id: String, px: int) -> Control:
	var logo := UsageRing.new()
	logo.provider_id = id
	logo.draw_track = false
	logo.tooltip_text = ""
	logo.custom_minimum_size = Vector2(UI.s(px), UI.s(px))
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return logo


## Big logo on a soft circle.
func _badge(id: String, px: int) -> Control:
	var panel := PanelContainer.new()
	var sb := UI.box(UI.surface().lightened(0.04), px, px * 0.3, Color(UI.font_color(), 0.08), 1)
	sb.content_margin_top = UI.s(px * 0.3)
	sb.content_margin_bottom = UI.s(px * 0.3)
	panel.add_theme_stylebox_override("panel", sb)
	panel.add_child(_logo(id, px))
	return panel


func _label(text: String, px: int, color: Variant = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", UI.s(px))
	if color != null:
		l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _center(c: Control) -> Control:
	if c is Label:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return c
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	return h


func _spacer(px: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = UI.s(px)
	return c


## A shell command in a code pill with a copy button.
func _command(cmd: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(UI.code_bg(), 6, 4, Color(UI.font_color(), 0.1), 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UI.s(10))
	panel.add_child(h)
	var prompt := Label.new()
	prompt.text = "$"
	prompt.add_theme_color_override("font_color", UI.dim_color())
	var l := Label.new()
	l.text = cmd
	for x: Label in [prompt, l]:
		if UI.mono_font():
			x.add_theme_font_override("font", UI.mono_font())
		x.add_theme_font_size_override("font_size", UI.mono_size())
		h.add_child(x)
	l.custom_minimum_size.x = UI.s(120)
	var copy := UI.flat_icon_button("ActionCopy", "Copy")
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(cmd)
		copy.icon = UI.icon("StatusSuccess"))
	h.add_child(copy)
	return panel


func _primary_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(UI.s(140), UI.s(30))
	var a := UI.accent()
	b.add_theme_stylebox_override("normal", UI.box(a, 6, 12))
	b.add_theme_stylebox_override("hover", UI.box(a.lightened(0.12), 6, 12))
	b.add_theme_stylebox_override("pressed", UI.box(a.darkened(0.12), 6, 12))
	b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 6, 12, Color.WHITE, 1))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color(0.05, 0.07, 0.09) if a.get_luminance() > 0.55 else Color.WHITE)
	b.pressed.connect(on_press)
	return b


func _soft_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_stylebox_override("normal", UI.box(Color(UI.font_color(), 0.06), 6, 10))
	b.add_theme_stylebox_override("hover", UI.box(Color(UI.font_color(), 0.12), 6, 10))
	b.add_theme_stylebox_override("pressed", UI.box(Color(UI.font_color(), 0.04), 6, 10))
	b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 6, 10, UI.accent(), 1))
	b.pressed.connect(on_press)
	return b
