class_name FieldMercenaryFormationTab
extends VBoxContainer

var _field: FieldWindows
var _icons: HBoxContainer
var _zones: HBoxContainer
var _zone_lists: Dictionary = {}

func setup(field: FieldWindows) -> void:
	_field = field

func _ready() -> void:
	_icons = HBoxContainer.new()
	add_child(_icons)
	var help: Label = _field._label("용병 아이콘을 전방·중앙·후방 영역으로 끌어 배치하세요.")
	add_child(help)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_zones = HBoxContainer.new()
	_zones.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zones.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_zones.add_theme_constant_override("separation", 4)
	scroll.add_child(_zones)
	for zone_name in ["전방", "중앙", "후방"]:
		var zone: VBoxContainer = VBoxContainer.new()
		zone.name = zone_name
		zone.custom_minimum_size = Vector2(82, 190)
		zone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		zone.set_meta("formation_zone", zone_name)
		zone.add_child(_field._label(zone_name))
		var drop_zone: FieldFormationDropZone = FieldFormationDropZone.new()
		drop_zone.setup(self, zone_name)
		zone.add_child(drop_zone)
		_zone_lists[zone_name] = drop_zone
		_zones.add_child(zone)
	var footer: HBoxContainer = HBoxContainer.new()
	var apply: Button = Button.new()
	apply.text = "진형 적용"
	apply.pressed.connect(_field.apply_formation_for_active)
	footer.add_child(apply)
	add_child(footer)
	refresh()

func refresh() -> void:
	if _icons == null or _field == null:
		return
	for child in _icons.get_children():
		child.queue_free()
	for zone_list in _zone_lists.values():
		var drop_zone: FieldFormationDropZone = zone_list as FieldFormationDropZone
		for child in drop_zone.contents.get_children():
			child.queue_free()
	for unit in _field._active_mercenary_members():
		if not unit.alive:
			continue
		var zone_name: String = _field._formation_zone_for(unit)
		var zone_list: FieldFormationDropZone = _zone_lists.get(zone_name, _zone_lists.get("중앙")) as FieldFormationDropZone
		zone_list.contents.add_child(_make_icon(unit))

func _make_icon(unit: FieldUnit) -> Button:
	var button: Button = Button.new()
	button.text = "%s\n%s" % ["☠" if not unit.alive else "◆", str(unit.get_meta("character_name", unit.unit_name))]
	button.custom_minimum_size = Vector2(62, 42)
	button.tooltip_text = unit.unit_name
	button.set_drag_forwarding(Callable(self, "_drag_unit_data").bind(unit), Callable(), Callable())
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	return button

func _get_drag_data(_at_position: Vector2) -> Variant:
	return ""

func _drag_unit_data(_at_position: Vector2, unit: FieldUnit) -> Variant:
	var preview: Label = _field._label("◆ " + unit.unit_name)
	preview.custom_minimum_size = Vector2(100, 28)
	set_drag_preview(preview)
	return unit.unit_name

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is String and not str(data).is_empty()

