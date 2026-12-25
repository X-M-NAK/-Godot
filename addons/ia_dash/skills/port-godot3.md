---
title: Port from Godot 3
description: Convert Godot 3 scripts and scenes to Godot 4 syntax and APIs.
icon: Godot
---
Goal: code that runs correctly on Godot 4, not just code that parses.

1. Read `godot3_to_4` with `get_guide`.
2. Find what needs porting: `run_diagnostics` for parse errors, and `search_files` for Godot 3 markers such as `onready var`, `export var`, `yield(`, `KinematicBody`, `move_and_slide(`, `.connect("`, `setget`, `tool` at the top of a file, `instance()`, `rand_range(`, `deg2rad(`, `PoolStringArray`. Work on the files the user named, otherwise on all files that match.
3. Port one file at a time. Read it fully, then edit: annotations (`@onready`, `@export`, `@tool`), `await` instead of `yield`, CharacterBody2D/3D with the `velocity` property and `move_and_slide()` without arguments, `signal.connect(callable)`, property `set`/`get` syntax, renamed classes and functions. Add static types where the type is obvious.
4. Watch for behaviour changes, not just renames: `move_and_slide` no longer takes the up direction, `Tween` is created with `create_tween()`, `rotation_degrees` and radians, `File` became `FileAccess`.
5. After each file, `run_diagnostics`. At the end, run the game and check `get_game_output`.

Finish with a list of the files changed and anything that needs a manual check (scenes with renamed node types, shaders, plugins).
