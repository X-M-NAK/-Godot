class_name FieldStatusWindow
extends VBoxContainer

func build(field: FieldWindows) -> void:
	add_child(field._label("용병단 현재 상태"))
	var refresh_button: Button = Button.new()
	refresh_button.text = "상태 새로고침"
	add_child(refresh_button)
