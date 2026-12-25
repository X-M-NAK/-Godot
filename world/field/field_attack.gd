class_name FieldAttack
extends RefCounted

# FieldParty가 판정과 피해를 소유한다. 이 스크립트는 명령 배포만 담당한다.
func order_attack(units: Array[FieldUnit], enemy: FieldUnit) -> void:
	if enemy == null or not enemy.alive:
		return
	for unit in units:
		if unit != null and unit.alive:
			unit.issue_attack(enemy)
