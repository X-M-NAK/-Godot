class_name SickleData
extends RefCounted

const ITEMS := [
	{
		"id": "sck_01",
		"name": "나무 낫",
		"slot": "weapon",
		"category": "sickle",
		"atk": 6,
		"range": 2,
		"bonus_stats": { },
		"special": ["pull"],
		"price": 50,
	},
	{
		"id": "sck_02",
		"name": "녹슨 낫",
		"slot": "weapon",
		"category": "sickle",
		"atk": 12,
		"range": 2,
		"bonus_stats": { },
		"special": ["pull"],
		"price": 125,
	},
	{
		"id": "sck_03",
		"name": "철제 낫",
		"slot": "weapon",
		"category": "sickle",
		"atk": 19,
		"range": 2,
		"bonus_stats": { },
		"special": ["pull"],
		"price": 310,
	},
	{
		"id": "sck_04",
		"name": "카마",
		"slot": "weapon",
		"category": "sickle",
		"atk": 32,
		"range": 2,
		"bonus_stats": { },
		"special": ["pull"],
		"price": 860,
	},
	{
		"id": "sck_05",
		"name": "쿠사리가마",
		"slot": "weapon",
		"category": "sickle",
		"atk": 46,
		"range": 2,
		"bonus_stats": { },
		"special": ["pull"],
		"price": 1780,
	},
	{
		"id": "sck_06",
		"name": "워 사이드",
		"slot": "weapon",
		"category": "sickle",
		"atk": 65,
		"range": 2,
		"bonus_stats": { },
		"special": ["pull"],
		"price": 3350,
	},
]


static func get_all() -> Array:
	return ITEMS
