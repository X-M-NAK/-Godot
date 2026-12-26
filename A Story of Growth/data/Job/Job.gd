class_name JobData
extends RefCounted

const DEFAULT_JOB := "unemployed"

const JOBS: Dictionary = {
	# --- 무직 (Rank 0) ---
	"unemployed": {
		"id": "unemployed",
		"name": "무직",
		"rank": 0,
		"is_recruitable": true,
		"stat_growth": {}
	},

	# --- 체력 (CON +1 / Rank 1) ---
	"adventurer": {
		"id": "adventurer",
		"name": "모험가",
		"rank": 1,
		"is_recruitable": true,
		"stat_growth": {"con": 1}
	},
	"soldier": {
		"id": "soldier",
		"name": "병사",
		"rank": 1,
		"is_recruitable": true,
		"stat_growth": {"con": 1}
	},

	# --- 힘 (STR +1 / Rank 1) ---
	"warrior": {
		"id": "warrior",
		"name": "전사",
		"rank": 1,
		"is_recruitable": true,
		"stat_growth": {"str": 1}
	},
	"archer": {
		"id": "archer",
		"name": "궁수",
		"rank": 1,
		"is_recruitable": true,
		"stat_growth": {"str": 1}
	},

	# --- 민첩 (DEX +1 / Rank 1) ---
	"rogue": {
		"id": "rogue",
		"name": "도적",
		"rank": 1,
		"is_recruitable": true,
		"stat_growth": {"dex": 1}
	},
	"martial_artist": {
		"id": "martial_artist",
		"name": "무도가",
		"rank": 1,
		"is_recruitable": true,
		"stat_growth": {"dex": 1}
	},

	# --- 지식 (INT +1 / Rank 1) ---
	"mage": {
		"id": "mage",
		"name": "마법사",
		"rank": 1,
		"is_recruitable": true,
		"stat_growth": {"int": 1}
	},

	# --- 지혜 (WIS +1 / Rank 1) ---
	"priest": {
		"id": "priest",
		"name": "사제",
		"rank": 1,
		"is_recruitable": true,
		"stat_growth": {"wis": 1}
	}
}

static func get_job(job_id: String) -> Dictionary:
	return JOBS.get(job_id, {})

static func has_job(job_id: String) -> bool:
	return JOBS.has(job_id)
