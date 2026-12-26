class_name GrasslandField
extends Node2D

const RECRUITMENT_SERVICE_SCRIPT = preload("res://A Story of Growth/NPC/FirstNPC/팀모집관.gd")
const NPC_MANAGER_SCRIPT = preload("res://A Story of Growth/NPC/FirstNPC/field_npc_manager.gd")
const SKILL_CONTROLLER_SCRIPT = preload("res://A Story of Growth/managers/field/field_skill_controller.gd")
const ATTACK_SCRIPT = preload("res://A Story of Growth/units/field/field_attack.gd")

# ============================================================
#  동방 대륙 - 거상 스타일 대형 필드 (80 x 56 칸)
#  - 좌클릭/드래그로 용병을 고르고, 우클릭으로 이동·교전 명령을 내린다
#  - 몬스터를 우클릭하면 용병단이 달려들고, 맞으면 스스로 반격한다
#  - NPC 에게 [E] 로 말을 걸면 상점 · 대장장이 · 의뢰 · 영입이 열린다
# ============================================================

const SEED := 20240607

@onready var ground: TileMapLayer = $Ground
@onready var decor_root: Node2D = $Decor
@onready var entities: Node2D = $Entities
@onready var player: FieldPlayer = $Entities/Player
@onready var camera: Camera2D = $Camera
@onready var hud: FieldHUD = $HUD

var terrain := FieldTerrain.new()
var rng := RandomNumberGenerator.new()
var textures: Dictionary = {}
var party := FieldParty.new()
var npcs: Array[FieldNPC] = []
var dialog: FieldDialog
var control: FieldControl
var npc_services: Node
var npc_manager: FieldNPCManager
var skill_controller: FieldSkillController = SKILL_CONTROLLER_SCRIPT.new()

var _reserved: Dictionary = {}
var _spawn_cells: Array[Vector2i] = []
var _current_region := ""


func _ready() -> void:
	rng.seed = SEED
	textures = PixelArt.build_all_textures(4)

	# 1) 대륙 지형 생성 (설계도 기반)
	terrain.setup(ground, rng)
	var asset_overlay: FieldAssetOverlay = FieldAssetOverlay.new()
	asset_overlay.name = "MapAssets"
	decor_root.add_child(asset_overlay)
	asset_overlay.setup()
	_setup_camera()

	# 2) 용병단 (주인공은 씬에 있는 노드를 그대로 쓴다)
	add_child(party)
	party.setup(entities, hud, textures, FieldData.PARTY, FieldData.START_GOLD)
	party.terrain = terrain
	player.position = FieldData.cell_to_world(FieldData.START_CELL)
	party.build_party(player, FieldData.PARTY)
	_spawn_temporary_training_monster()
	party.set_quest(FieldData.QUEST)

	# 3) 지역별 스폰표로 몬스터 배치
	_protect_cells()
	var spawns: Array = terrain.build_spawns(rng)
	for entry in spawns:
		_spawn_cells.append(entry["cell"])
		_reserved[entry["cell"]] = true
	party.spawn_monsters(spawns, FieldData.MONSTER_TYPES)

	# 4) 건물·장식 → NPC 밀집 배치
	var occupied := FieldDecor.new().build(decor_root, terrain, _reserved, rng)
	npc_manager = NPC_MANAGER_SCRIPT.new()
	npc_manager.setup({
		"npcs": TestNpcList.NPCS,
		"disable_residents": true,
		"map_w": FieldData.MAP_W,
		"map_h": FieldData.MAP_H,
		"bridge_tile": FieldData.Terrain.BRIDGE,
	}, terrain, rng, textures, entities, npcs, _reserved, _spawn_cells, party, camera)
	npc_manager.build_npcs()

	# 5) 대화창
	dialog = FieldDialog.new()
	dialog.name = "Dialog"
	dialog.closed.connect(_on_dialog_closed)
	add_child(dialog)

	# 6) 조작 계층 (선택 · 우클릭 명령 · 카메라 · 길찾기)
	var path_finder := FieldPath.new()
	path_finder.setup(terrain, occupied)

	control = FieldControl.new()
	control.name = "Control"
	add_child(control)
	control.allow_party_selection = true
	control.setup(party, camera, terrain, path_finder)
	control.main_character_changed.connect(_on_main_character_changed)
	hud.set_main_character_callback(Callable(control, "set_main_character_index"))
	control.clicked_ground.connect(_on_ground_clicked)
	control.monster_clicked.connect(_enter_battle)
	npc_services = RECRUITMENT_SERVICE_SCRIPT.new()
	npc_services.name = "NPCServices"
	add_child(npc_services)
	npc_services.setup(party, dialog, hud, control)

	# 7) HUD
	hud.setup(party, textures)
	hud.set_control(control)
	hud.set_active_main_character(party.main_character)
	hud.set_hotkey_selection([party.main_character])
	var windows: FieldWindows = FieldWindows.new()
	windows.name = "FieldWindows"
	add_child(windows)
	windows.set_party(party)
	hud.set_windows(windows)
	hud.set_quest(party.quest)
	hud.log_line("%s 에 도착했습니다. (마을과 사냥터가 이어진 하나의 대륙)" % FieldData.FIELD_NAME, "일반")
	hud.log_line("좌클릭·드래그로 용병을 선택하고 우클릭 이동. 몬스터 좌클릭 = 필드 전투.", "일반")
	hud.log_line("등록된 몬스터 %d마리 / NPC %d명 / 맵 %d x %d칸" % [
		party.monsters.size(), npcs.size(), FieldData.MAP_W, FieldData.MAP_H
	], "일반")


func _spawn_temporary_training_monster() -> void:
	var cell: Vector2i = FieldData.TEMP_TRAINING_MONSTER_CELL
	if terrain == null or not terrain.is_walkable(cell):
		cell = terrain.nearest_free(cell, _reserved) if terrain != null else cell
	var spawn_info: Dictionary = {"cell": cell, "type": "__temporary_training__"}
	var monster_types: Dictionary = FieldData.MONSTER_TYPES.duplicate(true)
	monster_types["__temporary_training__"] = FieldData.TEMP_TRAINING_MONSTER.duplicate(true)
	party.spawn_monsters([spawn_info], monster_types)
	_reserved[cell] = true

# ---------- 초기 배치 보호 ----------


func _protect_cells() -> void:
	_reserved[FieldData.START_CELL] = true
	_reserved[FieldData.VILLAGE_CELL] = true
	for entry in TestNpcList.NPCS:
		_reserved[entry["cell"]] = true
	for entry in FieldData.FIXED_DECO:
		_reserved[entry["cell"]] = true
	# 시작 지점 주변 (용병단이 설 자리)
	for offset in [
		Vector2i(-1, 0),
		Vector2i(1, 0),
		Vector2i(0, -1),
		Vector2i(0, 1),
		Vector2i(-1, 1),
		Vector2i(1, 1),
		Vector2i(0, 2),
	]:
		_reserved[FieldData.START_CELL + offset] = true


func _setup_camera() -> void:
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(FieldData.WORLD_SIZE.x)
	camera.limit_bottom = int(FieldData.WORLD_SIZE.y)
	camera.position_smoothing_enabled = false
	camera.make_current()


# ---------- NPC ----------


func _npc_near(point: Vector2, radius: float) -> FieldNPC:
	return npc_manager.npc_near(point, radius) if npc_manager != null else null


func _update_near_npc() -> void:
	if npc_manager != null:
		npc_manager.update_near_npc()



# ---------- 입력 ----------


func _unhandled_input(event: InputEvent) -> void:
	if dialog != null and dialog.is_open:
		return
	if not (event is InputEventKey) or not event.pressed or (event as InputEventKey).echo:
		return
	match (event as InputEventKey).keycode:
		KEY_E:
			_interact()
		KEY_R:
			party.use_potion()
		KEY_Q:
			_use_leader_skill()


# 필드 몬스터를 클릭하면 별도 씬으로 전환하지 않고 현장에서 교전한다.
func _enter_battle(monster: FieldMonster) -> void:
	if monster == null or not monster.alive:
		return
	var active_units: Array[FieldUnit] = party.active_members()
	ATTACK_SCRIPT.new().order_attack(active_units, monster)
	party.assigned_target = monster
	party.show_order_mark(monster.position, Color("#ff9a7a"))
	hud.log_line("%s 와(과) 필드에서 교전을 시작합니다." % monster.combat_log_name, "전투")








func _on_main_character_changed(unit: FieldUnit) -> void:
	if unit != null:
		hud.set_active_main_character(unit)


func _on_ground_clicked(world: Vector2) -> void:
	var npc := _npc_near(world, 48.0)
	if npc == null:
		return
	var member: FieldUnit = party.nearest_member_to(npc.position, FieldNPC.INTERACT_RANGE)
	if member != null:
		_open_npc(npc)


func _interact() -> void:
	var near_npc := npc_manager.get_near_npc()
	if near_npc != null:
		_open_npc(near_npc)
		return
	hud.log_line("가까이에 상호작용할 NPC 가 없습니다. (NPC 옆에서 [E])", "일반")


func _use_leader_skill() -> void:
	skill_controller.use_leader_skill(party, hud)


func _process(_delta: float) -> void:
	_update_near_npc()
	_update_region()


func _update_region() -> void:
	var region := FieldData.region_at(FieldData.world_to_cell(camera.global_position))
	if region["name"] == _current_region:
		return
	_current_region = region["name"]
	hud.set_region(region["name"], region["hint"])


# ============================================================
#  NPC 대화 / 상점 서비스
# ============================================================


func _on_dialog_closed() -> void:
	party.set_paused(false)
	if control != null:
		control.enabled = true


func _open_npc(npc: FieldNPC) -> void:
	npc_services.open_npc(npc)
