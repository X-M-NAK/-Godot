class_name JobTOPData
extends RefCounted

const TOP_JOBS: Dictionary = {}

static func get_job(job_id: String) -> Dictionary:
	return TOP_JOBS.get(job_id, {})

static func has_job(job_id: String) -> bool:
	return TOP_JOBS.has(job_id)
