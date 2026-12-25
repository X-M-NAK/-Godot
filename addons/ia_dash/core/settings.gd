@tool
extends RefCounted
## Settings for AI Dash.
##
## Everything user-specific (API keys, preferred provider, dock position) lives in
## EditorSettings, which is stored in the user's editor config folder, never in the
## project. That keeps secrets out of version control. Per-project choices
## (always-allowed tools) use EditorSettings project metadata, stored in
## .godot/editor, which is git-ignored by default.

const PREFIX := "ia_dash/"
const META_SECTION := "ia_dash"

## Provider presets. "kind" selects the implementation:
## - anthropic: Claude Messages API
## - openai: any OpenAI-compatible Chat Completions API
## - cli: an installed agent CLI driven as a subprocess (uses the CLI's own login)
const PROVIDERS := {
	"anthropic": {
		"short": "Claude API",
		"label": "Claude (Anthropic API)",
		"kind": "anthropic",
		"base_url": "https://api.anthropic.com",
		"model": "claude-opus-5-5",
		"env": "ANTHROPIC_API_KEY",
		"needs_key": true,
		"help": "Create a key at console.anthropic.com. Falls back to the ANTHROPIC_API_KEY environment variable.",
	},
	"openai": {
		"short": "OpenAI",
		"label": "OpenAI API",
		"kind": "openai",
		"base_url": "https://api.openai.com/v1",
		"model": "gpt-5",
		"env": "OPENAI_API_KEY",
		"needs_key": true,
		"help": "Create a key at platform.openai.com. Use 'Fetch models' to list what your key can use.",
	},
	"gemini": {
		"short": "Gemini",
		"label": "Google Gemini API",
		"kind": "openai",
		"base_url": "https://generativelanguage.googleapis.com/v1beta/openai",
		"model": "gemini-2.5-pro",
		"env": "GEMINI_API_KEY",
		"needs_key": true,
		"help": "Create a key at aistudio.google.com. Same models that power Antigravity.",
	},
	"openrouter": {
		"short": "OpenRouter",
		"label": "OpenRouter",
		"kind": "openai",
		"base_url": "https://openrouter.ai/api/v1",
		"model": "openrouter/auto",
		"env": "OPENROUTER_API_KEY",
		"needs_key": true,
		"help": "One key for many vendors. Model ids look like 'anthropic/claude-opus-5-5'.",
	},
	"ollama": {
		"short": "Ollama",
		"label": "Ollama (local)",
		"kind": "openai",
		"base_url": "http://localhost:11434/v1",
		"model": "qwen3-coder",
		"env": "",
		"needs_key": false,
		"help": "Runs models on this machine. Start Ollama, pull a model with tool support, then 'Fetch models'.",
	},
	"custom": {
		"short": "Custom API",
		"label": "Custom (OpenAI-compatible)",
		"kind": "openai",
		"base_url": "http://localhost:1234/v1",
		"model": "",
		"env": "",
		"needs_key": false,
		"help": "LM Studio, vLLM, LiteLLM, Azure-style gateways... any server that speaks /chat/completions.",
	},
	"claude_code": {
		"short": "Claude Code",
		"label": "Claude Code (CLI)",
		"kind": "cli",
		"cli": "claude",
		"exe": "claude",
		"model": "",
		"needs_key": false,
		"help": "Uses your installed and logged-in Claude Code (subscription or key). Runs in the project folder.",
	},
	"codex": {
		"short": "Codex CLI",
		"label": "Codex (CLI)",
		"kind": "cli",
		"cli": "codex",
		"exe": "codex",
		"model": "",
		"needs_key": false,
		"help": "Uses your installed and logged-in OpenAI Codex CLI ('npm i -g @openai/codex', then 'codex login').",
	},
	"gemini_cli": {
		"short": "Gemini CLI",
		"label": "Gemini CLI",
		"kind": "cli",
		"cli": "gemini",
		"exe": "gemini",
		"model": "",
		"needs_key": false,
		"help": "Uses your installed and logged-in Gemini CLI ('npm i -g @google/gemini-cli').",
	},
}

const PROVIDER_ORDER := ["anthropic", "openai", "gemini", "openrouter", "ollama", "custom", "claude_code", "codex", "gemini_cli"]

const APPROVAL_ASK := "ask"
const APPROVAL_AUTO := "auto"
const APPROVAL_FULL := "full"

## Dock positions offered in the UI, mapped to EditorDock slots.
const POSITIONS := {
	"right": EditorDock.DOCK_SLOT_RIGHT_UL,
	"left": EditorDock.DOCK_SLOT_LEFT_UR,
	"bottom": EditorDock.DOCK_SLOT_BOTTOM,
}

const DEFAULTS := {
	"provider": "anthropic",
	"dock_position": "right",
	"approval_mode": APPROVAL_ASK,
	"include_open_script": true,
	"include_selection": true,
	"auto_scan": true,
	"max_steps": 25,
	"max_tokens": 32000,
	"effort": "",
	"onboarded": false,
	"mcp_enabled": true,
	"mcp_port": 8790,
}


static func _es() -> EditorSettings:
	return EditorInterface.get_editor_settings()


static func get_value(key: String, default_value: Variant = null) -> Variant:
	if default_value == null and DEFAULTS.has(key):
		default_value = DEFAULTS[key]
	var es := _es()
	if es.has_setting(PREFIX + key):
		var v: Variant = es.get_setting(PREFIX + key)
		if v != null:
			return v
	return default_value


static func set_value(key: String, value: Variant) -> void:
	_es().set_setting(PREFIX + key, value)


## Secret that MCP clients must send (Authorization: Bearer ...). Made once per machine.
static func mcp_token() -> String:
	var t := str(get_value("mcp_token", ""))
	if t.length() < 32:
		var c := Crypto.new()
		t = c.generate_random_bytes(24).hex_encode()
		set_value("mcp_token", t)
	return t


static func register_settings() -> void:
	# Show the keys masked inside Editor Settings as well.
	var es := _es()
	for id: String in PROVIDER_ORDER:
		var key := PREFIX + "providers/%s/api_key" % id
		if not es.has_setting(key):
			es.set_setting(key, "")
		es.set_initial_value(key, "", false)
		es.add_property_info({"name": key, "type": TYPE_STRING, "hint": PROPERTY_HINT_PASSWORD})


# --- Providers -------------------------------------------------------------

static func provider_preset(id: String) -> Dictionary:
	return PROVIDERS.get(id, PROVIDERS["anthropic"])


static func provider_value(id: String, field: String) -> String:
	var stored: Variant = get_value("providers/%s/%s" % [id, field], "")
	var s := str(stored) if stored != null else ""
	if s.is_empty():
		s = str(provider_preset(id).get(field, ""))
	return s


static func set_provider_value(id: String, field: String, value: String) -> void:
	set_value("providers/%s/%s" % [id, field], value)


static func api_key(id: String) -> String:
	var k := str(get_value("providers/%s/api_key" % id, ""))
	if k.is_empty():
		var env := str(provider_preset(id).get("env", ""))
		if not env.is_empty():
			k = OS.get_environment(env)
	return k.strip_edges()


static func has_api_key(id: String) -> bool:
	return not api_key(id).is_empty()


static func current_provider() -> String:
	var p := str(get_value("provider"))
	return p if PROVIDERS.has(p) else "anthropic"


static func current_model(id: String) -> String:
	return provider_value(id, "model")


# --- Per-project approvals -------------------------------------------------

static func always_allowed() -> PackedStringArray:
	var v: Variant = _es().get_project_metadata(META_SECTION, "always_allowed", PackedStringArray())
	return PackedStringArray(v) if v != null else PackedStringArray()


static func add_always_allowed(tool_name: String) -> void:
	var list := always_allowed()
	if not list.has(tool_name):
		list.append(tool_name)
	_es().set_project_metadata(META_SECTION, "always_allowed", list)


static func clear_always_allowed() -> void:
	_es().set_project_metadata(META_SECTION, "always_allowed", PackedStringArray())


static func position_slot(position: String) -> int:
	return POSITIONS.get(position, EditorDock.DOCK_SLOT_RIGHT_UL)
