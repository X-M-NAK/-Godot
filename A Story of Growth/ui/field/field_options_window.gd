class_name FieldOptionsWindow
extends VBoxContainer

const SHORTCUTS_TAB_SCRIPT = preload("res://A Story of Growth/ui/field/field_options_shortcuts_tab.gd")
const THEME_TAB_SCRIPT = preload("res://A Story of Growth/ui/field/field_options_theme_tab.gd")
const BASIC_TAB_SCRIPT = preload("res://A Story of Growth/ui/field/field_options_basic_tab.gd")
const ADVANCED_TAB_SCRIPT = preload("res://A Story of Growth/ui/field/field_options_advanced_tab.gd")

var field: FieldWindows
var tabs: TabContainer

func setup(field_windows: FieldWindows) -> void:
	field = field_windows

func _ready() -> void:
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tabs)
	var basic_tab: FieldOptionsBasicTab = BASIC_TAB_SCRIPT.new()
	basic_tab.name = "기본"
	basic_tab.setup(field)
	tabs.add_child(basic_tab)
	var theme_tab: FieldOptionsThemeTab = THEME_TAB_SCRIPT.new()
	theme_tab.name = "테마"
	theme_tab.setup(field)
	tabs.add_child(theme_tab)
	var shortcuts_tab: FieldOptionsShortcutsTab = SHORTCUTS_TAB_SCRIPT.new()
	shortcuts_tab.name = "단축키"
	shortcuts_tab.setup(field)
	tabs.add_child(shortcuts_tab)
	var advanced_tab: FieldOptionsAdvancedTab = ADVANCED_TAB_SCRIPT.new()
	advanced_tab.name = "고급"
	advanced_tab.setup(field)
	tabs.add_child(advanced_tab)
	tabs.get_tab_bar().drag_to_rearrange_enabled = false

func rebuild_rows() -> void:
	var shortcuts_tab: FieldOptionsShortcutsTab = tabs.get_node_or_null("단축키") as FieldOptionsShortcutsTab
	if shortcuts_tab != null:
		shortcuts_tab.refresh()
