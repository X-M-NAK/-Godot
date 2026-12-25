class_name GauntletData
extends RefCounted

const ITEMS := [
	{
		"id": "gnt_01",
		"name": "천 붕대",
		"slot": "weapon",
		"category": "gauntlet",
		"atk": 5,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 45,
	},
	{
		"id": "gnt_02",
		"name": "녹슨 너클",
		"slot": "weapon",
		"category": "gauntlet",
		"atk": 10,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 110,
	},
	{
		"id": "gnt_03",
		"name": "철제 건틀릿",
		"slot": "weapon",
		"category": "gauntlet",
		"atk": 16,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 280,
	},
	{
		"id": "gnt_04",
		"name": "세스투스",
		"slot": "weapon",
		"category": "gauntlet",
		"atk": 27,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 790,
	},
	{
		"id": "gnt_05",
		"name": "브래스 너클",
		"slot": "weapon",
		"category": "gauntlet",
		"atk": 39,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 1580,
	},
	{
		"id": "gnt_06",
		"name": "미테네 건틀릿",
		"slot": "weapon",
		"category": "gauntlet",
		"atk": 54,
		"range": 1,
		"bonus_stats": { },
		"special": [],
		"price": 3000,
	},
]


static func get_all() -> Array:
	return ITEMS
