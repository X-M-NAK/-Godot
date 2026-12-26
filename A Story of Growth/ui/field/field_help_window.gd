class_name FieldHelpWindow
extends VBoxContainer

func build(field: FieldWindows) -> void:
	add_child(field._label("1~5 캐릭터 선택 · ` 카메라 잠금 · 우클릭 이동/공격 · R 물약 사용 · H 위치 고정"))
