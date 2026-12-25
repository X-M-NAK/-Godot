class_name SpearData
extends RefCounted

const ITEMS := [
	{
		"id": "spr_01",
		"name": "나무 창",
		"slot": "weapon",
		"category": "spear",
		"atk": 7,
		"range": 2,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 55,
	},
	{
		"id": "spr_02",
		"name": "녹슨 창",
		"slot": "weapon",
		"category": "spear",
		"atk": 13,
		"range": 2,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 130,
	},
	{
		"id": "spr_03",
		"name": "철창",
		"slot": "weapon",
		"category": "spear",
		"atk": 21,
		"range": 2,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 320,
	},
	{
		"id": "spr_04",
		"name": "파르티잔",
		"slot": "weapon",
		"category": "spear",
		"atk": 34,
		"range": 2,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 880,
	},
	{
		"id": "spr_05",
		"name": "할버드",
		"slot": "weapon",
		"category": "spear",
		"atk": 49,
		"range": 2,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 1750,
	},
	{
		"id": "spr_06",
		"name": "윙드 스피어",
		"slot": "weapon",
		"category": "spear",
		"atk": 66,
		"range": 2,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 3400,
	},
]


static func get_all() -> Array:
	return ITEMS
