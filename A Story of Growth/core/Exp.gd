class_name ExpSystem
extends RefCounted

const MAX_CHAR_LEVEL: int = 100
const MAX_JOB_LEVEL: int = 100

const CHAR_EXP_MULTIPLIER: int = 10
const JOB_EXP_MULTIPLIER: int = 10
const MAX_EXP_CAP_MULTIPLIER: int = 10
const EXP_DISTRIBUTION_EQUAL: String = "equal"
const EXP_DISTRIBUTION_CONTRIBUTION: String = "contribution"

static var _max_exp_cap_cache: int = -1


static func get_required_char_exp(char_level: int) -> int:
	if char_level < 1 or char_level >= MAX_CHAR_LEVEL:
		return 0
	return char_level * char_level * CHAR_EXP_MULTIPLIER


static func get_required_job_exp(job_level: int) -> int:
	if job_level < 1 or job_level >= MAX_JOB_LEVEL:
		return 0
	return job_level * job_level * JOB_EXP_MULTIPLIER


static func get_max_exp_cap(char_level: int = 1, owned_jobs: Dictionary = {}) -> int:
	var character_threshold: int = get_required_char_exp(char_level) * MAX_EXP_CAP_MULTIPLIER
	var job_threshold_total: int = 0
	for job_level_variant in owned_jobs.values():
		var job_level: int = int(job_level_variant)
		job_threshold_total += get_required_job_exp(job_level) * MAX_EXP_CAP_MULTIPLIER
	return character_threshold + job_threshold_total


static func gain_exp(current_exp: int, gained_exp: int, max_exp_cap: int = -1) -> int:
	var effective_cap: int = get_max_exp_cap() if max_exp_cap < 0 else maxi(max_exp_cap, 0)
	var safe_current: int = clampi(current_exp, 0, max_exp_cap)
	if gained_exp <= 0:
		return safe_current
	if gained_exp >= max_exp_cap - safe_current:
		return max_exp_cap
	return safe_current + gained_exp


static func can_gain_char_exp(char_level: int, current_exp: int, owned_jobs: Dictionary = {}) -> bool:
	if char_level < 1 or char_level >= MAX_CHAR_LEVEL:
		return false
	return current_exp < get_max_exp_cap(char_level, owned_jobs)


static func has_enough_exp(current_exp: int, cost: int) -> bool:
	if cost < 0:
		return false
	return current_exp >= cost


static func consume_exp(current_exp: int, cost: int) -> Dictionary:
	if not has_enough_exp(current_exp, cost):
		return {
			"success": false,
			"exp": current_exp
		}
	return {
		"success": true,
		"exp": current_exp - cost
	}


static func can_level_up_char(char_level: int, current_exp: int) -> bool:
	if char_level < 1 or char_level >= MAX_CHAR_LEVEL:
		return false
	return has_enough_exp(current_exp, get_required_char_exp(char_level))


static func level_up_char(char_level: int, current_exp: int) -> Dictionary:
	if not can_level_up_char(char_level, current_exp):
		return {
			"success": false,
			"char_level": char_level,
			"exp": current_exp
		}

	var req: int = get_required_char_exp(char_level)
	var consumed: Dictionary = consume_exp(current_exp, req)
	return {
		"success": true,
		"char_level": char_level + 1,
		"exp": consumed["exp"]
	}
