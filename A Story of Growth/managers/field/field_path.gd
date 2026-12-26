class_name FieldPath
extends RefCounted

# ============================================================
#  격자 A* 길찾기
#  - 건물·나무가 있는 대륙에서 우클릭 이동이 장애물에 막히지 않게 한다
#  - terrain.is_walkable + blocked(건물/장식물이 차지한 칸)을 통과 불가로 본다
# ============================================================

const MAX_NODES := 6000
const DIAGONAL_COST := 1.4142
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]

var terrain: FieldTerrain = null
var blocked: Dictionary = {}


func setup(p_terrain: FieldTerrain, blocked_cells: Dictionary = {}) -> void:
	terrain = p_terrain
	blocked = blocked_cells


func is_free(cell: Vector2i) -> bool:
	if blocked.has(cell):
		return false
	return terrain != null and terrain.is_walkable(cell)


# 시작점 → 목표점까지의 경로(월드 좌표들). 실패하면 목표점 하나만 돌려준다.
func find_path(from_world: Vector2, to_world: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	if terrain == null:
		points.append(to_world)
		return points

	var start := FieldData.world_to_cell(from_world)
	var goal := FieldData.world_to_cell(to_world)
	if not is_free(goal):
		goal = terrain.nearest_free(goal, blocked)
	if not is_free(start):
		points.append(to_world)
		return points
	if start == goal or _adjacent(start, goal):
		points.append(to_world)
		return points

	var cells := _astar(start, goal)
	if cells.is_empty():
		points.append(to_world)
		return points
	for i in range(1, cells.size()):
		points.append(FieldData.cell_to_world(cells[i]))
	if points.size() > 0:
		points[points.size() - 1] = to_world
	return points


func _adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) <= 1 and absi(a.y - b.y) <= 1


func _heuristic(a: Vector2i, b: Vector2i) -> float:
	var dx := absi(a.x - b.x)
	var dy := absi(a.y - b.y)
	return float(maxi(dx, dy)) + (DIAGONAL_COST - 1.0) * float(mini(dx, dy))


func _astar(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var open: Array[Vector2i] = [start]
	var came: Dictionary = {}
	var g_score: Dictionary = {start: 0.0}
	var f_score: Dictionary = {start: _heuristic(start, goal)}
	var visited := 0

	while not open.is_empty() and visited < MAX_NODES:
		visited += 1
		var best_index := 0
		var best_value := INF
		for i in range(open.size()):
			var value := float(f_score.get(open[i], INF))
			if value < best_value:
				best_value = value
				best_index = i
		var current := open[best_index]
		if current == goal:
			return _reconstruct(came, current)
		open.remove_at(best_index)

		for offset in NEIGHBORS:
			var next: Vector2i = current + offset
			if not is_free(next):
				continue
			var diagonal: bool = offset.x != 0 and offset.y != 0
			if diagonal:
				# 벽 모서리를 뚫고 지나가지 않게 양옆이 열려 있어야 한다
				if not is_free(current + Vector2i(offset.x, 0)):
					continue
				if not is_free(current + Vector2i(0, offset.y)):
					continue
			var step := DIAGONAL_COST if diagonal else 1.0
			var tentative := float(g_score.get(current, INF)) + step
			if tentative < float(g_score.get(next, INF)):
				came[next] = current
				g_score[next] = tentative
				f_score[next] = tentative + _heuristic(next, goal)
				if not open.has(next):
					open.append(next)
	return []


func _reconstruct(came: Dictionary, current: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = [current]
	while came.has(current):
		current = came[current]
		path.push_front(current)
	return path
