class_name HUDNotificationOverlay
extends Control

const REGION_PANEL_WIDTH: float = 380.0
const REGION_PANEL_HEIGHT: float = 70.0
const REGION_TOP_OFFSET: float = 112.0

const COMMAND_WIDTH: float = 360.0
const COMMAND_HEIGHT: float = 28.0
const COMMAND_TOP_OFFSET: float = 78.0

const TOAST_WIDTH: float = 500.0
const TOAST_HEIGHT: float = 26.0
const TOAST_TOP_OFFSET: float = 206.0

var _region_panel: PanelContainer
var _region_name: Label
var _region_hint: Label
var _region_tween: Tween
var _current_region: String = ""

var _command_label: Label
var _toast: Label
var _toast_tween: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_region_banner()
	_build_messages()

func _build_region_banner() -> void:
	_region_panel = HUDTheme.make_panel(Vector2.ZERO, Vector2(REGION_PANEL_WIDTH, REGION_PANEL_HEIGHT))
	_apply_top_center_anchor(_region_panel, REGION_PANEL_WIDTH, REGION_PANEL_HEIGHT, REGION_TOP_OFFSET)
	_region_panel.visible = false
	add_child(_region_panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	_region_panel.add_child(box)

	_region_name = HUDTheme.make_label("", 20, HUDTheme.COLORS["gold"])
	_region_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_region_name)

	_region_hint = HUDTheme.make_label("", 13, HUDTheme.COLORS["muted"])
	_region_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_region_hint)

func _build_messages() -> void:
	_command_label = HUDTheme.make_label("", 16, HUDTheme.COLORS["command"])
	_apply_top_center_anchor(_command_label, COMMAND_WIDTH, COMMAND_HEIGHT, COMMAND_TOP_OFFSET)
	_command_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_command_label.visible = false
	add_child(_command_label)

	_toast = HUDTheme.make_label("", 18, HUDTheme.COLORS["toast"])
	_apply_top_center_anchor(_toast, TOAST_WIDTH, TOAST_HEIGHT, TOAST_TOP_OFFSET)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	add_child(_toast)

func _apply_top_center_anchor(node: Control, width: float, height: float, top_offset: float) -> void:
	node.anchor_left = 0.5
	node.anchor_right = 0.5
	node.anchor_top = 0.0
	node.anchor_bottom = 0.0
	node.offset_left = -width * 0.5
	node.offset_right = width * 0.5
	node.offset_top = top_offset
	node.offset_bottom = top_offset + height

func show_region(region_name: String, hint: String) -> void:
	if region_name == _current_region:
		return
	_current_region = region_name
	_region_name.text = region_name
	_region_hint.text = hint
	_region_panel.visible = true
	_region_panel.modulate.a = 0.0

	if _region_tween != null and _region_tween.is_valid():
		_region_tween.kill()
	_region_tween = create_tween()
	_region_tween.tween_property(_region_panel, "modulate:a", 1.0, 0.25)
	_region_tween.tween_interval(2.2)
	_region_tween.tween_property(_region_panel, "modulate:a", 0.0, 0.55)
	_region_tween.tween_callback(func() -> void: _region_panel.visible = false)

func show_toast(text: String, color: Color = HUDTheme.COLORS["toast"]) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	_toast.modulate.a = 1.0

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.7)

func set_command_mode(text: String) -> void:
	_command_label.text = text
	_command_label.visible = not text.is_empty()
