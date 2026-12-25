@tool
extends Node
## Conversation + agent loop. Owns the provider, runs tool calls (asking the UI
## for approval when the policy says so) and persists the chat per project.

const Settings := preload("res://addons/ia_dash/core/settings.gd")
const Scanner := preload("res://addons/ia_dash/core/project_scanner.gd")
const Tools := preload("res://addons/ia_dash/core/tools.gd")
const Provider := preload("res://addons/ia_dash/providers/provider.gd")
const AnthropicProvider := preload("res://addons/ia_dash/providers/anthropic_provider.gd")
const OpenAIProvider := preload("res://addons/ia_dash/providers/openai_provider.gd")
const CliProvider := preload("res://addons/ia_dash/providers/cli_provider.gd")
const Knowledge := preload("res://addons/ia_dash/core/knowledge.gd")
const Attachments := preload("res://addons/ia_dash/core/attachments.gd")
const Capture := preload("res://addons/ia_dash/core/capture.gd")

const HISTORY_PATH := "res://.godot/ia_dash/chat.json"
const ARCHIVE_DIR := "res://.godot/ia_dash/history"

signal busy_changed(busy: bool)
signal user_message_added(msg: Dictionary)
signal assistant_started
signal assistant_delta(text: String)
signal assistant_status(text: String)
signal assistant_finished(msg: Dictionary)
signal approval_needed(call: Dictionary, preview: Dictionary, reasons: Array)
signal tool_started(call: Dictionary, auto_reason: String)
signal tool_finished(call: Dictionary, result: Dictionary)
signal activity(kind: String, detail: String)
signal error(message: String)
signal history_reset
signal usage_changed(usage: Dictionary)

signal _approval_resolved(decision: Dictionary)

var scanner := Scanner.new()
var tools: Tools
var messages: Array = []
var busy := false
## Token use for this chat plus the latest limit info (see Provider.usage_reported).
var usage: Dictionary = {}
var approval_mode := Settings.APPROVAL_ASK
## Claude Code --mcp-config file for the editor MCP server ("" = off). Set by the dock.
var mcp_config_path := ""
## Claude Code session to resume for a reopened chat: {provider, id}.
var _restore_cli: Dictionary = {}

var _provider: Provider
var _provider_key := ""
var _steps := 0
var _cancelled := false
var _pending_approvals: Dictionary = {}


func _ready() -> void:
	tools = Tools.new(scanner)
	approval_mode = str(Settings.get_value("approval_mode"))
	_load_history()


# --- Public API -------------------------------------------------------------

## prompt_text: what the AI gets when it differs from what the chat shows (skills).
## attachments: images and pasted text (see attachments.gd); @res:// mentions are added here.
func send(display_text: String, editor_context: String = "", prompt_text: String = "", attachments: Array = []) -> void:
	if busy or (display_text.strip_edges().is_empty() and attachments.is_empty()):
		return
	var atts: Array = attachments.duplicate(true)
	for p in Attachments.mentions(display_text):
		atts.append({"type": "file", "path": p})
	var text := prompt_text if not prompt_text.is_empty() else display_text
	if text.strip_edges().is_empty():
		text = "(see the attached image)" if not Attachments.images({"attachments": atts}).is_empty() else "(see the attachment)"
	var blocks := Attachments.prompt_blocks(atts)
	if not blocks.is_empty():
		text = "%s\n\n%s" % [text, blocks]
	if not editor_context.is_empty():
		text = "%s\n\n<editor_context>\n%s\n</editor_context>" % [text, editor_context]
	var msg := {"role": "user", "text": text, "display": display_text, "time": Time.get_unix_time_from_system()}
	if not atts.is_empty():
		msg["attachments"] = atts
	messages.append(msg)
	user_message_added.emit(msg)
	_steps = 0
	_cancelled = false
	_set_busy(true)
	_run_turn()


func stop() -> void:
	_cancelled = true
	if _provider:
		_provider.cancel()
	for id: String in _pending_approvals.keys():
		_approval_resolved.emit({"id": id, "approved": false, "always": false, "reason": "stopped"})
	_pending_approvals.clear()
	if busy:
		assistant_finished.emit({"role": "assistant", "text": "_Stopped._", "tool_calls": [], "stopped": true})
	_set_busy(false)


## Re-runs the last turn after an error (e.g. after fixing the API key).
func retry() -> void:
	if busy or messages.is_empty():
		return
	var last: Dictionary = messages.back()
	if last.role == "assistant":
		return
	_cancelled = false
	_steps = 0
	_provider_key = ""  # pick up new settings
	_set_busy(true)
	_run_turn()


func resolve_approval(call_id: String, approved: bool, always: bool = false) -> void:
	if _pending_approvals.has(call_id):
		_pending_approvals.erase(call_id)
		# Deferred: the tool must not run inside the button's pressed signal.
		# Saving a scene from there frees objects mid-emit and crashes the editor.
		_approval_resolved.emit.call_deferred({"id": call_id, "approved": approved, "always": always})


func new_chat() -> void:
	stop()
	_archive_current()
	messages.clear()
	_restore_cli = {}
	_reset_usage(false)
	if _provider:
		_provider.reset()
	_save_history()
	history_reset.emit()


## Past chats, newest first: [{path, title, time, turns, provider}].
func list_chats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dir := DirAccess.open(ARCHIVE_DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var path := ARCHIVE_DIR.path_join(f)
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (data is Dictionary and data.get("messages") is Array):
			continue
		var info := summarize(data.messages)
		if int(info.time) == 0:
			info.time = FileAccess.get_modified_time(path)
		info["path"] = path
		out.append(info)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.time) > int(b.time))
	return out


## Title, last activity, number of user turns and provider of a message list.
static func summarize(msgs: Array) -> Dictionary:
	var title := ""
	var turns := 0
	var last := 0
	var provider := ""
	for m: Variant in msgs:
		if not m is Dictionary:
			continue
		last = maxi(last, int(m.get("time", 0)))
		if m.get("role") == "user":
			turns += 1
			if title.is_empty():
				title = str(m.get("display", m.get("text", ""))).strip_edges().get_slice("\n", 0)
				var atts: Array = m.get("attachments", [])
				if title.is_empty() and not atts.is_empty() and atts[0] is Dictionary:
					title = Attachments.label(atts[0])
		elif m.get("role") == "assistant" and not str(m.get("provider", "")).is_empty():
			provider = str(m.provider)
	if title.length() > 90:
		title = title.left(88) + "…"
	return {"title": title if not title.is_empty() else "Untitled chat", "time": last, "turns": turns, "provider": provider}


## Makes a past chat the current one; the current chat goes to the history.
func open_chat(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	stop()
	_archive_current()
	_load_from(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_reset_usage(false)
	_save_history()
	history_reset.emit()


## Moves a past chat to the system trash (recoverable there).
func delete_chat(path: String) -> void:
	if path.begins_with(ARCHIVE_DIR) and FileAccess.file_exists(path):
		OS.move_to_trash(ProjectSettings.globalize_path(path))


func _archive_current() -> void:
	if messages.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ARCHIVE_DIR))
	var path := ARCHIVE_DIR.path_join("chat_%d.json" % Time.get_unix_time_from_system())
	var n := 1
	while FileAccess.file_exists(path):
		path = ARCHIVE_DIR.path_join("chat_%d_%d.json" % [Time.get_unix_time_from_system(), n])
		n += 1
	_save_to(path)


func set_approval_mode(mode: String) -> void:
	approval_mode = mode
	Settings.set_value("approval_mode", mode)


func provider_label() -> String:
	return str(Settings.provider_preset(Settings.current_provider()).label)


# --- Turn loop ----------------------------------------------------------------

func _ensure_provider() -> Provider:
	var id := Settings.current_provider()
	var preset := Settings.provider_preset(id)
	var key := "%s|%s|%s|%s|%s|%s" % [id, Settings.current_model(id), Settings.provider_value(id, "base_url"), Settings.api_key(id).hash(), approval_mode, mcp_config_path]
	if _provider and _provider_key == key:
		return _provider
	var old_session := ""
	if _provider:
		if _provider is CliProvider and (_provider as CliProvider).provider_id == id:
			old_session = (_provider as CliProvider)._session_id
		_provider.queue_free()
	var p: Provider
	match str(preset.kind):
		"anthropic":
			var a := AnthropicProvider.new()
			a.api_key = Settings.api_key(id)
			a.base_url = Settings.provider_value(id, "base_url")
			a.max_tokens = int(Settings.get_value("max_tokens"))
			a.effort = str(Settings.get_value("effort"))
			p = a
		"openai":
			var o := OpenAIProvider.new()
			o.api_key = Settings.api_key(id)
			o.base_url = Settings.provider_value(id, "base_url")
			if id == "openrouter":
				o.extra_headers = PackedStringArray(["HTTP-Referer: https://godotengine.org", "X-Title: AI Dash for Godot"])
			p = o
		_:
			var c := CliProvider.new()
			c.cli = str(preset.cli)
			c.exe = Settings.provider_value(id, "exe")
			c.extra_args = Settings.provider_value(id, "extra_args")
			c.approval_mode = approval_mode
			c.mcp_config = mcp_config_path
			if old_session.is_empty() and str(_restore_cli.get("provider", "")) == id:
				old_session = str(_restore_cli.get("id", ""))
			c._session_id = old_session
			p = c
	p.provider_id = id
	p.model = Settings.current_model(id)
	p.name = "Provider"
	add_child(p)
	p.text_delta.connect(func(t: String) -> void: assistant_delta.emit(t))
	p.status_changed.connect(func(t: String) -> void: assistant_status.emit(t))
	p.activity.connect(func(k: String, d: String) -> void: activity.emit(k, d))
	p.usage_reported.connect(_on_usage)
	p.turn_finished.connect(_on_turn_finished)
	p.failed.connect(_on_failed)
	if not _provider or _provider.provider_id != id:
		_reset_usage(true)
	_provider = p
	_provider_key = key
	usage["provider"] = id
	usage["model"] = p.model
	usage_changed.emit(usage)
	return p


func _reset_usage(clear_limit: bool) -> void:
	var keep := {} if clear_limit else usage.duplicate()
	usage = {"input": 0, "output": 0, "requests": 0, "cost": -1.0}
	for k: String in ["provider", "model", "limit", "context_window"]:
		if keep.has(k):
			usage[k] = keep[k]
	usage_changed.emit(usage)


func _on_usage(u: Dictionary) -> void:
	if u.has("input") or u.has("output"):
		usage.input = int(usage.get("input", 0)) + int(u.get("input", 0))
		usage.output = int(usage.get("output", 0)) + int(u.get("output", 0))
		usage.requests = int(usage.get("requests", 0)) + 1
		usage["last"] = u
	if u.has("cost"):
		usage.cost = maxf(float(usage.get("cost", -1.0)), 0.0) + float(u.cost)
	if int(u.get("context_window", 0)) > 0:
		usage["context_window"] = int(u.context_window)
	if u.get("limit") is Dictionary:
		usage["limit"] = u.limit
	usage_changed.emit(usage)


func _run_turn() -> void:
	var p := _ensure_provider()
	var preset := Settings.provider_preset(p.provider_id)
	if bool(preset.get("needs_key", false)) and Settings.api_key(p.provider_id).is_empty():
		_on_failed("No API key for %s. Open settings (gear icon) to add one, or switch provider." % preset.label)
		return
	assistant_started.emit()
	var tool_defs: Array = tools.definitions() if p.supports_tools() else []
	p.start_turn(build_system_prompt(), messages, tool_defs)


func _on_turn_finished(result: Dictionary) -> void:
	if _cancelled:
		return
	if str(result.get("text", "")).strip_edges().is_empty() and (result.get("tool_calls", []) as Array).is_empty():
		_on_failed("The model returned an empty response. Check the model name and base URL, then press Retry.")
		return
	var msg := {
		"role": "assistant",
		"text": str(result.get("text", "")),
		"tool_calls": result.get("tool_calls", []),
		"raw": result.get("raw"),
		"provider": str(result.get("provider", "")),
		"model": _provider.model if _provider else "",
		"time": Time.get_unix_time_from_system(),
	}
	messages.append(msg)
	assistant_finished.emit(msg)
	if _provider is CliProvider:
		EditorInterface.get_resource_filesystem().scan()
	var calls: Array = msg.tool_calls
	if calls.is_empty():
		_finish_run()
		return
	_steps += 1
	if _steps > int(Settings.get_value("max_steps")):
		error.emit("Stopped after %d tool steps. Send a message to continue." % (_steps - 1))
		for c: Dictionary in calls:
			messages.append({"role": "tool", "tool_call_id": c.id, "name": c.name, "content": "Not run: step limit reached.", "is_error": true})
		_finish_run()
		return
	await _run_tools(calls)
	if _cancelled:
		return
	_run_turn()


func _run_tools(calls: Array) -> void:
	for call: Dictionary in calls:
		if _cancelled:
			messages.append({"role": "tool", "tool_call_id": call.id, "name": call.name, "content": "Cancelled by the user.", "is_error": true})
			continue
		if bool(call.get("invalid", false)):
			var bad := {"ok": false, "content": "INVALID_JSON: the tool input could not be parsed. Send the call again with valid JSON."}
			tool_finished.emit(call, bad)
			messages.append({"role": "tool", "tool_call_id": call.id, "name": call.name, "content": bad.content, "is_error": true})
			continue
		var result: Dictionary = await run_tool_call(call)
		var entry := {"role": "tool", "tool_call_id": call.id, "name": call.name, "content": result.content, "is_error": not result.ok}
		if result.has("image"):
			entry["image"] = result.image
		if result.get("denied", false):
			entry["denied"] = true
		messages.append(entry)


## Shows an approval card in the dock and waits for the user.
## Returns {id, approved, always, reason?}.
func ask_approval(call: Dictionary, preview: Dictionary, reasons: Array) -> Dictionary:
	_pending_approvals[call.id] = true
	approval_needed.emit(call, preview, reasons)
	var decision: Dictionary = {}
	while true:
		decision = await _approval_resolved
		if decision.get("id", "") == call.id:
			break
	return decision


## Runs one tool call through the approval policy and returns {ok, content, ...}.
## Used by the chat loop and by the MCP server (CLI agents, external clients).
func run_tool_call(call: Dictionary) -> Dictionary:
	var args: Dictionary = call.get("args", {})
	var policy := tools.approval_for(call.name, args, approval_mode)
	var auto_reason := ""
	if policy.ask:
		var decision: Dictionary = await ask_approval(call, tools.preview(call.name, args), policy.reasons)
		if not decision.approved:
			var why := "The user declined this action." if decision.get("reason", "") != "stopped" else "Stopped by the user."
			var denied := {"ok": false, "content": why + " Ask what they would prefer before trying again.", "denied": true}
			tool_finished.emit(call, denied)
			return denied
		if decision.get("always", false):
			Settings.add_always_allowed(call.name)
	elif not Tools.is_read_only(call.name):
		auto_reason = "Auto-approved (%s)" % ("Full access" if approval_mode == Settings.APPROVAL_FULL else ("always allowed" if Settings.always_allowed().has(call.name) else "routine change"))
	tool_started.emit(call, auto_reason)
	var result: Dictionary
	if call.name == "capture_view":
		result = await Capture.capture(args)
	else:
		result = tools.execute(call.name, args)
	tool_finished.emit(call, result)
	return result


func _on_failed(message: String) -> void:
	if _cancelled:
		return
	error.emit(message)
	# Keep history valid: drop a trailing user message that never got an answer?
	# No: keep it so the user can retry with the same context.
	_finish_run()


func _finish_run() -> void:
	_set_busy(false)
	_save_history()


func _set_busy(b: bool) -> void:
	if busy != b:
		busy = b
		busy_changed.emit(b)


# --- Context ------------------------------------------------------------------

func build_system_prompt() -> String:
	if scanner.files.is_empty():
		scanner.scan()
	var v := Engine.get_version_info()
	var uses_tools := _provider != null and _provider.supports_tools()
	var parts: Array[String] = []
	parts.append("You are AI Dash, an AI assistant embedded in the Godot %d.%d editor, helping a game developer with their project." % [v.major, v.minor])
	parts.append("""Guidelines:
- Target Godot %d.%d. Never use Godot 3 APIs (no yield, KinematicBody2D, export var, onready var, setget).
- GDScript style: static typing, tabs for indentation, snake_case, signals over polling, @export for tunables, @onready for node refs.
- When unsure about an engine API, check it%s instead of guessing.
- Refer to files as res://path or res://path:line so the user can click them.
- Be concise. Use short paragraphs, bullet lists and fenced code blocks with a language tag (```gdscript).
- Answer in the language the user writes in.""" % [v.major, v.minor, " with get_class_docs" if uses_tools else ""])
	if uses_tools:
		parts.append("""Working with the project:
- Read files before changing them. Prefer edit_file for targeted edits; write_file for new files or full rewrites.
- Every write is shown to the user and may need their approval; if they decline, ask what they want instead.
- Scene edits through add_node / set_node_property apply to the open scene and need saving (Ctrl+S); say so.
- When asked to find problems, use run_diagnostics and then read the relevant files to explain causes and fixes.
- Keep changes minimal and focused on what was asked.
- When the user wants to see something (a scene, a model, a texture, the editor view), call capture_view: the picture appears in the chat. Use it also to check visual changes you made.
- To show an image file (one you made, a screenshot, a sprite sheet), call show_image with its path. Never just give the path of a picture the user should see.""")
	else:
		parts.append("You are running as an agent CLI in the project folder. Godot files are plain text: .gd scripts, .tscn scenes, project.godot settings. Do not edit the .godot/ folder.\nYour reply is shown in the AI Dash chat inside the Godot editor. To show the user an image file, put it on a line of its own as Markdown: ![short caption](absolute/or/res://path.png). The chat displays it.")
		if not mcp_config_path.is_empty() and _provider is CliProvider and (_provider as CliProvider).cli == "claude":
			parts.append("""You are connected to the live Godot editor through the `godot` MCP server. Prefer its tools over editing .tscn files as text:
- get_editor_state / get_scene_tree to see what is open; add_node, remove_node, set_node_property, instance_scene, connect_signal to change the open scene; create_scene and save_scene for scene files (scene edits need save_scene to persist); add_input_action for the Input Map.
- run_game, then get_game_output a few seconds later to read prints and errors; stop_game when done.
- get_class_docs for the engine API of this Godot version, get_guide for best-practice guides, run_diagnostics for project checks.
- capture_view to show the user a picture of the editor view, a scene, a 3D model or a texture (and to look at it yourself).
- show_image to show the user any image file on disk (one you generated or edited, a screenshot, a sprite sheet). The AI Dash chat has no other way to display a picture: never answer with only a file path.
Changes may wait for the user's approval in the AI Dash dock; if one is declined, ask what they want instead.""")
	parts.append("# Engineering principles (always apply)\n" + _principles())
	var rec := ", ".join(Knowledge.recommended(scanner.project_type))
	if uses_tools:
		parts.append("# Best-practice guides\nBuilt-in guides you can read with get_guide before designing features, refactoring or reviewing architecture. Most relevant for this project: %s.\n%s" % [rec, Knowledge.index_markdown()])
	else:
		parts.append("# Best-practice guides\nMarkdown guides in res://addons/ia_dash/knowledge/ (and project conventions in res://ia_dash_guides/ if present). Read the relevant one before designing features, refactoring or reviewing architecture. Most relevant for this project: %s.\n%s" % [rec, Knowledge.index_markdown()])
	parts.append("# Project context (auto-generated)\n" + scanner.summary_markdown())
	return "\n\n".join(parts)


func _principles() -> String:
	var text := Knowledge.read("principles")
	# Drop the title and summary lines; keep the body.
	var lines := text.split("\n")
	var body: Array[String] = []
	for l in lines:
		if l.begins_with("# ") or l.begins_with("> "):
			continue
		body.append(l)
	return "\n".join(body).strip_edges()


## Extra context the dock attaches to a user message (open script, selection).
func editor_context(include_script: bool, include_selection: bool) -> String:
	var out: Array[String] = []
	var se := EditorInterface.get_script_editor()
	if include_script and se and se.get_current_script():
		var s: Script = se.get_current_script()
		var ed := se.get_current_editor()
		var line := 0
		var selected := ""
		if ed and ed.get_base_editor() is CodeEdit:
			var ce: CodeEdit = ed.get_base_editor()
			line = ce.get_caret_line() + 1
			if ce.has_selection():
				selected = ce.get_selected_text()
		out.append("Open script: %s (cursor at line %d)" % [s.resource_path, line])
		if not selected.is_empty():
			out.append("Selected code:\n```gdscript\n%s\n```" % selected.left(6000))
		elif s.has_source_code() and s.source_code.length() < 20000:
			out.append("Script content:\n```gdscript\n%s\n```" % s.source_code)
	if include_selection:
		var root := EditorInterface.get_edited_scene_root()
		if root:
			out.append("Open scene: %s" % root.scene_file_path)
			var sel := EditorInterface.get_selection().get_selected_nodes()
			if not sel.is_empty():
				var names: Array[String] = []
				for n in sel:
					if root.is_ancestor_of(n) or n == root:
						var sc: Script = n.get_script()
						names.append("%s [%s]%s" % [root.get_path_to(n), n.get_class(), (" script=" + sc.resource_path) if sc else ""])
				out.append("Selected nodes: %s" % ", ".join(names))
	return "\n".join(out)


# --- Persistence ----------------------------------------------------------------

func _save_history() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(HISTORY_PATH.get_base_dir()))
	_save_to(HISTORY_PATH)


func _save_to(path: String) -> void:
	var data := {"version": 1, "messages": messages}
	# Remember Claude Code's own session so a reopened chat keeps its memory.
	var cli := _restore_cli
	if _provider is CliProvider and not (_provider as CliProvider)._session_id.is_empty():
		cli = {"provider": _provider.provider_id, "id": (_provider as CliProvider)._session_id}
	if not cli.is_empty():
		data["cli_session"] = cli
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func _load_history() -> void:
	if FileAccess.file_exists(HISTORY_PATH):
		_load_from(HISTORY_PATH)


func _load_from(path: String) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary and data.get("messages") is Array):
		return
	messages = data.messages
	_restore_cli = data.get("cli_session", {}) if data.get("cli_session") is Dictionary else {}
	if _provider is CliProvider:
		var same := str(_restore_cli.get("provider", "")) == _provider.provider_id
		(_provider as CliProvider)._session_id = str(_restore_cli.get("id", "")) if same else ""
	elif _provider:
		_provider.reset()
