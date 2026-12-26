class_name RankupSystem
extends RefCounted

const JOB_DATA = preload("res://A Story of Growth/data/Job/Job.gd")
const JOB_PLUS_DATA = preload("res://A Story of Growth/data/Job/JobPlus1.gd")
const JOB_TOP_DATA = preload("res://A Story of Growth/data/Job/JobTOP.gd")
const INHERIT_STAT_RATE: float = 0.5

static func find_job_data(job_id: String) -> Dictionary:
	if JOB_DATA.JOBS.has(job_id):
		return JOB_DATA.JOBS[job_id]
	if JOB_PLUS_DATA.has_job(job_id):
		return JOB_PLUS_DATA.get_job(job_id)
	if JOB_TOP_DATA.has_job(job_id):
		return JOB_TOP_DATA.get_job(job_id)
	return {}

static func can_promote(prev_job_id: String, next_job_id: String, owned_jobs: Dictionary, inventory_items: Dictionary = {}) -> Dictionary:
	var next_job: Dictionary = find_job_data(next_job_id)
	if next_job.is_empty():
		return {"ok": false, "reason": "존재하지 않는 직업입니다."}
	if not owned_jobs.has(prev_job_id):
		return {"ok": false, "reason": "전직의 기반이 될 이전 직업을 보유하고 있지 않습니다."}
	if owned_jobs.has(next_job_id):
		return {"ok": false, "reason": "이미 보유 중인 직업입니다."}
	var previous_job: Dictionary = find_job_data(prev_job_id)
	var allowed_targets: Array = previous_job.get("max_level_actions", {}).get("promote_targets", [])
	if not allowed_targets.has(next_job_id):
		return {"ok": false, "reason": "해당 직업으로는 전직할 수 없습니다."}
	var requirements: Dictionary = next_job.get("promote_requirements", {})
	var required_previous: Array = requirements.get("prev_job_ids", [])
	if not required_previous.is_empty() and not required_previous.has(prev_job_id):
		return {"ok": false, "reason": "전직 계보가 일치하지 않습니다."}
	var current_level: int = int(owned_jobs[prev_job_id])
	var required_level: int = int(previous_job.get("promote_min_level", 10))
	for route_value in next_job.get("unlock_routes", []):
		var route: Dictionary = route_value
		if str(route.get("type", "")) == "promote" and str(route.get("prev_job_id", "")) == prev_job_id:
			required_level = int(route.get("required_level", required_level))
			break
	if current_level < required_level:
		return {"ok": false, "reason": "이전 직업 레벨이 부족합니다. (필요 Lv.%d)" % required_level}
	var required_items: Variant = requirements.get("required_items", [])
	if required_items is Dictionary:
		for item_id in required_items:
			if int(inventory_items.get(item_id, 0)) < int(required_items[item_id]):
				return {"ok": false, "reason": "전직 아이템이 부족합니다: %s" % str(item_id)}
	return {"ok": true, "reason": "전직 가능"}

static func calculate_promotion_bonus(prev_job_id: String, prev_job_level: int, next_job_id: String, prev_existing_bonus: Dictionary = {}, job_lineage: Dictionary = {}) -> Dictionary:
	var previous_job: Dictionary = find_job_data(prev_job_id)
	var next_job: Dictionary = find_job_data(next_job_id)
	var bonus: Dictionary = {"str": 0, "dex": 0, "con": 0, "int": 0, "wis": 0}
	if previous_job.is_empty() or next_job.is_empty():
		return bonus
	var accumulated_growth: Dictionary = _accumulated_growth(prev_job_id, job_lineage)
	for stat_key in bonus:
		var total: int = int(prev_existing_bonus.get(stat_key, 0)) + int(accumulated_growth.get(stat_key, 0)) * prev_job_level
		bonus[stat_key] = int(floor(float(total) * INHERIT_STAT_RATE))
	return bonus

static func _accumulated_growth(job_id: String, lineage: Dictionary) -> Dictionary:
	var result: Dictionary = {"str": 0, "dex": 0, "con": 0, "int": 0, "wis": 0}
	var jobs: Array = lineage.get(job_id, [job_id])
	for lineage_job_id in jobs:
		var growth: Dictionary = find_job_data(str(lineage_job_id)).get("stat_growth", {})
		for key in result:
			result[key] = int(result[key]) + int(growth.get(key, 0))
	return result

static func execute_promotion(prev_job_id: String, next_job_id: String, owned_jobs: Dictionary, job_bonus_stats: Dictionary, job_lineage: Dictionary, inventory_items: Dictionary = {}) -> Dictionary:
	var check: Dictionary = can_promote(prev_job_id, next_job_id, owned_jobs, inventory_items)
	if not bool(check.get("ok", false)):
		return check
	var previous_level: int = int(owned_jobs[prev_job_id])
	var previous_job: Dictionary = find_job_data(prev_job_id)
	var next_job: Dictionary = find_job_data(next_job_id)
	var inherited: Dictionary = calculate_promotion_bonus(prev_job_id, previous_level, next_job_id, job_bonus_stats.get(prev_job_id, {}), job_lineage)
	var lineage: Array = (job_lineage.get(prev_job_id, [prev_job_id]) as Array).duplicate()
	lineage.append(next_job_id)
	owned_jobs.erase(prev_job_id)
	job_bonus_stats.erase(prev_job_id)
	job_lineage.erase(prev_job_id)
	owned_jobs[next_job_id] = 1
	job_bonus_stats[next_job_id] = inherited
	job_lineage[next_job_id] = lineage
	return {"ok": true, "reason": "%s(Lv.%d)에서 %s(으)로 전직했습니다." % [str(previous_job.get("name", prev_job_id)), previous_level, str(next_job.get("name", next_job_id))], "removed_job_id": prev_job_id, "new_job_id": next_job_id, "base_bonus_stats": inherited, "lineage": lineage}
