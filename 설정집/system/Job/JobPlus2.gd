# Characters/Job/JobPlus2.gd (Part 1 / 2)
class_name JobPlus2Data
extends RefCounted

# ==============================================================================
# [특수 전직 데이터 2 - 고위 특수직군 (HIGH_FUSION)]
# - 견습·중위 특수직 14종(JobPlus1Data)을 제외한 상위/최종 융합 특수직군 정의
# - 특수직 공통 규칙: 전직 시 기존 직업 스탯 50% 계승 미적용(0%), 별도 성장치 및 패시브 적용
# ==============================================================================

const JOBS: Dictionary = {
	# --------------------------------------------------------------------------
	# 1. 승부사 (Gambler) - 민첩/지능 기반 확률·치명타 특수직
	# --------------------------------------------------------------------------
	"gambler": {
		"id": "gambler",
		"name": "승부사",
		"category": "SPECIAL",
		"rank": "HIGH_FUSION",
		"description": "운명과 확률을 다루며 치명적인 변수로 전장을 뒤집는 특수직입니다.",
		"req_jobs": {
			"rogue": 30,
			"novice_mage": 30
		},
		"req_essences": [],
		"extract_level": 50,
		"essence_id": "essence_gambler",
		"inherit_prev_stats": false,
		"stat_growth": {
			"str": 1,
			"dex": 4,
			"con": 1,
			"int": 3,
			"wis": 2
		}, # 총합 11
		"promote_bonus_stats": {
			"str": 0,
			"dex": 2,
			"con": 0,
			"int": 1,
			"wis": 1
		},
		"allowed_weapons": ["dagger", "card", "dice", "hand_crossbow"],
		"allowed_armors": ["cloth", "light_armor"],
		"passives": [
			{"id": "lucky_seven", "name": "행운의 여신", "desc": "치명타 확률 및 회피율이 대폭 상승합니다."},
			{"id": "all_in", "name": "올인", "desc": "스킬 사용 시 확률적으로 피해량이 2배로 적용됩니다."}
		]
	},

	# --------------------------------------------------------------------------
	# 2. 암흑사제 (Dark Priest) - 지능/지혜 기반 저주·생명력 흡수 특수직
	# --------------------------------------------------------------------------
	"dark_priest": {
		"id": "dark_priest",
		"name": "암흑사제",
		"category": "SPECIAL",
		"rank": "HIGH_FUSION",
		"description": "금기된 신앙과 흑마법을 결합해 적의 생명력을 빼앗고 저주를 내립니다.",
		"req_jobs": {
			"cleric": 30,
			"warlock": 30
		},
		"req_essences": [],
		"extract_level": 50,
		"essence_id": "essence_dark_priest",
		"inherit_prev_stats": false,
		"stat_growth": {
			"str": 0,
			"dex": 1,
			"con": 2,
			"int": 4,
			"wis": 4
		}, # 총합 11
		"promote_bonus_stats": {
			"str": 0,
			"dex": 0,
			"con": 1,
			"int": 2,
			"wis": 1
		},
		"allowed_weapons": ["staff", "wand", "mace", "grimoire"],
		"allowed_armors": ["cloth"],
		"passives": [
			{"id": "crimson_tithe", "name": "피의 십일조", "desc": "암흑 및 저주 피해량의 일정 비율만큼 체력을 회복합니다."},
			{"id": "corrupted_blessing", "name": "타락한 축복", "desc": "회복 스킬이 적에게는 지속 암흑 피해를 입힙니다."}
		]
	},

	# --------------------------------------------------------------------------
	# 3. 사령기사 (Death Knight) - 근력/지능 기반 언데드·흡혈 중갑 전사
	# --------------------------------------------------------------------------
	"death_knight": {
		"id": "death_knight",
		"name": "사령기사",
		"category": "SPECIAL",
		"rank": "HIGH_FUSION",
		"description": "죽음의 기운과 흑마법을 검에 담아 전장을 유린하는 불사의 기사입니다.",
		"req_jobs": {
			"guardian_knight": 30,
			"warlock": 30
		},
		"req_essences": [],
		"extract_level": 50,
		"essence_id": "essence_death_knight",
		"inherit_prev_stats": false,
		"stat_growth": {
			"str": 4,
			"dex": 1,
			"con": 3,
			"int": 3,
			"wis": 1
		}, # 총합 12
		"promote_bonus_stats": {
			"str": 2,
			"dex": 0,
			"con": 1,
			"int": 1,
			"wis": 0
		},
		"allowed_weapons": ["greatsword", "longsword", "axe", "scythe"],
		"allowed_armors": ["heavy_armor", "medium_armor"],
		"passives": [
			{"id": "unholy_aura", "name": "부정한 오라", "desc": "주변 적의 방어력과 회복 효과를 감소시킵니다."},
			{"id": "soul_reaper", "name": "영혼 수확", "desc": "적 처치 시 최대 체력 비례 보호막과 마나를 얻습니다."}
		]
	},

	# --------------------------------------------------------------------------
	# 4. 마수사냥꾼 (Witch Hunter) - 민첩/지혜 기반 마법·마수 추적 특수직
	# --------------------------------------------------------------------------
	"witch_hunter": {
		"id": "witch_hunter",
		"name": "마수사냥꾼",
		"category": "SPECIAL",
		"rank": "HIGH_FUSION",
		"description": "조련술과 흑마법의 지식을 역이용해 마수와 이단을 추적하고 처단합니다.",
		"req_jobs": {
			"tamer": 30,
			"warlock": 30
		},
		"req_essences": [],
		"extract_level": 50,
		"essence_id": "essence_witch_hunter",
		"inherit_prev_stats": false,
		"stat_growth": {
			"str": 2,
			"dex": 4,
			"con": 2,
			"int": 2,
			"wis": 2
		}, # 총합 12
		"promote_bonus_stats": {
			"str": 1,
			"dex": 2,
			"con": 0,
			"int": 0,
			"wis": 1
		},
		"allowed_weapons": ["crossbow", "hand_crossbow", "dagger", "short_sword"],
		"allowed_armors": ["light_armor", "medium_armor"],
		"passives": [
			{"id": "arcane_bane", "name": "마력 파쇄", "desc": "마법형 및 마수형 적에게 추가 피해를 입히고 시전을 방해합니다."},
			{"id": "silver_bolt", "name": "은빛 탄환", "desc": "원거리 공격 시 대상의 마법 저항력을 일정량 무시합니다."}
		]
	},
# Characters/Job/JobPlus2.gd (Part 2 / 2)

	# --------------------------------------------------------------------------
	# 5. 심판관 (Inquisitor) - 근력/지혜 기반 이단 심문·신성 처단 특수직
	# --------------------------------------------------------------------------
	"inquisitor": {
		"id": "inquisitor",
		"name": "심판관",
		"category": "SPECIAL",
		"rank": "HIGH_FUSION",
		"description": "무자비한 신념과 신성력으로 이단과 악을 단죄하는 처형자입니다.",
		"req_jobs": {
			"cleric": 30,
			"blade_master": 30
		},
		"req_essences": [],
		"extract_level": 50,
		"essence_id": "essence_inquisitor",
		"inherit_prev_stats": false,
		"stat_growth": {
			"str": 4,
			"dex": 2,
			"con": 2,
			"int": 1,
			"wis": 3
		}, # 총합 12
		"promote_bonus_stats": {
			"str": 2,
			"dex": 0,
			"con": 0,
			"int": 0,
			"wis": 2
		},
		"allowed_weapons": ["longsword", "greatsword", "mace", "whip"],
		"allowed_armors": ["medium_armor", "heavy_armor"],
		"passives": [
			{"id": "brand_of_heresy", "name": "이단의 낙인", "desc": "공격한 대상에게 낙인을 새겨 신성 피해량을 증폭시킵니다."},
			{"id": "zealous_judgment", "name": "광신의 심판", "desc": "상태이상에 걸린 적에게 치명타 피해량이 크게 증가합니다."}
		]
	},

	# --------------------------------------------------------------------------
	# 6. 성기사 (Holy Knight) - 체력/지혜 기반 최상위 수호·신성 기사
	# --------------------------------------------------------------------------
	"holy_knight": {
		"id": "holy_knight",
		"name": "성기사",
		"category": "SPECIAL",
		"rank": "HIGH_FUSION",
		"description": "팔라딘의 맹세를 완성하여 빛의 권능으로 아군을 지키는 성전 기사입니다.",
		"req_jobs": {
			"paladin": 30,
			"high_priest": 30
		},
		"req_essences": [],
		"extract_level": 50,
		"essence_id": "essence_holy_knight",
		"inherit_prev_stats": false,
		"stat_growth": {
			"str": 3,
			"dex": 1,
			"con": 4,
			"int": 1,
			"wis": 4
		}, # 총합 13
		"promote_bonus_stats": {
			"str": 1,
			"dex": 0,
			"con": 2,
			"int": 0,
			"wis": 2
		},
		"allowed_weapons": ["longsword", "mace", "warhammer"],
		"allowed_armors": ["heavy_armor"],
		"require_shield": true,
		"passives": [
			{"id": "aegis_of_light", "name": "빛의 아이기스", "desc": "방패 착용 시 아군 전체의 방어력과 상태이상 저항이 상승합니다."},
			{"id": "divine_retribution", "name": "신성한 응보", "desc": "피격 시 일정 확률로 주변 적에게 신성 반격 피해를 입힙니다."}
		]
	},

	# --------------------------------------------------------------------------
	# 7. 성전사 (Crusader) - 견습성전사 상위 승급 및 복합 신성 전사
	# --------------------------------------------------------------------------
	"crusader": {
		"id": "crusader",
		"name": "성전사",
		"category": "SPECIAL",
		"rank": "HIGH_FUSION",
		"description": "견습성전사의 수련을 마치고 최전선에서 신벌을 내리는 돌격형 성전사입니다.",
		"req_jobs": {
			"apprentice_crusader": 30
		},
		"req_essences": [],
		"extract_level": 50,
		"essence_id": "essence_crusader",
		"inherit_prev_stats": false,
		"stat_growth": {
			"str": 4,
			"dex": 2,
			"con": 3,
			"int": 1,
			"wis": 3
		}, # 총합 13
		"promote_bonus_stats": {
			"str": 2,
			"dex": 0,
			"con": 1,
			"int": 0,
			"wis": 1
		},
		"allowed_weapons": ["greatsword", "warhammer", "spear", "mace"],
		"allowed_armors": ["heavy_armor", "medium_armor"],
		"passives": [
			{"id": "holy_fervor", "name": "성전의 열정", "desc": "전투가 지속될수록 공격력과 신성 속성 피해가 누적 상승합니다."},
			{"id": "unyielding_faith", "name": "불굴의 신앙", "desc": "치명적인 피해를 입을 시 1회에 한해 체력 1로 버티며 회복합니다."}
		]
	}
}

# ==============================================================================
# [헬퍼 함수]
# ==============================================================================

static func get_job(job_id: String) -> Dictionary:
	return JOBS.get(job_id, {})

static func has_job(job_id: String) -> bool:
	return JOBS.has(job_id)

static func get_all_job_ids() -> Array:
	return JOBS.keys()

static func get_jobs_by_rank(rank_name: String) -> Dictionary:
	var result: Dictionary = {}
	for key in JOBS:
		if JOBS[key].get("rank", "") == rank_name:
			result[key] = JOBS[key]
	return result
