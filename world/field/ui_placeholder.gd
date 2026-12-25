class_name UIPlaceholder
extends Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var label: Label = Label.new()
	label.text = "선택 캐릭터 데이터가 연결되면 이곳에 표시됩니다."
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(label)
