class_name FieldSkillController
extends RefCounted

# 리더의 첫 등록 스킬을 검증하고 전투 판정으로 전달한다.
func use_leader_skill(party: FieldParty, hud: FieldHUD) -> void:
	if party == null or party.main_character == null:
		return
	var active_character: FieldUnit = party.main_character
	var skills: Array = active_character.skills
	if skills.is_empty():
		hud.log_line("등록된 스킬이 없습니다. (CombatSkills 에 등록하면 [Q] 로 사용)", "시스템")
		hud.toast("스킬 슬롯 비어 있음", Color("#a8c8ff"))
		return
	var skill: Dictionary = CombatSkills.get_skill(str(skills[0]))
	if skill.is_empty():
		hud.log_line("미등록 스킬입니다: %s" % str(skills[0]), "시스템")
		return
	if not CombatSkills.is_attack(skill):
		hud.log_line("%s 사용! (버프형 스킬)" % skill.get("name", "스킬"), "전투")
		return
	var opponent: FieldUnit = active_character.attack_order
	if opponent == null:
		opponent = party.assigned_target
	if opponent == null:
		hud.log_line("%s: 대상이 없습니다. 몬스터를 우클릭하세요." % skill.get("name", "스킬"), "시스템")
		return
	var skill_reach: float = float(skill.get("range", 1)) * FieldRules.TILE_PX + FieldRules.REACH_PADDING
	if active_character.distance_to_unit(opponent) > skill_reach:
		hud.log_line("%s 사거리 밖입니다." % skill.get("name", "스킬"), "시스템")
		return
	party.resolve_skill(active_character, opponent, int(skill.get("power", 20)), str(skill.get("name", "스킬")))
