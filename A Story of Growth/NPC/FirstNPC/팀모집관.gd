class_name FirstRecruitmentService
extends Node

const JOB_DATA_SCRIPT = preload("res://A Story of Growth/data/Job/Job.gd")
const STAT_DATA_SCRIPT = preload("res://A Story of Growth/core/status.gd")

var party: FieldParty
var dialog: FieldDialog
var _last_npc: FieldNPC
var hud: FieldHUD
var control: FieldControl

func setup(p_party: FieldParty, p_dialog: FieldDialog, p_hud: FieldHUD, p_control: FieldControl) -> void:
	party = p_party
	dialog = p_dialog
	hud = p_hud
	control = p_control

func open_npc(npc: FieldNPC) -> void:
	_last_npc = npc
	party.set_paused(true)
	if control != null:
		control.enabled = false
	_open_recruitment(npc)

func _open_recruitment(npc: FieldNPC) -> void:
	_last_npc = npc
	var options: Array = []
	var count: int = randi_range(10, 20)
	var names: Array[String] = NameGenerator.create_unique_names(count)
	var has_room: bool = party.members().size() < FieldData.MAX_PARTY
	for candidate_name in names:
		var candidate: Dictionary = _create_candidate(candidate_name)
		var row: HBoxContainer = HBoxContainer.new()
		var recruit_button: Button = Button.new()
		recruit_button.text = "%s Lv.%d · %s 영입" % [candidate_name, int(candidate.get("level", 1)), str(candidate.get("job", "무직"))]
		recruit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		recruit_button.disabled = not has_room
		recruit_button.pressed.connect(_recruit.bind(npc, candidate))
		row.add_child(recruit_button)
		var detail_button: Button = Button.new()
		detail_button.text = "상세"
		detail_button.pressed.connect(_show_profile.bind(candidate))
		row.add_child(detail_button)
		options.append({"custom_node": row})
	if not has_room:
		options.append({"label": "빈 팀 슬롯이 없습니다.", "disabled": true})
	options.append({"label": "닫기", "action": dialog.close})
	dialog.open_menu("%s (%s)" % [npc.npc_name, npc.role], "새로 생성된 용병 후보 %d명 (%d/%d)" % [count, party.members().size(), FieldData.MAX_PARTY], options)

func _create_candidate(candidate_name: String) -> Dictionary:
	var race_id: String = RaceData.pick_random_common_race_id()
	var level: int = randi_range(1, 10)
	var slots: int = randi_range(1, 2)
	var job_ids: Array[String] = []
	for id_variant in JOB_DATA_SCRIPT.JOBS.keys():
		var id: String = str(id_variant)
		var job: Dictionary = JOB_DATA_SCRIPT.get_job(id)
		if id != JOB_DATA_SCRIPT.DEFAULT_JOB and bool(job.get("is_recruitable", false)):
			job_ids.append(id)
	job_ids.shuffle()
	job_ids = job_ids.slice(0, mini(slots, job_ids.size()))

	var owned_jobs: Dictionary = {}
	var job_names: PackedStringArray = PackedStringArray()
	for id in job_ids:
		owned_jobs[id] = 1
		job_names.append(str(JOB_DATA_SCRIPT.get_job(id).get("name", id)))

	# 1. 종족 기본 스탯
	var base_stats: Dictionary = STAT_DATA_SCRIPT.create_level_one_stats(race_id)

	# 2. 보유 직업 레벨(Lv.1 기준: 성장 횟수 0) 반영
	var stats: Dictionary = base_stats.duplicate(true)
	for id in owned_jobs.keys():
		var job_lv: int = int(owned_jobs[id])
		var gained_job_levels: int = maxi(0, job_lv - 1)
		if gained_job_levels > 0:
			stats = STAT_DATA_SCRIPT.apply_job_growth(stats, [id], gained_job_levels)

	# 3. 캐릭터 레벨업 보너스 포인트 (레벨당 고정 1포인트, 랜덤 분배 없이 미분배 포인트로 지급)
	var spent_bonus: Dictionary = {}
	for stat_variant in STAT_DATA_SCRIPT.STAT_KEYS:
		spent_bonus[str(stat_variant)] = 0
	var unspent_bonus_points: int = STAT_DATA_SCRIPT.get_levelup_bonus_points(level - 1)

	var combat: Dictionary = STAT_DATA_SCRIPT.calculate_combat_stats(stats)
	var chosen_job_id: String = job_ids[0] if not job_ids.is_empty() else JOB_DATA_SCRIPT.DEFAULT_JOB
	var chosen_job: Dictionary = JOB_DATA_SCRIPT.get_job(chosen_job_id)
	var job_name: String = str(chosen_job.get("name", "무직"))

	return {
		"name": candidate_name,
		"character_name": candidate_name,
		"job": " / ".join(job_names),
		"owned_jobs": owned_jobs,
		"race_id": race_id,
		"race_name": str(RaceData.get_race(race_id).get("name", "인간")),
		"job_slots": slots,
		"level": level,
		"exp": 0,
		"base_stats": base_stats,
		"stats": stats,
		"bonus_points": unspent_bonus_points,
		"bonus_points_spent": 0,
		"spent_bonus_stats": spent_bonus,
		"hp": int(combat["max_hp"]),
		"max_hp": int(combat["max_hp"]),
		"mp": int(combat["max_mp"]),
		"max_mp": int(combat["max_mp"]),
		"atk": int(combat["atk"]),
		"weapon": _starter_weapon(job_name),
		"tex_key": "hero",
		"skills": [],
	}

func _starter_weapon(job: String) -> Dictionary:
	match job:
		"궁수": return (BowData.ITEMS[0] as Dictionary).duplicate(true)
		"전사": return (OneHandedSwordData.ITEMS[0] as Dictionary).duplicate(true)
		"모험가", "병사": return (SpearData.ITEMS[0] as Dictionary).duplicate(true)
	return {"name": "맨손", "category": "fist", "atk": 5, "range": 1}

func _show_profile(candidate: Dictionary) -> void:
	var window_nodes: Array[Node] = get_tree().get_nodes_in_group("field_windows")
	if not window_nodes.is_empty():
		var profile_data: Dictionary = candidate.duplicate(true)
		profile_data["race_name"] = str(RaceData.get_race(str(candidate.get("race_id", "human"))).get("name", "인간"))
		(window_nodes[0] as FieldWindows).show_recruit_profile(profile_data)

func _recruit(npc: FieldNPC, candidate: Dictionary) -> void:
	if party.members().size() >= FieldData.MAX_PARTY:
		_open_recruitment(npc)
		return
	var member: FieldFollower = party.recruit_member(candidate.duplicate(true))
	var windows_nodes: Array[Node] = get_tree().get_nodes_in_group("field_windows")
	if not windows_nodes.is_empty():
		(windows_nodes[0] as FieldWindows).register_recruited_member(member)
	else:
		party.set_active_members(party.members())
	if control != null:
		control.select_all()
	hud.log_line("%s이(가) 팀에 합류했습니다." % member.unit_name, "시스템")
	hud.toast("%s 합류!" % member.unit_name)
	hud.refresh()
	_open_recruitment(npc)
