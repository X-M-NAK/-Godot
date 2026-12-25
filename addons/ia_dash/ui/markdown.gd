@tool
extends RefCounted
## Minimal Markdown -> RichTextLabel BBCode, tuned for chat answers.
## Fenced code blocks are split out so the UI can render them as code panels.

## Splits Markdown into [{type: "text"|"code", content, lang}] (handles an unclosed
## trailing fence while streaming).
static func split_blocks(md: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var lines := md.split("\n")
	var buf: Array[String] = []
	var in_code := false
	var lang := ""
	var fence := ""
	var img_re := RegEx.create_from_string("^!\\[([^\\]]*)\\]\\(<?((?:res://|user://|file://|[A-Za-z]:[\\\\/]|/|~)[^)<>]+?\\.(?i:png|jpe?g|webp|svg|bmp|tga))>?\\)$")
	for line: String in lines:
		var t := line.strip_edges()
		# A line that is only ![alt](res://…) becomes an image block.
		var im := img_re.search(t) if not in_code else null
		if im:
			if not buf.is_empty():
				out.append({"type": "text", "content": "\n".join(buf)})
				buf.clear()
			out.append({"type": "image", "path": _image_path(im.get_string(2)), "content": im.get_string(1)})
			continue
		if not in_code and (t.begins_with("```") or t.begins_with("~~~")):
			if not buf.is_empty():
				out.append({"type": "text", "content": "\n".join(buf)})
				buf.clear()
			in_code = true
			fence = t.left(3)
			lang = t.substr(3).strip_edges()
			continue
		if in_code and t.begins_with(fence) and t.substr(3).strip_edges().is_empty():
			out.append({"type": "code", "content": "\n".join(buf), "lang": lang})
			buf.clear()
			in_code = false
			continue
		buf.append(line)
	if in_code:
		out.append({"type": "code", "content": "\n".join(buf), "lang": lang, "open": true})
	elif not buf.is_empty():
		var s := "\n".join(buf)
		if not s.strip_edges().is_empty():
			out.append({"type": "text", "content": s})
	return out


## colors: {code_bg: Color, link: Color, dim: Color, heading: Color}
static func to_bbcode(md: String, colors: Dictionary) -> String:
	var out: Array[String] = []
	for line: String in md.split("\n"):
		out.append(_line(line, colors))
	return "\n".join(out).strip_edges(false, true)


static func _line(line: String, colors: Dictionary) -> String:
	var stripped := line.strip_edges()
	if stripped.is_empty():
		return ""
	if stripped == "---" or stripped == "***" or stripped == "___":
		return "[color=#%s]────────────[/color]" % (colors.get("dim", Color.GRAY) as Color).to_html(false)
	var indent := line.length() - line.lstrip(" \t").length()
	var pad := "    ".repeat(indent / 2)
	# Headings
	var h := 0
	while h < stripped.length() and h < 6 and stripped[h] == "#":
		h += 1
	if h > 0 and h < stripped.length() and stripped[h] == " ":
		var size: int = [0, 18, 16, 15, 14, 14, 14][h]
		return "[font_size=%d][b]%s[/b][/font_size]" % [int(size * EditorInterface.get_editor_scale()), _inline(stripped.substr(h + 1), colors)]
	# Block quote
	if stripped.begins_with("> "):
		return "[color=#%s]▎ [i]%s[/i][/color]" % [(colors.get("dim", Color.GRAY) as Color).to_html(false), _inline(stripped.substr(2), colors)]
	# Task / bullet lists
	if stripped.begins_with("- [ ] ") or stripped.begins_with("* [ ] "):
		return pad + "☐ " + _inline(stripped.substr(6), colors)
	if stripped.begins_with("- [x] ") or stripped.begins_with("* [x] "):
		return pad + "☑ " + _inline(stripped.substr(6), colors)
	if stripped.begins_with("- ") or stripped.begins_with("* ") or stripped.begins_with("+ "):
		return pad + "  •  " + _inline(stripped.substr(2), colors)
	var num := RegEx.create_from_string("^(\\d+)[.)]\\s+(.*)$").search(stripped)
	if num:
		return pad + "  %s.  %s" % [num.get_string(1), _inline(num.get_string(2), colors)]
	return pad + _inline(stripped, colors)


static func _escape(s: String) -> String:
	return s.replace("[", "[lb]")


static func _inline(text: String, colors: Dictionary) -> String:
	# Pull inline code out first so its content is not formatted.
	var codes: Array[String] = []
	var code_re := RegEx.create_from_string("`([^`]+)`")
	var parts := PackedStringArray()
	var last := 0
	for m: RegExMatch in code_re.search_all(text):
		parts.append(text.substr(last, m.get_start() - last))
		codes.append(m.get_string(1))
		parts.append("\u0001%d\u0001" % (codes.size() - 1))
		last = m.get_end()
	parts.append(text.substr(last))
	var s := _escape("".join(parts))

	var link_color := (colors.get("link", Color.CORNFLOWER_BLUE) as Color).to_html(false)
	# Links [text](url)
	s = RegEx.create_from_string("\\[lb\\]([^\\]]+)\\]\\(([^)\\s]+)\\)").sub(s, "[url=$2][color=#%s]$1[/color][/url]" % link_color, true)
	# Bold / italic / strike
	s = RegEx.create_from_string("\\*\\*([^*]+)\\*\\*").sub(s, "[b]$1[/b]", true)
	s = RegEx.create_from_string("__([^_]+)__").sub(s, "[b]$1[/b]", true)
	s = RegEx.create_from_string("(?<![*\\w])\\*([^*\\s][^*]*)\\*(?!\\*)").sub(s, "[i]$1[/i]", true)
	s = RegEx.create_from_string("(?<![\\w])_([^_\\s][^_]*)_(?![\\w])").sub(s, "[i]$1[/i]", true)
	s = RegEx.create_from_string("~~([^~]+)~~").sub(s, "[s]$1[/s]", true)
	# Clickable res:// paths (outside code spans), with optional :line
	if not s.contains("[url="):
		s = _linkify_paths(s, link_color)

	var bg := (colors.get("code_bg", Color(0, 0, 0, 0.3)) as Color).to_html(true)
	var code_fg := (colors.get("code_fg", Color.WHITE) as Color).to_html(false)
	for i in codes.size():
		var c := codes[i]
		var inner := "[code][bgcolor=#%s][color=#%s] %s [/color][/bgcolor][/code]" % [bg, code_fg, _escape(c)]
		if c.begins_with("res://"):
			inner = "[url=%s]%s[/url]" % [c.replace("]", ""), inner]
		s = s.replace("\u0001%d\u0001" % i, inner)
	return s


static func _linkify_paths(s: String, color: String) -> String:
	var re := RegEx.create_from_string("(?<![=\\w/])(res://[\\w\\-./]+\\.[A-Za-z0-9]+(?::\\d+)?)")
	return re.sub(s, "[url=$1][color=#%s]$1[/color][/url]" % color, true)


## A Markdown image target as a path Image.load() accepts.
static func _image_path(p: String) -> String:
	if p.begins_with("file://"):
		p = p.trim_prefix("file://")
		if p.length() > 2 and p[0] == "/" and p[2] == ":":
			p = p.substr(1)
	if p.begins_with("~"):
		p = (OS.get_environment("USERPROFILE") if OS.has_environment("USERPROFILE") else OS.get_environment("HOME")) + p.substr(1)
	return p.replace("\\", "/")
