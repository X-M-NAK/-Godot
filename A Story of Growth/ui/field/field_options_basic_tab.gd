class_name FieldOptionsBasicTab
extends VBoxContainer

var field: FieldWindows


func setup(p_field: FieldWindows) -> void:
	field = p_field


func _ready() -> void:
	add_child(field._label("경험치 분배"))

	var group := ButtonGroup.new()
	var choices := HBoxContainer.new()
	var equal_button := CheckBox.new()
	equal_button.text = "균등 분배"
	equal_button.button_group = group
	equal_button.button_pressed = field.get_exp_distribution_mode() == ExpSystem.EXP_DISTRIBUTION_EQUAL
	equal_button.toggled.connect(_on_equal_toggled)
	choices.add_child(equal_button)

	var contribution_button := CheckBox.new()
	contribution_button.text = "기여도 분배"
	contribution_button.button_group = group
	contribution_button.button_pressed = field.get_exp_distribution_mode() == ExpSystem.EXP_DISTRIBUTION_CONTRIBUTION
	contribution_button.toggled.connect(_on_contribution_toggled)
	choices.add_child(contribution_button)
	add_child(choices)

	add_child(field._label("채팅 글꼴 크기"))
	var font_size_selector := OptionButton.new()
	font_size_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for option in FieldWindows.CHAT_FONT_SIZE_OPTIONS:
		var font_size: int = int(option["size"])
		font_size_selector.add_item(str(option["label"]), font_size)
		if font_size == field.get_chat_font_size():
			font_size_selector.select(font_size_selector.item_count - 1)
	font_size_selector.item_selected.connect(
		_on_chat_font_size_selected.bind(font_size_selector)
	)
	add_child(font_size_selector)


func _on_equal_toggled(pressed: bool) -> void:
	if pressed:
		field.set_exp_distribution_mode(ExpSystem.EXP_DISTRIBUTION_EQUAL)


func _on_contribution_toggled(pressed: bool) -> void:
	if pressed:
		field.set_exp_distribution_mode(ExpSystem.EXP_DISTRIBUTION_CONTRIBUTION)


func _on_chat_font_size_selected(index: int, selector: OptionButton) -> void:
	field.set_chat_font_size(selector.get_item_id(index))
