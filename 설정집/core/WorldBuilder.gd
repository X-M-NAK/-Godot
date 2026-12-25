class_name GameWorldBuilder
extends RefCounted

# 월드 기본 크기 상수
const WORLD_SIZE := Vector2(2400, 1200)

# 1. 마을 및 소속 NPC 통합 데이터
const TOWN_DATA := [
	{
		"name": "시작의 섬",
		"pos": Vector2(150, 150),
		"size": Vector2(950, 720),
		"color": Color(0.75, 0.7, 0.55),
		"npcs": [
			{
				"name": "데인",
				"role": "촌장",
				"type": "quest",
				"tex_key": "npc",
				"pos": Vector2(160, 200),
				"tint": Color(1.0, 0.95, 0.85),
			},
			{
				"name": "헤르메스",
				"role": "잡화상",
				"type": "shop",
				"tex_key": "npc",
				"pos": Vector2(460, 200),
				"tint": Color(0.85, 1.0, 0.85),
			},
			{
				"name": "한스",
				"role": "대장장이",
				"type": "blacksmith",
				"tex_key": "npc",
				"pos": Vector2(160, 460),
				"tint": Color(1.0, 0.85, 0.85),
			},
			{
				"name": "렐",
				"role": "훈련교관",
				"type": "trainer",
				"tex_key": "npc",
				"pos": Vector2(460, 460),
				"tint": Color(0.85, 0.9, 1.0),
			},
			{
				"name": "케인",
				"role": "용병길드",
				"type": "guild",
				"tex_key": "npc",
				"pos": Vector2(760, 330),
				"tint": Color(1.0, 0.85, 0.45),
			},
		],
	},
	{
		"name": "아덴",
		"pos": Vector2(1600, 250),
		"size": Vector2(420, 300),
		"color": Color(0.32, 0.30, 0.38, 0.45),
		"npcs": [],
	},
]

# 2. 사냥터 필드 몬스터 데이터 (시작의 섬 외곽 배치)
const MONSTER_DATA := [
	{
		"name": "도둑고양이",
		"tex_key": "cat",
		"hp": 45,
		"atk": 7,
		"exp": 25,
		"gold": 15,
		"pos": Vector2(1220, 260),
	},
	{
		"name": "도둑고양이",
		"tex_key": "cat",
		"hp": 45,
		"atk": 7,
		"exp": 25,
		"gold": 15,
		"pos": Vector2(1300, 450),
	},
	{
		"name": "들개",
		"tex_key": "dog",
		"hp": 75,
		"atk": 12,
		"exp": 40,
		"gold": 28,
		"pos": Vector2(1250, 680),
	},
	{
		"name": "들개",
		"tex_key": "dog",
		"hp": 75,
		"atk": 12,
		"exp": 40,
		"gold": 28,
		"pos": Vector2(1400, 820),
	},
	{
		"name": "숲 고블린",
		"tex_key": "goblin",
		"hp": 120,
		"atk": 18,
		"exp": 70,
		"gold": 50,
		"pos": Vector2(1650, 700),
	},
	{
		"name": "숲 고블린",
		"tex_key": "goblin",
		"hp": 120,
		"atk": 18,
		"exp": 70,
		"gold": 50,
		"pos": Vector2(1800, 850),
	},
]


# --- [메인 호출 함수] 월드 전체 일괄 생성 ---
static func build_world(
	root: Node2D,
	char_textures: Dictionary,
	on_npc_clicked: Callable,
	on_monster_clicked: Callable,
) -> Dictionary:
	var world_refs := { "towns": [], "npcs": [], "field_monsters": [] }

	# 1. 대륙 배경 및 구역 표지판
	_create_map_backgrounds(root)

	# 2. 마을 구역 및 각 마을 소속 NPC 배치
	for t_cfg in TOWN_DATA:
		var town_res = _create_town(root, t_cfg, char_textures, on_npc_clicked)
		world_refs["towns"].append(town_res["rect"])
		world_refs["npcs"].append_array(town_res["npcs"])

	# 3. 필드 몬스터 배치
	for m_cfg in MONSTER_DATA:
		var tex = char_textures.get(m_cfg["tex_key"])
		var m_info = _create_field_monster(root, m_cfg, tex, on_monster_clicked)
		world_refs["field_monsters"].append(m_info)

	return world_refs

# --- [내부 생성 헬퍼 함수들] ---


# 전체 월드 바닥 및 상단 지역 안내 표지판
static func _create_map_backgrounds(root: Node2D):
	var bg = ColorRect.new()
	bg.size = WORLD_SIZE
	bg.position = Vector2.ZERO
	bg.color = Color(0.18, 0.28, 0.16)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.z_index = -10
	root.add_child(bg)

	var region_lbl = Label.new()
	region_lbl.text = "세계: 더월드 | 지역: 중간계"
	region_lbl.position = Vector2(40, 20)
	region_lbl.add_theme_font_size_override("font_size", 18)
	region_lbl.add_theme_color_override("font_color", Color(0.95, 0.9, 0.7))
	root.add_child(region_lbl)


# 마을 안전지대 영역, 간판, 내부 NPC 일괄 생성
static func _create_town(
	root: Node2D,
	cfg: Dictionary,
	char_textures: Dictionary,
	on_npc_clicked: Callable,
) -> Dictionary:
	var rect = ColorRect.new()
	rect.size = cfg["size"]
	rect.position = cfg["pos"]
	rect.color = cfg["color"]
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.z_index = -5
	root.add_child(rect)

	var lbl = Label.new()
	lbl.text = "[ " + cfg["name"] + " ]"
	lbl.position = Vector2(cfg["pos"].x + 12, cfg["pos"].y - 28)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6))
	root.add_child(lbl)

	var created_npcs := []
	for n_cfg in cfg.get("npcs", []):
		# 마을 시작 좌표(cfg["pos"])를 기준으로 내부 상대 좌표 배치
		var world_npc_pos: Vector2 = cfg["pos"] + n_cfg["pos"]
		var tex = char_textures.get(n_cfg.get("tex_key", "npc"))
		var npc_node = _create_npc(root, n_cfg, world_npc_pos, tex, on_npc_clicked)
		created_npcs.append(npc_node)

	return { "rect": rect, "npcs": created_npcs }


# NPC 노드, 개별 색조(tint) 및 클릭 판정 생성
static func _create_npc(
	root: Node2D,
	cfg: Dictionary,
	world_pos: Vector2,
	tex: Texture2D,
	on_clicked: Callable,
) -> Node2D:
	var holder = Node2D.new()
	holder.position = world_pos
	root.add_child(holder)

	var spr = Sprite2D.new()
	if tex != null:
		spr.texture = tex
	spr.scale = Vector2(0.55, 0.55)
	if cfg.has("tint"):
		spr.modulate = cfg["tint"]
	holder.add_child(spr)

	var lbl = Label.new()
	lbl.text = cfg["name"] + "\n(" + cfg["role"] + ")"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-55, -62)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
	holder.add_child(lbl)

	var btn = Button.new()
	btn.size = Vector2(64, 64)
	btn.position = Vector2(-32, -32)
	btn.flat = true
	var npc_type = cfg.get("type", "quest")
	btn.pressed.connect(
		func():
			on_clicked.call(npc_type, cfg["name"]),
	)
	holder.add_child(btn)

	return holder


# 필드 몬스터 생성 및 전투 진입 데이터 반환
static func _create_field_monster(
	root: Node2D,
	cfg: Dictionary,
	tex: Texture2D,
	on_clicked: Callable,
) -> Dictionary:
	var holder = Node2D.new()
	holder.position = cfg["pos"]
	root.add_child(holder)

	var spr = Sprite2D.new()
	if tex != null:
		spr.texture = tex
	spr.scale = Vector2(0.55, 0.55)
	holder.add_child(spr)

	var lbl = Label.new()
	lbl.text = cfg["name"] + " (HP:" + str(cfg["hp"]) + ")"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-55, -55)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
	holder.add_child(lbl)

	var m_info := {
		"node": holder,
		"sprite": spr,
		"label": lbl,
		"name": cfg["name"],
		"tex_key": cfg["tex_key"],
		"hp": cfg["hp"],
		"max_hp": cfg["hp"],
		"atk": cfg["atk"],
		"exp": cfg["exp"],
		"gold": cfg["gold"],
		"spawn_pos": cfg["pos"],
		"alive": true,
	}

	var btn = Button.new()
	btn.size = Vector2(64, 64)
	btn.position = Vector2(-32, -32)
	btn.flat = true
	btn.pressed.connect(
		func():
			on_clicked.call(m_info),
	)
	holder.add_child(btn)

	return m_info
