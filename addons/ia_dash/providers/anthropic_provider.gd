@tool
extends "res://addons/ia_dash/providers/provider.gd"
## Claude via the Anthropic Messages API (raw HTTP + SSE streaming, tool use).

const SSE := preload("res://addons/ia_dash/providers/sse_stream.gd")
const Attachments := preload("res://addons/ia_dash/core/attachments.gd")
const API_VERSION := "2026-10-21"

var api_key := ""
var base_url := "https://api.anthropic.com"
var max_tokens := 32000
var effort := ""

var _stream: SSE
var _blocks: Array = []        # content blocks being assembled (raw API shape)
var _partial_json: Dictionary = {}  # index -> accumulated tool input JSON
var _stop_reason := ""
var _usage: Dictionary = {}
var _text := ""


func _ready() -> void:
	_stream = SSE.new()
	add_child(_stream)
	_stream.sse_event.connect(_on_event)
	_stream.finished.connect(_on_finished)
	_stream.failed.connect(func(msg: String, _code: int, _body: String) -> void: _fail(msg))


func start_turn(system: String, messages: Array, tools: Array) -> void:
	if api_key.is_empty():
		_fail("No Anthropic API key. Add it in AI Dash settings (gear icon) or set ANTHROPIC_API_KEY.")
		return
	busy = true
	_blocks.clear()
	_partial_json.clear()
	_stop_reason = ""
	_usage = {}
	_text = ""
	var body := {
		"model": model,
		"max_tokens": max_tokens,
		"stream": true,
		"system": [{"type": "text", "text": system, "cache_control": {"type": "ephemeral"}}],
		"messages": _convert(messages),
	}
	if not effort.is_empty():
		body["output_config"] = {"effort": effort}
	if not tools.is_empty():
		var defs: Array = []
		for t: Dictionary in tools:
			defs.append({
				"name": t.name,
				"description": t.description,
				"input_schema": t.schema,
				"eager_input_streaming": true,
			})
		body["tools"] = defs
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"x-api-key: " + api_key,
		"anthropic-version: " + API_VERSION,
		"Accept: text/event-stream",
	])
	status_changed.emit("Thinking…")
	_stream.start(base_url.trim_suffix("/") + "/v1/messages", headers, JSON.stringify(body))


func cancel() -> void:
	_stream.cancel()
	busy = false


func _convert(messages: Array) -> Array:
	var out: Array = []
	var pending_results: Array = []
	for m: Dictionary in messages:
		match m.role:
			"user":
				if not pending_results.is_empty():
					out.append({"role": "user", "content": pending_results})
					pending_results = []
				var parts: Array = []
				for img in Attachments.images(m):
					var enc := Attachments.encode(img)
					if not enc.is_empty():
						parts.append({"type": "image", "source": {"type": "base64", "media_type": enc.mime, "data": enc.data}})
				parts.append({"type": "text", "text": m.text})
				out.append({"role": "user", "content": parts})
			"assistant":
				if not pending_results.is_empty():
					out.append({"role": "user", "content": pending_results})
					pending_results = []
				var content: Array = []
				if m.get("provider", "") == provider_id and m.get("raw") is Array and not (m.raw as Array).is_empty():
					content = m.raw  # keeps thinking blocks + signatures intact
				else:
					if not str(m.get("text", "")).is_empty():
						content.append({"type": "text", "text": m.text})
					for tc: Dictionary in m.get("tool_calls", []):
						content.append({"type": "tool_use", "id": tc.id, "name": tc.name, "input": tc.args})
				if content.is_empty():
					content.append({"type": "text", "text": "(no output)"})
				out.append({"role": "assistant", "content": content})
			"tool":
				var result_content: Variant = m.content
				if not str(m.get("image", "")).is_empty() and FileAccess.file_exists(str(m.image)):
					var enc := Attachments.encode({"path": str(m.image)})
					if not enc.is_empty():
						result_content = [
							{"type": "text", "text": str(m.content)},
							{"type": "image", "source": {"type": "base64", "media_type": enc.mime, "data": enc.data}},
						]
				pending_results.append({
					"type": "tool_result",
					"tool_use_id": m.tool_call_id,
					"content": result_content,
					"is_error": bool(m.get("is_error", false)),
				})
	if not pending_results.is_empty():
		out.append({"role": "user", "content": pending_results})
	return out


func _on_event(_event_name: String, data: String) -> void:
	var ev: Variant = JSON.parse_string(data)
	if not ev is Dictionary:
		return
	match str(ev.get("type", "")):
		"content_block_start":
			var idx := int(ev.index)
			while _blocks.size() <= idx:
				_blocks.append({})
			_blocks[idx] = (ev.content_block as Dictionary).duplicate(true)
			var bt := str(_blocks[idx].get("type", ""))
			if bt == "tool_use":
				_partial_json[idx] = ""
				status_changed.emit("Preparing %s…" % _blocks[idx].get("name", "tool"))
			elif bt == "thinking" or bt == "redacted_thinking":
				status_changed.emit("Thinking…")
		"content_block_delta":
			var idx2 := int(ev.index)
			if idx2 >= _blocks.size():
				return
			var block: Dictionary = _blocks[idx2]
			var delta: Dictionary = ev.delta
			match str(delta.get("type", "")):
				"text_delta":
					block["text"] = str(block.get("text", "")) + str(delta.text)
					_text += str(delta.text)
					text_delta.emit(str(delta.text))
				"thinking_delta":
					block["thinking"] = str(block.get("thinking", "")) + str(delta.thinking)
				"signature_delta":
					block["signature"] = str(delta.signature)
				"input_json_delta":
					_partial_json[idx2] = str(_partial_json.get(idx2, "")) + str(delta.partial_json)
				"citations_delta":
					var c: Array = block.get("citations", [])
					c.append(delta.citation)
					block["citations"] = c
		"content_block_stop":
			var idx3 := int(ev.index)
			if _partial_json.has(idx3) and idx3 < _blocks.size():
				var raw := str(_partial_json[idx3])
				var parsed: Variant = JSON.parse_string(raw) if not raw.is_empty() else {}
				if parsed is Dictionary:
					_blocks[idx3]["input"] = parsed
				else:
					_blocks[idx3]["input"] = {}
					_blocks[idx3]["_invalid_json"] = true
		"message_start":
			var msg: Variant = ev.get("message")
			if msg is Dictionary and msg.get("usage") is Dictionary:
				_usage = (msg.usage as Dictionary).duplicate()
		"message_delta":
			if ev.get("usage") is Dictionary:
				_usage.merge(ev.usage, true)
			var d: Dictionary = ev.get("delta", {})
			if d.has("stop_reason") and d.stop_reason != null:
				_stop_reason = str(d.stop_reason)
		"error":
			var e: Dictionary = ev.get("error", {})
			_stream.cancel()
			_fail("Claude API error: %s" % e.get("message", data))


func _report() -> void:
	var cached := int(_usage.get("cache_read_input_tokens", 0))
	var input := int(_usage.get("input_tokens", 0)) + cached + int(_usage.get("cache_creation_input_tokens", 0))
	var u := {"input": input, "output": int(_usage.get("output_tokens", 0)), "cached": cached, "context_window": context_window(model)}
	var h: Dictionary = _stream.response_headers
	var limit := float(h.get("anthropic-ratelimit-tokens-limit", "0"))
	if limit > 0.0:
		var left := float(h.get("anthropic-ratelimit-tokens-remaining", "0"))
		var used := clampf(1.0 - left / limit, 0.0, 1.0)
		u["limit"] = {"used": used, "windows": [{"name": "Rate limit", "used": used, "resets_at": iso_to_unix(str(h.get("anthropic-ratelimit-tokens-reset", "")))}]}
	usage_reported.emit(u)


## Context window of a Claude model, in tokens.
static func context_window(model_id: String) -> int:
	if model_id.contains("haiku-4") or model_id.contains("-3-") or model_id.contains("claude-3"):
		return 200000
	return 1000000


func _on_finished() -> void:
	if not busy:
		return
	_report()
	var tool_calls: Array = []
	var raw: Array = []
	for b: Dictionary in _blocks:
		if b.is_empty():
			continue
		var clean := b.duplicate(true)
		var invalid := bool(clean.get("_invalid_json", false))
		clean.erase("_invalid_json")
		raw.append(clean)
		if str(b.get("type", "")) == "tool_use":
			tool_calls.append({"id": b.id, "name": b.name, "args": b.get("input", {}), "invalid": invalid})
	var text := _text
	if _stop_reason == "refusal":
		text += "\n\n_The model declined this request._"
	elif _stop_reason == "max_tokens":
		text += "\n\n_Response hit the max token limit._"
	_finish({"text": text, "tool_calls": tool_calls, "stop_reason": _stop_reason, "raw": raw})
