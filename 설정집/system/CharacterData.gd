class_name CharacterData
extends RefCounted

const MAX_LEVEL: int = 99

# 기본 정보
var char_name: String = ""
var race_id: String = "human"
var is_named: bool = false

# 캐릭터 레벨 / 경험치 / 환생 / 슬롯
var char_level: int = 1
var char_exp: int = 0
var rebirth_count: int = 0
var max_job_slots: int = 1 # 기본 1슬롯 (직업 보유 상태로 영입 시 2슬롯)
var free_stat_points: int = 0

# 스탯 데이터 (Status.gd의 StatData 규격 연동)
var base_stats: Dictionary = StatData.create_base_stats(5, 5, 5, 5, 5)
var race_bonus_stats: Dictionary = StatData.create_base_stats(0, 0, 0, 0, 0)
var allocated_stats: Dictionary = StatData.create_base_stats(0, 0, 0, 0, 0)
var job_levelup_stats: Dictionary = StatData.create_base_stats(0, 0, 0, 0, 0)

# 전직 시 영구 중첩되는 추가 성장 보너스 (일반 전직 50% 계승 + 준상위 전직 전용 보너스 합산)
var promoted_bonus_stats: Dictionary = StatData.create_base_stats(0, 0, 0, 0, 0)

# 보유 직업 목록: [{ "job_id": String, "level": int, "exp": int }]
var jobs: Array[Dictionary] = []
var active_job_index: int = -1

# 스킬 숙련도 및 경험치: { "skill_id": { "level": int, "exp": int } }
var skills: Dictionary = {}

# 개인 소지 아이템 (정수 아이템 테스트/연동용): { "item_id": int }
var inventory: Dictionary = {}

# 장착 중인 장비 슬롯: { "weapon": Dictionary, "sub_weapon": Dictionary, "armor": Dictionary, ... }
var equipped_items: Dictionary = {}


func _init(p_name: String = "무명", initial_job_id: String = "", p_race_id: String = "human", p_race_bonus: Dictionary = {}) -> void:
	char_name = p_name
	apply_race(p_race_id, p_race_bonus)

	if initial_job_id != "" and _has_any_job_data(initial_job_id):
		# 직업을 가진 상태로 영입/생성되면 기존 1개 + 추가 1개 = 총 2슬롯 부여
		max_job_slots = 2
		_add_job_entry(initial_job_id, 1)
		active_job_index = 0
	else:
		max_job_slots = 1


# --- 종족(RaceData) 기반 기본 스탯 및 추가 보너스 설정 ---
func apply_race(p_race_id: String, p_race_bonus: Dictionary = {}) -> void:
	race_id = p_race_id
	base_stats = RaceData.get_race_base_stats(p_race_id)
	for key in StatData.STAT_KEYS:
		race_bonus_stats[key] = p_race_bonus.get(key, 0)


# --- 경험치 테이블 ---
func get_required_char_exp(level: int) -> int:
	return 100 + (level - 1) * 50


func get_required_job_exp(level: int) -> int:
	return 80 + (level - 1) * 40


# --- 사냥/전투 캐릭터 경험치 획득 ---
func add_char_exp(amount: int) -> int:
	if amount <= 0 or char_level >= MAX_LEVEL:
		return 0
	var leveled_up: int = 0
	char_exp += amount
	while char_level < MAX_LEVEL and char_exp >= get_required_char_exp(char_level):
		char_exp -= get_required_char_exp(char_level)
		char_level += 1
		free_stat_points += max_job_slots # 레벨업 시 보유 직업 슬롯 수만큼 자유 스탯 지급
		leveled_up += 1
	if char_level >= MAX_LEVEL:
		char_exp = 0
	return leveled_up


# --- 전투 중 사용 직업 및 스킬 경험치 획득 ---
func add_battle_job_and_skill_exp(job_exp_amount: int, used_skill_id: String = "", skill_exp_amount: int = 0) -> Dictionary:
	var result := {"job_leveled_up": 0, "skill_leveled_up": 0}
	if active_job_index >= 0 and active_job_index < jobs.size() and job_exp_amount > 0:
		var job_entry: Dictionary = jobs[active_job_index]
		var job_def: Dictionary = _get_any_job_data(job_entry["job_id"])
		var growth: Dictionary = job_def.get("stat_growth", {})
		job_entry["exp"] += job_exp_amount
		while job_entry["level"] < MAX_LEVEL and job_entry["exp"] >= get_required_job_exp(job_entry["level"]):
			job_entry["exp"] -= get_required_job_exp(job_entry["level"])
			job_entry["level"] += 1
			result["job_leveled_up"] += 1
			# 직업 고정 성장치 + 누적된 전직 보너스 성장치 반영
			for key in StatData.STAT_KEYS:
				job_levelup_stats[key] += growth.get(key, 0) + promoted_bonus_stats.get(key, 0)
		if job_entry["level"] >= MAX_LEVEL:
			job_entry["exp"] = 0

	if used_skill_id != "" and skill_exp_amount > 0:
		if not skills.has(used_skill_id):
			skills[used_skill_id] = {"level": 1, "exp": 0}
		var sk: Dictionary = skills[used_skill_id]
		sk["exp"] += skill_exp_amount
		var req_sk_exp: int = 50 + (sk["level"] - 1) * 30
		while sk["level"] < MAX_LEVEL and sk["exp"] >= req_sk_exp:
			sk["exp"] -= req_sk_exp
			sk["level"] += 1
			result["skill_leveled_up"] += 1
			req_sk_exp = 50 + (sk["level"] - 1) * 30
	return result


# --- 자유 스탯 투자 ---
func allocate_stat(stat_key: String, points: int = 1) -> bool:
	if not StatData.STAT_KEYS.has(stat_key) or points <= 0 or free_stat_points < points:
		return false
	free_stat_points -= points
	allocated_stats[stat_key] += points
	return true


# --- 캐릭터 Lv.99 무한 환생 (슬롯 +1 영구 확장) ---
func can_rebirth() -> bool:
	return char_level >= MAX_LEVEL


func rebirth() -> bool:
	if not can_rebirth():
		return false
	char_level = 1
	char_exp = 0
	rebirth_count += 1
	max_job_slots += 1
	return true
# --- 직업 전직 (일반 전직 50% 계승 / 준상위 전직 전용 보너스 적용) ---
func can_promote_job(slot_index: int, target_job_id: String) -> Dictionary:
	if slot_index < 0 or slot_index >= jobs.size():
		return {"ok": false, "reason": "유효하지 않은 직업 슬롯입니다."}
	var current_entry: Dictionary = jobs[slot_index]
	var current_id: String = current_entry["job_id"]
	var current_lv: int = current_entry["level"]
	var current_def: Dictionary = _get_any_job_data(current_id)
	var target_def: Dictionary = _get_any_job_data(target_job_id)

	if current_def.is_empty() or target_def.is_empty():
		return {"ok": false, "reason": "존재하지 않는 직업 데이터입니다."}

	var promote_targets: Array = current_def.get("max_level_actions", {}).get("promote_targets", [])
	if not promote_targets.has(target_job_id):
		return {"ok": false, "reason": "해당 직업으로 전직할 수 없는 트리입니다."}

	var req_lv: int = current_def.get("promote_min_level", 99)
	if current_lv < req_lv:
		return {"ok": false, "reason": "전직 요구 레벨(%d)이 부족합니다." % req_lv}

	return {"ok": true, "reason": "전직 가능"}


func promote_job(slot_index: int, target_job_id: String) -> Dictionary:
	var check: Dictionary = can_promote_job(slot_index, target_job_id)
	if not check["ok"]:
		return check

	var current_id: String = jobs[slot_index]["job_id"]
	var current_def: Dictionary = _get_any_job_data(current_id)
	var is_current_special: bool = JobPlus1Data.has_job(current_id)

	if is_current_special:
		# 준상위('견습~') 특수직업 전직 시: 50% 계승 대신 promote_bonus_stats 적용
		var special_bonus: Dictionary = JobPlus1Data.get_promote_bonus_stats(current_id)
		for key in StatData.STAT_KEYS:
			promoted_bonus_stats[key] += special_bonus.get(key, 0)
	else:
		# 일반 직업 전직 시: 이전 직업 스탯 성장치의 50%(소수점 버림) 영구 누적
		var prev_growth: Dictionary = current_def.get("stat_growth", {})
		for key in StatData.STAT_KEYS:
			promoted_bonus_stats[key] += int(prev_growth.get(key, 0) * 0.5)

	jobs[slot_index] = {"job_id": target_job_id, "level": 1, "exp": 0}
	return {"ok": true, "reason": "%s(으)로 전직 완료!" % _get_any_job_data(target_job_id).get("name", target_job_id)}


# --- 특수직업 융합 (보유한 두 재료 직업을 합쳐 1슬롯 특수직업 획득) ---
func can_fuse_jobs(slot_a: int, slot_b: int, target_special_id: String) -> Dictionary:
	if slot_a == slot_b or slot_a < 0 or slot_b < 0 or slot_a >= jobs.size() or slot_b >= jobs.size():
		return {"ok": false, "reason": "서로 다른 두 개의 유효한 직업 슬롯을 선택해야 합니다."}
	if not JobPlus1Data.has_job(target_special_id):
		return {"ok": false, "reason": "존재하지 않는 특수직업입니다."}

	var spec_def: Dictionary = JobPlus1Data.get_job(target_special_id)
	var req_lv: int = spec_def.get("fusion_min_level", 10)
	if jobs[slot_a]["level"] < req_lv or jobs[slot_b]["level"] < req_lv:
		return {"ok": false, "reason": "융합에 필요한 최소 직업 레벨(%d)이 부족합니다." % req_lv}

	var id_a: String = jobs[slot_a]["job_id"]
	var id_b: String = jobs[slot_b]["job_id"]
	var valid_groups: Array = spec_def.get("merge_source_groups", [])
	var matched: bool = false
	for group in valid_groups:
		if group.size() == 2:
			if (group[0] == id_a and group[1] == id_b) or (group[0] == id_b and group[1] == id_a):
				matched = true
				break

	if not matched:
		return {"ok": false, "reason": "선택한 두 직업 조합으로는 해당 특수직업을 융합할 수 없습니다."}
	return {"ok": true, "reason": "융합 가능"}


func fuse_jobs(slot_a: int, slot_b: int, target_special_id: String) -> Dictionary:
	var check: Dictionary = can_fuse_jobs(slot_a, slot_b, target_special_id)
	if not check["ok"]:
		return check

	# 뒤쪽 인덱스부터 제거하여 앞쪽 인덱스 밀림 방지
	var first_idx: int = mini(slot_a, slot_b)
	var second_idx: int = maxi(slot_a, slot_b)
	jobs.remove_at(second_idx)
	jobs.remove_at(first_idx)

	# 융합된 특수직업은 자체 stat_growth가 두 직업의 100% 합으로 정의되어 있으므로 추가 50% 보너스 미지급
	_add_job_entry(target_special_id, 1)
	active_job_index = jobs.size() - 1
	return {"ok": true, "reason": "%s 융합 성공!" % JobPlus1Data.get_job(target_special_id).get("name", target_special_id)}


# --- 직업의 정수 추출 (추출 시 직업 소모 및 슬롯 반환) ---
func can_extract_job_essence(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= jobs.size():
		return {"ok": false, "reason": "유효하지 않은 직업 슬롯입니다."}
	var entry: Dictionary = jobs[slot_index]
	var job_def: Dictionary = _get_any_job_data(entry["job_id"])
	if job_def.is_empty():
		return {"ok": false, "reason": "직업 데이터를 찾을 수 없습니다."}

	var req_lv: int = job_def.get("extract_min_level", 99)
	if entry["level"] < req_lv:
		return {"ok": false, "reason": "정수 추출 가능 레벨(%d)에 도달하지 못했습니다." % req_lv}

	var extract_info: Dictionary = job_def.get("max_level_actions", {}).get("extract_item", {})
	if extract_info.is_empty():
		return {"ok": false, "reason": "추출 가능한 정수 정보가 없습니다."}
	return {"ok": true, "item_id": extract_info["item_id"], "item_name": extract_info["item_name"]}


func extract_job_essence(slot_index: int) -> Dictionary:
	var check: Dictionary = can_extract_job_essence(slot_index)
	if not check["ok"]:
		return check

	var item_id: String = check["item_id"]
	jobs.remove_at(slot_index)
	if jobs.is_empty():
		active_job_index = -1
	else:
		active_job_index = clampi(active_job_index, 0, jobs.size() - 1)

	inventory[item_id] = inventory.get(item_id, 0) + 1
	return {"ok": true, "item_id": item_id, "reason": "%s 추출 완료! (직업 슬롯 1칸 확보)" % check["item_name"]}


# --- 직업의 정수 아이템 사용 (Lv.1로 즉시 습득) ---
func use_job_essence(item_id: String) -> Dictionary:
	if inventory.get(item_id, 0) <= 0:
		return {"ok": false, "reason": "보유한 직업의 정수가 없습니다."}
	if jobs.size() >= max_job_slots:
		return {"ok": false, "reason": "남은 직업 슬롯이 없습니다. (최대 %d슬롯)" % max_job_slots}

	var job_def: Dictionary = _find_job_by_essence(item_id)
	if job_def.is_empty():
		return {"ok": false, "reason": "해당 정수와 연결된 직업을 찾을 수 없습니다."}

	inventory[item_id] -= 1
	if inventory[item_id] <= 0:
		inventory.erase(item_id)

	_add_job_entry(job_def["id"], 1)
	if active_job_index == -1:
		active_job_index = 0
	return {"ok": true, "reason": "%s 직업을 Lv.1로 습득했습니다!" % job_def.get("name", job_def["id"])}


# --- 직업의 정수 아이템 합성 (인벤토리 내 두 정수 소모 -> 상위 정수 제작) ---
func craft_job_essence(essence_a: String, essence_b: String, target_special_id: String) -> Dictionary:
	var spec_def: Dictionary = _get_any_job_data(target_special_id)
	if spec_def.is_empty():
		return {"ok": false, "reason": "존재하지 않는 목표 직업입니다."}

	if essence_a == essence_b:
		if inventory.get(essence_a, 0) < 2:
			return {"ok": false, "reason": "동일한 정수가 2개 필요합니다."}
	else:
		if inventory.get(essence_a, 0) < 1 or inventory.get(essence_b, 0) < 1:
			return {"ok": false, "reason": "합성에 필요한 정수 아이템이 부족합니다."}

	var job_a: Dictionary = _find_job_by_essence(essence_a)
	var job_b: Dictionary = _find_job_by_essence(essence_b)
	if job_a.is_empty() or job_b.is_empty():
		return {"ok": false, "reason": "정수와 연결된 직업 정보를 확인할 수 없습니다."}

	var valid_groups: Array = spec_def.get("merge_source_groups", [])
	var matched: bool = false
	for group in valid_groups:
		if group.size() == 2:
			if (group[0] == job_a["id"] and group[1] == job_b["id"]) or (group[0] == job_b["id"] and group[1] == job_a["id"]):
				matched = true
				break

	if not matched:
		return {"ok": false, "reason": "해당 두 정수의 조합으로는 제작할 수 없습니다."}

	var result_essence: Dictionary = spec_def.get("max_level_actions", {}).get("extract_item", {})
	if result_essence.is_empty():
		return {"ok": false, "reason": "결과 정수 아이템 정보가 정의되어 있지 않습니다."}

	for req_id in [essence_a, essence_b]:
		inventory[req_id] -= 1
		if inventory[req_id] <= 0:
			inventory.erase(req_id)

	var out_id: String = result_essence["item_id"]
	inventory[out_id] = inventory.get(out_id, 0) + 1
	return {"ok": true, "item_id": out_id, "reason": "%s 합성 완료!" % result_essence.get("item_name", out_id)}
# --- 최종 기본 5대 스탯 합산 (기본 + 종족 + 자유투자 + 직업성장 + 장비보너스) ---
func get_total_base_stats(equipment_bonus: Dictionary = {}) -> Dictionary:
	var total: Dictionary = {}
	for key in StatData.STAT_KEYS:
		total[key] = (
			base_stats.get(key, 0)
			+ race_bonus_stats.get(key, 0)
			+ allocated_stats.get(key, 0)
			+ job_levelup_stats.get(key, 0)
			+ equipment_bonus.get(key, 0)
		)
	return total


# --- Status.gd의 StatData를 활용한 기본 전투 능력치 계산 ---
func get_combat_stats(equipment_bonus: Dictionary = {}, base_hp: int = 50, base_mp: int = 20) -> Dictionary:
	var total_base: Dictionary = get_total_base_stats(equipment_bonus)
	return StatData.calculate_combat_stats(total_base, base_hp, base_mp)


# --- 장비 스탯 합산 및 활성 직업 무기 패시브(equip_passive) 반영 최종 전투력 계산 ---
func get_final_combat_stats(base_hp: int = 50, base_mp: int = 20) -> Dictionary:
	var equip_stat_bonus: Dictionary = StatData.create_base_stats(0, 0, 0, 0, 0)
	var equip_flat_combat := {"max_hp": 0, "max_mp": 0, "atk": 0, "matk": 0, "def": 0, "mdef": 0}

	for slot in equipped_items:
		var item: Dictionary = equipped_items[slot]
		if item.is_empty():
			continue
		var s_bonus: Dictionary = item.get("stat_bonus", {})
		for key in StatData.STAT_KEYS:
			equip_stat_bonus[key] += s_bonus.get(key, 0)
		for c_key in equip_flat_combat:
			equip_flat_combat[c_key] += item.get(c_key, 0)

	var combat: Dictionary = get_combat_stats(equip_stat_bonus, base_hp, base_mp)
	for c_key in equip_flat_combat:
		combat[c_key] += equip_flat_combat[c_key]

	# 현재 활성 직업의 무기 장착 패시브 배율 반영
	var active_job: Dictionary = get_active_job_data()
	var passive: Dictionary = active_job.get("equip_passive", {})
	var weapon: Dictionary = equipped_items.get("weapon", {})
	var sub_weapon: Dictionary = equipped_items.get("sub_weapon", {})

	if not passive.is_empty() and not weapon.is_empty():
		var weapon_cat: String = weapon.get("category", "")
		var target_cats: Array = passive.get("weapon_categories", [])
		var need_shield: bool = passive.get("require_shield", false)
		var has_shield: bool = sub_weapon.get("category", "") == "shield"

		if target_cats.has(weapon_cat) and (not need_shield or has_shield):
			combat["atk"] = int(combat["atk"] * passive.get("atk_mult", 1.0))
			combat["matk"] = int(combat["matk"] * passive.get("matk_mult", 1.0))
			combat["def"] = int(combat["def"] * passive.get("def_mult", 1.0))
			combat["mdef"] = int(combat["mdef"] * passive.get("mdef_mult", 1.0))

	return combat


# --- 현재 활성 직업 정보 조회 ---
func get_active_job_data() -> Dictionary:
	if active_job_index < 0 or active_job_index >= jobs.size():
		return {}
	return _get_any_job_data(jobs[active_job_index]["job_id"])


# --- 내부 통합 조회 헬퍼 (JobData + JobPlus1Data + JobTOPData) ---
func _add_job_entry(job_id: String, level: int = 1) -> void:
	jobs.append({"job_id": job_id, "level": level, "exp": 0})


func _has_any_job_data(job_id: String) -> bool:
	return JobData.JOBS.has(job_id) or JobPlus1Data.has_job(job_id) or JobTOPData.has_job(job_id)


func _get_any_job_data(job_id: String) -> Dictionary:
	if JobData.JOBS.has(job_id):
		return JobData.JOBS[job_id]
	if JobPlus1Data.has_job(job_id):
		return JobPlus1Data.get_job(job_id)
	if JobTOPData.has_job(job_id):
		return JobTOPData.get_job(job_id)
	return {}


func _find_job_by_essence(item_id: String) -> Dictionary:
	for key in JobData.JOBS:
		var routes: Array = JobData.JOBS[key].get("unlock_routes", [])
		for route in routes:
			if route.get("type", "") == "use_essence" and route.get("item_id", "") == item_id:
				return JobData.JOBS[key]
	var plus_job: Dictionary = JobPlus1Data.get_job_by_essence_item(item_id)
	if not plus_job.is_empty():
		return plus_job
	return JobTOPData.get_job_by_essence_item(item_id)


# --- 세이브 / 로드용 직렬화 ---
func to_dict() -> Dictionary:
	return {
		"char_name": char_name,
		"race_id": race_id,
		"is_named": is_named,
		"char_level": char_level,
		"char_exp": char_exp,
		"rebirth_count": rebirth_count,
		"max_job_slots": max_job_slots,
		"free_stat_points": free_stat_points,
		"base_stats": base_stats.duplicate(),
		"race_bonus_stats": race_bonus_stats.duplicate(),
		"allocated_stats": allocated_stats.duplicate(),
		"job_levelup_stats": job_levelup_stats.duplicate(),
		"promoted_bonus_stats": promoted_bonus_stats.duplicate(),
		"jobs": jobs.duplicate(true),
		"active_job_index": active_job_index,
		"skills": skills.duplicate(true),
		"inventory": inventory.duplicate(),
		"equipped_items": equipped_items.duplicate(true)
	}


static func from_dict(data: Dictionary) -> CharacterData:
	var c := CharacterData.new(data.get("char_name", "무명"))
	c.race_id = data.get("race_id", "human")
	c.is_named = data.get("is_named", false)
	c.char_level = data.get("char_level", 1)
	c.char_exp = data.get("char_exp", 0)
	c.rebirth_count = data.get("rebirth_count", 0)
	c.max_job_slots = data.get("max_job_slots", 1)
	c.free_stat_points = data.get("free_stat_points", 0)
	c.base_stats = data.get("base_stats", StatData.create_base_stats()).duplicate()
	c.race_bonus_stats = data.get("race_bonus_stats", StatData.create_base_stats(0, 0, 0, 0, 0)).duplicate()
	c.allocated_stats = data.get("allocated_stats", StatData.create_base_stats(0, 0, 0, 0, 0)).duplicate()
	c.job_levelup_stats = data.get("job_levelup_stats", StatData.create_base_stats(0, 0, 0, 0, 0)).duplicate()
	c.promoted_bonus_stats = data.get("promoted_bonus_stats", StatData.create_base_stats(0, 0, 0, 0, 0)).duplicate()
	c.jobs.assign(data.get("jobs", []).duplicate(true))
	c.active_job_index = data.get("active_job_index", -1)
	c.skills = data.get("skills", {}).duplicate(true)
	c.inventory = data.get("inventory", {}).duplicate()
	c.equipped_items = data.get("equipped_items", {}).duplicate(true)
	return c
