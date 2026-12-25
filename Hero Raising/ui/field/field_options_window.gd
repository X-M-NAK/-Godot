class_name FieldOptionsWindow
extends VBoxContainer

const SHORTCUTS_TAB_SCRIPT = preload("res://Hero Raising/ui/field/field_options_shortcuts_tab.gd")
const THEME_TAB_SCRIPT = preload("res://Hero Raising/ui/field/field_options_theme_tab.gd")
const PLACEHOLDER_TAB_SCRIPT = preload("res://Hero Raising/ui/field/field_options_placeholder_tab.gd")

var field: FieldWindows
var tabs: TabContainer

func setup(field_windows: FieldWindows) -> void:
	field = field_windows

func _ready() -> void:
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tabs)
	var shortcuts_tab: FieldOptionsShortcutsTab = SHORTCUTS_TAB_SCRIPT.new()
	shortcuts_tab.name = "단축키"
	shortcuts_tab.setup(field)
	tabs.add_child(shortcuts_tab)
	var theme_tab: FieldOptionsThemeTab = THEME_TAB_SCRIPT.new()
	theme_tab.name = "테마"
	theme_tab.setup(field)
	tabs.add_child(theme_tab)
	_add_placeholder("미지정A")
	_add_placeholder("미지정B")

func _add_placeholder(tab_name: String) -> void:
	var placeholder: FieldOptionsPlaceholderTab = PLACEHOLDER_TAB_SCRIPT.new()
	placeholder.name = tab_name
	placeholder.setup(field, tab_name)
	tabs.add_child(placeholder)

func rebuild_rows() -> void:
	var shortcuts_tab: FieldOptionsShortcutsTab = tabs.get_node_or_null("단축키") as FieldOptionsShortcutsTab
	if shortcuts_tab != null:
		shortcuts_tab.refresh()
