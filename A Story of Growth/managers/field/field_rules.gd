class_name FieldRules
extends RefCounted

# ============================================================
#  필드 전투 공통 규칙 (거상 스타일 실시간 전투)
#  - 기본 공격은 오직 장착 무기로 결정된다 (무기 atk / 무기 range)
#  - 근접 무기(1~2칸)는 붙어야 하고, 원거리 무기(3칸~)는 사거리 안이면 떨어져서도 때린다
# ============================================================

const TILE_PX := 64.0 # 필드 1칸 = 64px
const REACH_PADDING := 34.0 # 캐릭터 몸체 여유분
const RANGED_MIN_TILES := 3 # 이 사거리 이상이면 원거리 무기

# 파티/몬스터 기본 값
const PARTY_ATTACK_INTERVAL := 1.25 # 파티원 1회 공격 간격(초)
const MONSTER_ATTACK_INTERVAL := 1.8
const PARTY_DOWN_RECOVER := 22.0 # 전투불능 후 자력 회복까지(초)

# 명령/이동 (거상 스타일: 우클릭 이동 · 유휴 시 주변 자동 사냥)
const UNIT_SPEED := 240.0 # 용병단 이동 속도(px/초)
const IDLE_ENGAGE_RANGE := 175.0 # 유휴 상태에서 이 거리 안의 몬스터를 자동으로 사냥한다
const ATTACKER_MEMORY := 6.0 # 나를 때린 적을 기억해 반격하는 시간(초)


static func weapon_reach(weapon: Dictionary) -> float:
	return float(weapon.get("range", 1)) * TILE_PX + REACH_PADDING


static func is_ranged(weapon: Dictionary) -> bool:
	return int(weapon.get("range", 1)) >= RANGED_MIN_TILES


static func kind_label(weapon: Dictionary) -> String:
	return "원거리" if is_ranged(weapon) else "근접"


# 기본 공격 피해 = 무기 atk + (캐릭터 atk의 25%)
static func attack_damage(unit_atk: int, weapon: Dictionary) -> int:
	return maxi(1, int(weapon.get("atk", 1)) + floori(float(unit_atk) * 0.25))


static func weapon_label(weapon: Dictionary) -> String:
	return "%s · %s %d칸" % [
		weapon.get("name", "맨손"),
		kind_label(weapon),
		int(weapon.get("range", 1)),
	]
