class_name FieldNPCManager
extends RefCounted

var data: Dictionary
var terrain: FieldTerrain
var rng: RandomNumberGenerator
var textures: Dictionary
var entities: Node2D
var npcs: Array[FieldNPC]
var reserved: Dictionary
var spawn_cells: Array[Vector2i]
var party: FieldParty
var camera: Camera2D
var _near_npc: FieldNPC


func setup(p_data: Dictionary, p_terrain: FieldTerrain, p_rng: RandomNumberGenerator,
		p_textures: Dictionary, p_entities: Node2D, p_npcs: Array[FieldNPC],
		p_reserved: Dictionary, p_spawn_cells: Array[Vector2i], p_party: FieldParty,
		p_camera: Camera2D) -> void:
	data = p_data
	terrain = p_terrain
	rng = p_rng
	textures = p_textures
	entities = p_entities
	npcs = p_npcs
	reserved = p_reserved
	spawn_cells = p_spawn_cells
	party = p_party
	camera = p_camera


func build_npcs() -> void:
	var npc_texture: Texture2D = textures.get("npc")
	for cfg in data["npcs"]:
		_add_npc(cfg, cfg["cell"], npc_texture)

	var spread: Dictionary = data["npc_spread"]
	var step := int(spread["step"])
	var margin := int(spread["margin"])
	var placed := 0
	for gx in range(margin, int(data["map_w"]) - margin, step):
		for gy in range(margin, int(data["map_h"]) - margin, step):
			if placed >= int(spread["max"]):
				break
			var cell := Vector2i(
				clampi(gx + rng.randi_range(0, step - 1), 1, int(data["map_w"]) - 2),
				clampi(gy + rng.randi_range(0, step - 1), 1, int(data["map_h"]) - 2)
			)
			if not _can_place_npc(cell, spread):
				continue
			var role: String = (data["resident_roles"] as Array).pick_random()
			_add_npc(
				{"type": "resident", "name": NameGenerator.create_random_name(), "role": role},
				cell, npc_texture
			)
			placed += 1


func _can_place_npc(cell: Vector2i, spread: Dictionary) -> bool:
	if reserved.has(cell) or not terrain.is_walkable(cell):
		return false
	if terrain.get_tile(cell) == data["bridge_tile"]:
		return false
	for other in spawn_cells:
		if Vector2(other).distance_to(Vector2(cell)) < float(spread["monster_avoid"]):
			return false
	for npc in npcs:
		if absi(npc.cell.x - cell.x) <= 1 and absi(npc.cell.y - cell.y) <= 1:
			return false
	var chance := float(spread["village_chance"]) if cell.x <= 24 else float(spread["chance"])
	if terrain.is_forest(cell):
		chance *= float(spread["forest_penalty"])
	if rng.randf() > chance:
		return false
	reserved[cell] = true
	return true


func _add_npc(cfg: Dictionary, cell: Vector2i, texture: Texture2D) -> void:
	var npc := FieldNPC.new()
	npc.name = "NPC_%d_%d" % [cell.x, cell.y]
	npc.lines = data["npc_lines"]
	entities.add_child(npc)
	npc.setup(cfg, cell, texture)
	npcs.append(npc)


func npc_near(point: Vector2, radius: float) -> FieldNPC:
	var best: FieldNPC = null
	var best_distance := radius
	for npc in npcs:
		var distance := npc.position.distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = npc
	return best


func update_near_npc() -> void:
	var nearest: FieldNPC = null
	var best_distance := FieldNPC.INTERACT_RANGE
	var camera_point := camera.global_position
	for npc in npcs:
		if npc.position.distance_to(camera_point) > 420.0:
			continue
		var member: FieldUnit = party.nearest_member_to(npc.position, FieldNPC.INTERACT_RANGE)
		if member == null:
			continue
		var distance: float = member.position.distance_to(npc.position)
		if distance < best_distance:
			best_distance = distance
			nearest = npc
	if nearest == _near_npc:
		return
	if _near_npc != null:
		_near_npc.set_prompt_visible(false)
	_near_npc = nearest
	if _near_npc != null:
		_near_npc.set_prompt_visible(true)


func get_near_npc() -> FieldNPC:
	return _near_npc
