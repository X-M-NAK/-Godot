# --- 8. 전직 시 계승 보너스 스탯 계산 ---
# 규칙: 이전 직업이 보유한 전체 스탯(기존에 물려받은 기본 보너스 + 현재 직업으로 성장시킨 스탯) 합산 후 50% 계승
static func calculate_promotion_bonus(
	prev_job_id: String,
	prev_job_level: int,
	next_job_id: String,
	prev_existing_bonus: Dictionary = {},
	job_lineage: Dictionary = {}
) -> Dictionary:
	var prev_job: Dictionary = find_job_data(prev_job_id)
	var next_job: Dictionary = find_job_data(next_job_id)
	if prev_job.is_empty() or next_job.is_empty():
		return {"str": 0, "dex": 0, "con": 0, "int": 0, "wis": 0}

	var bonus := {"str": 0, "dex": 0, "con": 0, "int": 0, "wis": 0}
	var next_rank: int = next_job.get("rank", 0)

	# 특수 직업(JobPlus1Data)으로 전직 시: 50% 계승 미적용, 견습 특수직 승급 보너스만 적용
	if next_rank == 4:
		var promote_bonus: Dictionary = next_job.get("promote_bonus_stats", {})
		for stat_key in promote_bonus:
			bonus[stat_key] = bonus.get(stat_key, 0) + promote_bonus[stat_key]
		return bonus

	# 1) 이전 직업이 현재 레벨까지 누적 성장시킨 스탯 계산 (계보 중첩 성장치 * 현재 레벨)
	var acc_growth: Dictionary = get_accumulated_levelup_growth(prev_job_id, job_lineage)

	# 2) [기존 물려받은 기본 보너스 + 현재 직업 레벨업으로 쌓은 스탯]을 모두 합산한 뒤 50% 계산
	for stat_key in bonus.keys():
		var inherited_base: int = prev_existing_bonus.get(stat_key, 0)
		var levelup_gained: int = acc_growth.get(stat_key, 0) * prev_job_level
		var total_prev_stat: int = inherited_base + levelup_gained
		bonus[stat_key] = int(floor(total_prev_stat * INHERIT_STAT_RATE))

	return bonus


# --- 9. 전직 실행 (이전 직업 삭제 + 전체 보유 스탯의 50% 계승 + 전직 계보 기록) ---
static func execute_promotion(
	prev_job_id: String,
	next_job_id: String,
	owned_jobs: Dictionary,
	job_bonus_stats: Dictionary,
	job_lineage: Dictionary,
	inventory_items: Dictionary = {}
) -> Dictionary:
	# 1) 전직 조건 검증
	var check: Dictionary = can_promote(next_job_id, owned_jobs, inventory_items)
	if not check.get("ok", false):
		return check

	if not owned_jobs.has(prev_job_id):
		return {"ok": false, "reason": "전직의 기반이 될 이전 직업을 보유하고 있지 않습니다."}

	var prev_level: int = owned_jobs[prev_job_id]
	var next_job: Dictionary = find_job_data(next_job_id)
	var req_lv: int = next_job.get("promote_requirements", {}).get("required_job_level", 10)
	if prev_level < req_lv:
		return {"ok": false, "reason": "이전 직업 레벨이 부족합니다. (필요 Lv.%d)" % req_lv}

	# 2) 이전 직업이 보유하던 전체 스탯(기존 계승 보너스 + 현재 레벨업 누적치)의 50% 계산
	var prev_existing_bonus: Dictionary = job_bonus_stats.get(prev_job_id, {})
	var new_bonus: Dictionary = calculate_promotion_bonus(
		prev_job_id,
		prev_level,
		next_job_id,
		prev_existing_bonus,
		job_lineage
	)

	# 3) 전직 계보(레벨업 시 중첩될 직업 목록) 갱신
	var lineage: Array = job_lineage.get(prev_job_id, [prev_job_id]).duplicate()
	lineage.append(next_job_id)

	# 4) 이전 직업 완전히 삭제 (보유 목록, 보너스, 계보에서 제거)
	owned_jobs.erase(prev_job_id)
	job_bonus_stats.erase(prev_job_id)
	job_lineage.erase(prev_job_id)

	# 5) 새 직업 Lv.1 등록 및 계승 보너스·전직 계보 적용
	owned_jobs[next_job_id] = 1
	job_bonus_stats[next_job_id] = new_bonus
	job_lineage[next_job_id] = lineage

	return {
		"ok": true,
		"reason": "%s(Lv.%d) 소멸 -> %s(Lv.1) 전직 완료" % [
			find_job_data(prev_job_id).get("name", prev_job_id),
			prev_level,
			next_job.get("name", next_job_id)
		],
		"removed_job_id": prev_job_id,
		"new_job_id": next_job_id,
		"base_bonus_stats": new_bonus,
		"lineage": lineage
	}
