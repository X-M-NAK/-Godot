class_name FieldUnit
extends CharacterBody2D

# ============================================================
#  필드 위에서 실시간으로 싸우는 유닛 공통 기반
#  (용병단 = FieldFollower / 주인공 = FieldPlayer / 몬스터 = FieldMonster)
#  - 무기 사거리 규칙은 FieldRules 를 따른다
#  - 체력바·이름표·피격 플래시·쓰러짐/회복을 공통 제공
# ============================================================

signal defeated(unit: FieldUnit)

const HP_BAR_WIDTH := 46.0
const COLLISION_SIZE := Vector2(30.0, 16.0)

var unit_name := ""
var tex_key := ""
var side := "party" # "party" 또는 "enemy"
var hp := 10
var max_hp := 10
var mp := 20
var max_mp := 20
var atk := 0
var level := 1
var exp_points := 0
var weapon: Dictionary = {}
var skills: Array = []
var alive := true
var paused := false
var attack_interval := FieldRules.PARTY_ATTACK_INTERVAL
var cooldown := 0.0
var target: FieldUnit = null

# 유닛이 바라보는 방향 (대형을 이 방향 기준으로 회전시킬 때 쓴다)
# 기본값은 화면 아래(정면) 방향이다.
var facing_dir := Vector2(0.0, 1.0)

var party_ref: FieldParty = null
var home := Vector2.ZERO
var tint := Color(1.0, 1.0, 1.0)

# --- 명령/선택 (거상 스타일: 좌클릭·드래그로 고르고 우클릭으로 움직인다) ---
var selected := false
var move_order := Vector2.ZERO
var has_move_order := false
var path_points := PackedVector2Array()
var path_index := 0
var _stuck_time := 0.0
var attack_order: FieldUnit = null
var attack_mode: bool = true
var hold_position: bool = false
var last_attacker: FieldUnit = null
var _attacker_memory := 0.0

var _sprite: Sprite2D
var _label: Label
var _hp_bg: ColorRect
var _hp_fill: ColorRect
var _marker: Line2D
var _walk_time := 0.0
var _base_offset := Vector2(0.0, -28.0)
var _show_hp_always := true
var _show_nameplate := true
var _weapon_visual: FieldWeaponVisual
var _action_tween: Tween
var _acting: bool = false


func setup(cfg: Dictionary, texture: Texture2D, p_side: String, show_hp_always: bool) -> void:
	unit_name = str(cfg.get("name", "무명"))
	tex_key = str(cfg.get("tex_key", "hero"))
	side = p_side
	max_hp = int(cfg.get("max_hp", cfg.get("hp", 50)))
	hp = int(cfg.get("hp", max_hp))
	max_hp = maxi(max_hp, hp)
	max_mp = int(cfg.get("max_mp", 20))
	mp = clampi(int(cfg.get("mp", max_mp)), 0, max_mp)
	atk = int(cfg.get("atk", 5))
	level = int(cfg.get("level", 1))
	exp_points = int(cfg.get("exp", 0))
	weapon = (cfg.get("weapon", {}) as Dictionary).duplicate(true)
	if weapon.is_empty():
		weapon = {"name": "맨손", "category": "fist", "atk": maxi(1, atk), "range": 1}
	skills = (cfg.get("skills", []) as Array).duplicate()
	attack_interval = float(cfg.get("attack_interval", FieldRules.PARTY_ATTACK_INTERVAL))
	_show_hp_always = show_hp_always
	_show_nameplate = p_side == "enemy"

	# 이동/충돌 설정 (지형·건물과만 충돌한다)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2 if p_side == "party" else 4
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = COLLISION_SIZE
	shape.shape = rect
	shape.position = Vector2(0.0, -7.0)
	add_child(shape)

	var ground_shadow := Polygon2D.new()
	var shadow_points := PackedVector2Array()
	for point_index in range(20):
		var angle := TAU * float(point_index) / 20.0
		shadow_points.append(Vector2(cos(angle) * 18.0, sin(angle) * 7.0) + Vector2(0.0, -3.0))
	ground_shadow.polygon = shadow_points
	ground_shadow.color = Color(0.035, 0.045, 0.03, 0.42)
	ground_shadow.z_index = -1
	add_child(ground_shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.offset = _base_offset
	add_child(_sprite)
	_weapon_visual = FieldWeaponVisual.new()
	_weapon_visual.name = "WeaponVisual"
	_weapon_visual.position = Vector2(10.0, -30.0)
	_weapon_visual.z_index = 2
	add_child(_weapon_visual)
	_refresh_weapon_visual()

	_label = Label.new()
	_label.text = "%s Lv.%d" % [unit_name, level] if p_side == "enemy" else unit_name
	_label.visible = _show_nameplate
	_label.position = Vector2(-64.0, -80.0)
	_label.size = Vector2(128.0, 18.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override(
		"font_color", Color(1.0, 0.62, 0.58) if p_side == "enemy" else Color(0.68, 1.0, 0.74)
	)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_label.add_theme_color_override("font_outline_color", Color(0.035, 0.055, 0.045, 0.95))
	_label.add_theme_constant_override("outline_size", 2)
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)

	var bar := Node2D.new()
	bar.position = Vector2(0.0, -64.0)
	add_child(bar)
	_hp_bg = ColorRect.new()
	_hp_bg.color = Color(0.06, 0.08, 0.07, 0.8)
	_hp_bg.position = Vector2(-HP_BAR_WIDTH * 0.5, 0.0)
	_hp_bg.size = Vector2(HP_BAR_WIDTH, 5.0)
	_hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_hp_bg)
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color("#72d27c")
	_hp_fill.position = Vector2(-HP_BAR_WIDTH * 0.5 + 1.0, 1.0)
	_hp_fill.size = Vector2(HP_BAR_WIDTH - 2.0, 3.0)
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_hp_fill)

	update_hp_bar()


# ---------- 이동 ----------


func move_step(direction: Vector2, delta: float, speed: float = 210.0) -> void:
	if _sprite == null:
		return
	if direction.length() > 0.01:
		velocity = direction.normalized() * speed
		_walk_time += delta * 9.0
		_sprite.offset = _base_offset + Vector2(0.0, -absf(sin(_walk_time)) * 3.0)
		_sprite.flip_h = direction.x < 0.0
		if absf(direction.x) > 0.01:
			facing_dir = Vector2(signf(direction.x), facing_dir.y).normalized()
		if _weapon_visual != null:
			_weapon_visual.position.x = 10.0 if direction.x >= 0.0 else -10.0
	else:
		velocity = Vector2.ZERO
		_sprite.offset = _base_offset
		if not _acting:
			_idle_weapon_pose()
	_walk_time = fmod(_walk_time, TAU)
	move_and_slide()


func distance_to_unit(other: FieldUnit) -> float:
	if other == null or not is_instance_valid(other):
		return INF
	return position.distance_to(other.position)


# ---------- 무기/공격 ----------


func _weapon_category() -> String:
	var value: String = str(weapon.get("category", "one-handed sword"))
	if value == "sickle":
		return "sickle"
	return value


func _refresh_weapon_visual() -> void:
	if _weapon_visual == null:
		return
	_weapon_visual.setup(weapon)


func _idle_weapon_pose() -> void:
	if _weapon_visual == null or not alive:
		return
	match _weapon_category():
		"spear":
			_weapon_visual.position = Vector2(15.0, -35.0)
			_weapon_visual.rotation_degrees = -8.0
		"bow":
			_weapon_visual.position = Vector2(10.0, -39.0)
			_weapon_visual.rotation_degrees = -18.0
		"staff":
			_weapon_visual.position = Vector2(13.0, -39.0)
			_weapon_visual.rotation_degrees = -4.0
		"two-handed sword", "axe":
			_weapon_visual.position = Vector2(12.0, -31.0)
			_weapon_visual.rotation_degrees = 12.0
		"dagger":
			_weapon_visual.position = Vector2(10.0, -28.0)
			_weapon_visual.rotation_degrees = 16.0
		"whip":
			_weapon_visual.position = Vector2(12.0, -30.0)
			_weapon_visual.rotation_degrees = -12.0
		"sickle":
			_weapon_visual.position = Vector2(12.0, -30.0)
			_weapon_visual.rotation_degrees = 24.0
		_:
			_weapon_visual.position = Vector2(10.0, -30.0)
			_weapon_visual.rotation_degrees = 0.0


func play_attack_motion(target_position: Vector2) -> void:
	var toward: Vector2 = (target_position - global_position).normalized()
	var facing: float = 1.0 if toward.x >= 0.0 else -1.0
	_sprite.flip_h = facing < 0.0
	if toward.length() > 0.01:
		facing_dir = toward
	_acting = true
	_idle_weapon_pose()
	var start_position: Vector2 = _weapon_visual.position
	var start_rotation: float = _weapon_visual.rotation_degrees
	var lunge: Vector2 = Vector2(5.0 * facing, -1.0)
	var strike_rotation: float = -42.0 * facing
	var recovery_rotation: float = start_rotation
	match _weapon_category():
		"spear":
			lunge = Vector2(2.0 * facing, -4.0)
			strike_rotation = -72.0 * facing
		"bow":
			lunge = Vector2(-2.0 * facing, -2.0)
			strike_rotation = 18.0 * facing
		"axe":
			lunge = Vector2(7.0 * facing, 0.0)
			strike_rotation = -112.0 * facing
		"dagger":
			lunge = Vector2(9.0 * facing, -1.0)
			strike_rotation = -78.0 * facing
		"staff":
			lunge = Vector2(2.0 * facing, -3.0)
			strike_rotation = -50.0 * facing
		"sickle":
			lunge = Vector2(6.0 * facing, 1.0)
			strike_rotation = -130.0 * facing
		"whip":
			lunge = Vector2(-3.0 * facing, -2.0)
			strike_rotation = -150.0 * facing
		"two-handed sword":
			lunge = Vector2(8.0 * facing, 0.0)
			strike_rotation = -96.0 * facing
	_action_tween = create_tween()
	_action_tween.set_trans(Tween.TRANS_BACK)
	_action_tween.set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(_sprite, "position", lunge, 0.08)
	_action_tween.set_parallel(true)
	_action_tween.tween_property(_sprite, "rotation_degrees", 11.0 * facing, 0.09)
	_action_tween.tween_property(_weapon_visual, "position", start_position + lunge, 0.09)
	_action_tween.tween_property(_weapon_visual, "rotation_degrees", strike_rotation, 0.10)
	_action_tween.set_parallel(false)
	_action_tween.tween_interval(0.04)
	_action_tween.tween_property(_sprite, "position", Vector2.ZERO, 0.16)
	_action_tween.parallel().tween_property(_sprite, "rotation_degrees", 0.0, 0.16)
	_action_tween.tween_property(_weapon_visual, "position", start_position, 0.16)
	_action_tween.parallel().tween_property(_weapon_visual, "rotation_degrees", recovery_rotation, 0.16)
	_action_tween.tween_callback(_finish_attack_motion)


func _finish_attack_motion() -> void:
	_acting = false
	_idle_weapon_pose()


func play_hit_motion(attacker_position: Vector2) -> void:
	if _sprite == null or not alive:
		return
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.kill()
	_acting = true
	var away: Vector2 = (global_position - attacker_position).normalized()
	if away.length_squared() < 0.01:
		away = Vector2.UP
	var recoil: Vector2 = Vector2(away.x * 5.0, -2.0)
	var tilt: float = 9.0 if away.x >= 0.0 else -9.0
	match _weapon_category():
		"spear":
			recoil += Vector2(2.0, 0.0)
			tilt *= 0.65
		"bow":
			recoil += Vector2(0.0, -3.0)
			tilt *= 1.4
		"axe":
			recoil += Vector2(0.0, 2.0)
			tilt *= 1.35
		"dagger":
			recoil += Vector2(3.0, -1.0)
		"staff":
			recoil += Vector2(-2.0, -2.0)
			tilt *= 0.7
		"sickle":
			recoil += Vector2(2.0, 1.0)
			_sprite.scale = Vector2(0.94, 1.05)
		"whip":
			recoil += Vector2(-2.0, 0.0)
	_action_tween = create_tween()
	_action_tween.tween_property(_sprite, "position", recoil, 0.045)
	_action_tween.parallel().tween_property(_sprite, "rotation_degrees", tilt, 0.045)
	_action_tween.tween_property(_sprite, "position", Vector2.ZERO, 0.13)
	_action_tween.parallel().tween_property(_sprite, "rotation_degrees", 0.0, 0.13)
	_action_tween.tween_property(_sprite, "scale", Vector2.ONE, 0.08)
	_action_tween.tween_callback(_finish_hit_motion)


func _finish_hit_motion() -> void:
	_acting = false
	_idle_weapon_pose()


func reach() -> float:
	return FieldRules.weapon_reach(weapon)


func is_ranged() -> bool:
	return FieldRules.is_ranged(weapon)


func attack_damage() -> int:
	return FieldRules.attack_damage(atk, weapon)


func tick_cooldown(delta: float) -> void:
	if cooldown > 0.0:
		cooldown -= delta


func can_attack() -> bool:
	return alive and cooldown <= 0.0


func start_cooldown() -> void:
	cooldown = attack_interval


func in_reach(other: FieldUnit, ratio: float = 1.0) -> bool:
	return distance_to_unit(other) <= reach() * ratio


# ---------- 선택 표시 ----------


func _build_marker() -> void:
	_marker = Line2D.new()
	_marker.width = 2.0
	_marker.default_color = Color("#8ef0a0")
	_marker.closed = true
	_marker.z_index = -1
	var points := PackedVector2Array()
	for i in range(28):
		var angle := TAU * float(i) / 28.0
		points.append(Vector2(cos(angle) * 24.0, sin(angle) * 11.0) + Vector2(0.0, -4.0))
	_marker.points = points
	_marker.visible = false
	add_child(_marker)


func set_selected(value: bool, primary: bool = false) -> void:
	selected = value
	if _marker == null:
		return
	_marker.visible = value and alive
	if side == "party" and _label != null:
		_label.visible = value and alive
	if value:
		_marker.default_color = Color("#ffe08a") if primary else Color("#8ef0a0")
		_marker.width = 2.5 if primary else 2.0


# ---------- 명령 (거상 스타일: 우클릭으로 이동, 몬스터 우클릭으로 교전) ----------


func issue_move(point: Vector2, path: PackedVector2Array = PackedVector2Array()) -> void:
	hold_position = false
	home = point
	move_order = point
	has_move_order = true
	path_points = path
	path_index = 0
	_stuck_time = 0.0
	attack_order = null
	_attacker_memory = 0.0


func issue_attack(enemy: FieldUnit) -> void:
	if enemy == null or not enemy.alive:
		return
	hold_position = false
	attack_mode = true
	attack_order = enemy
	has_move_order = false
	path_points = PackedVector2Array()


func issue_stop() -> void:
	hold_position = true
	attack_mode = false
	has_move_order = false
	attack_order = null
	target = null
	velocity = Vector2.ZERO
	path_points = PackedVector2Array()
	path_index = 0


func issue_attack_move(point: Vector2, path: PackedVector2Array = PackedVector2Array()) -> void:
	hold_position = false
	home = point
	attack_mode = true
	attack_order = null
	last_attacker = null
	_attacker_memory = 0.0
	move_order = point
	has_move_order = true
	path_points = path
	path_index = 0
	_stuck_time = 0.0


func issue_move_only(point: Vector2, path: PackedVector2Array = PackedVector2Array()) -> void:
	hold_position = false
	home = point
	attack_mode = false
	attack_order = null
	last_attacker = null
	_attacker_memory = 0.0
	move_order = point
	has_move_order = true
	path_points = path
	path_index = 0
	_stuck_time = 0.0


func clear_orders() -> void:
	hold_position = false
	attack_mode = true
	has_move_order = false
	attack_order = null
	path_points = PackedVector2Array()
	path_index = 0
	_stuck_time = 0.0


func has_orders() -> bool:
	return has_move_order or (attack_order != null and is_instance_valid(attack_order))


# 명령을 받은 유닛의 행동: 공격 명령 → 반격 → 이동 명령 → 유휴 시 주변 자동 사냥
func command_step(delta: float, speed: float = FieldRules.UNIT_SPEED) -> void:
	if not alive or paused:
		move_step(Vector2.ZERO, delta)
		return
	if hold_position:
		velocity = Vector2.ZERO
		return

	tick_cooldown(delta)
	if _attacker_memory > 0.0:
		_attacker_memory -= delta

	if attack_order != null and is_instance_valid(attack_order) and attack_order.alive:
		_engage(attack_order, delta, speed)
		return

	if attack_mode and _attacker_memory > 0.0 and last_attacker != null and is_instance_valid(last_attacker) and last_attacker.alive:
		_engage(last_attacker, delta, speed)
		return

	if has_move_order:
		_follow_path(delta, speed)
		return
	if attack_mode and party_ref != null:
		var nearby := party_ref.nearest_monster_to(position, FieldRules.IDLE_ENGAGE_RANGE)
		if nearby != null:
			_engage(nearby, delta, speed)
			return

	move_step(Vector2.ZERO, delta)


func _engage(enemy: FieldUnit, delta: float, speed: float) -> void:
	if enemy == null or not is_instance_valid(enemy) or not enemy.alive:
		return
	if distance_to_unit(enemy) > reach() * 0.8:
		move_step(enemy.position - position, delta, speed)
		return
	move_step(Vector2.ZERO, delta)
	if can_attack() and party_ref != null:
		start_cooldown()
		play_attack_motion(enemy.global_position)
		party_ref.resolve_attack(self, enemy)


# A* 경로를 차례로 따라간다 (건물·나무를 돌아간다)
func _follow_path(delta: float, speed: float) -> void:
	while path_index < path_points.size():
		if path_points[path_index].distance_to(position) <= 14.0:
			path_index += 1
			continue
		break

	if path_index < path_points.size():
		var before := position
		move_step(path_points[path_index] - position, delta, speed)
		# 장애물에 걸려 거의 못 움직이면 이 경로점은 건너뛴다 (끼임 방지)
		if position.distance_to(before) < speed * delta * 0.3:
			_stuck_time += delta
			if _stuck_time > 0.35:
				_stuck_time = 0.0
				path_index += 1
		else:
			_stuck_time = 0.0
		return

	# 경로가 없거나 다 따라왔으면 마지막 지점으로 직선 이동
	if move_order.distance_to(position) > 8.0:
		var before := position
		move_step(move_order - position, delta, speed)
		if position.distance_to(before) < speed * delta * 0.3:
			_stuck_time += delta
			if _stuck_time > 1.2:
				# 끝내 막히면 명령을 포기한다 (영원히 밀어붙이지 않는다)
				has_move_order = false
				path_points = PackedVector2Array()
				path_index = 0
				_stuck_time = 0.0
		else:
			_stuck_time = 0.0
		return
	has_move_order = false
	path_points = PackedVector2Array()
	path_index = 0
	_stuck_time = 0.0
	move_step(Vector2.ZERO, delta)


# ---------- 피해 / 쓰러짐 ----------


func take_damage(amount: int, attacker: FieldUnit) -> bool:
	if not alive:
		return false
	hp = maxi(0, hp - amount)
	update_hp_bar()
	_flash()
	if attacker != null:
		play_hit_motion(attacker.global_position)
	if attacker != null and attacker.side == "enemy":
		last_attacker = attacker
		_attacker_memory = FieldRules.ATTACKER_MEMORY
	if hp == 0:
		set_down()
		return true
	return false


func heal(amount: int) -> void:
	if not alive or amount <= 0:
		return
	hp = clampi(hp + amount, 0, max_hp)
	update_hp_bar()


func set_down() -> void:
	alive = false
	hp = 0
	velocity = Vector2.ZERO
	cooldown = 0.0
	clear_orders()
	set_selected(false)
	update_hp_bar()
	set_physics_process(true)
	if _sprite != null:
		_sprite.offset = _base_offset
		_sprite.rotation_degrees = 84.0
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", Color(0.55, 0.55, 0.6, 0.5), 0.35)
	defeated.emit(self)


func revive_unit(value: int) -> void:
	alive = true
	hp = clampi(value, 1, max_hp)
	update_hp_bar()
	if _sprite != null:
		_sprite.rotation_degrees = 0.0
		_sprite.modulate = Color(tint.r, tint.g, tint.b, 0.0)
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", tint, 0.4)


func update_hp_bar() -> void:
	if _hp_fill == null:
		return
	var ratio := clampf(float(hp) / maxf(float(max_hp), 1.0), 0.0, 1.0)
	_hp_fill.size = Vector2(maxf((HP_BAR_WIDTH - 2.0) * ratio, 0.0), 3.0)
	_hp_fill.color = Color("#72d27c") if ratio > 0.35 else Color("#dc6c5a")
	var visible_now := _show_hp_always or hp < max_hp
	_hp_bg.visible = visible_now
	_hp_fill.visible = visible_now


func set_tint(color: Color) -> void:
	tint = color
	if _sprite != null:
		_sprite.modulate = tint


func _flash() -> void:
	if _sprite == null:
		return
	_sprite.modulate = Color(2.0, 1.7, 1.5, 1.0)
	var flash_tween: Tween = create_tween()
	flash_tween.tween_property(_sprite, "modulate", tint, 0.22)


func set_weapon(new_weapon: Dictionary) -> void:
	weapon = new_weapon.duplicate(true)
	_refresh_weapon_visual()
	_idle_weapon_pose()
