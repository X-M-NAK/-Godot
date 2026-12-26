class_name MultiUI
extends PanelContainer

signal position_changed(position: Vector2)
signal orientation_changed(horizontal: bool)

const HEADER_BUTTON_SIZE: Vector2 = Vector2(18, 24)
const ORIENTATION_BUTTON_SIZE: Vector2 = Vector2(12, 12)
const ICON_BUTTON_SIZE: Vector2 = Vector2(38, 32)
const DRAG_THRESHOLD: float = 8.0

var on_fold: Callable
var on_toggle_window: Callable
var on_reorder: Callable
var buttons: Dictionary = {}
var icon_glyphs: Dictionary = {"상태창":"▣", "장비창":"⚔", "아이템창":"◇", "채팅창":"☰", "퀘스트창":"◆", "용병창":"♟", "옵션창":"⚙", "파티창":"♧", "스킬창":"✦", "맵":"⌖", "도움말":"?"}
var list: GridContainer
var collapsed: bool = false
var horizontal: bool = false
var _pressed_button: Button
var _press_position: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _box: BoxContainer
var _header: HBoxContainer
var _orientation_button: Button
var _orientation_pressed: bool = false
var _orientation_dragging: bool = false
var _orientation_press_position: Vector2 = Vector2.ZERO
var _orientation_move_offset: Vector2 = Vector2.ZERO
var _moving_panel: bool = false
var _move_offset: Vector2 = Vector2.ZERO

func build(
	titles: Array[String],
	visibility: Dictionary,
	fold_callback: Callable,
	toggle_callback: Callable,
	style: StyleBox,
	display_names: Dictionary = {}
) -> void:
	name = "멀티UI"
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	position = Vector2.ZERO
	custom_minimum_size = Vector2(80, 430)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_panel_gui_input)
	var panel_style: StyleBox = style.duplicate()
	panel_style.content_margin_left = 0.0
	panel_style.content_margin_top = 0.0
	panel_style.content_margin_right = 0.0
	panel_style.content_margin_bottom = 0.0
	add_theme_stylebox_override("panel", panel_style)
	on_fold = fold_callback
	on_toggle_window = toggle_callback
	_box = BoxContainer.new()
	_box.vertical = true
	_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_box.add_theme_constant_override("separation", 3)
	add_child(_box)
	_header = HBoxContainer.new()
	_header.mouse_filter = Control.MOUSE_FILTER_PASS
	_header.add_theme_constant_override("separation", 2)
	var fold: Button = Button.new()
	fold.text = "▾"
	fold.custom_minimum_size = HEADER_BUTTON_SIZE
	fold.focus_mode = Control.FOCUS_NONE
	fold.pressed.connect(_on_fold)
	_header.add_child(fold)
	_orientation_button = Button.new()
	_orientation_button.custom_minimum_size = ORIENTATION_BUTTON_SIZE
	_orientation_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_orientation_button.focus_mode = Control.FOCUS_NONE
	_orientation_button.add_theme_stylebox_override(
		"normal", _make_orientation_button_style(Color("#18231f"), Color("#e1c47b"), 2)
	)
	_orientation_button.add_theme_stylebox_override(
		"hover", _make_orientation_button_style(Color("#263830"), Color("#fff2c3"), 2)
	)
	_orientation_button.add_theme_stylebox_override(
		"pressed", _make_orientation_button_style(Color("#324a40"), Color("#ffd36b"), 2)
	)
	_orientation_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_orientation_button.gui_input.connect(_on_orientation_button_gui_input)
	_header.add_child(_orientation_button)
	_box.add_child(_header)
	list = GridContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.columns = 1
	list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(list)
	for title in titles:
		var button: Button = Button.new()
		button.text = str(icon_glyphs.get(title, title.substr(0, 1)))
		button.tooltip_text = str(display_names.get(title, title))
		button.custom_minimum_size = ICON_BUTTON_SIZE
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 17)
		button.add_theme_color_override("font_color", Color("#f0d995"))
		button.add_theme_color_override("font_hover_color", Color("#fff2c3"))
		button.gui_input.connect(_on_button_gui_input.bind(title, button))
		buttons[title] = button
		button.visible = bool(visibility.get(title, true))
		list.add_child(button)
	_refresh_orientation_button()
	set_horizontal(false)

func set_reorder_callback(callback: Callable) -> void:
	on_reorder = callback

func set_horizontal(value: bool) -> void:
	horizontal = value
	if _box != null:
		_box.vertical = not horizontal
	if _header != null:
		_header.alignment = (
			BoxContainer.ALIGNMENT_BEGIN if horizontal else BoxContainer.ALIGNMENT_CENTER
		)
		_header.size_flags_vertical = (
			Control.SIZE_SHRINK_CENTER if horizontal else Control.SIZE_FILL
		)
	if list != null:
		list.columns = maxi(buttons.size(), 1) if horizontal else 1
		list.size_flags_horizontal = (
			Control.SIZE_SHRINK_BEGIN if horizontal else Control.SIZE_SHRINK_CENTER
		)
		list.size_flags_vertical = (
			Control.SIZE_SHRINK_CENTER if horizontal else Control.SIZE_SHRINK_BEGIN
		)
		_update_minimum_size()
	_refresh_orientation_button()

func _on_fold() -> void:
	if on_fold.is_valid():
		on_fold.call()

func set_expanded(value: bool) -> void:
	collapsed = not value
	list.visible = value
	_update_minimum_size()
	if collapsed:
		for title in buttons:
			var window: Control = get_tree().get_first_node_in_group("field_window_%s" % str(title)) as Control
			if window != null:
				window.minimum_size_changed.emit()

func _update_minimum_size() -> void:
	if list == null:
		return
	var visible_count: int = 0
	for button in buttons.values():
		if (button as Button).visible:
			visible_count += 1
	var header_size: Vector2 = (
		_header.get_combined_minimum_size()
		if _header != null
		else Vector2(HEADER_BUTTON_SIZE.x + 2.0 + ORIENTATION_BUTTON_SIZE.x, HEADER_BUTTON_SIZE.y)
	)
	var header_width: float = header_size.x
	var header_height: float = maxf(HEADER_BUTTON_SIZE.y, header_size.y)
	var width: float = header_width if horizontal else maxf(ICON_BUTTON_SIZE.x, header_width)
	var height: float = header_height
	if not collapsed and visible_count > 0:
		var list_size: Vector2 = list.get_combined_minimum_size()
		if horizontal:
			width = header_width + 3.0 + list_size.x
			height = maxf(header_height, list_size.y)
		else:
			width = maxf(width, list_size.x)
			height = header_height + 3.0 + list_size.y
	custom_minimum_size = Vector2(width, height)
	size = custom_minimum_size
	clamp_to_viewport()

func _toggle_orientation() -> void:
	set_horizontal(not horizontal)
	orientation_changed.emit(horizontal)

func _refresh_orientation_button() -> void:
	if _orientation_button != null:
		_orientation_button.text = ""
		_orientation_button.tooltip_text = (
			"세로로 배치 (드래그: 이동)" if horizontal else "가로로 배치 (드래그: 이동)"
		)

func _make_orientation_button_style(
	bg_color: Color, border_color: Color, border_width: int
) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(int(ORIENTATION_BUTTON_SIZE.x * 0.5))
	style.corner_detail = 16
	style.anti_aliasing = true
	style.content_margin_left = 0.0
	style.content_margin_top = 0.0
	style.content_margin_right = 0.0
	style.content_margin_bottom = 0.0
	return style

func _on_orientation_button_gui_input(event: InputEvent) -> void:
	if (
		event is InputEventMouseButton
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		and (event as InputEventMouseButton).pressed
	):
		_orientation_pressed = true
		_orientation_dragging = false
		_orientation_press_position = (event as InputEventMouseButton).global_position
		_orientation_move_offset = global_position - _orientation_press_position
		move_to_front()
		_orientation_button.accept_event()

func _on_panel_gui_input(event: InputEvent) -> void:
	if (
		event is InputEventMouseButton
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		and (event as InputEventMouseButton).pressed
	):
		_moving_panel = true
		_move_offset = global_position - (event as InputEventMouseButton).global_position
		move_to_front()

func _input(event: InputEvent) -> void:
	if _orientation_pressed:
		if event is InputEventMouseMotion:
			var motion: InputEventMouseMotion = event as InputEventMouseMotion
			if (
				not _orientation_dragging
				and motion.global_position.distance_to(_orientation_press_position) >= DRAG_THRESHOLD
			):
				_orientation_dragging = true
			if _orientation_dragging:
				global_position = motion.global_position + _orientation_move_offset
				clamp_to_viewport()
			get_viewport().set_input_as_handled()
		elif (
			event is InputEventMouseButton
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
			and not (event as InputEventMouseButton).pressed
		):
			var was_dragging: bool = _orientation_dragging
			_orientation_pressed = false
			_orientation_dragging = false
			if was_dragging:
				clamp_to_viewport()
				position_changed.emit(position)
			else:
				_toggle_orientation()
			get_viewport().set_input_as_handled()
		return
	if not _moving_panel:
		return
	if event is InputEventMouseMotion:
		global_position = (event as InputEventMouseMotion).global_position + _move_offset
		clamp_to_viewport()
		get_viewport().set_input_as_handled()
	elif (
		event is InputEventMouseButton
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		and not (event as InputEventMouseButton).pressed
	):
		_moving_panel = false
		clamp_to_viewport()
		position_changed.emit(position)
		get_viewport().set_input_as_handled()

func clamp_to_viewport() -> bool:
	if not is_inside_tree():
		return false
	var viewport_size: Vector2 = get_viewport_rect().size
	if viewport_size == Vector2.ZERO:
		return false
	var old_position: Vector2 = position
	var max_position: Vector2 = (viewport_size - size).max(Vector2.ZERO)
	position = Vector2(
		clampf(position.x, 0.0, max_position.x),
		clampf(position.y, 0.0, max_position.y)
	)
	return not position.is_equal_approx(old_position)

func is_collapsed() -> bool:
	return collapsed

func _on_button_gui_input(event: InputEvent, title: String, button: Button) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mouse_button: InputEventMouseButton = event as InputEventMouseButton
		if mouse_button.pressed:
			_pressed_button = button
			_press_position = mouse_button.global_position
			_dragging = false
			button.accept_event()
		else:
			if _pressed_button != button:
				return
			if _dragging:
				_finish_reorder(mouse_button.global_position)
			else:
				_toggle_window(title)
			_pressed_button = null
			_dragging = false
			button.accept_event()
	elif event is InputEventMouseMotion and _pressed_button == button:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		if not _dragging and motion.global_position.distance_to(_press_position) >= 8.0:
			_dragging = true
		if _dragging:
			_reorder_at(motion.global_position)
		button.accept_event()

func _reorder_at(pointer_position: Vector2) -> void:
	if _pressed_button == null or list.get_child_count() < 2:
		return
	var target_button: Button = null
	for child in list.get_children():
		var candidate: Button = child as Button
		if candidate != null and candidate != _pressed_button and candidate.visible and candidate.get_global_rect().has_point(pointer_position):
			target_button = candidate
			break
	if target_button != null:
		var target_index: int = target_button.get_index()
		list.move_child(_pressed_button, target_index)
		if on_reorder.is_valid():
			on_reorder.call()

func _finish_reorder(_global_position: Vector2) -> void:
	if on_reorder.is_valid():
		on_reorder.call()

func _toggle_window(title: String) -> void:
	if on_toggle_window.is_valid():
		on_toggle_window.call(title)

func refresh_visibility(visibility: Dictionary) -> void:
	for title in buttons:
		var button: Button = buttons[title] as Button
		button.visible = bool(visibility.get(title, true))
	_update_minimum_size()
