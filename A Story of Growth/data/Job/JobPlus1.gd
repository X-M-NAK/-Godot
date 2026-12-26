class_name JobPlus1Data
extends RefCounted

const SPECIAL_JOBS: Dictionary = {}

static func get_job(job_id: String) -> Dictionary:
	return SPECIAL_JOBS.get(job_id, {})

static func has_job(job_id: String) -> bool:
	return SPECIAL_JOBS.has(job_id)
