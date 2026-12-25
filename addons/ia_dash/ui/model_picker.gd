@tool
extends Button
## Composer chip showing the current model; click for a searchable list:
## suggested models, the ones the provider's API reports, or any typed id.
## The change applies from the next message of the current chat.

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")
const Settings := preload("res://addons/ia_dash/core/settings.gd")

signal model_changed(model: String)

## Shown before the API answers (and for CLIs, which have no model list endpoint).
const SUGGESTED := {
	"anthropic": ["claude-opus-5-5", "claude-sonnet-5-5", "claude-haiku-5-5", "claude-fable-5-2"],
	"openai": ["gpt-5", "gpt-5-mini"],
	"gemini": ["gemini-2.5-pro", "gemini-2.5-flash"],
	"openrouter": ["openrouter/auto", "anthropic/claude-opus-5-5", "anthropic/claude-sonnet-5-5", "openai/gpt-5", "google/gemini-2.5-pro"],
	"ollama": [],
	"custom": [],
	"claude_code": ["opus", "sonnet", "haiku"],
	"codex": [],
	"gemini_cli": ["gemini-2.5-pro", "gemini-2.5-flash"],
}

## Readable name: "claude-opus-5-5" -> "Opus 5.5", "sonnet" -> "Sonnet (latest)".
static func friendly(id: String) -> String:
	if id.is_empty():
		return "Auto"
	var bare := id.get_slice("/", id.get_slice_count("/") - 1)
	for fam: String in ["opus", "sonnet", "haiku", "fable", "mythos"]:
		if bare == fam:
			return fam.capitalize() + " (latest)"
		if bare.begins_with("claude-" + fam + "-"):
			var ver := bare.trim_prefix("claude-" + fam + "-")
			# Drop a date suffix (claude-haiku-4-5-20251001).
			var parts := ver.split("-")
			var nums: Array[String] = []
			for p in parts:
				if p.is_valid_int() and p.length() <= 2:
					nums.append(p)
			return "%s %s" % [fam.capitalize(), ".".join(nums)]
	if bare.begins_with("gemini-"):
		return "Gemini " + bare.trim_prefix("gemini-").replace("-", " ").capitalize().replace(" Pro", " Pro").replace("2 5", "2.5")
	if bare.begins_with("gpt-"):
		return "GPT-" + bare.trim_prefix("gpt-").replace("-", " ")
	if id == "openrouter/auto":
		return "Auto (OpenRouter picks)"
	return id


## provider id -> model ids the API returned (kept for the editor session).
static var _fetched: Dictionary = {}

var _popup: PopupPanel
var _search: LineEdit
var _list: VBoxContainer
var _status: Label
var _http: HTTPRequest
var _rows: Array[Button] = []
var _sel := 0


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	icon = UI.icon_any(["GuiOptionArrow", "GuiTreeArrowDown"])
	icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# The chip sizes to its text; long ids are shortened in refresh().
	clip_text = false
	add_theme_font_size_override("font_size", UI.s(12))
	add_theme_color_override("font_color", UI.dim_color())
	add_theme_color_override("icon_normal_color", UI.dim_color())
	add_theme_stylebox_override("hover", UI.box(Color(UI.font_color(), 0.07), 6, 6))
	add_theme_stylebox_override("pressed", UI.box(Color(UI.font_color(), 0.1), 6, 6))
	add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0), 6, 6))
	add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 6, 6, UI.accent(), 1))
	pressed.connect(_open)
	_http = HTTPRequest.new()
	_http.timeout = 15
	add_child(_http)
	_build_popup()
	refresh()


## Updates the chip from the settings (call after the provider changes).
func refresh() -> void:
	var id := Settings.current_provider()
	var m := Settings.current_model(id)
	var label := friendly(m)
	text = label if label.length() <= 24 else label.left(22) + "…"
	tooltip_text = "Model for this chat: %s\n%s\nClick to change. It applies from your next message." % [
		m if not m.is_empty() else "Auto (the CLI picks)", Settings.provider_preset(id).label]


func _build_popup() -> void:
	_popup = PopupPanel.new()
	_popup.add_theme_stylebox_override("panel", UI.box(UI.surface().darkened(0.12), 8, 6, Color(UI.font_color(), 0.12), 1))
	add_child(_popup)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.s(4))
	_popup.add_child(v)
	_search = LineEdit.new()
	_search.placeholder_text = "Search or type a model id"
	_search.right_icon = UI.icon("Search")
	_search.add_theme_stylebox_override("normal", UI.box(UI.surface(), 6, 8, Color(UI.font_color(), 0.08), 1))
	_search.add_theme_stylebox_override("focus", UI.box(UI.surface(), 6, 8, UI.accent(), 1))
	_search.text_changed.connect(func(_t: String) -> void: _render())
	_search.gui_input.connect(_on_search_key)
	v.add_child(_search)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", UI.s(11))
	_status.add_theme_color_override("font_color", UI.dim_color())
	_status.visible = false
	v.add_child(_status)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(UI.s(280), UI.s(220))
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", UI.s(1))
	scroll.add_child(_list)


func _open() -> void:
	_search.text = ""
	_render()
	var w := UI.s(300)
	var h := _popup.get_contents_minimum_size().y + UI.s(12)
	# Opens above the chip, right edges aligned (the composer sits at the bottom).
	var at := get_screen_position() + Vector2(size.x - w, -h - UI.s(4))
	_popup.popup(Rect2i(Vector2i(at), Vector2i(w, int(h))))
	_search.grab_focus.call_deferred()
	_fetch()


func _candidates() -> Array[String]:
	var id := Settings.current_provider()
	var out: Array[String] = []
	if str(Settings.provider_preset(id).kind) == "cli":
		out.append("")  # CLI default
	for m: String in SUGGESTED.get(id, []):
		if not out.has(m):
			out.append(m)
	for m: String in _fetched.get(id, []):
		if not out.has(m):
			out.append(m)
	var cur := Settings.current_model(id)
	if not out.has(cur):
		out.push_front(cur)
	return out


func _render() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	var id := Settings.current_provider()
	var cur := Settings.current_model(id)
	var q := _search.text.strip_edges()
	var ql := q.to_lower()
	var suggested: Array = SUGGESTED.get(id, [])
	for m in _candidates():
		if not ql.is_empty() and not m.to_lower().contains(ql) and not friendly(m).to_lower().contains(ql):
			continue
		_add_row(m, m == cur, suggested.has(m))
	if not q.is_empty() and not _candidates().has(q):
		_add_row(q, false, false, true)
	if _rows.is_empty():
		var none := Label.new()
		none.text = "  No model matches."
		none.add_theme_color_override("font_color", UI.dim_color())
		_list.add_child(none)
	_sel = 0
	for i in _rows.size():
		if _rows[i].get_meta("model") == cur:
			_sel = i
	_highlight()


func _add_row(model: String, current: bool, suggested: bool, typed: bool = false) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = UI.s(28)
	b.set_meta("model", model)
	var i := _rows.size()
	b.mouse_entered.connect(func() -> void:
		_sel = i
		_highlight())
	b.pressed.connect(func() -> void: _choose(model))
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = UI.s(8)
	h.offset_right = -UI.s(8)
	h.add_theme_constant_override("separation", UI.s(8))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var check := TextureRect.new()
	check.texture = UI.icon("Add" if typed else "GuiChecked" if current else "GuiRadioUnchecked")
	check.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	check.modulate = UI.accent().lightened(0.3) if current else Color(UI.dim_color(), 0.6)
	check.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(check)
	var l := Label.new()
	l.text = ("Use \"%s\"" % model) if typed else (friendly(model) if not model.is_empty() else "Auto (CLI decides)")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if current:
		l.add_theme_color_override("font_color", UI.accent().lightened(0.3))
	h.add_child(l)
	if not typed and not model.is_empty() and friendly(model) != model:
		var raw := Label.new()
		raw.text = model
		raw.add_theme_font_size_override("font_size", UI.s(10))
		raw.add_theme_color_override("font_color", UI.dim_color())
		raw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(raw)
	elif suggested and not typed:
		var tag := Label.new()
		tag.text = "suggested"
		tag.add_theme_font_size_override("font_size", UI.s(10))
		tag.add_theme_color_override("font_color", UI.dim_color())
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tag)
	_list.add_child(b)
	_rows.append(b)


func _highlight() -> void:
	for i in _rows.size():
		var st := UI.box(Color(UI.accent(), 0.18) if i == _sel else Color(0, 0, 0, 0), 4, 4)
		_rows[i].add_theme_stylebox_override("normal", st)
		_rows[i].add_theme_stylebox_override("hover", st)
		_rows[i].add_theme_stylebox_override("pressed", UI.box(Color(UI.accent(), 0.28), 4, 4))


func _on_search_key(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed):
		return
	var k := e as InputEventKey
	match k.keycode:
		KEY_UP, KEY_DOWN:
			if not _rows.is_empty():
				_sel = wrapi(_sel + (1 if k.keycode == KEY_DOWN else -1), 0, _rows.size())
				_highlight()
			_search.accept_event()
		KEY_ENTER, KEY_KP_ENTER:
			if not _rows.is_empty():
				_choose(str(_rows[_sel].get_meta("model")))
			_search.accept_event()
		KEY_ESCAPE:
			_popup.hide()
			_search.accept_event()


func _choose(model: String) -> void:
	_popup.hide()
	var id := Settings.current_provider()
	if model == Settings.current_model(id):
		return
	Settings.set_provider_value(id, "model", model)
	refresh()
	model_changed.emit(model)


## Asks the provider's API for its model list (once per editor session).
func _fetch() -> void:
	var id := Settings.current_provider()
	var p := Settings.provider_preset(id)
	if str(p.kind) == "cli" or _fetched.has(id):
		_status.visible = false
		return
	if bool(p.get("needs_key", false)) and Settings.api_key(id).is_empty():
		_show_status("Add an API key in Settings to list this provider's models.")
		return
	var key := Settings.api_key(id)
	var base := Settings.provider_value(id, "base_url").trim_suffix("/")
	var url := base + "/models"
	var headers := PackedStringArray()
	if str(p.kind) == "anthropic":
		url = base + "/v1/models?limit=100"
		headers = PackedStringArray(["x-api-key: " + key, "anthropic-version: 2026-10-21"])
	elif not key.is_empty():
		headers.append("Authorization: Bearer " + key)
	_http.cancel_request()
	if _http.request(url, headers) != OK:
		_show_status("Could not ask for the model list.")
		return
	_show_status("Loading models…")
	var res: Array = await _http.request_completed
	if res[0] != HTTPRequest.RESULT_SUCCESS or int(res[1]) != 200:
		_show_status("Could not load the model list (type an id instead).")
		return
	var data: Variant = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	var ids: Array[String] = []
	if data is Dictionary:
		for m: Variant in data.get("data", data.get("models", [])):
			if m is Dictionary:
				ids.append(str(m.get("id", m.get("name", ""))).trim_prefix("models/"))
	ids.sort()
	_fetched[id] = ids
	_status.visible = false
	if _popup.visible and Settings.current_provider() == id:
		_render()


func _show_status(t: String) -> void:
	_status.text = t
	_status.visible = true
