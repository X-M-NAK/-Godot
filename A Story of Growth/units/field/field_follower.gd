class_name FieldFollower
extends FieldUnit

# ============================================================
#  동행 용병 (거상의 용병단)
#  - 주인공과 똑같이 좌클릭으로 골라 우클릭으로 명령을 내린다
#  - 전투불능이 되면 일정 시간 뒤 자력으로 일어난다 (여관/물약으로 즉시 회복)
# ============================================================

var down_recover_left := 0.0

# 선택된 캐릭터(주인공)와 이 거리 이상 벌어지고 이동 명령도 없으면
# 맵에 끼인 것으로 보고 자동으로 주인공 옆으로 순간이동한다.
const TELEPORT_DISTANCE := 340.0
# 순간이동 목표가 다른 동료와 겹치지 않도록 벌리는 간격(px)
const TELEPORT_SPACING := 46.0
# 순간이동 직후 같은 프레임에 연속 발동하지 않도록 두는 최소 간격(초)
const TELEPORT_COOLDOWN := 1.0
var _teleport_cooldown_left := 0.0
var _teleport_slot := 0

func setup_follower(cfg: Dictionary, texture: Texture2D, _slot: int = 0) -> void:
	setup(cfg, texture, "party", true)
	move_order = position


func _physics_process(delta: float) -> void:
	if not alive:
		move_step(Vector2.ZERO, delta)
		down_recover_left -= delta
		if down_recover_left <= 0.0:
			revive_unit(maxi(1, floori(float(max_hp) * 0.35)))
		return

	if _teleport_cooldown_left > 0.0:
		_teleport_cooldown_left -= delta

	# 이동 명령도 없고 홀드도 아닌데 주인공과 너무 멀어져 있으면(맵에 끼임 등)
	# 스스로 주인공 옆으로 순간이동해 대열에 복귀한다.
	if _should_teleport_to_main():
		_teleport_next_to_main()
		return

	command_step(delta, FieldRules.UNIT_SPEED)


func set_down() -> void:
	super.set_down()
	down_recover_left = FieldRules.PARTY_DOWN_RECOVER


# 순간이동 발동 조건: 살아있고, 홀드·이동 명령·교전 명령이 없으며,
# 선택된 캐릭터와 TELEPORT_DISTANCE 보다 멀리 떨어져 있을 때.
func _should_teleport_to_main() -> bool:
	if not alive or hold_position or _teleport_cooldown_left > 0.0:
		return false
	if party_ref != null and party_ref.camera_locked:
		return false
	if has_move_order:
		return false
	if attack_order != null and is_instance_valid(attack_order):
		return false
	var main_unit: FieldUnit = _main_character()
	if main_unit == null or main_unit == self or not main_unit.alive:
		return false
	return position.distance_to(main_unit.position) > TELEPORT_DISTANCE


# 선택된 캐릭터를 반환한다 (없으면 주인공 leader 로 대체)
func _main_character() -> FieldUnit:
	if party_ref == null:
		return null
	if party_ref.main_character != null:
		return party_ref.main_character
	return party_ref.leader


# 주인공 옆 빈 자리를 계산해 그 자리로 즉시 이동시킨다.
func _teleport_next_to_main() -> void:
	var main_unit: FieldUnit = _main_character()
	if main_unit == null:
		return
	var destination_point: Vector2 =  _teleport_destination(main_unit)
	global_position = destination_point
	home = destination_point
	move_order = destination_point
	velocity = Vector2.ZERO
	_teleport_cooldown_left = TELEPORT_COOLDOWN
	if party_ref != null:
		party_ref.show_order_mark(destination_point, Color(0.56, 0.94, 0.63, 0.9))


# 주인공 위치를 기준으로, 다른 동료들과 겹치지 않는 빈 자리를 고른다.
func _teleport_destination(main_unit: FieldUnit) -> Vector2:
	var slots: Array[Vector2] = [
		Vector2(0.0, 54.0),
		Vector2(-TELEPORT_SPACING, 54.0),
		Vector2(TELEPORT_SPACING, 54.0),
		Vector2(-TELEPORT_SPACING * 2.0, 54.0),
		Vector2(TELEPORT_SPACING * 2.0, 54.0),
	]
	var base: Vector2 = main_unit.position
	# 다른 동료가 이미 차지한 자리는 피해 다음 빈 자리를 쓴다.
	for offset in slots:
		var candidate: Vector2 = base + offset
		if _is_slot_free(candidate):
			return candidate
	# 모두 차 있으면 순번을 돌려 가며 배치한다.
	_teleport_slot = (_teleport_slot + 1) % slots.size()
	return base + slots[_teleport_slot]


# 후보 자리 주변에 다른 파티원이 이미 서 있는지 검사한다.
func _is_slot_free(candidate: Vector2) -> bool:
	if party_ref == null:
		return true
	for member in party_ref.members():
		if member == self or not is_instance_valid(member) or not member.alive:
			continue
		if candidate.distance_to(member.position) < TELEPORT_SPACING * 0.7:
			return false
	return true
