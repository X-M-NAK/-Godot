@tool
extends RefCounted
## Built-in best-practice guides (Markdown files) the AI can consult on demand.
##
## Guides ship in addons/ia_dash/knowledge/. A project can add its own team
## conventions as .md files in res://ia_dash_guides/; those are listed first.
## Each guide starts with "# Title" and a "> one-line summary".

const BUILTIN_DIR := "res://addons/ia_dash/knowledge"
const PROJECT_DIR := "res://ia_dash_guides"

## Always worth knowing, whatever the project.
const CORE := ["principles", "gdscript_style", "godot_architecture"]


## [{id, title, summary, path, project}] — project guides first.
static func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for dir: String in [PROJECT_DIR, BUILTIN_DIR]:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		var files := DirAccess.get_files_at(dir)
		files.sort()
		for f: String in files:
			if f.get_extension().to_lower() != "md" or f.to_lower() == "readme.md":
				continue
			var path := dir.path_join(f)
			var head := _head(path)
			out.append({"id": f.get_basename(), "title": head.title, "summary": head.summary, "path": path, "project": dir == PROJECT_DIR})
	return out


static func read(id: String) -> String:
	for g: Dictionary in list():
		if g.id == id.get_basename().to_lower() or g.id == id:
			return FileAccess.get_file_as_string(g.path)
	return ""


## Short index for the system prompt.
static func index_markdown() -> String:
	var lines: Array[String] = []
	for g: Dictionary in list():
		lines.append("- %s%s: %s" % [g.id, " (project conventions)" if g.project else "", g.summary if not str(g.summary).is_empty() else g.title])
	return "\n".join(lines)


## Guide ids that fit the detected project type, core ones first.
static func recommended(project_type: String) -> Array[String]:
	var ids: Array[String] = []
	ids.assign(CORE)
	var t := project_type.to_lower()
	if t.contains("platformer"):
		ids.append("platformer_2d")
	elif t.contains("top-down") or t.contains("3d"):
		ids.append("movement_recipes")
	if t.begins_with("ui"):
		ids.append("ui")
	for g: Dictionary in list():
		if g.project:
			ids.push_front(g.id)
	return ids


static func _head(path: String) -> Dictionary:
	var title := path.get_file().get_basename()
	var summary := ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"title": title, "summary": summary}
	for _i in 6:
		if f.eof_reached():
			break
		var line := f.get_line().strip_edges()
		if line.begins_with("# ") and title == path.get_file().get_basename():
			title = line.substr(2)
		elif line.begins_with("> ") and summary.is_empty():
			summary = line.substr(2)
	return {"title": title, "summary": summary}
