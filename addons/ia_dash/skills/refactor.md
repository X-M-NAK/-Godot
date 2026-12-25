---
title: Refactor
description: Split a big script or scene into clear parts, one approved change at a time.
icon: Reload
---
Goal: the same behaviour, clearer structure. The game must work after every step.

1. Work on the script or scene the user named, or the open one (`get_editor_state`). Read it fully, plus the scenes and scripts that use it (`search_files` for its class name, path and signals).
2. Read `oop_and_patterns` and `godot_architecture` with `get_guide`.
3. Propose a short plan before changing code: what to extract (a component node, a state machine, a custom Resource for data, an autoload only for truly global state) and what each new part owns. Prefer composition and signals over deep inheritance. Wait for the user to agree.
4. Apply the plan in small steps. Each step should be one coherent change: create the new part, move code into it, update the callers. Keep public names and signals unchanged unless the plan says otherwise.
5. After each step, run `run_diagnostics`, then run the game and check `get_game_output`. If something broke, fix it before the next step.
6. Do not mix in unrelated fixes; list them at the end instead.

Finish with the new structure (which file does what) and anything the user should test by hand.
