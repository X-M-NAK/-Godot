@tool
extends EditorPlugin
## AI Dash: AI assistant dock for Godot 4.7+.

const Settings := preload("res://addons/ia_dash/core/settings.gd")
const DashDock := preload("res://addons/ia_dash/ui/dash_dock.gd")

const MENU_ANALYZE := "AI Dash: Analyze Project"

var dock: DashDock


func _enter_tree() -> void:
	Settings.register_settings()
	dock = DashDock.new()
	var icon_path := "res://addons/ia_dash/icons/ia_dash.svg"
	if ResourceLoader.exists(icon_path):
		dock.dock_icon = load(icon_path)
	else:
		dock.icon_name = &"Script"
	var sc := Shortcut.new()
	var key := InputEventKey.new()
	key.keycode = KEY_I
	key.ctrl_pressed = true
	key.alt_pressed = true
	key.command_or_control_autoremap = true
	sc.events = [key]
	dock.dock_shortcut = sc
	dock.default_slot = Settings.position_slot(str(Settings.get_value("dock_position")))
	dock.position_requested.connect(_move_dock)
	add_dock(dock)
	add_tool_menu_item(MENU_ANALYZE, func() -> void: dock.analyze_project())


func _exit_tree() -> void:
	remove_tool_menu_item(MENU_ANALYZE)
	if dock:
		remove_dock(dock)
		dock.queue_free()
		dock = null


## Moves the dock to left / right / bottom. Re-adding resets it to the new default slot.
func _move_dock(position: String) -> void:
	if dock == null:
		return
	remove_dock(dock)
	dock.default_slot = Settings.position_slot(position)
	add_dock(dock)
	dock.make_visible()
