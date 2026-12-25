class_name FieldItemWindow
extends VBoxContainer

const CATEGORY_SCRIPTS: Array[Script] = [
	preload("res://Hero Raising/ui/field/inventory_tabs/inventory_all_tab.gd"),
	preload("res://Hero Raising/ui/field/inventory_tabs/inventory_equipment_tab.gd"),
	preload("res://Hero Raising/ui/field/inventory_tabs/inventory_accessory_tab.gd"),
	preload("res://Hero Raising/ui/field/inventory_tabs/inventory_consumables_tab.gd"),
	preload("res://Hero Raising/ui/field/inventory_tabs/inventory_scrolls_tab.gd"),
	preload("res://Hero Raising/ui/field/inventory_tabs/inventory_quest_tab.gd"),
	preload("res://Hero Raising/ui/field/inventory_tabs/inventory_materials_tab.gd"),
	preload("res://Hero Raising/ui/field/inventory_tabs/inventory_other_tab.gd")
]
const CATEGORY_NAMES: Array[String] = ["All", "장비", "악세서리", "소모품", "주문서", "퀘스트", "재료", "기타"]
var tabs: TabContainer
var grid_mode: bool = false

func build(_field: FieldWindows) -> void:
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(tabs)
	for index in range(CATEGORY_SCRIPTS.size()):
		var tab: Control = CATEGORY_SCRIPTS[index].new()
		tab.name = CATEGORY_NAMES[index]
		tab.set_inventory_view(grid_mode)
		tabs.add_child(tab)

func set_inventory_view(use_grid: bool) -> void:
	grid_mode = use_grid
	for child in get_children():
		if child is TabContainer:
			for tab in child.get_children():
				if tab.has_method("set_inventory_view"):
					tab.call("set_inventory_view", grid_mode)
