class_name FieldHelpWindow
extends VBoxContainer

func build(field: FieldWindows) -> void:
	add_child(field._label("A 공격 · S 정지 · D 이동 · Z/X/C 선택 캐릭터 명령 · H 위치 고정"))
