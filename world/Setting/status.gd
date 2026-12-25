class_name StatData
extends RefCounted

# 1. 기본 5대 스탯 키 상수 및 한글 명칭
const STAT_KEYS := ["str", "dex", "con", "int", "wis"]

const STAT_NAMES := {
	"str": "힘",
	"dex": "민첩",
	"con": "체력",
	"int": "지능",
	"wis": "지혜"
}

# 2. 스탯 1포인트당 상승하는 기본 파생 능력치 계수표
const STAT_TO_COMBAT_RATES := {
	"str": {"max_hp": 1, "atk": 3, "def": 1},
	"dex": {"atk": 1, "def": 2, "mdef": 2},
	"con": {"max_hp": 3, "def": 1, "mdef": 1},
	"int": {"max_mp": 2, "matk": 3},
	"wis": {"max_mp": 2, "matk": 1, "mdef": 2}
}

# 3. 기본 스탯 초기 딕셔너리 생성기 (종족치를 더하기 전 순수 기본값)
static func create_base_stats(p_str: int = 5, p_dex: int = 5, p_con: int = 5, p_int: int = 5, p_wis: int = 5) -> Dictionary:
	return {
		"str": p_str,
		"dex": p_dex,
		"con": p_con,
		"int": p_int,
		"wis": p_wis
	}

# 4. 기본 5대 스탯(종족치/직업/장비 보너스 합산 후) -> 최종 전투 능력치(Status) 변환 계산기
static func calculate_combat_stats(total_stats: Dictionary, base_hp: int = 50, base_mp: int = 20) -> Dictionary:
	var s_str: int = total_stats.get("str", 0)
	var s_dex: int = total_stats.get("dex", 0)
	var s_con: int = total_stats.get("con", 0)
	var s_int: int = total_stats.get("int", 0)
	var s_wis: int = total_stats.get("wis", 0)

	return {
		"max_hp": base_hp + (s_str * 1) + (s_con * 3),
		"max_mp": base_mp + (s_int * 2) + (s_wis * 2),
		"atk":    (s_str * 3) + (s_dex * 1),
		"matk":   (s_int * 3) + (s_wis * 1),
		"def":    (s_str * 1) + (s_dex * 2) + (s_con * 1),
		"mdef":   (s_dex * 2) + (s_con * 1) + (s_wis * 2)
	}
