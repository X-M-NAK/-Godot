@tool
extends EditorDock
## The AI Dash dock: project status strip, problems list, chat and composer.
## Adapts to vertical (left/right) and horizontal (bottom) dock slots.

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")
const Settings := preload("res://addons/ia_dash/core/settings.gd")
const Session := preload("res://addons/ia_dash/core/chat_session.gd")
const Tools := preload("res://addons/ia_dash/core/tools.gd")
const MessageView := preload("res://addons/ia_dash/ui/message_view.gd")
const ToolCard := preload("res://addons/ia_dash/ui/tool_card.gd")
const SettingsView := preload("res://addons/ia_dash/ui/settings_view.gd")
const MD := preload("res://addons/ia_dash/ui/markdown.gd")
const UsageRing := preload("res://addons/ia_dash/ui/usage_ring.gd")
const OnboardingView := preload("res://addons/ia_dash/ui/onboarding_view.gd")
const StepsGroup := preload("res://addons/ia_dash/ui/steps_group.gd")
const McpServer := preload("res://addons/ia_dash/core/mcp_server.gd")
const HistoryView := preload("res://addons/ia_dash/ui/history_view.gd")
const Skills := preload("res://addons/ia_dash/core/skills.gd")
const Detector := preload("res://addons/ia_dash/core/ai_detector.gd")
const Attachments := preload("res://addons/ia_dash/core/attachments.gd")
const AttachmentChip := preload("res://addons/ia_dash/ui/attachment_chip.gd")
const ModelPicker := preload("res://addons/ia_dash/ui/model_picker.gd")
const ImageBlock := preload("res://addons/ia_dash/ui/image_block.gd")

signal position_requested(position: String)

## Start-screen buttons besides the skills marked "start: true".
const SUGGESTIONS := [
	["Analyze this project", "Analyze this project: what kind of game it is, how it is structured, and the 5 most valuable improvements you would make.", "Search"],
]

var session: Session
var _layout := DOCK_LAYOUT_VERTICAL

var _root: VBoxContainer
var _chat_page: VBoxContainer
var _settings_page: SettingsView
var _onboarding: OnboardingView
var _history: HistoryView
var _connect_notice: Button
var _provider_pick: OptionButton
var _model_pick: ModelPicker
var _ring: UsageRing
var _project_btn: Button
var _issues_btn: Button
var _main_box: BoxContainer
var _chat_col: VBoxContainer
var _side: PanelContainer
var _problems: ItemList
var _problems_title: Label
var _scroll: ScrollContainer
var _messages: VBoxContainer
var _empty: Control
var _input: TextEdit
var _skill_menu: PanelContainer
var _skill_list: VBoxContainer
var _skill_items: Array[Dictionary] = []
var _skill_sel := 0
## "skill" (/ menu) or "mention" (@ menu): what the popup above the input lists.
var _menu_mode := "skill"
var _menu_head: Label
## Images and pasted text waiting to go with the next message.
var _pending: Array = []
var _tray: HFlowContainer
var _image_dialog: EditorFileDialog
var _start_grid: HFlowContainer
## Last chats on the empty screen: featured latest + two more + "See all".
var _recent: VBoxContainer
var _send: Button
var _attach_script: Button
var _attach_sel: Button
var _approval: OptionButton
var _current: MessageView
## Open block that collects the current run of tool steps.
var _steps: StepsGroup
## Local MCP server so agent CLIs (and other MCP clients) can use the editor.
var mcp: McpServer
var _cards: Dictionary = {}
var _stick_bottom := true
var _side_open := false


func _init() -> void:
	title = "AI Dash"
	layout_key = "IADash"
	available_layouts = DOCK_LAYOUT_VERTICAL | DOCK_LAYOUT_HORIZONTAL | DOCK_LAYOUT_FLOATING
	name = "IADash"


func _ready() -> void:
	session = Session.new()
	session.name = "Session"
	add_child(session)
	mcp = McpServer.new()
	mcp.name = "McpServer"
	mcp.session = session
	mcp.state_changed.connect(_on_mcp_state)
	add_child(mcp)
	_build()
	_connect_session()
	_rebuild_history()
	_refresh_provider_ui()
	_onboarding._detector.finished.connect(func(_r: Dictionary) -> void: _update_connect_notice())
	_onboarding.refresh.call_deferred()
	if not bool(Settings.get_value("onboarded")):
		_show_onboarding.call_deferred(true)
	if bool(Settings.get_value("auto_scan")):
		_rescan.call_deferred(false)


func _update_layout(layout: int) -> void:
	_layout = layout
	_apply_layout()


# --- Build UI -----------------------------------------------------------------

func _build() -> void:
	custom_minimum_size = Vector2(UI.s(260), UI.s(220))
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, UI.s(6))
	add_child(margin)
	_root = VBoxContainer.new()
	_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(_root)

	_chat_page = VBoxContainer.new()
	_chat_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_page.add_theme_constant_override("separation", UI.s(6))
	_root.add_child(_chat_page)

	_settings_page = SettingsView.new()
	_settings_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_page.visible = false
	_root.add_child(_settings_page)
	_settings_page.back_pressed.connect(func() -> void: _show_settings(false))
	_settings_page.provider_changed.connect(_refresh_provider_ui)
	_settings_page.position_changed.connect(func(p: String) -> void: position_requested.emit(p))
	_settings_page.approval_mode_changed.connect(_set_approval_mode)
	_settings_page.setup_requested.connect(func() -> void: _show_onboarding(true))
	_settings_page.mcp_toggled.connect(func() -> void: mcp.restart())
	_settings_page.ready.connect(func() -> void: _settings_page.refresh_mcp(mcp))

	_history = HistoryView.new()
	_history.session = session
	_history.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history.visible = false
	_root.add_child(_history)
	_history.back_pressed.connect(func() -> void: _show_history(false))
	_history.open_requested.connect(func(path: String) -> void:
		session.open_chat(path)
		_show_history(false))
	_history.delete_requested.connect(func(path: String) -> void: session.delete_chat(path))
	_history.new_chat_requested.connect(func() -> void:
		session.new_chat()
		_show_history(false))

	_onboarding = OnboardingView.new()
	_onboarding.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_onboarding.visible = false
	_root.add_child(_onboarding)
	_onboarding.use_provider.connect(func(id: String) -> void:
		Settings.set_value("provider", id)
		Settings.set_value("onboarded", true)
		_show_onboarding(false))
	_onboarding.configure_provider.connect(func(id: String) -> void:
		Settings.set_value("onboarded", true)
		_show_onboarding(false)
		_show_settings(true)
		_settings_page.open_for(id))
	_onboarding.closed.connect(func() -> void:
		Settings.set_value("onboarded", true)
		_show_onboarding(false))

	_build_top_bar()
	_build_status_strip()

	_main_box = BoxContainer.new()
	_main_box.vertical = true
	_main_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main_box.add_theme_constant_override("separation", UI.s(6))
	_chat_page.add_child(_main_box)

	_build_side_panel()
	_chat_col = VBoxContainer.new()
	_chat_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_col.add_theme_constant_override("separation", UI.s(6))
	_main_box.add_child(_chat_col)
	_build_messages()
	_build_composer()
	_apply_layout()


func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", UI.s(4))
	_chat_page.add_child(bar)
	_provider_pick = OptionButton.new()
	_provider_pick.tooltip_text = "AI provider"
	_provider_pick.fit_to_longest_item = false
	_provider_pick.clip_text = true
	_provider_pick.custom_minimum_size.x = UI.s(110)
	_provider_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_provider_pick.size_flags_stretch_ratio = 1.2
	for id: String in Settings.PROVIDER_ORDER:
		_provider_pick.add_item(Settings.provider_preset(id).short)
		_provider_pick.set_item_metadata(_provider_pick.item_count - 1, id)
	_provider_pick.item_selected.connect(func(i: int) -> void:
		Settings.set_value("provider", str(_provider_pick.get_item_metadata(i)))
		_refresh_provider_ui())
	bar.add_child(_provider_pick)
	_ring = UsageRing.new()
	bar.add_child(_ring)
	var hist_btn := UI.flat_icon_button("History", "Chats")
	hist_btn.pressed.connect(func() -> void: _show_history(true))
	bar.add_child(hist_btn)
	var new_btn := UI.flat_icon_button("Add", "New chat")
	new_btn.pressed.connect(func() -> void: session.new_chat())
	bar.add_child(new_btn)
	var gear := UI.flat_icon_button("Tools", "Settings")
	gear.pressed.connect(func() -> void: _show_settings(true))
	bar.add_child(gear)


func _build_status_strip() -> void:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", UI.s(4))
	_chat_page.add_child(strip)
	_project_btn = Button.new()
	_project_btn.flat = true
	_project_btn.icon = UI.icon("Godot")
	_project_btn.text = "Scanning project…"
	_project_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_project_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_project_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_project_btn.add_theme_color_override("font_color", UI.dim_color())
	_project_btn.tooltip_text = "Detected project type. Click to show or hide the problems list."
	_project_btn.pressed.connect(_toggle_side)
	strip.add_child(_project_btn)
	_issues_btn = Button.new()
	_issues_btn.flat = true
	_issues_btn.tooltip_text = "Problems found by the static scan"
	_issues_btn.pressed.connect(_toggle_side)
	strip.add_child(_issues_btn)
	var rescan := UI.flat_icon_button("Reload", "Rescan the project (also compiles every script)")
	rescan.pressed.connect(func() -> void: _rescan(true))
	strip.add_child(rescan)


func _build_side_panel() -> void:
	_side = PanelContainer.new()
	_side.add_theme_stylebox_override("panel", UI.box(Color(UI.surface(), 0.6), 6, 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.s(4))
	_side.add_child(v)
	var h := HBoxContainer.new()
	_problems_title = Label.new()
	_problems_title.text = "Problems"
	_problems_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_problems_title)
	var fix := Button.new()
	fix.text = "Ask AI to fix"
	fix.icon = UI.icon("Debug")
	fix.tooltip_text = "Send the problem list to the AI and ask for fixes"
	fix.pressed.connect(func() -> void:
		_send_text("These problems were found by AI Dash's scan. Explain each real one and propose fixes (apply them if they are safe):\n\n" + session.scanner.diagnostics_markdown()))
	h.add_child(fix)
	v.add_child(h)
	_problems = ItemList.new()
	_problems.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_problems.custom_minimum_size.y = UI.s(90)
	_problems.auto_height = false
	_problems.allow_reselect = true
	_problems.item_activated.connect(_open_problem)
	_problems.item_clicked.connect(func(i: int, _p: Vector2, _b: int) -> void: _open_problem(i))
	v.add_child(_problems)
	_side.visible = false
	_main_box.add_child(_side)


func _build_messages() -> void:
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = false
	_chat_col.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", UI.s(8))
	_scroll.add_child(pad)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_child(stack)
	_messages = VBoxContainer.new()
	_messages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_messages.add_theme_constant_override("separation", UI.s(12))
	stack.add_child(_messages)
	_empty = _build_empty_state()
	stack.add_child(_empty)
	var vbar := _scroll.get_v_scroll_bar()
	vbar.changed.connect(func() -> void:
		if _stick_bottom:
			_scroll.scroll_vertical = int(vbar.max_value))
	vbar.value_changed.connect(func(v: float) -> void:
		_stick_bottom = v >= vbar.max_value - vbar.page - UI.s(24))


func _build_empty_state() -> Control:
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", UI.s(8))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = UI.s(12)
	center.add_child(spacer)
	# Hero: the plugin mark in a soft accent circle, then a bold title.
	var badge := PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ring := UI.box(Color(UI.accent(), 0.14), 999, 12, Color(UI.accent(), 0.35), 1)
	# UI.box pads less vertically; a circle needs equal margins and a square size.
	ring.set_content_margin_all(UI.s(11))
	ring.corner_detail = 24
	badge.add_theme_stylebox_override("panel", ring)
	badge.custom_minimum_size = Vector2(UI.s(48), UI.s(48))
	var mark := TextureRect.new()
	mark.texture = _logo_texture(UI.s(26))
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.custom_minimum_size = Vector2(UI.s(26), UI.s(26))
	mark.modulate = UI.accent().lightened(0.35)
	badge.add_child(mark)
	center.add_child(badge)
	var title_l := RichTextLabel.new()
	title_l.bbcode_enabled = true
	title_l.fit_content = true
	title_l.scroll_active = false
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bold := UI.theme().get_font("bold", "EditorFonts") if UI.theme() and UI.theme().has_font("bold", "EditorFonts") else null
	if bold:
		title_l.add_theme_font_override("normal_font", bold)
	title_l.add_theme_font_size_override("normal_font_size", UI.s(20))
	# The editor theme gives RichTextLabel a dark panel: the title sits on the dock itself.
	title_l.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	title_l.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	title_l.text = "[center]What are we working on [color=#%s]today?[/color][/center]" % UI.accent().lightened(0.3).to_html(false)
	center.add_child(title_l)
	var gap := Control.new()
	gap.custom_minimum_size.y = UI.s(4)
	center.add_child(gap)
	_connect_notice = Button.new()
	_connect_notice.visible = false
	_connect_notice.icon = UI.icon("StatusWarning")
	_connect_notice.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_connect_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_connect_notice.add_theme_color_override("font_color", UI.warning())
	_connect_notice.add_theme_stylebox_override("normal", UI.box(Color(UI.warning(), 0.1), 6, 8, Color(UI.warning(), 0.45), 1))
	_connect_notice.add_theme_stylebox_override("hover", UI.box(Color(UI.warning(), 0.18), 6, 8, UI.warning(), 1))
	_connect_notice.pressed.connect(func() -> void: _show_onboarding(true))
	center.add_child(_connect_notice)
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", UI.s(6))
	grid.add_theme_constant_override("v_separation", UI.s(6))
	_start_grid = grid
	center.add_child(grid)
	_fill_start_buttons()
	_recent = VBoxContainer.new()
	_recent.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_recent.add_theme_constant_override("separation", UI.s(4))
	center.add_child(_recent)
	# Readable width: full width in a narrow dock, capped in a wide one.
	center.resized.connect(func() -> void:
		_recent.custom_minimum_size.x = minf(center.size.x, UI.s(460)))
	var bottom := Control.new()
	bottom.custom_minimum_size.y = UI.s(12)
	center.add_child(bottom)
	return center


## The plugin's 16 px SVG mark, rasterized sharp at the wanted size.
func _logo_texture(px: int) -> Texture2D:
	var svg := FileAccess.get_file_as_string("res://addons/ia_dash/icons/ia_dash.svg")
	var img := Image.new()
	if svg.is_empty() or img.load_svg_from_string(svg, px / 16.0) != OK:
		return UI.icon("Node")
	return ImageTexture.create_from_image(img)


## Fills the "Recent" block of the empty screen from the chat history.
func _fill_recent() -> void:
	if _recent == null:
		return
	for c in _recent.get_children():
		_recent.remove_child(c)
		c.queue_free()
	var chats := session.list_chats()
	if chats.is_empty():
		_recent.visible = false
		return
	_recent.visible = true
	var gap := Control.new()
	gap.custom_minimum_size.y = UI.s(14)
	_recent.add_child(gap)
	var head := HBoxContainer.new()
	var hl := Label.new()
	hl.text = "RECENT CHATS"
	hl.add_theme_font_size_override("font_size", UI.s(10))
	hl.add_theme_color_override("font_color", UI.dim_color())
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	var count := Label.new()
	count.text = str(chats.size())
	count.add_theme_font_size_override("font_size", UI.s(10))
	count.add_theme_color_override("font_color", UI.dim_color())
	head.add_child(count)
	var head_pad := MarginContainer.new()
	head_pad.add_theme_constant_override("margin_left", UI.s(4))
	head_pad.add_theme_constant_override("margin_right", UI.s(4))
	head_pad.add_child(head)
	_recent.add_child(head_pad)
	_recent.add_child(_recent_featured(chats[0]))
	for i in range(1, mini(3, chats.size())):
		_recent.add_child(_recent_row(chats[i]))
	var more := Button.new()
	more.text = "See all chats" if chats.size() > 3 else "Open chat history"
	more.icon = UI.icon("History")
	more.flat = true
	more.alignment = HORIZONTAL_ALIGNMENT_CENTER
	more.add_theme_color_override("font_color", UI.dim_color())
	more.add_theme_color_override("icon_normal_color", UI.dim_color())
	more.add_theme_color_override("font_hover_color", UI.accent().lightened(0.25))
	more.add_theme_color_override("icon_hover_color", UI.accent().lightened(0.25))
	more.add_theme_stylebox_override("hover", UI.box(Color(UI.accent(), 0.08), 6, 8))
	more.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 6, 8, UI.accent(), 1))
	more.pressed.connect(func() -> void: _show_history(true))
	_recent.add_child(more)


func _open_past_chat(path: String) -> void:
	if session.busy:
		return
	session.open_chat(path)


## The latest chat: a bigger, accented card with a "Continue" pill.
func _recent_featured(chat: Dictionary) -> Control:
	# A PanelContainer (not a Button) so the card grows with a two-line title.
	var b := PanelContainer.new()
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = str(chat.title)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal := UI.box(Color(UI.accent(), 0.10), 10, 12, Color(UI.accent(), 0.45), 1)
	var hover := UI.box(Color(UI.accent(), 0.16), 10, 12, Color(UI.accent(), 0.85), 1)
	var focused := UI.box(Color(UI.accent(), 0.16), 10, 12, UI.accent(), 2)
	b.add_theme_stylebox_override("panel", normal)
	var restyle := func() -> void:
		b.add_theme_stylebox_override("panel", focused if b.has_focus() else hover if b.get_global_rect().has_point(b.get_global_mouse_position()) else normal)
	b.mouse_entered.connect(restyle)
	b.mouse_exited.connect(restyle)
	b.focus_entered.connect(restyle)
	b.focus_exited.connect(restyle)
	b.gui_input.connect(func(e: InputEvent) -> void:
		var click: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed
		if click or e.is_action_pressed("ui_accept"):
			b.accept_event()
			_open_past_chat(str(chat.path)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.s(4))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var tag := HBoxContainer.new()
	tag.add_theme_constant_override("separation", UI.s(6))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tag)
	var dot := ColorRect.new()
	dot.color = UI.accent()
	dot.custom_minimum_size = Vector2(UI.s(6), UI.s(6))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(dot)
	var tl := Label.new()
	tl.text = "Continue where you left off"
	tl.add_theme_font_size_override("font_size", UI.s(11))
	tl.add_theme_color_override("font_color", UI.accent().lightened(0.3))
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(tl)
	var when := Label.new()
	when.text = _history._when(int(chat.time)) if int(chat.time) > 0 else ""
	when.add_theme_font_size_override("font_size", UI.s(11))
	when.add_theme_color_override("font_color", UI.dim_color())
	when.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(when)
	var title := Label.new()
	title.text = str(chat.title)
	title.add_theme_font_size_override("font_size", UI.s(14))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.custom_minimum_size.x = UI.s(120)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UI.s(6))
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(foot)
	foot.add_child(_chat_logo(chat, 18))
	var meta := Label.new()
	meta.text = _chat_meta(chat, false)
	meta.add_theme_font_size_override("font_size", UI.s(11))
	meta.add_theme_color_override("font_color", UI.dim_color())
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(meta)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UI.box(UI.accent().darkened(0.3), 10, 8))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", UI.s(4))
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(ph)
	var pl := Label.new()
	pl.text = "Continue"
	pl.add_theme_font_size_override("font_size", UI.s(11))
	pl.add_theme_color_override("font_color", Color.WHITE)
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(pl)
	var pi := TextureRect.new()
	pi.texture = UI.icon_any(["ArrowRight", "Play"])
	pi.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pi.modulate = Color.WHITE
	pi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(pi)
	foot.add_child(pill)
	return b


## An older chat: one compact line.
func _recent_row(chat: Dictionary) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = str(chat.title)
	b.custom_minimum_size.y = UI.s(36)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", UI.box(UI.surface(), 8, 8, Color(UI.font_color(), 0.06), 1))
	b.add_theme_stylebox_override("hover", UI.box(UI.surface().lightened(0.05), 8, 8, Color(UI.accent(), 0.5), 1))
	b.add_theme_stylebox_override("pressed", UI.box(UI.surface().darkened(0.05), 8, 8, UI.accent(), 1))
	b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 8, 8, UI.accent(), 1))
	b.pressed.connect(func() -> void: _open_past_chat(str(chat.path)))
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = UI.s(10)
	h.offset_right = -UI.s(10)
	h.add_theme_constant_override("separation", UI.s(8))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(_chat_logo(chat, 18))
	var t := Label.new()
	t.text = str(chat.title)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.add_theme_font_size_override("font_size", UI.s(12))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(t)
	var when := Label.new()
	when.text = _history._when(int(chat.time)) if int(chat.time) > 0 else ""
	when.add_theme_font_size_override("font_size", UI.s(11))
	when.add_theme_color_override("font_color", UI.dim_color())
	when.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(when)
	return b


func _chat_logo(chat: Dictionary, px: int) -> Control:
	var pid := str(chat.get("provider", ""))
	var logo := UsageRing.new()
	logo.provider_id = pid if Settings.PROVIDERS.has(pid) else "custom"
	logo.draw_track = false
	logo.tooltip_text = ""
	logo.custom_minimum_size = Vector2(UI.s(px), UI.s(px))
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.modulate.a = 1.0 if Settings.PROVIDERS.has(pid) else 0.5
	return logo


## "Claude · 4 messages" (+ " · 14:32" when with_time).
func _chat_meta(chat: Dictionary, with_time: bool) -> String:
	var parts: Array[String] = []
	var pid := str(chat.get("provider", ""))
	if Settings.PROVIDERS.has(pid):
		parts.append(str(Settings.provider_preset(pid).short))
	var n := int(chat.get("turns", 0))
	parts.append("%d message%s" % [n, "" if n == 1 else "s"])
	if with_time and int(chat.time) > 0:
		parts.append(_history._when(int(chat.time)))
	return "  ·  ".join(parts)


## Analyze + the skills marked "start: true" + a button that lists every skill.
func _fill_start_buttons() -> void:
	for c in _start_grid.get_children():
		c.queue_free()
	for s: Array in SUGGESTIONS:
		_start_grid.add_child(_start_button(s[0], s[2], s[1], func() -> void: _send_text(s[1])))
	for sk: Dictionary in Skills.list():
		if sk.start:
			_start_grid.add_child(_start_button(sk.title, sk.icon, "/%s\n%s" % [sk.name, sk.description], func() -> void: _send_text("/" + sk.name)))
	var all := _start_button("All skills", "Tools", "Show every skill (or type / in the chat)", func() -> void: _open_skill_menu())
	all.add_theme_color_override("font_color", UI.dim_color())
	_start_grid.add_child(all)


func _start_button(text: String, icon_name: String, tip: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = UI.icon(icon_name)
	b.tooltip_text = tip
	b.add_theme_stylebox_override("normal", UI.box(UI.surface(), 14, 10, Color(UI.font_color(), 0.12), 1))
	b.add_theme_stylebox_override("hover", UI.box(UI.surface().lightened(0.05), 14, 10, Color(UI.accent(), 0.6), 1))
	b.add_theme_stylebox_override("pressed", UI.box(UI.surface(), 14, 10, UI.accent(), 1))
	b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 14, 10, UI.accent(), 1))
	b.pressed.connect(on_press)
	return b


func _build_composer() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(UI.surface(), 8, 6, Color(UI.font_color(), 0.1), 1))
	_chat_col.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.s(2))
	panel.add_child(v)
	_skill_menu = PanelContainer.new()
	_skill_menu.visible = false
	_skill_menu.add_theme_stylebox_override("panel", UI.box(UI.surface().darkened(0.12), 6, 4, Color(UI.font_color(), 0.08), 1))
	v.add_child(_skill_menu)
	var menu_v := VBoxContainer.new()
	menu_v.add_theme_constant_override("separation", UI.s(1))
	_skill_menu.add_child(menu_v)
	var menu_head := Label.new()
	_menu_head = menu_head
	menu_head.text = "Skills  ·  ↑↓ choose · Enter run · Tab add details"
	menu_head.add_theme_font_size_override("font_size", UI.s(11))
	menu_head.add_theme_color_override("font_color", UI.dim_color())
	menu_head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var head_pad := MarginContainer.new()
	head_pad.add_theme_constant_override("margin_left", UI.s(6))
	head_pad.add_theme_constant_override("margin_top", UI.s(2))
	head_pad.add_child(menu_head)
	menu_v.add_child(head_pad)
	_skill_list = VBoxContainer.new()
	_skill_list.add_theme_constant_override("separation", UI.s(1))
	menu_v.add_child(_skill_list)
	_tray = HFlowContainer.new()
	_tray.visible = false
	_tray.add_theme_constant_override("h_separation", UI.s(4))
	_tray.add_theme_constant_override("v_separation", UI.s(4))
	v.add_child(_tray)
	_input = TextEdit.new()
	_input.placeholder_text = "What are we working on today?  (/ skills · @ files)"
	_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_input.custom_minimum_size.y = UI.s(54)
	_input.scroll_fit_content_height = false
	_input.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_input.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_input.gui_input.connect(_on_input_key)
	# Files dragged from the FileSystem dock: images attach, others become @ mentions.
	_input.set_drag_forwarding(Callable(), _can_drop_on_input, _drop_on_input)
	_input.text_changed.connect(_resize_input)
	_input.text_changed.connect(_update_skill_menu)
	_input.caret_changed.connect(func() -> void:
		if _skill_menu.visible and _menu_mode == "mention":
			_update_skill_menu())
	_input.focus_exited.connect(func() -> void:
		# Let a click on a menu row land before the menu hides.
		get_tree().create_timer(0.15).timeout.connect(func() -> void:
			if is_instance_valid(_input) and not _input.has_focus():
				_skill_menu.visible = false))
	v.add_child(_input)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.s(2))
	v.add_child(row)
	var add := MenuButton.new()
	add.flat = true
	add.icon = UI.icon("Add")
	add.tooltip_text = "Attach an image, paste one, or mention a project file (@)"
	add.custom_minimum_size = Vector2(UI.s(26), UI.s(26))
	var pm := add.get_popup()
	pm.add_icon_item(UI.icon("ImageTexture"), "Image from file…", 0)
	pm.add_icon_item(UI.icon("ActionPaste"), "Paste image (Ctrl+V)", 1)
	pm.add_icon_item(UI.icon("Script"), "Mention a file (@)", 2)
	pm.about_to_popup.connect(func() -> void: pm.set_item_disabled(pm.get_item_index(1), not DisplayServer.clipboard_has_image()))
	pm.id_pressed.connect(_on_attach_menu)
	row.add_child(add)
	_attach_script = UI.flat_icon_button("Script", "Attach the open script (or its selected code) to the message")
	_attach_script.toggle_mode = true
	_attach_script.button_pressed = bool(Settings.get_value("include_open_script"))
	_attach_script.toggled.connect(func(on: bool) -> void: _attach_script.modulate = Color.WHITE if on else UI.dim_color())
	_attach_script.modulate = Color.WHITE if _attach_script.button_pressed else UI.dim_color()
	row.add_child(_attach_script)
	_attach_sel = UI.flat_icon_button("Node", "Attach the open scene and selected nodes to the message")
	_attach_sel.toggle_mode = true
	_attach_sel.button_pressed = bool(Settings.get_value("include_selection"))
	_attach_sel.toggled.connect(func(on: bool) -> void: _attach_sel.modulate = Color.WHITE if on else UI.dim_color())
	_attach_sel.modulate = Color.WHITE if _attach_sel.button_pressed else UI.dim_color()
	row.add_child(_attach_sel)
	var skills_btn := UI.flat_icon_button("Tools", "Skills (or type /)")
	skills_btn.pressed.connect(_open_skill_menu)
	row.add_child(skills_btn)
	_approval = OptionButton.new()
	_approval.flat = true
	_approval.tooltip_text = "When the AI wants to change files:\nAsk – approve every change\nAuto – ask only for risky changes\nFull access – never ask (changes can still be undone)"
	_approval.add_item("Ask")
	_approval.set_item_metadata(0, Settings.APPROVAL_ASK)
	_approval.add_item("Auto")
	_approval.set_item_metadata(1, Settings.APPROVAL_AUTO)
	_approval.add_item("Full access")
	_approval.set_item_metadata(2, Settings.APPROVAL_FULL)
	_approval.item_selected.connect(func(i: int) -> void: _set_approval_mode(str(_approval.get_item_metadata(i))))
	row.add_child(_approval)
	_sync_approval_ui()
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_model_pick = ModelPicker.new()
	_model_pick.size_flags_horizontal = Control.SIZE_SHRINK_END
	_model_pick.model_changed.connect(func(_m: String) -> void:
		_sync_ring()
		_input.grab_focus())
	row.add_child(_model_pick)
	_send = Button.new()
	_send.text = "Send"
	_send.icon = UI.icon_any(["ArrowRight", "Play"])
	_send.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_send.custom_minimum_size = Vector2(UI.s(72), UI.s(28))
	_send.pressed.connect(_on_send_pressed)
	row.add_child(_send)
	_style_send(false)


func _style_send(busy: bool) -> void:
	var c := UI.error().darkened(0.25) if busy else UI.accent().darkened(0.3)
	_send.add_theme_stylebox_override("normal", UI.box(c, 6, 10))
	_send.add_theme_stylebox_override("hover", UI.box(c.lightened(0.12), 6, 10))
	_send.add_theme_stylebox_override("pressed", UI.box(c.darkened(0.1), 6, 10))
	_send.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 6, 10, UI.font_color(), 1))
	_send.add_theme_color_override("font_color", Color.WHITE)
	_send.add_theme_color_override("font_hover_color", Color.WHITE)
	_send.add_theme_color_override("icon_normal_color", Color.WHITE)
	_send.text = "Stop" if busy else "Send"
	_send.icon = UI.icon("Stop") if busy else UI.icon_any(["ArrowRight", "Play"])
	_send.tooltip_text = "Stop the AI (Esc)" if busy else "Send (Enter)"


# --- Layout -----------------------------------------------------------------------

func _apply_layout() -> void:
	if _main_box == null:
		return
	var horizontal := _layout == DOCK_LAYOUT_HORIZONTAL
	_main_box.vertical = not horizontal
	if horizontal:
		# Bottom panel: chat on the left, problems on the right.
		_main_box.move_child(_side, 1)
		_side.custom_minimum_size = Vector2(UI.s(280), 0)
		_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_side.visible = true
	else:
		# Side dock: problems collapse above the chat.
		_main_box.move_child(_side, 0)
		_side.custom_minimum_size = Vector2(0, UI.s(140))
		_side.size_flags_vertical = Control.SIZE_FILL
		_side.visible = _side_open


func _toggle_side() -> void:
	if _layout == DOCK_LAYOUT_HORIZONTAL:
		return
	_side_open = not _side_open
	_side.visible = _side_open


func _show_history(on: bool) -> void:
	_onboarding.visible = false
	_settings_page.visible = false
	_history.visible = on
	_chat_page.visible = not on
	if on:
		_history.open()
	elif _empty and _empty.visible:
		_fill_recent()  # chats may have been deleted there


func _show_onboarding(on: bool) -> void:
	_history.visible = false
	_onboarding.visible = on
	_settings_page.visible = false
	_chat_page.visible = not on
	if on and not _onboarding._detector.running and not Detector.last.is_empty():
		_onboarding._show_results(Detector.last)
	if not on:
		_refresh_provider_ui()


## Tells the user when the selected AI can't answer yet.
func _update_connect_notice() -> void:
	if _connect_notice == null:
		return
	var id := Settings.current_provider()
	var p := Settings.provider_preset(id)
	var msg := ""
	var info: Dictionary = Detector.last.get(id, {})
	match str(info.get("state", "")):
		"login":
			msg = "%s is not logged in. Set up an AI" % p.short
		"missing":
			msg = "%s is not installed. Set up an AI" % p.short
		"offline":
			msg = "%s: %s. Set up an AI" % [p.short, str(info.get("detail", "")).to_lower()]
	if msg.is_empty() and bool(p.get("needs_key", false)) and not Settings.has_api_key(id):
		msg = "%s needs an API key. Set up an AI" % p.short
	_connect_notice.text = msg
	_connect_notice.visible = not msg.is_empty()


func _show_settings(on: bool) -> void:
	_history.visible = false
	_onboarding.visible = false
	_chat_page.visible = not on
	_settings_page.visible = on
	if on:
		_settings_page.open()
	else:
		_refresh_provider_ui()


# --- Provider / approval --------------------------------------------------------

func _refresh_provider_ui() -> void:
	var id := Settings.current_provider()
	for i in _provider_pick.item_count:
		var pid := str(_provider_pick.get_item_metadata(i))
		var p := Settings.provider_preset(pid)
		var ready: bool = str(p.kind) == "cli" or not p.get("needs_key", false) or Settings.has_api_key(pid)
		_provider_pick.set_item_text(i, str(p.short) + ("" if ready else " (no key)"))
		if pid == id:
			_provider_pick.select(i)
	_provider_pick.tooltip_text = "AI provider: %s" % Settings.provider_preset(id).label
	if _model_pick:
		_model_pick.refresh()
	_sync_ring()
	_update_connect_notice()
	_sync_approval_ui()


func _sync_ring() -> void:
	if _ring == null:
		return
	var id := Settings.current_provider()
	_ring.provider_id = id
	if session and str(session.usage.get("provider", "")) == id:
		_ring.usage = session.usage.duplicate(true)
	else:
		_ring.usage = {"model": Settings.current_model(id)}


func _set_approval_mode(mode: String) -> void:
	session.set_approval_mode(mode)
	_sync_approval_ui()


func _sync_approval_ui() -> void:
	if _approval == null:
		return
	var mode := str(Settings.get_value("approval_mode"))
	for i in _approval.item_count:
		if _approval.get_item_metadata(i) == mode:
			_approval.select(i)
	var col := UI.dim_color()
	if mode == Settings.APPROVAL_AUTO:
		col = UI.accent()
	elif mode == Settings.APPROVAL_FULL:
		col = UI.warning()
	_approval.add_theme_color_override("font_color", col)
	_approval.add_theme_color_override("font_hover_color", col)


# --- Scan ---------------------------------------------------------------------------

func _rescan(deep: bool) -> void:
	_project_btn.text = "Scanning project…"
	await get_tree().process_frame
	session.scanner.scan(deep)
	var sc := session.scanner
	_project_btn.text = sc.short_label()
	_project_btn.tooltip_text = "Detected: %s\nSignals: %s\nScanned %d files in %d ms. Click to show problems." % [sc.project_type, ", ".join(sc.signals_found), sc.files.size(), sc.scanned_msec]
	var counts := sc.issue_counts()
	var total: int = counts.error + counts.warning + counts.info
	if total == 0:
		_issues_btn.text = "No issues"
		_issues_btn.icon = UI.icon("StatusSuccess")
		_issues_btn.add_theme_color_override("font_color", UI.dim_color())
	else:
		_issues_btn.text = "%d" % total if counts.error == 0 else "%d / %d" % [counts.error, total]
		_issues_btn.icon = UI.icon("StatusError" if counts.error > 0 else ("StatusWarning" if counts.warning > 0 else "NodeInfo"))
		_issues_btn.add_theme_color_override("font_color", UI.error() if counts.error > 0 else (UI.warning() if counts.warning > 0 else UI.dim_color()))
	_issues_btn.tooltip_text = "%d errors, %d warnings, %d notes" % [counts.error, counts.warning, counts.info]
	_problems_title.text = "Problems (%d)" % total
	_problems.clear()
	for d: Dictionary in sc.diagnostics:
		var icon_name := "StatusError" if d.severity == "error" else ("StatusWarning" if d.severity == "warning" else "NodeInfo")
		var where := str(d.path).get_file() + ((":%d" % d.line) if int(d.line) > 0 else "")
		var idx := _problems.add_item("%s — %s" % [where, d.message], UI.icon_any([icon_name, "Info"]))
		_problems.set_item_tooltip(idx, "%s%s\n%s" % [d.path, (":%d" % d.line) if int(d.line) > 0 else "", d.message])
		_problems.set_item_metadata(idx, d)
	if total == 0:
		_problems.add_item("No problems found.", UI.icon("StatusSuccess"))


func _open_problem(i: int) -> void:
	var d: Variant = _problems.get_item_metadata(i)
	if d is Dictionary and FileAccess.file_exists(str(d.path)):
		Tools.open_path(str(d.path), int(d.line))


# --- Sending -------------------------------------------------------------------------

func _on_input_key(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and _skill_menu.visible and not _skill_items.is_empty():
		var km := event as InputEventKey
		match km.keycode:
			KEY_UP, KEY_DOWN:
				_skill_sel = wrapi(_skill_sel + (1 if km.keycode == KEY_DOWN else -1), 0, _skill_items.size())
				_highlight_skill()
				_input.accept_event()
				return
			KEY_TAB:
				if _menu_mode == "mention":
					_insert_mention(_skill_items[_skill_sel])
				else:
					_complete_skill(_skill_items[_skill_sel])
				_input.accept_event()
				return
			KEY_ENTER, KEY_KP_ENTER:
				if not km.shift_pressed:
					_input.accept_event()
					if _menu_mode == "mention":
						_insert_mention(_skill_items[_skill_sel])
					else:
						_run_skill(_skill_items[_skill_sel])
					return
			KEY_ESCAPE:
				_skill_menu.visible = false
				_input.accept_event()
				return
	if event is InputEventKey and event.pressed:
		var kp := event as InputEventKey
		var paste := (kp.keycode == KEY_V and kp.is_command_or_control_pressed() and not kp.shift_pressed) \
				or (kp.keycode == KEY_INSERT and kp.shift_pressed)
		if paste and _handle_paste():
			_input.accept_event()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER) and not k.shift_pressed and not k.alt_pressed:
			_input.accept_event()
			_on_send_pressed()
		elif k.keycode == KEY_ESCAPE and session.busy:
			_input.accept_event()
			session.stop()
		elif k.keycode == KEY_BACKSPACE and _input.text.is_empty() and not _pending.is_empty():
			# Backspace in an empty box removes the last attachment.
			_input.accept_event()
			_pending.pop_back()
			_refresh_tray()


func _resize_input() -> void:
	var lines := clampi(_input.get_line_count() + _input.get_line_wrap_count(_input.get_line_count() - 1), 2, 10)
	_input.custom_minimum_size.y = maxf(UI.s(54), _input.get_line_height() * (lines + 1))


func _on_send_pressed() -> void:
	if session.busy:
		session.stop()
		return
	var text := _input.text.strip_edges()
	if text.is_empty() and _pending.is_empty():
		_input.grab_focus()
		return
	_input.text = ""
	_resize_input()
	var atts := _pending.duplicate(true)
	_pending.clear()
	_refresh_tray()
	_send_text(text, atts)


func _send_text(text: String, atts: Array = []) -> void:
	if session.busy:
		return
	_show_settings(false)
	_skill_menu.visible = false
	var ctx := session.editor_context(_attach_script.button_pressed, _attach_sel.button_pressed)
	_stick_bottom = true
	var cmd := Skills.match_command(text)
	if cmd.is_empty():
		session.send(text, ctx, "", atts)
	else:
		session.send(text, ctx, Skills.prompt(cmd.skill, cmd.extra), atts)


# --- Attachments ------------------------------------------------------------------

## Ctrl+V: an image or a long text becomes an attachment. False = normal paste.
func _handle_paste() -> bool:
	if DisplayServer.clipboard_has_image():
		return _paste_image()
	var t := DisplayServer.clipboard_get()
	if Attachments.is_big_paste(t):
		_add_pending(Attachments.from_text(t))
		return true
	return false


func _paste_image() -> bool:
	if not DisplayServer.clipboard_has_image():
		EditorInterface.get_editor_toaster().push_toast("AI Dash: no image in the clipboard.", EditorToaster.SEVERITY_WARNING)
		return false
	var a := Attachments.from_image(DisplayServer.clipboard_get_image())
	if a.is_empty():
		EditorInterface.get_editor_toaster().push_toast("AI Dash: could not read the clipboard image.", EditorToaster.SEVERITY_WARNING)
		return false
	_add_pending(a)
	return true


func _on_attach_menu(id: int) -> void:
	match id:
		0:
			_pick_image()
		1:
			_paste_image()
		2:
			_start_mention()


func _pick_image() -> void:
	if _image_dialog == null:
		_image_dialog = EditorFileDialog.new()
		_image_dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILES
		_image_dialog.access = EditorFileDialog.ACCESS_FILESYSTEM
		_image_dialog.title = "Attach images"
		_image_dialog.add_filter("*.png, *.jpg, *.jpeg, *.webp, *.bmp, *.svg, *.tga", "Images")
		_image_dialog.files_selected.connect(func(paths: PackedStringArray) -> void:
			for p in paths:
				_attach_image_file(p))
		add_child(_image_dialog)
	_image_dialog.popup_file_dialog()


func _attach_image_file(path: String) -> void:
	var a := Attachments.from_image_file(path)
	if a.is_empty():
		EditorInterface.get_editor_toaster().push_toast("AI Dash: could not open %s." % path.get_file(), EditorToaster.SEVERITY_WARNING)
	else:
		_add_pending(a)


func _add_pending(a: Dictionary) -> void:
	_show_history(false)
	_pending.append(a)
	_refresh_tray()
	_input.grab_focus()


func _refresh_tray() -> void:
	for c in _tray.get_children():
		_tray.remove_child(c)
		c.queue_free()
	for i in _pending.size():
		var chip := AttachmentChip.new()
		chip.setup(_pending[i], true)
		var a: Dictionary = _pending[i]
		chip.remove_requested.connect(func() -> void:
			_pending.erase(a)
			_refresh_tray())
		chip.link_clicked.connect(_on_link)
		_tray.add_child(chip)
	_tray.visible = not _pending.is_empty()


func _can_drop_on_input(_pos: Vector2, data: Variant) -> bool:
	return data is Dictionary and ["files", "files_and_dirs"].has(str(data.get("type", "")))


func _drop_on_input(_pos: Vector2, data: Variant) -> void:
	var mentions: Array[String] = []
	for p: String in data.get("files", []):
		if p.ends_with("/"):
			continue
		if Attachments.is_image_path(p):
			_attach_image_file(p)
		else:
			mentions.append("@" + p)
	if not mentions.is_empty():
		var col := _input.get_caret_column()
		var line := _input.get_line(_input.get_caret_line())
		var pre := "" if col == 0 or line.substr(col - 1, 1) == " " else " "
		_input.insert_text_at_caret(pre + " ".join(mentions) + " ")
	_input.grab_focus()


# --- Skills (/) and mentions (@) menu ---------------------------------------------

func _open_skill_menu() -> void:
	_show_history(false)
	if not _input.text.begins_with("/"):
		_input.text = "/"
	_input.set_caret_column(_input.text.length())
	_input.grab_focus()
	_update_skill_menu()


## "@" button: start a mention at the caret.
func _start_mention() -> void:
	_show_history(false)
	var col := _input.get_caret_column()
	var line := _input.get_line(_input.get_caret_line())
	var pre := "" if col == 0 or line.substr(col - 1, 1) == " " else " "
	_input.insert_text_at_caret(pre + "@")
	_input.grab_focus()
	_update_skill_menu()


## The "@query" being typed at the caret: {line, start, col, query}, or {}.
func _mention_at_caret() -> Dictionary:
	var ln := _input.get_caret_line()
	var col := _input.get_caret_column()
	var before := _input.get_line(ln).left(col)
	var at := before.rfind("@")
	if at < 0:
		return {}
	if at > 0 and not before.substr(at - 1, 1).strip_edges().is_empty():
		return {}  # e.g. an e-mail address
	var q := before.substr(at + 1)
	if q.contains(" ") or q.contains("\t"):
		return {}
	return {"line": ln, "start": at, "col": col, "query": q}


## Popup above the input: skills while typing "/name", files while typing "@name".
func _update_skill_menu() -> void:
	var t := _input.text
	var mention := _mention_at_caret()
	if not mention.is_empty():
		_menu_mode = "mention"
		_skill_items = Attachments.search_files(str(mention.query))
		_menu_head.text = "Mention a file  ·  ↑↓ choose · Enter/Tab insert · Esc close"
	elif t.begins_with("/") and not t.contains(" ") and not t.contains("\n"):
		_menu_mode = "skill"
		_skill_items = Skills.search(t)
		_menu_head.text = "Skills  ·  ↑↓ choose · Enter run · Tab add details"
	else:
		_skill_menu.visible = false
		return
	for c in _skill_list.get_children():
		_skill_list.remove_child(c)
		c.queue_free()
	if _skill_items.is_empty():
		var none := Label.new()
		none.text = ("  No file matches @%s" % mention.query) if _menu_mode == "mention" else ("  No skill matches %s" % t)
		none.add_theme_color_override("font_color", UI.dim_color())
		_skill_list.add_child(none)
	for i in _skill_items.size():
		_skill_list.add_child(_mention_row(_skill_items[i], i) if _menu_mode == "mention" else _skill_row(_skill_items[i], i))
	_skill_sel = 0
	_highlight_skill()
	_skill_menu.visible = true


func _mention_row(item: Dictionary, i: int) -> Button:
	var path := str(item.path)
	var b := _menu_row_button(i, path)
	b.pressed.connect(func() -> void: _insert_mention(item))
	var h: HBoxContainer = b.get_child(0)
	var ext := path.get_extension()
	var ic := TextureRect.new()
	ic.texture = UI.icon("Script" if ext == "gd" or ext == "cs" else "PackedScene" if ext == "tscn" else "Shader" if ext == "gdshader" else "File")
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var n := Label.new()
	n.text = path.get_file()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(n)
	var d := Label.new()
	d.text = path.get_base_dir().trim_prefix("res://")
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	d.add_theme_color_override("font_color", UI.dim_color())
	d.add_theme_font_size_override("font_size", UI.s(12))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(d)
	if not str(item.get("open", "")).is_empty():
		var tag := Label.new()
		tag.text = str(item.open)
		tag.add_theme_color_override("font_color", UI.accent().lightened(0.2))
		tag.add_theme_font_size_override("font_size", UI.s(11))
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tag)
	return b


## Replaces the "@query" at the caret with "@res://path ".
func _insert_mention(item: Dictionary) -> void:
	var m := _mention_at_caret()
	_skill_menu.visible = false
	if m.is_empty():
		return
	_input.select(int(m.line), int(m.start), int(m.line), int(m.col))
	_input.delete_selection()
	_input.insert_text_at_caret("@%s " % item.path)
	_input.grab_focus()


func _menu_row_button(i: int, tip: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = UI.s(28)
	b.tooltip_text = tip
	b.mouse_entered.connect(func() -> void:
		_skill_sel = i
		_highlight_skill())
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = UI.s(6)
	h.offset_right = -UI.s(6)
	h.add_theme_constant_override("separation", UI.s(8))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	return b


func _skill_row(sk: Dictionary, i: int) -> Button:
	var b := _menu_row_button(i, str(sk.description))
	b.pressed.connect(func() -> void: _run_skill(sk))
	var h: HBoxContainer = b.get_child(0)
	var ic := TextureRect.new()
	ic.texture = UI.icon(str(sk.icon))
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var n := Label.new()
	n.text = "/" + str(sk.name)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(n)
	var d := Label.new()
	d.text = str(sk.description) + ("  (project)" if sk.project else "")
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	d.add_theme_color_override("font_color", UI.dim_color())
	d.add_theme_font_size_override("font_size", UI.s(12))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(d)
	return b


func _highlight_skill() -> void:
	var rows := _skill_list.get_children()
	for i in rows.size():
		var b := rows[i] as Button
		if b == null:
			continue
		var on := i == _skill_sel
		var st := UI.box(Color(UI.accent(), 0.18) if on else Color(0, 0, 0, 0), 4, 4)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_stylebox_override("pressed", UI.box(Color(UI.accent(), 0.28), 4, 4))


## Tab: put "/name " in the box so the user can add details.
func _complete_skill(sk: Dictionary) -> void:
	_input.text = "/%s " % sk.name
	_input.set_caret_column(_input.text.length())
	_skill_menu.visible = false


## Enter or click: run it now (keeping any words already typed after the name).
func _run_skill(sk: Dictionary) -> void:
	_skill_menu.visible = false
	_input.text = ""
	_resize_input()
	_send_text("/" + str(sk.name))


## Public entry for the plugin menu.
func analyze_project() -> void:
	make_visible()
	_send_text(SUGGESTIONS[0][1])


# --- Session events -------------------------------------------------------------

func _connect_session() -> void:
	session.busy_changed.connect(func(b: bool) -> void:
		if not b:
			_close_steps()
		_style_send(b)
		_provider_pick.disabled = b
		_model_pick.disabled = b)
	session.usage_changed.connect(func(_u: Dictionary) -> void: _sync_ring())
	session.user_message_added.connect(func(msg: Dictionary) -> void:
		_close_steps()
		_add_user(msg))
	session.assistant_started.connect(func() -> void:
		_current = _add_assistant()
		_current.set_status("Thinking…")
		# The open steps block already shows activity; no second "Thinking…".
		_current.visible = _steps == null)
	session.assistant_delta.connect(func(t: String) -> void:
		if _current == null:
			_current = _add_assistant()
		_current.set_status("")
		_current.visible = true
		_current.append_delta(t))
	session.assistant_status.connect(func(t: String) -> void:
		if _current and _current.get_text().is_empty():
			_current.set_status(t))
	session.assistant_finished.connect(func(msg: Dictionary) -> void:
		if _current == null:
			_current = _add_assistant()
		if msg.get("stopped", false):
			if _current.get_text().is_empty():
				_current.set_markdown("_Stopped._")
		else:
			var txt := str(msg.get("text", "")).strip_edges()
			if not (msg.get("tool_calls", []) as Array).is_empty():
				# Narration between steps goes inside the steps block.
				if not txt.is_empty():
					_step_group().add_note(txt)
				_current.queue_free()
				_current = null
				return
			_current.set_markdown(str(msg.get("text", "")))
			if not txt.is_empty():
				_close_steps()
		_current.finish()
		if _current.get_text().strip_edges().is_empty():
			_current.queue_free()
		_current = null)
	session.approval_needed.connect(_on_approval_needed)
	session.tool_started.connect(func(call: Dictionary, note: String) -> void:
		if not _cards.has(call.id):
			var card := _new_card()
			card.setup_activity(call, note)
			_step_group().add_step(card, ToolCard.describe(call))
			_cards[call.id] = card)
	session.tool_finished.connect(func(call: Dictionary, result: Dictionary) -> void:
		var card: ToolCard = _cards.get(call.id)
		var ok := bool(result.get("ok", false))
		if card == null:
			card = _new_card()
			card.setup_activity(call)
			_step_group().add_done_step(card, ok)
			_cards[call.id] = card
		elif card.get_parent() != _messages:
			# A step inside a block (approval cards stay outside).
			var g := card.get_parent()
			while g != null and not (g is StepsGroup):
				g = g.get_parent()
			if g:
				(g as StepsGroup).step_done(ok or result.get("denied", false))
		card.set_result(result)
		if not str(result.get("image", "")).is_empty():
			_add_image(str(result.image), _capture_caption(call))
		# Calls from an outside MCP client: no turn will end the block, so settle it now.
		if not session.busy and _steps and is_instance_valid(_steps):
			_steps.finish())
	session.activity.connect(func(kind: String, detail: String) -> void:
		var card := _new_card()
		card.setup_cli_activity(kind, detail)
		var g := _step_group()
		g.add_done_step(card, not (kind == "error" or kind == "denied"))
		g.show_label("%s %s" % [kind.capitalize(), detail])
		# Keep the streaming message below the activity rows.
		if _current:
			_messages.move_child(_current, -1))
	session.error.connect(_add_error)
	session.history_reset.connect(_rebuild_history)


func _on_approval_needed(call: Dictionary, preview: Dictionary, reasons: Array) -> void:
	_close_steps()
	var card := _add_card()
	card.setup_approval(call, preview, reasons)
	card.decided.connect(func(ok: bool, always: bool) -> void: session.resolve_approval(call.id, ok, always))
	_cards[call.id] = card
	_stick_bottom = true
	make_visible()


func _add_user(msg: Dictionary) -> MessageView:
	var text := str(msg.get("display", msg.get("text", "")))
	_empty.visible = false
	var m := MessageView.new()
	_messages.add_child(m)
	m.setup("user", "You")
	m.link_clicked.connect(_on_link)
	m.set_attachments(msg.get("attachments", []))
	var cmd := Skills.match_command(text)
	if cmd.is_empty():
		m.set_plain(text)
	else:
		m.set_skill(cmd.skill, cmd.extra)
	return m


## provider_id/model_id: for restored history; empty = the current provider.
func _add_assistant(provider_id: String = "", model_id: String = "") -> MessageView:
	_empty.visible = false
	var m := MessageView.new()
	_messages.add_child(m)
	var id := provider_id if Settings.PROVIDERS.has(provider_id) else Settings.current_provider()
	var model := model_id if not provider_id.is_empty() else Settings.current_model(id)
	m.setup("assistant", str(Settings.provider_preset(id).short), model)
	m.link_clicked.connect(_on_link)
	return m


## Current steps block, created after the last message if needed.
func _step_group() -> StepsGroup:
	if _steps == null or not is_instance_valid(_steps):
		_empty.visible = false
		_steps = StepsGroup.new()
		_messages.add_child(_steps)
		if _current:
			_messages.move_child(_current, -1)
	return _steps


func _on_mcp_state() -> void:
	session.mcp_config_path = mcp.write_claude_config() if mcp.running() else ""
	if _settings_page:
		_settings_page.refresh_mcp(mcp)


## A picture in the chat, between the steps that made it and the answer.
func _add_image(path: String, caption: String) -> void:
	_close_steps()
	_empty.visible = false
	var ib := ImageBlock.new()
	_messages.add_child(ib)
	ib.setup(path, caption)
	if _current and is_instance_valid(_current):
		_messages.move_child(_current, -1)
	_stick_bottom = true


func _capture_caption(call: Dictionary) -> String:
	var a: Dictionary = call.get("args", {}) if call.get("args") is Dictionary else {}
	if str(call.get("name", "")) == "show_image":
		var c := str(a.get("caption", "")).strip_edges()
		return c if not c.is_empty() else str(a.get("path", "")).get_file()
	var t := str(a.get("target", "editor"))
	if t == "editor" or t.is_empty():
		return "Editor view"
	if t == "current":
		return "Open scene"
	return t.get_file()


func _close_steps() -> void:
	if _steps and is_instance_valid(_steps):
		_steps.finish()
	_steps = null


func _add_card() -> ToolCard:
	_empty.visible = false
	var c := _new_card()
	_messages.add_child(c)
	return c


## A card not yet placed anywhere.
func _new_card() -> ToolCard:
	var c := ToolCard.new()
	c.link_clicked.connect(_on_link)
	c.undo_requested.connect(func(change: Dictionary) -> void:
		var msg := session.tools.undo(change)
		EditorInterface.get_editor_toaster().push_toast("AI Dash: " + msg))
	return c


func _add_error(message: String) -> void:
	_close_steps()
	_empty.visible = false
	if _current:
		_current.finish()
		if _current.get_text().strip_edges().is_empty():
			_current.queue_free()
		_current = null
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(Color(UI.error(), 0.08), 6, 10, UI.error(), 1))
	var v := VBoxContainer.new()
	panel.add_child(v)
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.selection_enabled = true
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = "[color=#%s][b]Error[/b][/color]  %s" % [UI.error().to_html(false), MD._escape(message)]
	v.add_child(l)
	var row := HBoxContainer.new()
	var retry := Button.new()
	retry.text = "Retry"
	retry.icon = UI.icon("Reload")
	retry.pressed.connect(func() -> void:
		panel.queue_free()
		session.retry())
	row.add_child(retry)
	var open := Button.new()
	open.text = "Settings"
	open.icon = UI.icon("Tools")
	open.pressed.connect(func() -> void: _show_settings(true))
	row.add_child(open)
	v.add_child(row)
	_messages.add_child(panel)
	_current = null


func _rebuild_history() -> void:
	for c in _messages.get_children():
		c.queue_free()
	_cards.clear()
	_current = null
	_steps = null
	var results := {}
	for m: Dictionary in session.messages:
		if m.role == "tool":
			results[m.tool_call_id] = m
	for m: Dictionary in session.messages:
		match m.role:
			"user":
				_close_steps()
				_add_user(m)
			"assistant":
				var txt := str(m.get("text", "")).strip_edges()
				if not (m.get("tool_calls", []) as Array).is_empty():
					if not txt.is_empty():
						_step_group().add_note(txt)
				elif not txt.is_empty():
					_close_steps()
					var view := _add_assistant(str(m.get("provider", "")), str(m.get("model", "")))
					view.set_markdown(str(m.text))
					view.finish()
				for call: Dictionary in m.get("tool_calls", []):
					var card := _new_card()
					card.setup_activity(call)
					var r: Dictionary = results.get(call.id, {})
					var ok := not bool(r.get("is_error", false))
					var denied := bool(r.get("denied", false))
					_step_group().add_done_step(card, ok or denied)
					if not r.is_empty():
						card.set_result({"ok": ok, "content": "You denied this change." if denied else r.content})
					if not str(r.get("image", "")).is_empty():
						_add_image(str(r.image), _capture_caption(call))
	_close_steps()
	_empty.visible = session.messages.is_empty()
	if _empty.visible:
		_fill_recent()
	_stick_bottom = true


func _on_link(meta: String) -> void:
	if meta.begins_with("res://"):
		var path := meta
		var line := 0
		var colon := meta.rfind(":")
		if colon > 5 and meta.substr(colon + 1).is_valid_int():
			path = meta.left(colon)
			line = meta.substr(colon + 1).to_int()
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			Tools.open_path(path, line)
		else:
			EditorInterface.get_editor_toaster().push_toast("AI Dash: %s not found." % path, EditorToaster.SEVERITY_WARNING)
	elif meta.begins_with("http://") or meta.begins_with("https://"):
		OS.shell_open(meta)
