class_name RaceElf
extends BaseRace

func _init() -> void:
	id = "elf"
	race_name = "엘프"
	source = SourceType.RECRUIT_COMMON
	base_stats = {"str": 5, "dex": 7, "con": 6, "int": 6, "wis": 6}
	exp_rate = 1.05
