class_name AxeData
extends RefCounted

const ITEMS := [
	{
		"id": "axe_01",
		"name": "나무 도끼",
		"slot": "weapon",
		"category": "axe",
		"atk": 8,
		"range": 1,
		"bonus_stats": { },
		"special": ["cleave_horizontal"],
		"price": 60,
	},
	{
		"id": "axe_02",
		"name": "녹슨 도끼",
		"slot": "weapon",
		"category": "axe",
		"atk": 15,
		"range": 1,
		"bonus_stats": { },
		"special": ["cleave_horizontal"],
		"price": 140,
	},
	{
		"id": "axe_03",
		"name": "철도끼",
		"slot": "weapon",
		"category": "axe",
		"atk": 24,
		"range": 1,
		"bonus_stats": { },
		"special": ["cleave_horizontal"],
		"price": 340,
	},
	{
		"id": "axe_04",
		"name": "토마호크",
		"slot": "weapon",
		"category": "axe",
		"atk": 35,
		"range": 2,
		"bonus_stats": { },
		"special": ["cleave_horizontal"],
		"price": 850,
	},
	{
		"id": "axe_05",
		"name": "프란시스카",
		"slot": "weapon",
		"category": "axe",
		"atk": 50,
		"range": 2,
		"bonus_stats": { },
		"special": ["cleave_horizontal"],
		"price": 1680,
	},
	{
		"id": "axe_06",
		"name": "데인 액스",
		"slot": "weapon",
		"category": "axe",
		"atk": 74,
		"range": 1,
		"bonus_stats": { },
		"special": ["cleave_horizontal"],
		"price": 3300,
	},
]


static func get_all() -> Array:
	return ITEMS
