class_name GrowthStatData
extends RefCounted

const RACE_DATA_SCRIPT = preload("res://A Story of Growth/core/Race.gd")
const JOB_DATA_SCRIPT = preload("res://A Story of Growth/data/Job/Job.gd")

# 1. 기본 5대 스탯 키 상수 및 한글 명칭
const STAT_KEYS := ["str", "dex", "con", "int", "wis"]

const STAT_NAMES := {
	"str": "힘",
	"dex": "민첩",
	"con": "체력",
	"int": "지능",
	"wis": "지혜"
}

# 캐릭터 레벨 1 상승당 고정 획득 보너스 스탯 포인트 (추가 증가 없음)
const LEVEL_UP_BONUS_POINTS: int = 1

# 2. 스탯 1포인트당 상승하는 기본 파생 능력치 계수표 (모든 계산의 단일 기준)
const STAT_TO_COMBAT_RATES := {
	"str": {"max_hp": 1, "atk": 3, "def": 1},
	"dex": {"atk": 1, "def": 2, "mdef": 2},
	"con": {"max_hp": 3, "def": 1, "mdef": 1},
	"int": {"max_mp": 1, "matk": 3, "mdef": 1},
	"wis": {"max_mp": 3, "matk": 1, "mdef": 1}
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

# 4. 레벨업 시 획득하는 보너스 스탯 포인트 계산기 (레벨당 고정 1포인트)
static func get_levelup_bonus_points(gained_levels: int = 1) -> int:
	if gained_levels <= 0:
		return 0
	return gained_levels * LEVEL_UP_BONUS_POINTS


static func create_level_one_stats(race_id: String) -> Dictionary:
	return RACE_DATA_SCRIPT.get_race_base_stats(race_id)


static func apply_job_growth(base_stats: Dictionary, job_ids: Array, job_level: int) -> Dictionary:
	var result: Dictionary = base_stats.duplicate(true)
	for job_id_variant in job_ids:
		var job: Dictionary = JOB_DATA_SCRIPT.get_job(str(job_id_variant))
		var growth: Dictionary = job.get("stat_growth", {})
		for stat_key_variant in growth.keys():
			var stat_key: String = str(stat_key_variant)
			result[stat_key] = int(result.get(stat_key, 0)) + int(growth[stat_key]) * maxi(job_level, 0)
	return result

# 5. 기본 5대 스탯 -> 최종 전투 능력치(Status) 변환 계산기
static func calculate_combat_stats(total_stats: Dictionary, base_hp: int = 50, base_mp: int = 20) -> Dictionary:
	var result := {
		"max_hp": base_hp,
		"max_mp": base_mp,
		"atk": 0,
		"matk": 0,
		"def": 0,
		"mdef": 0
	}

	for stat_key: String in STAT_KEYS:
		var stat_val: int = int(total_stats.get(stat_key, 0))
		if stat_val == 0:
			continue
		var rates: Dictionary = STAT_TO_COMBAT_RATES.get(stat_key, {})
		for combat_key: String in rates.keys():
			result[combat_key] = int(result.get(combat_key, 0)) + (stat_val * int(rates[combat_key]))

	return result
