@tool
extends PanelContainer
## An image in the chat: a capture from capture_view or a picture the answer
## links with ![alt](res://…). Fits the column width; click opens it full size.

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")

const MAX_H := 360

var path := ""
var _tex: TextureRect
var _caption: Label
var _ratio := 1.0


func setup(p_path: String, caption: String = "") -> void:
	path = p_path
	add_theme_stylebox_override("panel", UI.box(UI.code_bg(), 8, 6, Color(UI.font_color(), 0.08), 1))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.s(6))
	add_child(v)
	_tex = TextureRect.new()
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tex.tooltip_text = "Click to open full size"
	_tex.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_open())
	v.add_child(_tex)
	var img := Image.new()
	if _load(img):
		_tex.texture = ImageTexture.create_from_image(img)
		_ratio = float(img.get_height()) / maxf(1.0, img.get_width())
	else:
		_tex.texture = UI.icon("FileBroken")
		_ratio = 0.2
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.s(4))
	v.add_child(row)
	var ic := TextureRect.new()
	ic.texture = UI.icon("Image")
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ic.modulate = UI.dim_color()
	row.add_child(ic)
	_caption = Label.new()
	_caption.text = caption if not caption.is_empty() else path.get_file()
	_caption.tooltip_text = path
	_caption.add_theme_font_size_override("font_size", UI.s(11))
	_caption.add_theme_color_override("font_color", UI.dim_color())
	_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption.custom_minimum_size.x = UI.s(40)
	row.add_child(_caption)
	var open := UI.flat_icon_button("ExternalLink", "Open full size")
	open.pressed.connect(_open)
	row.add_child(open)
	if not path.begins_with("res://"):
		var folder := UI.flat_icon_button("Folder", "Show in folder")
		folder.pressed.connect(func() -> void: OS.shell_show_in_file_manager(path))
		row.add_child(folder)
	elif not path.begins_with("res://.godot/"):
		var show := UI.flat_icon_button("Filesystem", "Show in FileSystem")
		show.pressed.connect(func() -> void: EditorInterface.get_file_system_dock().navigate_to_path(path))
		row.add_child(show)
	resized.connect(_fit)
	_fit.call_deferred()


func _load(img: Image) -> bool:
	if path.begins_with("res://.godot/") or not ResourceLoader.exists(path):
		return img.load(path) == OK and not img.is_empty()
	# Imported project images: use the imported texture (works for svg, etc.).
	var tex: Variant = load(path)
	if tex is Texture2D:
		var got := (tex as Texture2D).get_image()
		if got and not got.is_empty():
			if got.is_compressed():
				got.decompress()
			img.copy_from(got)
			return true
	return img.load(path) == OK and not img.is_empty()


## Height follows the width so the picture keeps its shape.
func _fit() -> void:
	var w := size.x - UI.s(12)
	if w <= 0:
		return
	var h := minf(w * _ratio, UI.s(MAX_H))
	if not is_equal_approx(_tex.custom_minimum_size.y, h):
		_tex.custom_minimum_size.y = h


func _open() -> void:
	OS.shell_open(ProjectSettings.globalize_path(path))
