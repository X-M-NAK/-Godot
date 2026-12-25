@tool
extends RefCounted
## Reads the project to build context for the AI and to find common problems.
##
## Everything here is text-based (project.godot, .tscn/.tres and .gd files) so it
## never instantiates user scenes or runs user code.

const SKIP_DIRS := [".godot", ".git", ".import", ".vscode", ".idea", "node_modules", "android", "ios", ".mono"]
const MAX_FILES := 6000
const TEXT_EXT := ["gd", "cs", "tscn", "tres", "gdshader", "gdshaderinc", "cfg", "json", "md", "txt", "godot", "csv", "import", "gdextension", "glsl", "yaml", "yml", "xml", "ini", "toml"]

const TYPES_2D := ["Node2D", "CharacterBody2D", "RigidBody2D", "StaticBody2D", "Area2D", "Sprite2D", "AnimatedSprite2D", "TileMapLayer", "TileMap", "Camera2D", "CollisionShape2D", "CollisionPolygon2D", "Polygon2D", "Line2D", "GPUParticles2D", "CPUParticles2D", "Parallax2D", "ParallaxBackground", "NavigationAgent2D", "PointLight2D"]
const TYPES_3D := ["Node3D", "CharacterBody3D", "RigidBody3D", "StaticBody3D", "Area3D", "MeshInstance3D", "Camera3D", "CollisionShape3D", "DirectionalLight3D", "OmniLight3D", "SpotLight3D", "WorldEnvironment", "GPUParticles3D", "CSGBox3D", "CSGCombiner3D", "NavigationAgent3D", "VehicleBody3D", "GridMap", "Skeleton3D"]
const TYPES_UI := ["Control", "Button", "Label", "Panel", "PanelContainer", "VBoxContainer", "HBoxContainer", "MarginContainer", "GridContainer", "TextureRect", "RichTextLabel", "LineEdit", "TextEdit", "ItemList", "Tree", "TabContainer", "ScrollContainer", "OptionButton", "CheckBox"]

## Godot 3 names that no longer exist in Godot 4.
const GODOT3_TYPES := ["KinematicBody2D", "KinematicBody", "Spatial", "Sprite", "Position2D", "Position3D", "ImmediateGeometry", "Particles2D", "Particles", "Navigation2D", "Navigation", "TextureButton3D", "VisibilityNotifier2D", "YSort", "ARVROrigin"]

var files: Array[String] = []
var counts: Dictionary = {}           # extension -> count
var node_types: Dictionary = {}       # type -> count across scenes
var scripts: Array[Dictionary] = []   # {path, extends, class_name, lines}
var diagnostics: Array[Dictionary] = []  # {severity, path, line, message, code}
var project_type := ""
var dimension := ""
var signals_found: Array[String] = []
var scanned_msec := 0
var _script_texts: Dictionary = {}    # path -> text (only .gd, capped)


# --- Public ----------------------------------------------------------------

func scan(deep: bool = false) -> void:
	var t0 := Time.get_ticks_msec()
	files.clear()
	counts.clear()
	node_types.clear()
	scripts.clear()
	diagnostics.clear()
	signals_found.clear()
	_script_texts.clear()
	_walk("res://")
	_read_scenes()
	_read_scripts()
	_infer_type()
	_check_project_settings()
	_check_scripts()
	if deep:
		_check_script_compilation()
	diagnostics.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _sev_rank(a.severity) < _sev_rank(b.severity))
	scanned_msec = Time.get_ticks_msec() - t0


func issue_counts() -> Dictionary:
	var out := {"error": 0, "warning": 0, "info": 0}
	for d: Dictionary in diagnostics:
		out[d.severity] = int(out.get(d.severity, 0)) + 1
	return out


func short_label() -> String:
	var parts: Array[String] = []
	if not project_type.is_empty():
		parts.append(project_type)
	var langs: Array[String] = []
	if counts.get("gd", 0) > 0:
		langs.append("GDScript")
	if counts.get("cs", 0) > 0:
		langs.append("C#")
	if not langs.is_empty():
		parts.append(" + ".join(langs))
	return " · ".join(parts) if not parts.is_empty() else "Empty project"


## Compact Markdown summary used as the AI's system context.
func summary_markdown() -> String:
	var cfg := ConfigFile.new()
	cfg.load("res://project.godot")
	var v := Engine.get_version_info()
	var lines: Array[String] = []
	lines.append("## Project")
	lines.append("- Name: %s" % ProjectSettings.get_setting("application/config/name", "(unnamed)"))
	lines.append("- Godot: %s.%s.%s (%s)" % [v.major, v.minor, v.patch, v.status])
	lines.append("- Renderer: %s" % ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus"))
	lines.append("- Detected type: %s (%s)" % [project_type, ", ".join(signals_found.slice(0, 6))])
	lines.append("- Main scene: %s" % ProjectSettings.get_setting("application/run/main_scene", "(none)"))
	var vw: Variant = ProjectSettings.get_setting("display/window/size/viewport_width", 1152)
	var vh: Variant = ProjectSettings.get_setting("display/window/size/viewport_height", 648)
	lines.append("- Viewport: %sx%s, stretch mode: %s" % [vw, vh, ProjectSettings.get_setting("display/window/stretch/mode", "disabled")])
	var stats: Array[String] = []
	for ext: String in ["gd", "cs", "tscn", "tres", "gdshader", "png", "svg", "wav", "ogg"]:
		if counts.get(ext, 0) > 0:
			stats.append("%d .%s" % [counts[ext], ext])
	lines.append("- Files: %s" % ", ".join(stats))

	if cfg.has_section("autoload"):
		lines.append("\n## Autoloads")
		for k: String in cfg.get_section_keys("autoload"):
			lines.append("- %s = %s" % [k, str(cfg.get_value("autoload", k)).trim_prefix("*")])

	if cfg.has_section("input"):
		var actions := cfg.get_section_keys("input")
		lines.append("\n## Input actions\n%s" % ", ".join(actions))

	if cfg.has_section("editor_plugins"):
		lines.append("\n## Enabled plugins\n%s" % str(cfg.get_value("editor_plugins", "enabled", [])))

	var top_types := _top(node_types, 15)
	if not top_types.is_empty():
		lines.append("\n## Most used node types\n%s" % ", ".join(top_types))

	lines.append("\n## Folder tree (depth 2)")
	lines.append(_tree_text(2, 70))

	if not scripts.is_empty():
		lines.append("\n## Scripts (path: extends [class_name], lines)")
		var shown := 0
		for s: Dictionary in scripts:
			if shown >= 60:
				lines.append("- ... and %d more" % (scripts.size() - shown))
				break
			var cn := (" [%s]" % s.class_name) if not str(s.class_name).is_empty() else ""
			lines.append("- %s: %s%s, %d" % [s.path, s.extends, cn, s.lines])
			shown += 1

	if not diagnostics.is_empty():
		lines.append("\n## Known problems (static scan)")
		var shown_d := 0
		for d: Dictionary in diagnostics:
			if shown_d >= 25:
				lines.append("- ... and %d more" % (diagnostics.size() - shown_d))
				break
			lines.append("- [%s] %s%s: %s" % [d.severity, d.path, (":%d" % d.line) if int(d.line) > 0 else "", d.message])
			shown_d += 1
	return "\n".join(lines)


func diagnostics_markdown() -> String:
	if diagnostics.is_empty():
		return "No problems found by the static scan."
	var out: Array[String] = []
	for d: Dictionary in diagnostics:
		out.append("- [%s] %s%s: %s" % [d.severity, d.path, (":%d" % d.line) if int(d.line) > 0 else "", d.message])
	return "\n".join(out)


# --- Walking ---------------------------------------------------------------

func _walk(dir_path: String) -> void:
	if files.size() >= MAX_FILES:
		return
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.include_hidden = false
	dir.list_dir_begin()
	var name := dir.get_next()
	while not name.is_empty():
		var full := dir_path.path_join(name)
		if dir.current_is_dir():
			if not SKIP_DIRS.has(name) and not FileAccess.file_exists(full.path_join(".gdignore")):
				_walk(full)
		else:
			var ext := name.get_extension().to_lower()
			if ext != "import" and ext != "uid":
				files.append(full)
				counts[ext] = int(counts.get(ext, 0)) + 1
		name = dir.get_next()
	dir.list_dir_end()


func _tree_text(max_depth: int, max_entries: int) -> String:
	var dirs := {}
	for f: String in files:
		var rel := f.trim_prefix("res://")
		var parts := rel.split("/")
		if parts.size() == 1:
			dirs["(root files)"] = int(dirs.get("(root files)", 0)) + 1
			continue
		var key := "/".join(parts.slice(0, mini(max_depth, parts.size() - 1))) + "/"
		dirs[key] = int(dirs.get(key, 0)) + 1
	var keys := dirs.keys()
	keys.sort()
	var out: Array[String] = []
	for k: String in keys:
		if out.size() >= max_entries:
			out.append("- ...")
			break
		out.append("- %s (%d files)" % [k, dirs[k]])
	return "\n".join(out)


# --- Scenes ----------------------------------------------------------------

func _read_scenes() -> void:
	var ext_re := RegEx.create_from_string("\\[ext_resource[^\\]]*?path=\"([^\"]+)\"")
	var uid_re := RegEx.create_from_string("uid=\"(uid://[^\"]+)\"")
	var node_re := RegEx.create_from_string("^\\[node name=\"([^\"]+)\" type=\"([^\"]+)\"")
	var conn_re := RegEx.create_from_string("^\\[connection signal=\"([^\"]+)\" from=\"([^\"]*)\" to=\"\\.\" method=\"([^\"]+)\"")
	var root_script_re := RegEx.create_from_string("^script = ExtResource\\(\"([^\"]+)\"\\)")
	var ext_id_re := RegEx.create_from_string("\\[ext_resource[^\\]]*?path=\"([^\"]+)\"[^\\]]*?id=\"([^\"]+)\"")
	for f: String in files:
		var ext := f.get_extension()
		if ext != "tscn" and ext != "tres":
			continue
		var text := FileAccess.get_file_as_string(f)
		if text.is_empty():
			continue
		var line_no := 0
		var ext_ids := {}
		var root_script := ""
		var in_root := false
		var seen_first_node := false
		for line: String in text.split("\n"):
			line_no += 1
			if line.begins_with("[ext_resource"):
				var m := ext_re.search(line)
				if m:
					var p := m.get_string(1)
					var mi := ext_id_re.search(line)
					if mi:
						ext_ids[mi.get_string(2)] = p
					if not ResourceLoader.exists(p) and not FileAccess.file_exists(p):
						var um := uid_re.search(line)
						var uid_ok := false
						if um:
							var id := ResourceUID.text_to_id(um.get_string(1))
							uid_ok = id != ResourceUID.INVALID_ID and ResourceUID.has_id(id) and FileAccess.file_exists(ResourceUID.get_id_path(id))
						if uid_ok:
							_add("warning", f, line_no, "Dependency path '%s' is stale (UID still resolves). Re-save the scene to fix the path." % p, "stale_path")
						else:
							_add("error", f, line_no, "Missing dependency '%s'." % p, "missing_dep")
			elif line.begins_with("[node "):
				var nm := node_re.search(line)
				if nm:
					var t := nm.get_string(2)
					node_types[t] = int(node_types.get(t, 0)) + 1
					if GODOT3_TYPES.has(t):
						_add("error", f, line_no, "Node type '%s' is from Godot 3 and does not exist in Godot 4." % t, "godot3_type")
					elif t == "TileMap":
						_add("info", f, line_no, "TileMap is deprecated since Godot 4.3; consider converting to TileMapLayer nodes.", "deprecated_tilemap")
				in_root = not seen_first_node
				seen_first_node = true
			elif in_root and line.begins_with("script = ExtResource"):
				var rm := root_script_re.search(line)
				if rm:
					root_script = str(ext_ids.get(rm.get_string(1), ""))
			elif line.begins_with("[connection"):
				var cm := conn_re.search(line)
				if cm and not root_script.is_empty() and root_script.ends_with(".gd") and FileAccess.file_exists(root_script):
					var src := FileAccess.get_file_as_string(root_script)
					var method := cm.get_string(3)
					if src.find("func " + method) == -1:
						_add("error", f, line_no, "Signal '%s' is connected to '%s()', which does not exist in %s." % [cm.get_string(1), method, root_script], "missing_method")
			elif line.begins_with("["):
				in_root = false


# --- Scripts ---------------------------------------------------------------

func _read_scripts() -> void:
	var extends_re := RegEx.create_from_string("(?m)^extends\\s+([A-Za-z0-9_\".:/]+)")
	var class_re := RegEx.create_from_string("(?m)^class_name\\s+([A-Za-z0-9_]+)")
	for f: String in files:
		if f.get_extension() != "gd":
			continue
		if f.begins_with("res://addons/"):
			continue
		var text := FileAccess.get_file_as_string(f)
		if _script_texts.size() < 400:
			_script_texts[f] = text
		var em := extends_re.search(text)
		var cm := class_re.search(text)
		scripts.append({
			"path": f,
			"extends": em.get_string(1) if em else "RefCounted",
			"class_name": cm.get_string(1) if cm else "",
			"lines": text.count("\n") + 1,
		})


func _infer_type() -> void:
	var s2 := 0
	var s3 := 0
	var sui := 0
	for t: String in node_types:
		var n := int(node_types[t])
		if TYPES_2D.has(t) or t.ends_with("2D"):
			s2 += n
		elif TYPES_3D.has(t) or t.ends_with("3D"):
			s3 += n
		elif TYPES_UI.has(t):
			sui += n
	for s: Dictionary in scripts:
		var e := str(s.extends)
		if e.ends_with("2D"):
			s2 += 2
		elif e.ends_with("3D"):
			s3 += 2
	var all_text := "\n".join(_script_texts.values())
	if s2 == 0 and s3 == 0 and sui == 0:
		dimension = "unknown"
	elif s3 > s2 * 1.5:
		dimension = "3D"
	elif s2 >= s3:
		dimension = "2D"
	else:
		dimension = "2D/3D"
	if sui > (s2 + s3) * 2 and sui > 10:
		dimension = "UI"

	var has := func(t: String) -> bool: return node_types.has(t)
	var gravity := all_text.contains("gravity") or all_text.contains("get_gravity()")
	var jump := all_text.contains("jump")
	var floor_check := all_text.contains("is_on_floor()")
	var get_vector := all_text.contains("Input.get_vector")
	var mouse_look := all_text.contains("InputEventMouseMotion") and dimension == "3D"

	if dimension == "unknown":
		project_type = "Empty or non-scene project"
	elif dimension == "UI":
		project_type = "UI / application"
		signals_found.append("mostly Control nodes")
	elif dimension == "2D" or dimension == "2D/3D":
		if (has.call("CharacterBody2D") and (gravity or floor_check) and jump):
			project_type = "2D platformer"
			signals_found.append("CharacterBody2D + gravity/jump")
		elif get_vector and not gravity:
			project_type = "2D top-down"
			signals_found.append("Input.get_vector movement without gravity")
		elif has.call("RigidBody2D") and not has.call("CharacterBody2D"):
			project_type = "2D physics game"
			signals_found.append("RigidBody2D based")
		else:
			project_type = "2D game"
		if has.call("TileMapLayer") or has.call("TileMap"):
			signals_found.append("tile maps")
	else:
		if mouse_look:
			project_type = "3D first/third-person"
			signals_found.append("mouse look in 3D")
		elif has.call("VehicleBody3D"):
			project_type = "3D racing"
			signals_found.append("VehicleBody3D")
		elif has.call("GridMap"):
			project_type = "3D grid-based"
			signals_found.append("GridMap")
		else:
			project_type = "3D game"
	if all_text.contains("NavigationAgent"):
		signals_found.append("navigation AI")
	if all_text.contains("multiplayer") or all_text.contains("MultiplayerSpawner") or node_types.has("MultiplayerSynchronizer"):
		signals_found.append("multiplayer")
	if node_types.has("AnimationTree"):
		signals_found.append("AnimationTree")
	if counts.get("cs", 0) > 0:
		signals_found.append("C# scripts")
	signals_found.append("2D:%d 3D:%d UI:%d nodes" % [s2, s3, sui])


# --- Checks ----------------------------------------------------------------

func _check_project_settings() -> void:
	var main := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	if main.is_empty():
		_add("warning", "res://project.godot", 0, "No main scene is set (Project Settings > Application > Run).", "no_main_scene")
	elif not ResourceLoader.exists(main):
		_add("error", "res://project.godot", 0, "Main scene '%s' does not exist." % main, "missing_main_scene")

	var cfg := ConfigFile.new()
	if cfg.load("res://project.godot") != OK:
		return
	if cfg.has_section("autoload"):
		for k: String in cfg.get_section_keys("autoload"):
			var p := str(cfg.get_value("autoload", k)).trim_prefix("*")
			if p.begins_with("uid://"):
				var id := ResourceUID.text_to_id(p)
				if id == ResourceUID.INVALID_ID or not ResourceUID.has_id(id):
					_add("error", "res://project.godot", 0, "Autoload '%s' points to an unknown UID %s." % [k, p], "missing_autoload")
			elif not ResourceLoader.exists(p) and not FileAccess.file_exists(p):
				_add("error", "res://project.godot", 0, "Autoload '%s' points to missing file '%s'." % [k, p], "missing_autoload")
	if not FileAccess.file_exists("res://.gitignore") and DirAccess.dir_exists_absolute("res://.git"):
		_add("info", "res://", 0, "Git repository without .gitignore: the .godot/ folder should not be committed.", "no_gitignore")


func _check_scripts() -> void:
	var defined_actions := {}
	var cfg := ConfigFile.new()
	if cfg.load("res://project.godot") == OK and cfg.has_section("input"):
		for a: String in cfg.get_section_keys("input"):
			defined_actions[a] = true
	var action_re := RegEx.create_from_string("(?:is_action_pressed|is_action_just_pressed|is_action_just_released|is_action_released|get_action_strength|get_axis|get_vector|is_action)\\(([^)]*)\\)")
	var str_re := RegEx.create_from_string("[\"']([A-Za-z0-9_\\-.]+)[\"']")
	# [pattern, match at line start?, severity, message]
	var godot3 := [
		["yield(", false, "error", "'yield' was replaced by 'await' in Godot 4."],
		["export var", true, "error", "'export var' is Godot 3 syntax; use '@export var'."],
		["export(", true, "error", "'export(...)' is Godot 3 syntax; use '@export'."],
		["onready var", true, "error", "'onready var' is Godot 3 syntax; use '@onready var'."],
		["KinematicBody2D", false, "error", "KinematicBody2D was renamed to CharacterBody2D in Godot 4."],
		[" setget ", false, "error", "'setget' is Godot 3 syntax; use property get/set blocks."],
		["move_and_slide(velocity", false, "error", "Godot 4 'move_and_slide()' takes no arguments; set 'velocity' first."],
		[".connect(\"", false, "warning", "String-based connect is Godot 3 style; prefer 'signal.connect(callable)'."],
	]
	for path: String in _script_texts:
		var text: String = _script_texts[path]
		var lines := text.split("\n")
		var todo := 0
		var prints := 0
		for i in lines.size():
			var line := lines[i]
			var stripped := line.strip_edges()
			if stripped.begins_with("#"):
				if stripped.contains("TODO") or stripped.contains("FIXME"):
					todo += 1
				continue
			for rule: Array in godot3:
				var hit: bool = stripped.begins_with(rule[0]) if rule[1] else stripped.contains(rule[0])
				if hit:
					_add(rule[2], path, i + 1, rule[3], "godot3_syntax")
			if stripped.begins_with("print(") or stripped.begins_with("prints(") or stripped.begins_with("print_debug("):
				prints += 1
			for m: RegExMatch in action_re.search_all(line):
				for sm: RegExMatch in str_re.search_all(m.get_string(1)):
					var action := sm.get_string(1)
					if not action.begins_with("ui_") and not defined_actions.has(action):
						_add("error", path, i + 1, "Input action '%s' is used but not defined in the Input Map." % action, "missing_action")
		if lines.size() > 800:
			_add("info", path, 0, "Large script (%d lines). Consider splitting responsibilities into components." % lines.size(), "large_script")
		if prints > 15:
			_add("info", path, 0, "%d print() calls; consider removing debug output or using a logger." % prints, "many_prints")
		if todo > 0:
			_add("info", path, 0, "%d TODO/FIXME comment(s)." % todo, "todo")


## Compiles each script in memory (without touching the file) to find parse errors.
## Errors are also printed to the Output panel by the engine.
func _check_script_compilation() -> void:
	var class_re := RegEx.create_from_string("(?m)^class_name\\s+[A-Za-z0-9_]+.*$")
	var rel_re := RegEx.create_from_string("(pre)?load\\(\"(\\.{1,2}/[^\"]+)\"\\)")
	var checked := 0
	for path: String in _script_texts:
		if checked >= 300:
			break
		checked += 1
		var src: String = _script_texts[path]
		src = class_re.sub(src, "", true)
		for m: RegExMatch in rel_re.search_all(src):
			var abs_path := path.get_base_dir().path_join(m.get_string(2)).simplify_path()
			src = src.replace(m.get_string(0), "%sload(\"%s\")" % [m.get_string(1), abs_path])
		var s := GDScript.new()
		s.source_code = src
		var err := s.reload()
		if err != OK:
			_add("error", path, 0, "Script fails to compile (%s). Open it to see the exact error." % error_string(err), "parse_error")


# --- Helpers ---------------------------------------------------------------

func _add(severity: String, path: String, line: int, message: String, code: String) -> void:
	if diagnostics.size() >= 500:
		return
	diagnostics.append({"severity": severity, "path": path, "line": line, "message": message, "code": code})


static func _sev_rank(s: String) -> int:
	match s:
		"error": return 0
		"warning": return 1
	return 2


static func _top(d: Dictionary, n: int) -> Array[String]:
	var keys := d.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(d[a]) > int(d[b]))
	var out: Array[String] = []
	for k: Variant in keys.slice(0, n):
		out.append("%s×%d" % [k, d[k]])
	return out
