@tool
extends RefCounted
## Tools the AI can call when using an API provider, plus the approval policy
## that decides which calls need the user's OK.
##
## Every write is backed up under res://.godot/ia_dash/backups first, so the chat
## can offer an Undo button for each applied change.

const Scanner := preload("res://addons/ia_dash/core/project_scanner.gd")
const Settings := preload("res://addons/ia_dash/core/settings.gd")
const Knowledge := preload("res://addons/ia_dash/core/knowledge.gd")
const Capture := preload("res://addons/ia_dash/core/capture.gd")

const BACKUP_ROOT := "res://.godot/ia_dash/backups"
const MAX_READ_LINES := 1500
const MAX_RESULT_CHARS := 60000

const READ_ONLY := ["get_project_overview", "list_files", "read_file", "search_files", "get_scene_tree", "get_editor_state", "run_diagnostics", "get_class_docs", "get_guide", "open_in_editor", "get_game_output", "stop_game", "capture_view", "show_image"]

## Godot API calls that make a change risky enough to stop and ask in Auto mode.
const RISKY_CODE := ["OS.execute", "OS.create_process", "OS.execute_with_pipe", "OS.shell_open", "OS.kill", "remove_absolute", "DirAccess.remove", ".remove(", "OS.move_to_trash", "HTTPRequest", "HTTPClient", "StreamPeerTCP", "FileAccess.open(\"user://", "ProjectSettings.save"]

var scanner: Scanner
var _backup_seq := 0


func _init(p_scanner: Scanner) -> void:
	scanner = p_scanner


# --- Definitions -------------------------------------------------------------

## Neutral tool list: {name, description, schema}. Providers convert it.
func definitions() -> Array[Dictionary]:
	var d: Array[Dictionary] = []
	d.append(_def("get_project_overview", "Summary of the Godot project: settings, detected game type, autoloads, input actions, folder tree, scripts and known problems.", {}, []))
	d.append(_def("list_files", "List project files under a res:// folder.", {
		"path": {"type": "string", "description": "Folder, e.g. res:// or res://scenes"},
		"pattern": {"type": "string", "description": "Optional glob on the file name, e.g. *.gd"},
		"recursive": {"type": "boolean", "description": "Include subfolders (default true)"},
	}, []))
	d.append(_def("read_file", "Read a text file from the project. Returns numbered lines. Use start_line/end_line for large files.", {
		"path": {"type": "string", "description": "res:// path"},
		"start_line": {"type": "integer", "description": "First line, 1-based (optional)"},
		"end_line": {"type": "integer", "description": "Last line, inclusive (optional)"},
	}, ["path"]))
	d.append(_def("search_files", "Search text in project files. Returns path:line: text matches.", {
		"query": {"type": "string", "description": "Text or regular expression"},
		"regex": {"type": "boolean", "description": "Treat query as a regular expression"},
		"glob": {"type": "string", "description": "File name filter, e.g. *.gd or *.tscn (default: all text files)"},
	}, ["query"]))
	d.append(_def("get_scene_tree", "Node tree of a scene. Without a path, returns the scene currently open in the editor, including scripts and key properties.", {
		"path": {"type": "string", "description": "Optional res:// path of a .tscn file"},
	}, []))
	d.append(_def("get_editor_state", "What the user has open: current scene, open scenes, current script and cursor line, selected nodes and files.", {}, []))
	d.append(_def("run_diagnostics", "Run the project's static checks (missing files, broken connections, undefined input actions, Godot 3 syntax, scripts that fail to compile).", {}, []))
	d.append(_def("get_class_docs", "Godot engine API for a class in the user's Godot version: parent class, properties, methods and signals. Use it before writing code you are not sure about.", {
		"class_name": {"type": "string", "description": "Engine class, e.g. CharacterBody2D"},
		"filter": {"type": "string", "description": "Optional substring to filter members"},
	}, ["class_name"]))
	d.append(_def("get_guide", "Read a built-in best-practice guide (Godot architecture, GDScript style, OOP and patterns, game structure, genre recipes, UI, performance, Godot 3 to 4) or the project's own conventions. Call without a name to list guides. Consult the relevant guide before designing a feature or refactoring.", {
		"name": {"type": "string", "description": "Guide id, e.g. oop_and_patterns. Omit to list all guides."},
	}, []))
	d.append(_def("open_in_editor", "Open a script (optionally at a line), a scene, or select a file in the FileSystem dock.", {
		"path": {"type": "string"},
		"line": {"type": "integer"},
	}, ["path"]))
	d.append(_def("write_file", "Create a file or replace its whole content. Prefer edit_file for small changes to existing files. GDScript must target Godot 4.", {
		"path": {"type": "string", "description": "res:// path"},
		"content": {"type": "string", "description": "Full file content"},
	}, ["path", "content"]))
	d.append(_def("edit_file", "Replace an exact piece of text in a file. old_text must match exactly once (including indentation with tabs) unless replace_all is true.", {
		"path": {"type": "string"},
		"old_text": {"type": "string"},
		"new_text": {"type": "string"},
		"replace_all": {"type": "boolean"},
	}, ["path", "old_text", "new_text"]))
	d.append(_def("delete_file", "Delete a file from the project (moved to a backup so it can be undone).", {
		"path": {"type": "string"},
	}, ["path"]))
	d.append(_def("add_node", "Add a node to the scene open in the editor (undoable with Ctrl+Z).", {
		"parent_path": {"type": "string", "description": "Path relative to the scene root, '.' for the root"},
		"type": {"type": "string", "description": "Node class, e.g. Sprite2D"},
		"name": {"type": "string"},
		"properties": {"type": "object", "description": "Optional property -> value. Values use Godot literal syntax as strings, e.g. \"Vector2(10, 20)\"."},
	}, ["parent_path", "type", "name"]))
	d.append(_def("set_node_property", "Set a property on a node of the scene open in the editor (undoable). Value uses Godot literal syntax, e.g. \"Vector2(1, 2)\", \"Color(1, 0, 0)\", \"true\", \"\\\"text\\\"\", or a res:// path for resources.", {
		"node_path": {"type": "string", "description": "Path relative to the scene root, '.' for the root"},
		"property": {"type": "string"},
		"value": {"type": "string"},
	}, ["node_path", "property", "value"]))
	d.append(_def("remove_node", "Remove a node (and its children) from the scene open in the editor (undoable).", {
		"node_path": {"type": "string", "description": "Path relative to the scene root"},
	}, ["node_path"]))
	d.append(_def("instance_scene", "Add an instance of a .tscn scene under a node of the scene open in the editor (undoable).", {
		"scene_path": {"type": "string", "description": "res:// path of the scene to instance"},
		"parent_path": {"type": "string", "description": "Path relative to the scene root, '.' for the root"},
		"name": {"type": "string", "description": "Optional node name"},
	}, ["scene_path", "parent_path"]))
	d.append(_def("connect_signal", "Connect a signal between two nodes of the scene open in the editor; the connection is saved with the scene (undoable).", {
		"source_path": {"type": "string", "description": "Node that emits the signal, relative to the scene root"},
		"signal": {"type": "string", "description": "Signal name, e.g. body_entered"},
		"target_path": {"type": "string", "description": "Node whose script has the method"},
		"method": {"type": "string", "description": "Method name on the target, e.g. _on_coin_body_entered"},
	}, ["source_path", "signal", "target_path", "method"]))
	d.append(_def("create_scene", "Create a new .tscn scene with one root node and open it in the editor.", {
		"path": {"type": "string", "description": "res:// path ending in .tscn"},
		"root_type": {"type": "string", "description": "Root node class, e.g. Node2D, CharacterBody2D, Control"},
		"root_name": {"type": "string", "description": "Optional root node name (default: from the file name)"},
	}, ["path", "root_type"]))
	d.append(_def("save_scene", "Save the scene open in the editor.", {}, []))
	d.append(_def("run_game", "Run the game from the editor. Then call get_game_output to read prints and errors.", {
		"scene": {"type": "string", "description": "'main' (default), 'current' for the open scene, or a res:// .tscn path"},
	}, []))
	d.append(_def("stop_game", "Stop the game started from the editor.", {}, []))
	d.append(_def("add_input_action", "Add an input action to the Input Map (Project Settings), or add keys/buttons to an existing one. Saved to project.godot; undoable from the dock.", {
		"action": {"type": "string", "description": "Action name, e.g. move_left"},
		"keys": {"type": "array", "items": {"type": "string"}, "description": "Keyboard keys by name, e.g. [\"A\", \"Left\"], [\"Space\"], [\"Escape\"]"},
		"joy_buttons": {"type": "array", "items": {"type": "integer"}, "description": "Optional gamepad buttons (JoyButton ids, e.g. 0 = A/Cross)"},
		"joy_axes": {"type": "array", "items": {"type": "string"}, "description": "Optional gamepad axis directions, e.g. [\"0-\"] for left stick left, [\"0+\"] for right"},
		"mouse_buttons": {"type": "array", "items": {"type": "integer"}, "description": "Optional mouse buttons (1 = left, 2 = right)"},
	}, ["action"]))
	d.append(_def("capture_view", "Take a picture and show it to the user in the chat (you also see it when your provider accepts images). Use it when the user asks to see a scene, a model, a texture or the editor view, or to check a visual result yourself. Renders never run game code.", {
		"target": {"type": "string", "description": "'editor' (default): the 2D/3D editor viewport as the user sees it. 'current': the open scene rendered on its own. Or a res:// path of a scene (.tscn), 3D model (.glb, .gltf, .fbx, .obj, .blend), mesh or texture."},
		"view": {"type": "string", "enum": ["auto", "2d", "3d"], "description": "For target 'editor': which viewport (default auto)."},
		"angle": {"type": "string", "enum": ["three_quarter", "front", "back", "side", "top"], "description": "For 3D renders without a scene camera (and for models): camera angle. Default three_quarter."},
		"camera": {"type": "string", "enum": ["scene", "auto"], "description": "'scene' (default) uses the scene's own camera when it has one; 'auto' frames everything."},
		"width": {"type": "integer", "description": "Max width in pixels (default 960)."},
		"height": {"type": "integer", "description": "Max height in pixels (default 540)."},
	}, []))
	d.append(_def("show_image", "Show an image file to the user in the chat: one you generated or edited, a screenshot, a sprite sheet, any picture on disk. Use it whenever you made or found an image the user should see, instead of only giving its path.", {
		"path": {"type": "string", "description": "The image file: res://, user:// or an absolute path (png, jpg, webp, svg, bmp, tga)."},
		"caption": {"type": "string", "description": "Optional short caption shown under the picture."},
	}, ["path"]))
	d.append(_def("get_game_output", "Whether the game is running, plus the last lines it printed (prints, warnings, errors) from its log.", {
		"lines": {"type": "integer", "description": "How many lines from the end (default 80)"},
	}, []))
	return d


func _def(name: String, description: String, props: Dictionary, required: Array) -> Dictionary:
	return {
		"name": name,
		"description": description,
		"schema": {"type": "object", "properties": props, "required": required},
	}


static func is_read_only(name: String) -> bool:
	return READ_ONLY.has(name)


# --- Approval policy ---------------------------------------------------------

## Returns {ask: bool, reasons: Array[String]}.
func approval_for(name: String, args: Dictionary, mode: String) -> Dictionary:
	if is_read_only(name):
		return {"ask": false, "reasons": []}
	if mode == Settings.APPROVAL_FULL:
		return {"ask": false, "reasons": []}
	if Settings.always_allowed().has(name):
		return {"ask": false, "reasons": ["always allowed for this project"]}
	var reasons := risk_reasons(name, args)
	if mode == Settings.APPROVAL_AUTO:
		return {"ask": not reasons.is_empty(), "reasons": reasons}
	return {"ask": true, "reasons": reasons}


## Why a change is risky. Empty means routine.
func risk_reasons(name: String, args: Dictionary) -> Array[String]:
	var r: Array[String] = []
	var path := _norm(str(args.get("path", "")))
	if name == "delete_file":
		r.append("deletes a file")
	if not path.is_empty():
		var file := path.get_file()
		if file in ["project.godot", "export_presets.cfg", "override.cfg", "default_bus_layout.tres"]:
			r.append("changes project configuration (%s)" % file)
		if path.begins_with("res://addons/"):
			r.append("changes an addon")
		if path.get_extension() in ["tscn", "tres", "scn", "res"]:
			r.append("edits a scene/resource file as text")
		if path.get_extension() in ["import", "uid", "gdextension", "dll", "so", "dylib", "exe"]:
			r.append("touches a binary/import file")
	if name == "write_file" and FileAccess.file_exists(path):
		var old := FileAccess.get_file_as_string(path)
		var old_lines := old.count("\n") + 1
		var new_lines := str(args.get("content", "")).count("\n") + 1
		if old_lines > 300:
			r.append("rewrites a large file (%d lines)" % old_lines)
		if old_lines > 20 and new_lines < old_lines / 2:
			r.append("removes most of the file (%d -> %d lines)" % [old_lines, new_lines])
	if name == "edit_file" and str(args.get("old_text", "")).count("\n") > 60:
		r.append("replaces a large block")
	if name == "edit_file" and bool(args.get("replace_all", false)):
		r.append("replaces every occurrence")
	var code := str(args.get("content", "")) + str(args.get("new_text", ""))
	for k: String in RISKY_CODE:
		if code.contains(k):
			r.append("adds code that uses %s" % k)
			break
	if name == "set_node_property" and str(args.get("property", "")) == "script":
		r.append("changes a node's script")
	return r


## Data for the approval card: {title, path, diff, note}.
func preview(name: String, args: Dictionary) -> Dictionary:
	var path := _norm(str(args.get("path", "")))
	match name:
		"write_file":
			var exists := FileAccess.file_exists(path)
			var old := FileAccess.get_file_as_string(path) if exists else ""
			return {"title": ("Overwrite %s" if exists else "Create %s") % path, "path": path, "diff": unified_diff(old, str(args.get("content", "")))}
		"edit_file":
			var old2 := FileAccess.get_file_as_string(path)
			var after := _apply_edit(old2, args)
			return {"title": "Edit %s" % path, "path": path, "diff": unified_diff(old2, after.text if after.ok else old2), "note": "" if after.ok else after.error}
		"delete_file":
			return {"title": "Delete %s" % path, "path": path, "diff": ""}
		"add_node":
			return {"title": "Add %s '%s' under %s" % [args.get("type", "?"), args.get("name", "?"), args.get("parent_path", ".")], "path": "", "diff": JSON.stringify(args.get("properties", {}), "  ") if args.has("properties") else ""}
		"set_node_property":
			return {"title": "Set %s.%s = %s" % [args.get("node_path", "."), args.get("property", "?"), args.get("value", "")], "path": "", "diff": ""}
		"remove_node":
			return {"title": "Remove node %s" % args.get("node_path", "?"), "path": "", "diff": ""}
		"instance_scene":
			return {"title": "Add %s under %s" % [args.get("scene_path", "?"), args.get("parent_path", ".")], "path": "", "diff": ""}
		"connect_signal":
			return {"title": "Connect %s.%s -> %s.%s()" % [args.get("source_path", "?"), args.get("signal", "?"), args.get("target_path", "?"), args.get("method", "?")], "path": "", "diff": ""}
		"create_scene":
			return {"title": "Create scene %s (%s)" % [path, args.get("root_type", "?")], "path": path, "diff": ""}
		"save_scene":
			var root := EditorInterface.get_edited_scene_root()
			return {"title": "Save %s" % (root.scene_file_path if root else "the open scene"), "path": "", "diff": ""}
		"run_game":
			return {"title": "Run the game (%s)" % str(args.get("scene", "main")), "path": "", "diff": ""}
		"add_input_action":
			var inputs: Array[String] = []
			for k: Variant in args.get("keys", []):
				inputs.append(str(k))
			for b: Variant in args.get("joy_buttons", []):
				inputs.append("Pad button %d" % int(b))
			for a: Variant in args.get("joy_axes", []):
				inputs.append("Pad axis %s" % str(a))
			for m: Variant in args.get("mouse_buttons", []):
				inputs.append("Mouse %d" % int(m))
			var verb := "Add keys to" if ProjectSettings.has_setting("input/" + str(args.get("action", ""))) else "Add input action"
			return {"title": "%s %s" % [verb, args.get("action", "?")], "path": "", "diff": "\n".join(inputs.map(func(x: String) -> String: return "+ " + x))}
	return {"title": name, "path": path, "diff": JSON.stringify(args, "  ")}


# --- Execution ---------------------------------------------------------------

## Returns {ok, content, change?}. "change" is passed to undo().
func execute(name: String, args: Dictionary) -> Dictionary:
	match name:
		"get_project_overview":
			if scanner.files.is_empty():
				scanner.scan()
			return _ok(scanner.summary_markdown())
		"list_files":
			return _list_files(args)
		"read_file":
			return _read_file(args)
		"search_files":
			return _search(args)
		"get_scene_tree":
			return _scene_tree(args)
		"get_editor_state":
			return _editor_state()
		"run_diagnostics":
			scanner.scan(true)
			return _ok(scanner.diagnostics_markdown())
		"get_class_docs":
			return _class_docs(args)
		"get_guide":
			return _guide(args)
		"open_in_editor":
			return _open(args)
		"write_file":
			return _write(args)
		"edit_file":
			return _edit(args)
		"delete_file":
			return _delete(args)
		"add_node":
			return _add_node(args)
		"set_node_property":
			return _set_prop(args)
		"remove_node":
			return _remove_node(args)
		"instance_scene":
			return _instance_scene(args)
		"connect_signal":
			return _connect_signal(args)
		"create_scene":
			return _create_scene(args)
		"save_scene":
			return _save_scene()
		"run_game":
			return _run_game(args)
		"stop_game":
			return _stop_game()
		"get_game_output":
			return _game_output(args)
		"add_input_action":
			return _add_input_action(args)
		"capture_view":
			return _err("capture_view runs asynchronously; call it through the session.")
		"show_image":
			return Capture.show_image(args)
	return _err("Unknown tool '%s'." % name)


func undo(change: Dictionary) -> String:
	if change.is_empty():
		return "Nothing to undo."
	var path: String = change.get("path", "")
	if change.get("kind", "") == "input":
		var key := "input/" + str(change.action)
		if change.get("before") == null:
			ProjectSettings.clear(key)
		else:
			ProjectSettings.set_setting(key, change.before)
		ProjectSettings.save()
		InputMap.load_from_project_settings()
		return "Restored input action %s." % change.action
	if change.get("kind", "") == "editor":
		EditorInterface.get_editor_undo_redo().get_history_undo_redo(EditorInterface.get_editor_undo_redo().get_object_history_id(EditorInterface.get_edited_scene_root())).undo()
		return "Undid the last scene change (use Ctrl+Z for more)."
	if change.get("created", false):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else:
		var backup: String = change.get("backup", "")
		if backup.is_empty() or not FileAccess.file_exists(backup):
			return "Backup not found for %s." % path
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		DirAccess.copy_absolute(ProjectSettings.globalize_path(backup), ProjectSettings.globalize_path(path))
	_refresh(path)
	return "Restored %s." % path


# --- Read tools --------------------------------------------------------------

func _list_files(args: Dictionary) -> Dictionary:
	if scanner.files.is_empty():
		scanner.scan()
	var base := _norm(str(args.get("path", "res://")))
	if base.is_empty():
		base = "res://"
	if not base.ends_with("/"):
		base += "/"
	var pattern := str(args.get("pattern", ""))
	var recursive := bool(args.get("recursive", true))
	var out: Array[String] = []
	var dirs := {}
	for f: String in scanner.files:
		if not f.begins_with(base) and base != "res:///":
			continue
		var rel := f.trim_prefix(base)
		if not recursive and rel.contains("/"):
			dirs[rel.get_slice("/", 0) + "/"] = true
			continue
		if not pattern.is_empty() and not f.get_file().matchn(pattern):
			continue
		out.append(f)
		if out.size() >= 400:
			out.append("... (truncated)")
			break
	var keys := dirs.keys()
	keys.sort()
	for k: String in keys:
		out.push_front(base + k)
	return _ok("\n".join(out) if not out.is_empty() else "No files.")


func _read_file(args: Dictionary) -> Dictionary:
	var path := _norm(str(args.get("path", "")))
	var check := _check_path(path, false)
	if not check.is_empty():
		return _err(check)
	if not FileAccess.file_exists(path):
		return _err("File not found: %s" % path)
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty() and FileAccess.get_file_as_bytes(path).size() > 0:
		return _err("%s is not a text file." % path)
	var lines := text.split("\n")
	var start := maxi(1, int(args.get("start_line", 1)))
	var end := int(args.get("end_line", 0))
	if end <= 0:
		end = mini(lines.size(), start + MAX_READ_LINES - 1)
	end = mini(end, lines.size())
	var out := PackedStringArray()
	for i in range(start - 1, end):
		out.append("%5d\t%s" % [i + 1, lines[i]])
	var header := "%s (lines %d-%d of %d)\n" % [path, start, end, lines.size()]
	return _ok(header + "\n".join(out))


func _search(args: Dictionary) -> Dictionary:
	if scanner.files.is_empty():
		scanner.scan()
	var query := str(args.get("query", ""))
	if query.is_empty():
		return _err("query is empty")
	var glob := str(args.get("glob", ""))
	var re: RegEx = null
	if bool(args.get("regex", false)):
		re = RegEx.new()
		if re.compile(query) != OK:
			return _err("Invalid regular expression.")
	var out: Array[String] = []
	for f: String in scanner.files:
		if not Scanner.TEXT_EXT.has(f.get_extension()):
			continue
		if not glob.is_empty() and not f.get_file().matchn(glob):
			continue
		var lines := FileAccess.get_file_as_string(f).split("\n")
		for i in lines.size():
			var hit := re.search(lines[i]) != null if re else lines[i].containsn(query)
			if hit:
				out.append("%s:%d: %s" % [f, i + 1, lines[i].strip_edges().left(200)])
				if out.size() >= 120:
					out.append("... (truncated)")
					return _ok("\n".join(out))
	return _ok("\n".join(out) if not out.is_empty() else "No matches.")


func _scene_tree(args: Dictionary) -> Dictionary:
	var path := _norm(str(args.get("path", "")))
	if path.is_empty():
		var root := EditorInterface.get_edited_scene_root()
		if root == null:
			return _err("No scene is open in the editor.")
		var out: Array[String] = ["Scene: %s" % root.scene_file_path]
		_dump_node(root, root, 0, out)
		return _ok("\n".join(out))
	if not FileAccess.file_exists(path):
		return _err("Scene not found: %s" % path)
	var node_re := RegEx.create_from_string("^\\[node name=\"([^\"]+)\"(?: type=\"([^\"]+)\")?(?: parent=\"([^\"]*)\")?(?:.*instance=ExtResource\\(\"([^\"]+)\"\\))?")
	var out2: Array[String] = ["Scene file: %s (name [type] parent)" % path]
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("[node "):
			var m := node_re.search(line)
			if m:
				var type := m.get_string(2) if not m.get_string(2).is_empty() else ("instance " + m.get_string(4))
				var parent := m.get_string(3)
				out2.append("- %s [%s] parent=%s" % [m.get_string(1), type, parent if not parent.is_empty() else "(root)"])
		elif line.begins_with("script = ") or line.begins_with("[connection"):
			out2.append("    " + line)
	return _ok("\n".join(out2))


func _dump_node(node: Node, root: Node, depth: int, out: Array[String]) -> void:
	if out.size() > 400:
		return
	var info := "%s%s [%s]" % ["  ".repeat(depth), node.name, node.get_class()]
	var script: Script = node.get_script()
	if script:
		info += " script=%s" % script.resource_path
	if not node.scene_file_path.is_empty() and node != root:
		info += " instance=%s" % node.scene_file_path
	if node is Node2D:
		info += " pos=%s" % (node as Node2D).position
	elif node is Node3D:
		info += " pos=%s" % (node as Node3D).position
	elif node is Control:
		info += " rect=%s" % Rect2((node as Control).position, (node as Control).size)
	out.append(info)
	if not node.scene_file_path.is_empty() and node != root:
		return
	for c in node.get_children():
		if c.owner == root or c.owner == null:
			_dump_node(c, root, depth + 1, out)


func _editor_state() -> Dictionary:
	var out: Array[String] = []
	var root := EditorInterface.get_edited_scene_root()
	out.append("Current scene: %s" % (root.scene_file_path if root else "(none)"))
	out.append("Open scenes: %s" % ", ".join(EditorInterface.get_open_scenes()))
	var se := EditorInterface.get_script_editor()
	var cur := se.get_current_script() if se else null
	if cur:
		out.append("Current script: %s" % cur.resource_path)
		var ed := se.get_current_editor()
		if ed and ed.get_base_editor() is CodeEdit:
			var ce: CodeEdit = ed.get_base_editor()
			out.append("Cursor line: %d" % (ce.get_caret_line() + 1))
			if ce.has_selection():
				out.append("Selected text:\n```\n%s\n```" % ce.get_selected_text().left(4000))
	var sel := EditorInterface.get_selection().get_selected_nodes()
	if not sel.is_empty() and root:
		var names: Array[String] = []
		for n in sel:
			names.append("%s [%s]" % [root.get_path_to(n), n.get_class()])
		out.append("Selected nodes: %s" % ", ".join(names))
	var paths := EditorInterface.get_selected_paths()
	if not paths.is_empty():
		out.append("Selected files: %s" % ", ".join(paths))
	return _ok("\n".join(out))


func _class_docs(args: Dictionary) -> Dictionary:
	var cname := str(args.get("class_name", ""))
	var filter := str(args.get("filter", "")).to_lower()
	if not ClassDB.class_exists(cname):
		return _err("Unknown engine class '%s'." % cname)
	var out: Array[String] = []
	var chain: Array[String] = []
	var p := ClassDB.get_parent_class(cname)
	while not p.is_empty():
		chain.append(p)
		p = ClassDB.get_parent_class(p)
	out.append("%s inherits %s" % [cname, " < ".join(chain)])
	out.append("\nProperties:")
	for prop: Dictionary in ClassDB.class_get_property_list(cname, true):
		if int(prop.usage) & PROPERTY_USAGE_EDITOR == 0 and int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		if filter.is_empty() or str(prop.name).to_lower().contains(filter):
			out.append("- %s: %s" % [prop.name, type_string(int(prop.type)) if int(prop.type) != TYPE_OBJECT else str(prop.class_name)])
	out.append("\nMethods:")
	for m: Dictionary in ClassDB.class_get_method_list(cname, true):
		var mname := str(m.name)
		if mname.begins_with("_") and not (int(m.flags) & METHOD_FLAG_VIRTUAL):
			continue
		if not filter.is_empty() and not mname.to_lower().contains(filter):
			continue
		var a: Array[String] = []
		for arg: Dictionary in m.args:
			a.append("%s: %s" % [arg.name, type_string(int(arg.type)) if int(arg.type) != TYPE_OBJECT else str(arg.class_name)])
		var ret: Dictionary = m.get("return", {})
		var rtype := "void"
		if ret.has("type") and int(ret.type) != TYPE_NIL:
			rtype = type_string(int(ret.type)) if int(ret.type) != TYPE_OBJECT else str(ret.class_name)
		out.append("- %s(%s) -> %s" % [mname, ", ".join(a), rtype])
	out.append("\nSignals:")
	for s: Dictionary in ClassDB.class_get_signal_list(cname, true):
		if filter.is_empty() or str(s.name).to_lower().contains(filter):
			var sa: Array[String] = []
			for arg: Dictionary in s.args:
				sa.append(str(arg.name))
			out.append("- %s(%s)" % [s.name, ", ".join(sa)])
	return _ok("\n".join(out))


func _guide(args: Dictionary) -> Dictionary:
	var name := str(args.get("name", "")).strip_edges()
	if name.is_empty():
		return _ok("Available guides (call get_guide with a name):\n" + Knowledge.index_markdown())
	var text := Knowledge.read(name)
	if text.is_empty():
		return _err("No guide named '%s'. Available:\n%s" % [name, Knowledge.index_markdown()])
	return _ok(text)


func _open(args: Dictionary) -> Dictionary:
	var path := _norm(str(args.get("path", "")))
	if not FileAccess.file_exists(path):
		return _err("File not found: %s" % path)
	open_path(path, int(args.get("line", 0)))
	return _ok("Opened %s." % path)


static func open_path(path: String, line: int = 0) -> void:
	var ext := path.get_extension()
	if ext == "tscn" or ext == "scn":
		EditorInterface.open_scene_from_path(path)
	elif ext == "gd" or ext == "gdshader" or ext == "cs":
		var res := load(path)
		if res is Script:
			EditorInterface.edit_script(res, maxi(line, 1) if line > 0 else -1)
		else:
			EditorInterface.edit_resource(res)
	else:
		EditorInterface.select_file(path)


# --- Write tools -------------------------------------------------------------

func _write(args: Dictionary) -> Dictionary:
	var path := _norm(str(args.get("path", "")))
	var check := _check_path(path, true)
	if not check.is_empty():
		return _err(check)
	var created := not FileAccess.file_exists(path)
	var change := _backup(path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return _err("Cannot write %s: %s" % [path, error_string(FileAccess.get_open_error())])
	f.store_string(str(args.get("content", "")))
	f.close()
	change["created"] = created
	_refresh(path)
	return {"ok": true, "content": ("Created %s." if created else "Wrote %s.") % path, "change": change}


func _edit(args: Dictionary) -> Dictionary:
	var path := _norm(str(args.get("path", "")))
	var check := _check_path(path, true)
	if not check.is_empty():
		return _err(check)
	if not FileAccess.file_exists(path):
		return _err("File not found: %s. Use write_file to create it." % path)
	var old := FileAccess.get_file_as_string(path)
	var result := _apply_edit(old, args)
	if not result.ok:
		return _err(result.error)
	var change := _backup(path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return _err("Cannot write %s." % path)
	f.store_string(result.text)
	f.close()
	change["created"] = false
	_refresh(path)
	return {"ok": true, "content": "Edited %s (%d replacement%s)." % [path, result.count, "" if result.count == 1 else "s"], "change": change}


func _apply_edit(old: String, args: Dictionary) -> Dictionary:
	var old_text := str(args.get("old_text", ""))
	var new_text := str(args.get("new_text", ""))
	if old_text.is_empty():
		return {"ok": false, "error": "old_text is empty."}
	var n := old.count(old_text)
	if n == 0:
		# Tolerate CRLF files.
		var crlf := old_text.replace("\n", "\r\n")
		if old.count(crlf) > 0:
			old_text = crlf
			new_text = new_text.replace("\n", "\r\n")
			n = old.count(old_text)
	if n == 0:
		return {"ok": false, "error": "old_text was not found. Read the file again and copy the exact text (indentation uses tabs)."}
	if n > 1 and not bool(args.get("replace_all", false)):
		return {"ok": false, "error": "old_text matches %d times. Include more surrounding lines or set replace_all." % n}
	return {"ok": true, "text": old.replace(old_text, new_text), "count": n}


func _delete(args: Dictionary) -> Dictionary:
	var path := _norm(str(args.get("path", "")))
	var check := _check_path(path, true)
	if not check.is_empty():
		return _err(check)
	if not FileAccess.file_exists(path):
		return _err("File not found: %s" % path)
	var change := _backup(path)
	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if err != OK:
		return _err("Could not delete %s: %s" % [path, error_string(err)])
	change["created"] = false
	_refresh(path)
	return {"ok": true, "content": "Deleted %s (backup kept)." % path, "change": change}


func _add_node(args: Dictionary) -> Dictionary:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		return _err("No scene is open in the editor. Open one first (open_in_editor).")
	var type := str(args.get("type", ""))
	if not ClassDB.class_exists(type) or not ClassDB.is_parent_class(type, "Node") or not ClassDB.can_instantiate(type):
		return _err("'%s' is not an instantiable Node class." % type)
	var parent_path := str(args.get("parent_path", "."))
	var parent := root if parent_path in [".", "", root.name] else root.get_node_or_null(NodePath(parent_path))
	if parent == null:
		return _err("Parent '%s' not found in the open scene." % parent_path)
	var node: Node = ClassDB.instantiate(type)
	node.name = str(args.get("name", type))
	var props: Variant = args.get("properties", {})
	var warnings: Array[String] = []
	if props is Dictionary:
		for k: String in props:
			var v := _parse_value(props[k])
			if not k in node:
				warnings.append("property '%s' does not exist on %s" % [k, type])
				continue
			node.set(k, v)
	var ur := EditorInterface.get_editor_undo_redo()
	ur.create_action("AI Dash: add %s" % node.name, UndoRedo.MERGE_DISABLE, root)
	ur.add_do_method(parent, "add_child", node, true)
	ur.add_do_property(node, "owner", root)
	ur.add_do_reference(node)
	ur.add_undo_method(parent, "remove_child", node)
	ur.commit_action()
	var msg := "Added %s [%s] under %s. Save the scene to keep it." % [node.name, type, parent_path]
	if not warnings.is_empty():
		msg += " Warnings: " + "; ".join(warnings)
	return {"ok": true, "content": msg, "change": {"kind": "editor"}}


func _set_prop(args: Dictionary) -> Dictionary:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		return _err("No scene is open in the editor.")
	var np := str(args.get("node_path", "."))
	var node := root if np in [".", "", root.name] else root.get_node_or_null(NodePath(np))
	if node == null:
		return _err("Node '%s' not found in the open scene." % np)
	var prop := str(args.get("property", ""))
	if not prop in node:
		return _err("%s has no property '%s'. Use get_class_docs to check names." % [node.get_class(), prop])
	var value := _parse_value(args.get("value", ""))
	var old: Variant = node.get(prop)
	var ur := EditorInterface.get_editor_undo_redo()
	ur.create_action("AI Dash: set %s" % prop, UndoRedo.MERGE_DISABLE, root)
	ur.add_do_property(node, prop, value)
	ur.add_undo_property(node, prop, old)
	ur.commit_action()
	return {"ok": true, "content": "Set %s.%s = %s (was %s). Save the scene to keep it." % [np, prop, node.get(prop), old], "change": {"kind": "editor"}}


## Node in the open scene by path relative to its root ('.' = root).
func _scene_node(np: String) -> Node:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		return null
	if np in [".", "", root.name]:
		return root
	return root.get_node_or_null(NodePath(np))


func _remove_node(args: Dictionary) -> Dictionary:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		return _err("No scene is open in the editor.")
	var np := str(args.get("node_path", ""))
	var node := _scene_node(np)
	if node == null:
		return _err("Node '%s' not found in the open scene." % np)
	if node == root:
		return _err("Can't remove the scene root.")
	var parent := node.get_parent()
	# Owners are cleared when a node leaves the tree; restore them on undo.
	var owned: Array[Node] = [node]
	for n in node.find_children("*", "", true, false):
		if n.owner == root:
			owned.append(n)
	var ur := EditorInterface.get_editor_undo_redo()
	ur.create_action("AI Dash: remove %s" % node.name, UndoRedo.MERGE_DISABLE, root)
	ur.add_do_method(parent, "remove_child", node)
	ur.add_undo_method(parent, "add_child", node, true)
	ur.add_undo_method(parent, "move_child", node, node.get_index())
	for n in owned:
		ur.add_undo_property(n, "owner", root)
	ur.add_undo_reference(node)
	ur.commit_action()
	return {"ok": true, "content": "Removed %s. Save the scene to keep it." % np, "change": {"kind": "editor"}}


func _instance_scene(args: Dictionary) -> Dictionary:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		return _err("No scene is open in the editor.")
	var sp := _norm(str(args.get("scene_path", "")))
	var ps := load(sp) as PackedScene if ResourceLoader.exists(sp) else null
	if ps == null:
		return _err("'%s' is not a scene." % sp)
	if sp == root.scene_file_path:
		return _err("A scene can't contain itself.")
	var parent := _scene_node(str(args.get("parent_path", ".")))
	if parent == null:
		return _err("Parent '%s' not found in the open scene." % args.get("parent_path", "."))
	var inst := ps.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	if not str(args.get("name", "")).is_empty():
		inst.name = str(args.name)
	var ur := EditorInterface.get_editor_undo_redo()
	ur.create_action("AI Dash: instance %s" % sp.get_file(), UndoRedo.MERGE_DISABLE, root)
	ur.add_do_method(parent, "add_child", inst, true)
	ur.add_do_property(inst, "owner", root)
	ur.add_do_reference(inst)
	ur.add_undo_method(parent, "remove_child", inst)
	ur.commit_action()
	return {"ok": true, "content": "Added %s as '%s' under %s. Save the scene to keep it." % [sp, inst.name, args.get("parent_path", ".")], "change": {"kind": "editor"}}


func _connect_signal(args: Dictionary) -> Dictionary:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		return _err("No scene is open in the editor.")
	var src := _scene_node(str(args.get("source_path", "")))
	var dst := _scene_node(str(args.get("target_path", "")))
	if src == null or dst == null:
		return _err("Node not found: %s" % (args.get("source_path") if src == null else args.get("target_path")))
	var sig := str(args.get("signal", ""))
	var method := str(args.get("method", ""))
	if not src.has_signal(sig):
		return _err("%s has no signal '%s'. Use get_class_docs to check." % [src.get_class(), sig])
	var callable := Callable(dst, method)
	if src.is_connected(sig, callable):
		return _ok("Already connected.")
	var note := ""
	var script: Script = dst.get_script()
	if script == null:
		note = " Note: %s has no script yet, so add the method before running." % dst.name
	elif not dst.has_method(method):
		note = " Note: %s does not define %s() yet; add it to its script." % [dst.name, method]
	var ur := EditorInterface.get_editor_undo_redo()
	ur.create_action("AI Dash: connect %s" % sig, UndoRedo.MERGE_DISABLE, root)
	ur.add_do_method(src, "connect", sig, callable, CONNECT_PERSIST)
	ur.add_undo_method(src, "disconnect", sig, callable)
	ur.commit_action()
	return {"ok": true, "content": "Connected %s.%s to %s.%s(). Save the scene to keep it.%s" % [args.source_path, sig, args.target_path, method, note], "change": {"kind": "editor"}}


func _create_scene(args: Dictionary) -> Dictionary:
	var path := _norm(str(args.get("path", "")))
	var bad := _check_path(path, true)
	if not bad.is_empty():
		return _err(bad)
	if path.get_extension() != "tscn":
		return _err("Path must end in .tscn.")
	if FileAccess.file_exists(path):
		return _err("%s already exists. Open it with open_in_editor instead." % path)
	var type := str(args.get("root_type", "Node"))
	if not ClassDB.class_exists(type) or not ClassDB.is_parent_class(type, "Node") or not ClassDB.can_instantiate(type):
		return _err("'%s' is not an instantiable Node class." % type)
	var node: Node = ClassDB.instantiate(type)
	var nm := str(args.get("root_name", ""))
	node.name = nm if not nm.is_empty() else path.get_file().get_basename().to_pascal_case()
	var ps := PackedScene.new()
	ps.pack(node)
	node.free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var e := ResourceSaver.save(ps, path)
	if e != OK:
		return _err("Could not save %s (error %d)." % [path, e])
	_refresh(path)
	EditorInterface.open_scene_from_path(path)
	return {"ok": true, "content": "Created %s with a %s root and opened it." % [path, type], "change": {"path": path, "created": true, "backup": ""}}


func _save_scene() -> Dictionary:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		return _err("No scene is open in the editor.")
	if root.scene_file_path.is_empty():
		return _err("The open scene has never been saved; ask the user to save it once with a name.")
	var e := EditorInterface.save_scene()
	return _ok("Saved %s." % root.scene_file_path) if e == OK else _err("Save failed (error %d)." % e)


var _run_started := 0


func _run_game(args: Dictionary) -> Dictionary:
	var scene := str(args.get("scene", "main"))
	_run_started = int(Time.get_unix_time_from_system())
	match scene:
		"", "main":
			if str(ProjectSettings.get_setting("application/run/main_scene", "")).is_empty():
				return _err("The project has no main scene. Pass scene='current' or a .tscn path.")
			EditorInterface.play_main_scene()
		"current":
			if EditorInterface.get_edited_scene_root() == null:
				return _err("No scene is open in the editor.")
			EditorInterface.play_current_scene()
		_:
			var p := _norm(scene)
			if not FileAccess.file_exists(p):
				return _err("Scene not found: %s" % p)
			EditorInterface.play_custom_scene(p)
	return _ok("Game started (%s). Wait a few seconds, then call get_game_output." % scene)


func _stop_game() -> Dictionary:
	if not EditorInterface.is_playing_scene():
		return _ok("The game is not running.")
	EditorInterface.stop_playing_scene()
	return _ok("Stopped the game.")


func _game_output(args: Dictionary) -> Dictionary:
	var running := EditorInterface.is_playing_scene()
	var log_path := OS.get_user_data_dir().path_join("logs/godot.log")
	var head := "Game is %s." % ("running" if running else "not running")
	if not bool(ProjectSettings.get_setting("debug/file_logging/enable_file_logging.pc", true)):
		return _ok(head + " File logging is off (Project Settings > Debug > File Logging), so output can't be read.")
	if not FileAccess.file_exists(log_path):
		return _ok(head + " No log yet.")
	if _run_started > 0 and FileAccess.get_modified_time(log_path) < _run_started:
		return _ok(head + " The game has not written to its log since it was started.")
	var lines := FileAccess.get_file_as_string(log_path).split("\n")
	var n := clampi(int(args.get("lines", 80)), 5, 400)
	var tail := lines.slice(maxi(0, lines.size() - n))
	var errors := 0
	for l in lines:
		if l.contains("ERROR") or l.begins_with("WARNING"):
			errors += 1
	return _ok("%s Errors/warnings in log: %d.\n\n%s" % [head, errors, "\n".join(tail)])


func _parse_value(raw: Variant) -> Variant:
	if not raw is String:
		return raw
	var s := str(raw).strip_edges()
	if s.begins_with("res://") and ResourceLoader.exists(s):
		return load(s)
	var v: Variant = str_to_var(s)
	if v == null and s != "null":
		return s
	return v


# --- Helpers -----------------------------------------------------------------

func _backup(path: String) -> Dictionary:
	var change := {"path": path, "backup": ""}
	if FileAccess.file_exists(path):
		_backup_seq += 1
		var dir := "%s/%d_%d" % [BACKUP_ROOT, Time.get_unix_time_from_system(), _backup_seq]
		var dest := dir.path_join(path.trim_prefix("res://"))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest.get_base_dir()))
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(dest))
		change["backup"] = dest
	return change


func _refresh(path: String) -> void:
	var fs := EditorInterface.get_resource_filesystem()
	if fs:
		fs.update_file(path)
		fs.scan()
	# Reload scripts already loaded so the editor and the game see the new code.
	if path.get_extension() == "gd" and ResourceLoader.has_cached(path) and FileAccess.file_exists(path):
		var s: Script = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REUSE)
		if s:
			s.source_code = FileAccess.get_file_as_string(path)
			s.reload(true)


func _norm(path: String) -> String:
	path = path.strip_edges().replace("\\", "/")
	if path.is_empty():
		return ""
	if not path.begins_with("res://"):
		var root := ProjectSettings.globalize_path("res://").replace("\\", "/")
		if path.begins_with(root):
			path = "res://" + path.trim_prefix(root)
		else:
			path = "res://" + path.trim_prefix("/")
	return path.simplify_path()


func _check_path(path: String, for_write: bool) -> String:
	if path.is_empty() or not path.begins_with("res://"):
		return "Path must be inside the project (res://)."
	if path.contains(".."):
		return "Path must not contain '..'."
	if path.begins_with("res://.godot") or path.begins_with("res://.git/"):
		return "The .godot and .git folders are off limits."
	if for_write and path.begins_with("res://addons/ia_dash/"):
		return "AI Dash does not edit its own files."
	return ""


static func unified_diff(old: String, new: String, context: int = 3) -> String:
	if old == new:
		return "(no changes)"
	var a := old.replace("\r\n", "\n").split("\n")
	var b := new.replace("\r\n", "\n").split("\n")
	if old.is_empty():
		a = PackedStringArray()
	var pre := 0
	while pre < a.size() and pre < b.size() and a[pre] == b[pre]:
		pre += 1
	var suf := 0
	while suf < a.size() - pre and suf < b.size() - pre and a[a.size() - 1 - suf] == b[b.size() - 1 - suf]:
		suf += 1
	var out := PackedStringArray()
	var start := maxi(0, pre - context)
	out.append("@@ -%d,%d +%d,%d @@" % [start + 1, a.size() - suf - start, start + 1, b.size() - suf - start])
	for i in range(start, pre):
		out.append(" " + a[i])
	for i in range(pre, a.size() - suf):
		out.append("-" + a[i])
	for i in range(pre, b.size() - suf):
		out.append("+" + b[i])
	for i in range(a.size() - suf, mini(a.size(), a.size() - suf + context)):
		out.append(" " + a[i])
	if out.size() > 400:
		var cut := out.slice(0, 400)
		cut.append("... (%d more lines)" % (out.size() - 400))
		return "\n".join(cut)
	return "\n".join(out)


func _add_input_action(args: Dictionary) -> Dictionary:
	var action := str(args.get("action", "")).strip_edges()
	if action.is_empty() or not action.is_valid_ascii_identifier():
		return _err("Action names use letters, digits and _ (e.g. move_left).")
	var key := "input/" + action
	var before: Variant = ProjectSettings.get_setting(key) if ProjectSettings.has_setting(key) else null
	var entry: Dictionary = (before as Dictionary).duplicate(true) if before is Dictionary else {"deadzone": 0.2, "events": []}
	var events: Array = entry.get("events", [])
	var added: Array[String] = []
	var bad: Array[String] = []
	for k: Variant in args.get("keys", []):
		var code := OS.find_keycode_from_string(str(k))
		if code == KEY_NONE:
			bad.append(str(k))
			continue
		var e := InputEventKey.new()
		e.physical_keycode = code
		events.append(e)
		added.append(OS.get_keycode_string(code))
	for b: Variant in args.get("joy_buttons", []):
		var e := InputEventJoypadButton.new()
		e.button_index = int(b) as JoyButton
		events.append(e)
		added.append("pad button %d" % int(b))
	for a: Variant in args.get("joy_axes", []):
		var t := str(a).strip_edges()
		if t.length() < 2 or not t.left(-1).is_valid_int() or not t.right(1) in ["+", "-"]:
			bad.append(t)
			continue
		var e := InputEventJoypadMotion.new()
		e.axis = int(t.left(-1)) as JoyAxis
		e.axis_value = 1.0 if t.ends_with("+") else -1.0
		events.append(e)
		added.append("pad axis %s" % t)
	for m: Variant in args.get("mouse_buttons", []):
		var e := InputEventMouseButton.new()
		e.button_index = int(m) as MouseButton
		events.append(e)
		added.append("mouse %d" % int(m))
	if added.is_empty() and before != null:
		return _err("Action '%s' already exists; give keys or buttons to add.%s" % [action, "" if bad.is_empty() else " Unknown: " + ", ".join(bad)])
	entry["events"] = events
	ProjectSettings.set_setting(key, entry)
	var e2 := ProjectSettings.save()
	if e2 != OK:
		return _err("Could not save project.godot (error %d)." % e2)
	InputMap.load_from_project_settings()
	var msg := "%s action '%s'%s." % ["Updated" if before != null else "Added", action, (" with " + ", ".join(added)) if not added.is_empty() else ""]
	if not bad.is_empty():
		msg += " Skipped unknown input: %s." % ", ".join(bad)
	var r := _ok(msg)
	r["change"] = {"kind": "input", "action": action, "before": before}
	return r


func _ok(content: String) -> Dictionary:
	if content.length() > MAX_RESULT_CHARS:
		content = content.left(MAX_RESULT_CHARS) + "\n... (truncated)"
	return {"ok": true, "content": content}


func _err(msg: String) -> Dictionary:
	return {"ok": false, "content": msg}
