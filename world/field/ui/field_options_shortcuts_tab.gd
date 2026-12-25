class_name FieldOptionsShortcutsTab
extends VBoxContainer

var field: FieldWindows
var row_list: VBoxContainer

func setup(p_field: FieldWindows) -> void:
	field = p_field

func _ready() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	row_list = VBoxContainer.new()
	row_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(row_list)
	refresh()

func refresh() -> void:
	if row_list == null or field == null:
		return
	for child in row_list.get_children():
		child.queue_free()
	row_list.add_child(field._label("단축키를 선택한 뒤 새 키를 입력하세요."))
	var titles: Array[String] = []
	for title in field.WINDOW_KEYS.keys():
		titles.append(str(title))
	titles.sort_custom(func(a: String, b: String) -> bool: return a.naturalcasecmp_to(b) < 0)
	for title in titles:
		var row: HBoxContainer = HBoxContainer.new()
		var label: Label = field._label(title)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var key_button: Button = Button.new()
		key_button.text = str(field.shortcuts.get(title, field.WINDOW_KEYS.get(title, "")))
		key_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key_button.custom_minimum_size.x = FieldWindows.DOCK_WIDTH * 0.25
		key_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		field.shortcut_buttons[title] = key_button
		key_button.pressed.connect(field._begin_bind.bind(title))
		row.add_child(key_button)
		row_list.add_child(row)
