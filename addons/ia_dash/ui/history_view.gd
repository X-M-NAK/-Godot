@tool
extends VBoxContainer
## Past chats: search, grouped by date, open or delete.

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")
const Settings := preload("res://addons/ia_dash/core/settings.gd")
const UsageRing := preload("res://addons/ia_dash/ui/usage_ring.gd")

signal back_pressed
signal open_requested(path: String)
signal delete_requested(path: String)
signal new_chat_requested

## Set by the dock before open(): the chat session (core/chat_session.gd).
var session: Node

var _search: LineEdit
var _list: VBoxContainer
var _chats: Array[Dictionary] = []


func _ready() -> void:
	add_theme_constant_override("separation", UI.s(8))

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UI.s(4))
	add_child(top)
	var back := UI.flat_icon_button("Back", "Back to chat")
	back.pressed.connect(func() -> void: back_pressed.emit())
	top.add_child(back)
	var title := Label.new()
	title.text = "Chats"
	title.add_theme_font_size_override("font_size", UI.s(15))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var new_btn := Button.new()
	new_btn.text = "New chat"
	new_btn.icon = UI.icon("Add")
	new_btn.add_theme_stylebox_override("normal", UI.box(Color(UI.font_color(), 0.06), 6, 10))
	new_btn.add_theme_stylebox_override("hover", UI.box(Color(UI.font_color(), 0.12), 6, 10))
	new_btn.add_theme_stylebox_override("pressed", UI.box(Color(UI.font_color(), 0.04), 6, 10))
	new_btn.pressed.connect(func() -> void: new_chat_requested.emit())
	top.add_child(new_btn)

	_search = LineEdit.new()
	_search.placeholder_text = "Search chats"
	_search.right_icon = UI.icon("Search")
	_search.clear_button_enabled = true
	_search.add_theme_stylebox_override("normal", UI.box(UI.surface(), 6, 10, Color(UI.font_color(), 0.08), 1))
	_search.add_theme_stylebox_override("focus", UI.box(UI.surface(), 6, 10, UI.accent(), 1))
	_search.text_changed.connect(func(_t: String) -> void: _render())
	add_child(_search)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", UI.s(2))
	scroll.add_child(_list)


func open() -> void:
	_search.text = ""
	_chats = session.list_chats() if session else []
	_render()
	_search.grab_focus.call_deferred()


func _render() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var q := _search.text.strip_edges().to_lower()

	# The chat you are in, so it is clear where "back" goes.
	if q.is_empty() and session and not session.messages.is_empty():
		var cur: Dictionary = session.summarize(session.messages)
		_list.add_child(_section("Current"))
		_list.add_child(_row(cur, true))

	var shown := 0
	var group := ""
	for chat in _chats:
		if not q.is_empty() and not str(chat.title).to_lower().contains(q):
			continue
		var g := _date_group(int(chat.time))
		if g != group:
			group = g
			_list.add_child(_section(g))
		_list.add_child(_row(chat, false))
		shown += 1
	if shown == 0:
		_list.add_child(_empty(q))


## "Today", "Yesterday", "Previous 7 days", "Previous 30 days", then month names.
func _date_group(unix: int) -> String:
	var now := Time.get_unix_time_from_system()
	var tz := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var day := int((now + tz) / 86400.0)
	var d := int((unix + tz) / 86400.0)
	var ago := day - d
	if ago <= 0:
		return "Today"
	if ago == 1:
		return "Yesterday"
	if ago < 7:
		return "Previous 7 days"
	if ago < 30:
		return "Previous 30 days"
	var dt := Time.get_datetime_dict_from_unix_time(unix + tz)
	var months := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	var year: int = Time.get_datetime_dict_from_unix_time(int(now) + tz).year
	return months[int(dt.month) - 1] + ("" if int(dt.year) == year else " %d" % dt.year)


func _section(text: String) -> Control:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", UI.s(8))
	m.add_theme_constant_override("margin_top", UI.s(10))
	m.add_theme_constant_override("margin_bottom", UI.s(2))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", UI.s(11))
	l.add_theme_color_override("font_color", UI.dim_color())
	m.add_child(l)
	return m


## One chat: logo, title, "Claude Code · 4 messages · 14:32", delete.
func _row(chat: Dictionary, current: bool) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size.y = UI.s(46)
	b.tooltip_text = str(chat.title)
	var border := Color(UI.accent(), 0.55) if current else Color(0, 0, 0, 0)
	var base := Color(UI.accent(), 0.08) if current else Color(0, 0, 0, 0)
	b.add_theme_stylebox_override("normal", UI.box(base, 8, 8, border, 1 if current else 0))
	b.add_theme_stylebox_override("hover", UI.box(UI.surface(), 8, 8, border, 1 if current else 0))
	b.add_theme_stylebox_override("pressed", UI.box(UI.surface().darkened(0.05), 8, 8, border, 1 if current else 0))
	b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 8, 8, UI.accent(), 1))
	if current:
		b.pressed.connect(func() -> void: back_pressed.emit())
	else:
		b.pressed.connect(func() -> void: open_requested.emit(str(chat.path)))

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = UI.s(8)
	row.offset_right = -UI.s(4)
	row.add_theme_constant_override("separation", UI.s(10))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)

	var pid := str(chat.get("provider", ""))
	var logo := UsageRing.new()
	logo.provider_id = pid if Settings.PROVIDERS.has(pid) else "custom"
	logo.draw_track = false
	logo.tooltip_text = ""
	logo.custom_minimum_size = Vector2(UI.s(26), UI.s(26))
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.modulate.a = 1.0 if Settings.PROVIDERS.has(pid) else 0.5
	row.add_child(logo)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var t := Label.new()
	t.text = str(chat.title)
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.add_theme_font_size_override("font_size", UI.s(13))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(t)
	var parts: Array[String] = []
	if Settings.PROVIDERS.has(pid):
		parts.append(str(Settings.provider_preset(pid).short))
	var n := int(chat.get("turns", 0))
	parts.append("%d message%s" % [n, "" if n == 1 else "s"])
	if int(chat.time) > 0:
		parts.append(_when(int(chat.time)))
	var sub := Label.new()
	sub.text = "  ·  ".join(parts)
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.add_theme_font_size_override("font_size", UI.s(11))
	sub.add_theme_color_override("font_color", UI.dim_color())
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(sub)

	if not current:
		row.add_child(_delete_button(str(chat.path)))
	return b


## Trash icon; first click turns it into a red "Delete" for a few seconds.
func _delete_button(path: String) -> Button:
	var d := Button.new()
	d.flat = true
	d.icon = UI.icon("Remove")
	d.tooltip_text = "Delete chat"
	d.focus_mode = Control.FOCUS_ALL
	d.custom_minimum_size = Vector2(UI.s(28), UI.s(28))
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.modulate = Color(1, 1, 1, 0.55)
	d.mouse_entered.connect(func() -> void: d.modulate.a = 1.0)
	d.mouse_exited.connect(func() -> void:
		if d.text.is_empty():
			d.modulate.a = 0.55)
	d.pressed.connect(func() -> void:
		if d.text.is_empty():
			d.text = "Delete"
			d.flat = false
			d.modulate.a = 1.0
			d.add_theme_color_override("font_color", Color.WHITE)
			d.add_theme_color_override("icon_normal_color", Color.WHITE)
			d.add_theme_stylebox_override("normal", UI.box(UI.error().darkened(0.15), 6, 8))
			d.add_theme_stylebox_override("hover", UI.box(UI.error(), 6, 8))
			d.tooltip_text = "Click again to move this chat to the trash"
			get_tree().create_timer(3.0).timeout.connect(func() -> void:
				if is_instance_valid(d) and not d.text.is_empty():
					d.text = ""
					d.flat = true
					d.modulate.a = 0.55
					d.tooltip_text = "Delete chat")
		else:
			delete_requested.emit(path)
			_chats = _chats.filter(func(c: Dictionary) -> bool: return c.path != path)
			_render())
	return d


func _empty(query: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.s(4))
	var sp := Control.new()
	sp.custom_minimum_size.y = UI.s(40)
	v.add_child(sp)
	var icon := TextureRect.new()
	icon.texture = UI.icon("History" if query.is_empty() else "Search")
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.modulate = UI.dim_color()
	v.add_child(icon)
	var t := Label.new()
	t.text = "No past chats yet" if query.is_empty() else "No chats match \"%s\"" % query
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := Label.new()
	s.text = "A chat is kept here when you start a new one." if query.is_empty() else "Try other words."
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_color_override("font_color", UI.dim_color())
	s.add_theme_font_size_override("font_size", UI.s(12))
	v.add_child(s)
	return v


## Local time today, "Yesterday 14:32", or "Mar 3".
func _when(unix: int) -> String:
	var tz := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var dt := Time.get_datetime_dict_from_unix_time(unix + tz)
	var g := _date_group(unix)
	var hm := "%02d:%02d" % [dt.hour, dt.minute]
	if g == "Today":
		return hm
	if g == "Yesterday":
		return "Yesterday " + hm
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%s %d" % [months[int(dt.month) - 1], dt.day]
