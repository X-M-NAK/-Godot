@tool
extends Node
## Local MCP server (Streamable HTTP, JSON responses) so agent CLIs such as
## Claude Code, and any other MCP client, can work in the Godot editor:
## scene tree, nodes, signals, scenes, running the game and reading its output.
##
## Listens on 127.0.0.1 only and requires "Authorization: Bearer <token>".
## Tool calls go through the chat session, so approvals show up in the dock.

const Settings := preload("res://addons/ia_dash/core/settings.gd")

## Protocol versions this server speaks, newest first.
const VERSIONS := ["2025-11-25", "2025-06-18", "2025-03-26", "2024-11-05"]

## Claude Code calls this (--permission-prompt-tool) instead of asking in a
## terminal, so its edits and commands get an approval card in the dock.
const PERMISSION_TOOL := "approve_action"

## Tools not offered over MCP: agents have their own file tools.
const HIDDEN := ["list_files", "read_file", "search_files", "write_file", "edit_file", "delete_file"]

const SERVER_NAME := "godot"
const MAX_BODY := 4 * 1024 * 1024

signal state_changed

## The chat session that runs tool calls (set by the dock).
var session: Node
var port := 0
var last_error := ""

var _tcp: TCPServer
var _token := ""
var _seq := 0


# The editor re-parents docks (moving slots, layout load), which takes this node
# out of the tree and back; follow that instead of starting only once.
func _enter_tree() -> void:
	if not running():
		restart.call_deferred()


func _exit_tree() -> void:
	stop()


func running() -> bool:
	return _tcp != null and _tcp.is_listening()


func url() -> String:
	return "http://127.0.0.1:%d/mcp" % port


func token() -> String:
	return _token


func restart() -> void:
	stop()
	last_error = ""
	if not bool(Settings.get_value("mcp_enabled")):
		state_changed.emit()
		return
	_token = Settings.mcp_token()
	var base := int(Settings.get_value("mcp_port"))
	_tcp = TCPServer.new()
	for p in range(base, base + 10):
		if _tcp.listen(p, "127.0.0.1") == OK:
			port = p
			break
	if not _tcp.is_listening():
		last_error = "Ports %d-%d are busy." % [base, base + 9]
		_tcp = null
	state_changed.emit()


func stop() -> void:
	if _tcp:
		_tcp.stop()
	_tcp = null
	port = 0


## Writes the config file Claude Code reads with --mcp-config. Returns its path.
func write_claude_config() -> String:
	var path := "res://.godot/ia_dash/mcp.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var cfg := {"mcpServers": {SERVER_NAME: {"type": "http", "url": url(), "headers": {"Authorization": "Bearer " + _token}}}}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(cfg, "  "))
	f.close()
	return ProjectSettings.globalize_path(path)


## Command to add this server to Claude Code outside the dock.
func claude_add_command() -> String:
	return "claude mcp add --transport http %s %s --header \"Authorization: Bearer %s\"" % [SERVER_NAME, url(), _token]


func _process(_delta: float) -> void:
	if _tcp == null:
		return
	while _tcp.is_connection_available():
		_handle(_tcp.take_connection())


# --- HTTP ---------------------------------------------------------------------

func _handle(peer: StreamPeerTCP) -> void:
	var buf := PackedByteArray()
	var head_end := -1
	var start := Time.get_ticks_msec()
	# Read headers.
	while head_end == -1:
		if not await _read_more(peer, buf, start):
			peer.disconnect_from_host()
			return
		head_end = _find_header_end(buf)
	var head := buf.slice(0, head_end).get_string_from_utf8()
	var lines := head.split("\r\n")
	var first := lines[0].split(" ")
	if first.size() < 2:
		_reply(peer, 400, "", {})
		return
	var method := first[0]
	var target := first[1]
	var headers := {}
	for i in range(1, lines.size()):
		var c := lines[i].find(":")
		if c > 0:
			headers[lines[i].left(c).strip_edges().to_lower()] = lines[i].substr(c + 1).strip_edges()
	var length := int(headers.get("content-length", "0"))
	if length > MAX_BODY:
		_reply(peer, 413, "", {})
		return
	var body := buf.slice(head_end + 4)
	while body.size() < length:
		var more := PackedByteArray()
		if not await _read_more(peer, more, start):
			peer.disconnect_from_host()
			return
		body.append_array(more)

	# DNS-rebinding guard: browsers send Origin; only local pages may talk to us.
	var origin := str(headers.get("origin", ""))
	if not origin.is_empty() and not (origin.contains("://127.0.0.1") or origin.contains("://localhost")):
		_reply(peer, 403, "", {})
		return
	if target.get_slice("?", 0) != "/mcp":
		_reply(peer, 404, "", {})
		return
	if str(headers.get("authorization", "")) != "Bearer " + _token:
		_reply(peer, 401, JSON.stringify(_rpc_error(null, -32001, "Missing or wrong token.")), {"WWW-Authenticate": "Bearer"})
		return
	match method:
		"POST":
			pass
		"DELETE":
			_reply(peer, 200, "", {})
			return
		_:
			# No server-to-client stream: GET is not offered.
			_reply(peer, 405, "", {"Allow": "POST, DELETE"})
			return

	var msg: Variant = JSON.parse_string(body.get_string_from_utf8())
	if msg is Array:
		var out: Array = []
		for m: Variant in msg:
			var r: Variant = await _dispatch(m, peer)
			if r != null:
				out.append(r)
		_send_json(peer, out if not out.is_empty() else null)
	elif msg is Dictionary:
		_send_json(peer, await _dispatch(msg, peer))
	else:
		_reply(peer, 400, JSON.stringify(_rpc_error(null, -32700, "Parse error")), {})


func _read_more(peer: StreamPeerTCP, buf: PackedByteArray, start: int) -> bool:
	while true:
		peer.poll()
		var st := peer.get_status()
		if st != StreamPeerTCP.STATUS_CONNECTED:
			return false
		var n := peer.get_available_bytes()
		if n > 0:
			var r := peer.get_data(n)
			if r[0] == OK:
				buf.append_array(r[1])
			return true
		if Time.get_ticks_msec() - start > 10000:
			return false
		await get_tree().process_frame
	return false


func _find_header_end(buf: PackedByteArray) -> int:
	for i in range(0, buf.size() - 3):
		if buf[i] == 13 and buf[i + 1] == 10 and buf[i + 2] == 13 and buf[i + 3] == 10:
			return i
	return -1


func _send_json(peer: StreamPeerTCP, data: Variant) -> void:
	if data == null:
		_reply(peer, 202, "", {})
	else:
		_reply(peer, 200, JSON.stringify(data), {"Content-Type": "application/json"})


func _reply(peer: StreamPeerTCP, code: int, body: String, extra: Dictionary) -> void:
	var reason := {200: "OK", 202: "Accepted", 400: "Bad Request", 401: "Unauthorized", 403: "Forbidden", 404: "Not Found", 405: "Method Not Allowed", 413: "Payload Too Large"}
	var bytes := body.to_utf8_buffer()
	var h := "HTTP/1.1 %d %s\r\nContent-Length: %d\r\nConnection: close\r\n" % [code, reason.get(code, ""), bytes.size()]
	if not extra.has("Content-Type") and not body.is_empty():
		h += "Content-Type: application/json\r\n"
	for k: String in extra:
		h += "%s: %s\r\n" % [k, extra[k]]
	peer.put_data((h + "\r\n").to_utf8_buffer())
	if bytes.size() > 0:
		peer.put_data(bytes)
	peer.disconnect_from_host()


# --- JSON-RPC / MCP -----------------------------------------------------------

## Returns the response object, or null for notifications.
func _dispatch(m: Variant, peer: StreamPeerTCP) -> Variant:
	if not m is Dictionary or str(m.get("jsonrpc", "")) != "2.0":
		return _rpc_error(null, -32600, "Invalid request")
	var id: Variant = m.get("id")
	if id is float and is_equal_approx(id, roundf(id)):
		id = int(id)
	var method := str(m.get("method", ""))
	var params: Dictionary = m.get("params", {}) if m.get("params") is Dictionary else {}
	if id == null:
		return null  # notification (e.g. notifications/initialized) or a client response
	match method:
		"initialize":
			var want := str(params.get("protocolVersion", ""))
			return _rpc_result(id, {
				"protocolVersion": want if VERSIONS.has(want) else VERSIONS[0],
				"capabilities": {"tools": {"listChanged": false}},
				"serverInfo": {"name": "ia-dash-godot", "title": "Godot editor (AI Dash)", "version": "0.0.1"},
				"instructions": "Tools that act inside the running Godot %s editor: inspect and change the open scene (nodes, properties, signals, instances), create and save scenes, run the game and read its output, look up engine docs and project guides. Use your own file tools for scripts. Changes may wait for the user's approval in the AI Dash dock." % Engine.get_version_info().string,
			})
		"ping":
			return _rpc_result(id, {})
		"tools/list":
			return _rpc_result(id, {"tools": _tool_list()})
		"tools/call":
			return _rpc_result(id, await _call_tool(params, peer))
	return _rpc_error(id, -32601, "Method not found: " + method)


func _tool_list() -> Array:
	var out: Array = []
	if session == null:
		return out
	out.append({
		"name": PERMISSION_TOOL,
		"description": "Internal to AI Dash: asks the user to allow one of your own actions. Called automatically; never call it yourself.",
		"inputSchema": {"type": "object", "properties": {"tool_name": {"type": "string"}, "input": {"type": "object"}, "tool_use_id": {"type": "string"}}, "required": ["tool_name", "input"]},
	})
	for d: Dictionary in session.tools.definitions():
		if HIDDEN.has(d.name):
			continue
		out.append({
			"name": d.name,
			"description": d.description,
			"inputSchema": d.schema,
			"annotations": {"readOnlyHint": session.tools.is_read_only(d.name)},
		})
	return out


func _call_tool(params: Dictionary, peer: StreamPeerTCP) -> Dictionary:
	var name := str(params.get("name", ""))
	var args: Variant = params.get("arguments", {})
	if session == null:
		return _tool_text("AI Dash is not ready.", true)
	_seq += 1
	var call := {"id": "mcp_%d_%d" % [Time.get_ticks_msec(), _seq], "name": name, "args": args if args is Dictionary else {}}
	var job: Callable
	if name == PERMISSION_TOOL:
		job = _permission.bind(call.args, call.id)
	else:
		var known := false
		for d: Dictionary in session.tools.definitions():
			if d.name == name and not HIDDEN.has(name):
				known = true
		if not known:
			return _tool_text("Unknown tool '%s'." % name, true)
		job = session.run_tool_call.bind(call)
	# Run the call, but give up on it if the client hangs up while it waits
	# for approval, so no orphan card stays in the dock.
	var box := {"done": false, "result": {}}
	var runner := func() -> void:
		box.result = await job.call()
		box.done = true
	runner.call()
	while not box.done:
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			session.resolve_approval(call.id, false)
		await get_tree().process_frame
	var result: Dictionary = box.result
	var out := _tool_text(str(result.get("content", "")), not bool(result.get("ok", false)))
	if not str(result.get("image", "")).is_empty() and FileAccess.file_exists(str(result.image)):
		var bytes := FileAccess.get_file_as_bytes(str(result.image))
		(out.content as Array).append({"type": "image", "data": Marshalls.raw_to_base64(bytes), "mimeType": "image/png"})
	return out


## Answers Claude Code's permission prompt. Returns a tool result whose text
## is {"behavior": "allow", "updatedInput": ...} or {"behavior": "deny", "message": ...}.
func _permission(args: Dictionary, id: String) -> Dictionary:
	var tool := str(args.get("tool_name", ""))
	var input: Dictionary = args.get("input", {}) if args.get("input") is Dictionary else {}
	var key := "claude:" + tool
	var call := {"id": id, "name": key, "args": input}
	var allow := JSON.stringify({"behavior": "allow", "updatedInput": input})
	if session.approval_mode == Settings.APPROVAL_FULL or Settings.always_allowed().has(key):
		return {"ok": true, "content": allow}
	var p := _claude_preview(tool, input)
	var decision: Dictionary = await session.ask_approval(call, p, p.get("reasons", []))
	if decision.approved:
		if decision.get("always", false):
			Settings.add_always_allowed(key)
		session.tool_finished.emit(call, {"ok": true, "content": "Allowed. Claude Code carries it out."})
		return {"ok": true, "content": allow}
	var why := "The user declined this action. Ask what they would prefer instead." if decision.get("reason", "") != "stopped" else "Stopped by the user."
	session.tool_finished.emit(call, {"ok": false, "content": why, "denied": true})
	return {"ok": true, "content": JSON.stringify({"behavior": "deny", "message": why})}


## Approval card data for one of Claude Code's own tools.
func _claude_preview(tool: String, input: Dictionary) -> Dictionary:
	var t = session.tools
	var abs_path := str(input.get("file_path", input.get("notebook_path", ""))).replace("\\", "/")
	var path: String = t._norm(abs_path) if not abs_path.is_empty() else ""
	var old := FileAccess.get_file_as_string(abs_path) if not abs_path.is_empty() and FileAccess.file_exists(abs_path) else ""
	match tool:
		"Edit", "MultiEdit":
			var edits: Array = input.get("edits", []) if tool == "MultiEdit" else [input]
			var after := old
			for e: Variant in edits:
				if e is Dictionary:
					var o := str(e.get("old_string", ""))
					var n := str(e.get("new_string", ""))
					after = after.replace(o, n) if bool(e.get("replace_all", false)) else _replace_once(after, o, n)
			return {"title": "Edit %s" % path, "diff": t.unified_diff(old, after), "reasons": t.risk_reasons("edit_file", {"path": path, "old_text": old, "new_text": after})}
		"Write":
			var content := str(input.get("content", ""))
			var exists := FileAccess.file_exists(abs_path)
			return {"title": ("Overwrite %s" if exists else "Create %s") % path, "diff": t.unified_diff(old, content), "reasons": t.risk_reasons("write_file", {"path": path, "content": content})}
		"Bash", "PowerShell":
			return {"title": "Run a command", "diff": str(input.get("command", "")), "reasons": ["runs a command on this computer"] + ([str(input.description)] if input.has("description") else [])}
	return {"title": "%s %s" % [tool, path], "diff": JSON.stringify(input, "  "), "reasons": []}


func _replace_once(text: String, old: String, new: String) -> String:
	var i := text.find(old)
	return text if i == -1 or old.is_empty() else text.substr(0, i) + new + text.substr(i + old.length())


func _tool_text(text: String, is_error: bool) -> Dictionary:
	return {"content": [{"type": "text", "text": text}], "isError": is_error}


func _rpc_result(id: Variant, result: Variant) -> Dictionary:
	return {"jsonrpc": "2.0", "id": id, "result": result}


func _rpc_error(id: Variant, code: int, message: String) -> Dictionary:
	return {"jsonrpc": "2.0", "id": id, "error": {"code": code, "message": message}}
