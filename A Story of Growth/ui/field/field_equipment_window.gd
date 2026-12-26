class_name FieldEquipmentWindow
extends VBoxContainer

func build(field: FieldWindows) -> void:
	add_child(field._label("무기 및 장비 슬롯"))
