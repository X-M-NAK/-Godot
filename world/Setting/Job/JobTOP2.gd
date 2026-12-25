class_name JobTOP2Data
extends RefCounted

# --- 1. 최상위 직업 공통 기준 (궁수·도적 계통 전용) ---
const TOP_RANK := 3                      # JobRank.TOP
const DEFAULT_PROMOTE_REQ_LEVEL := 50    # 상위(HIGH) 직업 Lv.50 이상에서 전직
const DEFAULT_NEXT_PROMOTE_LEVEL := 70   # 최상위 이후 초월/다음 단계 기준
const DEFAULT_EXTRACT_MIN_LEVEL := 50    # 직업의 정수 추출 가능 레벨 (Lv.50 통일)

# --- 2. 궁수·도적 계통 최상위 직업 마스터 데이터 (JobTOP2.gd 전용) ---
const TOP_JOBS := {
	# =========================================================================
	# [최상위 직업 - TOP] 궁수 파생 (상위 Lv.50 전직 / 정수 추출 Lv.50 / 성장합 +15)
	# =========================================================================
	"beast_king": {
		"id": "beast_king",
		"name": "야수왕",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "대자연의 맹수들과 교감하며 야성의 감각으로 표적을 절대 놓치지 않는 사냥의 왕입니다.",
		"stat_growth": {"str": 5, "dex": 7, "con": 3},
		"equip_passive": {
			"weapon_categories": ["bow", "longbow", "crossbow"],
			"weapon_atk_rate": 0.55,
			"def_rate": 0.15,
			"desc": "활, 석궁 카테고리 무기 장착 시 무기 공격력 55%, 방어력 15% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "beast_tracker", "required_level": 50, "desc": "야수추적자 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_beast_king", "start_level": 1, "desc": "직업의 정수(야수왕) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_beast_king", "item_name": "직업의 정수(야수왕)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["beast_tracker"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"deadeye": {
		"id": "deadeye",
		"name": "명사수",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "바람의 흐름조차 읽어내어 시야 끝의 급소를 단 한 발의 화살로 꿰뚫는 극한의 저격수입니다.",
		"stat_growth": {"str": 4, "dex": 11},
		"equip_passive": {
			"weapon_categories": ["bow", "longbow"],
			"weapon_atk_rate": 0.65,
			"crit_rate": 0.15,
			"desc": "활 카테고리 무기 장착 시 무기 공격력 65%, 치명타 확률 15% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "marksman", "required_level": 50, "desc": "명궁수 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_deadeye", "start_level": 1, "desc": "직업의 정수(명사수) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_deadeye", "item_name": "직업의 정수(명사수)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["marksman"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"siege_lord": {
		"id": "siege_lord",
		"name": "공성포수",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "성벽마저 부수는 중형 석궁과 폭발 화살로 전선을 붕괴시키는 공성 병기의 대가입니다.",
		"stat_growth": {"str": 7, "dex": 6, "con": 2},
		"equip_passive": {
			"weapon_categories": ["crossbow"],
			"weapon_atk_rate": 0.65,
			"crit_rate": 0.10,
			"desc": "석궁 카테고리 무기 장착 시 무기 공격력 65%, 치명타 확률 10% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "siege_archer", "required_level": 50, "desc": "공성궁수 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_siege_lord", "start_level": 1, "desc": "직업의 정수(공성포수) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_siege_lord", "item_name": "직업의 정수(공성포수)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["siege_archer"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"divine_archer": {
		"id": "divine_archer",
		"name": "신궁",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "활과 석궁의 모든 비기를 통달하여 신의 영역에 도달한 궁술의 정점입니다.",
		"stat_growth": {"str": 5, "dex": 8, "wis": 2},
		"equip_passive": {
			"weapon_categories": ["bow", "longbow", "crossbow"],
			"weapon_atk_rate": 0.55,
			"crit_rate": 0.15,
			"desc": "모든 활, 석궁 카테고리 무기 장착 시 무기 공격력 55%, 치명타 확률 15% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "beast_tracker", "required_level": 50, "desc": "야수추적자 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "marksman", "required_level": 50, "desc": "명궁수 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "siege_archer", "required_level": 50, "desc": "공성궁수 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_divine_archer", "start_level": 1, "desc": "직업의 정수(신궁) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_divine_archer", "item_name": "직업의 정수(신궁)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["beast_tracker", "marksman", "siege_archer"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},
	# =========================================================================
	# [최상위 직업 - TOP] 도적·시프 파생 (상위 Lv.50 전직 / 정수 추출 Lv.50 / 성장합 +15)
	# =========================================================================
	"phantom_assassin": {
		"id": "phantom_assassin",
		"name": "환영암살자",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "기척을 완전히 지운 채 적의 그림자 속에서 치명적인 일격을 가하는 전설의 암살자입니다.",
		"stat_growth": {"str": 4, "dex": 11},
		"equip_passive": {
			"weapon_categories": ["dagger", "claw", "bow", "longbow"],
			"weapon_atk_rate": 0.65,
			"crit_rate": 0.15,
			"desc": "대거, 클로, 활 카테고리 무기 장착 시 무기 공격력 65%, 치명타 확률 15% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "assassin", "required_level": 50, "desc": "암살자 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_phantom_assassin", "start_level": 1, "desc": "직업의 정수(환영암살자) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_phantom_assassin", "item_name": "직업의 정수(환영암살자)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["assassin"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"shadow_kage": {
		"id": "shadow_kage",
		"name": "영주",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "비전 인술과 초인적인 체술을 극한으로 승화시켜 어둠의 일족을 통솔하는 그림자 수장입니다.",
		"stat_growth": {"dex": 9, "wis": 6},
		"equip_passive": {
			"weapon_categories": ["dagger", "claw"],
			"weapon_atk_rate": 0.60,
			"def_rate": 0.15,
			"desc": "대거, 클로 카테고리 무기 장착 시 무기 공격력 60%, 방어력 15% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "ninja", "required_level": 50, "desc": "닌자 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_shadow_kage", "start_level": 1, "desc": "직업의 정수(영주) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_shadow_kage", "item_name": "직업의 정수(영주)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["ninja"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"shadow_lord": {
		"id": "shadow_lord",
		"name": "그림자군주",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "암살술과 인술, 은밀 기동의 모든 비의를 통합하여 밤의 세계를 지배하는 정점입니다.",
		"stat_growth": {"str": 3, "dex": 8, "wis": 4},
		"equip_passive": {
			"weapon_categories": ["dagger", "claw", "short_sword", "bow", "longbow"],
			"weapon_atk_rate": 0.55,
			"crit_rate": 0.15,
			"desc": "단검, 클로, 소검, 활 카테고리 무기 장착 시 무기 공격력 55%, 치명타 확률 15% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "assassin", "required_level": 50, "desc": "암살자 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "ninja", "required_level": 50, "desc": "닌자 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_shadow_lord", "start_level": 1, "desc": "직업의 정수(그림자군주) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_shadow_lord", "item_name": "직업의 정수(그림자군주)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["assassin", "ninja"],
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
