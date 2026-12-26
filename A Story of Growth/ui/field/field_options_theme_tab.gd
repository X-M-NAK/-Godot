class_name FieldOptionsThemeTab
extends VBoxContainer

const COLOR_PRESETS := [
	{"name": "흰색", "color": Color("#ffffff")},
	{"name": "빨강", "color": Color("#e53935")},
	{"name": "주황", "color": Color("#fb8c00")},
	{"name": "노랑", "color": Color("#fdd835")},
	{"name": "초록", "color": Color("#43a047")},
	{"name": "파랑", "color": Color("#1e88e5")},
	{"name": "남색", "color": Color("#3949ab")},
	{"name": "보라", "color": Color("#8e24aa")},
	{"name": "검정", "color": Color("#111111")},
]
const TITLE_COLOR_PRESETS := [
	{"name": "흰색", "color": Color("#ffffff")},
	{"name": "검정", "color": Color("#111111")},
]

enum ColorTarget { UI, TITLE }

var field: FieldWindows

func setup(p_field: FieldWindows) -> void:
	field = p_field

func _ready() -> void:
	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	add_child(content)
	content.add_child(field._label("UI COLOR"))
	content.add_child(_preset_button_row(COLOR_PRESETS, ColorTarget.UI))
	content.add_child(field._label("TITLE COLOR"))
	content.add_child(_preset_button_row(TITLE_COLOR_PRESETS, ColorTarget.TITLE))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	var alpha_row := HBoxContainer.new()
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

func _preset_button_row(presets: Array, target: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	for preset in presets:
		var color: Color = preset["color"]
		var button := Button.new()
		button.tooltip_text = str(preset["name"])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 30
		button.add_theme_stylebox_override("normal", _preset_style(color))
		button.add_theme_stylebox_override("hover", _preset_style(color.lightened(0.1)))
		button.add_theme_stylebox_override("pressed", _preset_style(color.darkened(0.1)))
		button.pressed.connect(_apply_preset.bind(color, target))
		row.add_child(button)
	return row


func _preset_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = _contrast_color(color)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	return style


func _contrast_color(color: Color) -> Color:
	var luminance: float = color.r * 0.299 + color.g * 0.587 + color.b * 0.114
	return Color("#f4f0e6") if luminance < 0.5 else Color("#1b211e")


func _apply_preset(color: Color, target: int) -> void:
	_apply_color(color, target)


func _apply_color(color: Color, target: int) -> void:
	match target:
		ColorTarget.UI:
			field._on_theme_color_changed(color)
		ColorTarget.TITLE:
			field._on_text_color_changed(color)
