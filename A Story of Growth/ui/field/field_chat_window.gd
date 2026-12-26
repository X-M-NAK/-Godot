class_name FieldChatWindow
extends VBoxContainer

signal message_sent(message: String)

const LOG_CATEGORIES: Array[String] = ["ALL", "일반", "전투", "아이템", "시스템"]
const GRAY_LOG_CATEGORIES: Array[String] = ["전투", "아이템", "시스템"]
const GRAY_LOG_COLOR: Color = Color("#a0a0a0")
var _font_size: int = 14
var _tabs: TabContainer
var _logs: Dictionary = {}
var _channel: OptionButton
var _input: LineEdit
var _send_button: Button
var _history: Array[String] = []
var _pending_history: Array = []

func _ready() -> void:
	_build()
	_apply_font_size()
	for entry in _pending_history:
		append_log(str(entry.get("text", "")), str(entry.get("category", "일반")))
	_pending_history.clear()

func set_pending_history(entries: Array) -> void:
	_pending_history = entries.duplicate(true)

func append_log(text: String, category: String = "시스템") -> void:
	_history.append(text)
	if _tabs == null:
		return
	var normalized_category := "일반" if category in ["기본", "채팅"] else category
	var all_view := _logs.get("ALL") as RichTextLabel
	if all_view != null:
		all_view.append_text("%s\n" % text)
		all_view.scroll_to_line(all_view.get_line_count())
	if normalized_category == "ALL":
		return
	var category_view := _logs.get(normalized_category) as RichTextLabel
	if category_view != null:
		category_view.append_text("%s\n" % text)
		category_view.scroll_to_line(category_view.get_line_count())

func history() -> Array[String]:
	return _history.duplicate()

func focus_input() -> void:
	if _input != null:
		_input.grab_focus()

func has_input_focus() -> bool:
	return _input != null and _input.has_focus()

func set_font_size(font_size: int) -> void:
	_font_size = font_size
	_apply_font_size()

func _apply_font_size() -> void:
	if _tabs != null:
		_tabs.get_tab_bar().add_theme_font_size_override("font_size", _font_size)
		for view in _logs.values():
			var log_view := view as RichTextLabel
			if log_view != null:
				log_view.add_theme_font_size_override("normal_font_size", _font_size)
	if _channel != null:
		_channel.add_theme_font_size_override("font_size", _font_size)
	if _input != null:
		_input.add_theme_font_size_override("font_size", _font_size)
	if _send_button != null:
		_send_button.add_theme_font_size_override("font_size", _font_size)

func _build() -> void:
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_tabs)
	for tab_name in LOG_CATEGORIES:
		var page := VBoxContainer.new()
		page.name = tab_name
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_child(scroll)
		var view := RichTextLabel.new()
		view.bbcode_enabled = false
		view.fit_content = false
		view.scroll_active = true
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		view.custom_minimum_size = Vector2.ZERO
		if tab_name in GRAY_LOG_CATEGORIES:
			view.add_theme_color_override("default_color", GRAY_LOG_COLOR)
		scroll.add_child(view)
		_logs[tab_name] = view
		_tabs.add_child(page)
	var row := HBoxContainer.new()
	_channel = OptionButton.new()
	_channel.add_item("일반")
	row.add_child(_channel)
	_input = LineEdit.new()
	_input.placeholder_text = "메시지를 입력하고 Enter"
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.text_submitted.connect(_submit)
	row.add_child(_input)
	_send_button = Button.new()
	_send_button.text = "전송"
	_send_button.pressed.connect(func() -> void: _submit(_input.text))
	row.add_child(_send_button)
	add_child(row)

func _submit(message: String) -> void:
	var clean := message.strip_edges()
	if clean.is_empty():
		return
	append_log("[일반] %s" % clean, "일반")
	message_sent.emit(clean)
	_input.clear()
	_input.grab_focus()
