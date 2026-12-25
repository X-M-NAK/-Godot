class_name Job1Data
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

# --- 2. 전사 기반 직업 마스터 데이터 (job1.gd 전용) ---
const JOBS := {
	# =========================================================================
	# [기초 직업 - LOW] 전사 (스탯 합계: 2)
	# =========================================================================
	"warrior": {
		"id": "warrior",
		"name": "전사",
		"rank": JobRank.LOW,
		"is_recruitable": true,
		"description": "근접 전투의 기초를 다진 기본 직업입니다.",
		"stat_growth": {"str": 1, "con": 1},
		"equip_passive": {},
		"promote_min_level": 10,
		"extract_min_level": 10,
		"unlock_routes": [
			{"type": "npc_quest", "npc_id": "", "quest_id": "", "desc": "전사 담당 NPC의 입문 퀘스트 완료"},
			{"type": "use_essence", "item_id": "job_essence_warrior", "start_level": 1, "desc": "직업의 정수(전사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_warrior", "item_name": "직업의 정수(전사)"},
			"promote_targets": ["swordsman", "lancer", "rogue", "thief", "brawler", "heavy_warrior", "shield_bearer"]
		},
		"promote_requirements": {"prev_job_ids": [], "required_job_level": 0, "required_skill_mastery": [], "required_items": []}
	},

	# =========================================================================
	# [중위 직업 - MID] 전사 파생 (스탯 합계: 4)
	# =========================================================================
	"swordsman": {
		"id": "swordsman",
		"name": "검사",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "검술을 연마하여 검 무기 사용 시 위력이 증가합니다.",
		"stat_growth": {"str": 3, "con": 1},
		"equip_passive": {"weapon_categories": ["sword", "one_handed_sword", "two_handed_sword"], "weapon_atk_rate": 0.10, "desc": "검 카테고리 무기 장착 시 무기 공격력 10% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "warrior", "required_level": 10, "desc": "전사 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_swordsman", "start_level": 1, "desc": "직업의 정수(검사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_swordsman", "item_name": "직업의 정수(검사)"}, "promote_targets": ["knight", "blade_master"]},
		"promote_requirements": {"prev_job_ids": ["warrior"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},

	"lancer": {
		"id": "lancer",
		"name": "창술사",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "긴 리치의 창을 다루며 날카로운 찌르기를 구사합니다.",
		"stat_growth": {"str": 3, "dex": 1},
		"equip_passive": {"weapon_categories": ["spear", "lance"], "weapon_atk_rate": 0.10, "desc": "창 카테고리 무기 장착 시 무기 공격력 10% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "warrior", "required_level": 10, "desc": "전사 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_lancer", "start_level": 1, "desc": "직업의 정수(창술사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_lancer", "item_name": "직업의 정수(창술사)"}, "promote_targets": ["knight"]},
		"promote_requirements": {"prev_job_ids": ["warrior"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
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

	"brawler": {
		"id": "brawler",
		"name": "권사",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "단련된 육체와 건틀렛으로 적진을 돌파하는 격투 전사입니다.",
		"stat_growth": {"str": 3, "dex": 1},
		"equip_passive": {"weapon_categories": ["gauntlet"], "weapon_atk_rate": 0.10, "desc": "건틀렛 카테고리 무기 장착 시 무기 공격력 10% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "warrior", "required_level": 10, "desc": "전사 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_brawler", "start_level": 1, "desc": "직업의 정수(권사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_brawler", "item_name": "직업의 정수(권사)"}, "promote_targets": ["martial_artist", "striker"]},
		"promote_requirements": {"prev_job_ids": ["warrior"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},

	"heavy_warrior": {
		"id": "heavy_warrior",
		"name": "상급전사",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "묵직한 둔기와 도끼를 휘둘러 적의 방어를 부수는 전사입니다.",
		"stat_growth": {"str": 3, "con": 1},
		"equip_passive": {"weapon_categories": ["mace", "blunt", "axe"], "weapon_atk_rate": 0.10, "desc": "둔기, 도끼 카테고리 무기 장착 시 무기 공격력 10% 증가"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "warrior", "required_level": 10, "desc": "전사 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_heavy_warrior", "start_level": 1, "desc": "직업의 정수(상급전사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_heavy_warrior", "item_name": "직업의 정수(상급전사)"}, "promote_targets": ["berserker"]},
		"promote_requirements": {"prev_job_ids": ["warrior"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},

	"shield_bearer": {
		"id": "shield_bearer",
		"name": "방패병",
		"rank": JobRank.MID,
		"is_recruitable": false,
		"description": "견고한 방패로 아군을 지키며 방패의 무게를 공격력으로 전환합니다.",
		"stat_growth": {"str": 1, "con": 3},
		"equip_passive": {"require_shield": true, "shield_def_to_atk_rate": 1.0, "desc": "방패 카테고리 장비 장착 시 방패의 방어력이 무기 공격력에 합산"},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "warrior", "required_level": 10, "desc": "전사 Lv.10 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_shield_bearer", "start_level": 1, "desc": "직업의 정수(방패병) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_shield_bearer", "item_name": "직업의 정수(방패병)"}, "promote_targets": ["guardian"]},
		"promote_requirements": {"prev_job_ids": ["warrior"], "required_job_level": 10, "required_skill_mastery": [], "required_items": []}
	},
	# =========================================================================
	# [상위 직업 - HIGH] 전사 파생 (스탯 합계: 9)
	# =========================================================================
	"martial_artist": {
		"id": "martial_artist",
		"name": "무도가",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "공격과 방어의 조화를 이룬 권법의 달인입니다.",
		"stat_growth": {"str": 3, "dex": 4, "con": 2},
		"equip_passive": {"weapon_categories": ["gauntlet"], "weapon_atk_rate": 0.30, "def_rate": 0.20, "desc": "건틀렛 카테고리 무기 장착 시 무기 공격력 30%, 방어력 20% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "brawler", "required_level": 30, "desc": "권사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_martial_artist", "start_level": 1, "desc": "직업의 정수(무도가) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_martial_artist", "item_name": "직업의 정수(무도가)"}, "promote_targets": ["grand_warrior"]},
		"promote_requirements": {"prev_job_ids": ["brawler"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"striker": {
		"id": "striker",
		"name": "격투가",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "극한의 파괴력을 담은 일격에 모든 것을 거는 전투가입니다.",
		"stat_growth": {"str": 3, "dex": 6},
		"equip_passive": {"weapon_categories": ["gauntlet"], "weapon_atk_rate": 0.50, "desc": "건틀렛 카테고리 무기 장착 시 무기 공격력 50% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "brawler", "required_level": 30, "desc": "권사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_striker", "start_level": 1, "desc": "직업의 정수(격투가) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_striker", "item_name": "직업의 정수(격투가)"}, "promote_targets": ["grand_warrior"]},
		"promote_requirements": {"prev_job_ids": ["brawler"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"berserker": {
		"id": "berserker",
		"name": "광전사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "거대한 도끼와 둔기를 휘두르며 전장을 휩쓰는 광폭한 전사입니다.",
		"stat_growth": {"str": 5, "con": 4},
		"equip_passive": {"weapon_categories": ["axe", "mace", "blunt"], "weapon_atk_rate": 0.40, "def_rate": 0.10, "desc": "도끼, 둔기 카테고리 무기 장착 시 무기 공격력 40%, 방어력 10% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "heavy_warrior", "required_level": 30, "desc": "상급전사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_berserker", "start_level": 1, "desc": "직업의 정수(광전사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_berserker", "item_name": "직업의 정수(광전사)"}, "promote_targets": ["grand_warrior"]},
		"promote_requirements": {"prev_job_ids": ["heavy_warrior"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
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
	},
	"knight": {
		"id": "knight",
		"name": "기사",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "무기와 방패를 함께 운용하며 공수 양면에서 기사도를 발휘하는 정예 전사입니다.",
		"stat_growth": {"str": 3, "dex": 2, "con": 2, "wis": 2},
		"equip_passive": {"require_weapon_and_shield": true, "weapon_atk_rate": 0.30, "def_rate": 0.20, "desc": "무기와 방패를 같이 장착할 경우 무기 공격력 30%, 방어력 20% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "swordsman", "required_level": 30, "desc": "검사 Lv.30 이상에서 전직"},
			{"type": "promote", "prev_job_id": "lancer", "required_level": 30, "desc": "창술사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_knight", "start_level": 1, "desc": "직업의 정수(기사) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_knight", "item_name": "직업의 정수(기사)"}, "promote_targets": ["grand_warrior"]},
		"promote_requirements": {"prev_job_ids": ["swordsman", "lancer"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"blade_master": {
		"id": "blade_master",
		"name": "검호",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "오직 한 자루의 검에 모든 정신과 기술을 담아 베어내는 검술의 극의자입니다.",
		"stat_growth": {"str": 5, "dex": 4},
		"equip_passive": {"weapon_categories": ["sword", "one_handed_sword", "two_handed_sword"], "weapon_atk_rate": 0.45, "crit_rate": 0.10, "desc": "검 카테고리 무기 장착 시 무기 공격력 45%, 치명타 확률 10% 증가"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "swordsman", "required_level": 30, "desc": "검사 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_blade_master", "start_level": 1, "desc": "직업의 정수(검호) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_blade_master", "item_name": "직업의 정수(검호)"}, "promote_targets": ["grand_warrior"]},
		"promote_requirements": {"prev_job_ids": ["swordsman"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
	},

	"guardian": {
		"id": "guardian",
		"name": "가디언",
		"rank": JobRank.HIGH,
		"is_recruitable": false,
		"description": "난공불락의 방패술로 철벽 방어와 강력한 방패 타격을 동시에 구사합니다.",
		"stat_growth": {"str": 2, "con": 5, "wis": 2},
		"equip_passive": {"require_shield": true, "shield_def_bonus_rate": 0.50, "shield_def_to_atk_rate": 1.0, "desc": "방패 카테고리 장비 장착 시 방패의 방어력 50% 증가 및 방패 방어력이 무기 공격력에 합산"},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"unlock_routes": [
			{"type": "promote", "prev_job_id": "shield_bearer", "required_level": 30, "desc": "방패병 Lv.30 이상에서 전직"},
			{"type": "use_essence", "item_id": "job_essence_guardian", "start_level": 1, "desc": "직업의 정수(가디언) 사용 (Lv.1 습득)"}
		],
		"max_level_actions": {"extract_item": {"item_id": "job_essence_guardian", "item_name": "직업의 정수(가디언)"}, "promote_targets": ["grand_warrior"]},
		"promote_requirements": {"prev_job_ids": ["shield_bearer"], "required_job_level": 30, "required_skill_mastery": [], "required_items": []}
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
