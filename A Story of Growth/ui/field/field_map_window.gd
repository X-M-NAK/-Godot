class_name FieldMapWindow
extends VBoxContainer

func build(field: FieldWindows) -> void:
	add_child(field._label("대륙 지도 · 현재 위치와 탐험 영역"))
