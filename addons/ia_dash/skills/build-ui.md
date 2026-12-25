---
title: Build UI
description: Create a HUD, menu or panel with Control nodes, containers and anchors done right.
icon: Control
---
Goal: UI that scales with the window and is easy to change later.

1. Read the `ui` guide with `get_guide`. Ask one short question only if the request leaves the kind of UI unclear (HUD, pause menu, main menu, dialog, inventory).
2. Put UI in its own scene: `create_scene` with a `Control` root (full rect) for menus, or a `CanvasLayer` root for a HUD that sits over the game.
3. Lay out with containers (MarginContainer, VBoxContainer, HBoxContainer, GridContainer), not hand-placed positions. Use anchors and size flags so it adapts to the window size. Keep the node tree shallow and name nodes for what they are (HealthBar, StartButton).
4. Logic in a script on the UI root: expose `@export` values, talk to the game through signals or a clearly named method, and never reach into game nodes with long `get_node` paths.
5. Menus: make the first button grab focus so keyboard and gamepad work, and connect `pressed` signals with `connect_signal` or in code. Pause menus need `process_mode = PROCESS_MODE_ALWAYS`.
6. `save_scene`, instance it where it belongs if the user agrees, run the game and check `get_game_output`.

Finish with how the game should update or open the UI (the signal or method to call).
