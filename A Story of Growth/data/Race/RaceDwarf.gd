class_name RaceDwarf
extends BaseRace

func _init() -> void:
	id = "dwarf"
	race_name = "드워프"
	source = SourceType.RECRUIT_COMMON
	base_stats = {"str": 8, "dex": 5, "con": 7, "int": 5, "wis": 5}
	exp_rate = 1.05
