class_name MaceData
extends RefCounted

const ITEMS := [
	{
		"id": "mac_01",
		"name": "나무 몽둥이",
		"slot": "weapon",
		"category": "mace",
		"atk": 7,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 50,
	},
	{
		"id": "mac_02",
		"name": "녹슨 철퇴",
		"slot": "weapon",
		"category": "mace",
		"atk": 14,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 130,
	},
	{
		"id": "mac_03",
		"name": "철제 메이스",
		"slot": "weapon",
		"category": "mace",
		"atk": 22,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 310,
	},
	{
		"id": "mac_04",
		"name": "모닝스타",
		"slot": "weapon",
		"category": "mace",
		"atk": 36,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 900,
	},
	{
		"id": "mac_05",
		"name": "플레일",
		"slot": "weapon",
		"category": "mace",
		"atk": 48,
		"range": 2,
		"bonus_stats": { },
		"special": [],
		"price": 1700,
	},
	{
		"id": "mac_06",
		"name": "워해머",
		"slot": "weapon",
		"category": "mace",
		"atk": 68,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 3150,
	},
]


static func get_all() -> Array:
	return ITEMS
