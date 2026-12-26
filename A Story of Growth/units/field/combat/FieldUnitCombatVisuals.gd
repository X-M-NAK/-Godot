class_name FieldUnitCombatVisuals
extends RefCounted

var unit: FieldUnit

func setup(owner_unit: FieldUnit) -> void:
	unit = owner_unit

func refresh_weapon_visual() -> void:
	if unit == null or unit._weapon_visual == null:
		return
	unit._weapon_visual.setup(unit.weapon)

func idle_weapon_pose() -> void:
	if unit == null or unit._weapon_visual == null or not unit.alive:
		return
	match str(unit.weapon.get("category", "one-handed sword")):
		"spear":
			unit._weapon_visual.position = Vector2(15.0, -35.0)
			unit._weapon_visual.rotation_degrees = -8.0
		"bow":
			unit._weapon_visual.position = Vector2(10.0, -39.0)
			unit._weapon_visual.rotation_degrees = -18.0
		"staff":
			unit._weapon_visual.position = Vector2(13.0, -39.0)
			unit._weapon_visual.rotation_degrees = -4.0
		"two-handed sword", "axe":
			unit._weapon_visual.position = Vector2(12.0, -31.0)
			unit._weapon_visual.rotation_degrees = 12.0
		"dagger":
			unit._weapon_visual.position = Vector2(10.0, -28.0)
			unit._weapon_visual.rotation_degrees = 16.0
		"whip":
			unit._weapon_visual.position = Vector2(12.0, -30.0)
			unit._weapon_visual.rotation_degrees = -12.0
		"sickle":
			unit._weapon_visual.position = Vector2(12.0, -30.0)
			unit._weapon_visual.rotation_degrees = 24.0
		_:
			unit._weapon_visual.position = Vector2(10.0, -30.0)
			unit._weapon_visual.rotation_degrees = 0.0

func play_attack_motion(target_position: Vector2) -> void:
	if unit == null or unit._sprite == null or unit._weapon_visual == null:
		return
	var toward: Vector2 = (target_position - unit.global_position).normalized()
	var facing: float = 1.0 if toward.x >= 0.0 else -1.0
	unit._sprite.flip_h = facing < 0.0
	if toward.length() > 0.01:
		unit.facing_dir = toward
	unit._acting = true
	idle_weapon_pose()
	var start_position: Vector2 = unit._weapon_visual.position
	var start_rotation: float = unit._weapon_visual.rotation_degrees
	var lunge: Vector2 = Vector2(5.0 * facing, -1.0)
	var strike_rotation: float = -42.0 * facing
	match str(unit.weapon.get("category", "one-handed sword")):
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
	unit._action_tween = unit.create_tween()
	unit._action_tween.set_trans(Tween.TRANS_BACK)
	unit._action_tween.set_ease(Tween.EASE_OUT)
	unit._action_tween.tween_property(unit._sprite, "position", lunge, 0.08)
	unit._action_tween.set_parallel(true)
	unit._action_tween.tween_property(unit._sprite, "rotation_degrees", 11.0 * facing, 0.09)
	unit._action_tween.tween_property(unit._weapon_visual, "position", start_position + lunge, 0.09)
	unit._action_tween.tween_property(unit._weapon_visual, "rotation_degrees", strike_rotation, 0.10)
	unit._action_tween.set_parallel(false)
	unit._action_tween.tween_interval(0.04)
	unit._action_tween.tween_property(unit._sprite, "position", Vector2.ZERO, 0.16)
	unit._action_tween.parallel().tween_property(unit._sprite, "rotation_degrees", 0.0, 0.16)
	unit._action_tween.tween_property(unit._weapon_visual, "position", start_position, 0.16)
	unit._action_tween.parallel().tween_property(unit._weapon_visual, "rotation_degrees", start_rotation, 0.16)
	unit._action_tween.tween_callback(finish_attack_motion)

func finish_attack_motion() -> void:
	if unit == null:
		return
	unit._acting = false
	idle_weapon_pose()

func play_hit_motion(attacker_position: Vector2) -> void:
	if unit == null or unit._sprite == null or not unit.alive:
		return
	if unit._action_tween != null and unit._action_tween.is_valid():
		unit._action_tween.kill()
	unit._acting = true
	var away: Vector2 = (unit.global_position - attacker_position).normalized()
	if away.length_squared() < 0.01:
		away = Vector2.UP
	var recoil: Vector2 = Vector2(away.x * 5.0, -2.0)
	var tilt: float = 9.0 if away.x >= 0.0 else -9.0
	match str(unit.weapon.get("category", "one-handed sword")):
		"spear":
			recoil += Vector2(2.0, 0.0)
			tilt *= 0.65
		"bow":
			recoil += Vector2(0.0, -3.0)
			tilt *= 1.4
		"axe":
			recoil += Vector2(0.0, 2.0)
			tilt *= 1.35
		"dagger": recoil += Vector2(3.0, -1.0)
		"staff":
			recoil += Vector2(-2.0, -2.0)
			tilt *= 0.7
		"sickle":
			recoil += Vector2(2.0, 1.0)
			unit._sprite.scale = Vector2(0.94, 1.05)
		"whip": recoil += Vector2(-2.0, 0.0)
	unit._action_tween = unit.create_tween()
	unit._action_tween.tween_property(unit._sprite, "position", recoil, 0.045)
	unit._action_tween.parallel().tween_property(unit._sprite, "rotation_degrees", tilt, 0.045)
	unit._action_tween.tween_property(unit._sprite, "position", Vector2.ZERO, 0.13)
	unit._action_tween.parallel().tween_property(unit._sprite, "rotation_degrees", 0.0, 0.13)
	unit._action_tween.tween_property(unit._sprite, "scale", Vector2.ONE, 0.08)
	unit._action_tween.tween_callback(finish_hit_motion)

func finish_hit_motion() -> void:
	if unit == null:
		return
	unit._acting = false
	idle_weapon_pose()
