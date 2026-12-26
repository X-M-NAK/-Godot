class_name StatusInformation
extends PanelContainer

signal position_changed(position: Vector2)
signal orientation_changed(horizontal: bool)

const ORIENTATION_BUTTON_SIZE: Vector2 = Vector2(12, 12)
const DRAG_THRESHOLD: float = 8.0

var on_slot_pressed: Callable
var on_drag: Callable
var slots: Array[Button] = []
var cards: Array[Dictionary] = []
var _party: FieldParty
var _layout_root: BoxContainer
var _header: HBoxContainer
var _slot_grid: GridContainer
var _orientation_button: Button
var _orientation_pressed: bool = false
var _orientation_dragging: bool = false
var _orientation_press_position: Vector2 = Vector2.ZERO
var _move_offset: Vector2 = Vector2.ZERO
var _fold_button: Button
var _horizontal: bool = false
var _collapsed: bool = false


func build(p_on_slot_pressed: Callable, p_on_drag: Callable, _make_bar: Callable) -> void:
	on_slot_pressed = p_on_slot_pressed
	on_drag = p_on_drag
	name = "상태정보창"
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_drag)
	var panel_style: StyleBox = get_theme_stylebox("panel").duplicate()
	panel_style.content_margin_left = 0.0
	panel_style.content_margin_top = 0.0
	panel_style.content_margin_right = 0.0
	panel_style.content_margin_bottom = 0.0
	add_theme_stylebox_override("panel", panel_style)

	_layout_root = BoxContainer.new()
	_layout_root.vertical = true
	_layout_root.mouse_filter = Control.MOUSE_FILTER_PASS
	_layout_root.add_theme_constant_override("separation", 4)
	_layout_root.gui_input.connect(_on_drag)
	add_child(_layout_root)

	_header = HBoxContainer.new()
	_header.mouse_filter = Control.MOUSE_FILTER_PASS
	_header.add_theme_constant_override("separation", 3)
	_fold_button = Button.new()
	_fold_button.text = "▾"
	_fold_button.custom_minimum_size = Vector2(26, 24)
	_fold_button.tooltip_text = "상태정보 접기"
	_fold_button.focus_mode = Control.FOCUS_NONE
	_fold_button.pressed.connect(_toggle_expanded)
	_header.add_child(_fold_button)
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
	_layout_root.add_child(_header)

	_slot_grid = GridContainer.new()
	_slot_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_slot_grid.add_theme_constant_override("h_separation", 5)
	_slot_grid.add_theme_constant_override("v_separation", 5)
	_slot_grid.gui_input.connect(_on_drag)
	_layout_root.add_child(_slot_grid)

	for index in range(FieldData.MAX_PARTY):
		var slot: Button = Button.new()
		slot.custom_minimum_size = Vector2(56, 62)
		slot.focus_mode = Control.FOCUS_NONE
		slot.pressed.connect(_on_slot_pressed.bind(index))
		var name_label: Label = Label.new()
		name_label.position = Vector2(3, 0)
		name_label.size = Vector2(50, 28)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		name_label.add_theme_font_size_override("font_size", 10)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(name_label)
		var gauge_box: VBoxContainer = VBoxContainer.new()
		gauge_box.position = Vector2(4, 32)
		gauge_box.size = Vector2(48, 22)
		gauge_box.add_theme_constant_override("separation", 2)
		gauge_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(gauge_box)
		var hp: Label = Label.new()
		hp.text = "HP 0/0"
		hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hp.clip_text = true
		hp.add_theme_font_size_override("font_size", 8)
		hp.add_theme_color_override("font_color", Color("#f0a0a0"))
		hp.custom_minimum_size = Vector2(48, 9)
		gauge_box.add_child(hp)
		var mp: Label = Label.new()
		mp.text = "MP 0/0"
		mp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mp.clip_text = true
		mp.add_theme_font_size_override("font_size", 8)
		mp.add_theme_color_override("font_color", Color("#a9c9ef"))
		mp.custom_minimum_size = Vector2(48, 9)
		gauge_box.add_child(mp)
		_slot_grid.add_child(slot)
		slots.append(slot)
		cards.append({"name": name_label, "gauge": gauge_box, "hp": hp, "mp": mp})
	set_horizontal_layout(false)


func update_slots(
	party: FieldParty, main_index: int, selected_indices: Array[int], border: Color
) -> void:
	if party == null:
		return
	_party = party
	var members: Array[FieldUnit] = party.members()
	_update_geometry(members.size())
	for index in range(slots.size()):
		var slot: Button = slots[index]
		if index >= members.size():
			slot.visible = false
			continue
		var member: FieldUnit = members[index]
		slot.visible = true
		var card: Dictionary = cards[index]
		var name_label: Label = card["name"]
		name_label.text = str(member.get_meta("character_name", member.unit_name))
		slot.tooltip_text = "%s · Lv.%d · HP %d/%d · MP %d/%d" % [
			member.unit_name, member.level, member.hp, member.max_hp, member.mp, member.max_mp
		]
		var hp: Label = card["hp"]
		hp.text = "HP %d/%d" % [member.hp, member.max_hp]
		var mp: Label = card["mp"]
		mp.text = "MP %d/%d" % [member.mp, member.max_mp]
		var is_main: bool = index == main_index
		var is_selected: bool = selected_indices.has(index)
		slot.modulate = Color(1.0, 0.84, 0.46) if is_main else Color.WHITE
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("#594d2d") if is_main else Color("#20352d") if is_selected else Color("#18231f")
		style.border_color = Color("#ffd36b") if is_main else Color("#8fe0a0") if is_selected else border
		style.set_border_width_all(2 if is_main or is_selected else 1)
		style.set_corner_radius_all(5)
		slot.add_theme_stylebox_override("normal", style)
		slot.add_theme_stylebox_override("hover", style)
		slot.add_theme_stylebox_override("pressed", style)


func set_horizontal_layout(horizontal: bool) -> void:
	_horizontal = horizontal
	if _layout_root != null:
		_layout_root.vertical = not horizontal
	if _header != null:
		_header.size_flags_vertical = (
			Control.SIZE_SHRINK_CENTER if horizontal else Control.SIZE_FILL
		)
	if _slot_grid != null:
		_slot_grid.size_flags_vertical = (
			Control.SIZE_SHRINK_CENTER if horizontal else Control.SIZE_SHRINK_BEGIN
		)
		var slot_count: int = _party.members().size() if _party != null else FieldData.MAX_PARTY
		_update_geometry(slot_count)
	if _orientation_button != null:
		_orientation_button.text = ""
		_orientation_button.tooltip_text = (
			"세로 배치로 전환 (드래그: 이동)" if horizontal else "가로 배치로 전환 (드래그: 이동)"
		)

func set_expanded(value: bool) -> void:
	_collapsed = not value
	if _slot_grid != null:
		_slot_grid.visible = value
		var slot_count: int = _party.members().size() if _party != null else FieldData.MAX_PARTY
		_update_geometry(slot_count)
	if _fold_button != null:
		_fold_button.text = "▾" if value else "▸"
		_fold_button.tooltip_text = "상태정보 접기" if value else "상태정보 펼치기"


func is_collapsed() -> bool:
	return _collapsed


func _toggle_expanded() -> void:
	set_expanded(_collapsed)


func _toggle_orientation() -> void:
	set_horizontal_layout(not _horizontal)
	orientation_changed.emit(_horizontal)


func _update_geometry(slot_count: int) -> void:
	if _slot_grid == null:
		return
	var visible_count: int = clampi(slot_count, 1, FieldData.MAX_PARTY)
	_slot_grid.columns = FieldData.MAX_PARTY if _horizontal else 1
	var slot_size: Vector2 = Vector2(72, 62) if _horizontal else Vector2(56, 62)
	for index in range(slots.size()):
		var slot: Button = slots[index]
		slot.custom_minimum_size = slot_size
		var card: Dictionary = cards[index]
		var name_label: Label = card["name"]
		name_label.size.x = slot_size.x - 6.0
		var gauge_box: VBoxContainer = card["gauge"]
		gauge_box.size.x = slot_size.x - 8.0
		for key in ["hp", "mp"]:
			var value_label: Label = card[key]
			value_label.custom_minimum_size.x = slot_size.x - 8.0
	var header_size: Vector2 = (
		_header.get_combined_minimum_size() if _header != null else Vector2(41.0, 24.0)
	)
	var header_width: float = header_size.x
	var header_height: float = maxf(24.0, header_size.y)
	var panel_width: float
	var panel_height: float
	if _collapsed:
		panel_width = maxf(header_width, 41.0) if _horizontal else 56.0
		panel_height = header_height
	elif _horizontal:
		var grid_width: float = visible_count * slot_size.x + maxi(visible_count - 1, 0) * 5.0
		panel_width = header_width + 4.0 + grid_width
		panel_height = maxf(header_height, slot_size.y)
	else:
		panel_width = maxf(slot_size.x, header_width)
		panel_height = header_height + 4.0 + visible_count * slot_size.y + maxi(visible_count - 1, 0) * 5.0
	custom_minimum_size = Vector2(panel_width, panel_height)
	size = custom_minimum_size


func _on_slot_pressed(index: int) -> void:
	if on_slot_pressed.is_valid():
		on_slot_pressed.call(index)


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
		_move_offset = global_position - _orientation_press_position
		move_to_front()
		_orientation_button.accept_event()


func _input(event: InputEvent) -> void:
	if not _orientation_pressed:
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		if (
			not _orientation_dragging
			and motion.global_position.distance_to(_orientation_press_position) >= DRAG_THRESHOLD
		):
			_orientation_dragging = true
		if _orientation_dragging:
			global_position = motion.global_position + _move_offset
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


func _on_drag(event: InputEvent) -> void:
	if on_drag.is_valid():
		on_drag.call(event)
