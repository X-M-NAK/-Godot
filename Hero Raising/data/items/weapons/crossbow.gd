class_name CrossbowData
extends RefCounted

const ITEMS := [
	{
		"id": "cbw_01",
		"name": "나무 석궁",
		"slot": "weapon",
		"category": "crossbow",
		"atk": 8,
		"range": 3,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 65,
	},
	{
		"id": "cbw_02",
		"name": "낡은 경석궁",
		"slot": "weapon",
		"category": "crossbow",
		"atk": 14,
		"range": 4,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 150,
	},
	{
		"id": "cbw_03",
		"name": "철제 석궁",
		"slot": "weapon",
		"category": "crossbow",
		"atk": 22,
		"range": 4,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 360,
	},
	{
		"id": "cbw_04",
		"name": "연노",
		"slot": "weapon",
		"category": "crossbow",
		"atk": 34,
		"range": 4,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 980,
	},
	{
		"id": "cbw_05",
		"name": "중석궁",
		"slot": "weapon",
		"category": "crossbow",
		"atk": 50,
		"range": 5,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 1900,
	},
	{
		"id": "cbw_06",
		"name": "아르발레스트",
		"slot": "weapon",
		"category": "crossbow",
		"atk": 68,
		"range": 5,
		"bonus_stats": { },
		"special": ["pierce"],
		"price": 3650,
	},
]


static func get_all() -> Array:
	return ITEMS
