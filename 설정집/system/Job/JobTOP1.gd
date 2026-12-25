class_name JobTOP1Data
extends RefCounted

# --- 1. 최상위 직업 공통 기준 (전사 계통 전용) ---
const TOP_RANK := 3                      # JobRank.TOP
const DEFAULT_PROMOTE_REQ_LEVEL := 50    # 상위(HIGH) 직업 Lv.50 이상에서 전직
const DEFAULT_NEXT_PROMOTE_LEVEL := 70   # 최상위 이후 초월/다음 단계 기준
const DEFAULT_EXTRACT_MIN_LEVEL := 50    # 직업의 정수 추출 가능 레벨 (Lv.50 통일)

# --- 2. 전사 계통 최상위 직업 마스터 데이터 (JobTOP1.gd 전용) ---
const TOP_JOBS := {
	# =========================================================================
	# [최상위 직업 - TOP] 전사 계통 (상위 Lv.50 전직 / 정수 추출 Lv.50 / 성장합 +15)
	# =========================================================================
	"sword_saint": {
		"id": "sword_saint",
		"name": "검성",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "검의 도를 극한까지 닦아 일격에 공간마저 베어 가르는 전설의 검객입니다.",
		"stat_growth": {"str": 8, "dex": 7},
		"equip_passive": {
			"weapon_categories": ["sword", "one_handed_sword", "two_handed_sword"],
			"weapon_atk_rate": 0.65,
			"crit_rate": 0.15,
			"desc": "검 카테고리 무기 장착 시 무기 공격력 65%, 치명타 확률 15% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "blade_master", "required_level": 50, "desc": "검호 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_sword_saint", "start_level": 1, "desc": "직업의 정수(검성) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_sword_saint", "item_name": "직업의 정수(검성)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["blade_master"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"dragon_knight": {
		"id": "dragon_knight",
		"name": "용기사",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "용의 가호와 완벽한 무장 운용으로 전장을 지배하는 최정예 기사입니다.",
		"stat_growth": {"str": 5, "dex": 3, "con": 4, "wis": 3},
		"equip_passive": {
			"require_weapon_and_shield": true,
			"weapon_atk_rate": 0.45,
			"def_rate": 0.30,
			"desc": "무기와 방패를 같이 장착할 경우 무기 공격력 45%, 방어력 30% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "knight", "required_level": 50, "desc": "기사 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_dragon_knight", "start_level": 1, "desc": "직업의 정수(용기사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_dragon_knight", "item_name": "직업의 정수(용기사)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["knight"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"warlord": {
		"id": "warlord",
		"name": "패왕",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "압도적인 힘으로 거병을 휘둘러 적진을 초토화하는 전장의 지배자입니다.",
		"stat_growth": {"str": 9, "con": 6},
		"equip_passive": {
			"weapon_categories": ["axe", "mace", "blunt"],
			"weapon_atk_rate": 0.60,
			"def_rate": 0.15,
			"desc": "도끼, 둔기 카테고리 무기 장착 시 무기 공격력 60%, 방어력 15% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "berserker", "required_level": 50, "desc": "광전사 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_warlord", "start_level": 1, "desc": "직업의 정수(패왕) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_warlord", "item_name": "직업의 정수(패왕)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["berserker"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"aegis_lord": {
		"id": "aegis_lord",
		"name": "수호군주",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "신화의 방패처럼 어떠한 공격도 튕겨내고 방패의 무게로 적을 분쇄하는 절대 방어자입니다.",
		"stat_growth": {"str": 3, "con": 8, "wis": 4},
		"equip_passive": {
			"require_shield": true,
			"shield_def_bonus_rate": 0.70,
			"shield_def_to_atk_rate": 1.2,
			"desc": "방패 카테고리 장비 장착 시 방패의 방어력 70% 증가 및 방패 방어력의 120%가 무기 공격력에 합산"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "guardian", "required_level": 50, "desc": "가디언 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_aegis_lord", "start_level": 1, "desc": "직업의 정수(수호군주) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_aegis_lord", "item_name": "직업의 정수(수호군주)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["guardian"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"martial_god": {
		"id": "martial_god",
		"name": "무신",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "육체 그 자체를 최강의 병기로 단련하여 무술의 정점에 선 권법의 신입니다.",
		"stat_growth": {"str": 6, "dex": 7, "con": 2},
		"equip_passive": {
			"weapon_categories": ["gauntlet"],
			"weapon_atk_rate": 0.60,
			"def_rate": 0.20,
			"desc": "건틀렛 카테고리 무기 장착 시 무기 공격력 60%, 방어력 20% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "martial_artist", "required_level": 50, "desc": "무도가 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "striker", "required_level": 50, "desc": "격투가 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_martial_god", "start_level": 1, "desc": "직업의 정수(무신) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_martial_god", "item_name": "직업의 정수(무신)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["martial_artist", "striker"],
			"required_job_level": 50,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"grand_warrior": {
		"id": "grand_warrior",
		"name": "대장군",
		"rank": TOP_RANK,
		"is_recruitable": false,
		"description": "모든 병기와 전술에 통달하여 전사 계열의 정점에 군림하는 총사령관입니다.",
		"stat_growth": {"str": 6, "dex": 3, "con": 4, "wis": 2},
		"equip_passive": {
			"weapon_categories": ["sword", "one_handed_sword", "two_handed_sword", "spear", "lance", "axe", "mace", "blunt", "gauntlet"],
			"weapon_atk_rate": 0.50,
			"def_rate": 0.25,
			"desc": "모든 근접 무기 장착 시 무기 공격력 50%, 방어력 25% 증가"
		},
		"promote_min_level": DEFAULT_NEXT_PROMOTE_LEVEL,
		"extract_min_level": DEFAULT_EXTRACT_MIN_LEVEL,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "knight", "required_level": 50, "desc": "기사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "blade_master", "required_level": 50, "desc": "검호 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "berserker", "required_level": 50, "desc": "광전사 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "guardian", "required_level": 50, "desc": "가디언 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "martial_artist", "required_level": 50, "desc": "무도가 Lv.50 이상에서 전직"},
			{"type": "promote", "prev_job_id": "striker", "required_level": 50, "desc": "격투가 Lv.50 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_grand_warrior", "start_level": 1, "desc": "직업의 정수(대장군) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_grand_warrior", "item_name": "직업의 정수(대장군)"},
			"promote_targets": []
		},
		"promote_requirements": {
			"prev_job_ids": ["knight", "blade_master", "berserker", "guardian", "martial_artist", "striker"],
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
