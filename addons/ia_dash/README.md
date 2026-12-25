# AI Dash

An AI assistant dock for the Godot editor (4.7+). It reads your project, works out what kind of game it is, lists problems it finds, and gives you a chat that can read files, explain code and make changes after you approve them.

## Install

1. Copy `addons/ia_dash/` into your project.
2. Open **Project > Project Settings > Plugins** and enable **AI Dash**.
3. The dock opens on the right. Shortcut: **Ctrl+Alt+I**. If it is closed, open it from **Editor > Editor Docks > AI Dash**.

## First run

The first time the dock opens, **Connect an AI** shows what this computer can use, without spending any tokens: installed CLIs and whether they are logged in (Claude Code, Codex, Gemini CLI), API keys already saved or in environment variables, and a running Ollama. Ready ones have a **Use** button; the others say how to log in, add a key or install. If the selected AI can't answer (not logged in, no key), the chat shows a notice that opens this page. You can open it again from Settings > **Connect an AI…**.

## Choose a provider

Click the gear icon in the dock. Pick a provider under **Configure**, fill in its fields, then click **Use this provider**. **Test connection** and **Fetch** (lists the available models) help you check the setup.

| Provider | Type | What it needs |
|---|---|---|
| Claude API | API | An Anthropic API key (or `ANTHROPIC_API_KEY`). Default model `claude-opus-5-5`. |
| OpenAI | API | An OpenAI API key (or `OPENAI_API_KEY`). |
| Gemini | API | A Google AI Studio key (or `GEMINI_API_KEY`). Uses the OpenAI-compatible endpoint. |
| OpenRouter | API | An OpenRouter key (or `OPENROUTER_API_KEY`). Gives access to many models through one key. |
| Ollama | API, local | Ollama running locally (`http://localhost:11434/v1`). No key. |
| Custom API | API | Any server that speaks `/chat/completions` (LM Studio, vLLM, LiteLLM...). |
| Claude Code | CLI | The `claude` CLI installed and logged in. Uses your subscription. |
| Codex CLI | CLI | The `codex` CLI installed and logged in. |
| Gemini CLI | CLI | The `gemini` CLI installed and logged in. |

**Antigravity** has no public API or CLI. Use **Gemini** (API) or **Gemini CLI** for the same models.

API providers use AI Dash's own tools: read and search files, inspect scenes, run diagnostics, look up class docs, and edit files and nodes. CLI providers run in your project folder with their own tools. AI Dash shows their activity and maps the approval mode to the CLI's permission flags.

## Usage indicator

The ring next to the model box shows the provider's icon and how much is used:

- your plan limit (Claude Code reports the 5-hour and weekly windows),
- else the API rate limit (Claude API, OpenAI, OpenRouter),
- else how full the context window is.

It turns yellow at 75% and red at 90%. Hover it for details: tokens for this chat and the last reply, cache hits, cost when the provider reports it, and when the limit resets. Provider logos are in `addons/ia_dash/icons/providers/` (from Simple Icons, CC0); the Custom provider shows a letter.

## Approval modes

Pick the mode in the composer dropdown or in settings.

- **Ask** (default): every change shows a card with a diff. You can **Approve**, **Deny** or **Always allow** (stops asking for that kind of change in this project). **Reset** in settings clears the always-allow list.
- **Auto**: safe changes run without asking. AI Dash asks only for risky ones, for example deleting files, editing `project.godot`, export presets or anything in `addons/`, editing `.tscn`/`.tres` as text, large rewrites, or code that runs external programs.
- **Full access**: never asks.

Reading the project never needs approval. Every write is backed up to `res://.godot/ia_dash/backups/` first and has an **Undo** button in the chat. Node changes also go through the editor's undo history (Ctrl+Z).

## Dock position

In settings, set **Position** to Right, Left or Bottom. You can also drag the tab to any dock slot or float it. In a wide slot (Bottom), the Problems list sits next to the chat. In a narrow side slot, it collapses above the chat (click the issue count to show it).

## Project analysis

When the editor starts, AI Dash scans the project (text only, nothing runs) and shows:

- The detected type, for example "2D platformer · GDScript".
- Problems such as broken resource paths or UIDs, signals connected to missing methods, input actions that are used but not defined, a missing main scene or autoload, Godot 3 syntax, deprecated nodes (TileMap), scripts that fail to compile, and TODOs.

**Ask AI to fix** sends the list to the chat. **Tools > AI Dash: Analyze Project** runs the analysis again.

## Best-practice guides

AI Dash ships short, practical guides in `addons/ia_dash/knowledge/`:

| Guide | Covers |
|---|---|
| `principles` | Simple first: KISS, YAGNI, rule of three, signs of over- and underengineering |
| `gdscript_style` | Static typing, naming, script layout, annotations, Godot 4 gotchas |
| `godot_architecture` | Scenes as components, "call down, signal up", autoloads, Resources, groups |
| `oop_and_patterns` | Inheritance vs composition, and each pattern with when to use it and when to skip it |
| `game_architecture` | Scene flow, game state, pause, safe saving, input, collision layers |
| `platformer_2d` | Movement feel (coyote time, jump buffer), TileMapLayer, camera, hitboxes |
| `movement_recipes` | Top-down 2D, 3D first/third person, navigation |
| `ui` | Containers, themes, HUD, menus, gamepad focus |
| `performance_and_debugging` | Profile first, real wins, debugging, testing, exports |
| `godot3_to_4` | Renamed nodes and syntax for porting old code |

The principles are always part of the AI's instructions, so it prefers the smallest clear change and only suggests more structure when the code needs it. The other guides are listed for the AI, with the ones that fit your project type marked; API providers read them with the `get_guide` tool, and CLI providers read the files directly.

**Your own conventions:** put `.md` files in `res://ia_dash_guides/` (start each with `# Title` and a `> one-line summary`). They are listed first and the AI treats them as project conventions.

## Attachments and mentions

- **Images**: paste a screenshot with **Ctrl+V**, pick a file with the **+** button, or drag an image from the FileSystem dock onto the input. Large images are scaled down to 1568 px. The APIs (Claude, OpenAI, Gemini, OpenRouter, Ollama) get the image itself: pick a model that supports images. The CLIs get the file path and open it themselves (Codex through `--image`).
- **Pasted text**: pasting 12 lines or more (or 800+ characters) adds a *Pasted text* block instead of filling the input. Click the chip to read it, or the **×** to remove it. Backspace in an empty input removes the last attachment.
- **@ mentions**: type `@` to pick a project file. Open scripts and scenes come first. The file goes into the message as `@res://path` and its content is sent with it (up to 20,000 characters). Dragging a non-image file from the FileSystem dock onto the input adds a mention too.
- The **Script** and **Node** toggles still attach the open script (or its selected code) and the open scene with its selected nodes.

Pasted images are kept in `res://.godot/ia_dash/attachments/`.

## Pictures in the chat

Ask to *see* something ("show me the main scene", "what does the player model look like?") and the AI calls the **capture_view** tool. The picture shows in the chat; click it to open it full size.

- **Editor view**: the 2D or 3D viewport as you see it.
- **A scene**: the open scene or any `.tscn`, rendered off-screen with its own camera (or framed automatically). The render never runs game code: only `@tool` scripts run, the same as when the scene is open in a tab.
- **A 3D model or mesh** (`.glb`, `.gltf`, `.fbx`, `.obj`, `.blend`, meshes): framed automatically, from a three-quarter, front, back, side or top angle, with default lights when the model has none.
- **A texture**.

When the AI makes or finds an image file (a sprite sheet it generated, a screenshot, a reference picture anywhere on disk), it calls **show_image** to put it in the chat instead of only giving you a path. The picture is copied into the chat, so it stays in the history even if the original file is deleted.

The APIs that accept images (Claude, OpenAI, Gemini, OpenRouter) also send the picture back to the model, so it can comment on what it sees. Claude Code gets it through the editor MCP server. Answers can also show an image with `![caption](path.png)` on a line of its own, using a `res://` or an absolute path; Codex and Gemini CLI, which have no editor tools, show pictures this way. Captures are kept in `res://.godot/ia_dash/captures/`.

## Skills

Skills are ready-made workflows. Type `/` in the chat (or press the Skills button) to pick one; press Enter to run it, or Tab to add details first (`/fix-errors only the player`).

| Skill | What it does |
|---|---|
| `/fix-errors` | Runs the game, reads its errors and fixes them until the log is clean |
| `/setup-input` | Creates the Input Map actions the scripts use, with keyboard and gamepad defaults |
| `/new-player` | Builds a 2D platformer character: scene, collision, camera, movement script |
| `/build-ui` | Creates a HUD, menu or panel with containers and anchors |
| `/review-scene` | Reviews the open scene's structure (changes nothing) |
| `/review-script` | Reviews the open script for bugs and Godot 4 style (changes nothing) |
| `/refactor` | Splits a big script or scene into clear parts, one approved step at a time |
| `/port-godot3` | Converts Godot 3 code to Godot 4 |

Skills work with every provider. To add your own, put a Markdown file in `res://ia_dash_skills/` (the file name is the command; a file with a built-in's name replaces it):

```markdown
---
title: Add enemy
description: Create an enemy scene that patrols and hurts the player.
icon: CharacterBody2D
start: false
---
Steps for the AI...
```

`start: true` also shows the skill on the empty chat screen.

## Editor MCP server

AI Dash runs a local [MCP](https://modelcontextprotocol.io) server so AI agents can work inside the editor, not only on script files:

- **Scene:** `get_scene_tree`, `get_editor_state`, `add_node`, `remove_node`, `set_node_property`, `instance_scene`, `connect_signal`
- **Scene files:** `create_scene`, `save_scene`, `open_in_editor`
- **Project:** `add_input_action` (Input Map)
- **Game:** `run_game`, `stop_game`, `get_game_output` (reads prints and errors from the game's log)
- **Knowledge:** `get_project_overview`, `run_diagnostics`, `get_class_docs`, `get_guide`
- **Pictures:** `capture_view` (editor view, scenes, 3D models, textures) and `show_image` (any image file); the image also comes back to the agent

Claude Code inside the dock connects to it automatically. To use it from Claude Code in a terminal or another app, open Settings > **Editor MCP server** and press **Copy Claude Code command**, then run that command once.

Changes made through MCP follow your approval mode and show up as cards in the dock, with Undo (Ctrl+Z for scene edits). The server listens only on `127.0.0.1` (port 8790, or the next free one), needs a secret token, and refuses requests from web pages. Turn it off in Settings if you don't want it.

## Privacy

API keys are stored in your **editor settings** (per user, outside the project), so they are never committed to version control. Chat history is kept in `res://.godot/ia_dash/`, which Godot's default `.gitignore` already excludes. Only what the AI reads through its tools, plus the context you attach (open script, selection, selected nodes, images, pasted text and mentioned files), is sent to the provider you chose.

## Troubleshooting

- **"(no key)" next to a provider**: add the key in settings, or set the environment variable shown there.
- **CLI says it is not logged in**: run the CLI once in a terminal (for example `claude`) and log in, then press **Retry**.
- **CLI not found**: install it, or set the full path to the executable in settings.
- **404 or empty response**: check the base URL and the model name (use **Fetch**).

## License

MIT. See `LICENSE` in this folder. Provider logos in `icons/providers/` are from Simple Icons (CC0), see `icons/providers/LICENSE.txt`.
