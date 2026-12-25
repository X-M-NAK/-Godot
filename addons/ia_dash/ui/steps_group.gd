@tool
extends VBoxContainer
## Folds the AI's work steps (tool calls) into one block. The header says what
## it is doing right now; click it to see every step.

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")

## Title from ToolCard.TITLES -> what to show while it runs.
const DOING := {
	"Read project overview": "Reading the project",
	"List files": "Listing files",
	"Read": "Reading",
	"Search": "Searching",
	"Inspect scene": "Inspecting",
	"Check editor state": "Checking the editor",
	"Run diagnostics": "Running diagnostics",
	"Look up docs": "Looking up",
	"Read guide": "Reading guide",
	"Open": "Opening",
	"Write": "Writing",
	"Edit": "Editing",
	"Delete": "Deleting",
	"Add node": "Adding node",
	"Set property": "Setting",
	"Remove node": "Removing",
	"Instance": "Adding",
	"Connect signal": "Connecting",
	"Create scene": "Creating scene",
	"Save scene": "Saving scene",
	"Input action": "Adding input action",
	"Capture": "Taking a picture",
	"Show image": "Showing a picture",
	"Run game": "Running the game",
	"Stop game": "Stopping the game",
	"Read game output": "Reading game output",
}

var _head: Button
var _icon: TextureRect
var _text: Label
var _arrow: TextureRect
var _body: VBoxContainer
var _count := 0
var _running := 0
var _failed := 0
var _spin := 0.0
## Last activity reported by a CLI agent; shown until finish().
var _live := ""


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UI.s(4))

	_head = Button.new()
	_head.flat = true
	_head.focus_mode = Control.FOCUS_ALL
	_head.custom_minimum_size.y = UI.s(28)
	_head.add_theme_stylebox_override("normal", UI.box(Color(UI.surface(), 0.55), 6, 8))
	_head.add_theme_stylebox_override("hover", UI.box(UI.surface().lightened(0.04), 6, 8))
	_head.add_theme_stylebox_override("pressed", UI.box(UI.surface(), 6, 8))
	_head.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 6, 8, UI.accent(), 1))
	_head.pressed.connect(func() -> void: set_open(not _body.visible))
	add_child(_head)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = UI.s(8)
	row.offset_right = -UI.s(8)
	row.add_theme_constant_override("separation", UI.s(8))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(row)
	_icon = TextureRect.new()
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.pivot_offset = Vector2(UI.s(8), UI.s(8))
	row.add_child(_icon)
	_text = Label.new()
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_text.add_theme_color_override("font_color", UI.dim_color())
	row.add_child(_text)
	_arrow = TextureRect.new()
	_arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_arrow.texture = UI.icon("GuiTreeArrowRight")
	_arrow.modulate = UI.dim_color()
	row.add_child(_arrow)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", UI.s(12))
	add_child(pad)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", UI.s(4))
	_body.visible = false
	pad.add_child(_body)
	_refresh("")


func _process(delta: float) -> void:
	if _running > 0 or not _live.is_empty():
		_spin += delta * 5.0
		_icon.modulate.a = 0.55 + 0.45 * absf(sin(_spin))


## card: a ToolCard already set up. label: what it does ("Read res://a.gd").
func add_step(card: Control, label: String) -> void:
	_body.add_child(card)
	_count += 1
	_running += 1
	_live = label
	_refresh(label)


## Short text the AI wrote between steps ("Now the player script.").
func add_note(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", UI.dim_color())
	l.add_theme_font_size_override("font_size", UI.s(12))
	_body.add_child(l)


## Call when a step's result arrives.
func step_done(ok: bool) -> void:
	_running = maxi(0, _running - 1)
	if not ok:
		_failed += 1
	_refresh("")


## A step that is already finished when added (history, CLI activity).
func add_done_step(card: Control, ok: bool = true) -> void:
	_body.add_child(card)
	_count += 1
	if not ok:
		_failed += 1
	_refresh("")


func set_open(open: bool) -> void:
	_body.visible = open
	_arrow.texture = UI.icon("GuiTreeArrowDown" if open else "GuiTreeArrowRight")


## For CLI agents, whose steps arrive already done: show what it is doing.
func show_label(label: String) -> void:
	_live = label
	_refresh(label)


## Ends the running look (turn stopped or finished).
func finish() -> void:
	_running = 0
	_live = ""
	_refresh("")


func _refresh(label: String) -> void:
	if _running > 0 or not _live.is_empty():
		_text.text = doing(_live if not _live.is_empty() else label) + "…"
		_text.add_theme_color_override("font_color", UI.font_color())
		_icon.texture = UI.icon_any(["Time", "History"])
		_icon.modulate = UI.accent()
		return
	_text.add_theme_color_override("font_color", UI.dim_color())
	_icon.modulate = Color.WHITE
	var steps := "%d step%s" % [_count, "" if _count == 1 else "s"]
	if _failed > 0:
		_text.text = "%s · %d failed" % [steps, _failed]
		_icon.texture = UI.icon("StatusWarning")
		_icon.modulate = UI.warning()
	else:
		_text.text = "Worked through " + steps
		_icon.texture = UI.icon("StatusSuccess")
		_icon.modulate = UI.success()


## "Read res://demo/player.gd" -> "Reading player.gd"
static func doing(label: String) -> String:
	var verb := ""
	for title: String in DOING:
		if label.begins_with(title + " ") or label == title:
			if title.length() > verb.length():
				verb = title
	var rest := label.substr(verb.length()).strip_edges()
	if rest.begins_with("res://"):
		rest = rest.get_file()
	if verb.is_empty():
		return label
	return (str(DOING[verb]) + " " + rest).strip_edges()
