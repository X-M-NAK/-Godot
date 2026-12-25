@tool
extends VBoxContainer
## One chat message. Assistant messages render Markdown with code panels
## (copy / insert-at-cursor) and update incrementally while streaming.

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")
const MD := preload("res://addons/ia_dash/ui/markdown.gd")
const AttachmentChip := preload("res://addons/ia_dash/ui/attachment_chip.gd")
const ImageBlock := preload("res://addons/ia_dash/ui/image_block.gd")

signal link_clicked(meta: String)

var role := "assistant"
var _content: VBoxContainer
var _status: Label
var _blocks: Array[Control] = []
var _block_types: Array[String] = []
var _text := ""
var _dirty := false
var _last_render := 0
var _dots := 0
var _status_base := ""


func setup(p_role: String, title: String, subtitle: String = "") -> void:
	role = p_role
	add_theme_constant_override("separation", UI.s(4))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", UI.s(6))
	var name_label := Label.new()
	name_label.text = title
	name_label.add_theme_color_override("font_color", UI.accent() if role == "assistant" else UI.font_color())
	name_label.add_theme_font_size_override("font_size", UI.s(12))
	header.add_child(name_label)
	if not subtitle.is_empty():
		var sub := Label.new()
		sub.text = subtitle
		sub.add_theme_color_override("font_color", UI.dim_color())
		sub.add_theme_font_size_override("font_size", UI.s(11))
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(sub)
	add_child(header)

	var holder: Control
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", UI.s(8))
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if role == "user":
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UI.box(UI.surface(), 8, 10))
		panel.add_child(_content)
		holder = panel
	else:
		holder = _content
	add_child(holder)

	_status = Label.new()
	_status.visible = false
	_status.add_theme_color_override("font_color", UI.dim_color())
	_status.add_theme_font_size_override("font_size", UI.s(12))
	add_child(_status)
	set_process(false)


func set_plain(text: String) -> void:
	if text.strip_edges().is_empty():
		return
	var r := UI.rich_label()
	# @res://… mentions become links that open the file.
	var re := RegEx.create_from_string("@(res://[^\\s,;\"'`<>()\\[\\]]+)")
	var out := ""
	var at := 0
	for m in re.search_all(text):
		out += MD._escape(text.substr(at, m.get_start() - at))
		var p := m.get_string(1)
		out += "[url=%s][color=#%s]@%s[/color][/url]" % [p, UI.accent().lightened(0.25).to_html(false), p.get_file()]
		at = m.get_end()
	out += MD._escape(text.substr(at))
	r.text = out
	r.meta_clicked.connect(func(meta: Variant) -> void: link_clicked.emit(str(meta)))
	_content.add_child(r)


## Chips for a user message's images, pasted text and mentioned files.
func set_attachments(atts: Array) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", UI.s(4))
	flow.add_theme_constant_override("v_separation", UI.s(4))
	for a: Variant in atts:
		# Mentioned files already show as links in the text.
		if not a is Dictionary or str(a.get("type", "")) == "file":
			continue
		var chip := AttachmentChip.new()
		chip.setup(a, false)
		chip.link_clicked.connect(func(meta: String) -> void: link_clicked.emit(meta))
		flow.add_child(chip)
	if flow.get_child_count() == 0:
		flow.free()
		return
	_content.add_child(flow)


## A skill run: a chip with the skill's icon and name, then the user's extra words.
func set_skill(skill: Dictionary, extra: String) -> void:
	var row := HBoxContainer.new()
	var chip := Button.new()
	chip.text = str(skill.title)
	chip.icon = UI.icon(str(skill.icon))
	chip.tooltip_text = "/%s\n%s" % [skill.name, skill.description]
	chip.focus_mode = Control.FOCUS_NONE
	chip.mouse_default_cursor_shape = Control.CURSOR_ARROW
	chip.add_theme_color_override("font_color", UI.accent().lightened(0.25))
	chip.add_theme_color_override("font_hover_color", UI.accent().lightened(0.25))
	chip.add_theme_color_override("icon_normal_color", UI.accent().lightened(0.25))
	chip.add_theme_color_override("icon_hover_color", UI.accent().lightened(0.25))
	for st: String in ["normal", "hover", "pressed"]:
		chip.add_theme_stylebox_override(st, UI.box(Color(UI.accent(), 0.14), 12, 8, Color(UI.accent(), 0.4), 1))
	row.add_child(chip)
	_content.add_child(row)
	if not extra.is_empty():
		set_plain(extra)


func set_markdown(md: String) -> void:
	_text = md
	_render()


func append_delta(t: String) -> void:
	_text += t
	_dirty = true
	set_process(true)


func get_text() -> String:
	return _text


func set_status(text: String) -> void:
	_status_base = text.trim_suffix("…").trim_suffix("...")
	_status.visible = not text.is_empty()
	_status.text = text
	set_process(_status.visible or _dirty)


func finish() -> void:
	set_status("")
	_render()
	_dirty = false
	set_process(false)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _dirty and now - _last_render > 70:
		_render()
		_dirty = false
	if _status.visible and now % 400 < 20:
		_dots = (_dots + 1) % 4
		_status.text = _status_base + ".".repeat(_dots)
	if not _dirty and not _status.visible:
		set_process(false)


func _render() -> void:
	_last_render = Time.get_ticks_msec()
	var blocks := MD.split_blocks(_text)
	for i in blocks.size():
		var b: Dictionary = blocks[i]
		var same: bool = i < _blocks.size() and _block_types[i] == b.type
		if same and b.type == "image" and str(_blocks[i].get_meta("path", "")) != str(b.path):
			same = false
		if same:
			_update_block(_blocks[i], b)
		else:
			while _blocks.size() > i:
				_blocks.pop_back().queue_free()
				_block_types.pop_back()
			var node := _make_block(b)
			_content.add_child(node)
			_blocks.append(node)
			_block_types.append(b.type)
	while _blocks.size() > blocks.size():
		_blocks.pop_back().queue_free()
		_block_types.pop_back()


func _make_block(b: Dictionary) -> Control:
	if b.type == "image":
		var ib := ImageBlock.new()
		ib.setup(str(b.path), str(b.content))
		ib.set_meta("path", str(b.path))
		return ib
	if b.type == "text":
		var r := UI.rich_label()
		r.meta_clicked.connect(func(meta: Variant) -> void: link_clicked.emit(str(meta)))
		r.text = MD.to_bbcode(b.content, UI.md_colors())
		return r
	return _make_code_panel(b)


func _update_block(node: Control, b: Dictionary) -> void:
	if b.type == "image":
		return
	if b.type == "text":
		var bb := MD.to_bbcode(b.content, UI.md_colors())
		var r := node as RichTextLabel
		if r.text != bb:
			r.text = bb
	else:
		var te: TextEdit = node.get_meta("editor")
		if te.text != b.content:
			te.text = b.content


func _make_code_panel(b: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(UI.code_bg(), 6, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", UI.s(2))
	var hpad := MarginContainer.new()
	hpad.add_theme_constant_override("margin_left", UI.s(10))
	hpad.add_theme_constant_override("margin_right", UI.s(4))
	hpad.add_theme_constant_override("margin_top", UI.s(2))
	hpad.add_child(header)
	v.add_child(hpad)
	var lang := Label.new()
	lang.text = str(b.get("lang", "")) if not str(b.get("lang", "")).is_empty() else "code"
	lang.add_theme_color_override("font_color", UI.dim_color())
	lang.add_theme_font_size_override("font_size", UI.s(11))
	lang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(lang)

	var te := TextEdit.new()
	te.editable = false
	te.scroll_fit_content_height = true
	te.wrap_mode = TextEdit.LINE_WRAPPING_NONE
	te.context_menu_enabled = true
	te.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	te.add_theme_stylebox_override("normal", UI.box(Color(0, 0, 0, 0), 0, 10))
	te.add_theme_stylebox_override("read_only", UI.box(Color(0, 0, 0, 0), 0, 10))
	te.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if UI.mono_font():
		te.add_theme_font_override("font", UI.mono_font())
	te.add_theme_font_size_override("font_size", UI.mono_size())
	te.add_theme_color_override("font_readonly_color", UI.color("mono_color", UI.font_color()))
	var l := str(b.get("lang", "")).to_lower()
	if l in ["gdscript", "gd", "gdscript4", ""]:
		te.syntax_highlighter = GDScriptSyntaxHighlighter.new()
	te.text = b.content
	panel.set_meta("editor", te)
	v.add_child(te)

	var copy := UI.flat_icon_button("ActionCopy", "Copy code")
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(te.text)
		copy.icon = UI.icon("StatusSuccess")
		await get_tree().create_timer(1.2).timeout
		if is_instance_valid(copy):
			copy.icon = UI.icon("ActionCopy"))
	header.add_child(copy)
	if l in ["gdscript", "gd", "gdscript4", "glsl", "gdshader", "csharp", "cs", ""]:
		var insert := UI.flat_icon_button("Add", "Insert at the cursor of the open script")
		insert.pressed.connect(func() -> void: _insert_into_script(te.text))
		header.add_child(insert)
	return panel


func _insert_into_script(code: String) -> void:
	var se := EditorInterface.get_script_editor()
	var ed := se.get_current_editor() if se else null
	if ed == null or not ed.get_base_editor() is CodeEdit:
		EditorInterface.get_editor_toaster().push_toast("AI Dash: open a script first to insert code.", EditorToaster.SEVERITY_WARNING)
		return
	var ce: CodeEdit = ed.get_base_editor()
	ce.begin_complex_operation()
	if ce.has_selection():
		ce.delete_selection()
	ce.insert_text_at_caret(code)
	ce.end_complex_operation()
	EditorInterface.set_main_screen_editor("Script")
	ce.grab_focus()
