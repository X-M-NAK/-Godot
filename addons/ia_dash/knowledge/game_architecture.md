# Game structure: flow, state, saves, input
> Scene flow, game state, pausing, saving and loading, input handling and a sane game loop.

## Scene flow
- A `Main` scene (or autoload `SceneManager`) owns transitions: menu → level → game over.
- Simple: `get_tree().change_scene_to_file("res://levels/level_02.tscn")`.
- With transitions/persistent HUD: keep a `Main` scene with a `World` container and a `UI` CanvasLayer; swap only the level child.
- Load heavy scenes in the background with `ResourceLoader.load_threaded_request()` and show a loading screen.

## Game state
- Keep run state (score, lives, inventory) in one place: an autoload or a `Resource` held by it.
- UI reads state through signals (`score_changed`), not by polling.
- Separate persistent data (save file) from runtime-only data.

## Pause
- `get_tree().paused = true` stops nodes whose `process_mode` is Inherit/Pausable.
- Pause menu: set its `process_mode = PROCESS_MODE_ALWAYS` (or WHEN_PAUSED).

## Saving and loading
- Player saves: `FileAccess` + JSON, or `ConfigFile`, written to `user://`.
- Do **not** load `.tres`/`.res` saves from untrusted sources: resources can contain scripts that run on load.
- Save a version number in the file so old saves can be migrated.
- Each saveable object can expose `func save_data() -> Dictionary` / `func load_data(d: Dictionary)`; collect them with a group (`"persist"`).
```gdscript
func save_game() -> void:
	var data := {"version": 1, "score": GameState.score}
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
```

## Input
- Always use Input Map actions (`move_left`, `jump`), never raw keycodes in gameplay.
- Gameplay input in `_unhandled_input(event)` or polling `Input` in `_physics_process`; UI consumes events first.
- Support gamepad by adding joypad events to the same actions.
- Buffer important presses (jump, attack) for a few frames so input feels responsive.

## Process loop
- `_physics_process(delta)`: movement, collisions, gameplay rules (fixed rate, 60 Hz by default).
- `_process(delta)`: visuals, UI, camera effects.
- Disable processing for idle objects: `set_physics_process(false)`, or `process_mode = PROCESS_MODE_DISABLED`.

## Collision layers
Name layers in Project Settings > Layer Names (World, Player, Enemies, Pickups, Hitboxes). Set `collision_layer` = what I am, `collision_mask` = what I detect.

## Audio
- Buses: Master → Music, SFX, UI; volume sliders change bus volume (`AudioServer.set_bus_volume_db`).
- One-shot sounds: an `AudioStreamPlayer` in the scene, or a small pool in an audio autoload if many overlap.

## Localization
Wrap player-facing text in `tr("KEY")` (Controls translate automatically) and use CSV/PO translations from the start if you might ship other languages.
