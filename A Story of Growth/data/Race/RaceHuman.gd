class_name RaceHuman
extends BaseRace

func _init() -> void:
	id = "human"
	race_name = "인간"
	source = SourceType.PLAYER_CREATE
	base_stats = {"str": 5, "dex": 5, "con": 5, "int": 5, "wis": 5}
	exp_rate = 1.0
