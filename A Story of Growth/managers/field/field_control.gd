class_name FieldControl
extends Node

signal clicked_ground(world: Vector2)
signal monster_clicked(monster: FieldMonster)
signal selection_changed(count: int, label: String)
signal main_character_changed(unit: FieldUnit)

const DRAG_THRESHOLD := 7.0 # 이 픽셀 이상 끌면 범위 선택
const UNIT_CLICK_RADIUS := 38.0
const MONSTER_CLICK_RADIUS := 46.0
const CAMERA_PAN_SPEED := 640.0
const CAMERA_FOLLOW_SPEED := 8.5
const CAMERA_LEAD := Vector2(0.0, -48.0)
const FORMATION_MIN_DISTANCE := 36.0
const DOUBLE_CLICK_TIME := 0.34
const ZOOM_LEVELS := [1.0, 0.5]

var party: FieldParty = null
var camera: Camera2D = null
var terrain: FieldTerrain = null
var path_finder: FieldPath = null
var hud: FieldHUD = null
var movement: FieldMovement = FieldMovement.new()
var attack: FieldAttack = FieldAttack.new()
var enabled := true # 대화창이 열리면 false

var _selected: Array[FieldUnit] = []
var _primary: FieldUnit = null
var allow_party_selection := false
var main_character: FieldUnit = null
var _hotkey_selected: Array[FieldUnit] = []
var _press_screen := Vector2.ZERO
var _mouse_screen := Vector2.ZERO # 마지막 마우스 화면 좌표 (헤드리스/드래그 판정용)
var _holding := false
var _drag_moved := false
var _follow := true
var _camera_locked := false
var _last_click_time := -10.0
var _zoom_index := 0
var _command_mode: String = ""
var cancel_orders_on_input: bool = true
var _screen_check_timer: float = 0.0
var maximum_party_screen_rect: Rect2 = Rect2()
var _marquee_layer: CanvasLayer
var _marquee_border: ColorRect
var _marquee_fill: ColorRect


func setup(
	p_party: FieldParty, p_camera: Camera2D, p_terrain: FieldTerrain, p_path: FieldPath = null
) -> void:
	party = p_party
	hud = p_party.hud
	main_character = p_party.main_character
	camera = p_camera
	terrain = p_terrain
	path_finder = p_path
	_build_marquee()
	select_units([main_character])
	snap_camera_to_selection()


func _build_marquee() -> void:
	_marquee_layer = CanvasLayer.new()
	_marquee_layer.name = "Marquee"
	_marquee_layer.layer = 0 # 세계 위, HUD(1) 아래
	add_child(_marquee_layer)

	_marquee_border = ColorRect.new()
	_marquee_border.color = Color(0.55, 1.0, 0.72, 0.6)
	_marquee_border.visible = false
	_marquee_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marquee_layer.add_child(_marquee_border)

	_marquee_fill = ColorRect.new()
	_marquee_fill.color = Color(0.45, 0.95, 0.62, 0.14)
	_marquee_fill.visible = false
	_marquee_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marquee_layer.add_child(_marquee_fill)


# ---------- 선택 ----------


func selected_units() -> Array[FieldUnit]:
	return _selected


func primary() -> FieldUnit:
	return _primary


func selection_count() -> int:
	return _selected.size()


func select_all() -> void:
	_hotkey_selected.clear()
	_set_selection(party.active_members() if party != null else [])


func set_main_character_index(index: int) -> void:
	var members: Array[FieldUnit] = party.active_members() if party != null else []
	if index >= 0 and index < members.size():
		set_main_character(members[index])


func set_main_character(unit: FieldUnit) -> void:
	_cancel_pending_order()
	if party == null or unit == null or not unit.alive or not party.active_members().has(unit):
		return
	if not _camera_locked:
		_follow = true
	main_character = unit
	party.set_main_character(unit)
	main_character_changed.emit(unit)
	if hud != null:
		hud.set_active_main_character(unit)
	_hotkey_selected.clear()
	_hotkey_selected.append(unit)
	select_units([unit])
	if not _camera_locked:
		party.reposition_followers(unit)
	set_hotkey_selection_feedback(_hotkey_selected)
	if not _camera_locked:
		snap_camera_to_selection()


func select_units(units: Array) -> void:
	_set_selection(units)


func toggle_hotkey_member(index: int) -> void:
	if not _camera_locked:
		_follow = true
	var members: Array[FieldUnit] = party.active_members() if party != null else []
	if index < 0 or index >= members.size():
		return
	var unit: FieldUnit = members[index]
	if not unit.alive:
		return
	var next: Array = _hotkey_selected.duplicate()
	if next.has(unit):
		next.erase(unit)
	else:
		next.append(unit)
	_hotkey_selected.clear()
	for candidate in next:
		var typed: FieldUnit = candidate as FieldUnit
		if typed != null and typed.alive:
			_hotkey_selected.append(typed)
	if _hotkey_selected.is_empty() and main_character != null and main_character.alive:
		_hotkey_selected.append(main_character)
	_set_selection(_hotkey_selected)
	set_hotkey_selection_feedback(_hotkey_selected)



func clear_selection() -> void:
	_set_selection([])


func select_unit(unit: FieldUnit, additive: bool = false) -> void:
	if unit == null:
		return
	if not additive:
		if unit != main_character:
			var old_main: FieldUnit = main_character
			set_main_character(unit)
			if not _camera_locked and old_main != null and old_main.alive:
				var swapped: Array = [main_character, old_main]
				_set_selection(swapped)
		else:
			_set_selection([unit])
		return
	var next: Array = _selected.duplicate()
	if next.has(unit):
		next.erase(unit)
	else:
		next.append(unit)
	_set_selection(next)


func select_in_rect(rect: Rect2, additive: bool = false) -> void:
	var hits: Array = []
	for member in party.active_members():
		var center := member.position + Vector2(0.0, -20.0)
		if rect.has_point(center) or rect.has_point(member.position):
			hits.append(member)
	if additive:
		var next: Array = _selected.duplicate()
		for hit in hits:
			if not next.has(hit):
				next.append(hit)
		_set_selection(next)
	else:
		_set_selection(hits)


func set_hotkey_selection_feedback(units: Array[FieldUnit]) -> void:
	if hud != null:
		hud.set_hotkey_selection(units)


func _set_selection(units: Array) -> void:
	var typed: Array[FieldUnit] = []
	var active_units: Array[FieldUnit] = party.active_members() if party != null else []
	for unit in units:
		var member := unit as FieldUnit
		if member != null and member.alive and active_units.has(member) and not typed.has(member):
			typed.append(member)
	_selected = typed
	_primary = typed[0] if not typed.is_empty() else null
	if not _selected.is_empty() and not _selected.has(main_character):
		_hotkey_selected.clear()
		_hotkey_selected.append_array(_selected)
	elif _selected.is_empty():
		_hotkey_selected.clear()
		if main_character != null and main_character.alive:
			_hotkey_selected.append(main_character)
	set_hotkey_selection_feedback(_hotkey_selected)
	for member in party.active_members():
		member.set_selected(false)
	for i in range(_selected.size()):
		_selected[i].set_selected(true, i == 0)
	var label := "선택 없음"
	if _primary != null:
		label = "%s%s" % [
			_primary.unit_name,
			" 외 %d명" % (_selected.size() - 1) if _selected.size() > 1 else "",
		]
	selection_changed.emit(_selected.size(), label)
	if hud != null:
		hud.set_hotkey_selection(_hotkey_selected)



func _commandable() -> Array[FieldUnit]:
	var active: Array[FieldUnit] = party.active_members() if party != null else []
	if not _selected.is_empty():
		var filtered: Array[FieldUnit] = []
		for unit in _selected:
			if active.has(unit):
				filtered.append(unit)
		return filtered
	return [main_character] if main_character != null and active.has(main_character) else []


# ---------- 카메라 ----------


func snap_camera_to_selection() -> void:
	if _camera_locked:
		return
	_follow = true
	if camera == null:
		return
	camera.position = _clamp_camera(_follow_target() + CAMERA_LEAD)


func toggle_camera_lock() -> void:
	_camera_locked = not _camera_locked
	_follow = not _camera_locked
	if party != null:
		party.camera_locked = _camera_locked
	if _camera_locked:
		_enforce_party_screen_bounds()
	else:
		snap_camera_to_selection()
	if hud != null:
		hud.toast("카메라 잠금" if _camera_locked else "카메라 추적")


func _follow_target() -> Vector2:
	if main_character != null and is_instance_valid(main_character):
		return main_character.global_position
	return _selection_center()


func _selection_center() -> Vector2:
	var units := _commandable()
	var sum := Vector2.ZERO
	var count := 0
	for unit in units:
		sum += unit.position
		count += 1
	if count == 0:
		return FieldData.WORLD_SIZE * 0.5
	return sum / float(count)


func _camera_half() -> Vector2:
	if camera == null:
		return Vector2.ZERO
	return camera.get_viewport_rect().size * 0.5 / camera.zoom


func _clamp_camera(point: Vector2) -> Vector2:
	var half := _camera_half()
	var map := FieldData.WORLD_SIZE
	var result := point
	if half.x * 2.0 >= map.x:
		result.x = map.x * 0.5
	else:
		result.x = clampf(result.x, half.x, map.x - half.x)
	if half.y * 2.0 >= map.y:
		result.y = map.y * 0.5
	else:
		result.y = clampf(result.y, half.y, map.y - half.y)
	return result


func _process(delta: float) -> void:
	_update_camera(delta)
	_update_marquee()
	if _camera_locked:
		_enforce_party_screen_bounds()
		return
	_screen_check_timer += delta
	if _screen_check_timer >= 0.2:
		_screen_check_timer = 0.0
		_enforce_party_screen_bounds()


func _enforce_party_screen_bounds() -> void:
	if camera == null or main_character == null:
		return
	var half: Vector2 = _camera_half()
	var center: Vector2 = camera.get_screen_center_position()
	var rect: Rect2 = Rect2(center - half, half * 2.0)
	var safe_rect: Rect2 = rect.grow(-30.0)
	maximum_party_screen_rect = safe_rect
	for member in party.active_members():
		if not member.alive:
			continue
		var on_screen: bool = safe_rect.has_point(member.global_position)
		if not on_screen:
			if _camera_locked:
				var last_visible_point: Vector2 = safe_rect.end - Vector2.ONE
				member.global_position = Vector2(
					clampf(member.global_position.x, safe_rect.position.x, last_visible_point.x),
					clampf(member.global_position.y, safe_rect.position.y, last_visible_point.y)
				)
				member.issue_stop()
				continue
			if member != main_character and not member.has_move_order:
				var regroup_point: Vector2 = _walkable_point(main_character.global_position + Vector2(0, 52))
				member.issue_move(regroup_point, _path_for(member.global_position, regroup_point))
			else:
				camera.position = _clamp_camera(member.global_position + CAMERA_LEAD)
			continue


func _update_camera(delta: float) -> void:
	if camera == null:
		return
	if _follow:
		var target := _clamp_camera(_follow_target() + CAMERA_LEAD)
		camera.position = camera.position.lerp(target, clampf(delta * CAMERA_FOLLOW_SPEED, 0.0, 1.0))


# ---------- 입력 ----------


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or camera == null:
		return

	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		# 절대 좌표가 갱신되면 그대로, 상대 이동만 오면 누적한다
		if motion.position.distance_to(_mouse_screen) < 0.5 and motion.relative.length() > 0.5:
			_mouse_screen += motion.relative
		else:
			_mouse_screen = motion.position
		return

	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		_mouse_screen = button.position
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			_cancel_pending_order()
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				if button.pressed:
					_press_screen = button.position
					_holding = true
					_drag_moved = false
				else:
					_release_left(button.position, button.shift_pressed)
			MOUSE_BUTTON_RIGHT:
				if button.pressed:
					_handle_order_click(_screen_to_world(button.position))
			MOUSE_BUTTON_WHEEL_UP:
				if button.pressed:
					_apply_zoom(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				if button.pressed:
					_apply_zoom(1)
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_QUOTELEFT or key.physical_keycode == KEY_QUOTELEFT:
			_cancel_pending_order()
			toggle_camera_lock()
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_H:
			if not _camera_locked:
				_follow = true
			_cancel_pending_order()
			_hold_all()
			if hud != null:
				hud.set_command_mode("위치 고정")
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_SPACE:
			_cancel_pending_order()
			snap_camera_to_selection()
			get_viewport().set_input_as_handled()
		elif not key.shift_pressed and key.keycode >= KEY_1 and key.keycode <= KEY_5:
			_cancel_pending_order()
			var index: int = key.keycode - KEY_1
			var members: Array[FieldUnit] = party.members()
			if index < members.size():
				set_main_character(members[index])
				main_character_changed.emit(members[index])
				if hud != null:
					hud.set_active_main_character(members[index])
			get_viewport().set_input_as_handled()


func _release_left(screen: Vector2, additive: bool) -> void:
	_holding = false
	if not _command_mode.is_empty() and not _drag_moved:
		_handle_order_click(_screen_to_world(screen))
		return
	_cancel_pending_order()
	if _drag_moved:
		var world_a := _screen_to_world(_press_screen)
		var world_b := _screen_to_world(screen)
		var top_left := Vector2(minf(world_a.x, world_b.x), minf(world_a.y, world_b.y))
		var size := Vector2(absf(world_a.x - world_b.x), absf(world_a.y - world_b.y))
		select_in_rect(Rect2(top_left, size), additive)
		_hide_marquee()
		_drag_moved = false
		return

	_drag_moved = false
	_hide_marquee()
	var world := _screen_to_world(screen)
	var now := float(Time.get_ticks_msec()) / 1000.0
	var is_double := now - _last_click_time < DOUBLE_CLICK_TIME
	_last_click_time = now

	var unit := _unit_at(world)
	if unit != null:
		if is_double:
			select_all()
		else:
			select_unit(unit, additive)
		return
	var monster := party.nearest_monster_to(world, MONSTER_CLICK_RADIUS)
	if monster != null:
		if additive:
			_issue_order(world)
		elif _camera_locked:
			var units: Array[FieldUnit] = _commandable()
			if units.size() > 1:
				_issue_movement_for(units, monster.position, true)
			else:
				attack.order_attack(units, monster)
		else:
			monster_clicked.emit(monster)
		return
	if is_double:
		select_all()
		return
	clear_selection()
	clicked_ground.emit(world)


func _cancel_pending_order() -> void:
	if cancel_orders_on_input and not _command_mode.is_empty():
		_command_mode = ""
		if hud != null:
			hud.set_command_mode("")


func _stop_units(units: Array[FieldUnit]) -> void:
	for unit in units:
		if unit.alive:
			unit.issue_stop()
	party.release_target()
	party.assigned_target = null
	_command_mode = ""
	if hud != null:
		hud.set_command_mode("정지")


func _hold_all() -> void:
	var units: Array[FieldUnit] = _commandable() if _camera_locked else party.active_members()
	for unit in units:
		if unit.alive:
			unit.has_move_order = false
			unit.attack_order = null
			unit.hold_position = false
			unit.attack_mode = true
			unit.issue_move(unit.position)
	_command_mode = ""


func _handle_order_click(world: Vector2) -> void:
	if _command_mode.is_empty():
		_issue_order(world)
		return
	var global_order: bool = _command_mode.begins_with("all_")
	var do_attack: bool = _command_mode.ends_with("attack")
	var units: Array[FieldUnit] = []
	if global_order:
		units = party.active_members()
	else:
		units = _commandable()
	var monster: FieldMonster = party.nearest_monster_to(world, MONSTER_CLICK_RADIUS)
	if do_attack and monster != null:
		if _camera_locked and units.size() > 1:
			_issue_movement_for(units, monster.position, true)
		else:
			attack.order_attack(units, monster)
		if global_order:
			party.assigned_target = monster
	elif monster != null:
		_issue_movement_for(units, monster.position, false)
	else:
		_issue_movement_for(units, world, do_attack)
	if hud != null:
		hud.set_command_mode("")
	_command_mode = ""


func _issue_movement_for(units: Array[FieldUnit], point: Vector2, attack_move: bool) -> void:
	var moving_units: Array[FieldUnit] = []
	for unit in units:
		if unit != null and unit.alive:
			moving_units.append(unit)
	if moving_units.is_empty():
		return

	var origin: Vector2 = _movement_origin(moving_units)
	var direction: Vector2 = (point - origin).normalized()
	if direction.length() < 0.01:
		direction = main_character.facing_dir.normalized() if main_character != null else moving_units[0].facing_dir.normalized()
	if direction.length() < 0.01:
		direction = Vector2.DOWN
	var side: Vector2 = Vector2(-direction.y, direction.x)
	var targets: Dictionary = (
		_locked_formation_targets(moving_units, point, direction, side)
		if _camera_locked
		else _default_formation_targets(moving_units, point, direction, side)
	)
	var ordered_units: Array[FieldUnit] = []
	for moving_unit in moving_units:
		ordered_units.append(moving_unit)
	if _camera_locked and ordered_units.has(main_character):
		ordered_units.erase(main_character)
		ordered_units.push_front(main_character)

	var reserved_positions: Array[Vector2] = []
	if _camera_locked:
		for member in party.active_members():
			if member.alive and not moving_units.has(member):
				reserved_positions.append(member.global_position)

	for unit in ordered_units:
		var target_point: Vector2 = targets.get(unit, point)
		var destination: Vector2
		if _camera_locked:
			destination = _unique_visible_target(
				target_point, direction, side, reserved_positions, unit.global_position
			)
			reserved_positions.append(destination)
		else:
			destination = _clamp_to_visible(_walkable_point(target_point))
		var path: PackedVector2Array = _path_for(unit.position, destination)
		movement.issue_move(unit, destination, path, attack_move)


func _movement_origin(units: Array[FieldUnit]) -> Vector2:
	if main_character != null and units.has(main_character):
		return main_character.global_position
	var total := Vector2.ZERO
	for unit in units:
		total += unit.global_position
	return total / float(units.size())


func _default_formation_targets(
	units: Array[FieldUnit], point: Vector2, direction: Vector2, side: Vector2
) -> Dictionary:
	var targets: Dictionary = {}
	var follower_index: int = 0
	for unit in units:
		if unit == main_character:
			targets[unit] = point
			continue
		var row: float = floorf(float(follower_index) / 2.0) + 1.0
		var lane: float = -0.5 if follower_index % 2 == 0 else 0.5
		targets[unit] = (
			point - direction * row * FieldParty.FORMATION_SPACING
			+ side * lane * FieldParty.FORMATION_SPACING
		)
		follower_index += 1
	return targets


func _locked_formation_targets(
	units: Array[FieldUnit], point: Vector2, direction: Vector2, side: Vector2
) -> Dictionary:
	var targets: Dictionary = {}
	if units.size() == 1:
		targets[units[0]] = point
		return targets

	var main_is_centered: bool = (
		units.has(main_character) and party.formation_zone(main_character) == "중앙"
	)
	if main_is_centered:
		targets[main_character] = point
	var zones: Dictionary = {"전방": [], "중앙": [], "후방": []}
	for unit in units:
		if unit == main_character and main_is_centered:
			continue
		var zone: String = party.formation_zone(unit)
		if not zones.has(zone):
			zone = "중앙"
		(zones[zone] as Array).append(unit)

	for zone in ["전방", "중앙", "후방"]:
		var members: Array = zones[zone]
		var count: int = members.size()
		for index in range(count):
			var lateral_index: float
			if zone == "중앙" and main_is_centered:
				lateral_index = _center_formation_lane(index)
			else:
				lateral_index = float(index) - float(count - 1) * 0.5
			var depth: float = (
				FieldParty.FORMATION_SPACING if zone == "전방"
				else -FieldParty.FORMATION_SPACING if zone == "후방"
				else 0.0
			)
			var unit: FieldUnit = members[index] as FieldUnit
			targets[unit] = (
				point + direction * depth + side * lateral_index * FieldParty.FORMATION_SPACING
			)
	return targets


func _center_formation_lane(index: int) -> float:
	var row: float = floorf(float(index) / 2.0) + 1.0
	return -row if index % 2 == 0 else row


func _unique_visible_target(
	point: Vector2,
	direction: Vector2,
	side: Vector2,
	reserved: Array[Vector2],
	fallback: Vector2
) -> Vector2:
	var candidate: Vector2 = _visible_walkable_point(point)
	if _target_is_clear(candidate, reserved):
		return candidate

	var directions: Array[Vector2] = [
		side,
		-side,
		direction,
		-direction,
		(side + direction).normalized(),
		(side - direction).normalized(),
		(-side + direction).normalized(),
		(-side - direction).normalized(),
	]
	for step in range(1, 9):
		for offset_direction in directions:
			candidate = _visible_walkable_point(
				point + offset_direction * FieldParty.FORMATION_SPACING * float(step)
			)
			if _target_is_clear(candidate, reserved):
				return candidate
	return _visible_walkable_point(fallback)


func _visible_walkable_point(point: Vector2) -> Vector2:
	var bounded: Vector2 = _clamp_to_visible(point)
	return _clamp_to_visible(_walkable_point(bounded))


func _target_is_clear(point: Vector2, reserved: Array[Vector2]) -> bool:
	for other in reserved:
		if point.distance_to(other) < FORMATION_MIN_DISTANCE:
			return false
	return true


func _clamp_to_visible(point: Vector2) -> Vector2:
	if maximum_party_screen_rect.size == Vector2.ZERO:
		return point
	var margin: Vector2 = Vector2(30.0, 30.0)
	return Vector2(clampf(point.x, maximum_party_screen_rect.position.x + margin.x, maximum_party_screen_rect.end.x - margin.x), clampf(point.y, maximum_party_screen_rect.position.y + margin.y, maximum_party_screen_rect.end.y - margin.y))


func _issue_order(world: Vector2) -> void:
	var units: Array[FieldUnit] = _commandable() if _camera_locked else party.active_members()
	if units.is_empty():
		return

	var monster := party.nearest_monster_to(world, MONSTER_CLICK_RADIUS)
	if monster != null:
		if _camera_locked and units.size() > 1:
			_issue_movement_for(units, monster.position, true)
		else:
			attack.order_attack(units, monster)
		if not _camera_locked:
			party.assigned_target = monster
		party.show_order_mark(world, Color("#ff9a7a"))
		return

	_issue_movement_for(units, world, true)
	if not _camera_locked:
		party.assigned_target = null
	party.show_order_mark(world, Color("#8ef0a0"))


func _path_for(from: Vector2, to: Vector2) -> PackedVector2Array:
	if path_finder == null:
		return PackedVector2Array()
	return path_finder.find_path(from, to)


func _formation_targets(point: Vector2, count: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if count <= 0:
		return result
	result.append(_walkable_point(point))
	if count == 1:
		return result
	var members: Array[FieldUnit] = party.members()
	var slot: int = 0
	for unit in members:
		if unit == main_character:
			continue
		var side: float = -1.0 if slot % 2 == 0 else 1.0
		var row: float = 1.0 + floorf(float(slot) / 2.0)
		var offset: Vector2 = Vector2(side * 38.0, row * 38.0)
		result.append(_walkable_point(point + offset))
		slot += 1
	return result


func _walkable_point(point: Vector2) -> Vector2:
	var clamped := FieldData.clamp_to_map(point)
	if terrain == null:
		return clamped
	var cell := FieldData.world_to_cell(clamped)
	var blocked: Dictionary = path_finder.blocked if path_finder != null else {}
	if terrain.is_walkable(cell) and not blocked.has(cell):
		return clamped
	return FieldData.cell_to_world(terrain.nearest_free(cell, blocked))


func _apply_zoom(step: int) -> void:
	_zoom_index = wrapi(_zoom_index + step, 0, ZOOM_LEVELS.size())
	camera.zoom = Vector2.ONE * float(ZOOM_LEVELS[_zoom_index])
	if _follow:
		camera.position = _clamp_camera(_follow_target() + CAMERA_LEAD)


func _screen_to_world(screen: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen


func _unit_at(world: Vector2) -> FieldUnit:
	var best: FieldUnit = null
	var best_distance := UNIT_CLICK_RADIUS
	for member in party.active_members():
		var distance := (member.position + Vector2(0.0, -20.0)).distance_to(world)
		if distance < best_distance:
			best_distance = distance
			best = member
	return best


func _update_marquee() -> void:
	if not _holding:
		return
	var current := _mouse_screen
	if not _drag_moved:
		_drag_moved = current.distance_to(_press_screen) > DRAG_THRESHOLD
		if not _drag_moved:
			return
	var top_left := Vector2(minf(_press_screen.x, current.x), minf(_press_screen.y, current.y))
	var size := Vector2(absf(current.x - _press_screen.x), absf(current.y - _press_screen.y))
	_marquee_border.position = top_left - Vector2.ONE
	_marquee_border.size = size + Vector2(2.0, 2.0)
	_marquee_fill.position = top_left
	_marquee_fill.size = size
	_marquee_border.visible = true
	_marquee_fill.visible = true


func _hide_marquee() -> void:
	if not _marquee_fill.visible:
		return
	# 선택 결과가 눈에 남도록 살짝 사라진다
	var tween := create_tween()
	tween.tween_property(_marquee_border, "modulate:a", 0.0, 0.45)
	tween.parallel().tween_property(_marquee_fill, "modulate:a", 0.0, 0.45)
	tween.tween_callback(_clear_marquee)


func _clear_marquee() -> void:
	_marquee_border.visible = false
	_marquee_fill.visible = false
	_marquee_border.modulate.a = 1.0
	_marquee_fill.modulate.a = 1.0
