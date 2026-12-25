class_name FieldOptionsThemeTab
extends VBoxContainer

var field: FieldWindows
var ui_picker: ColorPickerButton
var text_picker: ColorPickerButton

func setup(p_field: FieldWindows) -> void:
	field = p_field

func _ready() -> void:
	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(content)
	content.add_child(_picker_row("UI COLOR", field._theme_color, false))
	content.add_child(_picker_row("TEXT COLOR", field._text_color, true))
	var alpha_row: HBoxContainer = HBoxContainer.new()
	var alpha_label: Label = field._label("투명도")
	alpha_label.custom_minimum_size.x = 82
	alpha_row.add_child(alpha_label)
	var slider: HSlider = HSlider.new()
	slider.min_value = 0.25
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = field._global_window_alpha
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(field._on_global_alpha_changed)
	alpha_row.add_child(slider)
	content.add_child(alpha_row)

func _picker_row(label_text: String, initial_color: Color, for_text: bool) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = field._label(label_text)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var picker: ColorPickerButton = ColorPickerButton.new()
	picker.color = initial_color
	picker.custom_minimum_size = Vector2(34, 34)
	picker.color_changed.connect(_on_color_changed.bind(for_text, picker))
	_style_picker(picker, initial_color)
	row.add_child(picker)
	if for_text:
		text_picker = picker
	else:
		ui_picker = picker
	return row

func _style_picker(picker: ColorPickerButton, color: Color) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = color.lightened(0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(17)
	picker.add_theme_stylebox_override("normal", style)
	picker.add_theme_stylebox_override("hover", style)
	picker.add_theme_stylebox_override("pressed", style)

func _on_color_changed(color: Color, for_text: bool, picker: ColorPickerButton) -> void:
	if for_text:
		field._on_text_color_changed(color)
	else:
		field._on_theme_color_changed(color)
	_style_picker(picker, color)
