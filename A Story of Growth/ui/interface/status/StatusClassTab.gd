class_name StatusClassTab
extends VBoxContainer

const STAT_DATA_SCRIPT = preload("res://A Story of Growth/core/status.gd")

var _active_field: FieldWindows
var _owner_window: StatusWindow
var _cur_exp_label: Label
var _list_box: VBoxContainer
var _job_rows: Dictionary = {}
var _last_keys_signature: String = ""

func build(field: FieldWindows, owner_window: StatusWindow = null) -> void:
	_active_field = field
	_owner_window = owner_window
	add_theme_constant_override("separation", 10)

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

	# 1. 상단 보유 경험치 표시
	_cur_exp_label = field._label("보유 경험치: 0")
	_cur_exp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cur_exp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	main_vbox.add_child(_cur_exp_label)

	main_vbox.add_child(HSeparator.new())

	# 2. 직업 목록 스크롤 영역
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	main_vbox.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_list_box)

func refresh(field: FieldWindows, unit: FieldUnit) -> void:
	_active_field = field
	if _list_box == null:
		return

	if unit == null or not is_instance_valid(unit):
		if _cur_exp_label != null:
			_cur_exp_label.text = "보유 경험치: 0"
		_ensure_empty_notice(field, "캐릭터 없음")
		return

	if _cur_exp_label != null:
		_cur_exp_label.text = "보유 경험치: %d" % unit.exp_points

	var owned_jobs: Dictionary = _get_unit_jobs(unit)
	var job_ids: Array = owned_jobs.keys()
	var keys_signature: String = "|".join(job_ids)

	if keys_signature != _last_keys_signature:
		_last_keys_signature = keys_signature
		_job_rows.clear()
		for child in _list_box.get_children():
			child.queue_free()

		for i in range(job_ids.size()):
			var job_id: String = str(job_ids[i])
			var job_card: VBoxContainer = VBoxContainer.new()
			job_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			job_card.add_theme_constant_override("separation", 4)

			# 1줄: 직업명Lv1(스탯+X) ▲ 소모 경험치: Y
			var top_row: HBoxContainer = HBoxContainer.new()
			top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_row.custom_minimum_size = Vector2(0.0, 24.0)
			top_row.add_theme_constant_override("separation", 6)

			var title_label: Label = field._label("")
			title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
			top_row.add_child(title_label)

			var lv_up_btn: Button = Button.new()
			lv_up_btn.text = "▲"
			lv_up_btn.tooltip_text = "직업 레벨 업"
			lv_up_btn.custom_minimum_size = Vector2(24.0, 22.0)
			lv_up_btn.pressed.connect(_on_job_level_up_pressed.bind(job_id))
			top_row.add_child(lv_up_btn)

			var cost_label: Label = field._label("")
			cost_label.autowrap_mode = TextServer.AUTOWRAP_OFF
			cost_label.modulate = Color(1.0, 0.88, 0.42)
			cost_label.visible = false
			top_row.add_child(cost_label)

			job_card.add_child(top_row)

			# 2줄: 직업 고유효과
			var effect_label: Label = field._label("")
			effect_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			effect_label.modulate = Color(0.85, 0.92, 1.0)
			job_card.add_child(effect_label)

			# 3줄: 누적 추가 스탯
			var acc_stat_label: Label = field._label("")
			acc_stat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			acc_stat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			acc_stat_label.modulate = Color(0.82, 1.0, 0.84)
			job_card.add_child(acc_stat_label)

			_list_box.add_child(job_card)
			if i < job_ids.size() - 1:
				_list_box.add_child(HSeparator.new())

			_job_rows[job_id] = {
				"title_label": title_label,
				"button": lv_up_btn,
				"cost_label": cost_label,
				"effect_label": effect_label,
				"acc_stat_label": acc_stat_label,
			}

	for raw_id in job_ids:
		var job_id: String = str(raw_id)
		if not _job_rows.has(job_id):
			continue
		var widgets: Dictionary = _job_rows[job_id]
		var job_info: Dictionary = JobData.get_job(job_id)
		var job_name: String = str(job_info.get("name", job_id))
		var job_lv: int = int(owned_jobs[raw_id])
		var max_lv: int = int(job_info.get("max_level", job_info.get("max_lv", 0)))

		var per_lv_text: String = _format_per_level_stat(job_info)
		var title_label: Label = widgets["title_label"] as Label
		title_label.text = "%sLv%d(%s)" % [job_name, job_lv, per_lv_text]

		var req_exp: int = _get_required_job_exp(job_lv)
		var is_max: bool = max_lv > 0 and job_lv >= max_lv
		var can_level_up: bool = (not is_max) and req_exp > 0 and unit.exp_points >= req_exp

		var btn: Button = widgets["button"] as Button
		btn.disabled = not can_level_up
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if can_level_up else Color(1.0, 1.0, 1.0, 0.35)

		var cost_label: Label = widgets["cost_label"] as Label
		cost_label.visible = can_level_up
		cost_label.text = ("소모 경험치: %d" % req_exp) if can_level_up else ""

		var effect_label: Label = widgets["effect_label"] as Label
		effect_label.text = "고유효과: %s" % _format_unique_effect(job_info)

		var acc_stat_label: Label = widgets["acc_stat_label"] as Label
		acc_stat_label.text = "누적 추가 스탯: %s" % _format_accumulated_stats(job_info, job_lv)
func _on_job_level_up_pressed(job_id: String) -> void:
	if _owner_window == null:
		return
	var unit: FieldUnit = _owner_window.get_target_unit()
	if unit == null or not is_instance_valid(unit):
		return

	var owned_jobs: Dictionary = _get_unit_jobs(unit)
	if not owned_jobs.has(job_id):
		return

	var job_info: Dictionary = JobData.get_job(job_id)
	var job_lv: int = int(owned_jobs[job_id])
	var max_lv: int = int(job_info.get("max_level", job_info.get("max_lv", 0)))
	if max_lv > 0 and job_lv >= max_lv:
		return

	var req_exp: int = _get_required_job_exp(job_lv)
	if req_exp <= 0 or unit.exp_points < req_exp:
		return

	unit.exp_points -= req_exp
	owned_jobs[job_id] = job_lv + 1
	unit.set_meta("owned_jobs", owned_jobs)

	# 직업 레벨업에 따른 추가 스탯 실제 유닛 능력치에 반영
	var growth: Dictionary = _extract_stat_growth(job_info)
	if not growth.is_empty():
		var prev_combat: Dictionary = STAT_DATA_SCRIPT.calculate_combat_stats(unit.stats)
		for stat_key in growth:
			if stat_key in STAT_DATA_SCRIPT.STAT_KEYS:
				unit.stats[stat_key] = int(unit.stats.get(stat_key, 0)) + int(growth[stat_key])
		var new_combat: Dictionary = STAT_DATA_SCRIPT.calculate_combat_stats(unit.stats)
		unit.atk += int(new_combat.get("atk", 0)) - int(prev_combat.get("atk", 0))
		unit.max_hp += int(new_combat.get("max_hp", 0)) - int(prev_combat.get("max_hp", 0))
		unit.max_mp += int(new_combat.get("max_mp", 0)) - int(prev_combat.get("max_mp", 0))
		unit.hp = mini(unit.hp, unit.max_hp)
		unit.mp = mini(unit.mp, unit.max_mp)
		unit.combat_stats = new_combat

	_owner_window.notify_unit_updated()

func _extract_stat_growth(job_info: Dictionary) -> Dictionary:
	for candidate in ["stat_growth", "growth", "per_level_stats", "level_bonus", "stats"]:
		if job_info.has(candidate) and job_info[candidate] is Dictionary:
			return job_info[candidate]
	return {}

func _format_per_level_stat(job_info: Dictionary) -> String:
	var growth: Dictionary = _extract_stat_growth(job_info)
	var parts: Array[String] = []
	for key in STAT_DATA_SCRIPT.STAT_KEYS:
		var val: int = int(growth.get(key, 0))
		if val > 0:
			var stat_name: String = str(STAT_DATA_SCRIPT.STAT_NAMES.get(key, key))
			parts.append("%s+%d" % [stat_name, val])
	return "-" if parts.is_empty() else ", ".join(parts)

func _format_accumulated_stats(job_info: Dictionary, job_lv: int) -> String:
	var growth: Dictionary = _extract_stat_growth(job_info)
	var gained_levels: int = maxi(0, job_lv - 1)
	if growth.is_empty() or gained_levels <= 0:
		return "-"
	var parts: Array[String] = []
	for key in STAT_DATA_SCRIPT.STAT_KEYS:
		var val: int = int(growth.get(key, 0)) * gained_levels
		if val > 0:
			var stat_name: String = str(STAT_DATA_SCRIPT.STAT_NAMES.get(key, key))
			parts.append("%s+%d" % [stat_name, val])
	return "-" if parts.is_empty() else ", ".join(parts)

func _format_unique_effect(job_info: Dictionary) -> String:
	for candidate in ["unique_effect", "effect", "passive", "trait", "description", "desc"]:
		if job_info.has(candidate):
			var text: String = str(job_info[candidate]).strip_edges()
			if not text.is_empty():
				return text
	return "-"

func _get_unit_jobs(unit: FieldUnit) -> Dictionary:
	var owned_jobs: Dictionary = unit.get_meta("owned_jobs", {}).duplicate(true)
	if owned_jobs.is_empty():
		owned_jobs[JobData.DEFAULT_JOB] = 1
	return owned_jobs

func _get_required_job_exp(job_lv: int) -> int:
	var exp_script: Script = ExpSystem
	for method_info in exp_script.get_script_method_list():
		if str(method_info.get("name", "")) == "get_required_job_exp":
			return int(exp_script.call("get_required_job_exp", job_lv))
	return ExpSystem.get_required_char_exp(job_lv)

func _ensure_empty_notice(field: FieldWindows, text: String) -> void:
	var sig: String = "__empty__:" + text
	if _last_keys_signature == sig:
		return
	_last_keys_signature = sig
	_job_rows.clear()
	for child in _list_box.get_children():
		child.queue_free()
	_list_box.add_child(field._label(text))
