class_name StatusStatsTab
extends VBoxContainer

const STAT_DATA_SCRIPT = preload("res://A Story of Growth/core/status.gd")

var _active_field: FieldWindows
var _owner_window: StatusWindow

var _character_label: Label
var _level_label: Label
var _level_up_button: Button
var _consume_exp_label: Label
var _race_label: Label
var _cur_exp_label: Label
var _combat_labels: Dictionary = {}
var _stat_labels: Dictionary = {}
var _bonus_label: Label
var _stat_buttons: Dictionary = {}

func build(field: FieldWindows, owner_window: StatusWindow = null) -> void:
	_active_field = field
	_owner_window = owner_window
	add_theme_constant_override("separation", 10)

	# 전체 좌우 여백 확보용 컨테이너
	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_margin.add_theme_constant_override("margin_left", 6)
	outer_margin.add_theme_constant_override("margin_right", 6)
	outer_margin.add_theme_constant_override("margin_top", 4)
	outer_margin.add_theme_constant_override("margin_bottom", 4)
	add_child(outer_margin)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_theme_constant_override("separation", 10)
	outer_margin.add_child(main_vbox)

	# 1. 상단 기본 정보 (1행: 이름 + Lv + ▲ / 소모 경험치, 2행: 종족 / 보유 경험치)
	var info_grid: GridContainer = GridContainer.new()
	info_grid.columns = 2
	info_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_grid.add_theme_constant_override("h_separation", 24)
	info_grid.add_theme_constant_override("v_separation", 6)

	# 1행 1열: 캐릭터명 + 레벨 + 수동 레벨업 버튼
	var name_level_box: HBoxContainer = HBoxContainer.new()
	name_level_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_level_box.custom_minimum_size = Vector2(0.0, 22.0)
	name_level_box.add_theme_constant_override("separation", 6)

	_character_label = field._label("")
	_character_label.autowrap_mode = TextServer.AUTOWRAP_OFF

	_level_label = field._label("")
	_level_label.autowrap_mode = TextServer.AUTOWRAP_OFF

	_level_up_button = Button.new()
	_level_up_button.text = "▲"
	_level_up_button.tooltip_text = "레벨 업"
	_level_up_button.custom_minimum_size = Vector2(24.0, 22.0)
	_level_up_button.disabled = true
	_level_up_button.modulate = Color(1.0, 1.0, 1.0, 0.35)
	_level_up_button.pressed.connect(_on_level_up_pressed)

	name_level_box.add_child(_character_label)
	name_level_box.add_child(_level_label)
	name_level_box.add_child(_level_up_button)

	# 1행 2열: 소모 경험치 (레벨업 가능 시에만 표시)
	_consume_exp_label = field._label("")
	_consume_exp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_consume_exp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_consume_exp_label.modulate = Color(1.0, 0.88, 0.42)

	# 2행 1열: 종족
	_race_label = field._label("")
	_race_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_label.autowrap_mode = TextServer.AUTOWRAP_OFF

	# 2행 2열: 보유 경험치
	_cur_exp_label = field._label("")
	_cur_exp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cur_exp_label.autowrap_mode = TextServer.AUTOWRAP_OFF

	info_grid.add_child(name_level_box)
	info_grid.add_child(_consume_exp_label)
	info_grid.add_child(_race_label)
	info_grid.add_child(_cur_exp_label)
	main_vbox.add_child(info_grid)

	main_vbox.add_child(HSeparator.new())

	# 스크롤 영역
	var stats_scroll: ScrollContainer = ScrollContainer.new()
	stats_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stats_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	main_vbox.add_child(stats_scroll)

	var stats_content: VBoxContainer = VBoxContainer.new()
	stats_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_content.add_theme_constant_override("separation", 12)
	stats_scroll.add_child(stats_content)

	# 2. 전투 능력치 (2열 그리드)
	var combat_grid: GridContainer = GridContainer.new()
	combat_grid.columns = 2
	combat_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combat_grid.add_theme_constant_override("h_separation", 24)
	combat_grid.add_theme_constant_override("v_separation", 7)

	for key in ["hp", "mp", "atk", "def", "matk", "mdef"]:
		var label: Label = field._label("")
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_combat_labels[key] = label
		combat_grid.add_child(label)
	stats_content.add_child(combat_grid)

	stats_content.add_child(HSeparator.new())

	# 3. 기본 스탯 + 보너스 포인트 (2열 그리드)
	var stat_grid: GridContainer = GridContainer.new()
	stat_grid.columns = 2
	stat_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_grid.add_theme_constant_override("h_separation", 24)
	stat_grid.add_theme_constant_override("v_separation", 7)

	for key in ["str", "dex", "con", "int", "wis"]:
		var stat_cell: HBoxContainer = HBoxContainer.new()
		stat_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_cell.custom_minimum_size = Vector2(0.0, 22.0)
		stat_cell.add_theme_constant_override("separation", 6)

		var label: Label = field._label("")
		label.custom_minimum_size = Vector2(58.0, 0.0)
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_stat_labels[key] = label
		stat_cell.add_child(label)

		var allocate_button: Button = Button.new()
		allocate_button.text = "▲"
		allocate_button.tooltip_text = "%s 보너스 스탯 +1" % str(STAT_DATA_SCRIPT.STAT_NAMES[key])
		allocate_button.custom_minimum_size = Vector2(24.0, 22.0)
		allocate_button.disabled = true
		allocate_button.modulate = Color(1.0, 1.0, 1.0, 0.35)
		allocate_button.pressed.connect(_allocate_bonus_point.bind(key))
		_stat_buttons[key] = allocate_button
		stat_cell.add_child(allocate_button)

		stat_grid.add_child(stat_cell)

	# 6번째 칸(3행 2열): 지식 아래, 지혜 오른쪽에 배치
	var bonus_cell: HBoxContainer = HBoxContainer.new()
	bonus_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bonus_cell.custom_minimum_size = Vector2(0.0, 22.0)
	bonus_cell.alignment = BoxContainer.ALIGNMENT_BEGIN

	_bonus_label = field._label("Bonus Point: 0")
	_bonus_label.custom_minimum_size = Vector2.ZERO
	_bonus_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	bonus_cell.add_child(_bonus_label)
	stat_grid.add_child(bonus_cell)

	stats_content.add_child(stat_grid)
func refresh(field: FieldWindows, unit: FieldUnit) -> void:
	_active_field = field
	if _character_label == null:
		return

	if unit == null or not is_instance_valid(unit):
		_character_label.text = "(캐릭터 없음)"
		_level_label.text = "Lv.0"
		if _level_up_button != null:
			_level_up_button.disabled = true
			_level_up_button.modulate = Color(1.0, 1.0, 1.0, 0.35)
		if _consume_exp_label != null:
			_consume_exp_label.text = ""
		_race_label.text = "종족: -"
		_cur_exp_label.text = "보유 경험치: 0"
		for label in _combat_labels.values():
			(label as Label).text = ""
		for label in _stat_labels.values():
			(label as Label).text = ""
		if _bonus_label != null:
			_bonus_label.text = "Bonus Point: 0"
			_bonus_label.modulate = Color(0.75, 0.75, 0.75)
		for button in _stat_buttons.values():
			var btn: Button = button as Button
			btn.disabled = true
			btn.modulate = Color(1.0, 1.0, 1.0, 0.35)
		return

	var display_name: String = str(unit.get_meta("character_name", unit.unit_name))
	if display_name.is_empty():
		display_name = unit.unit_name
	_character_label.text = display_name
	_level_label.text = "Lv.%d" % unit.level
	_race_label.text = "종족: %s" % str(unit.get_meta("race_name", "인간"))

	var required_exp: int = ExpSystem.get_required_char_exp(unit.level)
	_cur_exp_label.text = "보유 경험치: %d" % unit.exp_points

	var can_level_up: bool = required_exp > 0 and unit.exp_points >= required_exp
	if _level_up_button != null:
		_level_up_button.disabled = not can_level_up
		_level_up_button.modulate = Color(1.0, 1.0, 1.0, 1.0) if can_level_up else Color(1.0, 1.0, 1.0, 0.35)
	if _consume_exp_label != null:
		_consume_exp_label.text = ("소모 경험치: %d" % required_exp) if can_level_up else ""

	var totals: Dictionary = STAT_DATA_SCRIPT.calculate_combat_stats(unit.stats, unit.max_hp, unit.max_mp)
	totals["atk"] = unit.atk
	_combat_labels["hp"].text = "HP: %d / %d" % [unit.hp, unit.max_hp]
	_combat_labels["mp"].text = "MP: %d / %d" % [unit.mp, unit.max_mp]
	_combat_labels["atk"].text = "공격력: %d" % int(totals.get("atk", 0))
	_combat_labels["def"].text = "방어력: %d" % int(totals.get("def", 0))
	_combat_labels["matk"].text = "마법공격력: %d" % int(totals.get("matk", 0))
	_combat_labels["mdef"].text = "마법방어력: %d" % int(totals.get("mdef", 0))

	for key in _stat_labels:
		var label: Label = _stat_labels[key] as Label
		label.text = "%s: %d" % [field._stat_name(str(key)), int(unit.stats.get(key, 0))]

	var bonus_points: int = int(unit.get_meta("bonus_points", 0))
	var has_bonus: bool = bonus_points > 0
	_bonus_label.text = "Bonus Point: %d" % bonus_points
	_bonus_label.modulate = Color(1.0, 0.88, 0.42) if has_bonus else Color(0.8, 0.8, 0.8)
	for button in _stat_buttons.values():
		var btn: Button = button as Button
		btn.disabled = not has_bonus
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if has_bonus else Color(1.0, 1.0, 1.0, 0.35)

func _on_level_up_pressed() -> void:
	if _owner_window == null:
		return
	var unit: FieldUnit = _owner_window.get_target_unit()
	if unit == null or not is_instance_valid(unit):
		return

	var required_exp: int = ExpSystem.get_required_char_exp(unit.level)
	if required_exp <= 0 or unit.exp_points < required_exp:
		return

	unit.exp_points -= required_exp
	unit.level += 1

	var gain_points: int = STAT_DATA_SCRIPT.get_levelup_bonus_points(1)
	unit.set_meta("bonus_points", int(unit.get_meta("bonus_points", 0)) + gain_points)

	_owner_window.notify_unit_updated()

func _allocate_bonus_point(stat_key: String) -> void:
	if _owner_window == null:
		return
	var unit: FieldUnit = _owner_window.get_target_unit()
	if unit == null:
		return

	var points: int = int(unit.get_meta("bonus_points", 0))
	if points <= 0 or stat_key not in STAT_DATA_SCRIPT.STAT_KEYS:
		return

	var previous_stats: Dictionary = unit.stats.duplicate(true)
	var previous_combat: Dictionary = STAT_DATA_SCRIPT.calculate_combat_stats(previous_stats)
	unit.stats[stat_key] = int(unit.stats.get(stat_key, 0)) + 1

	var totals: Dictionary = STAT_DATA_SCRIPT.calculate_combat_stats(unit.stats)
	unit.atk += int(totals.get("atk", 0)) - int(previous_combat.get("atk", 0))
	var max_hp_delta: int = int(totals.get("max_hp", 0)) - int(previous_combat.get("max_hp", 0))
	var max_mp_delta: int = int(totals.get("max_mp", 0)) - int(previous_combat.get("max_mp", 0))
	unit.max_hp += max_hp_delta
	unit.max_mp += max_mp_delta
	unit.hp = mini(unit.hp, unit.max_hp)
	unit.mp = mini(unit.mp, unit.max_mp)
	unit.combat_stats = totals

	unit.set_meta("bonus_points", points - 1)
	var spent_stats: Dictionary = unit.get_meta("spent_bonus_stats", {})
	spent_stats[stat_key] = int(spent_stats.get(stat_key, 0)) + 1
	unit.set_meta("spent_bonus_stats", spent_stats)

	_owner_window.notify_unit_updated()
