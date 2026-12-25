class_name JobTOP3Data
extends RefCounted

# --- 1. 최상위 직업 공통 기준 (마법사 계통 전용) ---
const TOP_RANK := 3                      # JobRank.TOP
const DEFAULT_PROMOTE_REQ_LEVEL := 50    # 상위(HIGH) 직업 Lv.50 이상에서 전직
const DEFAULT_NEXT_PROMOTE_LEVEL := 70   # 최상위 이후 초월/다음 단계 기준
const DEFAULT_EXTRACT_MIN_LEVEL := 50    # 직업의 정수 추출 가능 레벨 (Lv.50 통일)

# --- 2. 마법사 계통 최상위 직업 마스터 데이터 (JobTOP3.gd 전용) ---
const TOP_JOBS := {
	# =========================================================================
	# [최상위 직업 - TOP] 마법사 계통 (상위 Lv.50 전직 / 정수 추출 Lv.50 / 성장합 +15)
	# =========================================================================
	"archmage": {
		"id": "archmage",
		"name": "대마법사",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "원소 마법의 궁극적인 파괴력을 이끌어내어 전장을 초토화하는 마도 공격의 정점입니다.",
		"stat_growth": {"int": 11, "wis": 4},
		"equip_passive": {
			"weapon_categories": ["staff", "wand"],
			"magic_atk_rate": 0.65,
			"crit_rate": 0.15,
			"desc": "스태프, 완드 카테고리 무기 장착 시 마법 공격력 65%, 치명타 확률 15% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "pyromancer", "required_level": 50, "desc": "화염마법사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "cryomancer", "required_level": 50, "desc": "빙결마법사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "electromancer", "required_level": 50, "desc": "번개마법사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "geomancer", "required_level": 50, "desc": "대지마법사 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_archmage", "start_level": 1, "desc": "직업의 정수(대마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_archmage", "item_name": "직업의 정수(대마법사)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["pyromancer", "cryomancer", "electromancer", "geomancer"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"grand_sage": {
		"id": "grand_sage",
		"name": "대현자",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "모든 마법 학파와 마나 운용의 진리를 깨우쳐 공수를 겸비한 마법 계통의 총괄 정점입니다.",
		"stat_growth": {"int": 9, "wis": 6},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "orb", "grimoire"],
			"magic_atk_rate": 0.55,
			"def_rate": 0.15,
			"crit_rate": 0.10,
			"desc": "모든 마법 무기 장착 시 마법 공격력 55%, 방어력 15%, 치명타 확률 10% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "pyromancer", "required_level": 50, "desc": "화염마법사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "cryomancer", "required_level": 50, "desc": "빙결마법사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "electromancer", "required_level": 50, "desc": "번개마법사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "geomancer", "required_level": 50, "desc": "대지마법사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "dark_mage", "required_level": 50, "desc": "흑마법사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "warlock", "required_level": 50, "desc": "워록 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_grand_sage", "start_level": 1, "desc": "직업의 정수(대현자) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_grand_sage", "item_name": "직업의 정수(대현자)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["pyromancer", "cryomancer", "electromancer", "geomancer", "dark_mage", "warlock"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	}
}

# --- 3. 조회 및 연동 헬퍼 함수 ---
static func get_job(job_id: String) -> Dictionary:
	return TOP_JOBS.get(job_id, {})

static func has_job(job_id: String) -> bool:
	return TOP_JOBS.has(job_id)

static func get_all_top_jobs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in TOP_JOBS:
		result.append(TOP_JOBS[key])
	return result

static func get_stat_growth(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	return job.get("stat_growth", {}).duplicate()

static func get_equip_passive(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	return job.get("equip_passive", {}).duplicate(true)

static func get_promote_min_level(job_id: String) -> int:
	var job: Dictionary = get_job(job_id)
	return job.get("promote_min_level", DEFAULT_NEXT_PROMOTE_LEVEL)

static func get_extract_min_level(job_id: String) -> int:
	var job: Dictionary = get_job(job_id)
	return job.get("extract_min_level", DEFAULT_EXTRACT_MIN_LEVEL)

static func get_promote_requirements(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	return job.get("promote_requirements", {}).duplicate(true)

static func get_extract_item_info(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	var actions: Dictionary = job.get("max_level_actions", {})
	return actions.get("extract_item", {}).duplicate()

static func get_job_by_essence_item(item_id: String) -> Dictionary:
	for key in TOP_JOBS:
		var routes: Array = TOP_JOBS[key].get("unlock_routes", [])
		for route in routes:
			if route.get("type", "") == "use_essence" and route.get("item_id", "") == item_id:
				return TOP_JOBS[key]
	return {}

static func get_top_jobs_from_prev(prev_job_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in TOP_JOBS:
		var req: Dictionary = TOP_JOBS[key].get("promote_requirements", {})
		var prev_ids: Array = req.get("prev_job_ids", [])
		if prev_ids.has(prev_job_id):
			result.append(TOP_JOBS[key])
	return result
