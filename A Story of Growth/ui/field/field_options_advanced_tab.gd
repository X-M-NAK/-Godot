class_name FieldOptionsAdvancedTab
extends VBoxContainer

var field: FieldWindows


func setup(p_field: FieldWindows) -> void:
	field = p_field


func _ready() -> void:
	add_child(field._label("고급 설정은 추후 추가됩니다."))
