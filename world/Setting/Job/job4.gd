class_name Job4Data
extends RefCounted

# --- 1. 직업 등급 상수 (사제 계통 전용) ---
enum JobRank {
	LOW = 0,     # 하위 (견습사제)
	MID = 1,     # 중위 (클레릭, 수도승)
	HIGH = 2     # 상위 (사제, 비숍, 퇴마사, 오라클)
}

const EXTRACT_LEVEL_BY_RANK := {
	JobRank.LOW: 10,
	JobRank.MID: 30,
	JobRank.HIGH: 50
}

# --- 2. 사제 계통 마스터 데이터 (Job4.gd 전용) ---
const JOBS := {
	# =========================================================================
	# [하위 직업 - LOW] 성장합 2 / 전직 Lv.10 / 정수 추출 Lv.10
	# =========================================================================
	"apprentice_priest": {
		"id": "apprentice_priest",
		"name": "견습사제",
		"rank": JobRank.LOW,
		"is_recruitable": true,
		"description": "신앙의 첫걸음을 내디딘 입문 성직자로, 기초적인 치유와 축복 기도를 다룹니다.",
		"stat_growth": {"wis": 2},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "mace", "grimoire"],
			"magic_atk_rate": 0.15,
			"desc": "스태프, 완드, 둔기, 성서 카테고리 무기 장착 시 마법 공격력 15% 증가"
		},
		"promote_min_level": 10,
		"extract_min_level": 10,
		"unlock_routes": [
			{"type": "default", "desc": "초기 선택 및 고용 가능"},
			{"type": "use_essence", "item_id": "job_essence_apprentice_priest", "start_level": 1, "desc": "직업의 정수(견습사제) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_apprentice_priest", "item_name": "직업의 정수(견습사제)"},
			"promote_targets": ["cleric", "monk"]
		},
		"promote_requirements": {
			"prev_job_ids": [],
			"required_job_level": 1,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	# =========================================================================
	# [중위 직업 - MID] 성장합 4 / 전직 Lv.30 / 정수 추출 Lv.30
	# =========================================================================
	"cleric": {
		"id": "cleric",
		"name": "클레릭",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "정식 서품을 받은 성직자로, 아군의 상처를 치유하고 신성한 가호를 부여합니다.",
		"stat_growth": {"con": 1, "int": 1, "wis": 2},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "grimoire"],
			"magic_atk_rate": 0.25,
			"def_rate": 0.10,
			"desc": "스태프, 완드, 성서 카테고리 무기 장착 시 마법 공격력 25%, 방어력 10% 증가"
		},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "apprentice_priest", "required_level": 10, "desc": "견습사제 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_cleric", "start_level": 1, "desc": "직업의 정수(클레릭) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_cleric", "item_name": "직업의 정수(클레릭)"},
			"promote_targets": ["priest", "bishop", "exorcist", "oracle"]
		},
		"promote_requirements": {
			"prev_job_ids": ["apprentice_priest"],
			"required_job_level": 10,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"monk": {
		"id": "monk",
		"name": "수도승",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "고행과 단련으로 신체를 벼려 둔기와 신성력으로 악을 심판하는 전투 성직자입니다.",
		"stat_growth": {"str": 1, "con": 1, "wis": 2},
		"equip_passive": {
			"weapon_categories": ["mace", "blunt", "staff"],
			"weapon_atk_rate": 0.20,
			"magic_atk_rate": 0.20,
			"def_rate": 0.10,
			"desc": "둔기, 스태프 카테고리 무기 장착 시 물리·마법 공격력 20%, 방어력 10% 증가"
		},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "apprentice_priest", "required_level": 10, "desc": "견습사제 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_monk", "start_level": 1, "desc": "직업의 정수(수도승) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_monk", "item_name": "직업의 정수(수도승)"},
			"promote_targets": ["exorcist", "oracle"]
		},
		"promote_requirements": {
			"prev_job_ids": ["apprentice_priest"],
			"required_job_level": 10,
			"required_skill_mastery": [],
			"required_items": []
		}
	},
	
	# =========================================================================
	# [상위 직업 - HIGH] 성장합 9 / 최상위 전직 Lv.50 / 정수 추출 Lv.50
	# =========================================================================
	"priest": {
		"id": "priest",
		"name": "사제",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "깊은 신앙심으로 기적에 가까운 치유와 소생의 권능을 행하는 고위 성직자입니다.",
		"stat_growth": {"con": 2, "int": 2, "wis": 5},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "grimoire"],
			"magic_atk_rate": 0.40,
			"def_rate": 0.15,
			"desc": "스태프, 완드, 성서 카테고리 무기 장착 시 마법 공격력 40%, 방어력 15% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "cleric", "required_level": 30, "desc": "클레릭 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_priest", "start_level": 1, "desc": "직업의 정수(사제) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_priest", "item_name": "직업의 정수(사제)"},
			"promote_targets": ["high_priest", "pontiff"]
		},
		"promote_requirements": {
			"prev_job_ids": ["cleric"],
			"required_job_level": 30,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"bishop": {
		"id": "bishop",
		"name": "비숍",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "광휘의 신성 마법으로 광범위한 아군을 보호하고 어둠의 세력을 정화하는 주교입니다.",
		"stat_growth": {"con": 2, "int": 3, "wis": 4},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "orb", "grimoire"],
			"magic_atk_rate": 0.45,
			"def_rate": 0.15,
			"desc": "스태프, 완드, 오브, 성서 카테고리 무기 장착 시 마법 공격력 45%, 방어력 15% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "cleric", "required_level": 30, "desc": "클레릭 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_bishop", "start_level": 1, "desc": "직업의 정수(비숍) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_bishop", "item_name": "직업의 정수(비숍)"},
			"promote_targets": ["high_priest", "pontiff"]
		},
		"promote_requirements": {
			"prev_job_ids": ["cleric"],
			"required_job_level": 30,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"exorcist": {
		"id": "exorcist",
		"name": "퇴마사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "성스러운 법구와 퇴마술로 사악한 존재를 결박하고 소멸시키는 이단 심판자입니다.",
		"stat_growth": {"str": 2, "con": 2, "int": 2, "wis": 3},
		"equip_passive": {
			"weapon_categories": ["mace", "blunt", "staff", "grimoire"],
			"weapon_atk_rate": 0.35,
			"magic_atk_rate": 0.40,
			"crit_rate": 0.10,
			"desc": "둔기, 스태프, 성서 장착 시 물리 공격력 35%, 마법 공격력 40%, 치명타 확률 10% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "cleric", "required_level": 30, "desc": "클레릭 Lv.30 이상에서 전직"},
			{"type": "promote", "prev_job_id": "monk", "required_level": 30, "desc": "수도승 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_exorcist", "start_level": 1, "desc": "직업의 정수(퇴마사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_exorcist", "item_name": "직업의 정수(퇴마사)"},
			"promote_targets": ["pontiff"]
		},
		"promote_requirements": {
			"prev_job_ids": ["cleric", "monk"],
			"required_job_level": 30,
			"required_skill_mastery": [],
			"required_items": []
		}
	},

	"oracle": {
		"id": "oracle",
		"name": "오라클",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "신의 계시를 받아 미래의 재앙을 예지하고 절대적인 성역 결계를 펼치는 신탁자입니다.",
		"stat_growth": {"dex": 1, "con": 2, "int": 2, "wis": 4},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "orb", "grimoire"],
			"magic_atk_rate": 0.35,
			"def_rate": 0.25,
			"desc": "스태프, 완드, 오브, 성서 장착 시 마법 공격력 35%, 방어력 25% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "cleric", "required_level": 30, "desc": "클레릭 Lv.30 이상에서 전직"},
			{"type": "promote", "prev_job_id": "monk", "required_level": 30, "desc": "수도승 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_oracle", "start_level": 1, "desc": "직업의 정수(오라클) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_oracle", "item_name": "직업의 정수(오라클)"},
			"promote_targets": ["high_priest", "pontiff"]
		},
		"promote_requirements": {
			"prev_job_ids": ["cleric", "monk"],
			"required_job_level": 30,
			"required_skill_mastery": [],
			"required_items": []
		}
	}
}

# --- 3. 조회 및 연동 헬퍼 함수 ---
static func get_job(job_id: String) -> Dictionary:
	return JOBS.get(job_id, {})

static func has_job(job_id: String) -> bool:
	return JOBS.has(job_id)

static func get_all_jobs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in JOBS:
		result.append(JOBS[key])
	return result

static func get_recruitable_jobs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in JOBS:
		if JOBS[key].get("is_recruitable", false):
			result.append(JOBS[key])
	return result

static func get_jobs_by_rank(target_rank: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in JOBS:
		if JOBS[key].get("rank", -1) == target_rank:
			result.append(JOBS[key])
	return result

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
	var rank: int = job.get("rank", JobRank.LOW)
	return job.get("extract_min_level", EXTRACT_LEVEL_BY_RANK.get(rank, 10))

static func get_promote_requirements(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	return job.get("promote_requirements", {}).duplicate(true)

static func get_extract_item_info(job_id: String) -> Dictionary:
	var job: Dictionary = get_job(job_id)
	var actions: Dictionary = job.get("max_level_actions", {})
	return actions.get("extract_item", {}).duplicate()

static func get_job_by_essence_item(item_id: String) -> Dictionary:
	for key in JOBS:
		var routes: Array = JOBS[key].get("unlock_routes", [])
		for route in routes:
			if route.get("type", "") == "use_essence" and route.get("item_id", "") == item_id:
				return JOBS[key]
	return {}
