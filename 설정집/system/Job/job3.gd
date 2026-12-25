class_name Job3Data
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

# --- 2. 견습마법사 기반 직업 마스터 데이터 (job3.gd 전용) ---
const JOBS := {
	# =========================================================================
	# [기초 직업 - LOW] 견습마법사 (스탯 합계: 2)
	# =========================================================================
	"apprentice_mage": {
		"id": "apprentice_mage",
		"name": "견습마법사",
		"rank": JobRank.LOW,
		"is_recruitable": true,
		"description": "마나의 흐름을 익히고 기초 원소 마법을 다루는 마법사의 입문 직업입니다.",
		"stat_growth": {"int": 2},
		"equip_passive": {},
		"promote_min_level": 10,
		"extract_min_level": 10,
		"unlock_routes": [
			{"type": "npc_quest", "npc_id": "", "quest_id": "", "desc": "마법사 담당 NPC의 입문 퀘스트 완료"},
			{"type": "use_essence", "item_id": "job_essence_apprentice_mage", "start_level": 1, "desc": "직업의 정수(견습마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_apprentice_mage", "item_name": "직업의 정수(견습마법사)"},
			"promote_targets": ["novice_mage", "warlock"]
		},
		"promote_requirements": {"prev_job_ids": [], "required_job_level": 0, "required_skill_mastery": [], "required_items": []}
	},

	# =========================================================================
	# [중위 직업 - MID] 견습마법사 파생 (스탯 합계: 4)
	# =========================================================================
	"novice_mage": {
		"id": "novice_mage",
		"name": "초보마법사",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "정통 원소 마법의 기초를 다지며 지팡이와 완드를 능숙히 다루는 마법사입니다.",
		"stat_growth": {"int": 3, "wis": 1},
		"equip_passive": {"weapon_categories": ["staff", "wand"], "magic_atk_rate": 0.10, "desc": "지팡이, 완드 카테고리 무기 장착 시 마법 공격력 10% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "apprentice_mage", "required_level": 10, "desc": "견습마법사 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_novice_mage", "start_level": 1, "desc": "직업의 정수(초보마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_novice_mage", "item_name": "직업의 정수(초보마법사)"},
			"promote_targets": ["fire_mage", "ice_mage", "lightning_mage", "earth_mage", "wind_mage", "light_mage"]
		},
		"promote_requirements": {"prev_job_ids": ["apprentice_mage"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},

	"warlock": {
		"id": "warlock",
		"name": "흑마법사",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "금기된 심연의 마력과 저주를 탐구하여 파괴적인 흑마법을 구사합니다.",
		"stat_growth": {"con": 1, "int": 3},
		"equip_passive": {"weapon_categories": ["staff", "wand", "grimoire"], "magic_atk_rate": 0.15, "desc": "지팡이, 완드, 마도서 장착 시 마법 공격력 15% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "apprentice_mage", "required_level": 10, "desc": "견습마법사 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_warlock", "start_level": 1, "desc": "직업의 정수(흑마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_warlock", "item_name": "직업의 정수(흑마법사)"},
			"promote_targets": ["dark_mage"]
		},
		"promote_requirements": {"prev_job_ids": ["apprentice_mage"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},
	# =========================================================================
	# [상위 직업 - HIGH] 속성마법사 계열 (스탯 합계: 9)
	# =========================================================================
	"fire_mage": {
		"id": "fire_mage",
		"name": "화염마법사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "작열하는 불꽃의 마법을 극한까지 연마하여 모든 것을 불태우는 속성마법사입니다.",
		"stat_growth": {"int": 6, "wis": 3},
		"equip_passive": {"weapon_categories": ["staff", "wand"], "magic_atk_rate": 0.45, "fire_dmg_rate": 0.20, "desc": "지팡이, 완드 장착 시 마법 공격력 45%, 화염 속성 위력 20% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "novice_mage", "required_level": 30, "desc": "초보마법사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_fire_mage", "start_level": 1, "desc": "직업의 정수(화염마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_fire_mage", "item_name": "직업의 정수(화염마법사)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["novice_mage"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"ice_mage": {
		"id": "ice_mage",
		"name": "빙결마법사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "혹한의 냉기를 다루어 적을 얼려버리고 전장을 제어하는 속성마법사입니다.",
		"stat_growth": {"int": 5, "wis": 4},
		"equip_passive": {"weapon_categories": ["staff", "wand"], "magic_atk_rate": 0.40, "ice_dmg_rate": 0.20, "desc": "지팡이, 완드 장착 시 마법 공격력 40%, 빙결 속성 위력 20% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "novice_mage", "required_level": 30, "desc": "초보마법사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_ice_mage", "start_level": 1, "desc": "직업의 정수(빙결마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_ice_mage", "item_name": "직업의 정수(빙결마법사)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["novice_mage"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"lightning_mage": {
		"id": "lightning_mage",
		"name": "번개마법사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "뇌전의 섬광을 불러내어 순식간에 적진을 관통하는 속성마법사입니다.",
		"stat_growth": {"dex": 2, "int": 6, "wis": 1},
		"equip_passive": {"weapon_categories": ["staff", "wand"], "magic_atk_rate": 0.45, "lightning_dmg_rate": 0.20, "desc": "지팡이, 완드 장착 시 마법 공격력 45%, 번개 속성 위력 20% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "novice_mage", "required_level": 30, "desc": "초보마법사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_lightning_mage", "start_level": 1, "desc": "직업의 정수(번개마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_lightning_mage", "item_name": "직업의 정수(번개마법사)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["novice_mage"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"earth_mage": {
		"id": "earth_mage",
		"name": "대지마법사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "대지의 견고한 힘과 암석 마법으로 공수 양면을 지배하는 속성마법사입니다.",
		"stat_growth": {"con": 3, "int": 4, "wis": 2},
		"equip_passive": {"weapon_categories": ["staff", "wand"], "magic_atk_rate": 0.35, "def_rate": 0.15, "earth_dmg_rate": 0.20, "desc": "지팡이, 완드 장착 시 마법 공격력 35%, 방어력 15%, 대지 위력 20% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "novice_mage", "required_level": 30, "desc": "초보마법사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_earth_mage", "start_level": 1, "desc": "직업의 정수(대지마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_earth_mage", "item_name": "직업의 정수(대지마법사)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["novice_mage"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"wind_mage": {
		"id": "wind_mage",
		"name": "바람마법사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "폭풍과 칼바람을 자유자재로 조종하여 전장을 휩쓰는 속성마법사입니다.",
		"stat_growth": {"dex": 2, "int": 5, "wis": 2},
		"equip_passive": {"weapon_categories": ["staff", "wand"], "magic_atk_rate": 0.40, "wind_dmg_rate": 0.20, "desc": "지팡이, 완드 장착 시 마법 공격력 40%, 바람 속성 위력 20% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "novice_mage", "required_level": 30, "desc": "초보마법사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_wind_mage", "start_level": 1, "desc": "직업의 정수(바람마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_wind_mage", "item_name": "직업의 정수(바람마법사)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["novice_mage"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"light_mage": {
		"id": "light_mage",
		"name": "빛마법사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "찬란한 성광의 마력으로 어둠을 정화하고 적을 심판하는 속성마법사입니다.",
		"stat_growth": {"int": 4, "wis": 5},
		"equip_passive": {"weapon_categories": ["staff", "wand"], "magic_atk_rate": 0.40, "light_dmg_rate": 0.20, "desc": "지팡이, 완드 장착 시 마법 공격력 40%, 빛 속성 위력 20% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "novice_mage", "required_level": 30, "desc": "초보마법사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_light_mage", "start_level": 1, "desc": "직업의 정수(빛마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_light_mage", "item_name": "직업의 정수(빛마법사)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["novice_mage"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"dark_mage": {
		"id": "dark_mage",
		"name": "어둠마법사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "흑마법의 심연에 도달하여 파괴적인 암흑 원소를 지배하는 속성마법사입니다.",
		"stat_growth": {"con": 2, "int": 6, "wis": 1},
		"equip_passive": {"weapon_categories": ["staff", "wand", "grimoire"], "magic_atk_rate": 0.45, "dark_dmg_rate": 0.20, "desc": "지팡이, 완드, 마도서 장착 시 마법 공격력 45%, 어둠 속성 위력 20% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "warlock", "required_level": 30, "desc": "흑마법사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_dark_mage", "start_level": 1, "desc": "직업의 정수(어둠마법사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_dark_mage", "item_name": "직업의 정수(어둠마법사)"}, "promote_targets": []},
		"promote_requirements": {"prev_job_ids": ["warlock"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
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
