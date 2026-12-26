extends VBoxContainer

var _field: FieldWindows
var _list: VBoxContainer
var _scroll: ScrollContainer

func setup(field: FieldWindows) -> void:
	_field = field

func _ready() -> void:
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	add_child(_field._label("▲/▼ 버튼을 눌러 구성원 순서를 한 칸씩 변경하세요."))
	refresh()

func refresh() -> void:
	if _list == null or _field == null:
		return
	for child in _list.get_children():
		child.queue_free()
	var units: Array = _field._team_members()
	var target_slots: int = FieldData.MAX_PARTY
	for index in range(target_slots):
		if index >= units.size():
			var empty_row: HBoxContainer = HBoxContainer.new()
			empty_row.custom_minimum_size = Vector2(0, 62)
			var empty_label: Label = _field._label("비어있음")
			empty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty_row.add_child(empty_label)
			_list.add_child(empty_row)
			continue
		var unit: FieldUnit = units[index]
		var is_leader: bool = index == 0
		var active: bool = _field._is_member_active(unit)
		var row: HBoxContainer = HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 62)
		row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.modulate = Color.WHITE if active and unit.alive else Color(0.58, 0.58, 0.58, 1.0)
		var order_buttons: VBoxContainer = VBoxContainer.new()
		order_buttons.add_theme_constant_override("separation", 0)
		var move_up: Button = Button.new()
		move_up.text = "▲"
		move_up.custom_minimum_size = Vector2(28, 28)
		move_up.tooltip_text = "한 칸 위로 이동"
		move_up.disabled = index == 0
		move_up.pressed.connect(_field._move_team_order.bind(unit, -1))
		order_buttons.add_child(move_up)
		var move_down: Button = Button.new()
		move_down.text = "▼"
		move_down.custom_minimum_size = Vector2(28, 28)
		move_down.tooltip_text = "한 칸 아래로 이동"
		move_down.disabled = index == units.size() - 1
		move_down.pressed.connect(_field._move_team_order.bind(unit, 1))
		order_buttons.add_child(move_down)
		row.add_child(order_buttons)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 4)
		if is_leader:
			var star: Label = _field._label("★")
			star.add_theme_color_override("font_color", Color("#ffff00"))
			star.add_theme_color_override("font_outline_color", Color("#ffcc00"))
			star.add_theme_constant_override("outline_size", 2)
			star.tooltip_text = "주인공"
			name_row.add_child(star)
		var name_label: Label = _field._label("%s  캐릭터 Lv.%d%s" % [str(unit.get_meta("character_name", unit.unit_name)), unit.level, " · 전투불능" if not unit.alive else ""])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_row.add_child(name_label)
		info.add_child(name_row)
		var owned_jobs: Dictionary = unit.get_meta("owned_jobs", {})
		var job_lines: PackedStringArray = PackedStringArray()
		for job_id in owned_jobs:
			job_lines.append("%s Lv.%d" % [str(job_id), int(owned_jobs[job_id])])
		var jobs_text: String = " · ".join(job_lines) if not job_lines.is_empty() else str(unit.get_meta("job_name", "무직"))
		var jobs_label: Label = _field._label(jobs_text)
		jobs_label.add_theme_font_size_override("font_size", 11)
		jobs_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(jobs_label)
		row.add_child(info)
		var manage_button: Button = Button.new()
		manage_button.text = "Status"
		manage_button.custom_minimum_size = Vector2(48, 34)
		manage_button.pressed.connect(_field._open_member_status.bind(unit))
		row.add_child(manage_button)
		var skill_button: Button = Button.new()
		skill_button.text = "✦"
		skill_button.tooltip_text = "Skill"
		skill_button.custom_minimum_size = Vector2(34, 34)
		skill_button.pressed.connect(_field._open_member_skills.bind(unit))
		row.add_child(skill_button)
		var active_button: Button = Button.new()
		active_button.text = "활성" if active else "대기"
		active_button.disabled = is_leader or not unit.alive
		active_button.pressed.connect(_field._toggle_member_active.bind(unit))
		row.add_child(active_button)
		var expel_button: Button = Button.new()
		expel_button.text = "추방"
		expel_button.custom_minimum_size = Vector2(48, 34)
		expel_button.disabled = is_leader
		expel_button.pressed.connect(_field._expel_member.bind(unit))
		row.add_child(expel_button)
		_list.add_child(row)
