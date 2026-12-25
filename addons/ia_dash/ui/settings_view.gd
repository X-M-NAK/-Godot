@tool
extends VBoxContainer
## Settings page shown inside the dock (gear icon).

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")
const Settings := preload("res://addons/ia_dash/core/settings.gd")
const SSE := preload("res://addons/ia_dash/providers/sse_stream.gd")

signal back_pressed
signal provider_changed
signal position_changed(position: String)
signal approval_mode_changed(mode: String)
signal setup_requested
signal mcp_toggled

const CLI_MODEL_HINTS := {
	"claude_code": ["opus", "sonnet", "haiku", "claude-opus-5-5", "claude-sonnet-5-5"],
	"codex": [],
	"gemini_cli": ["gemini-2.5-pro", "gemini-2.5-flash"],
}

var _edit_provider := ""
var _provider_pick: OptionButton
var _help: Label
var _key_row: Control
var _key: LineEdit
var _url_row: Control
var _url: LineEdit
var _model: LineEdit
var _models_btn: MenuButton
var _exe_row: Control
var _exe: LineEdit
var _args_row: Control
var _args: LineEdit
var _status: Label
var _http: HTTPRequest
var _allowed_label: Label


var _mcp_status: Label
var _mcp_copy: Button
var _mcp_command := ""


func _ready() -> void:
	add_theme_constant_override("separation", UI.s(8))
	var top := HBoxContainer.new()
	var back := UI.flat_icon_button("Back", "Back to chat")
	back.pressed.connect(func() -> void: back_pressed.emit())
	top.add_child(back)
	var title := Label.new()
	title.text = "AI Dash settings"
	title.add_theme_font_size_override("font_size", UI.s(15))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var setup := Button.new()
	setup.text = "Connect an AI…"
	setup.flat = true
	setup.tooltip_text = "See which AIs this computer can use"
	setup.pressed.connect(func() -> void: setup_requested.emit())
	top.add_child(setup)
	add_child(top)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", UI.s(10))
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, UI.s(4))
	pad.add_child(body)
	scroll.add_child(pad)

	_http = HTTPRequest.new()
	_http.timeout = 20
	add_child(_http)

	# --- Provider ---
	body.add_child(_section("AI provider"))
	_provider_pick = OptionButton.new()
	for id: String in Settings.PROVIDER_ORDER:
		_provider_pick.add_item(Settings.provider_preset(id).label)
		_provider_pick.set_item_metadata(_provider_pick.item_count - 1, id)
	_provider_pick.item_selected.connect(func(i: int) -> void: _load_provider(str(_provider_pick.get_item_metadata(i))))
	body.add_child(_field("Configure", _provider_pick))
	_help = Label.new()
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.add_theme_color_override("font_color", UI.dim_color())
	_help.add_theme_font_size_override("font_size", UI.s(12))
	body.add_child(_help)

	_key = LineEdit.new()
	_key.secret = true
	_key.placeholder_text = "Paste your API key"
	_key.text_changed.connect(func(t: String) -> void: Settings.set_value("providers/%s/api_key" % _edit_provider, t.strip_edges()))
	var key_box := HBoxContainer.new()
	_key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key_box.add_child(_key)
	var reveal := UI.flat_icon_button("GuiVisibilityVisible", "Show / hide key")
	reveal.toggle_mode = true
	reveal.toggled.connect(func(on: bool) -> void:
		_key.secret = not on
		reveal.icon = UI.icon("GuiVisibilityHidden" if on else "GuiVisibilityVisible"))
	key_box.add_child(reveal)
	_key_row = _field("API key", key_box)
	body.add_child(_key_row)

	_url = LineEdit.new()
	_url.text_changed.connect(func(t: String) -> void: Settings.set_provider_value(_edit_provider, "base_url", t.strip_edges()))
	_url_row = _field("Base URL", _url)
	body.add_child(_url_row)

	var model_box := HBoxContainer.new()
	_model = LineEdit.new()
	_model.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_model.text_changed.connect(func(t: String) -> void:
		Settings.set_provider_value(_edit_provider, "model", t.strip_edges())
		provider_changed.emit())
	model_box.add_child(_model)
	_models_btn = MenuButton.new()
	_models_btn.text = "Fetch"
	_models_btn.tooltip_text = "List the models available to this provider"
	_models_btn.flat = false
	_models_btn.about_to_popup.connect(_fetch_models)
	_models_btn.get_popup().index_pressed.connect(func(i: int) -> void:
		var m := _models_btn.get_popup().get_item_text(i)
		if m.begins_with("("):
			return
		_model.text = m
		_model.text_changed.emit(m))
	model_box.add_child(_models_btn)
	body.add_child(_field("Model", model_box))

	_exe = LineEdit.new()
	_exe.placeholder_text = "Command name or full path"
	_exe.text_changed.connect(func(t: String) -> void: Settings.set_provider_value(_edit_provider, "exe", t.strip_edges()))
	_exe_row = _field("Executable", _exe)
	body.add_child(_exe_row)
	_args = LineEdit.new()
	_args.placeholder_text = "Optional extra arguments"
	_args.text_changed.connect(func(t: String) -> void: Settings.set_provider_value(_edit_provider, "extra_args", t))
	_args_row = _field("Extra args", _args)
	body.add_child(_args_row)

	var btns := HBoxContainer.new()
	var test := Button.new()
	test.text = "Test connection"
	test.pressed.connect(_test_connection)
	btns.add_child(test)
	var use := Button.new()
	use.text = "Use this provider"
	use.pressed.connect(func() -> void:
		Settings.set_value("provider", _edit_provider)
		provider_changed.emit()
		_set_status("Now using %s." % Settings.provider_preset(_edit_provider).label, UI.success()))
	btns.add_child(use)
	body.add_child(btns)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_status)
	var privacy := Label.new()
	privacy.text = "API keys are stored in your editor settings (per user, outside the project), so they are never committed to version control."
	privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	privacy.add_theme_color_override("font_color", UI.dim_color())
	privacy.add_theme_font_size_override("font_size", UI.s(11))
	body.add_child(privacy)

	# --- Behavior ---
	body.add_child(_section("Approvals"))
	var approval := OptionButton.new()
	approval.add_item("Ask before every change")
	approval.set_item_metadata(0, Settings.APPROVAL_ASK)
	approval.add_item("Auto: ask only for risky changes")
	approval.set_item_metadata(1, Settings.APPROVAL_AUTO)
	approval.add_item("Full access: never ask")
	approval.set_item_metadata(2, Settings.APPROVAL_FULL)
	for i in approval.item_count:
		if approval.get_item_metadata(i) == Settings.get_value("approval_mode"):
			approval.select(i)
	approval.item_selected.connect(func(i: int) -> void: approval_mode_changed.emit(str(approval.get_item_metadata(i))))
	body.add_child(_field("Mode", approval))
	var approval_help := Label.new()
	approval_help.text = "Reading the project never needs approval. Every change is backed up and can be undone from the chat. Auto asks for deletions, project settings, scene files edited as text, large rewrites and code that runs programs or deletes files."
	approval_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	approval_help.add_theme_color_override("font_color", UI.dim_color())
	approval_help.add_theme_font_size_override("font_size", UI.s(12))
	body.add_child(approval_help)
	var allowed_box := HBoxContainer.new()
	_allowed_label = Label.new()
	_allowed_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_allowed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	allowed_box.add_child(_allowed_label)
	var reset := Button.new()
	reset.text = "Reset"
	reset.tooltip_text = "Ask again for tools you marked 'Always allow'"
	reset.pressed.connect(func() -> void:
		Settings.clear_always_allowed()
		_refresh_allowed())
	allowed_box.add_child(reset)
	body.add_child(allowed_box)

	body.add_child(_section("Context"))
	body.add_child(_check("Attach the open script by default", "include_open_script"))
	body.add_child(_check("Attach selected nodes by default", "include_selection"))
	body.add_child(_check("Scan the project when the editor starts", "auto_scan"))
	var steps := SpinBox.new()
	steps.min_value = 1
	steps.max_value = 100
	steps.value = int(Settings.get_value("max_steps"))
	steps.value_changed.connect(func(v: float) -> void: Settings.set_value("max_steps", int(v)))
	body.add_child(_field("Max tool steps", steps))
	var effort := OptionButton.new()
	for e in ["default", "low", "medium", "high", "xhigh", "max"]:
		effort.add_item(e)
	var cur_effort := str(Settings.get_value("effort"))
	effort.select(maxi(0, ["", "low", "medium", "high", "xhigh", "max"].find(cur_effort)))
	effort.item_selected.connect(func(i: int) -> void:
		Settings.set_value("effort", "" if i == 0 else effort.get_item_text(i))
		provider_changed.emit())
	body.add_child(_field("Claude effort", effort))

	body.add_child(_section("Editor MCP server"))
	var mcp_on := CheckBox.new()
	mcp_on.text = "Let AI agents use the editor (scenes, nodes, run the game)"
	mcp_on.button_pressed = bool(Settings.get_value("mcp_enabled"))
	mcp_on.toggled.connect(func(on: bool) -> void:
		Settings.set_value("mcp_enabled", on)
		mcp_toggled.emit())
	body.add_child(mcp_on)
	var mcp_row := HBoxContainer.new()
	_mcp_status = Label.new()
	_mcp_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mcp_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mcp_status.add_theme_font_size_override("font_size", UI.s(12))
	mcp_row.add_child(_mcp_status)
	_mcp_copy = Button.new()
	_mcp_copy.text = "Copy Claude Code command"
	_mcp_copy.icon = UI.icon("ActionCopy")
	_mcp_copy.tooltip_text = "Adds this editor to Claude Code used outside AI Dash (terminal, other apps)"
	_mcp_copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_mcp_command)
		_mcp_copy.text = "Copied")
	mcp_row.add_child(_mcp_copy)
	body.add_child(mcp_row)
	var mcp_help := Label.new()
	mcp_help.text = "Claude Code inside AI Dash connects automatically. Changes still need your approval here, following the mode above. The server only listens on this computer and needs a secret token."
	mcp_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mcp_help.add_theme_color_override("font_color", UI.dim_color())
	mcp_help.add_theme_font_size_override("font_size", UI.s(12))
	body.add_child(mcp_help)

	body.add_child(_section("Dock"))
	var pos := OptionButton.new()
	for p: String in ["right", "left", "bottom"]:
		pos.add_item(p.capitalize())
		pos.set_item_metadata(pos.item_count - 1, p)
		if p == Settings.get_value("dock_position"):
			pos.select(pos.item_count - 1)
	pos.item_selected.connect(func(i: int) -> void:
		var p := str(pos.get_item_metadata(i))
		Settings.set_value("dock_position", p)
		position_changed.emit(p))
	body.add_child(_field("Position", pos))
	var dock_help := Label.new()
	dock_help.text = "You can also drag the AI Dash tab to any dock slot or float it as a window."
	dock_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock_help.add_theme_color_override("font_color", UI.dim_color())
	dock_help.add_theme_font_size_override("font_size", UI.s(12))
	body.add_child(dock_help)


## Shows whether the MCP server is running. mcp: core/mcp_server.gd
func refresh_mcp(mcp: Node) -> void:
	if _mcp_status == null:
		return
	_mcp_copy.text = "Copy Claude Code command"
	if mcp.running():
		_mcp_status.text = "Running at " + mcp.url()
		_mcp_status.add_theme_color_override("font_color", UI.success())
		_mcp_command = mcp.claude_add_command()
		_mcp_copy.visible = true
	else:
		_mcp_status.text = "Off" if mcp.last_error.is_empty() else "Not running: " + mcp.last_error
		_mcp_status.add_theme_color_override("font_color", UI.dim_color() if mcp.last_error.is_empty() else UI.warning())
		_mcp_copy.visible = false


func open() -> void:
	var id := Settings.current_provider()
	for i in _provider_pick.item_count:
		if _provider_pick.get_item_metadata(i) == id:
			_provider_pick.select(i)
	_load_provider(id)
	_refresh_allowed()
	_set_status("", UI.font_color())


## Opens settings with a given provider ready to configure.
func open_for(id: String) -> void:
	open()
	for i in _provider_pick.item_count:
		if _provider_pick.get_item_metadata(i) == id:
			_provider_pick.select(i)
	_load_provider(id)


func _load_provider(id: String) -> void:
	_edit_provider = id
	var p := Settings.provider_preset(id)
	var is_cli := str(p.kind) == "cli"
	_help.text = str(p.get("help", ""))
	_key_row.visible = not is_cli
	_url_row.visible = not is_cli
	_exe_row.visible = is_cli
	_args_row.visible = is_cli
	_key.set_block_signals(true)
	_key.text = str(Settings.get_value("providers/%s/api_key" % id, ""))
	_key.placeholder_text = "Paste your API key" + (" (or set %s)" % p.env if not str(p.get("env", "")).is_empty() else "") + ("" if p.get("needs_key", true) else " — optional")
	_key.set_block_signals(false)
	_url.set_block_signals(true)
	_url.text = Settings.provider_value(id, "base_url")
	_url.set_block_signals(false)
	_model.set_block_signals(true)
	_model.text = Settings.current_model(id)
	_model.placeholder_text = "CLI default" if is_cli else "model id"
	_model.set_block_signals(false)
	_exe.set_block_signals(true)
	_exe.text = Settings.provider_value(id, "exe")
	_exe.set_block_signals(false)
	_args.set_block_signals(true)
	_args.text = Settings.provider_value(id, "extra_args")
	_args.set_block_signals(false)
	_set_status("", UI.font_color())


func _refresh_allowed() -> void:
	var list := Settings.always_allowed()
	_allowed_label.text = "Always allowed here: " + (", ".join(list) if not list.is_empty() else "none")


func _section(text: String) -> Control:
	var v := VBoxContainer.new()
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_size_override("font_size", UI.s(11))
	l.add_theme_color_override("font_color", UI.accent())
	v.add_child(l)
	v.add_child(HSeparator.new())
	return v


func _field(label: String, control: Control) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UI.s(8))
	var l := Label.new()
	l.text = label
	l.custom_minimum_size.x = UI.s(96)
	l.add_theme_color_override("font_color", UI.dim_color())
	h.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(control)
	return h


func _check(text: String, key: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = bool(Settings.get_value(key))
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	return c


func _set_status(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)


# --- Network helpers ---------------------------------------------------------

func _models_request() -> Dictionary:
	var id := _edit_provider
	var p := Settings.provider_preset(id)
	var key := Settings.api_key(id)
	var base := Settings.provider_value(id, "base_url").trim_suffix("/")
	if str(p.kind) == "anthropic":
		return {"url": base + "/v1/models?limit=100", "headers": PackedStringArray(["x-api-key: " + key, "anthropic-version: 2026-10-21"])}
	var headers := PackedStringArray()
	if not key.is_empty():
		headers.append("Authorization: Bearer " + key)
	return {"url": base + "/models", "headers": headers}


func _fetch_models() -> void:
	var popup := _models_btn.get_popup()
	popup.clear()
	var p := Settings.provider_preset(_edit_provider)
	if str(p.kind) == "cli":
		var hints: Array = CLI_MODEL_HINTS.get(_edit_provider, [])
		if hints.is_empty():
			popup.add_item("(type a model id, or leave empty for the CLI default)")
		for m: String in hints:
			popup.add_item(m)
		return
	popup.add_item("(loading…)")
	var req := _models_request()
	_http.cancel_request()
	var err := _http.request(req.url, req.headers)
	if err != OK:
		popup.set_item_text(0, "(request failed)")
		return
	var res: Array = await _http.request_completed
	popup.clear()
	var code: int = res[1]
	var body: String = (res[3] as PackedByteArray).get_string_from_utf8()
	if code != 200:
		popup.add_item("(HTTP %d — check key / URL)" % code)
		_set_status(SSE._describe_http_error(code, body), UI.error())
		return
	var data: Variant = JSON.parse_string(body)
	var ids: Array[String] = []
	if data is Dictionary:
		for m: Variant in data.get("data", data.get("models", [])):
			if m is Dictionary:
				ids.append(str(m.get("id", m.get("name", ""))).trim_prefix("models/"))
	ids.sort()
	if ids.is_empty():
		popup.add_item("(no models returned)")
	for i: String in ids:
		popup.add_item(i)


func _test_connection() -> void:
	var p := Settings.provider_preset(_edit_provider)
	if str(p.kind) == "cli":
		_set_status("Checking %s…" % Settings.provider_value(_edit_provider, "exe"), UI.dim_color())
		var out: Array = []
		var exe := Settings.provider_value(_edit_provider, "exe")
		var code := -1
		if OS.get_name() == "Windows":
			code = OS.execute("cmd.exe", ["/d", "/c", exe, "--version"], out, true)
		else:
			code = OS.execute("/bin/sh", ["-c", "'%s' --version" % exe.replace("'", "")], out, true)
		var text := "".join(out).strip_edges()
		if code == 0:
			_set_status("Found: %s" % text.left(200), UI.success())
		else:
			_set_status("Could not run '%s' (%s). Install it, log in once in a terminal, or set the full path." % [exe, text.left(200)], UI.error())
		return
	if bool(p.get("needs_key", false)) and Settings.api_key(_edit_provider).is_empty():
		_set_status("Add an API key first.", UI.warning())
		return
	_set_status("Connecting…", UI.dim_color())
	var req := _models_request()
	_http.cancel_request()
	if _http.request(req.url, req.headers) != OK:
		_set_status("Request failed. Check the base URL.", UI.error())
		return
	var res: Array = await _http.request_completed
	var code2: int = res[1]
	if res[0] != HTTPRequest.RESULT_SUCCESS:
		_set_status("Could not reach %s (network error %d)." % [req.url, res[0]], UI.error())
	elif code2 == 200:
		_set_status("Connected. Your key works.", UI.success())
	else:
		_set_status(SSE._describe_http_error(code2, (res[3] as PackedByteArray).get_string_from_utf8()), UI.error())
