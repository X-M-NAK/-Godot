class_name Job2Data
extends RefCounted

# --- 1. 직업 등급 상수 및 최대 레벨 ---
enum JobRank {
	LOW = 0,     # 하위/기초 등급 (전직 Lv.10 / 정수 추출 Lv.10 / 스탯 합계 2)
	MID = 1,     # 중위 등급      (전직 Lv.30 / 정수 추출 Lv.30 / 스탯 합계 4)
	HIGH = 2,    # 상위 등급      (전직 Lv.50 / 정수 추출 Lv.50 / 스탯 합계 9)
	TOP = 3,     # 최상위 등급    (JobTOP.gd 별도 관리 / 정수 추출 Lv.50)
	SPECIAL = 4  # 특수/융합 등급 (JobPlus1.gd 별도 관리 / 정수 추출 Lv.50)
}

const MAX_JOB_LEVEL := 99

const DEFAULT_EXTRACT_MIN_LEVEL := {
	JobRank.LOW: 10,
	JobRank.MID: 30,
	JobRank.HIGH: 50,
	JobRank.TOP: 50,
	JobRank.SPECIAL: 50
}

const RANK_NAMES := {
	JobRank.LOW: "하위",
	JobRank.MID: "중위",
	JobRank.HIGH: "상위",
	JobRank.TOP: "최상위",
	JobRank.SPECIAL: "특수"
}

# --- 2. 궁수 기반 직업 마스터 데이터 (job2.gd 전용) ---
const JOBS := {
	# =========================================================================
	# [기초 직업 - LOW] 궁수 (스탯 합계: 2)
	# =========================================================================
	"archer": {
		"id": "archer",
		"name": "궁수",
		"rank": JobRank.LOW,
		"is_recruitable": true,
		"description": "활시위를 당길 근력과 정확한 조준을 위한 민첩을 겸비한 기본 직업입니다.",
		"stat_growth": {"str": 1, "dex": 1},
		"equip_passive": {},
		"promote_min_level": 10,
		"extract_min_level": 10,
		"unlock_routes": [
			{"type": "npc_quest", "npc_id": "", "quest_id": "", "desc": "궁수 담당 NPC의 입문 퀘스트 완료"},
			{"type": "use_essence", "item_id": "job_essence_archer", "start_level": 1, "desc": "직업의 정수(궁수) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_archer", "item_name": "직업의 정수(궁수)"},
			"promote_targets": ["hunter", "sniper", "crossbowman", "rogue", "thief"]
		},
		"promote_requirements": {"prev_job_ids": [], "required_job_level": 0, "required_skill_mastery": [], "required_items": []}
	},

	# =========================================================================
	# [중위 직업 - MID] 궁수 파생 (스탯 합계: 4)
	# =========================================================================
	"hunter": {
		"id": "hunter",
		"name": "사냥꾼",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "빠른 기동력과 연속 사격으로 사냥감을 추적하는 궁수입니다.",
		"stat_growth": {"str": 1, "dex": 3},
		"equip_passive": {"weapon_categories": ["bow"], "weapon_atk_rate": 0.10, "desc": "활 카테고리 무기 장착 시 무기 공격력 10% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "archer", "required_level": 10, "desc": "궁수 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_hunter", "start_level": 1, "desc": "직업의 정수(사냥꾼) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_hunter", "item_name": "직업의 정수(사냥꾼)"}, "promote_targets": ["beast_tracker", "assassin"]},
		"promote_requirements": {"prev_job_ids": ["archer"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},

	"sniper": {
		"id": "sniper",
		"name": "저격수",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "먼 거리에서 적의 약점을 정확히 꿰뚫는 정밀 사격 전문가입니다.",
		"stat_growth": {"dex": 4},
		"equip_passive": {"weapon_categories": ["bow", "longbow"], "weapon_atk_rate": 0.15, "desc": "활 카테고리 무기 장착 시 무기 공격력 15% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "archer", "required_level": 10, "desc": "궁수 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_sniper", "start_level": 1, "desc": "직업의 정수(저격수) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_sniper", "item_name": "직업의 정수(저격수)"}, "promote_targets": ["marksman", "assassin"]},
		"promote_requirements": {"prev_job_ids": ["archer"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},

	"crossbowman": {
		"id": "crossbowman",
		"name": "석궁수",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "강력한 장력의 석궁으로 적의 갑옷을 관통하는 사수입니다.",
		"stat_growth": {"str": 3, "con": 1},
		"equip_passive": {"weapon_categories": ["crossbow"], "weapon_atk_rate": 0.15, "desc": "석궁 카테고리 무기 장착 시 무기 공격력 15% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "archer", "required_level": 10, "desc": "궁수 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_crossbowman", "start_level": 1, "desc": "직업의 정수(석궁수) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_crossbowman", "item_name": "직업의 정수(석궁수)"}, "promote_targets": ["siege_archer"]},
		"promote_requirements": {"prev_job_ids": ["archer"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},

	"rogue": {
		"id": "rogue",
		"name": "도적",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "단검과 클로를 다루며 기민한 움직임으로 급소를 노립니다.",
		"stat_growth": {"str": 1, "dex": 3},
		"equip_passive": {"weapon_categories": ["dagger", "claw"], "weapon_atk_rate": 0.10, "desc": "대거, 클로 카테고리 무기 장착 시 무기 공격력 10% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "warrior", "required_level": 10, "desc": "전사 Lv.10 이상에서 전직"},
			{"type": "promote", "prev_job_id": "archer", "required_level": 10, "desc": "궁수 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_rogue", "start_level": 1, "desc": "직업의 정수(도적) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_rogue", "item_name": "직업의 정수(도적)"}, "promote_targets": ["assassin", "ninja"]},
		"promote_requirements": {"prev_job_ids": ["warrior", "archer"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},

	"thief": {
		"id": "thief",
		"name": "시프",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "은밀한 기동력과 날렵한 손놀림으로 전장을 교란하는 시프입니다.",
		"stat_growth": {"dex": 4},
		"equip_passive": {"weapon_categories": ["dagger", "short_sword"], "weapon_atk_rate": 0.10, "crit_rate": 0.05, "desc": "단검, 소검 장착 시 무기 공격력 10%, 치명타 확률 5% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "warrior", "required_level": 10, "desc": "전사 Lv.10 이상에서 전직"},
			{"type": "promote", "prev_job_id": "archer", "required_level": 10, "desc": "궁수 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_thief", "start_level": 1, "desc": "직업의 정수(시프) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_thief", "item_name": "직업의 정수(시프)"}, "promote_targets": ["assassin", "ninja"]},
		"promote_requirements": {"prev_job_ids": ["warrior", "archer"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},
	# =========================================================================
	# [상위 직업 - HIGH] 궁수 파생 (스탯 합계: 9)
	# =========================================================================
	"beast_tracker": {
		"id": "beast_tracker",
		"name": "야수추적자",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "사냥의 극의에 달해 쉴 새 없는 연사와 기동 사격으로 적을 몰아붙입니다.",
		"stat_growth": {"str": 4, "dex": 5},
		"equip_passive": {"weapon_categories": ["bow"], "weapon_atk_rate": 0.35, "def_rate": 0.15, "desc": "활 카테고리 무기 장착 시 무기 공격력 35%, 방어력 15% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "hunter", "required_level": 30, "desc": "사냥꾼 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_beast_tracker", "start_level": 1, "desc": "직업의 정수(야수추적자) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_beast_tracker", "item_name": "직업의 정수(야수추적자)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["hunter"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"marksman": {
		"id": "marksman",
		"name": "명사수",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "백발백중의 신궁으로 화살 한 발에 치명적인 위력을 담아냅니다.",
		"stat_growth": {"str": 2, "dex": 7},
		"equip_passive": {"weapon_categories": ["bow", "longbow"], "weapon_atk_rate": 0.50, "desc": "활 카테고리 무기 장착 시 무기 공격력 50% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "sniper", "required_level": 30, "desc": "저격수 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_marksman", "start_level": 1, "desc": "직업의 정수(명사수) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_marksman", "item_name": "직업의 정수(명사수)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["sniper"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"siege_archer": {
		"id": "siege_archer",
		"name": "중장궁병",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "중갑과 대형 석궁을 갖추고 전열을 무너뜨리는 중화력 사수입니다.",
		"stat_growth": {"str": 5, "con": 4},
		"equip_passive": {"weapon_categories": ["crossbow"], "weapon_atk_rate": 0.40, "def_rate": 0.15, "desc": "석궁 카테고리 무기 장착 시 무기 공격력 40%, 방어력 15% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "crossbowman", "required_level": 30, "desc": "석궁수 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_siege_archer", "start_level": 1, "desc": "직업의 정수(중장궁병) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_siege_archer", "item_name": "직업의 정수(중장궁병)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["crossbowman"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"assassin": {
		"id": "assassin",
		"name": "암살자",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "어둠 속에서 단검, 클로, 활로 단 한 번의 치명타로 적을 쓰러뜨리는 암살 전문가입니다.",
		"stat_growth": {"str": 2, "dex": 7},
		"equip_passive": {"weapon_categories": ["dagger", "claw", "bow", "longbow"], "weapon_atk_rate": 0.50, "desc": "대거, 클로, 활 카테고리 무기 장착 시 무기 공격력 50% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "rogue", "required_level": 30, "desc": "도적 Lv.30 이상에서 전직"},
			{"type": "promote", "prev_job_id": "thief", "required_level": 30, "desc": "시프 Lv.30 이상에서 전직"},
			{"type": "promote", "prev_job_id": "hunter", "required_level": 30, "desc": "사냥꾼 Lv.30 이상에서 전직"},
			{"type": "promote", "prev_job_id": "sniper", "required_level": 30, "desc": "저격수 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_assassin", "start_level": 1, "desc": "직업의 정수(암살자) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_assassin", "item_name": "직업의 정수(암살자)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["rogue", "thief", "hunter", "sniper"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"ninja": {
		"id": "ninja",
		"name": "닌자",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "체술과 인술을 겸비하여 단검과 클로를 자유자재로 다루는 그림자 전사입니다.",
		"stat_growth": {"dex": 5, "wis": 4},
		"equip_passive": {"weapon_categories": ["dagger", "claw"], "weapon_atk_rate": 0.40, "def_rate": 0.10, "desc": "대거, 클로 카테고리 무기 장착 시 무기 공격력 40%, 방어력 10% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "rogue", "required_level": 30, "desc": "도적 Lv.30 이상에서 전직"},
			{"type": "promote", "prev_job_id": "thief", "required_level": 30, "desc": "시프 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_ninja", "start_level": 1, "desc": "직업의 정수(닌자) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_ninja", "item_name": "직업의 정수(닌자)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["rogue", "thief"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	}
}

# --- 3. 조회 및 연동 헬퍼 함수 ---
static func get_job(job_id: String) -> Dictionary:
	return JOBS.get(job_id, {})

static func has_job(job_id: String) -> bool:
	return JOBS.has(job_id)

static func get_stat_growth(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	return job.get("stat_growth", {}).duplicate()

static func get_equip_passive(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	return job.get("equip_passive", {}).duplicate(true)

static func get_promote_min_level(job_id: String) -> int:
	var job: Dictionary = get_job(job_id)
	return job.get("promote_min_level", 10)

static func get_extract_min_level(job_id: String) -> int:
	var job: Dictionary = get_job(job_id)
	var custom_lv: int = job.get("extract_min_level", 0)
	if custom_lv > 0:
		return custom_lv
	var r: int = job.get("rank", JobRank.LOW)
	return DEFAULT_EXTRACT_MIN_LEVEL.get(r, 10)

static func get_promote_requirements(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	return job.get("promote_requirements", {}).duplicate(true)

static func get_extract_item_info(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	var actions: Dictionary = job.get("max_level_actions", {})
	return actions.get("extract_item", {}).duplicate()

static func get_promote_targets(job_id: String) -> Array:
	var job: Dictionary = get_job(job_id)
	var actions: Dictionary = job.get("max_level_actions", {})
	return actions.get("promote_targets", []).duplicate()

static func get_job_by_essence_item(item_id: String) -> Dictionary:
	for key in JOBS:
		var routes: Array = JOBS[key].get("unlock_routes", [])
		for route in routes:
			if route.get("type", "") == "use_essence" and route.get("item_id", "") == item_id:
				return JOBS[key]
	return {}

static func get_recruitable_jobs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in JOBS:
		if JOBS[key].get("is_recruitable", false):
			result.append(JOBS[key])
	return result

static func get_jobs_by_rank(target_rank: int = JobRank.LOW) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in JOBS:
		if JOBS[key].get("rank", -1) == target_rank:
			result.append(JOBS[key])
	return result
