class_name ClawData
extends RefCounted

const ITEMS := [
	{
		"id": "clw_01",
		"name": "나무 갈퀴",
		"slot": "weapon",
		"category": "claw",
		"atk": 5,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 45,
	},
	{
		"id": "clw_02",
		"name": "녹슨 클로",
		"slot": "weapon",
		"category": "claw",
		"atk": 10,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 115,
	},
	{
		"id": "clw_03",
		"name": "철제 클로",
		"slot": "weapon",
		"category": "claw",
		"atk": 17,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 290,
	},
	{
		"id": "clw_04",
		"name": "바그 나크",
		"slot": "weapon",
		"category": "claw",
		"atk": 28,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 820,
	},
	{
		"id": "clw_05",
		"name": "수코",
		"slot": "weapon",
		"category": "claw",
		"atk": 40,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 1650,
	},
	{
		"id": "clw_06",
		"name": "카타르",
		"slot": "weapon",
		"category": "claw",
		"atk": 56,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 3100,
	},
]


static func get_all() -> Array:
	return ITEMS
