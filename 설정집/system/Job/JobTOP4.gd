class_name JobTOP4Data
extends RefCounted

# --- 1. 최상위 직업 공통 기준 (사제 계통 전용) ---
const TOP_RANK := 3                      # JobRank.TOP
const DEFAULT_PROMOTE_REQ_LEVEL := 50    # 상위(HIGH) 직업 Lv.50 이상에서 전직
const DEFAULT_NEXT_PROMOTE_LEVEL := 70   # 최상위 이후 초월/다음 단계 기준
const DEFAULT_EXTRACT_MIN_LEVEL := 50    # 직업의 정수 추출 가능 레벨 (Lv.50 통일)

# --- 2. 사제 계통 최상위 직업 마스터 데이터 (JobTOP4.gd 전용) ---
const TOP_JOBS := {
	# =========================================================================
	# [최상위 직업 - TOP] 사제 계통 (상위 Lv.50 전직 / 정수 추출 Lv.50 / 성장합 +15)
	# =========================================================================
	"high_priest": {
		"id": "high_priest",
		"name": "대사제",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "신의 은총과 생명의 기적을 현현시켜 아군을 치유하고 수호하는 성직자의 최고봉입니다.",
		"stat_growth": {"con": 3, "int": 4, "wis": 8},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "grimoire"],
			"magic_atk_rate": 0.50,
			"def_rate": 0.25,
			"desc": "스태프, 완드, 성서 카테고리 무기 장착 시 마법 공격력 50%, 방어력 25% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "priest", "required_level": 50, "desc": "사제 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "bishop", "required_level": 50, "desc": "비숍 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "oracle", "required_level": 50, "desc": "오라클 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_high_priest", "start_level": 1, "desc": "직업의 정수(대사제) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_high_priest", "item_name": "직업의 정수(대사제)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["priest", "bishop", "oracle"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"pontiff": {
		"id": "pontiff",
		"name": "교황",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "신성의 권능과 심판의 성광을 동시에 다루어 교단과 전장을 이끄는 신앙의 대리자입니다.",
		"stat_growth": {"con": 4, "int": 5, "wis": 6},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "mace", "grimoire", "orb"],
			"magic_atk_rate": 0.55,
			"def_rate": 0.20,
			"crit_rate": 0.10,
			"desc": "모든 성직자 무기 장착 시 마법 공격력 55%, 방어력 20%, 치명타 확률 10% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "priest", "required_level": 50, "desc": "사제 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "bishop", "required_level": 50, "desc": "비숍 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "exorcist", "required_level": 50, "desc": "퇴마사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "oracle", "required_level": 50, "desc": "오라클 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_pontiff", "start_level": 1, "desc": "직업의 정수(교황) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_pontiff", "item_name": "직업의 정수(교황)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["priest", "bishop", "exorcist", "oracle"],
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
