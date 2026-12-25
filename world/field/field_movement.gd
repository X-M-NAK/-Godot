class_name FieldMovement
extends RefCounted

# 명령받은 위치를 유닛의 idle 기준점으로 보존하고, 경로 이동을 발행한다.
func issue_move(unit: FieldUnit, point: Vector2, path: PackedVector2Array, attack_move: bool) -> void:
	if unit == null or not unit.alive:
		return
	if attack_move:
		unit.issue_attack_move(point, path)
	else:
		unit.issue_move_only(point, path)
	unit.home = point
