@tool
extends PanelContainer
## Shows a tool call: a compact activity row, or an approval card with a diff.

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")
const MD := preload("res://addons/ia_dash/ui/markdown.gd")

signal decided(approved: bool, always: bool)
signal undo_requested(change: Dictionary)
signal link_clicked(meta: String)

const TITLES := {
	"get_project_overview": ["Read project overview", "Godot"],
	"list_files": ["List files", "Folder"],
	"read_file": ["Read", "Script"],
	"search_files": ["Search", "Search"],
	"get_scene_tree": ["Inspect scene", "PackedScene"],
	"get_editor_state": ["Check editor state", "Edit"],
	"run_diagnostics": ["Run diagnostics", "Debug"],
	"get_class_docs": ["Look up docs", "Help"],
	"get_guide": ["Read guide", "HelpSearch"],
	"open_in_editor": ["Open", "Load"],
	"write_file": ["Write", "Save"],
	"edit_file": ["Edit", "Edit"],
	"delete_file": ["Delete", "Remove"],
	"add_node": ["Add node", "Add"],
	"set_node_property": ["Set property", "Edit"],
	"remove_node": ["Remove node", "Remove"],
	"instance_scene": ["Instance", "Instance"],
	"connect_signal": ["Connect signal", "Signals"],
	"create_scene": ["Create scene", "PackedScene"],
	"save_scene": ["Save scene", "Save"],
	"run_game": ["Run game", "Play"],
	"stop_game": ["Stop game", "Stop"],
	"get_game_output": ["Read game output", "Debug"],
	"add_input_action": ["Input action", "InputEventKey"],
	"capture_view": ["Capture", "Image"],
	"show_image": ["Show image", "Image"],
	"claude:Edit": ["Edit", "Edit"],
	"claude:MultiEdit": ["Edit", "Edit"],
	"claude:Write": ["Write", "Save"],
	"claude:Bash": ["Run command", "Terminal"],
	"claude:PowerShell": ["Run command", "Terminal"],
}

var call_info: Dictionary = {}
var _status_icon: TextureRect
var _title: RichTextLabel
var _details: VBoxContainer
var _detail_text: RichTextLabel
var _toggle: Button
var _actions: HBoxContainer
var _body: VBoxContainer


static func describe(call: Dictionary) -> String:
	var args: Dictionary = call.get("args", {})
	var t: Array = TITLES.get(call.get("name", ""), [str(call.get("name", "tool")), "Tools"])
	var target := ""
	for k: String in ["path", "query", "class_name", "name", "node_path", "scene_path", "scene", "signal", "action", "parent_path"]:
		if args.has(k) and not str(args[k]).is_empty():
			target = str(args[k])
			break
	if call.get("name", "") == "add_node":
		target = "%s '%s'" % [args.get("type", ""), args.get("name", "")]
	elif call.get("name", "") == "set_node_property":
		target = "%s.%s" % [args.get("node_path", "."), args.get("property", "")]
	return ("%s %s" % [t[0], target]).strip_edges()


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _base_layout(border: Color, bg: Color) -> void:
	add_theme_stylebox_override("panel", UI.box(bg, 6, 8, border, 1 if border.a > 0 else 0))
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", UI.s(6))
	add_child(_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.s(6))
	_body.add_child(row)
	var kind_icon := TextureRect.new()
	var t: Array = TITLES.get(call_info.get("name", ""), ["", "Tools"])
	kind_icon.texture = UI.icon_any([t[1], "Tools"])
	kind_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	kind_icon.modulate = UI.dim_color()
	row.add_child(kind_icon)
	_title = UI.rich_label()
	_title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_title.meta_clicked.connect(func(m: Variant) -> void: link_clicked.emit(str(m)))
	row.add_child(_title)
	_status_icon = TextureRect.new()
	_status_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(_status_icon)
	_toggle = UI.flat_icon_button("GuiTreeArrowRight", "Show details")
	_toggle.custom_minimum_size = Vector2(UI.s(20), UI.s(20))
	_toggle.visible = false
	_toggle.pressed.connect(_toggle_details)
	row.add_child(_toggle)
	_details = VBoxContainer.new()
	_details.visible = false
	_body.add_child(_details)
	_detail_text = UI.rich_label()
	_detail_text.add_theme_font_size_override("normal_font_size", UI.mono_size() - UI.s(1))
	if UI.mono_font():
		_detail_text.add_theme_font_override("normal_font", UI.mono_font())
	_details.add_child(_detail_text)
	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", UI.s(6))
	_actions.visible = false
	_body.add_child(_actions)


func _title_bbcode(text: String) -> String:
	return MD._linkify_paths(MD._escape(text), UI.accent().to_html(false))


## Compact row for a running / finished tool call.
func setup_activity(call: Dictionary, note: String = "") -> void:
	call_info = call
	_base_layout(Color(0, 0, 0, 0), Color(UI.surface(), 0.55))
	_title.text = _title_bbcode(describe(call))
	if not note.is_empty():
		_title.append_text("  [color=#%s][font_size=%d]%s[/font_size][/color]" % [UI.dim_color().to_html(true), UI.s(11), MD._escape(note)])
	_status_icon.texture = UI.icon_any(["Time", "History"])
	_status_icon.modulate = UI.dim_color()


## Row for activity reported by a CLI agent (no result to show).
func setup_cli_activity(kind: String, detail: String) -> void:
	call_info = {"name": kind}
	_base_layout(Color(0, 0, 0, 0), Color(UI.surface(), 0.55))
	var is_err := kind == "error" or kind == "denied"
	_title.text = "[b]%s[/b] %s" % [MD._escape(kind.capitalize()), _title_bbcode(detail)]
	_status_icon.texture = UI.icon("StatusWarning" if is_err else "StatusSuccess")
	_status_icon.modulate = UI.warning() if is_err else UI.success()


## Approval card with diff preview and Approve / Always allow / Deny.
func setup_approval(call: Dictionary, preview: Dictionary, reasons: Array) -> void:
	call_info = call
	_base_layout(UI.warning(), Color(UI.warning(), 0.07))
	_title.text = "[b]%s[/b]" % _title_bbcode(str(preview.get("title", describe(call))))
	_status_icon.texture = UI.icon("StatusWarning")
	_status_icon.modulate = UI.warning()
	if not reasons.is_empty():
		var why := Label.new()
		why.text = "Needs approval: " + ", ".join(reasons)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.add_theme_color_override("font_color", UI.dim_color())
		why.add_theme_font_size_override("font_size", UI.s(12))
		_body.add_child(why)
		_body.move_child(why, 1)
	var note := str(preview.get("note", ""))
	if not note.is_empty():
		var nl := Label.new()
		nl.text = note
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.add_theme_color_override("font_color", UI.error())
		_body.add_child(nl)
		_body.move_child(nl, 1)
	var diff := str(preview.get("diff", ""))
	if not diff.is_empty():
		_detail_text.text = diff_bbcode(diff)
		_details.visible = true
		_toggle.visible = true
		_toggle.icon = UI.icon("GuiTreeArrowDown")
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size.y = mini(UI.s(320), UI.s(18) * (diff.count("\n") + 2))
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		var bg := PanelContainer.new()
		bg.add_theme_stylebox_override("panel", UI.box(UI.code_bg(), 4, 6))
		bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_details.remove_child(_detail_text)
		_detail_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		bg.add_child(_detail_text)
		scroll.add_child(bg)
		_details.add_child(scroll)
	_actions.visible = true
	var approve := Button.new()
	approve.text = "Approve"
	approve.icon = UI.icon("StatusSuccess")
	approve.tooltip_text = "Run this action once"
	approve.add_theme_stylebox_override("normal", UI.box(UI.accent().darkened(0.35), 4, 8))
	approve.add_theme_stylebox_override("hover", UI.box(UI.accent().darkened(0.2), 4, 8))
	approve.add_theme_color_override("font_color", Color.WHITE)
	var always := Button.new()
	always.text = "Always allow"
	always.tooltip_text = "Approve, and stop asking for '%s' in this project (reset in Settings)" % call.get("name", "")
	var deny := Button.new()
	deny.text = "Deny"
	deny.tooltip_text = "Skip this action and tell the AI"
	_actions.add_child(approve)
	_actions.add_child(always)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions.add_child(spacer)
	_actions.add_child(deny)
	approve.pressed.connect(func() -> void: _decide(true, false))
	always.pressed.connect(func() -> void: _decide(true, true))
	deny.pressed.connect(func() -> void: _decide(false, false))
	approve.call_deferred("grab_focus")
	_waiting = true


var _waiting := false


func _decide(approved: bool, always: bool) -> void:
	_waiting = false
	for c in _actions.get_children():
		c.queue_free()
	var l := Label.new()
	l.text = ("Approved" + (" (always for this tool)" if always else "")) if approved else "Denied"
	l.add_theme_color_override("font_color", UI.success() if approved else UI.dim_color())
	_actions.add_child(l)
	add_theme_stylebox_override("panel", UI.box(Color(UI.surface(), 0.55), 6, 8))
	# Decided: fold the diff away; the arrow still opens it.
	_details.visible = false
	_toggle.icon = UI.icon("GuiTreeArrowRight")
	_status_icon.texture = UI.icon_any(["Time", "History"]) if approved else UI.icon("Close")
	_status_icon.modulate = UI.dim_color()
	decided.emit(approved, always)


func set_result(result: Dictionary) -> void:
	var ok := bool(result.get("ok", false))
	if result.get("denied", false):
		# Denied without a click here: the request was dropped (client left or Stop).
		if _waiting:
			_waiting = false
			for c in _actions.get_children():
				c.queue_free()
			var l := Label.new()
			l.text = "Cancelled"
			l.add_theme_color_override("font_color", UI.dim_color())
			_actions.add_child(l)
			add_theme_stylebox_override("panel", UI.box(Color(UI.surface(), 0.55), 6, 8))
			_details.visible = false
			_status_icon.texture = UI.icon("Close")
			_status_icon.modulate = UI.dim_color()
		return
	_status_icon.texture = UI.icon("StatusSuccess" if ok else "StatusError")
	_status_icon.modulate = UI.success() if ok else UI.error()
	var content := str(result.get("content", ""))
	if not _details.visible or _detail_text.text.is_empty():
		var lines := content.split("\n")
		var shown := "\n".join(lines.slice(0, 40)) + ("\n… (%d more lines)" % (lines.size() - 40) if lines.size() > 40 else "")
		_detail_text.text = MD._escape(shown)
		_toggle.visible = not content.is_empty()
		if not ok:
			_details.visible = true
			_detail_text.text = "[color=#%s]%s[/color]" % [UI.error().to_html(false), MD._escape(content.left(800))]
			_toggle.icon = UI.icon("GuiTreeArrowDown")
	var change: Dictionary = result.get("change", {})
	if ok and not change.is_empty():
		_actions.visible = true
		var undo := Button.new()
		undo.text = "Undo"
		undo.flat = true
		undo.icon = UI.icon_any(["UndoRedo", "Reload", "RotateLeft"])
		undo.tooltip_text = "Restore the previous version"
		undo.pressed.connect(func() -> void:
			undo.disabled = true
			undo.text = "Undone"
			undo_requested.emit(change))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_actions.add_child(spacer)
		_actions.add_child(undo)


func _toggle_details() -> void:
	_details.visible = not _details.visible
	_toggle.icon = UI.icon("GuiTreeArrowDown" if _details.visible else "GuiTreeArrowRight")


static func diff_bbcode(diff: String) -> String:
	var out := PackedStringArray()
	var add := UI.success().to_html(false)
	var rem := UI.error().to_html(false)
	var dim := UI.dim_color().to_html(true)
	for line: String in diff.split("\n"):
		var e := MD._escape(line).replace("\t", "    ")
		if line.begins_with("+"):
			out.append("[color=#%s]%s[/color]" % [add, e])
		elif line.begins_with("-"):
			out.append("[color=#%s]%s[/color]" % [rem, e])
		elif line.begins_with("@@"):
			out.append("[color=#%s]%s[/color]" % [dim, e])
		else:
			out.append(e)
	return "\n".join(out)
