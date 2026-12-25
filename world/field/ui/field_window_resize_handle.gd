class_name FieldWindowResizeHandle
extends Control

var target: Control
var dragging: bool = false
var drag_origin: Vector2 = Vector2.ZERO
var initial_size: Vector2 = Vector2.ZERO

func setup(p_target: Control) -> void:
	target = p_target

func _ready() -> void:
	custom_minimum_size = Vector2(24, 24)
	size = Vector2(24, 24)
	mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 10

func _draw() -> void:
	var button_rect: Rect2 = Rect2(Vector2(3, 3), size - Vector2(6, 6))
	draw_rect(button_rect, Color(0.08, 0.12, 0.10, 0.96), true)
	draw_rect(button_rect, Color("#d6bd7c"), false, 1.5)
	var origin: Vector2 = size - Vector2(6, 6)
	draw_line(origin + Vector2(-12, 0), origin + Vector2(0, -12), Color("#f0d995"), 2.0)
	draw_line(origin + Vector2(-7, 0), origin + Vector2(0, -7), Color("#f0d995"), 2.0)

func _gui_input(event: InputEvent) -> void:
	if target == null:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button: InputEventMouseButton = event as InputEventMouseButton
		dragging = button.pressed
		if dragging:
			drag_origin = button.global_position
			initial_size = target.size
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		var desired: Vector2 = initial_size + motion.global_position - drag_origin
		target.size = Vector2(maxf(220.0, desired.x), maxf(150.0, desired.y))
		accept_event()
