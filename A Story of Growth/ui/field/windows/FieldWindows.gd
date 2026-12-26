class_name FieldWindows
extends CanvasLayer

const WINDOW_NAMES: Array[String] = ["상태창", "아이템창", "채팅창", "퀘스트창", "용병창", "옵션창", "파티창", "스킬창", "맵", "도움말"]
const WINDOW_DISPLAY_NAMES: Dictionary = {
	"옵션창": "Option",
	"채팅창": "채팅",
	"상태창": "Status",
	"아이템창": "Inventory",
	"퀘스트창": "Mission",
	"용병창": "TEAM",
	"스킬창": "Skill",
	"파티창": "Alliance",
	"맵": "MAP",
}
const CHAT_HEIGHT_QUARTERS: int = 4
const DEFAULT_CHAT_FONT_SIZE: int = 14
const CHAT_FONT_SIZE_OPTIONS: Array[Dictionary] = [
	{"label": "작게", "size": 12},
	{"label": "보통", "size": DEFAULT_CHAT_FONT_SIZE},
	{"label": "크게", "size": 18},
]
const TEXT_COLOR_THEME_ITEMS: Dictionary = {
	"Label": ["font_color"],
	"Button": ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"],
	"CheckBox": ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"],
	"CheckButton": ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"],
	"OptionButton": ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"],
	"LineEdit": ["font_color", "font_selected_color", "font_uneditable_color", "font_placeholder_color"],
	"TextEdit": ["font_color", "font_selected_color", "font_readonly_color", "font_placeholder_color"],
	"RichTextLabel": ["default_color"],
	"ItemList": ["font_color", "font_selected_color", "font_hovered_color", "font_outline_color"],
	"Tree": ["font_color", "font_selected_color", "font_hovered_color", "font_outline_color"],
}
const STATUS_COMPONENT_SCRIPT = preload("res://A Story of Growth/ui/interface/status/status_window.gd")
const STAT_DATA_SCRIPT = preload("res://A Story of Growth/core/status.gd")
const WINDOW_KEYS: Dictionary = {"옵션창":"O", "파티창":"P", "아이템창":"I", "상태창":"U", "스킬창":"K", "용병창":"L", "맵":"M", "퀘스트창":"J", "채팅창":"N"}
const WINDOW_CONFIG_SCRIPT = preload("res://A Story of Growth/ui/field/config/FieldWindowConfig.gd")
var _config_service: FieldWindowConfig = WINDOW_CONFIG_SCRIPT.new()
const SCREEN_SIZE: Vector2 = Vector2(1280.0, 720.0)
const DOCK_WIDTH: float = SCREEN_SIZE.x * 0.5
var windows: Dictionary = {}
var icons: Dictionary = {}
var icon_visibility: Dictionary = {}
var shortcuts: Dictionary = {}
var shortcut_buttons: Dictionary = {}
var edit_mode: bool = false
var _drag_target: Control
var _drag_offset: Vector2 = Vector2.ZERO
var _binding_action: String = ""
var _icons_expanded: bool = true
var _team_panel: PanelContainer
var _icon_bar: PanelContainer
var _multi_ui: MultiUI
var _team_component: VBoxContainer
var _party: FieldParty = null
var team_name: String = "TEAM"
var _active_member_names: Array[String] = []
var _saved_member_order: Array[String] = []
var _formation_zones: Dictionary = {}
var _chat_component: ChatWindow
var _quest_component: QuestWindow
var _options_component: OptionsWindow
var _item_component: ItemWindow
var _status_component: StatusWindow
var _member_status_window: Window
var _member_status_component: StatusWindow
var _recruit_status_window: Window
var _profile_panel: PanelContainer
var _profile_body: VBoxContainer
var _exp_distribution_mode: String = ExpSystem.EXP_DISTRIBUTION_EQUAL
var _window_styles: Dictionary = {}
var _global_window_alpha: float = 0.94
var _theme_color: Color = Color("#000000")
var _text_color: Color = Color("#ffffff")
var _status_panel_position: Vector2 = Vector2(0, 80)
var _status_panel_horizontal: bool = false
var _status_panel: Control
var _multi_ui_position: Vector2 = Vector2.ZERO
var _has_saved_multi_ui_position: bool = false
var _multi_ui_horizontal: bool = false
var _chat_height_step: int = 0
var _chat_font_size: int = DEFAULT_CHAT_FONT_SIZE
var _chat_history: Array[Dictionary] = []


# 대형 편집용 캔버스: 5개의 원을 끌어 각 용병의 자리를 정한다.
# 표시는 화면 기준이며, 실제 적용은 FieldParty.apply_formation 이
# 지휘관의 바라보는 방향으로 회전시킨다.
class _FormationField:
	extends Control

	const RADIUS: float = 13.0

	var field: FieldWindows = null
	var _active: int = -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
		if field != null and field._formation_points.is_empty():
			field._formation_points = field._default_formation_points()

	func _gui_input(event: InputEvent) -> void:
		if field == null:
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var button: InputEventMouseButton = event as InputEventMouseButton
			if button.pressed:
				_active = _pick(button.position)
				accept_event()
			elif _active >= 0:
				_active = -1
				accept_event()
		elif event is InputEventMouseMotion and _active >= 0:
			var motion: InputEventMouseMotion = event as InputEventMouseMotion
			field._formation_points[_active] = _to_local_point(motion.position)
			queue_redraw()
			accept_event()

	func _pick(point: Vector2) -> int:
		var best: int = -1
		var best_distance: float = RADIUS * 1.6
		for index in range(field._formation_points.size()):
			var distance: float = point.distance_to(_center() + field._formation_points[index])
			if distance <= best_distance:
				best_distance = distance
				best = index
		return best

	func _center() -> Vector2:
		return size * 0.5

	func _to_local_point(point: Vector2) -> Vector2:
		return point - _center()

	func _draw() -> void:
		if field == null:
			return
		var center: Vector2 = _center()
		draw_line(center + Vector2(-6, 0), center + Vector2(6, 0), Color(0.9, 0.86, 0.65, 0.6), 1.0)
		draw_line(center + Vector2(0, -6), center + Vector2(0, 6), Color(0.9, 0.86, 0.65, 0.6), 1.0)
		for index in range(field._formation_points.size()):
			var point: Vector2 = center + field._formation_points[index]
			var color: Color = Color("#ffe08a") if index == 0 else Color("#8ef0a0")
			if index == _active:
				color = Color("#ff9a86")
			draw_circle(point, RADIUS, Color(0.09, 0.14, 0.12, 0.85))
			draw_arc(point, RADIUS, 0.0, TAU, 32, color, 2.0, true)
			draw_string(ThemeDB.fallback_font, point + Vector2(-4, 5), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)

func _ready() -> void:
	add_to_group("field_windows")
	layer = 5
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_load_config()
	if shortcuts.is_empty():
		shortcuts = WINDOW_KEYS.duplicate(true)
	_build_icon_bar()
	_build_profile_panel()
	for title in WINDOW_NAMES:
		_create_window(title)
	_set_inventory_view("list")
	_restore_button_order()
	_apply_layout()
	_clamp_status_panel_position()
	_restore_window_alpha()
	_refresh_icons()
	_apply_text_color_to_windows()

func _restore_button_order() -> void:
	var config: ConfigFile = _config_service.load_config()
	var saved_order: Variant = config.get_value("ui", "button_order", [])
	if not saved_order is Array:
		return
	for title in saved_order:
		var button: Control = icons.get(str(title)) as Control
		if button != null and button.get_parent() == _multi_ui.list:
			_multi_ui.list.move_child(button, _multi_ui.list.get_child_count() - 1)

func _load_config() -> void:
	var config: ConfigFile = _config_service.load_config()
	if config.get_value("__status", "load_failed", false):
		return
	var saved_shortcuts: Variant = config.get_value("ui", "shortcuts", {})
	if saved_shortcuts is Dictionary:
		shortcuts = saved_shortcuts
	team_name = str(config.get_value("ui", "team_name", "TEAM"))
	var saved_active_names: Array = config.get_value("ui", "active_members", [])
	_active_member_names.clear()
	for saved_name in saved_active_names:
		_active_member_names.append(str(saved_name))
	var saved_member_order: Variant = config.get_value("ui", "member_order", [])
	_saved_member_order.clear()
	if saved_member_order is Array:
		for saved_name in saved_member_order:
			_saved_member_order.append(str(saved_name))
	var saved_status_position: Variant = config.get_value(
		"ui", "status_panel_position", _status_panel_position
	)
	if saved_status_position is Vector2:
		_status_panel_position = saved_status_position
	_status_panel_horizontal = bool(
		config.get_value("ui", "status_panel_horizontal", false)
	)
	var saved_multi_ui_position: Variant = config.get_value("ui", "icon_bar_position", Vector2.ZERO)
	if saved_multi_ui_position is Vector2:
		_multi_ui_position = saved_multi_ui_position
		_has_saved_multi_ui_position = config.has_section_key("ui", "icon_bar_position")
	_multi_ui_horizontal = bool(config.get_value("ui", "multi_ui_horizontal", false))
	_formation_zones = config.get_value("ui", "formation_zones", {})
	_theme_color = config.get_value("ui", "theme_color", Color("#000000"))
	_global_window_alpha = float(config.get_value("ui", "global_window_alpha", 0.94))
	_text_color = config.get_value("ui", "text_color", Color("#ffffff"))
	var saved_chat_font_size := int(
		config.get_value("ui", "chat_font_size", DEFAULT_CHAT_FONT_SIZE)
	)
	if _is_valid_chat_font_size(saved_chat_font_size):
		_chat_font_size = saved_chat_font_size
	else:
		push_warning("[옵션] 저장된 채팅 글꼴 크기가 올바르지 않아 보통 크기를 사용합니다.")
		_chat_font_size = DEFAULT_CHAT_FONT_SIZE
	var saved_exp_distribution_mode := str(
		config.get_value("ui", "exp_distribution_mode", ExpSystem.EXP_DISTRIBUTION_EQUAL)
	)
	if saved_exp_distribution_mode in [
		ExpSystem.EXP_DISTRIBUTION_EQUAL,
		ExpSystem.EXP_DISTRIBUTION_CONTRIBUTION,
	]:
		_exp_distribution_mode = saved_exp_distribution_mode
	else:
		push_warning("[옵션] 저장된 경험치 분배 방식이 올바르지 않아 균등 분배를 사용합니다.")
	var saved_visible: Variant = config.get_value("ui", "icons", [])
	if saved_visible is Array:
		for title in WINDOW_NAMES:
			icon_visibility[title] = saved_visible.has(title)
		if not saved_visible.has("스킬창"):
			icon_visibility["스킬창"] = true

func _save_config() -> void:
	var config: ConfigFile = ConfigFile.new()
	if _multi_ui != null:
		var saved_order: Array[String] = []
		for child in _multi_ui.list.get_children():
			for title in icons:
				if icons[title] == child:
					saved_order.append(str(title))
		config.set_value("ui", "button_order", saved_order)
	if _icon_bar != null:
		_multi_ui_position = _icon_bar.position
	if _status_panel != null:
		_status_panel_position = _status_panel.position
	config.set_value("ui", "shortcuts", shortcuts)
	config.set_value("ui", "team_name", team_name)
	config.set_value("ui", "theme_color", _theme_color)
	config.set_value("ui", "global_window_alpha", _global_window_alpha)
	config.set_value("ui", "text_color", _text_color)
	config.set_value("ui", "chat_font_size", _chat_font_size)
	config.set_value("ui", "exp_distribution_mode", _exp_distribution_mode)
	config.set_value("ui", "active_members", _active_member_names)
	config.set_value("ui", "status_panel_position", _status_panel_position)
	config.set_value("ui", "status_panel_horizontal", _status_panel_horizontal)
	var member_order: Array[String] = []
	if _party != null:
		for follower in _party.followers:
			member_order.append(follower.unit_name)
	else:
		member_order = _saved_member_order.duplicate()
	config.set_value("ui", "member_order", member_order)
	config.set_value("ui", "icon_bar_position", _multi_ui_position)
	config.set_value("ui", "multi_ui_horizontal", _multi_ui_horizontal)
	config.set_value("ui", "formation_zones", _formation_zones)
	var visible_icons: Array[String] = []
	for title in WINDOW_NAMES:
		if bool(icon_visibility.get(title, true)):
			visible_icons.append(title)
	config.set_value("ui", "icons", visible_icons)
	var dock_sides: Dictionary = {}
	for title in windows:
		var panel: Control = windows[title] as Control
		dock_sides[str(title)] = str(panel.get_meta("dock_side", "right"))
	config.set_value("ui", "dock_sides", dock_sides)
	_config_service.save_config(config)

func _place_defaults() -> void:
	_dock_all_windows("left")
	if _icon_bar != null:
		_icon_bar.position = Vector2(0.0, 150.0)

func _viewport_size() -> Vector2:
	if is_inside_tree():
		var visible_size: Vector2 = get_viewport().get_visible_rect().size
		if visible_size.x > 0.0 and visible_size.y > 0.0:
			return visible_size
	return SCREEN_SIZE

func _clamp_status_panel_position() -> void:
	if _status_panel == null:
		return
	var viewport_size: Vector2 = _viewport_size()
	var max_size: Vector2 = viewport_size * 0.5
	_status_panel.size = _status_panel.size.min(max_size)
	var max_position: Vector2 = (viewport_size - _status_panel.size).max(Vector2.ZERO)
	_status_panel.position = Vector2(
		clampf(_status_panel.position.x, 0.0, max_position.x),
		clampf(_status_panel.position.y, 0.0, max_position.y)
	)
	_status_panel_position = _status_panel.position

func _has_saved_layout(title: String) -> bool:
	var config: ConfigFile = _config_service.load_config()
	if config.get_value("__status", "load_failed", false):
		return false
	var layouts: Variant = config.get_value("ui", "layouts", {})
	return layouts is Dictionary and (layouts as Dictionary).has(title)

func _build_profile_panel() -> void:
	_profile_panel = PanelContainer.new()
	_profile_panel.name = "RecruitProfile"
	_profile_panel.anchor_left = 0.5
	_profile_panel.anchor_right = 0.5
	_profile_panel.anchor_top = 0.5
	_profile_panel.anchor_bottom = 0.5
	var viewport_size: Vector2 = _viewport_size()
	_profile_panel.position = -viewport_size * 0.25
	_profile_panel.size = viewport_size * 0.5
	_profile_panel.custom_minimum_size = Vector2.ZERO
	_profile_panel.visible = false
	_profile_panel.z_index = 50
	_profile_panel.add_theme_stylebox_override("panel", _style())
	add_child(_profile_panel)
	_profile_body = VBoxContainer.new()
	_profile_panel.add_child(_profile_body)

func _close_recruit_status() -> void:
	if _recruit_status_window != null and is_instance_valid(_recruit_status_window):
		_recruit_status_window.queue_free()

func show_recruit_profile(candidate: Dictionary) -> void:
	if _recruit_status_window != null and is_instance_valid(_recruit_status_window):
		_recruit_status_window.queue_free()
	_recruit_status_window = Window.new()
	_recruit_status_window.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_PRIMARY_SCREEN
	_recruit_status_window.name = "RecruitCandidateStatus"
	_recruit_status_window.title = "%s - Status" % str(candidate.get("character_name", candidate.get("name", "용병")))
	_recruit_status_window.size = Vector2i(520, 560)
	_recruit_status_window.close_requested.connect(_close_recruit_status)
	var body: VBoxContainer = VBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_recruit_status_window.add_child(body)
	var status: StatusWindow = StatusWindow.new()
	status.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(status)
	status.build(self)
	var cfg: Dictionary = candidate.duplicate(true)
	cfg["hp"] = int(candidate.get("hp", candidate.get("max_hp", 50)))
	cfg["max_hp"] = int(candidate.get("max_hp", 50))
	cfg["mp"] = int(candidate.get("mp", candidate.get("max_mp", 20)))
	cfg["max_mp"] = int(candidate.get("max_mp", 20))
	cfg["character_name"] = str(candidate.get("character_name", candidate.get("name", "용병")))
	var unit: FieldFollower = FieldFollower.new()
	unit.setup(cfg, null, "party", true)
	unit.set_meta("race_name", str(candidate.get("race_name", "인간")))
	unit.set_meta("job_name", str(candidate.get("job", "무직")))
	unit.set_meta("owned_jobs", candidate.get("owned_jobs", {}))
	unit.set_meta("job_slots", int(candidate.get("job_slots", 3)))
	unit.set_meta("bonus_points", int(candidate.get("bonus_points", 0)))
	status.set_target_unit(unit)
	add_child(_recruit_status_window)
	_recruit_status_window.popup_centered(Vector2i(520, 560))

func _build_icon_bar() -> void:
	var panel: MultiUI = MultiUI.new()
	panel.build(
		WINDOW_NAMES,
		icon_visibility,
		Callable(self, "_toggle_icon_list"),
		Callable(self, "_toggle_window"),
		_style(),
		WINDOW_DISPLAY_NAMES
	)
	panel.set_horizontal(_multi_ui_horizontal)
	add_child(panel)
	_multi_ui = panel
	_icon_bar = panel
	if _has_saved_multi_ui_position:
		panel.position = _multi_ui_position
	else:
		panel.position = Vector2(0.0, 150.0)
	panel.clamp_to_viewport()
	_multi_ui_position = panel.position
	icons = panel.buttons
	panel.set_reorder_callback(Callable(self, "_save_config"))
	panel.position_changed.connect(_on_multi_ui_position_changed)
	panel.orientation_changed.connect(_on_multi_ui_orientation_changed)

func _toggle_edit() -> void:
	edit_mode = not edit_mode


func _toggle_icon_list() -> void:
	_icons_expanded = not _icons_expanded
	if _multi_ui != null:
		_multi_ui.set_expanded(_icons_expanded)

func _refresh_icons() -> void:
	if _multi_ui != null:
		_multi_ui.refresh_visibility(icon_visibility)

func _create_window(title: String) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = str(WINDOW_DISPLAY_NAMES.get(title, title))
	panel.add_to_group("field_window_%s" % title)
	panel.set_meta("ui_title", title)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2.ZERO
	panel.custom_minimum_size = Vector2.ZERO
	var initial_viewport: Vector2 = _viewport_size()
	panel.size = Vector2(minf(initial_viewport.x * 0.5, DOCK_WIDTH), initial_viewport.y)
	panel.set_meta("dock_side", "left")
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _style())
	add_child(panel)
	_window_styles[title] = panel.get_theme_stylebox("panel").duplicate()
	var root: VBoxContainer = VBoxContainer.new()
	root.name = "WindowRoot"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 6)
	panel.add_child(root)
	var header: HBoxContainer = HBoxContainer.new()
	header.name = "WindowHeader"
	root.add_child(header)
	var caption: Label = Label.new()
	caption.text = "Inventory" if title == "아이템창" else str(WINDOW_DISPLAY_NAMES.get(title, title))
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_theme_color_override("font_color", _text_color)
	caption.visible = true
	header.add_child(caption)
	if title == "아이템창":
		var list_view_button: Button = Button.new()
		list_view_button.name = "InventoryListView"
		list_view_button.text = "☰"
		list_view_button.tooltip_text = "리스트 보기"
		list_view_button.pressed.connect(_set_inventory_view.bind("list"))
		header.add_child(list_view_button)
		var grid_view_button: Button = Button.new()
		grid_view_button.name = "InventoryGridView"
		grid_view_button.text = "▦"
		grid_view_button.tooltip_text = "바둑판 보기"
		grid_view_button.pressed.connect(_set_inventory_view.bind("grid"))
		header.add_child(grid_view_button)
	var dock_button: Button = Button.new()
	dock_button.name = "DockSideButton"
	dock_button.text = "X"
	dock_button.tooltip_text = "닫기"
	dock_button.custom_minimum_size = Vector2(30, 24)
	dock_button.pressed.connect(_close_window.bind(panel))
	dock_button.add_theme_stylebox_override("normal", _style())
	dock_button.add_theme_stylebox_override("hover", _style())
	dock_button.add_theme_color_override("font_color", _text_color)
	dock_button.add_theme_color_override("font_hover_color", _text_color)
	header.add_child(dock_button)
	header.gui_input.connect(_on_drag_input.bind(panel))
	var body: VBoxContainer = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	match title:
		"옵션창": _build_options(body)
		"채팅창": _build_chat(body)
		"퀘스트창": _build_quest_window(body)
		"용병창":
			_team_panel = panel
			_team_component = load("res://A Story of Growth/ui/interface/team/team_window.gd").new()
			_team_component.setup(self)
			_team_component.size_flags_vertical = Control.SIZE_EXPAND_FILL
			body.add_child(_team_component)
		"맵": _add_window_component(body, MapWindow.new())
		"도움말": _add_window_component(body, HelpWindow.new())
		"아이템창": _build_item_window(body)
		"상태창": _build_status_window(body)
		"파티창": _add_window_component(body, PartyWindow.new())
		"스킬창": _build_skills_window(body)
	var footer := HBoxContainer.new()
	footer.name = "WindowFooter"
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	var close: Button = Button.new()
	close.name = "WindowCloseButton"
	close.text = "<" if str(panel.get_meta("dock_side", "left")) == "right" else ">"
	close.tooltip_text = "왼쪽으로 이동" if str(panel.get_meta("dock_side", "left")) == "right" else "오른쪽으로 이동"
	close.custom_minimum_size = Vector2(28, 26)
	close.add_theme_color_override("font_color", _text_color)
	close.add_theme_color_override("font_hover_color", _text_color)
	close.pressed.connect(_toggle_window_side.bind(title))
	footer.add_child(close)
	root.add_child(footer)
	windows[title] = panel
	_set_dock_button(title, "left")

func _dock_all_windows(side: String) -> void:
	for title in windows.keys():
		var panel: Control = windows[title] as Control
		panel.visible = false
		if str(title) == "채팅창":
			_chat_height_step = 0
		_dock_panel(panel, side)
		_set_dock_button(str(title), side)

func _set_dock_button(title: String, side: String) -> void:
	var panel: Control = windows.get(title) as Control
	if panel == null:
		return
	var dock_button: Button = panel.get_node_or_null(
		"WindowRoot/WindowFooter/WindowCloseButton"
	) as Button
	var close_button: Button = panel.get_node_or_null(
		"WindowRoot/WindowHeader/DockSideButton"
	) as Button
	if dock_button != null:
		dock_button.visible = title != "채팅창"
		dock_button.text = "<" if side == "right" else ">"
		dock_button.tooltip_text = "왼쪽으로 이동" if side == "right" else "오른쪽으로 이동"
	if close_button != null:
		close_button.text = "X"
		close_button.tooltip_text = "닫기"

func _toggle_window_side(title: String) -> void:
	if title == "채팅창":
		return
	var panel: Control = windows.get(title) as Control
	if panel == null:
		return
	var side: String = str(panel.get_meta("dock_side", "left"))
	var new_side: String = "left" if side == "right" else "right"
	panel.set_meta("dock_side", new_side)
	_dock_panel(panel, new_side)
	_set_dock_button(title, new_side)
	_save_config()

func _dock_panel(panel: Control, side: String) -> void:
	if str(panel.get_meta("ui_title", "")) == "채팅창":
		panel.set_meta("dock_side", "right")
		_apply_chat_geometry(panel)
		return
	var viewport_size: Vector2 = _viewport_size()
	var dock_width: float = minf(viewport_size.x * 0.5, DOCK_WIDTH)
	panel.custom_minimum_size = Vector2.ZERO
	panel.size = Vector2(dock_width, viewport_size.y)
	panel.position = Vector2(dock_width, 0.0) if side == "right" else Vector2.ZERO
	panel.queue_sort()
	panel.set_meta("dock_side", side)

func _apply_chat_geometry(panel: Control) -> void:
	var viewport_size: Vector2 = SCREEN_SIZE
	if is_inside_tree():
		var visible_size: Vector2 = get_viewport().get_visible_rect().size
		if visible_size.x > 0.0 and visible_size.y > 0.0:
			viewport_size = visible_size
	var width: float = viewport_size.x / 3.0
	var height_step: int = maxi(_chat_height_step, 1)
	var height: float = viewport_size.y * float(height_step) / float(CHAT_HEIGHT_QUARTERS)
	panel.custom_minimum_size = Vector2.ZERO
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel.size = Vector2(width, height)
	panel.position = Vector2(viewport_size.x - width, viewport_size.y - height)

func _on_viewport_size_changed() -> void:
	_clamp_status_panel_position()
	for title in windows.keys():
		var window_panel: Control = windows[title] as Control
		var dock_side: String = str(window_panel.get_meta("dock_side", "left"))
		_dock_panel(window_panel, dock_side)
		_set_dock_button(str(title), dock_side)
	if _profile_panel != null:
		var profile_viewport: Vector2 = _viewport_size()
		_profile_panel.position = -profile_viewport * 0.25
		_profile_panel.size = profile_viewport * 0.5
	var panel: Control = windows.get("채팅창") as Control
	if panel != null:
		_apply_chat_geometry(panel)
	var should_save: bool = false
	if _multi_ui != null and _multi_ui.clamp_to_viewport():
		_multi_ui_position = _multi_ui.position
		should_save = true
	if _status_panel != null:
		var viewport_size: Vector2 = _viewport_size()
		var max_position: Vector2 = (viewport_size - _status_panel.size).max(Vector2.ZERO)
		var clamped_position: Vector2 = Vector2(
			clampf(_status_panel.position.x, 0.0, max_position.x),
			clampf(_status_panel.position.y, 0.0, max_position.y)
		)
		if not clamped_position.is_equal_approx(_status_panel.position):
			_status_panel.position = clamped_position
			_status_panel_position = clamped_position
			should_save = true
	if should_save:
		_save_config()

func _set_chat_height_step(step: int) -> void:
	_chat_height_step = clampi(step, 0, CHAT_HEIGHT_QUARTERS)
	var panel: Control = windows.get("채팅창") as Control
	if panel == null:
		return
	if _chat_height_step > 0:
		for title in windows:
			if str(title) == "채팅창":
				continue
			var other_panel: Control = windows[title] as Control
			if other_panel.visible and str(other_panel.get_meta("dock_side", "right")) == "right":
				other_panel.visible = false
	panel.visible = _chat_height_step > 0
	_apply_chat_geometry(panel)
	if panel.visible:
		panel.move_to_front()

func _cycle_chat_height() -> void:
	var next_step: int = (_chat_height_step + 1) % (CHAT_HEIGHT_QUARTERS + 1)
	_set_chat_height_step(next_step)

func _add_window_component(body: VBoxContainer, component: Control) -> void:
	component.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(component)
	if component.has_method("build"):
		component.call("build", self)


func _build_status_window(body: VBoxContainer) -> void:
	_status_component = StatusWindow.new()
	_status_component.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_status_component)
	_status_component.build(self)

func _build_quest_window(body: VBoxContainer) -> void:
	_quest_component = QuestWindow.new()
	_quest_component.setup(self)
	_quest_component.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_quest_component)

func set_quest_data(quest: Dictionary) -> void:
	if _quest_component != null:
		_quest_component.set_quest_data(quest)

func add_log(text: String, category: String = "") -> void:
	var detected := category if not category.is_empty() else _classify_log(text)
	_chat_history.append({"text": text, "category": detected})
	if _chat_component != null:
		_chat_component.append_log(text, detected)

func _classify_log(text: String) -> String:
	if (
		text.contains("G 획득")
		or text.contains("골드 +")
		or text.contains("구입")
		or text.contains("보상")
		or text.contains("물약")
		or text.contains("획득")
		or text.contains("장착")
		or text.contains("강화")
		or text.contains("교체")
	):
		return "아이템"
	if (
		text.contains("공격")
		or text.contains("처치")
		or text.contains("피해")
		or text.contains("전투")
		or text.contains("교전")
		or text.contains("쓰러졌")
		or text.contains("회복")
		or text.contains("버프")
		or text.contains("상태이상")
	):
		return "전투"
	return "시스템"

func _build_chat(body: VBoxContainer) -> void:
	_chat_component = ChatWindow.new()
	_chat_component.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_component.message_sent.connect(_on_chat_message_sent)
	body.add_child(_chat_component)
	_chat_component.set_font_size(_chat_font_size)
	for entry in _chat_history:
		_chat_component.append_log(str(entry.get("text", "")), str(entry.get("category", "시스템")))
	_chat_history.clear()

func _on_chat_message_sent(message: String) -> void:
	_chat_history.append({"text": "[일반] %s" % message, "category": "일반"})

func get_chat_font_size() -> int:
	return _chat_font_size

func set_chat_font_size(font_size: int) -> bool:
	if not _is_valid_chat_font_size(font_size):
		push_warning("[옵션] 지원하지 않는 채팅 글꼴 크기입니다: %d" % font_size)
		return false
	_chat_font_size = font_size
	if _chat_component != null:
		_chat_component.set_font_size(_chat_font_size)
	_save_config()
	return true

func _is_valid_chat_font_size(font_size: int) -> bool:
	for option in CHAT_FONT_SIZE_OPTIONS:
		if int(option["size"]) == font_size:
			return true
	return false

func _build_skills_window(body: VBoxContainer) -> void:
	var skills: SkillsWindow = SkillsWindow.new()
	skills.name = "스킬"
	_add_window_component(body, skills)

func _build_item_window(body: VBoxContainer) -> void:
	_item_component = ItemWindow.new()
	_item_component.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_item_component)
	_item_component.build(self)

func set_inventory_gold(value: int) -> void:
	if _item_component != null:
		_item_component.set_gold(value)

func _set_inventory_view(view: String) -> void:
	if _item_component == null:
		return
	_item_component.set_inventory_view(view == "grid")
	var panel: Control = windows.get("아이템창") as Control
	if panel == null or panel.get_child_count() == 0:
		return
	var root: Node = panel.get_child(0)
	if root.get_child_count() == 0:
		return
	var header: Control = root.get_child(0) as Control
	for child in header.get_children():
		if child is Button and ["InventoryListView", "InventoryGridView"].has(str((child as Button).name)):
			var button: Button = child as Button
			var active: bool = (button.name == "InventoryGridView") == (view == "grid")
			button.add_theme_color_override("font_color", Color.WHITE if active else Color.GRAY)
			button.disabled = active

func _build_options(body: VBoxContainer) -> void:
	_options_component = OptionsWindow.new()
	_options_component.setup(self)
	_options_component.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_options_component)


func _on_global_alpha_changed(value: float) -> void:
	_global_window_alpha = value
	for title in windows:
		var panel: PanelContainer = windows[title] as PanelContainer
		if panel != null and _window_styles.has(title):
			var style: StyleBoxFlat = _window_styles[title].duplicate()
			style.bg_color = _theme_color
			style.bg_color.a = value
			panel.add_theme_stylebox_override("panel", style)
	_save_config()

func _restore_window_alpha() -> void:
	_on_global_alpha_changed(_global_window_alpha)

func _on_text_color_changed(color: Color) -> void:
	_text_color = color
	for title in windows:
		var panel: Control = windows[title] as Control
		if panel == null or panel.get_child_count() == 0:
			continue
		var root: Control = panel.get_child(0) as Control
		if root.get_child_count() == 0:
			continue
		var header: HBoxContainer = root.get_child(0) as HBoxContainer
		for child in header.get_children():
			if child is Label:
				(child as Label).add_theme_color_override("font_color", color)
			elif child is Button:
				(child as Button).add_theme_color_override("font_color", color)
				(child as Button).add_theme_color_override("font_hover_color", color)
		var header_close_button: Button = panel.get_node_or_null(
			"WindowRoot/WindowHeader/DockSideButton"
		) as Button
		if header_close_button != null:
			header_close_button.add_theme_color_override("font_color", color)
			header_close_button.add_theme_color_override("font_hover_color", color)
		var footer_dock_button: Button = panel.get_node_or_null(
			"WindowRoot/WindowFooter/WindowCloseButton"
		) as Button
		if footer_dock_button != null:
			footer_dock_button.add_theme_color_override("font_color", color)
			footer_dock_button.add_theme_color_override("font_hover_color", color)
	_apply_text_color_to_windows()
	_save_config()

func _on_theme_color_changed(color: Color) -> void:
	_theme_color = color
	for title in windows:
		var panel: PanelContainer = windows[title] as PanelContainer
		if panel == null:
			continue
		var alpha: float = _global_window_alpha
		var style: StyleBoxFlat = _window_styles[title].duplicate()
		style.bg_color = _theme_color
		style.bg_color.a = alpha
		panel.add_theme_stylebox_override("panel", style)
	_save_config()


func _apply_text_color_to_windows() -> void:
	for title in windows:
		if title == "채팅창":
			continue
		var panel: Control = windows[title] as Control
		if panel == null:
			continue
		_apply_text_color_to_tree(panel)


func _apply_text_color_to_tree(node: Node, inside_tab_content: bool = false) -> void:
	var apply_to_children := inside_tab_content
	if node is TabContainer:
		var tabs := node as TabContainer
		_apply_text_color_theme(tabs)
		apply_to_children = true
	elif inside_tab_content and node is Control and not node is TabBar:
		_apply_text_color_to_control(node as Control)

	if apply_to_children:
		var callback := Callable(self, "_on_tab_content_child_entered").bind(true)
		if not node.child_entered_tree.is_connected(callback):
			node.child_entered_tree.connect(callback)
	for child in node.get_children():
		_apply_text_color_to_tree(child, apply_to_children)


func _on_tab_content_child_entered(child: Node, inside_tab_content: bool) -> void:
	call_deferred("_apply_text_color_to_tree", child, inside_tab_content)


func _apply_text_color_theme(tabs: TabContainer) -> void:
	var inherited_theme: Theme = tabs.get_theme()
	var text_theme: Theme = inherited_theme.duplicate() as Theme if inherited_theme != null else Theme.new()
	for theme_type in TEXT_COLOR_THEME_ITEMS:
		for item_name in TEXT_COLOR_THEME_ITEMS[theme_type]:
			text_theme.set_color(str(item_name), str(theme_type), _text_color)
	tabs.theme = text_theme


func _apply_text_color_to_control(control: Control) -> void:
	if control is Label:
		control.add_theme_color_override("font_color", _text_color)
	elif control is Button:
		control.add_theme_color_override("font_color", _text_color)
		control.add_theme_color_override("font_hover_color", _text_color)
		control.add_theme_color_override("font_pressed_color", _text_color)
		control.add_theme_color_override("font_disabled_color", _text_color)
	elif control is LineEdit or control is TextEdit:
		control.add_theme_color_override("font_color", _text_color)
		control.add_theme_color_override("font_selected_color", _text_color)
	elif control is RichTextLabel:
		control.add_theme_color_override("default_color", _text_color)
	elif control is ItemList or control is Tree:
		control.add_theme_color_override("font_color", _text_color)
		control.add_theme_color_override("font_selected_color", _text_color)
		control.add_theme_color_override("font_hovered_color", _text_color)
		control.add_theme_color_override("font_outline_color", _text_color)


func _begin_bind(title: String) -> void:
	_binding_action = title
	var button: Button = shortcut_buttons.get(title) as Button
	if button != null:
		button.text = "키 입력..."

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
		return
	var key: InputEventKey = event as InputEventKey
	if not _binding_action.is_empty():
		var key_name: String = OS.get_keycode_string(key.keycode)
		shortcuts[_binding_action] = key_name
		var title: String = _binding_action
		_binding_action = ""
		var bind_button: Button = shortcut_buttons.get(title) as Button
		if bind_button != null:
			bind_button.text = key_name
		_save_config()
		get_viewport().set_input_as_handled()
		return
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		var focus_owner: Control = get_viewport().gui_get_focus_owner()
		if _chat_component == null or _chat_component.has_input_focus():
			return
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return
		var chat_panel: Control = windows.get("채팅창") as Control
		if chat_panel == null:
			return
		if not chat_panel.visible:
			_toggle_window("채팅창")
		_chat_component.focus_input()
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_F2:
		edit_mode = not edit_mode
		get_viewport().set_input_as_handled()
		return
	for title in shortcuts:
		if str(shortcuts[title]).to_upper() == OS.get_keycode_string(key.keycode).to_upper():
			if str(title) == "채팅창":
				_cycle_chat_height()
			else:
				_toggle_window(str(title))
			get_viewport().set_input_as_handled()
			return

# 창의 빈 곳(헤더·본문·여백)을 잡고 끌면 어느 창이든(용병창·옵션창 포함) 이동한다.
# 헤더/본문 하위의 버튼·슬라이더·스크롤 같은 자식 컨트롤을 누르면 그 쪽이 입력을
# 받아 창은 움직이지 않는다.
func _on_drag_input(_event: InputEvent, _panel: Control) -> void:
	# 창 이동은 비활성화. 패널 배치는 좌우 전환 버튼으로만 변경한다.
	return
# 버튼·슬라이더 같은 자식 컨트롤을 누르면 그 쪽이 입력을 받아 창은 움직이지 않는다.
func _on_header_input(event: InputEvent, panel: Control) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if (event as InputEventMouseButton).pressed:
			_drag_target = panel
			_drag_offset = panel.position - (event as InputEventMouseButton).global_position
		elif _drag_target == panel:
			_drag_target = null
			_save_config()
	elif event is InputEventMouseMotion and _drag_target == panel:
		panel.position = (event as InputEventMouseMotion).global_position + _drag_offset


func _close_window(panel: Control) -> void:
	if panel.name == "채팅창":
		_set_chat_height_step(0)
		return
	panel.visible = false

func _toggle_window(title: String) -> void:
	if title == "채팅창":
		_set_chat_height_step(1 if _chat_height_step == 0 else 0)
		return
	var panel: Control = windows.get(title) as Control
	if panel == null:
		return
	if panel.visible:
		panel.visible = false
		return
	var requested_side: String = str(panel.get_meta("dock_side", "left"))
	for other_title in windows.keys():
		if other_title == title:
			continue
		var other_panel: Control = windows[other_title] as Control
		if str(other_title) == "채팅창":
			if str(other_panel.get_meta("dock_side", "right")) == requested_side:
				_set_chat_height_step(0)
			continue
		if other_panel.visible and str(other_panel.get_meta("dock_side", "right")) == requested_side:
			other_panel.visible = false
	panel.visible = true
	if title != "채팅창":
		_apply_text_color_to_tree(panel)
	panel.move_to_front()
	_dock_panel(panel, requested_side)
	_set_dock_button(title, requested_side)

func _apply_layout() -> void:
	var config: ConfigFile = _config_service.load_config()
	if config.get_value("__status", "load_failed", false):
		_dock_all_windows("left")
		return
	var saved_sides: Variant = config.get_value("ui", "dock_sides", {})
	for title in windows:
		var side: String = "left"
		if saved_sides is Dictionary:
			side = str(saved_sides.get(str(title), "left"))
		var panel: Control = windows[title] as Control
		_dock_panel(panel, side)
		_set_dock_button(str(title), side)

func _style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = _theme_color
	style.bg_color.a = 0.94
	style.border_color = Color("#716543")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


# 파티(FieldParty) 참조를 등록한다. 용병창 목록/대형 탭은 이 참조를 통해
# 구성원을 읽고 대형을 적용하므로, 여기서 설정하지 않으면 두 탭이 비어 있다.
func register_recruited_member(unit: FieldUnit) -> void:
	if unit == null or _party == null or not _party.members().has(unit):
		return
	if not _active_member_names.has(unit.unit_name) and _active_team_members().size() < 5:
		_active_member_names.append(unit.unit_name)
		_formation_zones[unit.unit_name] = "중앙"
	_sync_active_formation()
	_save_config()
	refresh_team()

func set_party(p_party: FieldParty) -> void:
	_party = p_party
	if _party != null:
		_party.set_follower_order(_saved_member_order)
		_party.set_exp_distribution_mode(_exp_distribution_mode)
	if _active_member_names.is_empty() and _party != null:
		for unit in _party.members():
			if _active_member_names.size() < 5:
				_active_member_names.append(unit.unit_name)
	if _party != null:
		_party.movement_order_enabled = false
		_party.set_active_members(_active_team_members())
		_party.set_formation_zones(_formation_zones)
		_saved_member_order.clear()
		for follower in _party.followers:
			_saved_member_order.append(follower.unit_name)
	if _team_component != null:
		_team_component.refresh()
	if _status_component != null:
		_status_component.refresh(self)

func set_status_panel(panel: Control) -> void:
	_status_panel = panel

func status_panel_position() -> Vector2:
	return _status_panel_position

func set_status_panel_position(value: Vector2) -> void:
	_status_panel_position = value
	_save_config()

func status_panel_horizontal() -> bool:
	return _status_panel_horizontal

func set_status_panel_horizontal(horizontal: bool) -> void:
	if _status_panel_horizontal == horizontal:
		return
	_status_panel_horizontal = horizontal
	_save_config()

func _on_multi_ui_position_changed(value: Vector2) -> void:
	_multi_ui_position = value
	_has_saved_multi_ui_position = true
	_save_config()

func _on_multi_ui_orientation_changed(horizontal: bool) -> void:
	_multi_ui_horizontal = horizontal
	if _icon_bar != null:
		_multi_ui_position = _icon_bar.position
	_save_config()


func get_exp_distribution_mode() -> String:
	return _exp_distribution_mode


func set_exp_distribution_mode(mode: String) -> bool:
	if mode not in [
		ExpSystem.EXP_DISTRIBUTION_EQUAL,
		ExpSystem.EXP_DISTRIBUTION_CONTRIBUTION,
	]:
		push_warning("[옵션] 알 수 없는 경험치 분배 방식입니다: %s" % mode)
		return false
	_exp_distribution_mode = mode
	if _party != null and not _party.set_exp_distribution_mode(mode):
		return false
	_save_config()
	return true


func _team_members() -> Array[FieldUnit]:
	return _party.members() if _party != null else []

func _active_team_members() -> Array[FieldUnit]:
	var result: Array[FieldUnit] = []
	for unit in _team_members():
		if _is_member_active(unit):
			result.append(unit)
	return result

func _is_member_active(unit: FieldUnit) -> bool:
	return _active_member_names.has(unit.unit_name)

func _toggle_member_active(unit: FieldUnit) -> void:
	if _party == null or unit == _party.main_character:
		return
	if _active_member_names.has(unit.unit_name):
		if unit == _party.main_character:
			return
		_active_member_names.erase(unit.unit_name)
	else:
		if _active_team_members().size() >= 5:
			return
		_active_member_names.append(unit.unit_name)
		_formation_zones[unit.unit_name] = "중앙"
	_sync_active_formation()
	_save_config()
	refresh_team()

func _expel_member(unit: FieldUnit) -> void:
	if _party == null or unit == _party.main_character or not _party.expel_member(unit):
		return
	_active_member_names.erase(unit.unit_name)
	_saved_member_order.erase(unit.unit_name)
	_formation_zones.erase(unit.unit_name)
	_save_config()
	refresh_team()
	if _party != null and _party.hud != null:
		_party.hud.refresh()


func _move_team_order(unit: FieldUnit, direction: int) -> void:
	if _party == null or not _party.move_follower(unit, direction):
		return
	_sync_active_formation()
	_saved_member_order.clear()
	for follower in _party.followers:
		_saved_member_order.append(follower.unit_name)
	_save_config()


func _open_member_skills(unit: FieldUnit) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var skills: Array = unit.skills.duplicate()
	var skill_details: String = CombatSkills.describe_all(skills)
	var popup: Window = Window.new()
	popup.name = "TeamMemberSkills"
	popup.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_PRIMARY_SCREEN
	popup.title = "%s - Skill" % str(unit.get_meta("character_name", unit.unit_name))
	popup.size = Vector2i(420, 300)
	popup.close_requested.connect(popup.queue_free)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(_label("보유 스킬"))
	var description: Label = _label(skill_details)
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(description)
	var close_button: Button = Button.new()
	close_button.text = "닫기"
	close_button.pressed.connect(popup.queue_free)
	box.add_child(close_button)
	popup.add_child(box)
	add_child(popup)
	popup.popup_centered(Vector2i(420, 300))

func _close_member_status() -> void:
	if _member_status_window != null and is_instance_valid(_member_status_window):
		_member_status_window.queue_free()

func _open_member_status(unit: FieldUnit) -> void:
	if _member_status_window != null and is_instance_valid(_member_status_window):
		_member_status_window.queue_free()
	_member_status_window = Window.new()
	_member_status_window.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_PRIMARY_SCREEN
	_member_status_window.name = "TeamMemberStatus"
	_member_status_window.title = "%s - Status" % str(unit.get_meta("character_name", unit.unit_name))
	_member_status_window.size = Vector2i(520, 560)
	_member_status_window.close_requested.connect(_close_member_status)
	var body: VBoxContainer = VBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_member_status_window.add_child(body)
	_member_status_component = StatusWindow.new()
	_member_status_component.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_member_status_component)
	_member_status_component.build(self)
	_member_status_component.set_target_unit(unit)
	add_child(_member_status_window)
	_member_status_window.popup_centered(Vector2i(520, 560))

func _stat_name(key: String) -> String:
	if key == "int":
		return "지식"
	return str(STAT_DATA_SCRIPT.STAT_NAMES.get(key, key))

func _sync_active_formation() -> void:
	if _party == null:
		return
	_party.movement_order_enabled = false
	_party.set_active_members(_active_team_members())
	_party.set_formation_zones(_formation_zones)
	_party.apply_saved_formation()
	if _team_component != null:
		_team_component.refresh()

func apply_formation_for_active() -> void:
	_sync_active_formation()

func _formation_zone_for(unit: FieldUnit) -> String:
	return str(_formation_zones.get(unit.unit_name, "중앙"))

func _set_formation_zone(unit_name: String, zone: String) -> bool:
	if _party == null or not _party.active_member_names.has(unit_name):
		return false
	if not ["전방", "중앙", "후방"].has(zone):
		return false
	_formation_zones[unit_name] = zone
	if _party != null:
		_party.set_formation_zones(_formation_zones)
		_party.apply_saved_formation()
	_save_config()
	return true

func set_team_name(value: String) -> void:
	team_name = value
	if _team_component != null:
		_team_component.set_name_label(value)
	_save_config()


# 팀 구성이 바뀌었을 때 목록 탭을 다시 그린다.
func refresh_status() -> void:
	if _status_component != null:
		_status_component.refresh(self)

func refresh_team() -> void:
	if _team_component != null:
		_team_component.refresh()
	if _status_component != null:
		_status_component.refresh(self)
