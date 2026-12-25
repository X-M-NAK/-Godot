class_name RaceData
extends RefCounted

# --- 1. 종족 획득 경로 및 분류 상수 ---
enum SourceType {
	PLAYER_CREATE,   # 유저 캐릭터 생성 시 선택 가능 (인간 고정)
	RECRUIT_COMMON,  # 용병길드 및 일반 영입 이벤트 공통 종족
	RECRUIT_SPECIAL, # 추후 히든/특수 이벤트 영입 종족용 예약
	MONSTER          # 추후 몬스터 기본 스탯 정의용 예약
}

# --- 2. 종족별 마스터 데이터 (스탯 순서: 힘str, 민첩dex, 체력con, 지능int, 지혜wis) ---
const RACES := {
	# [유저 생성 고정 종족]
	"human": {
		"id": "human",
		"name": "인간",
		"source": SourceType.PLAYER_CREATE,
		"base_stats": {"str": 5, "dex": 5, "con": 5, "int": 5, "wis": 5},
		"traits": [] # 추후 종족 고유 패시브/특성 추가용
	},

	# [영입 가능 공통 종족]
	"elf": {
		"id": "elf",
		"name": "엘프",
		"source": SourceType.RECRUIT_COMMON,
		"base_stats": {"str": 3, "dex": 7, "con": 3, "int": 5, "wis": 7},
		"traits": []
	},
	"half_elf": {
		"id": "half_elf",
		"name": "하프엘프",
		"source": SourceType.RECRUIT_COMMON,
		"base_stats": {"str": 4, "dex": 6, "con": 5, "int": 5, "wis": 5},
		"traits": []
	},
	"dwarf": {
		"id": "dwarf",
		"name": "드워프",
		"source": SourceType.RECRUIT_COMMON,
		"base_stats": {"str": 8, "dex": 2, "con": 7, "int": 3, "wis": 5},
		"traits": []
	}

	# --- 추후 몬스터 기본 종족 스탯 추가 공간 ---
	# "goblin": {
	# 	"id": "goblin",
	# 	"name": "고블린",
	# 	"source": SourceType.MONSTER,
	# 	"base_stats": {"str": 4, "dex": 6, "con": 3, "int": 2, "wis": 2},
	# 	"traits": []
	# },
}

# --- 3. 조회 및 스탯 생성 헬퍼 함수 ---

# 특정 종족의 전체 정보 반환
static func get_race(race_id: String) -> Dictionary:
	return RACES.get(race_id, RACES["human"])

# 특정 종족의 기본 스탯 딕셔너리 복사본 반환 (원본 오염 방지)
static func get_race_base_stats(race_id: String) -> Dictionary:
	var race: Dictionary = get_race(race_id)
	return race["base_stats"].duplicate()

# 유저 캐릭터 생성 시 선택 가능한 종족 목록 반환 (인간 고정)
static func get_player_creatable_races() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in RACES:
		if RACES[key]["source"] == SourceType.PLAYER_CREATE:
			result.append(RACES[key])
	return result

# 용병길드 / 일반 영입에서 등장하는 공통 종족 목록 반환 (엘프, 하프엘프, 드워프)
static func get_common_recruit_races() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key in RACES:
		if RACES[key]["source"] == SourceType.RECRUIT_COMMON:
			result.append(RACES[key])
	return result

# 용병길드 영입 시 공통 종족 중 랜덤 1종 ID 반환
static func pick_random_common_race_id() -> String:
	var pool := get_common_recruit_races()
	if pool.is_empty():
		return "human"
	return pool.pick_random()["id"]
