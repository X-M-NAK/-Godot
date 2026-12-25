@tool
extends Node
## Base class for AI providers.
##
## Conversation messages use a provider-neutral format:
##   {role: "user", text: String}
##   {role: "assistant", text: String, tool_calls: [{id, name, args: Dictionary}], raw: Variant}
##   {role: "tool", tool_call_id: String, name: String, content: String, is_error: bool}
## "raw" keeps provider-specific data (e.g. Claude thinking blocks) that must be
## sent back unchanged on the next request to the same provider.
##
## A turn ends with turn_finished({text, tool_calls, stop_reason, raw, provider}).

signal text_delta(text: String)
signal status_changed(text: String)
signal turn_finished(result: Dictionary)
signal failed(message: String)
signal activity(kind: String, detail: String)  ## CLI agents report their own tool use here
## Token use and limits for one request (any key may be missing):
##   {input, output, cached: int, cost: float, context_window: int,
##    limit: {label: String, used: float 0..1, resets_at: int (unix), detail: String}}
## "input" counts the whole prompt, including cached tokens.
signal usage_reported(usage: Dictionary)

var provider_id := ""
var model := ""
var busy := false


## True if the plugin should run its own tools for this provider.
## CLI agents bring their own tools, so they return false.
func supports_tools() -> bool:
	return true


func start_turn(_system: String, _messages: Array, _tools: Array) -> void:
	push_error("start_turn not implemented")


func cancel() -> void:
	busy = false


## Starts a fresh conversation (drops any server-side session).
func reset() -> void:
	pass


func _finish(result: Dictionary) -> void:
	busy = false
	result["provider"] = provider_id
	turn_finished.emit(result)


## Parses an RFC 3339 time ("2026-12-12T23:14:00Z") to unix seconds, or 0.
static func iso_to_unix(text: String) -> int:
	if text.is_empty():
		return 0
	var t := text.strip_edges().trim_suffix("Z")
	var dot := t.find(".")
	if dot != -1:
		t = t.left(dot)
	var plus := t.rfind("+")
	if plus > 10:
		t = t.left(plus)
	return Time.get_unix_time_from_datetime_string(t)


func _fail(message: String) -> void:
	busy = false
	failed.emit(message)
