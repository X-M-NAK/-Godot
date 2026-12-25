class_name FieldPartyWindow
extends VBoxContainer

func build(field: FieldWindows) -> void:
	add_child(field._label("현재 파티 구성원"))
