class_name FieldMultiUI
extends PanelContainer

var on_fold: Callable
var on_toggle_window: Callable
var on_reorder: Callable
var buttons: Dictionary = {}
var icon_glyphs: Dictionary = {"상태창":"▣", "장비창":"⚔", "아이템창":"◇", "채팅창":"☰", "퀘스트창":"◆", "용병창":"♟", "옵션창":"⚙", "파티창":"♧", "스킬창":"✦", "맵":"⌖", "도움말":"?"}
var list: VBoxContainer
var collapsed: bool = false
var _pressed_button: Button
var _press_position: Vector2 = Vector2.ZERO
var _dragging: bool = false

func build(
	titles: Array[String],
	visibility: Dictionary,
	fold_callback: Callable,
	toggle_callback: Callable,
	style: StyleBox,
	display_names: Dictionary = {}
) -> void:
	name = "멀티UI"
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	position = Vector2(-58.0, 150.0)
	size = Vector2(58, 410)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", style)
	on_fold = fold_callback
	on_toggle_window = toggle_callback
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	var fold: Button = Button.new()
	fold.text = "▾"
	fold.pressed.connect(_on_fold)
	box.add_child(fold)
	list = VBoxContainer.new()
	box.add_child(list)
	for title in titles:
		var button: Button = Button.new()
		button.text = str(icon_glyphs.get(title, title.substr(0, 1)))
		button.tooltip_text = str(display_names.get(title, title))
		button.custom_minimum_size = Vector2(38, 32)
		button.add_theme_font_size_override("font_size", 17)
		button.add_theme_color_override("font_color", Color("#f0d995"))
		button.add_theme_color_override("font_hover_color", Color("#fff2c3"))
		button.gui_input.connect(_on_button_gui_input.bind(title, button))
		buttons[title] = button
		button.visible = bool(visibility.get(title, true))
		list.add_child(button)

func set_reorder_callback(callback: Callable) -> void:
	on_reorder = callback

func _on_fold() -> void:
	if on_fold.is_valid():
		on_fold.call()

func set_expanded(value: bool) -> void:
	collapsed = not value
	list.visible = value
	custom_minimum_size.y = 58.0 if collapsed else 0.0
	size.y = 58.0 if collapsed else 410.0
	if collapsed:
		for title in buttons:
			var window: Control = get_tree().get_first_node_in_group("field_window_%s" % str(title)) as Control
			if window != null:
				window.minimum_size_changed.emit()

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
