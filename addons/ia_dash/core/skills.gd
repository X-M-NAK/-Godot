@tool
extends RefCounted
## Skills: ready-made workflows the user starts with /name in the chat.
##
## Built-in skills ship in addons/ia_dash/skills/. A project can add its own
## (or replace a built-in one with the same name) as .md files in
## res://ia_dash_skills/. Each file starts with a small header:
##
##   ---
##   title: Fix errors
##   description: Run the game, read the errors and fix them until the log is clean.
##   icon: Debug            (an editor icon name)
##   start: true            (also show it on the empty chat screen)
##   ---
##   Instructions for the AI, in Markdown.
##
## The file name is the command: fix-errors.md -> /fix-errors.

const BUILTIN_DIR := "res://addons/ia_dash/skills"
const PROJECT_DIR := "res://ia_dash_skills"

static var _cache: Array[Dictionary] = []
static var _cache_time := 0


## [{name, title, description, icon, start, body, path, project}], sorted by name.
static func list() -> Array[Dictionary]:
	# Re-read at most every 2 s, so new or edited files show up without a restart.
	if not _cache.is_empty() and Time.get_ticks_msec() - _cache_time < 2000:
		return _cache
	var by_name := {}
	for dir: String in [BUILTIN_DIR, PROJECT_DIR]:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for f: String in DirAccess.get_files_at(dir):
			if f.get_extension().to_lower() != "md" or f.to_lower() == "readme.md":
				continue
			var s := parse(FileAccess.get_file_as_string(dir.path_join(f)))
			s["name"] = f.get_basename().to_lower()
			s["path"] = dir.path_join(f)
			s["project"] = dir == PROJECT_DIR
			by_name[s.name] = s
	var out: Array[Dictionary] = []
	for k: String in by_name:
		out.append(by_name[k])
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name < b.name)
	_cache = out
	_cache_time = Time.get_ticks_msec()
	return out


static func find(name: String) -> Dictionary:
	name = name.trim_prefix("/").to_lower()
	for s: Dictionary in list():
		if s.name == name:
			return s
	return {}


## Skills whose name or title contains the query, best matches first.
static func search(query: String) -> Array[Dictionary]:
	var q := query.trim_prefix("/").strip_edges().to_lower()
	var starts: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for s: Dictionary in list():
		if q.is_empty() or s.name.begins_with(q):
			starts.append(s)
		elif s.name.contains(q) or str(s.title).to_lower().contains(q) or str(s.description).to_lower().contains(q):
			rest.append(s)
	return starts + rest


## Header fields + body of a skill file.
static func parse(text: String) -> Dictionary:
	var s := {"title": "", "description": "", "icon": "Tools", "start": false, "body": text.strip_edges()}
	if not text.begins_with("---"):
		return s
	var end := text.find("\n---", 3)
	if end == -1:
		return s
	for line: String in text.substr(3, end - 3).split("\n"):
		var i := line.find(":")
		if i == -1:
			continue
		var k := line.left(i).strip_edges().to_lower()
		var v := line.substr(i + 1).strip_edges()
		if k == "start":
			s.start = v.to_lower() == "true"
		elif k in ["title", "description", "icon"]:
			s[k] = v
	s.body = text.substr(end + 4).strip_edges()
	return s


## "/name extra words" -> {skill, extra}, or {} when the text is not a skill command.
static func match_command(text: String) -> Dictionary:
	if not text.begins_with("/"):
		return {}
	var first := text.get_slice(" ", 0).get_slice("\n", 0)
	var skill := find(first)
	if skill.is_empty():
		return {}
	return {"skill": skill, "extra": text.substr(first.length()).strip_edges()}


## The message the AI gets for a skill run.
static func prompt(skill: Dictionary, extra: String) -> String:
	return "Run the \"%s\" skill. Follow these steps; the user's own words below take priority over them.\n\n<skill name=\"%s\">\n%s\n</skill>\n\nUser's request: %s" % [
		skill.title, skill.name, skill.body, extra if not extra.is_empty() else "(nothing more; follow the skill)"]
