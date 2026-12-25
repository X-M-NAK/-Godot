class_name FieldMonster
extends FieldUnit

# ============================================================
#  필드 몬스터 (거상 스타일: 전투 화면 없이 필드에서 그대로 싸운다)
#  - 평소에는 자기 자리 근처를 어슬렁거린다
#  - 용병단이 어그로 범위 안에 들어오면 추격해서 사거리 안에서 공격한다
#  - 자기 자리에서 너무 멀어지면(리쉬) 포기하고 돌아간다
#  - 쓰러지면 일정 시간 뒤 원래 자리에서 다시 나타난다
# ============================================================

const AGGRO_RANGE := 200.0
const LEASH_RANGE := 360.0
const WANDER_RADIUS := 58.0
const CHASE_SPEED := 150.0
const RESPAWN_GRACE := 1.5

var info: Dictionary = {}
var combat_log_name := ""
var _wander_target := Vector2.ZERO
var _wander_timer := 0.0
var _respawn_left := 0.0
var _grace := 0.0
var _rng := RandomNumberGenerator.new()
var _mark: Label


func setup_monster(cfg: Dictionary, cell: Vector2i, texture: Texture2D) -> void:
	info = cfg.duplicate(true)
	combat_log_name = str(info.get("name", "몬스터"))
	# 무기 정보 구성 — 전투 기록에 "들개의 이빨!" 처럼 표시된다
	if not info.has("weapon"):
		info["weapon"] = {
			"name": str(info.get("weapon_name", "이빨")),
			"category": str(info.get("weapon_category", "claw")),
			"atk": int(info.get("atk", 5)),
			"range": int(info.get("range", 1)),
		}
	home = FieldData.cell_to_world(cell)
	position = home
	_rng.randomize()
	setup(info, texture, "enemy", false)
	if info.has("tint"):
		set_tint(info["tint"])
	attack_interval = FieldRules.MONSTER_ATTACK_INTERVAL
	_wander_target = home

	_mark = Label.new()
	_mark.text = "!"
	_mark.position = Vector2(-8.0, -104.0)
	_mark.size = Vector2(16.0, 20.0)
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark.add_theme_font_size_override("font_size", 18)
	_mark.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	_mark.visible = false
	add_child(_mark)


func _physics_process(delta: float) -> void:
	tick_cooldown(delta)

	if not alive:
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			_revive_at_home()
		return

	if paused:
		move_step(Vector2.ZERO, delta)
		return

	if _grace > 0.0:
		_grace -= delta
		move_step(Vector2.ZERO, delta)
		return

	var opponent := _pick_party_target()
	if _mark != null:
		_mark.visible = opponent != null

	if opponent != null:
		if distance_to_unit(opponent) > reach() * 0.8:
			move_step(opponent.position - position, delta, CHASE_SPEED)
		else:
			move_step(Vector2.ZERO, delta)
			if can_attack():
				start_cooldown()
				party_ref.resolve_attack(self, opponent)
		return

	_wander(delta)


func _pick_party_target() -> FieldUnit:
	if party_ref == null:
		return null
	if position.distance_to(home) > LEASH_RANGE:
		return null
	var nearest := party_ref.nearest_party_unit(position, AGGRO_RANGE)
	if nearest == null:
		return null
	return nearest


func _wander(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = _rng.randf_range(1.5, 3.4)
		var angle := _rng.randf_range(0.0, TAU)
		_wander_target = home + Vector2(cos(angle), sin(angle)) * _rng.randf_range(0.0, WANDER_RADIUS)

	var to_target := _wander_target - position
	if to_target.length() > 6.0:
		move_step(to_target, delta, 34.0)
	else:
		move_step(Vector2.ZERO, delta)


# 몬스터는 데이터에 적힌 공격력만큼 피해를 준다 (무기 보정 없음)
func attack_damage() -> int:
	return maxi(1, int(info.get("atk", atk)))


func set_down() -> void:
	super.set_down()
	_respawn_left = float(info.get("respawn", 15.0))
	if _mark != null:
		_mark.visible = false


func _revive_at_home() -> void:
	position = home
	velocity = Vector2.ZERO
	target = null
	_wander_target = home
	_grace = RESPAWN_GRACE
	revive_unit(max_hp)


func is_at_home() -> bool:
	return not alive and position.distance_to(home) < 4.0
