---
title: Set up input
description: Create the Input Map actions the scripts use, with keyboard and gamepad defaults.
icon: InputEventKey
---
Goal: every action the code reads exists in the Input Map, with good default bindings.

1. Call `get_project_overview` to see the input actions that already exist.
2. Search the scripts for action names: `search_files` for `is_action_pressed`, `is_action_just_pressed`, `is_action_just_released`, `get_action_strength`, `get_axis(` and `get_vector(`. Note each action name and the file that uses it. Ignore the built-in `ui_*` actions unless the code depends on custom bindings for them.
3. List the missing actions with the bindings you propose, then create each one with `add_input_action`. Defaults:
   - move_left / move_right / move_up / move_down: A/D/W/S and the arrow keys, left stick (`0-`, `0+`, `1-`, `1+`), D-pad (buttons 13, 14, 11, 12).
   - jump: Space, pad button 0. interact / use: E, pad button 2. attack: J or left mouse, pad button 2 or 3 if 2 is taken. dash: Shift, pad button 1. pause: Escape and pad button 6.
   - Anything else: one obvious key that does not clash with the ones above.
4. Do not change existing bindings unless the user asks.
5. Run the game and check `get_game_output` for remaining "InputMap action ... doesn't exist" errors.

Finish with a short table: action, keys, gamepad, and which script uses it.
