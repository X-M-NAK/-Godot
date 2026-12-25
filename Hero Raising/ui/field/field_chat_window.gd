class_name FieldChatWindow
extends VBoxContainer

signal message_sent(message: String)

const LOG_CATEGORIES: Array[String] = ["전체", "시스템", "전투", "아이템", "채팅"]
var _tabs: TabContainer
var _logs: Dictionary = {}
var _input: LineEdit
var _history: Array[String] = []
var _pending_history: Array = []

func _ready() -> void:
	_build()
	for entry in _pending_history:
		append_log(str(entry.get("text", "")), str(entry.get("category", "시스템")))
	_pending_history.clear()

func set_pending_history(entries: Array) -> void:
	_pending_history = entries.duplicate(true)

func append_log(text: String, category: String = "시스템") -> void:
	_history.append(text)
	if _tabs == null:
		return
	for tab_name in ["전체", category]:
		var view := _logs.get(tab_name) as RichTextLabel
		if view != null:
			view.append_text("%s\n" % text)
			view.scroll_to_line(view.get_line_count())

func history() -> Array[String]:
	return _history.duplicate()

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
		view.fit_content = true
		view.scroll_active = true
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		view.custom_minimum_size = Vector2(300, 180)
		scroll.add_child(view)
		_logs[tab_name] = view
		_tabs.add_child(page)
	var row := HBoxContainer.new()
	var channel := OptionButton.new()
	channel.add_item("채팅")
	row.add_child(channel)
	_input = LineEdit.new()
	_input.placeholder_text = "메시지를 입력하고 Enter"
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.text_submitted.connect(_submit)
	row.add_child(_input)
	var send := Button.new()
	send.text = "전송"
	send.pressed.connect(func() -> void: _submit(_input.text))
	row.add_child(send)
	add_child(row)

func _submit(message: String) -> void:
	var clean := message.strip_edges()
	if clean.is_empty():
		return
	append_log("[일반] %s" % clean, "채팅")
	message_sent.emit(clean)
	_input.clear()
	_input.grab_focus()
