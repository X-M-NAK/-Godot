class_name FieldDialog
extends CanvasLayer

# ============================================================
#  NPC 대화 / 상점 창
#  - open_menu(title, text, options) 하나로 대화·상점·의뢰를 모두 처리한다
#  - options 항목: {"label", "detail", "price", "action": Callable, "disabled": bool}
#  - 열려 있는 동안에는 필드 전투가 멈춘다 (FieldParty.set_paused)
# ============================================================

signal closed

const VIEW := Vector2(1280.0, 720.0)
const PANEL_SIZE_RATIO := Vector2(0.5, 0.5)

func _layout_panel() -> void:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		viewport_size = VIEW
	var panel_size: Vector2 = viewport_size * PANEL_SIZE_RATIO
	_panel.position = (viewport_size - panel_size) * 0.5
	_panel.size = panel_size

var is_open := false

var _panel: PanelContainer
var _title: Label
var _body: Label
var _list: VBoxContainer
var _hint: Label


func _ready() -> void:
	layer = 5
	_build()


func _build() -> void:
	get_viewport().size_changed.connect(_layout_panel)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.03, 0.04, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	add_child(dim)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_right = 0.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_layout_panel()
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#17241f")
	style.border_color = Color("#88764e")
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.content_margin_left = 20.0
	style.content_margin_top = 16.0
	style.content_margin_right = 20.0
	style.content_margin_bottom = 16.0
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color("#f6d88c"))
	box.add_child(_title)

	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 14)
	_body.add_theme_color_override("font_color", Color("#dfe7e0"))
	box.add_child(_body)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 220.0
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	_hint = Label.new()
	_hint.text = "Esc 또는 닫기로 나가기"
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.add_theme_color_override("font_color", Color("#9fb0a5"))
	box.add_child(_hint)

	var close_button := Button.new()
	close_button.text = "닫기  [Esc]"
	close_button.custom_minimum_size.y = 38.0
	close_button.pressed.connect(close)
	box.add_child(close_button)


func open_menu(title: String, text: String, options: Array) -> void:
	is_open = true
	_layout_panel()
	_title.text = title
	_body.text = text
	for child in _list.get_children():
		child.queue_free()

	if options.is_empty():
		var none := Label.new()
		none.text = "지금은 할 수 있는 일이 없습니다."
		none.add_theme_color_override("font_color", Color("#aeb8ac"))
		_list.add_child(none)

	for option in options:
		var option_data: Dictionary = option
		var custom_node: Variant = option_data.get("custom_node")
		if custom_node is Control:
			_list.add_child(custom_node)
		else:
			_list.add_child(_make_option_button(option_data))

	_panel.visible = true
	var dim := get_node_or_null("Dim") as ColorRect
	if dim != null:
		dim.visible = true


func _make_option_button(option: Dictionary) -> Button:
	var button := Button.new()
	var label := str(option.get("label", "선택"))
	var price := int(option.get("price", -1))
	if price > 0:
		label += "     %d G" % price
	button.text = label
	button.custom_minimum_size.y = 38.0
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.disabled = bool(option.get("disabled", false))
	var detail := str(option.get("detail", ""))
	if not detail.is_empty():
		button.tooltip_text = detail
	var action: Variant = option.get("action")
	if action is Callable and (action as Callable).is_valid():
		button.pressed.connect(action)
	return button


func close() -> void:
	if not is_open:
		return
	is_open = false
	_panel.visible = false
	var dim := get_node_or_null("Dim") as ColorRect
	if dim != null:
		dim.visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
