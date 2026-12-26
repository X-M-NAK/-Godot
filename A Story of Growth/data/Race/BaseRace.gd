class_name BaseRace
extends RefCounted

enum SourceType { PLAYER_CREATE, RECRUIT_COMMON, RECRUIT_SPECIAL, MONSTER }

var id: String = "human"
var race_name: String = "인간"
var source: int = SourceType.PLAYER_CREATE
var base_stats: Dictionary = {"str": 5, "dex": 5, "con": 5, "int": 5, "wis": 5}
var exp_rate: float = 1.0
var innate_skills: Array[String] = []
var traits: Array = []

# 캐릭터 레벨업 요구 경험치 계산 (특수 성장 종족은 이 함수를 오버라이드)
func get_required_char_exp(_level: int, base_required_exp: int) -> int:
	return roundi(float(base_required_exp) * exp_rate)

# 직업 연계 보너스 스탯 (보유 직업에 따른 추가 스탯 반환)
func get_job_synergy_stats(_owned_jobs: Dictionary) -> Dictionary:
	return {}

# 조건부 패시브 전투 보너스 (지형, 시간대, 무기 등)
func get_conditional_combat_bonus(_unit: FieldUnit, _context: Dictionary = {}) -> Dictionary:
	return {}

# 레벨업 시 종족 고유 특수 효과 처리
func on_character_level_up(_unit: FieldUnit) -> void:
	pass

# 기존 딕셔너리 기반 코드와의 호환용 변환기
func to_dict() -> Dictionary:
	return {
		"id": id,
		"name": race_name,
		"source": source,
		"base_stats": base_stats.duplicate(true),
		"exp_rate": exp_rate,
		"innate_skills": innate_skills.duplicate(),
		"traits": traits.duplicate(true),
	}
