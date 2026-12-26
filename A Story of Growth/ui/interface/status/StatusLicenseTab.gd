class_name StatusLicenseTab
extends VBoxContainer

var _active_field: FieldWindows
var _owner_window: StatusWindow
var _list_box: VBoxContainer
var _last_signature: String = ""

func build(field: FieldWindows, owner_window: StatusWindow = null) -> void:
	_active_field = field
	_owner_window = owner_window

	add_child(field._label("획득한 라이센스"))

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list_box)

func refresh(field: FieldWindows, unit: FieldUnit) -> void:
	_active_field = field
	if _list_box == null:
		return

	if unit == null or not is_instance_valid(unit):
		_rebuild_entries(field, ["캐릭터 없음"])
		return

	var licenses: Array = unit.get_meta("licenses", [])
	if licenses.is_empty():
		_rebuild_entries(field, ["획득한 라이센스가 없습니다."])
		return

	var lines: Array[String] = []
	for item in licenses:
		lines.append("- %s" % str(item))

	_rebuild_entries(field, lines)

func _rebuild_entries(field: FieldWindows, lines: Array[String]) -> void:
	var signature: String = "|".join(lines)
	if signature == _last_signature:
		return
	_last_signature = signature

	for child in _list_box.get_children():
		child.queue_free()
	for line in lines:
		_list_box.add_child(field._label(line))
