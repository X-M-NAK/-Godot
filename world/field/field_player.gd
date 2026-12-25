class_name FieldPlayer
extends FieldUnit

# ============================================================
#  용병단 주인공 (거상 스타일: 다른 용병과 똑같이 선택/명령으로 움직인다)
#  - 좌클릭으로 골라 우클릭으로 이동 명령을 내린다
#  - 이동 중 몬스터를 만나거나 맞으면 스스로 싸운다
# ============================================================


func setup_leader(cfg: Dictionary, texture: Texture2D) -> void:
	setup(cfg, texture, "party", true)
	move_order = position


func _physics_process(delta: float) -> void:
	command_step(delta, FieldRules.UNIT_SPEED)
