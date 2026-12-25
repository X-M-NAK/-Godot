class_name CombatSkills
extends RefCounted

# ============================================================
#  전투 스킬 레지스트리  (사용자가 직접 채워 넣는 공간)
#
#  ■ 규칙
#   - 기본 공격은 오직 장착 무기(Item/weapon/*.gd)로만 결정된다. (공격력·사거리)
#   - 근접 무기는 대상에게 붙어야 하고, 원거리 무기는 사거리 안이면 떨어져서도 공격한다.
#   - 스킬은 기본 공격과 완전히 분리되어 있다. 여기 SKILLS 에 정의를 추가하고
#     캐릭터 데이터의 "skills" 배열에 그 id를 넣으면 전투 중 [Q] 로 쓸 수 있다.
#     → 근접 캐릭터도 스킬만은 멀리서 쓸 수 있게 만들 수 있다.
#
#  ■ 스킬 정의 형식
#   {
#       "name": 표시 이름,
#       "kind": CombatSkills.KIND_ATTACK 또는 KIND_BUFF,
#       "range": 사거리(칸, 1칸 = 64px),      # 공격형 스킬에서 사용
#       "power": 기본 피해,                    # 공격형 스킬에서 사용
#       "cost": 기력 소모,
#       "buff": {"atk_mult": 배율, "duration": 초},  # 버프형 스킬에서 사용
#       "desc": 설명,
#   }
#
#  ■ 채워 넣는 예시 (주석을 풀고 값만 맞추면 바로 동작한다)
#   const SKILLS := {
#       "slash_wave": {
#           "name": "검기 일섬",
#           "kind": KIND_ATTACK,
#           "range": 4,          # 근접 캐릭터지만 멀리까지 참격
#           "power": 34,
#           "cost": 20,
#           "desc": "무기에서 뻗어나가는 참격",
#       },
#       "battle_cry": {
#           "name": "전투 함성",
#           "kind": KIND_BUFF,
#           "range": 0,
#           "cost": 15,
#           "buff": {"atk_mult": 1.25, "duration": 12.0},
#           "desc": "용병단 전원 공격력 상승",
#       },
#   }
# ============================================================

const KIND_ATTACK := "attack"
const KIND_BUFF := "buff"

# 현재는 비어 있음 → 전투에서 [Q] 를 누르면 "스킬 슬롯 비어 있음" 안내가 나온다.
const SKILLS := {}


static func has_skill(skill_id: String) -> bool:
	return SKILLS.has(skill_id)


static func get_skill(skill_id: String) -> Dictionary:
	return SKILLS.get(skill_id, {})


static func is_attack(skill: Dictionary) -> bool:
	return str(skill.get("kind", KIND_ATTACK)) == KIND_ATTACK


# UI 표시용 한 줄 설명
static func describe(skill_id: String) -> String:
	var skill := get_skill(skill_id)
	if skill.is_empty():
		return "미등록 스킬 (%s)" % skill_id
	return "%s · 사거리 %d칸 · 기력 %d" % [
		skill.get("name", skill_id),
		int(skill.get("range", 1)),
		int(skill.get("cost", 0)),
	]


# 캐릭터가 가진 스킬 목록을 사람이 읽을 수 있게
static func describe_all(skill_ids: Array) -> String:
	if skill_ids.is_empty():
		return "없음 (별도 등록)"
	var parts: PackedStringArray = PackedStringArray()
	for skill_id in skill_ids:
		parts.append(describe(str(skill_id)))
	return ", ".join(parts)
