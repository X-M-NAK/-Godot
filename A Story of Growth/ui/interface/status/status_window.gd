class_name StatusWindow
extends VBoxContainer

var _active_field: FieldWindows
var _tabs: TabContainer
var _stats_tab: StatusStatsTab
var _equip_tab: EquipmentWindow
var _class_tab: StatusClassTab
var _license_tab: StatusLicenseTab
var _target_unit_override: FieldUnit

func build(field: FieldWindows) -> void:
	_active_field = field

	_tabs = TabContainer.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(_on_tab_changed)
	add_child(_tabs)

	# 1. Stats 탭
	_stats_tab = StatusStatsTab.new()
	_stats_tab.name = "Stats"
	_stats_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_child(_stats_tab)
	_stats_tab.build(field, self)

	# 2. Equip 탭 (기존 EquipmentWindow 연동)
	_equip_tab = EquipmentWindow.new()
	_equip_tab.name = "Equip"
	_equip_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_child(_equip_tab)
	_equip_tab.build(field)

	# 3. Class 탭
	_class_tab = StatusClassTab.new()
	_class_tab.name = "Class"
	_class_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_child(_class_tab)
	_class_tab.build(field, self)

	# 4. License 탭
	_license_tab = StatusLicenseTab.new()
	_license_tab.name = "license"
	_license_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_child(_license_tab)
	_license_tab.build(field, self)

	var timer: Timer = Timer.new()
	timer.wait_time = 0.25
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)
	timer.start()

	refresh(field)

# 외부(FieldWindows 등)에서 호출하는 전체 갱신 함수
func refresh(field: FieldWindows) -> void:
	if field == null:
		return
	_active_field = field
	var unit: FieldUnit = get_target_unit()

	if _stats_tab != null:
		_stats_tab.refresh(field, unit)
	if _equip_tab != null and _equip_tab.has_method("refresh"):
		_equip_tab.refresh(field)
	if _class_tab != null:
		_class_tab.refresh(field, unit)
	if _license_tab != null:
		_license_tab.refresh(field, unit)

# 하위 탭에서 스탯 투자·전직·장비 변경 등이 발생했을 때 호출하는 동기화 함수
func notify_unit_updated() -> void:
	if _active_field == null:
		return
	refresh(_active_field)
	_active_field.refresh_team()

# 모든 탭이 동일한 기준 캐릭터를 바라보도록 통합 조회
func set_target_unit(unit: FieldUnit) -> void:
	_target_unit_override = unit
	if _active_field != null:
		refresh(_active_field)

func get_target_unit() -> FieldUnit:
	if _target_unit_override != null and is_instance_valid(_target_unit_override):
		return _target_unit_override
	if _active_field == null or _active_field._party == null:
		return null
	var unit: FieldUnit = _active_field._party.main_character
	if unit == null:
		var members: Array[FieldUnit] = _active_field._party.members()
		if not members.is_empty():
			unit = members[0]
	if unit == null or not is_instance_valid(unit):
		return null
	return unit

func _on_tab_changed(_tab_idx: int) -> void:
	if _active_field != null:
		refresh(_active_field)

func _on_timer_timeout() -> void:
	if _active_field != null:
		refresh(_active_field)
