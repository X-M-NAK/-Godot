class_name DaggerData
extends RefCounted

const ITEMS := [
	{
		"id": "dag_01",
		"name": "목제 단검",
		"slot": "weapon",
		"category": "dagger",
		"atk": 4,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 40,
	},
	{
		"id": "dag_02",
		"name": "녹슨 단검",
		"slot": "weapon",
		"category": "dagger",
		"atk": 8,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 95,
	},
	{
		"id": "dag_03",
		"name": "철제 단검",
		"slot": "weapon",
		"category": "dagger",
		"atk": 14,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 240,
	},
	{
		"id": "dag_04",
		"name": "쿠크리",
		"slot": "weapon",
		"category": "dagger",
		"atk": 23,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 680,
	},
	{
		"id": "dag_05",
		"name": "스틸레토",
		"slot": "weapon",
		"category": "dagger",
		"atk": 32,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 1450,
	},
	{
		"id": "dag_06",
		"name": "크리스",
		"slot": "weapon",
		"category": "dagger",
		"atk": 45,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 2700,
	},
]


static func get_all() -> Array:
	return ITEMS
