class_name DraggableStatusController
extends Node

var panel: StatusInformation
var window_manager: FieldWindows

var _is_dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO

func bind(p_panel: StatusInformation) -> void:
	panel = p_panel
	panel.orientation_changed.connect(_on_orientation_changed)
	panel.position_changed.connect(_on_position_changed)

func set_window_manager(p_windows: FieldWindows) -> void:
	window_manager = p_windows
	if panel == null or window_manager == null:
		return
	window_manager.set_status_panel(panel)
	panel.set_horizontal_layout(window_manager.status_panel_horizontal())
	var configured_pos: Vector2 = window_manager.status_panel_position()
	panel.position = configured_pos
	clamp_to_viewport()
	if not panel.position.is_equal_approx(configured_pos):
		window_manager.set_status_panel_position(panel.position)

func handle_drag_start(event: InputEvent) -> void:
	if panel == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_is_dragging = true
			_drag_offset = panel.global_position - mb.global_position
			panel.move_to_front()

func _input(event: InputEvent) -> void:
	if not _is_dragging or panel == null:
		return
	if event is InputEventMouseMotion:
		panel.global_position = (event as InputEventMouseMotion).global_position + _drag_offset
		clamp_to_viewport()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_is_dragging = false
			_sync_position_to_manager()

func clamp_to_viewport() -> void:
	if panel == null:
		return
	var viewport_size: Vector2 = panel.get_viewport_rect().size
	panel.size = panel.size.min(viewport_size * 0.5)
	var max_pos: Vector2 = (viewport_size - panel.size).max(Vector2.ZERO)
	panel.position = Vector2(
		clampf(panel.position.x, 0.0, max_pos.x),
		clampf(panel.position.y, 0.0, max_pos.y)
	)

func _on_position_changed(_pos: Vector2) -> void:
	clamp_to_viewport()
	_sync_position_to_manager()

func _on_orientation_changed(horizontal: bool) -> void:
	var prev_pos: Vector2 = panel.position if panel != null else Vector2.ZERO
	if window_manager != null:
		window_manager.set_status_panel_horizontal(horizontal)
	clamp_to_viewport()
	if panel != null and not panel.position.is_equal_approx(prev_pos):
		_sync_position_to_manager()

func _sync_position_to_manager() -> void:
	if window_manager != null and panel != null:
		window_manager.set_status_panel_position(panel.position)
