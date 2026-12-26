class_name InventoryTabBase
extends VBoxContainer

var grid_mode: bool = false
var layout: Control

func _ready() -> void:
	_refresh_layout()

func set_inventory_view(use_grid: bool) -> void:
	grid_mode = use_grid
	if is_node_ready():
		_refresh_layout()

func _refresh_layout() -> void:
	var previous: Control = get_node_or_null("ItemLayout") as Control
	if previous != null:
		remove_child(previous)
		previous.queue_free()
	if grid_mode:
		var grid: GridContainer = GridContainer.new()
		grid.name = "ItemLayout"
		grid.columns = 6
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		layout = grid
	else:
		var list: VBoxContainer = VBoxContainer.new()
		list.name = "ItemLayout"
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		layout = list
	add_child(layout)
