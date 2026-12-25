class_name FieldOptionsPlaceholderTab
extends VBoxContainer

var field: FieldWindows
var tab_label: String = ""

func setup(p_field: FieldWindows, p_label: String) -> void:
	field = p_field
	tab_label = p_label

func _ready() -> void:
	add_child(field._label("%s 설정은 추후 추가됩니다." % tab_label))
