@tool
extends "res://addons/ia_dash/providers/provider.gd"
## Any OpenAI-compatible Chat Completions API: OpenAI, Gemini (OpenAI endpoint),
## OpenRouter, Ollama, LM Studio, vLLM, LiteLLM...

const SSE := preload("res://addons/ia_dash/providers/sse_stream.gd")
const Attachments := preload("res://addons/ia_dash/core/attachments.gd")

var api_key := ""
var base_url := "https://api.openai.com/v1"
var extra_headers := PackedStringArray()

var _stream: SSE
var _text := ""
var _calls: Dictionary = {}   # index -> {id, name, arguments, extra}
var _finish_reason := ""
var _usage: Dictionary = {}


func _ready() -> void:
	_stream = SSE.new()
	add_child(_stream)
	_stream.sse_event.connect(_on_event)
	_stream.finished.connect(_on_finished)
	_stream.failed.connect(func(msg: String, _code: int, _body: String) -> void: _fail(msg))


func start_turn(system: String, messages: Array, tools: Array) -> void:
	busy = true
	_text = ""
	_calls.clear()
	_finish_reason = ""
	_usage = {}
	if model.is_empty():
		_fail("No model selected. Pick one in the model box or use 'Fetch models' in settings.")
		return
	var body := {
		"model": model,
		"stream": true,
		"stream_options": {"include_usage": true},
		"messages": _convert(system, messages),
	}
	if not tools.is_empty():
		var defs: Array = []
		for t: Dictionary in tools:
			defs.append({"type": "function", "function": {"name": t.name, "description": t.description, "parameters": t.schema}})
		body["tools"] = defs
	var headers := PackedStringArray(["Content-Type: application/json", "Accept: text/event-stream"])
	if not api_key.is_empty():
		headers.append("Authorization: Bearer " + api_key)
	headers.append_array(extra_headers)
	status_changed.emit("Thinking…")
	_stream.start(base_url.trim_suffix("/") + "/chat/completions", headers, JSON.stringify(body))


func _report() -> void:
	var u := {}
	if not _usage.is_empty():
		u["input"] = int(_usage.get("prompt_tokens", 0))
		u["output"] = int(_usage.get("completion_tokens", 0))
		var details: Variant = _usage.get("prompt_tokens_details")
		if details is Dictionary:
			u["cached"] = int(details.get("cached_tokens", 0))
		if _usage.has("cost"):  # OpenRouter reports the real cost
			u["cost"] = float(_usage.cost)
	var h: Dictionary = _stream.response_headers
	var limit := float(h.get("x-ratelimit-limit-tokens", "0"))
	if limit > 0.0:
		var left := float(h.get("x-ratelimit-remaining-tokens", "0"))
		var reset := str(h.get("x-ratelimit-reset-tokens", ""))
		var used := clampf(1.0 - left / limit, 0.0, 1.0)
		u["limit"] = {"used": used, "windows": [{"name": "Rate limit", "used": used, "resets_in": reset}]}
	if not u.is_empty():
		usage_reported.emit(u)


func cancel() -> void:
	_stream.cancel()
	busy = false


func _convert(system: String, messages: Array) -> Array:
	var out: Array = [{"role": "system", "content": system}]
	# Tool messages can only hold text: images they produced go in a user
	# message right after the run of tool results.
	var tool_images: Array = []
	for m: Dictionary in messages:
		if m.role != "tool" and not tool_images.is_empty():
			out.append({"role": "user", "content": tool_images})
			tool_images = []
		match m.role:
			"user":
				var imgs := Attachments.images(m)
				if imgs.is_empty():
					out.append({"role": "user", "content": m.text})
				else:
					var parts: Array = [{"type": "text", "text": m.text}]
					for img in imgs:
						var enc := Attachments.encode(img)
						if not enc.is_empty():
							parts.append({"type": "image_url", "image_url": {"url": "data:%s;base64,%s" % [enc.mime, enc.data]}})
					out.append({"role": "user", "content": parts})
			"assistant":
				var msg := {"role": "assistant", "content": m.get("text", "")}
				var calls: Array = []
				var raw: Variant = m.get("raw")
				var raw_calls: Array = raw if (m.get("provider", "") == provider_id and raw is Array) else []
				var i := 0
				for tc: Dictionary in m.get("tool_calls", []):
					var call := {"id": tc.id, "type": "function", "function": {"name": tc.name, "arguments": JSON.stringify(tc.args)}}
					# Echo provider extras (e.g. Gemini thought signatures).
					if i < raw_calls.size() and raw_calls[i] is Dictionary and (raw_calls[i] as Dictionary).has("extra_content"):
						call["extra_content"] = raw_calls[i].extra_content
					calls.append(call)
					i += 1
				if not calls.is_empty():
					msg["tool_calls"] = calls
				out.append(msg)
			"tool":
				out.append({"role": "tool", "tool_call_id": m.tool_call_id, "content": m.content})
				if not str(m.get("image", "")).is_empty() and FileAccess.file_exists(str(m.image)):
					var enc := Attachments.encode({"path": str(m.image)})
					if not enc.is_empty():
						if tool_images.is_empty():
							tool_images.append({"type": "text", "text": "Images produced by the tools above:"})
						tool_images.append({"type": "image_url", "image_url": {"url": "data:%s;base64,%s" % [enc.mime, enc.data]}})
	if not tool_images.is_empty():
		out.append({"role": "user", "content": tool_images})
	return out


func _on_event(_event_name: String, data: String) -> void:
	if data == "[DONE]":
		return
	var ev: Variant = JSON.parse_string(data)
	if not ev is Dictionary:
		return
	if ev.has("error"):
		var e: Variant = ev.error
		_stream.cancel()
		_fail("API error: %s" % (e.get("message", str(e)) if e is Dictionary else str(e)))
		return
	if ev.get("usage") is Dictionary:
		_usage = ev.usage
	var choices: Array = ev.get("choices", [])
	if choices.is_empty():
		return
	var choice: Dictionary = choices[0]
	var delta: Dictionary = choice.get("delta", {}) if choice.get("delta") is Dictionary else {}
	var content: Variant = delta.get("content")
	if content is String and not (content as String).is_empty():
		_text += content
		text_delta.emit(content)
	var tcs: Variant = delta.get("tool_calls")
	if tcs is Array:
		for tc: Dictionary in tcs:
			var idx := int(tc.get("index", _calls.size()))
			if not _calls.has(idx):
				_calls[idx] = {"id": "", "name": "", "arguments": "", "extra": null}
			var c: Dictionary = _calls[idx]
			if tc.get("id") is String and not str(tc.id).is_empty():
				c.id = tc.id
			var fn: Variant = tc.get("function")
			if fn is Dictionary:
				if fn.get("name") is String and not str(fn.name).is_empty():
					c.name = fn.name
					status_changed.emit("Preparing %s…" % c.name)
				if fn.get("arguments") is String:
					c.arguments += fn.arguments
			if tc.has("extra_content"):
				c.extra = tc.extra_content
	var fr: Variant = choice.get("finish_reason")
	if fr is String:
		_finish_reason = fr


func _on_finished() -> void:
	if not busy:
		return
	_report()
	var tool_calls: Array = []
	var raw: Array = []
	var keys := _calls.keys()
	keys.sort()
	for k: int in keys:
		var c: Dictionary = _calls[k]
		var parsed: Variant = JSON.parse_string(c.arguments) if not str(c.arguments).strip_edges().is_empty() else {}
		var id := str(c.id) if not str(c.id).is_empty() else "call_%d_%d" % [Time.get_ticks_msec(), k]
		tool_calls.append({"id": id, "name": c.name, "args": parsed if parsed is Dictionary else {}, "invalid": not parsed is Dictionary})
		var r := {}
		if c.extra != null:
			r["extra_content"] = c.extra
		raw.append(r)
	var text := _text
	if _finish_reason == "length":
		text += "\n\n_Response hit the max token limit._"
	_finish({"text": text, "tool_calls": tool_calls, "stop_reason": _finish_reason, "raw": raw})
