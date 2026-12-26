class_name FieldSkillsWindow
extends VBoxContainer

const BASE_TAB_SCRIPT = preload("res://A Story of Growth/ui/field/field_skill_tab_base.gd")
const CATEGORY_TAB_SCRIPT = preload("res://A Story of Growth/ui/field/field_skill_category_tab.gd")
const ALL_TAB_SCRIPT = preload("res://A Story of Growth/ui/field/field_skill_all_tab.gd")
const FAVORITES_TAB_SCRIPT = preload("res://A Story of Growth/ui/field/field_skill_favorites_tab.gd")

var _field: FieldWindows
var _tabs: TabContainer
var _category_tabs: Array[String] = ["공격", "방어", "보조"]

func build(field: FieldWindows) -> void:
	_field = field
	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tabs)
	_add_tab(tabs, "All", "all", false)
	_add_tab(tabs, "즐겨찾기", "favorite", false)
	for category_name in _category_tabs:
		_add_tab(tabs, category_name, category_name, true)
	_tabs = tabs

func _add_tab(tabs: TabContainer, tab_name: String, category_id: String, is_category: bool) -> void:
	var tab: FieldSkillTabBase
	if is_category:
		var category_tab: FieldSkillCategoryTab = CATEGORY_TAB_SCRIPT.new()
		category_tab.configure(_field, category_id)
		tab = category_tab
	elif category_id == "all":
		var all_tab: FieldSkillAllTab = ALL_TAB_SCRIPT.new()
		all_tab.configure(_field)
		tab = all_tab
	else:
		var favorites_tab: FieldSkillFavoritesTab = FAVORITES_TAB_SCRIPT.new()
		favorites_tab.configure(_field)
		tab = favorites_tab
	tab.name = tab_name
	tabs.add_child(tab)

# Future integration hook: append learned skill dictionaries; category tabs are generated from this list.
func set_skill_categories(categories: Array[String]) -> void:
	_category_tabs = categories.duplicate()
	if _tabs != null:
		for child in _tabs.get_children():
			if child.name != "All" and child.name != "즐겨찾기":
				child.queue_free()
		for category_name in _category_tabs:
			_add_tab(_tabs, category_name, category_name, true)

func add_skill_entry(entry: Dictionary) -> void:
	for tab in _tabs.get_children():
		if tab is FieldSkillTabBase:
			(tab as FieldSkillTabBase).catalog.add_skill_entry(entry)
