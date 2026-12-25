class_name FieldTerrain
extends RefCounted

# ============================================================
#  대륙 지형(TileMapLayer) 생성/관리
#  - FieldData.TERRAIN_PLAN 설계도를 순서대로 칠하고,
#    NATURAL_PLAN 의 노이즈 산포로 유기적인 경계를 만든다 (매번 같은 모양 = 시드 고정)
#  - 이동 가능 여부 / 지역별 몬스터 스폰 생성 헬퍼 제공
# ============================================================

var ground: TileMapLayer
var rng: RandomNumberGenerator
var noise := FastNoiseLite.new()


func setup(layer: TileMapLayer, p_rng: RandomNumberGenerator) -> void:
	ground = layer
	rng = p_rng
	noise.seed = 20240607
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	build_from_plan()


# 설계도대로 지형을 다시 그린다 (씬에 구워 둔 타일은 지우고 새로 칠한다)
func build_from_plan() -> void:
	if ground == null:
		return
	ground.clear()
	for op in FieldData.TERRAIN_PLAN:
		var tile: int = op["tile"]
		var rect: Rect2i = Rect2i(Vector2i(int(op["x"]), int(op["y"])), Vector2i(int(op["w"]), int(op["h"])))
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				ground.set_cell(Vector2i(x, y), tile, Vector2i.ZERO)
	for op in FieldData.NATURAL_PLAN:
		_scatter(op)
	print(
		"[필드] %d x %d 지형 생성 완료 (타일 %d개)"
		% [FieldData.MAP_W, FieldData.MAP_H, ground.get_used_cells().size()]
	)


# 노이즈로 타일을 흩뿌린다 (only_on 에 적힌 타일 위에만 덮어쓴다)
func _scatter(op: Dictionary) -> void:
	noise.frequency = float(op["freq"])
	var threshold := float(op["threshold"])
	var tile: int = op["tile"]
	var allowed: Array = op.get("only_on", [])
	var rect: Rect2i = Rect2i(Vector2i(int(op["x"]), int(op["y"])), Vector2i(int(op["w"]), int(op["h"])))
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			if not allowed.is_empty() and not allowed.has(get_tile(cell)):
				continue
			if noise.get_noise_2d(float(x), float(y)) > threshold:
				ground.set_cell(cell, tile, Vector2i.ZERO)


# ---------- 지역별 몬스터 스폰 배치 ----------
# REGIONS 의 "monsters" 목록을 스폰표로 삼아, 지역 안의 걸어 다닐 수 있는 칸에 고르게 배치한다.
func build_spawns(p_rng: RandomNumberGenerator, min_gap_tiles: float = 4.0) -> Array:
	var expansion: int = 2
	var spawns: Array = []
	var placed: Array[Vector2i] = []
	for region in FieldData.REGIONS:
		var table: Array = region.get("monsters", [])
		if table.is_empty():
			continue
		var base_rect: Rect2i = region["rect"]
		var rect: Rect2i = Rect2i(base_rect.position * expansion, base_rect.size * expansion)
		var index := 0
		var attempts := 0
		while index < table.size() and attempts < table.size() * 160:
			attempts += 1
			var cell := Vector2i(
				p_rng.randi_range(rect.position.x, rect.end.x - 1),
				p_rng.randi_range(rect.position.y, rect.end.y - 1)
			)
			if not _is_spawnable(cell, placed, min_gap_tiles):
				continue
			spawns.append({"type": str(table[index]), "cell": cell})
			placed.append(cell)
			index += 1
		if index < table.size():
			print("[필드] %s 지역 스폰 %d/%d 만 배치했습니다." % [region["name"], index, table.size()])
	return spawns


func _is_spawnable(cell: Vector2i, placed: Array[Vector2i], min_gap_tiles: float) -> bool:
	if not is_walkable(cell) or is_road(cell):
		return false
	if is_water_near(cell):
		return false
	var gap_squared := min_gap_tiles * min_gap_tiles
	for other in placed:
		if Vector2(other).distance_squared_to(Vector2(cell)) < gap_squared:
			return false
	return true


# 물가(모래) 칸에는 몬스터를 두지 않는다 (경계가 어색해 보이므로)
func is_water_near(cell: Vector2i) -> bool:
	if get_tile(cell) == FieldData.Terrain.SAND:
		return true
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if get_tile(cell + offset) == FieldData.Terrain.WATER:
			return true
	return false


# 건물/장식물이 차지한 칸까지 고려한 "갈 수 있는 칸" 찾기 (명령 지점 보정)
func nearest_free(cell: Vector2i, blocked: Dictionary = {}, max_radius: int = 8) -> Vector2i:
	if _is_free(cell, blocked):
		return cell
	for radius in range(1, max_radius + 1):
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var candidate := cell + Vector2i(dx, dy)
				if _is_free(candidate, blocked):
					return candidate
	return cell


func _is_free(cell: Vector2i, blocked: Dictionary) -> bool:
	return is_walkable(cell) and not blocked.has(cell)


# ---------- 조회 헬퍼 ----------
func get_tile(cell: Vector2i) -> int:
	if ground == null:
		return -1
	return ground.get_cell_source_id(cell)


func has_tile(cell: Vector2i) -> bool:
	return get_tile(cell) != -1


func is_walkable(cell: Vector2i) -> bool:
	return FieldData.is_walkable_tile(get_tile(cell))


func is_walkable_world(world: Vector2) -> bool:
	return is_walkable(FieldData.world_to_cell(world))


# 길(흙길/다리) 위에는 장식물을 두지 않는다
func is_road(cell: Vector2i) -> bool:
	return FieldData.is_road_tile(get_tile(cell))


func is_forest(cell: Vector2i) -> bool:
	return get_tile(cell) == FieldData.Terrain.FOREST


# 절벽에 인접한 칸인지 (바위 장식 배치용)
func touches_cliff(cell: Vector2i) -> bool:
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if get_tile(cell + offset) == FieldData.Terrain.CLIFF:
			return true
	return false


func cells() -> Array[Vector2i]:
	if ground == null:
		return []
	return ground.get_used_cells()
