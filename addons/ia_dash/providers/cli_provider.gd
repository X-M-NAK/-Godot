@tool
extends "res://addons/ia_dash/providers/provider.gd"
## Drives an installed agent CLI (Claude Code, Codex, Gemini CLI) as a subprocess.
##
## The CLI uses its own login (subscription or key) and its own tools, running in
## the project folder. The prompt is passed through a temp file redirected to
## stdin, which avoids every command-line quoting problem on Windows.

const Settings := preload("res://addons/ia_dash/core/settings.gd")
const Attachments := preload("res://addons/ia_dash/core/attachments.gd")

var cli := "claude"          # claude | codex | gemini
var exe := "claude"
var extra_args := ""
var approval_mode := "ask"
## Claude Code: path of an --mcp-config file for the editor MCP server ("" = none).
var mcp_config := ""
var include_history_turns := 8

var _pid := -1
var _stdio: FileAccess
var _stderr: FileAccess
var _out_buf := PackedByteArray()
var _err_text := ""
var _text := ""
var _session_id := ""
var _got_result := false
var _error_result := ""
var _start_msec := 0
## Absolute paths of the images attached to the message being sent.
var _images: Array[String] = []


func supports_tools() -> bool:
	return false


func reset() -> void:
	_session_id = ""


func start_turn(system: String, messages: Array, _tools: Array) -> void:
	busy = true
	_text = ""
	_err_text = ""
	_out_buf.clear()
	_got_result = false
	_error_result = ""
	var tmp_dir := ProjectSettings.globalize_path("user://ia_dash_cli")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	_images.clear()
	for i in range(messages.size() - 1, -1, -1):
		if messages[i].role == "user":
			for img in Attachments.images(messages[i]):
				_images.append(ProjectSettings.globalize_path(str(img.path)))
			break
	var prompt_path := tmp_dir.path_join("prompt.txt")
	var system_path := tmp_dir.path_join("system.md")
	_write_file(prompt_path, _build_prompt(system, messages))
	_write_file(system_path, system)

	var args := _cli_args(system_path)
	var project_dir := ProjectSettings.globalize_path("res://").trim_suffix("/").trim_suffix("\\")
	var launcher := ""
	var cmd := ""
	var cmd_args := PackedStringArray()
	if OS.get_name() == "Windows":
		launcher = tmp_dir.path_join("run.bat")
		var line := "\"%s\" %s < \"%s\"" % [exe, " ".join(args), prompt_path.replace("/", "\\")]
		if not exe.contains("/") and not exe.contains("\\"):
			line = "%s %s < \"%s\"" % [exe, " ".join(args), prompt_path.replace("/", "\\")]
		_write_file(launcher, "@echo off\r\nchcp 65001 >nul\r\ncd /d \"%s\"\r\n%s\r\n" % [project_dir.replace("/", "\\"), line])
		cmd = "cmd.exe"
		cmd_args = PackedStringArray(["/d", "/c", launcher.replace("/", "\\")])
	else:
		launcher = tmp_dir.path_join("run.sh")
		var quoted: Array[String] = []
		for a in args:
			quoted.append(a)
		_write_file(launcher, "#!/bin/sh\ncd '%s' || exit 1\nexec '%s' %s < '%s'\n" % [project_dir, exe, " ".join(quoted), prompt_path])
		cmd = "/bin/sh"
		cmd_args = PackedStringArray([launcher])

	var info := OS.execute_with_pipe(cmd, cmd_args, false)
	if info.is_empty():
		_fail("Could not start '%s'. Check the executable path in AI Dash settings." % exe)
		return
	_pid = int(info.pid)
	_stdio = info.stdio
	_stderr = info.stderr
	_start_msec = Time.get_ticks_msec()
	status_changed.emit("Starting %s…" % Settings.provider_preset(provider_id).get("label", exe))
	set_process(true)


func cancel() -> void:
	_kill()
	busy = false
	set_process(false)


func _ready() -> void:
	set_process(false)


func _exit_tree() -> void:
	_kill()


func _kill() -> void:
	if _pid > 0 and OS.is_process_running(_pid):
		if OS.get_name() == "Windows":
			OS.execute("taskkill", ["/PID", str(_pid), "/T", "/F"])
		else:
			OS.kill(_pid)
	_pid = -1
	_stdio = null
	_stderr = null


# Quote a single argument for the launcher script.
func _q(s: String) -> String:
	if OS.get_name() == "Windows":
		return "\"%s\"" % s.replace("\"", "")
	return "'%s'" % s.replace("'", "'\\''")


func _cli_args(system_path: String) -> Array[String]:
	var a: Array[String] = []
	match cli:
		"claude":
			a.append_array(["-p", "--output-format", "stream-json", "--verbose", "--include-partial-messages"])
			a.append_array(["--append-system-prompt-file", _q(system_path)])
			if not model.is_empty():
				a.append_array(["--model", _q(model)])
			if not _session_id.is_empty():
				a.append_array(["--resume", _q(_session_id)])
			# Editor MCP tools are always allowed here: AI Dash asks for approval itself.
			var allowed: Array[String] = []
			if not mcp_config.is_empty():
				a.append_array(["--mcp-config", _q(mcp_config)])
				allowed.append("mcp__godot")
				# Permission questions become approval cards in the dock.
				a.append_array(["--permission-prompt-tool", "mcp__godot__approve_action"])
			match approval_mode:
				Settings.APPROVAL_ASK:
					a.append_array(["--permission-mode", "default"])
				Settings.APPROVAL_AUTO:
					a.append_array(["--permission-mode", "acceptEdits"])
				Settings.APPROVAL_FULL:
					a.append_array(["--permission-mode", "acceptEdits"])
					allowed.append_array(["Bash", "Edit", "Write", "Read", "Glob", "Grep"])
			if not allowed.is_empty():
				a.append_array(["--allowedTools", "\"%s\"" % " ".join(allowed)])
		"codex":
			a.append_array(["exec", "--json", "--skip-git-repo-check"])
			if not model.is_empty():
				a.append_array(["-m", _q(model)])
			match approval_mode:
				Settings.APPROVAL_ASK:
					a.append_array(["--sandbox", "read-only"])
				_:
					a.append_array(["--sandbox", "workspace-write"])
			for img in _images:
				a.append_array(["--image", _q(img)])
			a.append("-")
		"gemini":
			a.append_array(["--output-format", "stream-json"])
			if not model.is_empty():
				a.append_array(["-m", _q(model)])
			match approval_mode:
				Settings.APPROVAL_ASK:
					a.append_array(["--approval-mode", "default"])
				Settings.APPROVAL_AUTO:
					a.append_array(["--approval-mode", "auto_edit"])
				Settings.APPROVAL_FULL:
					a.append_array(["--approval-mode", "yolo"])
	if not extra_args.strip_edges().is_empty():
		a.append(extra_args.strip_edges())
	return a


func _build_prompt(system: String, messages: Array) -> String:
	var last_user := ""
	for i in range(messages.size() - 1, -1, -1):
		if messages[i].role == "user":
			last_user = messages[i].text
			break
	# Claude Code keeps the conversation itself (--resume) and gets the context
	# through --append-system-prompt-file. Others get context + recent history inline.
	if not _images.is_empty():
		var lines: Array[String] = []
		for img in _images:
			lines.append(("@" if cli == "gemini" else "- ") + img)
		if cli != "codex":
			last_user += "\n\nThe user attached %s. Open and look at %s before answering:\n%s" % [
				"an image" if _images.size() == 1 else "%d images" % _images.size(),
				"it" if _images.size() == 1 else "them", "\n".join(lines)]
	if cli == "claude":
		return last_user
	var parts: Array[String] = []
	parts.append("<godot_project_context>\n%s\n</godot_project_context>" % system)
	var history: Array[String] = []
	var turns := 0
	for i in range(messages.size() - 2, -1, -1):
		var m: Dictionary = messages[i]
		if m.role == "user" or m.role == "assistant":
			history.push_front("%s: %s" % ["User" if m.role == "user" else "Assistant", str(m.get("text", "")).left(4000)])
			turns += 1
			if turns >= include_history_turns * 2:
				break
	if not history.is_empty():
		parts.append("<previous_conversation>\n%s\n</previous_conversation>" % "\n\n".join(history))
	parts.append(last_user)
	return "\n\n".join(parts)


func _process(_delta: float) -> void:
	if _stdio == null:
		set_process(false)
		return
	_read_pipe(_stdio, true)
	_read_pipe(_stderr, false)
	_drain_lines()
	if not OS.is_process_running(_pid):
		# Final drain after exit.
		_read_pipe(_stdio, true)
		_read_pipe(_stderr, false)
		_drain_lines(true)
		var code := OS.get_process_exit_code(_pid)
		_pid = -1
		_stdio = null
		_stderr = null
		set_process(false)
		if not busy:
			return
		if not _error_result.is_empty():
			_fail(_error_with_hint(_error_result))
			return
		if _text.strip_edges().is_empty() and (code != 0 or not _err_text.strip_edges().is_empty()):
			var err := _err_text.strip_edges()
			if err.is_empty():
				err = "exited with code %d" % code
			_fail(_error_with_hint("%s: %s" % [exe, err.left(1500)]))
			return
		_finish({"text": _text, "tool_calls": [], "stop_reason": "end_turn", "raw": null})


func _read_pipe(f: FileAccess, is_out: bool) -> void:
	if f == null:
		return
	for _i in 64:
		var chunk := f.get_buffer(8192)
		if chunk.is_empty():
			return
		if is_out:
			_out_buf.append_array(chunk)
		else:
			_err_text += chunk.get_string_from_utf8()


func _drain_lines(flush: bool = false) -> void:
	while true:
		var idx := _out_buf.find(10)
		if idx == -1:
			if flush and _out_buf.size() > 0:
				_handle_line(_out_buf.get_string_from_utf8())
				_out_buf.clear()
			return
		var line := _out_buf.slice(0, idx).get_string_from_utf8().strip_edges()
		_out_buf = _out_buf.slice(idx + 1)
		if not line.is_empty():
			_handle_line(line)


func _emit_text(t: String) -> void:
	if t.is_empty():
		return
	_text += t
	text_delta.emit(t)


static func _strip_ansi(s: String) -> String:
	var re := RegEx.create_from_string("\\x1b\\[[0-9;?]*[A-Za-z]")
	return re.sub(s, "", true)


func _handle_line(line: String) -> void:
	line = _strip_ansi(line)
	var ev: Variant = JSON.parse_string(line)
	if not ev is Dictionary:
		# Plain text output (older CLI versions, or non-JSON modes).
		_emit_text(line + "\n")
		return
	match cli:
		"claude": _handle_claude(ev)
		"codex": _handle_codex(ev)
		"gemini": _handle_gemini(ev)


func _handle_claude(ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"system":
			if ev.get("session_id") is String:
				_session_id = ev.session_id
			status_changed.emit("Claude Code is working…")
		"stream_event":
			var e: Dictionary = ev.get("event", {})
			if str(e.get("type", "")) == "content_block_delta":
				var d: Dictionary = e.get("delta", {})
				if str(d.get("type", "")) == "text_delta":
					_emit_text(str(d.get("text", "")))
			elif str(e.get("type", "")) == "content_block_start":
				var cb: Dictionary = e.get("content_block", {})
				if str(cb.get("type", "")) == "tool_use":
					status_changed.emit("Using %s…" % cb.get("name", "tool"))
				elif str(cb.get("type", "")) == "text" and not _text.is_empty() and not _text.ends_with("\n"):
					_emit_text("\n\n")
		"assistant":
			var msg: Dictionary = ev.get("message", {})
			for b: Variant in msg.get("content", []):
				if b is Dictionary and str(b.get("type", "")) == "tool_use":
					# Editor MCP calls already show as steps through the session.
					if not str(b.get("name", "")).begins_with("mcp__godot__"):
						activity.emit(str(b.get("name", "tool")), _summarize_input(b.get("input", {})))
		"user":
			var msg2: Dictionary = ev.get("message", {})
			for b: Variant in msg2.get("content", []):
				if b is Dictionary and str(b.get("type", "")) == "tool_result" and bool(b.get("is_error", false)):
					var c: Variant = b.get("content", "")
					activity.emit("error", str(c).left(300))
		"rate_limit_event":
			_report_claude_limit(ev.get("rate_limit_info", {}))
		"result":
			_got_result = true
			if ev.get("session_id") is String:
				_session_id = ev.session_id
			_report_claude_result(ev)
			if bool(ev.get("is_error", false)):
				_error_result = "Claude Code: %s" % str(ev.get("result", ev.get("subtype", "error")))
			elif _text.strip_edges().is_empty() and ev.get("result") is String:
				_emit_text(ev.result)
			var denials: Variant = ev.get("permission_denials")
			if denials is Array and not (denials as Array).is_empty():
				activity.emit("denied", "%d action(s) were not allowed." % (denials as Array).size() if not mcp_config.is_empty() else "%d action(s) needed permission. Turn on the editor MCP server in Settings to approve them here, or switch approval to Auto or Full." % (denials as Array).size())


func _handle_codex(ev: Dictionary) -> void:
	var t := str(ev.get("type", ""))
	if t == "thread.started" and ev.get("thread_id") is String:
		_session_id = ev.thread_id
		status_changed.emit("Codex is working…")
		return
	var item: Variant = ev.get("item")
	if item is Dictionary:
		var it := str(item.get("type", item.get("item_type", "")))
		if t == "item.started" and it == "command_execution":
			activity.emit("command", str(item.get("command", "")))
		elif t == "item.completed":
			match it:
				"agent_message", "assistant_message":
					if not _text.is_empty():
						_emit_text("\n\n")
					_emit_text(str(item.get("text", "")))
				"file_change":
					for ch: Variant in item.get("changes", []):
						if ch is Dictionary:
							activity.emit("edit", "%s %s" % [ch.get("kind", ""), ch.get("path", "")])
				"reasoning":
					status_changed.emit("Codex is thinking…")
		return
	if t == "turn.completed" and ev.get("usage") is Dictionary:
		var cu: Dictionary = ev.usage
		usage_reported.emit({"input": int(cu.get("input_tokens", 0)), "output": int(cu.get("output_tokens", 0)), "cached": int(cu.get("cached_input_tokens", 0))})
		return
	if t == "error" or t == "turn.failed":
		var e: Variant = ev.get("error", ev.get("message", ""))
		activity.emit("error", str(e.get("message", e) if e is Dictionary else e))
		return
	# Older codex JSON: {"msg": {"type": "agent_message", "message": "..."}}
	var msg: Variant = ev.get("msg")
	if msg is Dictionary:
		match str(msg.get("type", "")):
			"agent_message":
				_emit_text(str(msg.get("message", "")))
			"exec_command_begin":
				activity.emit("command", str(msg.get("command", "")))


func _handle_gemini(ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"init":
			if ev.get("session_id") is String:
				_session_id = ev.session_id
			status_changed.emit("Gemini is working…")
		"message":
			if str(ev.get("role", "")) == "assistant":
				_emit_text(str(ev.get("content", "")))
		"tool_use":
			activity.emit(str(ev.get("tool_name", "tool")), _summarize_input(ev.get("parameters", {})))
		"error":
			activity.emit("error", str(ev.get("message", "")))
		"result":
			_got_result = true
			var st: Variant = ev.get("stats")
			if st is Dictionary:
				usage_reported.emit({"input": int(st.get("input_tokens", st.get("prompt_tokens", 0))), "output": int(st.get("output_tokens", st.get("candidates_tokens", 0))), "cached": int(st.get("cached", 0))})
			if _text.is_empty() and ev.get("response") is String:
				_emit_text(ev.response)


func _report_claude_result(ev: Dictionary) -> void:
	var u := {}
	var mu: Variant = ev.get("modelUsage")
	if mu is Dictionary and not (mu as Dictionary).is_empty():
		# Main model = the one with the largest input.
		var best: Dictionary = {}
		for k: Variant in mu:
			var m: Variant = mu[k]
			if m is Dictionary and int(m.get("inputTokens", 0)) + int(m.get("cacheReadInputTokens", 0)) >= int(best.get("inputTokens", 0)) + int(best.get("cacheReadInputTokens", 0)):
				best = m
		u["context_window"] = int(best.get("contextWindow", 0))
	var us: Variant = ev.get("usage")
	if us is Dictionary:
		var cached := int(us.get("cache_read_input_tokens", 0))
		u["input"] = int(us.get("input_tokens", 0)) + cached + int(us.get("cache_creation_input_tokens", 0))
		u["output"] = int(us.get("output_tokens", 0))
		u["cached"] = cached
	if ev.has("total_cost_usd"):
		u["cost"] = float(ev.total_cost_usd)
	if not u.is_empty():
		usage_reported.emit(u)


## Claude Code subscription windows (5-hour and weekly).
func _report_claude_limit(info: Variant) -> void:
	if not info is Dictionary:
		return
	var list: Array = []
	var names := {"five_hour": "5-hour limit", "seven_day": "Weekly limit"}
	var windows: Variant = info.get("unifiedWindows")
	if windows is Dictionary:
		for k: String in names:
			var w: Variant = windows.get(k)
			if w is Dictionary:
				list.append({"name": names[k], "used": _fraction(w.get("utilization", 0)), "resets_at": int(w.get("resetsAt", 0))})
	if list.is_empty() and info.has("utilization"):
		list.append({"name": "Plan limit", "used": _fraction(info.utilization), "resets_at": int(info.get("resetsAt", 0))})
	if list.is_empty():
		return
	var worst := 0.0
	for w: Dictionary in list:
		worst = maxf(worst, w.used)
	if str(info.get("status", "")) == "rejected":
		worst = 1.0
	usage_reported.emit({"limit": {"used": worst, "windows": list}})


## Accepts 0..1 or 0..100.
static func _fraction(v: Variant) -> float:
	var f := float(v)
	return clampf(f / 100.0 if f > 1.0 else f, 0.0, 1.0)


func _error_with_hint(msg: String) -> String:
	var low := msg.to_lower()
	if low.contains("auth") or low.contains("login") or low.contains("log in") or low.contains("api key") or low.contains("credential"):
		msg += "\n\nThe CLI is not logged in. Open a terminal, run '%s' once and log in, then press Retry." % exe
	elif low.contains("not recognized") or low.contains("not found") or low.contains("no such file"):
		msg += "\n\nInstall the CLI and make sure it is on PATH, or set its full path in AI Dash settings."
	return msg


static func _summarize_input(input: Variant) -> String:
	if input is Dictionary:
		for k: String in ["file_path", "path", "command", "pattern", "query", "url"]:
			if input.has(k):
				return str(input[k]).left(160)
		return JSON.stringify(input).left(160)
	return str(input).left(160)


static func _write_file(path: String, content: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(content)
		f.close()
