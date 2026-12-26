class_name FieldHUD
extends CanvasLayer

const MAX_LOG_LINES: int = 4

var party: FieldParty
var textures: Dictionary = {}
var gold: int = 0
var control: FieldControl
var main_character_callback: Callable

var _main_character_index: int = 0
var _hotkey_selected_indices: Array[int] = [0]
var _log_lines: Array[String] = []

var _status_information: StatusInformation
var _status_drag_controller: DraggableStatusController
var _notification_overlay: HUDNotificationOverlay
var _window_manager: FieldWindows

func _ready() -> void:
	_build()

func _build() -> void:
	_status_information = StatusInformation.new()
	_status_information.position = Vector2(0.0, 80.0)
	add_child(_status_information)

	_status_drag_controller = DraggableStatusController.new()
	add_child(_status_drag_controller)
	_status_drag_controller.bind(_status_information)

	_status_information.build(
		Callable(self, "_on_main_slot_pressed"),
		Callable(_status_drag_controller, "handle_drag_start"),
		Callable(HUDTheme, "make_bar")
	)

	_notification_overlay = HUDNotificationOverlay.new()
	add_child(_notification_overlay)

# --- 외부 시스템 주입 ---

func setup(p_party: FieldParty, p_textures: Dictionary) -> void:
	party = p_party
	textures = p_textures
	gold = p_party.gold
	set_gold(gold)
	set_potions(p_party.potion_total())
	refresh()

func set_windows(p_windows: FieldWindows) -> void:
	_window_manager = p_windows
	_window_manager.set_inventory_gold(gold)
	_status_drag_controller.set_window_manager(p_windows)

func set_control(p_control: FieldControl) -> void:
	control = p_control

func set_main_character_callback(p_callback: Callable) -> void:
	main_character_callback = p_callback
	refresh_main_character_slots()

# --- 상태 및 UI 갱신 ---

func set_active_main_character(unit: FieldUnit) -> void:
	if party == null:
		return
	_main_character_index = party.member_index(unit)
	refresh_main_character_slots()

func set_hotkey_selection(units: Array[FieldUnit]) -> void:
	_hotkey_selected_indices.clear()
	if party != null:
		for unit in units:
			var idx: int = party.member_index(unit)
			if idx >= 0:
				if unit == party.main_character:
					_main_character_index = idx
				_hotkey_selected_indices.append(idx)
	refresh_main_character_slots()

func refresh() -> void:
	refresh_main_character_slots()

func refresh_main_character_slots() -> void:
	if _status_information != null:
		_status_information.update_slots(
			party,
			_main_character_index,
			_hotkey_selected_indices,
			HUDTheme.COLORS["border"]
		)

func set_gold(value: int) -> void:
	gold = value
	if _window_manager != null:
		_window_manager.set_inventory_gold(gold)

func set_potions(_total: int, _detail: String = "") -> void:
	pass

func set_quest(quest: Dictionary) -> void:
	if _window_manager != null:
		_window_manager.set_quest_data(quest)

# --- 알림 및 로그 위임 ---

func set_command_mode(text: String) -> void:
	if _notification_overlay != null:
		_notification_overlay.set_command_mode(text)

func set_region(region_name: String, hint: String) -> void:
	if _notification_overlay != null:
		_notification_overlay.show_region(region_name, hint)

func toast(text: String, color: Color = HUDTheme.COLORS["toast"]) -> void:
	if _notification_overlay != null:
		_notification_overlay.show_toast(text, color)

func log_line(text: String, category: String = "") -> void:
	_log_lines.append(text)
	while _log_lines.size() > MAX_LOG_LINES:
		_log_lines.pop_front()
	if _window_manager != null:
		_window_manager.add_log(text, category)

func _on_main_slot_pressed(index: int) -> void:
	if main_character_callback.is_valid():
		main_character_callback.call(index)
