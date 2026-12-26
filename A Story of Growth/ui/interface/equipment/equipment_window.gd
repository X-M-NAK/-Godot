class_name EquipmentWindow
extends VBoxContainer

var _slot_labels: Dictionary = {}

func build(field: FieldWindows) -> void:
	add_child(field._label("현재 착용 장비"))
	for slot in ["무기", "머리", "상의", "하의", "장갑", "신발", "장신구"]:
		var row: HBoxContainer = HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 30)
		var label: Label = field._label("%s:" % slot)
		label.custom_minimum_size = Vector2(72, 0)
		row.add_child(label)
		var value: Label = field._label("—")
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(value)
		_slot_labels[slot] = value
		add_child(row)
