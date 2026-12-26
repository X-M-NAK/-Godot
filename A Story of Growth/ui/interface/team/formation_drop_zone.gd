class_name FormationDropZone
extends VBoxContainer

var formation_tab: Node
var zone_name: String
var contents: VBoxContainer

func setup(tab: Node, p_zone_name: String) -> void:
	formation_tab = tab
	zone_name = p_zone_name

func _ready() -> void:
	custom_minimum_size = Vector2(72, 130)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_drag_forwarding(
		Callable(),
		Callable(self, "_can_drop_data"),
		Callable(self, "_drop_data")
	)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(72, 130)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.set_drag_forwarding(
		Callable(),
		Callable(self, "_can_drop_data"),
		Callable(self, "_drop_data")
	)
	contents = VBoxContainer.new()
	contents.set_drag_forwarding(Callable(), Callable(self, "_can_drop_data"), Callable(self, "_drop_data"))
	contents.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contents.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_child(contents)
	add_child(panel)

func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	return data is String and not str(data).is_empty()

func _drop_data(_position: Vector2, data: Variant) -> void:
	if formation_tab._field._set_formation_zone(str(data), zone_name):
		formation_tab.refresh()
