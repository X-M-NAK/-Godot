class_name FieldMercenaryManagementTab
extends VBoxContainer

var _field: FieldWindows
var _list: VBoxContainer

func setup(field: FieldWindows) -> void:
	_field = field

func _ready() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	refresh()

func refresh() -> void:
	if _list == null or _field == null:
		return
	for child in _list.get_children():
		child.queue_free()
	var units: Array = _field._mercenary_members()
	if units.size() <= 1:
		return
	for index in range(1, units.size()):
		var unit: FieldUnit = units[index]
		var active: bool = _field._is_member_active(unit)
		var row: HBoxContainer = HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 62)
		row.modulate = Color.WHITE if active and unit.alive else Color(0.58, 0.58, 0.58, 1.0)
		var portrait_slot: PanelContainer = PanelContainer.new()
		portrait_slot.custom_minimum_size = Vector2(42, 46)
		portrait_slot.add_child(_field._label("☠" if not unit.alive else "용병"))
		row.add_child(portrait_slot)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(_field._label("%s  Lv.%d%s" % [str(unit.get_meta("character_name", unit.unit_name)), unit.level, " · 전투불능" if not unit.alive else ""]))
		var stats: Label = _field._label("HP%d/%d MP%d/%d" % [unit.hp, unit.max_hp, unit.mp, unit.max_mp])
		stats.add_theme_font_size_override("font_size", 11)
		info.add_child(stats)
		row.add_child(info)
		var active_button: Button = Button.new()
		active_button.text = "활성" if active else "대기"
		active_button.disabled = not unit.alive
		active_button.pressed.connect(_field._toggle_member_active.bind(unit))
		row.add_child(active_button)
		var manage_button: Button = Button.new()
		manage_button.text = "관리"
		manage_button.custom_minimum_size = Vector2(48, 34)
		manage_button.pressed.connect(_field._open_member_status.bind(unit))
		row.add_child(manage_button)
		var expel_button: Button = Button.new()
		expel_button.text = "추방"
		expel_button.custom_minimum_size = Vector2(48, 34)
		expel_button.pressed.connect(_field._expel_member.bind(unit))
		row.add_child(expel_button)
		_list.add_child(row)
