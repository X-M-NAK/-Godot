class_name TwoHandedSwordData
extends RefCounted

const ITEMS := [
	{
		"id": "ths_01",
		"name": "목제 대검",
		"slot": "weapon",
		"category": "two-handed sword",
		"atk": 10,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 80,
	},
	{
		"id": "ths_02",
		"name": "녹슨 대검",
		"slot": "weapon",
		"category": "two-handed sword",
		"atk": 18,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 190,
	},
	{
		"id": "ths_03",
		"name": "철제 대검",
		"slot": "weapon",
		"category": "two-handed sword",
		"atk": 29,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 450,
	},
	{
		"id": "ths_04",
		"name": "바스타드 소드",
		"slot": "weapon",
		"category": "two-handed sword",
		"atk": 44,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 1100,
	},
	{
		"id": "ths_05",
		"name": "클레이모어",
		"slot": "weapon",
		"category": "two-handed sword",
		"atk": 62,
		"range": 2,
		"bonus_stats": { },
		"special": [],
		"price": 2100,
	},
	{
		"id": "ths_06",
		"name": "츠바이헨더",
		"slot": "weapon",
		"category": "two-handed sword",
		"atk": 84,
		"range": 2,
		"bonus_stats": { },
		"special": [],
		"price": 3800,
	},
]


static func get_all() -> Array:
	return ITEMS
