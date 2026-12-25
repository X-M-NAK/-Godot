class_name BowData
extends RefCounted

const ITEMS := [
	{
		"id": "bow_01",
		"name": "조잡한 나무 활",
		"slot": "weapon",
		"category": "bow",
		"atk": 6,
		"range": 4,
		"bonus_stats": { },
		"special": ["indirect_arc"],
		"price": 55,
	},
	{
		"id": "bow_02",
		"name": "낡은 사냥활",
		"slot": "weapon",
		"category": "bow",
		"atk": 11,
		"range": 4,
		"bonus_stats": { },
		"special": ["indirect_arc"],
		"price": 130,
	},
	{
		"id": "bow_03",
		"name": "철제 단궁",
		"slot": "weapon",
		"category": "bow",
		"atk": 17,
		"range": 5,
		"bonus_stats": { },
		"special": ["indirect_arc"],
		"price": 310,
	},
	{
		"id": "bow_04",
		"name": "잉글리시 롱보우",
		"slot": "weapon",
		"category": "bow",
		"atk": 31,
		"range": 6,
		"bonus_stats": { },
		"special": ["indirect_arc"],
		"price": 920,
	},
	{
		"id": "bow_05",
		"name": "각궁",
		"slot": "weapon",
		"category": "bow",
		"atk": 44,
		"range": 5,
		"bonus_stats": { },
		"special": ["indirect_arc"],
		"price": 1800,
	},
	{
		"id": "bow_06",
		"name": "컴포지트 보우",
		"slot": "weapon",
		"category": "bow",
		"atk": 60,
		"range": 6,
		"bonus_stats": { },
		"special": ["indirect_arc"],
		"price": 3450,
	},
]


static func get_all() -> Array:
	return ITEMS
