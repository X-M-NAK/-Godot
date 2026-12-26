class_name FieldQuestWindow
extends VBoxContainer

var _detail: Label
var _list: VBoxContainer
var _field: FieldWindows

func setup(field: FieldWindows) -> void:
	_field = field

func _ready() -> void:
	_detail = _field._label("진행 중인 의뢰 목록")
	add_child(_detail)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

func set_quest_data(quest: Dictionary) -> void:
	if _detail == null:
		return
	for child in _list.get_children():
		child.queue_free()
	if quest.is_empty():
		_detail.text = "진행 중인 의뢰가 없습니다."
		return
	var required := int(quest.get("required", 1))
	var progress := int(quest.get("progress", 0))
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _field._style())
	row.add_child(_field._label("%s 처치\n진행: %d / %d\n보상: %d G" % [str(quest.get("monster", "몬스터")), progress, required, int(quest.get("reward", 0))]))
	_list.add_child(row)
	_detail.text = "의뢰 목록 · %s" % ("완료" if progress >= required else "진행 중")
