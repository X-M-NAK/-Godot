class_name JobPlus1Data
extends RefCounted

# --- 1. 특수 직업 등급 및 공통 규칙 (하위·중위 특수직 전용) ---
enum SpecialTier {
	LOW_FUSION = 0,   # 견습 특수직 (1차 직업 Lv.10 + Lv.10 융합 -> Lv.30 승급)
	MID_FUSION = 1    # 중위 특수직 (견습 승급 또는 중위 Lv.30 + Lv.30 융합)
}

const SPECIAL_RANK := 4  # JobRank.SPECIAL (50% 스탯 계승 미적용)

# --- 2. 견습·중위 특수 직업 마스터 데이터 (JobPlus1.gd 전용) ---
const SPECIAL_JOBS := {
	# =========================================================================
	# [견습 특수직 - LOW_FUSION] 1차 직업(Lv.10) 2종 융합 해금 / Lv.30 승급
	# =========================================================================
	"apprentice_tamer": {
		"id": "apprentice_tamer",
		"name": "견습조련사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.LOW_FUSION,
		"is_recruitable": false,
		"description": "전사의 강인함과 궁수의 야성 감각을 익혀 맹수와 교감하기 시작한 견습 조련사입니다.",
		"stat_growth": {"str": 1, "dex": 2, "con": 1},
		"equip_passive": {
			"weapon_categories": ["bow", "short_sword", "whip"],
			"weapon_atk_rate": 0.20,
			"desc": "활, 소검, 채찍 장착 시 무기 공격력 20% 증가"
		},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"fusion_requirements": {"jobs": ["warrior", "archer"], "required_level": 10},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_apprentice_tamer", "item_name": "직업의 정수(견습조련사)"},
			"promote_targets": ["tamer"]
		}
	},

	"apprentice_elementalist": {
		"id": "apprentice_elementalist",
		"name": "견습정령사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.LOW_FUSION,
		"is_recruitable": false,
		"description": "마법사의 마나 운용과 사제의 경건한 기도로 자연 정령의 목소리를 듣는 견습 정령사입니다.",
		"stat_growth": {"int": 2, "wis": 2},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "orb"],
			"magic_atk_rate": 0.20,
			"desc": "스태프, 완드, 오브 장착 시 마법 공격력 20% 증가"
		},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"fusion_requirements": {"jobs": ["apprentice_mage", "apprentice_priest"], "required_level": 10},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_apprentice_elementalist", "item_name": "직업의 정수(견습정령사)"},
			"promote_targets": ["elementalist"]
		}
	},

	"apprentice_illusionist": {
		"id": "apprentice_illusionist",
		"name": "견습환영술사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.LOW_FUSION,
		"is_recruitable": false,
		"description": "궁수의 은밀함과 마법사의 환술을 결합해 적의 시야를 교란하는 견습 환영술사입니다.",
		"stat_growth": {"dex": 2, "int": 2},
		"equip_passive": {
			"weapon_categories": ["dagger", "wand", "bow"],
			"weapon_atk_rate": 0.15,
			"magic_atk_rate": 0.15,
			"desc": "단검, 완드, 활 장착 시 물리·마법 공격력 15% 증가"
		},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"fusion_requirements": {"jobs": ["archer", "apprentice_mage"], "required_level": 10},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_apprentice_illusionist", "item_name": "직업의 정수(견습환영술사)"},
			"promote_targets": ["illusionist"]
		}
	},

	"apprentice_gladiator": {
		"id": "apprentice_gladiator",
		"name": "견습투사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.LOW_FUSION,
		"is_recruitable": false,
		"description": "투기장의 거친 실전 감각과 신앙의 투지를 불태우는 견습 투사입니다.",
		"stat_growth": {"str": 2, "con": 2},
		"equip_passive": {
			"weapon_categories": ["sword", "axe", "gauntlet"],
			"weapon_atk_rate": 0.20,
			"desc": "검, 도끼, 건틀렛 장착 시 무기 공격력 20% 증가"
		},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"fusion_requirements": {"jobs": ["warrior", "apprentice_priest"], "required_level": 10},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_apprentice_gladiator", "item_name": "직업의 정수(견습투사)"},
			"promote_targets": ["gladiator"]
		}
	},

	"apprentice_ranger": {
		"id": "apprentice_ranger",
		"name": "견습유격병",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.LOW_FUSION,
		"is_recruitable": false,
		"description": "근접 검술과 원거리 사격을 자유롭게 오가며 전장을 누비는 견습 유격병입니다.",
		"stat_growth": {"str": 2, "dex": 2},
		"equip_passive": {
			"weapon_categories": ["short_sword", "dagger", "bow", "crossbow"],
			"weapon_atk_rate": 0.20,
			"desc": "소검, 단검, 활, 석궁 장착 시 무기 공격력 20% 증가"
		},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"fusion_requirements": {"jobs": ["warrior", "archer"], "required_level": 10},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_apprentice_ranger", "item_name": "직업의 정수(견습유격병)"},
			"promote_targets": ["ranger"]
		}
	},

	"apprentice_crusader": {
		"id": "apprentice_crusader",
		"name": "견습성전사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.LOW_FUSION,
		"is_recruitable": false,
		"description": "방패와 신성한 둔기로 아군을 수호하는 성전사의 길을 걷기 시작한 입문자입니다.",
		"stat_growth": {"str": 1, "con": 2, "wis": 1},
		"equip_passive": {
			"require_shield": true,
			"weapon_categories": ["mace", "blunt", "sword"],
			"def_rate": 0.20,
			"desc": "방패와 둔기/검 장착 시 방어력 20% 증가"
		},
		"promote_min_level": 30,
		"extract_min_level": 30,
		"fusion_requirements": {"jobs": ["warrior", "apprentice_priest"], "required_level": 10},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_apprentice_crusader", "item_name": "직업의 정수(견습성전사)"},
			"promote_targets": ["paladin"]
		}
	},
	# =========================================================================
	# [중위 특수직 - MID_FUSION] 견습 승급(보너스 +2/Lv) 또는 중위(Lv.30) 융합 해금
	# =========================================================================
	"tamer": {
		"id": "tamer",
		"name": "조련사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.MID_FUSION,
		"is_recruitable": false,
		"description": "강력한 환수와 야수를 길들여 전장에서 함께 싸우는 전문 조련사입니다.",
		"stat_growth": {"str": 2, "dex": 3, "con": 2},
		"promote_bonus_stats": {"dex": 1, "con": 1},
		"equip_passive": {
			"weapon_categories": ["bow", "short_sword", "whip"],
			"weapon_atk_rate": 0.35,
			"desc": "활, 소검, 채찍 장착 시 무기 공격력 35% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"promote_requirements": {"prev_job_ids": ["apprentice_tamer"], "required_job_level": 30},
		"fusion_requirements": {"jobs": ["hunter", "swordsman"], "required_level": 30},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_tamer", "item_name": "직업의 정수(조련사)"},
			"promote_targets": ["witch_hunter"]
		}
	},

	"elementalist": {
		"id": "elementalist",
		"name": "정령사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.MID_FUSION,
		"is_recruitable": false,
		"description": "4대 정령왕과 계약을 맺어 자연의 마법과 치유를 동시에 다루는 정령 술사입니다.",
		"stat_growth": {"int": 4, "wis": 3},
		"promote_bonus_stats": {"int": 1, "wis": 1},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "orb"],
			"magic_atk_rate": 0.35,
			"def_rate": 0.10,
			"desc": "스태프, 완드, 오브 장착 시 마법 공격력 35%, 방어력 10% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"promote_requirements": {"prev_job_ids": ["apprentice_elementalist"], "required_job_level": 30},
		"fusion_requirements": {"jobs": ["novice_mage", "cleric"], "required_level": 30},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_elementalist", "item_name": "직업의 정수(정령사)"},
			"promote_targets": []
		}
	},

	"illusionist": {
		"id": "illusionist",
		"name": "환영술사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.MID_FUSION,
		"is_recruitable": false,
		"description": "실체와 허상을 뒤섞어 적의 정신을 붕괴시키고 치명적인 기습을 가하는 술사입니다.",
		"stat_growth": {"dex": 3, "int": 4},
		"promote_bonus_stats": {"dex": 1, "int": 1},
		"equip_passive": {
			"weapon_categories": ["dagger", "wand", "bow"],
			"weapon_atk_rate": 0.25,
			"magic_atk_rate": 0.25,
			"crit_rate": 0.10,
			"desc": "단검, 완드, 활 장착 시 물리·마법 공격력 25%, 치명타 확률 10% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"promote_requirements": {"prev_job_ids": ["apprentice_illusionist"], "required_job_level": 30},
		"fusion_requirements": {"jobs": ["rogue", "novice_mage"], "required_level": 30},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_illusionist", "item_name": "직업의 정수(환영술사)"},
			"promote_targets": ["shadow_dancer"]
		}
	},

	"gladiator": {
		"id": "gladiator",
		"name": "투사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.MID_FUSION,
		"is_recruitable": false,
		"description": "생사를 넘나드는 혈투 속에서 압도적인 파괴력과 생존 본능을 발휘하는 전사입니다.",
		"stat_growth": {"str": 4, "con": 3},
		"promote_bonus_stats": {"str": 1, "con": 1},
		"equip_passive": {
			"weapon_categories": ["sword", "axe", "gauntlet"],
			"weapon_atk_rate": 0.40,
			"desc": "검, 도끼, 건틀렛 장착 시 무기 공격력 40% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"promote_requirements": {"prev_job_ids": ["apprentice_gladiator"], "required_job_level": 30},
		"fusion_requirements": {"jobs": ["brawler", "monk"], "required_level": 30},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_gladiator", "item_name": "직업의 정수(투사)"},
			"promote_targets": []
		}
	},

	"ranger": {
		"id": "ranger",
		"name": "유격병",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.MID_FUSION,
		"is_recruitable": false,
		"description": "험난한 지형에서도 기동력과 정밀 사격, 근접 암살을 완벽히 구사하는 특수 요원입니다.",
		"stat_growth": {"str": 3, "dex": 4},
		"promote_bonus_stats": {"str": 1, "dex": 1},
		"equip_passive": {
			"weapon_categories": ["short_sword", "dagger", "bow", "crossbow"],
			"weapon_atk_rate": 0.35,
			"crit_rate": 0.10,
			"desc": "소검, 단검, 활, 석궁 장착 시 무기 공격력 35%, 치명타 확률 10% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"promote_requirements": {"prev_job_ids": ["apprentice_ranger"], "required_job_level": 30},
		"fusion_requirements": {"jobs": ["swordsman", "hunter"], "required_level": 30},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_ranger", "item_name": "직업의 정수(유격병)"},
			"promote_targets": []
		}
	},

	"paladin": {
		"id": "paladin",
		"name": "팔라딘",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.MID_FUSION,
		"is_recruitable": false,
		"description": "견습성전사에서 승급하여 철벽의 방패와 신성 둔기로 아군을 지키는 신성 기사입니다.",
		"stat_growth": {"str": 2, "con": 3, "wis": 2},
		"promote_bonus_stats": {"con": 1, "wis": 1},
		"equip_passive": {
			"require_shield": true,
			"weapon_categories": ["mace", "blunt"],
			"weapon_atk_rate": 0.30,
			"def_rate": 0.30,
			"desc": "둔기와 방패 동시 장착 시 무기 공격력 30%, 방어력 30% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"promote_requirements": {"prev_job_ids": ["apprentice_crusader"], "required_job_level": 30},
		"fusion_requirements": {"jobs": ["shield_bearer", "cleric"], "required_level": 30},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_paladin", "item_name": "직업의 정수(팔라딘)"},
			"promote_targets": ["holy_knight", "crusader"]
		}
	},

	"gambler": {
		"id": "gambler",
		"name": "승부사",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.MID_FUSION,
		"is_recruitable": false,
		"description": "도적의 손기술과 궁수의 눈썰미로 운명마저 주사위와 카드에 거는 이단의 승부사입니다.",
		"stat_growth": {"dex": 5, "wis": 2},
		"equip_passive": {
			"weapon_categories": ["dagger", "short_sword", "crossbow"],
			"weapon_atk_rate": 0.30,
			"crit_rate": 0.20,
			"desc": "단검, 소검, 석궁 장착 시 무기 공격력 30%, 치명타 확률 20% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"fusion_requirements": {"jobs": ["thief", "sniper"], "required_level": 30},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_gambler", "item_name": "직업의 정수(승부사)"},
			"promote_targets": []
		}
	},

	"dark_priest": {
		"id": "dark_priest",
		"name": "암흑사제",
		"rank": SPECIAL_RANK,
		"tier": SpecialTier.MID_FUSION,
		"is_recruitable": false,
		"description": "금기된 흑마법과 성직자의 권능을 결합해 저주와 생명 흡수를 다루는 타락 사제입니다.",
		"stat_growth": {"int": 4, "wis": 3},
		"equip_passive": {
			"weapon_categories": ["staff", "wand", "grimoire", "orb"],
			"magic_atk_rate": 0.40,
			"desc": "스태프, 완드, 성서, 오브 장착 시 마법 공격력 40% 증가"
		},
		"promote_min_level": 50,
		"extract_min_level": 50,
		"fusion_requirements": {"jobs": ["warlock", "cleric"], "required_level": 30},
		"max_level_actions": {
			"extract_item": {"item_id": "job_essence_dark_priest", "item_name": "직업의 정수(암흑사제)"},
			"promote_targets": ["inquisitor", "death_knight"]
		}
	}
}

# --- 3. 조회 및 연동 헬퍼 함수 ---
static func get_job(job_id: String) -> Dictionary:
	return SPECIAL_JOBS.get(job_id, {})

static func has_job(job_id: String) -> bool:
	return SPECIAL_JOBS.has(job_id)

static func get_all_special_jobs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in SPECIAL_JOBS:
		result.append(SPECIAL_JOBS[key])
	return result

static func get_stat_growth(job_id: String) -> Dictionary:
	return get_job(job_id).get("stat_growth", {}).duplicate()

static func get_equip_passive(job_id: String) -> Dictionary:
	return get_job(job_id).get("equip_passive", {}).duplicate(true)

static func get_extract_min_level(job_id: String) -> int:
	return get_job(job_id).get("extract_min_level", 30)

static func get_job_by_essence_item(item_id: String) -> Dictionary:
	for key in SPECIAL_JOBS:
		var extract_info: Dictionary = SPECIAL_JOBS[key].get("max_level_actions", {}).get("extract_item", {})
		if extract_info.get("item_id", "") == item_id:
			return SPECIAL_JOBS[key]
	return {}
