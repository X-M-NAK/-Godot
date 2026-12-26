class_name RaceData
extends RefCounted

enum SourceType { PLAYER_CREATE, RECRUIT_COMMON, RECRUIT_SPECIAL, MONSTER }

const RACE_SCRIPTS: Array[Script] = [
	preload("res://A Story of Growth/data/Race/RaceHuman.gd"),
	preload("res://A Story of Growth/data/Race/RaceElf.gd"),
	preload("res://A Story of Growth/data/Race/RaceHalfElf.gd"),
	preload("res://A Story of Growth/data/Race/RaceDwarf.gd"),
]

static var _handlers: Dictionary = {}

static func _ensure_loaded() -> void:
	if not _handlers.is_empty():
		return
	for script in RACE_SCRIPTS:
		var handler: BaseRace = script.new()
		_handlers[handler.id] = handler

static func get_handler(race_id: String) -> BaseRace:
	_ensure_loaded()
	return _handlers.get(race_id, _handlers.get("human"))

static func get_race(race_id: String) -> Dictionary:
	return get_handler(race_id).to_dict()

static func get_race_base_stats(race_id: String) -> Dictionary:
	return get_handler(race_id).base_stats.duplicate(true)

static func apply_race_exp_rate(race_id: String, level: int, base_required_exp: int) -> int:
	return get_handler(race_id).get_required_char_exp(level, base_required_exp)

static func get_player_creatable_races() -> Array[Dictionary]:
	_ensure_loaded()
	var result: Array[Dictionary] = []
	for handler: BaseRace in _handlers.values():
		if handler.source == SourceType.PLAYER_CREATE:
			result.append(handler.to_dict())
	return result

static func get_common_recruit_races() -> Array[Dictionary]:
	_ensure_loaded()
	var result: Array[Dictionary] = []
	for handler: BaseRace in _handlers.values():
		if handler.source == SourceType.RECRUIT_COMMON:
			result.append(handler.to_dict())
	return result

static func pick_random_common_race_id() -> String:
	var pool: Array[Dictionary] = get_common_recruit_races()
	return str(pool.pick_random()["id"]) if not pool.is_empty() else "human"
