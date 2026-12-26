class_name ItemWindow
extends VBoxContainer

const CATEGORY_SCRIPTS: Array[Script] = [
	preload("res://A Story of Growth/ui/interface/item/inventory_tabs/inventory_all_tab.gd"),
	preload("res://A Story of Growth/ui/interface/item/inventory_tabs/inventory_equipment_tab.gd"),
	preload("res://A Story of Growth/ui/interface/item/inventory_tabs/inventory_accessory_tab.gd"),
	preload("res://A Story of Growth/ui/interface/item/inventory_tabs/inventory_consumables_tab.gd"),
	preload("res://A Story of Growth/ui/interface/item/inventory_tabs/inventory_scrolls_tab.gd"),
	preload("res://A Story of Growth/ui/interface/item/inventory_tabs/inventory_quest_tab.gd"),
	preload("res://A Story of Growth/ui/interface/item/inventory_tabs/inventory_materials_tab.gd"),
	preload("res://A Story of Growth/ui/interface/item/inventory_tabs/inventory_other_tab.gd")
]
const CATEGORY_NAMES: Array[String] = ["All", "장비", "악세서리", "소모품", "주문서", "퀘스트", "재료", "기타"]
var tabs: TabContainer
var grid_mode: bool = false
var _gold_amount_label: Label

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
	var footer: HBoxContainer = HBoxContainer.new()
	footer.name = "InventoryCurrency"
	footer.custom_minimum_size.y = 28
	footer.add_theme_constant_override("separation", 8)
	add_child(footer)
	var gold_title: Label = Label.new()
	gold_title.text = "소지금"
	footer.add_child(gold_title)
	_gold_amount_label = Label.new()
	footer.add_child(_gold_amount_label)

func set_gold(value: int) -> void:
	if _gold_amount_label != null:
		_gold_amount_label.text = "%s G" % _format_number(value)

func set_inventory_view(use_grid: bool) -> void:
	grid_mode = use_grid
	for child in get_children():
		if child is TabContainer:
			for tab in child.get_children():
				if tab.has_method("set_inventory_view"):
					tab.call("set_inventory_view", grid_mode)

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
