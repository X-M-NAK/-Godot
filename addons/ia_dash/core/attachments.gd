@tool
extends RefCounted
## Message attachments: pasted images, pasted text blocks and @ file mentions.
##
## An attachment is a Dictionary:
##   {type: "image", path: "res://.godot/ia_dash/attachments/x.png", name, w, h}
##   {type: "text",  name: "Pasted text", text: "..."}
##   {type: "file",  path: "res://player.gd"}   (from an @res://… mention)
## Images stay on disk; providers read and encode them when they build a request.

const DIR := "res://.godot/ia_dash/attachments"
## Longest image side sent to the AI (larger images cost more and gain little).
const MAX_SIDE := 1568
## Pasted text this long becomes a block instead of going into the message.
const PASTE_LINES := 12
const PASTE_CHARS := 800
const FILE_CHARS := 20000
const MENTION_EXT := ["gd", "tscn", "tres", "gdshader", "cs", "json", "md", "cfg", "txt", "csv", "glsl", "godot"]
const TEXT_EXT := ["gd", "tscn", "tres", "gdshader", "cs", "json", "md", "cfg", "txt", "csv", "glsl", "godot", "import", "ini", "yaml", "yml", "xml", "html", "shader"]
const IMAGE_EXT := ["png", "jpg", "jpeg", "webp", "bmp", "svg", "tga"]

static var _files_cache: Array[String] = []
static var _files_msec := -100000


# --- Creating ------------------------------------------------------------------

## Saves an image (clipboard or file) as an attachment. Empty Dictionary on failure.
static func from_image(img: Image, name: String = "Pasted image") -> Dictionary:
	if img == null or img.is_empty():
		return {}
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	var longest := maxi(img.get_width(), img.get_height())
	if longest > MAX_SIDE:
		var k := float(MAX_SIDE) / float(longest)
		img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	if img.get_format() != Image.FORMAT_RGBA8 and img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var stem := "img_%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec() % 1000000]
	var path := DIR.path_join(stem + ".png")
	if img.save_png(path) != OK:
		return {}
	# Photos make huge PNGs: fall back to JPEG above ~3 MB.
	var f := FileAccess.open(path, FileAccess.READ)
	if f and f.get_length() > 3_000_000:
		f.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		path = DIR.path_join(stem + ".jpg")
		if img.save_jpg(path, 0.88) != OK:
			return {}
	return {"type": "image", "path": path, "name": name, "w": img.get_width(), "h": img.get_height()}


## Image file from disk (absolute or res://).
static func from_image_file(file_path: String) -> Dictionary:
	var img := Image.new()
	if file_path.get_extension().to_lower() == "svg":
		var data := FileAccess.get_file_as_string(file_path)
		if data.is_empty() or img.load_svg_from_string(data) != OK:
			return {}
	elif img.load(file_path) != OK:
		return {}
	return from_image(img, file_path.get_file())


static func from_text(text: String) -> Dictionary:
	return {"type": "text", "name": "Pasted text", "text": text}


static func is_big_paste(text: String) -> bool:
	return text.length() >= PASTE_CHARS or text.count("\n") + 1 >= PASTE_LINES


static func is_image_path(p: String) -> bool:
	return IMAGE_EXT.has(p.get_extension().to_lower())


# --- Mentions -------------------------------------------------------------------

## "@res://path" tokens in a message, in order, without duplicates.
static func mentions(text: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.create_from_string("@(res://[^\\s,;\"'`<>()\\[\\]]+)")
	for m in re.search_all(text):
		var p := m.get_string(1).trim_suffix(".").trim_suffix(":")
		if not out.has(p):
			out.append(p)
	return out


## Files the @ menu can offer, best first for the query (no "@").
static func search_files(query: String, limit: int = 8) -> Array[Dictionary]:
	var q := query.to_lower().trim_prefix("res://")
	var open := _open_paths()
	var scored: Array[Dictionary] = []
	var all: Array = open.keys()
	all.append_array(_project_files())
	for p: Variant in all:
		var path := str(p)
		var low := path.to_lower().trim_prefix("res://")
		var file := low.get_file()
		var score := -1
		if q.is_empty():
			score = 0
		elif file.begins_with(q):
			score = 3
		elif file.contains(q):
			score = 2
		elif low.contains(q):
			score = 1
		elif _subsequence(q, file):
			score = 0
		if score < 0:
			continue
		var is_open := open.has(path)
		if is_open:
			score += 10
		if path.begins_with("res://addons/"):
			score -= 5
		scored.append({"path": path, "score": score, "open": str(open.get(path, ""))})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.score != b.score:
			return a.score > b.score
		return str(a.path).length() < str(b.path).length())
	var out: Array[Dictionary] = []
	var seen := {}
	for e in scored:
		if seen.has(e.path):
			continue
		seen[e.path] = true
		out.append(e)
		if out.size() >= limit:
			break
	return out


## Open scripts and scenes: path -> "script" | "scene" | "current scene".
static func _open_paths() -> Dictionary:
	var out := {}
	if not Engine.is_editor_hint():
		return out
	var root := EditorInterface.get_edited_scene_root()
	if root and not root.scene_file_path.is_empty():
		out[root.scene_file_path] = "current scene"
	for p in EditorInterface.get_open_scenes():
		if not out.has(p):
			out[p] = "scene"
	var se := EditorInterface.get_script_editor()
	if se:
		var cur := se.get_current_script()
		if cur and not cur.resource_path.is_empty():
			out[cur.resource_path] = "current script"
		for s in se.get_open_scripts():
			if s and not s.resource_path.is_empty() and not s.resource_path.contains("::") and not out.has(s.resource_path):
				out[s.resource_path] = "script"
	return out


static func _project_files() -> Array[String]:
	if Time.get_ticks_msec() - _files_msec < 5000:
		return _files_cache
	_files_cache.clear()
	_walk("res://", 0)
	_files_msec = Time.get_ticks_msec()
	return _files_cache


static func _walk(dir_path: String, depth: int) -> void:
	if depth > 12 or _files_cache.size() > 4000:
		return
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f in d.get_files():
		if MENTION_EXT.has(f.get_extension().to_lower()):
			_files_cache.append(dir_path.path_join(f))
	for sub in d.get_directories():
		if sub.begins_with("."):
			continue
		_walk(dir_path.path_join(sub), depth + 1)


static func _subsequence(q: String, s: String) -> bool:
	var i := 0
	for ch in s:
		if i < q.length() and ch == q[i]:
			i += 1
	return i == q.length() and q.length() >= 2


# --- Sending --------------------------------------------------------------------

## Text the AI gets for the non-image attachments (and mentioned files).
static func prompt_blocks(atts: Array) -> String:
	var out: Array[String] = []
	for a: Dictionary in atts:
		match str(a.get("type", "")):
			"text":
				out.append("<pasted_text>\n%s\n</pasted_text>" % str(a.text))
			"file":
				out.append(_file_block(str(a.path)))
	return "\n\n".join(out)


static func _file_block(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "<file path=\"%s\">(not found)</file>" % path
	if is_image_path(path):
		return "<file path=\"%s\">(image file, attached separately)</file>" % path
	if not TEXT_EXT.has(path.get_extension().to_lower()):
		return "<file path=\"%s\">(binary file, not included)</file>" % path
	var text := FileAccess.get_file_as_string(path)
	var note := ""
	if text.length() > FILE_CHARS:
		text = text.left(FILE_CHARS)
		note = "\n… (truncated: read the rest with your tools if needed)"
	return "<file path=\"%s\">\n%s%s\n</file>" % [path, text, note]


## Image attachments of a message, plus images mentioned with @.
static func images(msg: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a: Variant in msg.get("attachments", []):
		if a is Dictionary and str(a.get("type", "")) == "image" and FileAccess.file_exists(str(a.path)):
			out.append(a)
		elif a is Dictionary and str(a.get("type", "")) == "file" and is_image_path(str(a.path)) and FileAccess.file_exists(str(a.path)):
			out.append({"type": "image", "path": str(a.path), "name": str(a.path).get_file()})
	return out


static func mime(path: String) -> String:
	match path.get_extension().to_lower():
		"jpg", "jpeg":
			return "image/jpeg"
		"webp":
			return "image/webp"
		"gif":
			return "image/gif"
	return "image/png"


## Base64 of an image ready for an API (non-PNG/JPEG/WebP files are re-encoded as PNG).
static func encode(a: Dictionary) -> Dictionary:
	var path := str(a.path)
	var ext := path.get_extension().to_lower()
	if ["png", "jpg", "jpeg", "webp"].has(ext):
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			return {"mime": mime(path), "data": Marshalls.raw_to_base64(bytes)}
	var img := Image.new()
	if ext == "svg":
		img.load_svg_from_string(FileAccess.get_file_as_string(path))
	else:
		img.load(path)
	if img.is_empty():
		return {}
	return {"mime": "image/png", "data": Marshalls.raw_to_base64(img.save_png_to_buffer())}


## Short label for a chip: "Pasted text · 42 lines".
static func label(a: Dictionary) -> String:
	match str(a.get("type", "")):
		"image":
			if int(a.get("w", 0)) > 0:
				return "%s · %d×%d" % [a.get("name", "Image"), int(a.w), int(a.h)]
			return str(a.get("name", "Image"))
		"text":
			var t := str(a.text)
			return "%s · %d lines" % [a.get("name", "Pasted text"), t.count("\n") + 1]
		"file":
			return str(a.path).get_file()
	return "Attachment"
