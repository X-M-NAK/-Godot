class_name FieldData
extends RefCounted

# ============================================================
#  동방 대륙 - 마을과 사냥터가 분리되지 않은 하나의 거대한 필드
#  (천하제일상 거상 스타일: 별도 전투 화면 없이 이 필드 안에서
#   선택 → 이동 명령 → 실시간 교전 → 상점·의뢰가 모두 이루어진다)
#  - 지형은 씬에 구워 두지 않고 이 설계도로 게임 시작 시 생성한다 (320 x 224 칸)
# ============================================================

# --- 필드 규격: 총 면적을 기존의 20배로 확장 ---
const TILE: int = 64
const MAP_W: int = 320
const MAP_H: int = 280
const WORLD_SIZE := Vector2(MAP_W * TILE, MAP_H * TILE)

const FIELD_NAME := "동방 대륙"
const FIELD_SUBTITLE := "항구 마을 · 초원 · 들개 언덕 · 고블린 대삼림"
const START_CELL := Vector2i(12, 38) # 항구 마을 광장 (용병단 시작)
const VILLAGE_CELL := Vector2i(12, 42) # 마을 중심 (전멸 시 후퇴 지점)
const START_GOLD := 800
const MAX_PARTY := 8 # 주인공 + 동행 용병 7명까지

# 촌장 의뢰
const QUEST := {
	"monster": "들개",
	"required": 8,
	"reward": 1200,
	"progress": 0,
	"claimed": false,
}

# NPC 서비스 가격
const INN_PRICE := 40
const TRAIN_PRICE := 160
const RECRUIT_PRICE := 900

# --- 지형 ---
enum Terrain {
	GRASS,
	GRASS_FLOWER,
	DIRT,
	WATER,
	SAND,
	FOREST,
	CLIFF,
	BRIDGE,
}

const TILE_PATHS := {
	Terrain.GRASS: "res://assets/field/tiles/grass.png",
	Terrain.GRASS_FLOWER: "res://assets/field/tiles/grass_flower.png",
	Terrain.DIRT: "res://assets/field/tiles/dirt.png",
	Terrain.WATER: "res://assets/field/tiles/water.png",
	Terrain.SAND: "res://assets/field/tiles/sand.png",
	Terrain.FOREST: "res://assets/field/tiles/forest_floor.png",
	Terrain.CLIFF: "res://assets/field/tiles/cliff.png",
	Terrain.BRIDGE: "res://assets/field/tiles/bridge.png",
}

const MAP_TILE_ASSETS: Array[String] = ["res://Ai tile set/2.png", "res://Ai tile set/1_10.png"]

const BLOCKING_TILES := [Terrain.WATER, Terrain.CLIFF]
const ROAD_TILES := [Terrain.DIRT, Terrain.BRIDGE]

# 대륙 설계도: 앞에서부터 순서대로 덮어쓴다 (물가 모래 → 물 → 숲 → 길 → 다리)
const TERRAIN_PLAN := [
	# 1) 기본 잔디 + 외곽 절벽
	{"tile": Terrain.GRASS, "x": 0, "y": 0, "w": MAP_W, "h": MAP_H},
	{"tile": Terrain.CLIFF, "x": 0, "y": 0, "w": MAP_W, "h": 1},
	{"tile": Terrain.CLIFF, "x": 0, "y": MAP_H - 1, "w": MAP_W, "h": 1},
	{"tile": Terrain.CLIFF, "x": 0, "y": 0, "w": 1, "h": MAP_H},
	{"tile": Terrain.CLIFF, "x": MAP_W - 1, "y": 0, "w": 1, "h": MAP_H},
	# 2) 물가 모래 (먼저 깔고 그 안쪽을 물로 덮는다)
	{"tile": Terrain.SAND, "x": 66, "y": 1, "w": 10, "h": MAP_H - 2}, # 큰 강 둑
	{"tile": Terrain.SAND, "x": 10, "y": 46, "w": 14, "h": 14}, # 마을 연못 둑
	{"tile": Terrain.SAND, "x": 98, "y": 8, "w": 30, "h": 26}, # 북동 호수 둑
	{"tile": Terrain.SAND, "x": 70, "y": 94, "w": 50, "h": 16}, # 남부 해안
	# 3) 물
	{"tile": Terrain.WATER, "x": 68, "y": 1, "w": 4, "h": MAP_H - 2}, # 남북으로 흐르는 큰 강
	{"tile": Terrain.WATER, "x": 12, "y": 48, "w": 10, "h": 10}, # 마을 연못
	{"tile": Terrain.WATER, "x": 100, "y": 10, "w": 26, "h": 22}, # 북동 호수
	{"tile": Terrain.WATER, "x": 72, "y": 96, "w": 46, "h": 14}, # 남부 바다
	# 4) 산맥·바위 지대
	{"tile": Terrain.CLIFF, "x": 76, "y": 2, "w": 22, "h": 4}, # 북부 산맥
	{"tile": Terrain.CLIFF, "x": 48, "y": 40, "w": 4, "h": 8}, # 마을 북동 바위
	{"tile": Terrain.CLIFF, "x": 80, "y": 54, "w": 6, "h": 4}, # 들개 언덕 바위
	{"tile": Terrain.CLIFF, "x": 112, "y": 36, "w": 4, "h": 6}, # 대삼림 입구 바위
	{"tile": Terrain.CLIFF, "x": 112, "y": 60, "w": 4, "h": 6},
	{"tile": Terrain.CLIFF, "x": 120, "y": 96, "w": 10, "h": 8}, # 남동 해안 절벽
	{"tile": Terrain.CLIFF, "x": 56, "y": 90, "w": 8, "h": 6}, # 남부 바위
	# 5) 숲 바닥 (숲 자체는 자연 산포로 유기적인 경계를 만든다)
	{"tile": Terrain.FOREST, "x": 116, "y": 2, "w": 42, "h": MAP_H - 4}, # 고블린 대삼림
	{"tile": Terrain.FOREST, "x": 76, "y": 8, "w": 22, "h": 16}, # 북부 숲
	# 6) 길 (마을 광장 · 대로 · 샛길 · 야영지)
	{"tile": Terrain.DIRT, "x": 8, "y": 60, "w": 38, "h": 34}, # 항구 마을 광장
	{"tile": Terrain.DIRT, "x": 2, "y": 64, "w": MAP_W - 4, "h": 4}, # 동서 대로
	{"tile": Terrain.DIRT, "x": 24, "y": 28, "w": 2, "h": 36}, # 마을 북쪽 샛길
	{"tile": Terrain.DIRT, "x": 24, "y": 32, "w": 44, "h": 4}, # 북부 목초지 길 (서안)
	{"tile": Terrain.DIRT, "x": 72, "y": 32, "w": 24, "h": 4}, # 북부 목초지 길 (동안)
	{"tile": Terrain.DIRT, "x": 40, "y": 88, "w": 28, "h": 4}, # 남부로 나가는 길
	{"tile": Terrain.DIRT, "x": 72, "y": 88, "w": 6, "h": 4}, # 남부 야영지 진입
	{"tile": Terrain.DIRT, "x": 72, "y": 84, "w": 14, "h": 12}, # 남부 야영지
	{"tile": Terrain.DIRT, "x": 96, "y": 48, "w": 20, "h": 4}, # 초원 → 삼림 사냥로
	{"tile": Terrain.DIRT, "x": 116, "y": 48, "w": 42, "h": 4}, # 삼림 사냥로
	{"tile": Terrain.DIRT, "x": 124, "y": 40, "w": 14, "h": 14}, # 동부 초소
	# 7) 다리 (강을 건너는 세 곳)
	{"tile": Terrain.BRIDGE, "x": 68, "y": 32, "w": 4, "h": 4},
	{"tile": Terrain.BRIDGE, "x": 68, "y": 64, "w": 4, "h": 4},
	{"tile": Terrain.BRIDGE, "x": 68, "y": 88, "w": 4, "h": 4},
]

# 자연 산포: 노이즈로 유기적인 경계/변화를 만든다 (only_on 타일 위에만 덮어쓴다)
const NATURAL_PLAN := [
	{
		"tile": Terrain.FOREST,
		"x": 116,
		"y": 2,
		"w": 42,
		"h": MAP_H - 4,
		"freq": 0.0425,
		"threshold": 0.34,
		"only_on": [Terrain.GRASS, Terrain.FOREST],
	}, # 대삼림 가장자리를 들쭉날쭉하게
	{
		"tile": Terrain.GRASS,
		"x": 116,
		"y": 2,
		"w": 42,
		"h": MAP_H - 4,
		"freq": 0.09,
		"threshold": 0.55,
		"only_on": [Terrain.FOREST],
	}, # 숲 속 공터
	{
		"tile": Terrain.FOREST,
		"x": 76,
		"y": 6,
		"w": 22,
		"h": 20,
		"freq": 0.075,
		"threshold": 0.40,
		"only_on": [Terrain.GRASS, Terrain.FOREST],
	},
	{
		"tile": Terrain.GRASS_FLOWER,
		"x": 2,
		"y": 2,
		"w": MAP_W - 4,
		"h": MAP_H - 4,
		"freq": 0.225,
		"threshold": 0.58,
		"only_on": [Terrain.GRASS],
	},
]

# --- 지역 (HUD 안내 / 몬스터 난이도 / 몬스터 스폰표) ---
# "monsters" 목록이 곧 스폰표다 (이름이 중복되면 그만큼 자주 나온다)
const REGIONS := [
	{
		"name": "항구 마을",
		"hint": "상점 · 대장장이 · 여관 · 용병길드 (안전 구역)",
		"rect": Rect2i(4, 48, 62, 48),
		"monsters": [],
	},
	{
		"name": "강변 초원",
		"hint": "Lv.1~3  ·  도둑고양이 출몰",
		"rect": Rect2i(72, 36, 26, 44),
		"monsters": ["cat", "cat", "cat", "cat", "cat", "dog", "dog"],
	},
	{
		"name": "북부 목초지",
		"hint": "Lv.1~5  ·  너른 풀밭 사냥터",
		"rect": Rect2i(72, 4, 26, 28),
		"monsters": ["cat", "cat", "cat", "dog"],
	},
	{
		"name": "들개 언덕",
		"hint": "Lv.4~9  ·  들개 무리와 우두머리",
		"rect": Rect2i(98, 32, 18, 56),
		"monsters": ["dog", "dog", "dog", "dog", "dog", "dog", "dog", "alpha_dog"],
	},
	{
		"name": "남부 야영지",
		"hint": "Lv.3~9  ·  해안 가도 사냥터",
		"rect": Rect2i(72, 76, 30, 20),
		"monsters": ["dog", "dog", "dog", "cat", "goblin"],
	},
	{
		"name": "동부 초소",
		"hint": "Lv.8~13  ·  삼림 감시 초소",
		"rect": Rect2i(120, 36, 20, 20),
		"monsters": ["goblin", "goblin"],
	},
	{
		"name": "고블린 대삼림",
		"hint": "Lv.8~15  ·  고블린 전사가 지키는 깊은 숲",
		"rect": Rect2i(116, 2, 42, 216),
		"monsters": [
			"goblin", "goblin", "goblin", "goblin", "goblin", "goblin",
			"goblin", "goblin", "goblin", "goblin", "goblin", "goblin",
			"goblin_warrior",
		],
	},
]

# --- 몬스터 ---
const MONSTER_TYPES := {
	"cat": {
		"name": "도둑고양이",
		"tex_key": "cat",
		"level": 2,
		"hp": 45,
		"atk": 7,
		"exp": 25,
		"gold": 15,
		"respawn": 12.0,
		"weapon_name": "발톱",
		"weapon_category": "claw",
		"range": 1,
	},
	"dog": {
		"name": "들개",
		"tex_key": "dog",
		"level": 5,
		"hp": 75,
		"atk": 12,
		"exp": 40,
		"gold": 28,
		"respawn": 16.0,
		"weapon_name": "이빨",
		"weapon_category": "claw",
		"range": 1,
	},
	"alpha_dog": {
		"name": "우두머리 들개",
		"tex_key": "dog",
		"tint": Color(1.3, 0.72, 0.68),
		"level": 9,
		"hp": 160,
		"atk": 18,
		"exp": 100,
		"gold": 75,
		"respawn": 26.0,
		"weapon_name": "송곳니",
		"weapon_category": "claw",
		"range": 1,
	},
	"goblin": {
		"name": "숲 고블린",
		"tex_key": "goblin",
		"level": 9,
		"hp": 120,
		"atk": 17,
		"exp": 70,
		"gold": 50,
		"respawn": 20.0,
		"weapon_name": "몽둥이",
		"weapon_category": "mace",
		"range": 1,
	},
	"goblin_warrior": {
		"name": "고블린 전사",
		"tex_key": "goblin",
		"tint": Color(0.78, 1.18, 0.82),
		"level": 14,
		"hp": 210,
		"atk": 25,
		"exp": 150,
		"gold": 110,
		"respawn": 30.0,
		"weapon_name": "철퇴",
		"weapon_category": "mace",
		"range": 1,
	},
}

# --- 장식물(나무·바위)과 건물/시설 ---
const DECO_PATHS := {
	"pine": "res://assets/field/deco/tree_pine.png",
	"broadleaf": "res://assets/field/deco/tree_broadleaf.png",
	"bush": "res://assets/field/deco/bush.png",
	"boulder": "res://assets/field/deco/boulder.png",
	"signpost": "res://assets/field/deco/signpost.png",
	"house_small": "res://assets/field/deco/house_small.png",
	"house_large": "res://assets/field/deco/house_large.png",
	"market_stall": "res://assets/field/deco/market_stall.png",
	"well": "res://assets/field/deco/well.png",
	"fence": "res://assets/field/deco/fence.png",
	"crates": "res://assets/field/deco/crates.png",
	"tent": "res://assets/field/deco/tent.png",
}

# 원형 충돌 (나무·바위 등)
const DECO_COLLISION := {"pine": 18, "broadleaf": 18, "bush": 0, "boulder": 22, "signpost": 8}

# 건물 계열: 발밑 사각 충돌 (가로 × 세로)
const BUILDING_COLLISION := {
	"house_small": Vector2(96.0, 30.0),
	"house_large": Vector2(100.0, 32.0),
	"market_stall": Vector2(84.0, 26.0),
	"well": Vector2(58.0, 30.0),
	"fence": Vector2(52.0, 12.0),
	"crates": Vector2(44.0, 18.0),
	"tent": Vector2(104.0, 26.0),
}

# 발밑을 칸 아래쪽에 붙이는 오프셋 (건물이 길을 막지 않도록 배치 시 주의)
const BUILDING_BASE_OFFSET := 28.0

const BUILDINGS := [
	# 항구 마을 북쪽 집줄 (대로 y32 보다 위, 충돌이 길에 닿지 않게 y30)
	{"deco": "house_large", "cell": Vector2i(5, 30)},
	{"deco": "house_small", "cell": Vector2i(9, 30), "scale": 0.9},
	{"deco": "house_large", "cell": Vector2i(14, 30)},
	{"deco": "house_small", "cell": Vector2i(18, 30), "scale": 0.9},
	{"deco": "house_large", "cell": Vector2i(22, 30)},
	# 광장 시설
	{"deco": "well", "cell": Vector2i(11, 36), "scale": 0.72},
	{"deco": "market_stall", "cell": Vector2i(7, 37), "scale": 0.85},
	{"deco": "market_stall", "cell": Vector2i(16, 37), "scale": 0.85},
	{"deco": "crates", "cell": Vector2i(4, 36), "scale": 0.8},
	{"deco": "crates", "cell": Vector2i(21, 37), "scale": 0.8},
	# 훈련장 울타리
	{"deco": "fence", "cell": Vector2i(3, 38)},
	{"deco": "fence", "cell": Vector2i(5, 38)},
	{"deco": "fence", "cell": Vector2i(3, 40)},
	# 용병길드 천막 · 장비 보관
	{"deco": "tent", "cell": Vector2i(19, 41), "scale": 0.9},
	{"deco": "crates", "cell": Vector2i(21, 38), "scale": 0.8},
	# 남쪽 집줄 (여관 포함)
	{"deco": "house_large", "cell": Vector2i(6, 45)},
	{"deco": "house_large", "cell": Vector2i(12, 45)},
	{"deco": "house_small", "cell": Vector2i(17, 45), "scale": 0.9},
	{"deco": "house_small", "cell": Vector2i(21, 45), "scale": 0.9},
	# 남부 해안 야영지
	{"deco": "market_stall", "cell": Vector2i(39, 42), "scale": 0.8},
	{"deco": "tent", "cell": Vector2i(41, 44), "scale": 0.9},
	{"deco": "crates", "cell": Vector2i(38, 46), "scale": 0.7},
	{"deco": "fence", "cell": Vector2i(36, 47)},
	# 동부 삼림 초소
	{"deco": "market_stall", "cell": Vector2i(64, 21), "scale": 0.8},
	{"deco": "tent", "cell": Vector2i(66, 24), "scale": 0.9},
	{"deco": "crates", "cell": Vector2i(63, 26), "scale": 0.7},
	{"deco": "fence", "cell": Vector2i(68, 25)},
	# 북부 목초지 사냥꾼 야영지
	{"deco": "tent", "cell": Vector2i(44, 19), "scale": 0.9},
	{"deco": "crates", "cell": Vector2i(45, 21), "scale": 0.7},
	# 삼림 안쪽 오두막
	{"deco": "house_small", "cell": Vector2i(60, 40), "scale": 0.9},
	{"deco": "tent", "cell": Vector2i(72, 30), "scale": 0.9},
	{"deco": "crates", "cell": Vector2i(73, 32), "scale": 0.7},
]

const FIXED_DECO := [
	{"deco": "signpost", "cell": Vector2i(26, 32)},
	{"deco": "signpost", "cell": Vector2i(37, 32)},
	{"deco": "signpost", "cell": Vector2i(10, 29)},
	{"deco": "signpost", "cell": Vector2i(30, 17)},
	{"deco": "signpost", "cell": Vector2i(48, 24)},
	{"deco": "signpost", "cell": Vector2i(58, 24)},
	{"deco": "boulder", "cell": Vector2i(23, 21)},
	{"deco": "boulder", "cell": Vector2i(43, 27)},
	{"deco": "boulder", "cell": Vector2i(57, 33)},
	{"deco": "boulder", "cell": Vector2i(75, 10)},
	{"deco": "boulder", "cell": Vector2i(31, 46)},
]

# --- 마을·야영지 기능 NPC (고정 배치) ---
const NPCS := [
	{"type": "elder", "name": "데인", "role": "촌장", "cell": Vector2i(12, 35)},
	{"type": "blacksmith", "name": "한스", "role": "대장장이", "cell": Vector2i(8, 35)},
	{"type": "shop", "name": "헤르메스", "role": "잡화상", "cell": Vector2i(16, 35)},
	{"type": "storage", "name": "도일", "role": "장비 보관", "cell": Vector2i(20, 38)},
	{"type": "trainer", "name": "렐", "role": "훈련교관", "cell": Vector2i(4, 39)},
	{"type": "guild", "name": "케인", "role": "용병길드", "cell": Vector2i(19, 39)},
	{"type": "inn", "name": "미르", "role": "여관 주인", "cell": Vector2i(12, 43)},
	{"type": "guard", "name": "라스", "role": "경비병", "cell": Vector2i(25, 32)},
	{"type": "guard", "name": "토마", "role": "경비병", "cell": Vector2i(32, 32)},
	{"type": "hunter", "name": "벤", "role": "사냥꾼", "cell": Vector2i(42, 17)},
	{"type": "supply", "name": "보라", "role": "야영지 상인", "cell": Vector2i(40, 44)},
	{"type": "supply", "name": "네아", "role": "야영지 상인", "cell": Vector2i(65, 23)},
]

# --- 주민 NPC 흩뿌리기 (밀집 + 고른 분포) ---
const NPC_SPREAD := {
	"step": 6, # 6타일 간격으로 넓게 분산
	"chance": 0.12, # 배경 주민은 적게 배치
	"village_chance": 0.28, # 마을 중심부에만 주민을 둔다
	"forest_penalty": 0.35, # 숲 속은 드물게
	"margin": 2,
	"monster_avoid": 2.5, # 몬스터 스폰에서 이 타일 수 이내면 피한다
	"max": 36, # 주민 NPC 최대 수
}

const RESIDENT_ROLES := [
	"주민",
	"상인",
	"농부",
	"어부",
	"여행자",
	"나무꾼",
	"약초꾼",
	"아이",
	"사냥꾼 지망생",
	"떠돌이 무용담꾼",
	"뱃사공",
	"광부",
	"순례자",
	"대장장이 견습생",
]

const NPC_LINES := [
	"이 대륙은 마을과 사냥터가 이어져 있어 한 바퀴 돌면 며칠이 걸린다네.",
	"강 건너 초원에는 도둑고양이가 많아. 초보 용병에게 딱이지.",
	"들개 언덕에는 우두머리 들개가 버티고 있으니 조심하게.",
	"삼림 깊은 곳에는 고블린 전사가 있네. 혼자 가면 큰일 나지.",
	"무기마다 사거리가 다르다네. 창은 검보다 한 칸 더 멀리 닿지.",
	"활은 멀리서 쏠 수 있어서 붙지 않고도 사냥할 수 있다네.",
	"대장장이 한스에게 가면 더 좋은 무기를 살 수 있지.",
	"용병을 더 영입하면 여럿을 한꺼번에 몰고 다닐 수 있지.",
	"여관에서 쉬면 상처가 다 낫는다네. 값도 싸지.",
	"촌장 데인이 의뢰를 내걸었어. 들개를 잡아 오라던데.",
	"물약은 항상 두세 개 챙겨 다니게. 쓰러지면 큰일이지.",
	"우클릭으로 이동하고, 좌클릭으로 용병을 골라 보게. 드래그하면 여럿이 한 번에 잡히지.",
	"해안 야영지까지 가면 멀리서도 물약을 살 수 있다네.",
	"삼림 사냥로를 따라가면 동부 초소가 나오지.",
	"이 근처 우물은 물이 차가워서 여름에 최고라네.",
	"북쪽 목초지는 넓어서 사냥하기 좋다네.",
]

# --- 물약 (잡화상/야영지 상인) ---
const POTIONS := [
	{"id": "small", "name": "회복 물약", "price": 60, "desc": "용병단 전원 HP 50% 회복"},
	{"id": "big", "name": "대형 회복 물약", "price": 180, "desc": "용병단 전원 HP 100% 회복"},
]

# --- 무기 상점 (대장장이): 무기 분류별로 프로젝트 Item/weapon 데이터를 그대로 사용 ---
const WEAPON_SHOP_CATEGORIES := ["one-handed sword", "spear", "bow", "two-handed sword", "mace"]

# --- 용병단 초기 데이터 (거상식: 다수를 골라 몰고 다니는 부대) ---
const PARTY := [
	{
		"name": "검사",
		"character_name": "검사",
		"job": "검사",
		"tex_key": "hero",
		"level": 1,
		"exp": 0,
		"hp": 120,
		"max_hp": 120,
		"atk": 18,
		"weapon": {
			"id": "ohs_03",
			"name": "철검",
			"category": "one-handed sword",
			"atk": 18,
			"range": 1,
			"special": [],
		},
		"skills": [],
	},
	{
		"name": "창술사",
		"job": "창병",
		"tex_key": "lancer",
		"level": 1,
		"exp": 0,
		"hp": 105,
		"max_hp": 105,
		"atk": 16,
		"weapon": {
			"id": "spr_03",
			"name": "철창",
			"category": "spear",
			"atk": 21,
			"range": 2,
			"special": ["pierce"],
		},
		"skills": [],
	},
	{
		"name": "궁수",
		"job": "궁수",
		"tex_key": "archer",
		"level": 1,
		"exp": 0,
		"hp": 85,
		"max_hp": 85,
		"atk": 14,
		"weapon": {
			"id": "bow_03",
			"name": "철제 단궁",
			"category": "bow",
			"atk": 17,
			"range": 5,
			"special": ["indirect_arc"],
		},
		"skills": [],
	},
	{
		"name": "방패병",
		"job": "검사",
		"tex_key": "hero",
		"level": 1,
		"exp": 0,
		"hp": 150,
		"max_hp": 150,
		"atk": 14,
		"weapon": {
			"id": "ohs_03",
			"name": "철검",
			"category": "one-handed sword",
			"atk": 18,
			"range": 1,
			"special": [],
		},
		"skills": [],
	},
	{
		"name": "창병",
		"job": "창병",
		"tex_key": "lancer",
		"level": 1,
		"exp": 0,
		"hp": 110,
		"max_hp": 110,
		"atk": 15,
		"weapon": {
			"id": "spr_02",
			"name": "녹슨 창",
			"category": "spear",
			"atk": 13,
			"range": 2,
			"special": [],
		},
		"skills": [],
	},
]


# --- 좌표 헬퍼 ---
static func is_walkable_tile(tile: int) -> bool:
	return tile >= 0 and not BLOCKING_TILES.has(tile)


static func is_road_tile(tile: int) -> bool:
	return ROAD_TILES.has(tile)


static func is_water_tile(tile: int) -> bool:
	return tile == Terrain.WATER


static func cell_to_world(cell: Vector2i) -> Vector2:
	var half := float(TILE) * 0.5
	return Vector2(float(cell.x * TILE) + half, float(cell.y * TILE) + half)


static func world_to_cell(world: Vector2) -> Vector2i:
	return Vector2i(floori(world.x / float(TILE)), floori(world.y / float(TILE)))


static func region_at(cell: Vector2i) -> Dictionary:
	for region in REGIONS:
		if (region["rect"] as Rect2i).has_point(cell):
			return region
	return {"name": FIELD_NAME, "hint": FIELD_SUBTITLE}


static func clamp_to_map(world: Vector2) -> Vector2:
	return Vector2(
		clampf(world.x, float(TILE), WORLD_SIZE.x - float(TILE)),
		clampf(world.y, float(TILE), WORLD_SIZE.y - float(TILE))
	)
