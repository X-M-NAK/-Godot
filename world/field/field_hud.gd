class_name FieldHUD
extends CanvasLayer

const COLORS: Dictionary = {"panel": Color("#17241f"), "border": Color("#716543"), "gold": Color("#e1c47b"), "text": Color("#eee8d7"), "muted": Color("#aeb8ac"), "hp": Color("#72d27c"), "exp": Color("#6fa8dc")}
const MAX_LOG_LINES: int = 4
const VIEW_WIDTH: float = 1280.0
const VIEW_HEIGHT: float = 720.0
var party: FieldParty
var textures: Dictionary = {}
var gold: int = 0
var control: FieldControl
var main_character_callback: Callable
var _main_character_index: int = 0
var _hotkey_selected_indices: Array[int] = [0]
var _status_information: FieldStatusInformation
var _main_slot_buttons: Array[Button] = []
var _compact_party_cards: Array[Dictionary] = []
var _gold_label: Label
var _potion_label: Label
var _selection_label: Label
var _command_label: Label
var _rows: Array[Dictionary] = []
var _region_panel: PanelContainer
var _region_name: Label
var _region_hint: Label
var _toast: Label
var _toast_tween: Tween
var _region_tween: Tween
var _log_lines: Array[String] = []
var _quest_window: FieldWindows
var _window_manager: FieldWindows
var _current_region: String = ""
# 메인 캐릭터 HP 바 창(좌측 세로 패널): 위치를 끌어 옮길 수 있게 한다.
var _main_bar_panel: PanelContainer
var _main_bar_drag: bool = false
var _main_bar_drag_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	_build()

func setup(p_party: FieldParty, p_textures: Dictionary) -> void:
	party = p_party
	textures = p_textures
	gold = p_party.gold
	_set_portraits()
	set_gold(gold)
	set_potions(p_party.potion_total())
	refresh()

func set_windows(p_windows: FieldWindows) -> void:
	_quest_window = p_windows
	_window_manager = p_windows


func set_control(p_control: FieldControl) -> void:
	control = p_control
	control.selection_changed.connect(_on_selection_changed)
	_on_selection_changed(control.selection_count(), "")

func set_main_character_callback(p_callback: Callable) -> void:
	main_character_callback = p_callback
	_refresh_main_character_slots()

func set_active_main_character(unit: FieldUnit) -> void:
	if party == null:
		return
	_main_character_index = party.member_index(unit)
	_refresh_main_character_slots()

func set_hotkey_selection(units: Array[FieldUnit]) -> void:
	_hotkey_selected_indices.clear()
	if party != null:
		for unit in units:
			var unit_index: int = party.member_index(unit)
			if unit_index >= 0:
				if unit == party.main_character:
					_main_character_index = unit_index
				_hotkey_selected_indices.append(unit_index)
	_refresh_main_character_slots()

func refresh_main_character_slots() -> void:
	_refresh_main_character_slots()

func _refresh_main_character_slots() -> void:
	if _status_information != null:
		_status_information.update_slots(party, _main_character_index, _hotkey_selected_indices, COLORS["border"])

func _on_main_slot_pressed(index: int) -> void:
	if main_character_callback.is_valid():
		main_character_callback.call(index)

func _on_selection_changed(count: int, label_text: String) -> void:
	if _selection_label == null:
		return
	if count == 0:
		_selection_label.text = "선택 없음"
		return
	if label_text.is_empty():
		label_text = "%d명" % count
	_selection_label.text = "선택: %s [%d명]" % [label_text, count]

func set_command_mode(text: String) -> void:
	if _command_label != null:
		_command_label.text = text
		_command_label.visible = not text.is_empty()


func set_gold(value: int) -> void:
	gold = value
	if _gold_label != null:
		_gold_label.text = "골드  %s G" % _format_number(gold)

func set_potions(total: int, _detail: String = "") -> void:
	if _potion_label != null:
		_potion_label.text = "물약  %d" % total

func set_quest(quest: Dictionary) -> void:
	if _quest_window != null:
		_quest_window.set_quest_data(quest)

func refresh() -> void:
	if party == null:
		return
	var members: Array[FieldUnit] = party.members()
	for i in range(_rows.size()):
		var row: Dictionary = _rows[i]
		var row_box: HBoxContainer = row["root"]
		if i >= members.size():
			row_box.visible = false
			continue
		row_box.visible = true
		var member: FieldUnit = members[i]
		var name_label: Label = row["name"]
		var hp_bar: ProgressBar = row["hp_bar"]
		var exp_bar: ProgressBar = row["exp_bar"]
		var weapon_label: Label = row["weapon"]
		var portrait: TextureRect = row["portrait"]
		name_label.text = "%s Lv.%d" % [member.unit_name, member.level]
		hp_bar.max_value = float(member.max_hp)
		hp_bar.value = float(member.hp)
		var need: int = ExpSystem.get_required_char_exp(member.level)
		exp_bar.max_value = maxf(float(need), 1.0)
		exp_bar.value = float(member.exp_points)
		var hp_ratio: float = float(member.hp) / maxf(float(member.max_hp), 1.0)
		hp_bar.modulate = COLORS["hp"] if hp_ratio > 0.3 else Color("#dc6c5a")
		weapon_label.text = FieldRules.weapon_label(member.weapon)
		portrait.texture = textures.get(member.tex_key)
		portrait.modulate = Color.WHITE if member.alive else Color(0.6, 0.6, 0.6)
	_refresh_main_character_slots()

func set_region(region_name: String, hint: String) -> void:
	if region_name == _current_region:
		return
	_current_region = region_name
	if _region_panel == null:
		return
	_region_name.text = region_name
	_region_hint.text = hint
	_region_panel.visible = true
	_region_panel.modulate.a = 0.0
	if _region_tween != null and _region_tween.is_valid():
		_region_tween.kill()
	_region_tween = create_tween()
	_region_tween.tween_property(_region_panel, "modulate:a", 1.0, 0.25)
	_region_tween.tween_interval(2.2)
	_region_tween.tween_property(_region_panel, "modulate:a", 0.0, 0.55)
	_region_tween.tween_callback(func() -> void: _region_panel.visible = false)

func log_line(text: String, category: String = "") -> void:
	_log_lines.append(text)
	while _log_lines.size() > MAX_LOG_LINES:
		_log_lines.pop_front()
	if _window_manager != null:
		_window_manager.add_log(text, category)

func toast(text: String, color: Color = Color("#ffe9a8")) -> void:
	if _toast == null:
		return
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	_toast.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.7)

func _build() -> void:
	_build_top_bar()
	_build_main_character_bar()
	_build_region_banner()
	_build_toast()

func _build_top_bar() -> void:
	var bar: PanelContainer = _make_panel(Vector2.ZERO, Vector2(VIEW_WIDTH, 56))
	add_child(bar)
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 14)
	bar.add_child(row)
	var title: Label = _make_label(FieldData.FIELD_NAME, 20, COLORS["gold"])
	row.add_child(title)
	var subtitle: Label = _make_label(FieldData.FIELD_SUBTITLE, 13, COLORS["muted"])
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(subtitle)
	_potion_label = _make_label("물약 0", 14, Color("#bfe4c0"))
	row.add_child(_potion_label)
	_gold_label = _make_label("골드 0 G", 16, COLORS["gold"])
	row.add_child(_gold_label)

func _make_party_row(_index: int) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	var portrait_frame: PanelContainer = PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(38, 38)
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait_frame)
	var portrait: TextureRect = TextureRect.new()
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(portrait)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	row.add_child(info)
	var name_label: Label = _make_label("용병", 11, COLORS["text"])
	info.add_child(name_label)
	var hp_bar: ProgressBar = _make_bar(COLORS["hp"])
	hp_bar.custom_minimum_size = Vector2(140, 8)
	info.add_child(hp_bar)
	var exp_bar: ProgressBar = _make_bar(COLORS["exp"])
	exp_bar.custom_minimum_size = Vector2(140, 4)
	info.add_child(exp_bar)
	var weapon_label: Label = _make_label("", 9, COLORS["muted"])
	info.add_child(weapon_label)
	_rows.append({"root": row, "portrait": portrait, "name": name_label, "hp_bar": hp_bar, "exp_bar": exp_bar, "weapon": weapon_label})
	return row

func _build_main_character_bar() -> void:
	var panel: FieldStatusInformation = FieldStatusInformation.new()
	panel.position = Vector2(76, 170)
	panel.build(Callable(self, "_on_main_slot_pressed"), Callable(self, "_on_main_bar_drag"), Callable(self, "_make_bar"))
	add_child(panel)
	_status_information = panel
	_main_bar_panel = panel
	_main_slot_buttons = panel.slots
	_compact_party_cards = panel.cards

func _build_log_panel() -> void:
	var hint_panel: PanelContainer = _make_panel(Vector2(300, 678), Vector2(VIEW_WIDTH - 320, 34))
	add_child(hint_panel)
	var hint: Label = _make_label("A 공격 · S 정지 · D 이동 · Z/X/C 선택 캐릭터 · H 위치 고정 · 우클릭 명령", 12, COLORS["muted"])
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_panel.add_child(hint)

func _build_region_banner() -> void:
	_region_panel = _make_panel(Vector2((VIEW_WIDTH - 380) * 0.5, 112), Vector2(380, 70))
	_region_panel.visible = false
	add_child(_region_panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_region_panel.add_child(box)
	_region_name = _make_label("", 20, COLORS["gold"])
	_region_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_region_name)
	_region_hint = _make_label("", 13, COLORS["muted"])
	_region_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_region_hint)

func _build_toast() -> void:
	_command_label = _make_label("", 16, Color("#ffe08a"))
	_command_label.position = Vector2(460, 78)
	_command_label.size = Vector2(360, 28)
	_command_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_command_label.visible = false
	add_child(_command_label)
	_toast = _make_label("", 18, Color("#ffe9a8"))
	_toast.position = Vector2(390, 206)
	_toast.size = Vector2(500, 26)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	add_child(_toast)

func _set_portraits() -> void:
	if party == null:
		return
	var members: Array[FieldUnit] = party.members()
	for i in range(_rows.size()):
		if i < members.size():
			var portrait: TextureRect = _rows[i]["portrait"]
			portrait.texture = textures.get(members[i].tex_key)

func _make_label(caption: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label

func _make_bar(color: Color) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(48, 8)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _flat_style(Color("#252b32")))
	bar.add_theme_stylebox_override("fill", _flat_style(color))
	return bar

func _make_panel(position: Vector2, size: Vector2) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.position = position
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _flat_style(Color("#17241f"), COLORS["border"]))
	return panel

func _flat_style(bg: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1 if border != Color.TRANSPARENT else 0)
	return style

func _format_number(value: int) -> String:
	var text: String = str(value)
	var result: String = ""
	var count: int = 0
	for i in range(text.length() - 1, -1, -1):
		result = text[i] + result
		count += 1
		if count % 3 == 0 and i > 0:
			result = "," + result
	return result


# 메인 캐릭터 HP 바 창을 드래그해 옮긴다.
func _on_main_bar_drag(event: InputEvent) -> void:
	if _main_bar_panel == null:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if (event as InputEventMouseButton).pressed:
			_main_bar_drag = true
			_main_bar_drag_offset = _main_bar_panel.position - (event as InputEventMouseButton).global_position
			_main_bar_panel.move_to_front()
		elif _main_bar_drag:
			_main_bar_drag = false
	elif event is InputEventMouseMotion and _main_bar_drag:
		_main_bar_panel.position = (event as InputEventMouseMotion).global_position + _main_bar_drag_offset
