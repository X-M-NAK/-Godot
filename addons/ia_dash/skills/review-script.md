---
title: Review script
description: Review the open script for bugs, fragile code and Godot 4 style. Changes nothing.
icon: Script
start: true
---
This is a review: do not change anything until the user picks what to apply.

1. Call `get_editor_state` to find the open script (or use the one the user named) and read all of it. Look at the scene it is attached to with `get_scene_tree` when node paths matter.
2. Read `gdscript_style` with `get_guide` if you need the reference.
3. Check, in this order:
   - Bugs: wrong or missing node paths, signals connected to missing methods, physics code in `_process` instead of `_physics_process`, frame-rate dependent movement (missing `delta`), null access, integer division, actions missing from the Input Map.
   - Fragile code: hard-coded paths into other scenes, magic numbers that should be `@export`, `get_node` every frame instead of `@onready`, long functions doing several jobs.
   - Godot 4 style: static types, `@export` and `@onready`, signal syntax (`signal.connect(callable)`), naming (snake_case, PascalCase classes, `_private`).
   - Performance only where it matters (allocations or searches every frame).
4. Explain briefly what the script does, then list the findings, most important first, each with the line and the concrete fix.

End by asking which items to apply.
