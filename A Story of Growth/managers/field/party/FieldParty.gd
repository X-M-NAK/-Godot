class_name FieldParty
extends Node2D

# ============================================================
#  용병단 매니저 (거상 스타일 실시간 필드 전투의 중심)
#  - 주인공 + 동행 용병들의 전투 판정, 피해 숫자/이펙트
#  - 몬스터 처치 시 경험치·골드·의뢰 진행
#  - 골드/물약/용병 영입 등 마을 NPC들이 쓰는 재화 관리
# ============================================================

signal gold_changed(value: int)
signal potion_changed(value: int)
signal active_members_changed(members: Array)

const COMBAT_EFFECTS_SCRIPT = preload("res://A Story of Growth/managers/field/combat/FieldCombatEffects.gd")
const CHASE_LIMIT := 520.0 # 지정 대상이 이보다 멀면 추격 포기
const FORMATION_SPACING := 48.0

var leader: FieldPlayer = null
var main_character: FieldUnit = null
var followers: Array[FieldFollower] = []
var monsters: Array[FieldMonster] = []
var active_member_names: Array[String] = []
var movement_order_enabled: bool = true
var camera_locked: bool = false
var formation_zones: Dictionary = {}

var assigned_target: FieldMonster = null
var gold := 500
var potions := {"small": 0, "big": 0}
var exp_distribution_mode: String = ExpSystem.EXP_DISTRIBUTION_EQUAL
var kills := 0
var quest: Dictionary = {}
var stored_weapons: Array = []

var textures: Dictionary = {}
var hud: FieldHUD = null
var world: Node2D = null # 유닛을 붙일 부모 (Entities)
var terrain: FieldTerrain = null
var paused := false

var _effect_layer: Node2D
var _combat_effects: FieldCombatEffects
var _damage_contributions: Dictionary = {}
var desired_member_count: int = 1


func setup(
	p_world: Node2D,
	p_hud: FieldHUD,
	p_textures: Dictionary,
	_party_cfg: Array,
	starting_gold: int
) -> void:
	world = p_world
	hud = p_hud
	textures = p_textures
	gold = starting_gold

	_effect_layer = Node2D.new()
	_effect_layer.name = "CombatEffects"
	_effect_layer.z_index = 60
	world.add_child(_effect_layer)
	_combat_effects = COMBAT_EFFECTS_SCRIPT.new()
	_combat_effects.setup(_effect_layer, self)


# 용병단 구성: 0번은 주인공(씬에 있는 노드), 나머지는 새로 만들어 붙인다
func build_party(leader_node: FieldPlayer, party_cfg: Array) -> void:
	leader = leader_node
	leader.party_ref = self
	leader.home = leader.position
	var leader_cfg: Dictionary = party_cfg[0].duplicate(true)
	leader_cfg["race_id"] = "human"
	leader_cfg["stats"] = RaceData.get_race_base_stats("human")
	leader.setup_leader(leader_cfg, textures.get(str(leader_cfg.get("tex_key", "hero"))))
	leader.set_meta("character_name", str(leader_cfg.get("character_name", leader.unit_name)))
	leader.set_meta("job_name", str(leader_cfg.get("job", "무직")))
	leader.set_meta("owned_jobs", {str(leader_cfg.get("job", "무직")): 1} if str(leader_cfg.get("job", "무직")) != "무직" else {})
	leader.set_meta("race_id", "human")
	leader.set_meta("job_slots", int(leader_cfg.get("job_slots", 3)))
	leader.set_meta("race_name", str(RaceData.get_race(str(leader.get_meta("race_id"))).get("name", "인간")))
	main_character = leader

	followers.clear()
	desired_member_count = FieldData.MAX_PARTY
	for i in range(1, 1):
		var cfg: Dictionary = party_cfg[i]
		var member := FieldFollower.new()
		member.party_ref = self
		world.add_child(member)
		# 시작 대형: 주인공 뒤쪽에 흩어 놓는다 (이후에는 각자 명령을 받아 움직인다)
		var slot := i - 1
		var col := slot % 3
		var row := floori(float(slot) / 3.0)
		member.position = leader.position + Vector2(
			(float(col) - 1.0) * 46.0, 46.0 + float(row) * 42.0
		)
		member.home = member.position
		member.setup_follower(cfg, textures.get(str(cfg.get("tex_key", "hero"))), slot)
		member.set_meta("character_name", str(cfg.get("character_name", member.unit_name)))
		member.set_meta("job_name", str(cfg.get("job", "무직")))
		member.set_meta("owned_jobs", {str(cfg.get("job", "무직")): 1} if str(cfg.get("job", "무직")) != "무직" else {})
		member.set_meta("race_id", str(cfg.get("race_id", RaceData.pick_random_common_race_id())))
		member.set_meta("race_name", str(RaceData.get_race(str(member.get_meta("race_id"))).get("name", "인간")))
		member.set_meta("job_slots", int(cfg.get("job_slots", 3)))
		member.set_tint(_tint_for(i))
		member.show()
		member.defeated.connect(_on_member_downed)
		followers.append(member)


# 클릭한 명령 지점 표시 (잠깐 나타났다 사라진다)
func show_order_mark(point: Vector2, color: Color) -> void:
	if _effect_layer == null:
		return
	var mark := Line2D.new()
	mark.width = 2.5
	mark.default_color = color
	mark.closed = true
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		points.append(Vector2(cos(angle) * 20.0, sin(angle) * 9.0))
	mark.points = points
	mark.position = point
	_effect_layer.add_child(mark)
	var tween := create_tween()
	tween.tween_property(mark, "modulate:a", 0.0, 0.7)
	tween.tween_callback(mark.queue_free)


# 가장 가까운 용병단원 (NPC 대화 거리 판정 등)
func nearest_member_to(point: Vector2, max_distance: float = 100000.0) -> FieldUnit:
	var best: FieldUnit = null
	var best_distance := max_distance
	for member in active_members():
		var distance := member.position.distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = member
	return best


func spawn_monsters(spawn_list: Array, types: Dictionary) -> void:
	for entry in spawn_list:
		var cell: Vector2i = entry["cell"]
		var type_key := str(entry["type"])
		if not types.has(type_key):
			continue
		if terrain != null and not terrain.is_walkable(cell):
			push_warning("[필드] 몬스터 스폰 지점 %s 는 이동 불가 지형입니다." % str(cell))
			continue
		var cfg: Dictionary = (types[type_key] as Dictionary).duplicate(true)
		cfg["level"] = int(cfg.get("level", 1))
		var monster := FieldMonster.new()
		monster.party_ref = self
		world.add_child(monster)
		monster.setup_monster(cfg, cell, textures.get(str(cfg.get("tex_key", "cat"))))
		monster.defeated.connect(_on_monster_defeated)
		monsters.append(monster)


func set_main_character(unit: FieldUnit) -> void:
	if unit == null or not unit.alive or not members().has(unit):
		return
	main_character = unit


func reposition_followers(new_leader: FieldUnit) -> void:
	if new_leader == null:
		return
	var active_units: Array[FieldUnit] = active_members()
	var slot_index: int = 0
	for member in active_units:
		if member == new_leader or not member.alive:
			continue
		var col: int = slot_index % 3
		var row: int = floori(float(slot_index) / 3.0)
		var behind: Vector2 = Vector2(0.0, 54.0)
		var target: Vector2 = new_leader.position + behind + Vector2((float(col) - 1.0) * 48.0, float(row) * 38.0)
		member.issue_move(target)
		slot_index += 1


# ---------- 대형(Formation) ----------
# 대형 오프셋은 화면 기준(오른쪽 +x, 아래 +y)으로 편집되며, 적용할 때는
# 지휘관(주인공)이 바라보는 방향으로 회전시켜 각 용병의 목표 지점을 정한다.
# offsets: 구성원 순서대로의 Vector2 배열. 첫 번째(0번)는 지휘관 자신의 자리다.
func apply_formation(offsets: Array, move_now: bool = true) -> void:
	var active_members_list: Array[FieldUnit] = active_members()
	var anchor: FieldUnit = main_character if main_character != null else (active_members_list[0] if not active_members_list.is_empty() else null)
	if anchor == null:
		return
	var facing: Vector2 = anchor.facing_dir
	if facing.length() < 0.01:
		facing = Vector2(0.0, 1.0)
	facing = facing.normalized()
	# 화면 아래(정면) 방향을 캐릭터가 바라보는 방향으로 돌리는 회전각
	var angle: float = atan2(-facing.x, facing.y)
	# 전투 중이 아닌 용병도 홈 좌표를 갱신해 즉시 진형을 유지한다.
	for index in range(active_members_list.size()):
		var member: FieldUnit = active_members_list[index]
		if not member.alive:
			continue
		var offset: Vector2 = Vector2.ZERO
		if index < offsets.size():
			offset = offsets[index]
		var target: Vector2 = anchor.position + offset.rotated(angle)
		member.home = target
		if move_now:
			member.issue_move(target)


# 대형 미적용 / 기존 흩어짐 배치로 되돌린다
func reset_formation() -> void:
	for follower in followers:
		if follower.alive:
			follower.home = follower.position

func member_index(unit: FieldUnit) -> int:
	return members().find(unit)


func reorder_follower(source: FieldUnit, target: FieldUnit, insert_after: bool) -> bool:
	var source_follower: FieldFollower = source as FieldFollower
	var target_follower: FieldFollower = target as FieldFollower
	if source_follower == null or target_follower == null or source_follower == target_follower:
		return false
	var source_index: int = followers.find(source_follower)
	var target_index: int = followers.find(target_follower)
	if source_index < 0 or target_index < 0:
		return false

	var insert_index: int = target_index + (1 if insert_after else 0)
	followers.remove_at(source_index)
	if source_index < insert_index:
		insert_index -= 1
	insert_index = clampi(insert_index, 0, followers.size())
	if insert_index == source_index:
		followers.insert(source_index, source_follower)
		return false
	followers.insert(insert_index, source_follower)
	active_members_changed.emit(active_members())
	return true


func move_follower(unit: FieldUnit, direction: int) -> bool:
	var follower: FieldFollower = unit as FieldFollower
	if follower == null or abs(direction) != 1:
		return false
	var index: int = followers.find(follower)
	var target_index: int = index + direction
	if index < 0 or target_index < 0 or target_index >= followers.size():
		return false
	return reorder_follower(follower, followers[target_index], direction > 0)


func set_follower_order(ordered_names: Array[String]) -> void:
	if ordered_names.is_empty() or followers.size() < 2:
		return
	var reordered: Array[FieldFollower] = []
	for unit_name in ordered_names:
		for follower in followers:
			if follower.unit_name == unit_name and not reordered.has(follower):
				reordered.append(follower)
				break
	for follower in followers:
		if not reordered.has(follower):
			reordered.append(follower)
	followers = reordered


func members() -> Array[FieldUnit]:
	var result: Array[FieldUnit] = []
	if leader != null:
		result.append(leader)
	for follower in followers:
		result.append(follower)
	return result

func active_members() -> Array[FieldUnit]:
	var result: Array[FieldUnit] = []
	for unit in members():
		if movement_order_enabled or active_member_names.has(unit.unit_name):
			result.append(unit)
	return result

func set_formation_zones(zones: Dictionary) -> void:
	formation_zones = zones.duplicate(true)

func formation_zone(unit: FieldUnit) -> String:
	return str(formation_zones.get(unit.unit_name, "중앙"))

func apply_saved_formation() -> void:
	var active: Array[FieldUnit] = active_members()
	if active.is_empty():
		return
	var anchor_unit: FieldUnit = main_character if active.has(main_character) else active[0]
	var forward: Vector2 = anchor_unit.facing_dir.normalized()
	if forward.length() < 0.01:
		forward = Vector2(0.0, 1.0)
	var side: Vector2 = Vector2(-forward.y, forward.x)
	var zones: Dictionary = {"전방": [], "중앙": [], "후방": []}
	for member in active:
		if member == anchor_unit or not member.alive:
			continue
		var zone: String = formation_zone(member)
		if not zones.has(zone):
			zone = "중앙"
		(zones[zone] as Array).append(member)
	for zone in ["전방", "중앙", "후방"]:
		var zone_members: Array = zones[zone]
		var count: int = zone_members.size()
		for index in range(count):
			var lateral_index: float
			if zone == "중앙":
				var row: float = floorf(float(index) / 2.0) + 1.0
				lateral_index = -row if index % 2 == 0 else row
			else:
				lateral_index = float(index) - float(count - 1) * 0.5
			var depth: float = (
				FORMATION_SPACING if zone == "전방"
				else -FORMATION_SPACING if zone == "후방"
				else 0.0
			)
			var member: FieldUnit = zone_members[index] as FieldUnit
			var destination: Vector2 = (
				anchor_unit.position
				+ forward * depth
				+ side * lateral_index * FORMATION_SPACING
			)
			member.home = destination


func set_active_members(units: Array[FieldUnit]) -> void:
	desired_member_count = mini(FieldData.MAX_PARTY, maxi(desired_member_count, units.size()))
	var previously_active: Array[String] = active_member_names.duplicate()
	active_member_names.clear()
	movement_order_enabled = false
	for unit in units:
		if active_member_names.size() >= 5:
			break
		if unit != null and members().has(unit):
			active_member_names.append(unit.unit_name)
	if leader != null and not active_member_names.has(leader.unit_name):
		if active_member_names.size() >= 5:
			active_member_names.pop_back()
		active_member_names.push_front(leader.unit_name)
	active_members_changed.emit(active_members())
	for follower in followers:
		var now_active: bool = active_member_names.has(follower.unit_name)
		follower.visible = now_active
		if now_active and not previously_active.has(follower.unit_name):
			formation_zones[follower.unit_name] = "중앙"
	apply_saved_formation()


func expel_member(member: FieldUnit) -> bool:
	var follower: FieldFollower = member as FieldFollower
	if follower == null or not followers.has(follower):
		return false
	if active_member_names.has(follower.unit_name):
		active_member_names.erase(follower.unit_name)
	followers.erase(follower)
	formation_zones.erase(follower.unit_name)
	follower.queue_free()
	active_members_changed.emit(active_members())
	if hud != null:
		hud.refresh()
	return true


func recruit_member(cfg: Dictionary) -> FieldFollower:
	if not cfg.has("race_id"):
		cfg["race_id"] = RaceData.pick_random_common_race_id()
	if not cfg.has("job_slots"):
		cfg["job_slots"] = 3
	if not cfg.has("stats") or (cfg.get("stats", {}) as Dictionary).is_empty():
		cfg["stats"] = RaceData.get_race_base_stats(str(cfg.get("race_id", "human")))
	if members().size() >= desired_member_count:
		desired_member_count = mini(FieldData.MAX_PARTY, desired_member_count + 1)
	var member := FieldFollower.new()
	member.party_ref = self
	world.add_child(member)
	if leader != null:
		member.position = leader.position + Vector2(-42.0 if followers.size() % 2 == 0 else 42.0, 46.0)
	member.home = member.position
	member.setup_follower(cfg, textures.get(str(cfg.get("tex_key", "hero"))), followers.size())
	member.set_meta("character_name", str(cfg.get("character_name", member.unit_name)))
	member.set_meta("job_name", str(cfg.get("job", "무직")))
	var owned_job_names: PackedStringArray = PackedStringArray()
	member.set_meta("base_stats", (cfg.get("base_stats", member.stats) as Dictionary).duplicate(true))
	member.set_meta("bonus_points_spent", int(cfg.get("bonus_points_spent", 0)))
	var configured_jobs: Dictionary = cfg.get("owned_jobs", {})
	if configured_jobs.is_empty() and str(cfg.get("job", "무직")) != "무직":
		configured_jobs[str(cfg.get("job", "무직"))] = 1
	member.set_meta("owned_jobs", configured_jobs.duplicate(true))
	for job_id_variant in configured_jobs.keys():
		owned_job_names.append(str(JobData.get_job(str(job_id_variant)).get("name", str(job_id_variant))))
	if not owned_job_names.is_empty():
		member.set_meta("job_name", " / ".join(owned_job_names))
	member.set_meta("race_id", str(cfg.get("race_id", RaceData.pick_random_common_race_id())))
	member.set_meta("race_name", str(RaceData.get_race(str(member.get_meta("race_id"))).get("name", "인간")))
	member.set_meta("job_slots", int(cfg.get("job_slots", 3)))
	member.set_meta("bonus_points", int(cfg.get("bonus_points", 0)))
	member.set_meta("spent_bonus_stats", (cfg.get("spent_bonus_stats", {}) as Dictionary).duplicate(true))
	member.show()
	member.defeated.connect(_on_member_downed)
	member.set_tint(_tint_for(followers.size() + 1))
	followers.append(member)
	member.visible = active_member_names.is_empty() or active_member_names.has(member.unit_name)
	if hud != null:
		hud.refresh()
	return member


func _tint_for(index: int) -> Color:
	var palette := [
		Color(1.0, 1.0, 1.0),
		Color(0.86, 0.95, 1.15),
		Color(1.12, 0.96, 0.9),
		Color(0.95, 1.12, 0.95),
		Color(1.1, 1.0, 1.18),
	]
	return palette[index % palette.size()]


# ---------- 교전 대상 ----------


func set_target(monster: FieldMonster) -> void:
	if monster == null or not monster.alive:
		release_target()
		return
	assigned_target = monster
	if hud != null:
		hud.log_line("교전! %s 을(를) 공격합니다." % monster.combat_log_name, "전투")


func set_exp_distribution_mode(mode: String) -> bool:
	if mode not in [
		ExpSystem.EXP_DISTRIBUTION_EQUAL,
		ExpSystem.EXP_DISTRIBUTION_CONTRIBUTION,
	]:
		push_warning("[경험치] 알 수 없는 분배 방식입니다: %s" % mode)
		return false
	exp_distribution_mode = mode
	return true


func release_target() -> void:
	assigned_target = null


func _process(_delta: float) -> void:
	if assigned_target != null:
		if not is_instance_valid(assigned_target) or not assigned_target.alive:
			assigned_target = null
		elif leader != null and leader.position.distance_to(assigned_target.position) > CHASE_LIMIT:
			assigned_target = null


func nearest_monster_to(point: Vector2, radius: float) -> FieldMonster:
	var best: FieldMonster = null
	var best_distance := radius
	for monster in monsters:
		if not is_instance_valid(monster) or not monster.alive:
			continue
		var distance := point.distance_to(monster.position)
		if distance < best_distance:
			best_distance = distance
			best = monster
	return best


func nearest_party_unit(point: Vector2, radius: float) -> FieldUnit:
	var best: FieldUnit = null
	var best_distance := radius
	for member in members():
		if not member.alive:
			continue
		var distance := point.distance_to(member.position)
		if distance < best_distance:
			best_distance = distance
			best = member
	return best


# ---------- 전투 판정 ----------


func resolve_attack(attacker: FieldUnit, defender: FieldUnit) -> void:
	if attacker == null or defender == null:
		return
	if not attacker.alive or not defender.alive:
		return

	var damage := attacker.attack_damage()
	var actual_damage := _apply_damage(attacker, defender, damage)
	if actual_damage <= 0:
		return

	if hud != null:
		hud.log_line(
			"%s의 %s! %s에게 %d 피해"
			% [attacker.unit_name, attacker.weapon.get("name", "공격"), defender.unit_name, actual_damage],
			"전투"
		)


func resolve_skill(caster: FieldUnit, defender: FieldUnit, power: int, skill_name: String) -> void:
	if caster == null or defender == null or not caster.alive or not defender.alive:
		return
	var actual_damage := _apply_damage(caster, defender, power)
	if actual_damage <= 0:
		return
	if hud != null:
		hud.log_line(
			"%s의 %s! %s에게 %d 피해" % [caster.unit_name, skill_name, defender.unit_name, actual_damage],
			"전투"
		)


func _apply_damage(attacker: FieldUnit, defender: FieldUnit, amount: int) -> int:
	var actual_damage: int = mini(maxi(amount, 0), defender.hp)
	if actual_damage <= 0:
		return 0
	_record_damage_contribution(attacker, defender, actual_damage)
	_show_attack_effect(attacker, defender)
	_show_damage_number(defender, actual_damage)
	defender.take_damage(actual_damage, attacker)
	return actual_damage


func _record_damage_contribution(attacker: FieldUnit, defender: FieldUnit, damage: int) -> void:
	var monster := defender as FieldMonster
	if monster == null or attacker.side != "party" or not members().has(attacker):
		return
	var monster_id: int = monster.get_instance_id()
	var contributions: Dictionary = _damage_contributions.get(monster_id, {})
	var attacker_id: int = attacker.get_instance_id()
	contributions[attacker_id] = int(contributions.get(attacker_id, 0)) + damage
	_damage_contributions[monster_id] = contributions


func _show_attack_effect(attacker: FieldUnit, defender: FieldUnit) -> void:
	if _combat_effects != null:
		_combat_effects.show_attack(attacker, defender)


func _show_damage_number(unit: FieldUnit, damage: int) -> void:
	if _combat_effects != null:
		_combat_effects.show_damage_number(unit, damage)


# ---------- 처치 / 전투불능 ----------


func _on_monster_defeated(unit: FieldUnit) -> void:
	var monster := unit as FieldMonster
	if monster == null:
		return
	kills += 1
	var exp_gain := int(monster.info.get("exp", 0))
	var gold_gain := int(monster.info.get("gold", 0))
	add_gold(gold_gain)

	var leveled: PackedStringArray = PackedStringArray()
	var distributed_exp := _distribute_monster_exp(monster, exp_gain, leveled)
	if exp_gain > 0 and hud != null and distributed_exp > 0:
		hud.log_line("경험치 +%d 획득" % distributed_exp, "시스템")

	_update_quest(monster.combat_log_name)

	if hud != null:
		hud.log_line(
			"%s 처치! 골드 +%d" % [monster.combat_log_name, gold_gain],
			"시스템"
		)
		hud.toast("경험치 +%d    골드 +%d G" % [distributed_exp, gold_gain])
		if not leveled.is_empty():
			hud.log_line("레벨 업! %s" % ", ".join(leveled), "시스템")
		hud.refresh()

	if assigned_target == monster:
		assigned_target = null


func _eligible_exp_members() -> Array[FieldUnit]:
	var eligible: Array[FieldUnit] = []
	for member in members():
		if member == null or not is_instance_valid(member) or not member.alive:
			continue
		var owned_jobs: Dictionary = member.get_meta("owned_jobs", {})
		if not ExpSystem.can_gain_char_exp(member.level, member.exp_points, owned_jobs):
			continue
		eligible.append(member)
	return eligible


func _distribute_monster_exp(
	monster: FieldMonster, exp_gain: int, _leveled: PackedStringArray
) -> int:
	var monster_id: int = monster.get_instance_id()
	var contributions: Dictionary = _damage_contributions.get(monster_id, {})
	_damage_contributions.erase(monster_id)
	if exp_gain <= 0:
		return 0

	var eligible := _eligible_exp_members()
	if eligible.is_empty():
		return 0

	var shares: Dictionary = {}
	if exp_distribution_mode == ExpSystem.EXP_DISTRIBUTION_EQUAL:
		var equal_share: int = floori(float(exp_gain) / float(eligible.size()))
		for member in eligible:
			shares[member.get_instance_id()] = equal_share
	else:
		shares = _contribution_exp_shares(eligible, contributions, exp_gain)

	var distributed := 0
	for member in eligible:
		var share: int = int(shares.get(member.get_instance_id(), 0))
		distributed += _grant_member_exp(member, share, _leveled)
	return distributed


func _contribution_exp_shares(
	eligible: Array[FieldUnit], contributions: Dictionary, exp_gain: int
) -> Dictionary:
	var participants: Array[Dictionary] = []
	var total_damage := 0
	for member in eligible:
		var damage: int = int(contributions.get(member.get_instance_id(), 0))
		if damage <= 0:
			continue
		participants.append({"member_id": member.get_instance_id(), "damage": damage})
		total_damage += damage
	if total_damage <= 0:
		return {}

	var shares: Dictionary = {}
	for participant in participants:
		var numerator: int = exp_gain * int(participant["damage"])
		shares[int(participant["member_id"])] = floori(float(numerator) / float(total_damage))
	return shares


func _grant_member_exp(member: FieldUnit, amount: int, _leveled: PackedStringArray) -> int:
	var owned_jobs: Dictionary = member.get_meta("owned_jobs", {})
	var current_cap: int = ExpSystem.get_max_exp_cap(member.level, owned_jobs)
	if amount <= 0 or not ExpSystem.can_gain_char_exp(member.level, member.exp_points, owned_jobs):
		return 0

	var previous_exp: int = clampi(member.exp_points, 0, current_cap)
	member.exp_points = ExpSystem.gain_exp(member.exp_points, amount, current_cap)
	var gained_exp: int = member.exp_points - previous_exp
	if gained_exp <= 0:
		return 0

	# 경험치는 저장만 한다. 캐릭터 레벨/스탯 증가는 Status의 수동 ▲ 버튼에서만 발생한다.
	if member.level >= ExpSystem.MAX_CHAR_LEVEL:
		member.exp_points = 0
	if hud != null:
		hud.refresh()
	var windows_nodes: Array[Node] = get_tree().get_nodes_in_group("field_windows")
	if not windows_nodes.is_empty():
		(windows_nodes[0] as FieldWindows).refresh_team()
	return gained_exp


func _on_member_downed(unit: FieldUnit) -> void:
	var member := unit as FieldFollower
	if member == null:
		return
	if hud != null:
		hud.log_line(
			"%s 이(가) 쓰러졌습니다! (약 %.0f초 뒤 기상)"
			% [member.unit_name, FieldRules.PARTY_DOWN_RECOVER],
			"전투"
		)
	if leader != null and not leader.alive:
		hud.log_line("주인공이 쓰러졌습니다...", "전투")
	check_retreat()


func check_retreat() -> void:
	if leader == null or leader.alive:
		return
	for member in members():
		if member.alive:
			return
	retreat()


# 모두 쓰러지면 마을 광장으로 후퇴하고 30% 체력으로 회복
func retreat() -> void:
	var plaza := FieldData.cell_to_world(FieldData.VILLAGE_CELL)
	for i in range(members().size()):
		var member := members()[i]
		var offset := Vector2.ZERO
		if i > 0:
			offset = Vector2(40.0 if i % 2 == 0 else -40.0, 40.0)
		member.position = plaza + offset
		member.revive_unit(maxi(1, floori(float(member.max_hp) * 0.3)))
		member.target = null
	release_target()
	if hud != null:
		hud.log_line("용병단이 후퇴했습니다... 마을 광장에서 30% 체력으로 회복했습니다.", "전투")
		hud.toast("후퇴! 마을 광장으로 이동", Color("#ff9a86"))
		hud.refresh()


# ---------- 재화 / 아이템 / 의뢰 ----------


func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)
	gold_changed.emit(gold)
	if hud != null:
		hud.set_gold(gold)


func spend_gold(amount: int) -> bool:
	if amount <= 0:
		return true
	if gold < amount:
		if hud != null:
			hud.log_line("골드가 부족합니다. (필요 %d G)" % amount, "시스템")
		return false
	gold -= amount
	gold_changed.emit(gold)
	if hud != null:
		hud.set_gold(gold)
	return true


func add_potion(potion_id: String, count: int) -> void:
	if not potions.has(potion_id):
		potions[potion_id] = 0
	potions[potion_id] = maxi(0, int(potions[potion_id]) + count)
	potion_changed.emit(potion_total())
	if hud != null:
		hud.set_potions(potion_total(), _potion_summary())
		hud.log_line("%s %d개 구입 (보유 %d개)" % [potion_id, count, potion_total()], "아이템")


func potion_total() -> int:
	var total := 0
	for key in potions.keys():
		total += int(potions[key])
	return total


func _potion_summary() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for key in potions.keys():
		if int(potions[key]) > 0:
			parts.append("%s %d" % [key, int(potions[key])])
	return "없음" if parts.is_empty() else ", ".join(parts)


# [R] 키: 가장 좋은 물약부터 사용
func use_potion() -> bool:
	if potion_total() <= 0:
		if hud != null:
			hud.log_line("회복 물약이 없습니다. 잡화상에게서 구입하세요.", "시스템")
		return false

	var use_big := int(potions.get("big", 0)) > 0
	var key := "big" if use_big else "small"
	potions[key] = int(potions[key]) - 1
	potion_changed.emit(potion_total())

	var healed: PackedStringArray = PackedStringArray()
	for member in members():
		var ratio := 1.0 if use_big else 0.5
		if not member.alive:
			member.revive_unit(maxi(1, floori(float(member.max_hp) * ratio)))
			healed.append(member.unit_name)
		else:
			member.heal(floori(float(member.max_hp) * ratio))
	if hud != null:
		hud.set_potions(potion_total(), _potion_summary())
		hud.log_line(
			"%s 사용! %s 회복 (남은 물약 %d개)"
			% [
				"대형 회복 물약" if use_big else "회복 물약",
				", ".join(healed) if not healed.is_empty() else "전원",
				potion_total(),
			],
			"전투"
		)
		hud.refresh()
	return true


func heal_all(ratio: float = 1.0) -> void:
	for member in members():
		if not member.alive:
			member.revive_unit(maxi(1, floori(float(member.max_hp) * ratio)))
		else:
			member.heal(int(ceil(float(member.max_hp) * ratio)))
	if hud != null:
		hud.refresh()


func set_quest(data: Dictionary) -> void:
	quest = data.duplicate(true)
	if hud != null:
		hud.set_quest(quest)


func _update_quest(monster_name: String) -> void:
	if quest.is_empty() or bool(quest.get("claimed", false)):
		return
	if monster_name != str(quest.get("monster", "")):
		return
	quest["progress"] = int(quest.get("progress", 0)) + 1
	if hud != null:
		hud.set_quest(quest)
		if int(quest["progress"]) >= int(quest.get("required", 1)):
			hud.log_line("의뢰 목표 달성! 촌장에게 보상을 받으세요.", "시스템")


func quest_ready_to_claim() -> bool:
	if quest.is_empty() or bool(quest.get("claimed", false)):
		return false
	return int(quest.get("progress", 0)) >= int(quest.get("required", 1))


func claim_quest() -> int:
	if not quest_ready_to_claim():
		return 0
	var reward := int(quest.get("reward", 0))
	quest["claimed"] = true
	add_gold(reward)
	if hud != null:
		hud.set_quest(quest)
		hud.log_line("의뢰 완료! 보상 %d G" % reward, "아이템")
	return reward


func set_paused(value: bool) -> void:
	paused = value
	for member in members():
		member.paused = value
	for monster in monsters:
		if is_instance_valid(monster):
			monster.paused = value
