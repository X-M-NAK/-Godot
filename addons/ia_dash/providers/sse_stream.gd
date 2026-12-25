@tool
extends Node
## Streams an HTTP POST response line by line (Server-Sent Events).
##
## HTTPRequest only returns the body at the end, so this drives HTTPClient
## directly and polls it from _process, keeping the editor responsive.

signal sse_event(event_name: String, data: String)
signal finished
signal failed(message: String, status_code: int, body: String)

const TIMEOUT_CONNECT_MSEC := 20000
const TIMEOUT_IDLE_MSEC := 300000

var _client: HTTPClient
var _path := ""
var _headers := PackedStringArray()
var _body := ""
var _state := 0  # 0 idle, 1 connecting, 2 requesting, 3 body, 4 done
var _buffer := PackedByteArray()
var _event_name := ""
var _data_lines: Array[String] = []
var _status := 0
## Response headers, lower-case names (for rate-limit info).
var response_headers: Dictionary = {}
var _error_body := PackedByteArray()
var _last_activity := 0


func is_active() -> bool:
	return _state != 0 and _state != 4


func start(url: String, headers: PackedStringArray, body: String) -> void:
	cancel()
	var parsed := parse_url(url)
	if parsed.is_empty():
		failed.emit("Invalid URL: %s" % url, 0, "")
		return
	_client = HTTPClient.new()
	_path = parsed.path
	_headers = headers
	_body = body
	_buffer.clear()
	_error_body.clear()
	_data_lines.clear()
	_event_name = ""
	_status = 0
	var tls: TLSOptions = TLSOptions.client() if parsed.tls else null
	var err := _client.connect_to_host(parsed.host, parsed.port, tls)
	if err != OK:
		failed.emit("Could not connect to %s (%s)." % [parsed.host, error_string(err)], 0, "")
		return
	_state = 1
	_last_activity = Time.get_ticks_msec()
	set_process(true)


func cancel() -> void:
	if _client:
		_client.close()
	_client = null
	_state = 0
	set_process(false)


func _ready() -> void:
	set_process(false)


func _process(_delta: float) -> void:
	if _client == null:
		set_process(false)
		return
	_client.poll()
	var st := _client.get_status()
	var now := Time.get_ticks_msec()
	match _state:
		1:
			if st == HTTPClient.STATUS_CONNECTED:
				var err := _client.request(HTTPClient.METHOD_POST, _path, _headers, _body)
				if err != OK:
					_fail("Request failed (%s)." % error_string(err))
					return
				_state = 2
				_last_activity = now
			elif st in [HTTPClient.STATUS_CANT_CONNECT, HTTPClient.STATUS_CANT_RESOLVE, HTTPClient.STATUS_CONNECTION_ERROR, HTTPClient.STATUS_TLS_HANDSHAKE_ERROR]:
				_fail("Connection failed (%s). Check the base URL and your network." % _status_name(st))
			elif now - _last_activity > TIMEOUT_CONNECT_MSEC:
				_fail("Timed out connecting.")
		2:
			if st == HTTPClient.STATUS_BODY or (st == HTTPClient.STATUS_CONNECTED and _client.has_response()):
				_status = _client.get_response_code()
				response_headers.clear()
				var h := _client.get_response_headers_as_dictionary()
				for k: Variant in h:
					response_headers[str(k).to_lower()] = str(h[k])
				_state = 3
				_last_activity = now
			elif st in [HTTPClient.STATUS_CONNECTION_ERROR, HTTPClient.STATUS_DISCONNECTED]:
				_fail("Connection closed before a response.")
			elif now - _last_activity > TIMEOUT_IDLE_MSEC:
				_fail("Timed out waiting for a response.")
		3:
			var got_any := false
			while _client and _client.get_status() == HTTPClient.STATUS_BODY:
				var chunk := _client.read_response_body_chunk()
				if chunk.is_empty():
					break
				got_any = true
				if _status >= 400:
					_error_body.append_array(chunk)
				else:
					_buffer.append_array(chunk)
					_drain_lines()
				_client.poll()
			if got_any:
				_last_activity = now
			if _client == null:
				return
			if _client.get_status() != HTTPClient.STATUS_BODY:
				_complete()
			elif now - _last_activity > TIMEOUT_IDLE_MSEC:
				_fail("Stream stalled.")


func _drain_lines() -> void:
	while true:
		var idx := _buffer.find(10)  # '\n'
		if idx == -1:
			return
		var line := _buffer.slice(0, idx).get_string_from_utf8()
		_buffer = _buffer.slice(idx + 1)
		if line.ends_with("\r"):
			line = line.left(-1)
		_handle_line(line)


func _handle_line(line: String) -> void:
	if line.is_empty():
		if not _data_lines.is_empty():
			var data := "\n".join(_data_lines)
			_data_lines.clear()
			var ev := _event_name
			_event_name = ""
			sse_event.emit(ev, data)
		return
	if line.begins_with(":"):
		return
	if line.begins_with("event:"):
		_event_name = line.substr(6).strip_edges()
	elif line.begins_with("data:"):
		_data_lines.append(line.substr(5).strip_edges(true, false))


func _complete() -> void:
	var status := _status
	if status >= 400:
		var body := _error_body.get_string_from_utf8()
		cancel()
		_state = 4
		failed.emit(_describe_http_error(status, body), status, body)
		return
	if _buffer.size() > 0:
		_handle_line(_buffer.get_string_from_utf8())
		_buffer.clear()
	_handle_line("")
	cancel()
	_state = 4
	finished.emit()


func _fail(msg: String) -> void:
	cancel()
	_state = 4
	failed.emit(msg, _status, "")


static func _describe_http_error(status: int, body: String) -> String:
	var detail := body.strip_edges()
	var json: Variant = JSON.parse_string(body)
	if json is Dictionary:
		var e: Variant = json.get("error", json)
		if e is Dictionary:
			detail = str(e.get("message", detail))
		elif e is String:
			detail = e
	elif json is Array and not json.is_empty() and json[0] is Dictionary:
		var e2: Variant = json[0].get("error", {})
		if e2 is Dictionary:
			detail = str(e2.get("message", detail))
	var hint := ""
	match status:
		401, 403:
			hint = " Check the API key in AI Dash settings."
		404:
			hint = " Check the base URL and the model name."
		429:
			hint = " Rate limited or out of credits; wait a bit or check your plan."
		500, 502, 503, 529:
			hint = " The provider is having trouble; try again shortly."
	return "HTTP %d: %s%s" % [status, detail.left(600), hint]


static func _status_name(st: int) -> String:
	match st:
		HTTPClient.STATUS_CANT_RESOLVE: return "can't resolve host"
		HTTPClient.STATUS_CANT_CONNECT: return "can't connect"
		HTTPClient.STATUS_TLS_HANDSHAKE_ERROR: return "TLS handshake error"
	return "connection error"


## Returns {host, port, path, tls} or {} if invalid.
static func parse_url(url: String) -> Dictionary:
	var tls := false
	var rest := url
	if rest.begins_with("https://"):
		tls = true
		rest = rest.substr(8)
	elif rest.begins_with("http://"):
		rest = rest.substr(7)
	else:
		return {}
	var slash := rest.find("/")
	var host_port := rest if slash == -1 else rest.left(slash)
	var path := "/" if slash == -1 else rest.substr(slash)
	var port := 443 if tls else 80
	var colon := host_port.rfind(":")
	var host := host_port
	if colon != -1 and not host_port.ends_with("]"):
		host = host_port.left(colon)
		port = host_port.substr(colon + 1).to_int()
	if host.is_empty():
		return {}
	return {"host": host, "port": port, "path": path, "tls": tls}
