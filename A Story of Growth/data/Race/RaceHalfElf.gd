class_name RaceHalfElf
extends BaseRace

func _init() -> void:
	id = "half_elf"
	race_name = "하프엘프"
	source = SourceType.RECRUIT_COMMON
	base_stats = {"str": 6, "dex": 6, "con": 6, "int": 6, "wis": 6}
	exp_rate = 1.05
