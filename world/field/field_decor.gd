class_name FieldDecor
extends RefCounted

# ============================================================
#  대륙 장식물 배치 (320 x 280 대형 맵)
#  - 마을·야영지·초소의 건물을 먼저 놓고 주변 칸을 비워 둔다 (발밑 사각 충돌)
#  - 숲 바닥에는 나무를 촘촘히, 들판에는 드문드문, 절벽 옆에는 바위
#  - 길·광장 위에는 아무것도 두지 않는다
#  - NPC/스폰/시작 지점이 있는 칸은 비워 둔다
# ============================================================

const FOREST_TREE_CHANCE := 0.36 # 숲 바닥 1칸당 나무 확률
const FOREST_PINE_CHANCE := 0.45 # 숲에서 소나무가 뽑힐 확률
const GRASS_TREE_CHANCE := 0.020
const GRASS_BUSH_CHANCE := 0.032
const CLIFF_BOULDER_MAX := 34

var textures: Dictionary = {}
var rng: RandomNumberGenerator
var _solid: Dictionary = {} # 실제 충돌이 있는 칸 (길찾기 장애물)
var _shadow_texture: GradientTexture2D


func build(
	parent: Node2D, terrain: FieldTerrain, reserved: Dictionary, p_rng: RandomNumberGenerator
) -> Dictionary:
	rng = p_rng
	_solid.clear()
	var shadow_gradient := Gradient.new()
	shadow_gradient.set_color(0, Color(0.035, 0.055, 0.035, 0.38))
	shadow_gradient.set_color(1, Color(0.035, 0.055, 0.035, 0.0))
	_shadow_texture = GradientTexture2D.new()
	_shadow_texture.gradient = shadow_gradient
	_shadow_texture.fill = GradientTexture2D.FILL_RADIAL
	_shadow_texture.fill_from = Vector2(0.5, 0.5)
	_shadow_texture.fill_to = Vector2(1.0, 0.5)
	_shadow_texture.width = 64
	_shadow_texture.height = 32
	for key in FieldData.DECO_PATHS:
		textures[key] = load(FieldData.DECO_PATHS[key])

	var occupied := reserved.duplicate()

	# 1) 건물·시설
	_build_buildings(parent, occupied)

	# 2) 고정 장식물 (표지판, 바위)
	for entry in FieldData.FIXED_DECO:
		var cell: Vector2i = entry["cell"]
		if terrain.is_walkable(cell) and not occupied.has(cell):
			_spawn(parent, str(entry["deco"]), cell, occupied)

	# 3) 숲·들판·바위를 타일 종류에 따라 흩뿌린다
	var cliff_edges: Array[Vector2i] = []
	for cell in terrain.cells():
		if occupied.has(cell):
			continue
		var tile := terrain.get_tile(cell)
		if tile == FieldData.Terrain.FOREST and not terrain.is_road(cell):
			if rng.randf() < FOREST_TREE_CHANCE:
				var kind := "pine" if rng.randf() < FOREST_PINE_CHANCE else "broadleaf"
				_spawn(parent, kind, cell, occupied)
		elif tile == FieldData.Terrain.GRASS or tile == FieldData.Terrain.GRASS_FLOWER:
			if terrain.touches_cliff(cell):
				cliff_edges.append(cell)
			if rng.randf() < GRASS_TREE_CHANCE:
				_spawn(parent, "broadleaf", cell, occupied)
			elif rng.randf() < GRASS_BUSH_CHANCE:
				_spawn(parent, "bush", cell, occupied)
		elif tile == FieldData.Terrain.SAND:
			if rng.randf() < 0.012:
				_spawn(parent, "bush", cell, occupied)

	# 4) 절벽 옆 바위
	cliff_edges.shuffle()
	var placed := 0
	for cell in cliff_edges:
		if placed >= CLIFF_BOULDER_MAX:
			break
		if occupied.has(cell):
			continue
		_spawn(parent, "boulder", cell, occupied)
		placed += 1

	# 실제로 막히는 칸(건물·나무·바위)만 돌려준다 → 길찾기 장애물
	return _solid


func _build_buildings(parent: Node2D, occupied: Dictionary) -> void:
	for entry in FieldData.BUILDINGS:
		var kind := str(entry.get("deco", "house_small"))
		var cell: Vector2i = entry["cell"]
		var deco_scale := float(entry.get("scale", 1.0))
		var texture: Texture2D = textures.get(kind)
		if texture == null:
			continue

		var holder := Node2D.new()
		holder.name = "%s_%d_%d" % [kind, cell.x, cell.y]
		holder.position = (
			FieldData.cell_to_world(cell) + Vector2(0.0, FieldData.BUILDING_BASE_OFFSET)
		)
		parent.add_child(holder)

		_add_shadow(holder, Vector2(88.0, 34.0) * deco_scale, Vector2(0.0, -7.0))
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(deco_scale, deco_scale)
		sprite.offset = Vector2(0.0, -float(texture.get_height()) * 0.5)
		holder.add_child(sprite)

		# 발밑 사각 충돌 (건물이 길을 막지 않도록 배치 데이터에서 관리한다)
		var size: Vector2 = FieldData.BUILDING_COLLISION.get(kind, Vector2(80.0, 24.0)) * deco_scale
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = size
		shape.shape = rect
		shape.position = Vector2(0.0, -size.y * 0.4)
		body.add_child(shape)
		holder.add_child(body)

		# 건물이 차지하는 칸(발밑 기준 위아래)을 예약해 나무·덤불이 겹치지 않게 한다
		for dx in range(-1, 2):
			for dy in range(-2, 1):
				occupied[cell + Vector2i(dx, dy)] = true

		# 충돌 범위만큼 길찾기 장애물로 등록한다 (건물 몸체 + 발밑)
		var half_cells := 0 if size.x <= 64.0 else 1
		for dx in range(-half_cells, half_cells + 1):
			for dy in range(-1, 1):
				_solid[cell + Vector2i(dx, dy)] = true


func _add_shadow(parent: Node2D, shadow_size: Vector2, shadow_position: Vector2 = Vector2.ZERO) -> void:
	var shadow := Sprite2D.new()
	shadow.texture = _shadow_texture
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow.scale = shadow_size / Vector2(64.0, 32.0)
	shadow.position = shadow_position
	shadow.z_index = -1
	parent.add_child(shadow)


func _spawn(parent: Node2D, kind: String, cell: Vector2i, occupied: Dictionary) -> void:
	occupied[cell] = true

	var holder := Node2D.new()
	holder.name = "%s_%d_%d" % [kind, cell.x, cell.y]
	holder.position = FieldData.cell_to_world(cell)
	parent.add_child(holder)

	var texture: Texture2D = textures.get(kind)
	if texture == null:
		return

	_add_shadow(holder, Vector2(46.0, 20.0))
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(0.0, -float(texture.get_height()) * 0.5)
	holder.add_child(sprite)

	var radius: int = FieldData.DECO_COLLISION.get(kind, 0)
	if radius > 0:
		_solid[cell] = true
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = float(radius)
		shape.shape = circle
		shape.position = Vector2(0.0, -float(radius) * 0.35)
		body.add_child(shape)
		holder.add_child(body)
