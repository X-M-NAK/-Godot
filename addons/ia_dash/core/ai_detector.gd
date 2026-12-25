@tool
extends Node
## Finds which AI providers can be used right now, without spending tokens:
## installed CLIs and their login, API keys (saved or in environment variables)
## and a running Ollama server. Runs in a background thread.

const Settings := preload("res://addons/ia_dash/core/settings.gd")

signal finished(results: Dictionary)

## Provider ids shown in onboarding, in order of recommendation.
const ORDER := ["claude_code", "anthropic", "codex", "openai", "gemini_cli", "gemini", "openrouter", "ollama"]

## Where to get each one.
const LINKS := {
	"claude_code": "https://code.claude.com/docs/en/setup",
	"codex": "https://developers.openai.com/codex/cli",
	"gemini_cli": "https://github.com/google-gemini/gemini-cli",
	"anthropic": "https://console.anthropic.com/settings/keys",
	"openai": "https://platform.openai.com/api-keys",
	"gemini": "https://aistudio.google.com/apikey",
	"openrouter": "https://openrouter.ai/keys",
	"ollama": "https://ollama.com/download",
}

## Last results: id -> {state, detail}. state is one of
## ready, login (installed, not logged in), key (needs an API key),
## missing (not installed), offline (installed, not running).
static var last: Dictionary = {}

var running := false
var _thread: Thread


func detect() -> void:
	if running:
		return
	running = true
	# Read settings on the main thread; the worker only runs processes and HTTP.
	var job := {"exes": {}, "keys": {}, "home": OS.get_environment("USERPROFILE") if OS.get_name() == "Windows" else OS.get_environment("HOME")}
	for id: String in ["claude_code", "codex", "gemini_cli"]:
		job.exes[id] = Settings.provider_value(id, "exe")
	for id: String in ["anthropic", "openai", "gemini", "openrouter"]:
		var saved := str(Settings.get_value("providers/%s/api_key" % id, "")).strip_edges()
		var env := str(Settings.provider_preset(id).get("env", ""))
		job.keys[id] = "saved" if not saved.is_empty() else (env if not env.is_empty() and not OS.get_environment(env).strip_edges().is_empty() else "")
	job["anthropic_env"] = not OS.get_environment("ANTHROPIC_API_KEY").is_empty()
	job["gemini_env"] = not OS.get_environment("GEMINI_API_KEY").is_empty()
	job["ollama_url"] = Settings.provider_value("ollama", "base_url")
	_thread = Thread.new()
	_thread.start(_work.bind(job))


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null


func _work(job: Dictionary) -> void:
	var r := {}
	# API keys
	for id: String in job.keys:
		var src: String = job.keys[id]
		if src == "saved":
			r[id] = {"state": "ready", "detail": "API key saved"}
		elif not src.is_empty():
			r[id] = {"state": "ready", "detail": "Key found in %s" % src}
		else:
			r[id] = {"state": "key", "detail": "Needs an API key"}

	# Claude Code
	var claude := _run(job.exes.claude_code, ["auth", "status", "--json"])
	if claude.code == -1:
		r["claude_code"] = {"state": "missing", "detail": "Not installed"}
	else:
		var st: Variant = JSON.parse_string(_json_part(claude.out))
		var logged := st is Dictionary and bool(st.get("loggedIn", false))
		if logged or job.anthropic_env:
			var how := str(st.get("authMethod", "")) if st is Dictionary else ""
			r["claude_code"] = {"state": "ready", "detail": "Logged in%s" % ((" (%s)" % how) if not how.is_empty() and how != "none" else "")}
		elif st is Dictionary:
			r["claude_code"] = {"state": "login", "detail": "Installed, not logged in"}
		else:
			# Older version without 'auth status': installed, login unknown.
			r["claude_code"] = {"state": "ready", "detail": "Installed"}

	# Codex
	var codex := _run(job.exes.codex, ["login", "status"])
	if codex.code == -1:
		r["codex"] = {"state": "missing", "detail": "Not installed"}
	elif codex.code == 0:
		r["codex"] = {"state": "ready", "detail": "Logged in"}
	else:
		r["codex"] = {"state": "login", "detail": "Installed, not logged in"}

	# Gemini CLI (no status command: look for its saved login)
	var gem := _run(job.exes.gemini_cli, ["--version"])
	if gem.code == -1:
		r["gemini_cli"] = {"state": "missing", "detail": "Not installed"}
	elif job.gemini_env or FileAccess.file_exists(str(job.home).path_join(".gemini/oauth_creds.json")):
		r["gemini_cli"] = {"state": "ready", "detail": "Installed"}
	else:
		r["gemini_cli"] = {"state": "login", "detail": "Installed, not logged in"}

	# Ollama
	var models := _ollama_models(str(job.ollama_url))
	if models >= 0:
		r["ollama"] = {"state": "ready" if models > 0 else "offline", "detail": ("Running, %d model%s" % [models, "" if models == 1 else "s"]) if models > 0 else "Running, no models pulled yet"}
	elif _run("ollama", ["--version"], 4000).code != -1:
		r["ollama"] = {"state": "offline", "detail": "Installed, not running"}
	else:
		r["ollama"] = {"state": "missing", "detail": "Not installed"}
	_done.call_deferred(r)


func _done(r: Dictionary) -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null
	running = false
	last = r
	finished.emit(r)


## The provider to suggest first: the first ready one in ORDER, or "".
static func recommended(results: Dictionary) -> String:
	for id: String in ORDER:
		if str(results.get(id, {}).get("state", "")) == "ready":
			return id
	return ""


## Runs a CLI with a timeout. code -1 = could not start (not installed).
static func _run(exe: String, args: Array, timeout_ms: int = 8000) -> Dictionary:
	var path := exe
	var argv := PackedStringArray(args)
	if OS.get_name() == "Windows" and not exe.to_lower().ends_with(".exe"):
		# npm-installed CLIs are .cmd shims; let cmd resolve them.
		argv = PackedStringArray(["/d", "/c", exe]) + argv
		path = "cmd.exe"
	var p := OS.execute_with_pipe(path, argv, false)
	if p.is_empty():
		return {"code": -1, "out": ""}
	var pid: int = p.pid
	var io: FileAccess = p.stdio
	var err: FileAccess = p.stderr
	var out := PackedByteArray()
	var errb := PackedByteArray()
	var start := Time.get_ticks_msec()
	while OS.is_process_running(pid):
		out.append_array(io.get_buffer(4096))
		errb.append_array(err.get_buffer(4096))
		if Time.get_ticks_msec() - start > timeout_ms:
			OS.kill(pid)
			return {"code": -2, "out": out.get_string_from_utf8()}
		OS.delay_msec(30)
	out.append_array(io.get_buffer(65536))
	errb.append_array(err.get_buffer(65536))
	var text := out.get_string_from_utf8()
	var code := OS.get_process_exit_code(pid)
	# cmd.exe reports "not recognized" with exit code 1 (9009 on some systems).
	if code == 9009 or (path == "cmd.exe" and code != 0 and text.strip_edges().is_empty() and _not_found(errb.get_string_from_utf8())):
		return {"code": -1, "out": text}
	return {"code": code, "out": text}


static func _not_found(err_text: String) -> bool:
	var e := err_text.to_lower()
	return e.contains("not recognized") or e.contains("não é reconhecido") or e.contains("not found")


static func _json_part(text: String) -> String:
	var a := text.find("{")
	var b := text.rfind("}")
	return text.substr(a, b - a + 1) if a != -1 and b > a else ""


## Number of local models, or -1 if the server does not answer.
static func _ollama_models(base_url: String) -> int:
	var root := base_url.trim_suffix("/").trim_suffix("/v1")
	var u := root.trim_prefix("http://")
	var host := u.get_slice(":", 0)
	var port := int(u.get_slice(":", 1).get_slice("/", 0)) if u.contains(":") else 80
	var c := HTTPClient.new()
	if c.connect_to_host(host, port) != OK:
		return -1
	var start := Time.get_ticks_msec()
	while c.get_status() in [HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_RESOLVING]:
		c.poll()
		if Time.get_ticks_msec() - start > 1500:
			return -1
		OS.delay_msec(20)
	if c.get_status() != HTTPClient.STATUS_CONNECTED:
		return -1
	c.request(HTTPClient.METHOD_GET, "/api/tags", [])
	while c.get_status() == HTTPClient.STATUS_REQUESTING:
		c.poll()
		if Time.get_ticks_msec() - start > 2500:
			return -1
		OS.delay_msec(20)
	if not c.has_response() or c.get_response_code() != 200:
		return -1
	var body := PackedByteArray()
	while c.get_status() == HTTPClient.STATUS_BODY:
		c.poll()
		body.append_array(c.read_response_body_chunk())
		if Time.get_ticks_msec() - start > 4000:
			break
		OS.delay_msec(5)
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if data is Dictionary and data.get("models") is Array:
		return (data.models as Array).size()
	return 0
