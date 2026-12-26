extends VBoxContainer

signal name_changed(value: String)

var _field: FieldWindows
var _tabs: TabContainer
var _management: VBoxContainer
var _formation: VBoxContainer
var _name_label: Label
var _name_edit: LineEdit

func setup(field: FieldWindows) -> void:
	_field = field

func _ready() -> void:
	var name_row: HBoxContainer = HBoxContainer.new()
	_name_label = _field._label(_field.team_name)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name_label)
	add_child(name_row)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.custom_minimum_size = Vector2(0, 180)
	add_child(_tabs)
	_management = load("res://A Story of Growth/ui/interface/team/team_management_tab.gd").new()
	_management.name = "구성원 (List)"
	_management.setup(_field)
	_tabs.add_child(_management)
	_formation = load("res://A Story of Growth/ui/interface/team/team_formation_tab.gd").new()
	_formation.name = "진형 (Formation)"
	_formation.setup(_field)
	_tabs.add_child(_formation)

func set_name_label(value: String) -> void:
	if _name_label != null:
		_name_label.text = value

func _begin_rename() -> void:
	_name_edit.text = _field.team_name
	_name_edit.visible = true
	_name_edit.grab_focus()
	_name_edit.select_all()

func _commit_rename(value: String) -> void:
	var clean: String = value.strip_edges()
	if clean.is_empty():
		return
	_field.set_team_name(clean)
	_name_label.text = clean
	_name_edit.visible = false
	name_changed.emit(clean)

func refresh() -> void:
	if _management != null:
		_management.refresh()
	if _formation != null:
		_formation.refresh()
