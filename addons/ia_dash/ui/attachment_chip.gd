@tool
extends PanelContainer
## A small chip for one attachment: image thumbnail, pasted text or mentioned file.
## Click opens it (image viewer, text preview or the file in the editor).

const UI := preload("res://addons/ia_dash/ui/ui_theme.gd")
const Attachments := preload("res://addons/ia_dash/core/attachments.gd")

signal remove_requested
signal link_clicked(meta: String)

var att: Dictionary


func setup(p_att: Dictionary, removable: bool) -> void:
	att = p_att
	var kind := str(att.get("type", ""))
	add_theme_stylebox_override("panel", UI.box(UI.surface().darkened(0.15), 6, 3, Color(UI.font_color(), 0.12), 1))
	tooltip_text = _tooltip()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gui_input.connect(_on_gui_input)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UI.s(5))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	if kind == "image":
		var tex := _thumb()
		var tr := TextureRect.new()
		tr.texture = tex if tex else UI.icon("Image")
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(UI.s(34), UI.s(26))
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tr)
	else:
		var ic := TextureRect.new()
		ic.texture = UI.icon(_icon_name())
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
	var l := Label.new()
	l.text = Attachments.label(att)
	l.add_theme_font_size_override("font_size", UI.s(12))
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = UI.s(40)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind == "file":
		l.add_theme_color_override("font_color", UI.accent().lightened(0.25))
	h.add_child(l)
	if removable:
		var x := Button.new()
		x.flat = true
		x.icon = UI.icon("Close")
		x.tooltip_text = "Remove"
		x.focus_mode = Control.FOCUS_NONE
		x.custom_minimum_size = Vector2(UI.s(18), UI.s(18))
		x.pressed.connect(func() -> void: remove_requested.emit())
		h.add_child(x)


func _icon_name() -> String:
	match str(att.get("type", "")):
		"text":
			return "TextFile"
		"file":
			var ext := str(att.path).get_extension()
			if ext == "gd" or ext == "cs":
				return "Script"
			if ext == "tscn":
				return "PackedScene"
			if ext == "gdshader":
				return "Shader"
			if Attachments.is_image_path(str(att.path)):
				return "ImageTexture"
			return "File"
	return "File"


func _tooltip() -> String:
	match str(att.get("type", "")):
		"text":
			var t := str(att.text)
			return t.left(400) + ("…" if t.length() > 400 else "") + "\n\n(click to view)"
		"file":
			return "%s\n(click to open)" % att.path
		"image":
			return "%s\n(click to view)" % att.get("name", "Image")
	return ""


func _thumb() -> Texture2D:
	var img := Image.new()
	if img.load(str(att.get("path", ""))) != OK or img.is_empty():
		return null
	var hgt := UI.s(52)
	if img.get_height() > hgt:
		img.resize(maxi(1, int(img.get_width() * float(hgt) / img.get_height())), hgt, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(img)


func _on_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	match str(att.get("type", "")):
		"file":
			link_clicked.emit(str(att.path))
		"image":
			OS.shell_open(ProjectSettings.globalize_path(str(att.path)))
		"text":
			_show_text()


func _show_text() -> void:
	var dlg := AcceptDialog.new()
	dlg.title = Attachments.label(att)
	dlg.ok_button_text = "Close"
	var te := TextEdit.new()
	te.text = str(att.text)
	te.editable = false
	te.custom_minimum_size = Vector2(UI.s(560), UI.s(360))
	te.add_theme_font_override("font", UI.mono_font())
	te.add_theme_font_size_override("font_size", UI.mono_size())
	dlg.add_child(te)
	dlg.close_requested.connect(dlg.queue_free)
	dlg.confirmed.connect(dlg.queue_free)
	EditorInterface.get_base_control().add_child(dlg)
	dlg.popup_centered()
