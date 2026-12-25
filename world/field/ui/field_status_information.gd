class_name FieldStatusInformation
extends PanelContainer

# 좌측 파티 상태 UI 컴포넌트. FieldHUD가 데이터 갱신 콜백을 제공한다.
var on_slot_pressed: Callable
var on_drag: Callable
var slots: Array[Button] = []
var cards: Array[Dictionary] = []

func build(p_on_slot_pressed: Callable, p_on_drag: Callable, make_bar: Callable) -> void:
	on_slot_pressed = p_on_slot_pressed
	on_drag = p_on_drag
	name = "상태정보창"
	custom_minimum_size = Vector2(76, 370)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_drag)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	add_child(column)
	column.gui_input.connect(_on_drag)
	for index in range(FieldData.MAX_PARTY):
		var slot: Button = Button.new()
		slot.custom_minimum_size = Vector2(56, 62)
		slot.focus_mode = Control.FOCUS_NONE
		slot.pressed.connect(_on_slot_pressed.bind(index))
		var symbol: Label = Label.new()
		symbol.text = "◇"
		symbol.position = Vector2(3, 0)
		symbol.size = Vector2(50, 30)
		symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(symbol)
		var gauge_box: VBoxContainer = VBoxContainer.new()
		gauge_box.position = Vector2(4, 32)
		gauge_box.size = Vector2(48, 22)
		gauge_box.add_theme_constant_override("separation", 2)
		gauge_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(gauge_box)
		var hp: ProgressBar = make_bar.call(Color("#a83232"))
		hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp.custom_minimum_size = Vector2(48, 8)
		gauge_box.add_child(hp)
		var mp: ProgressBar = make_bar.call(Color("#3b596f"))
		mp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mp.custom_minimum_size = Vector2(48, 6)
		gauge_box.add_child(mp)
		column.add_child(slot)
		slots.append(slot)
		cards.append({"symbol": symbol, "hp": hp, "mp": mp})

func update_slots(party: FieldParty, main_index: int, selected_indices: Array[int], border: Color) -> void:
	if party == null:
		return
	var members: Array[FieldUnit] = party.members()
	for index in range(slots.size()):
		var slot: Button = slots[index]
		if index >= members.size():
			slot.visible = false
			continue
		var member: FieldUnit = members[index]
		slot.visible = true
		var card: Dictionary = cards[index]
		var symbol: Label = card["symbol"]
		symbol.text = "◆" if member == party.main_character else "◇"
		symbol.tooltip_text = "%s · Lv.%d · HP %d/%d · MP %d/%d" % [member.unit_name, member.level, member.hp, member.max_hp, member.mp, member.max_mp]
		var hp: ProgressBar = card["hp"]
		hp.max_value = float(member.max_hp)
		hp.value = float(member.hp)
		var mp: ProgressBar = card["mp"]
		mp.max_value = float(member.max_mp)
		mp.value = float(member.mp)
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

func _on_slot_pressed(index: int) -> void:
	if on_slot_pressed.is_valid():
		on_slot_pressed.call(index)

func _on_drag(event: InputEvent) -> void:
	if on_drag.is_valid():
		on_drag.call(event)
