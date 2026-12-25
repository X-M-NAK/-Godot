---
title: New player
description: Build a 2D platformer character: scene, collision, camera and a movement script that feels good.
icon: CharacterBody2D
---
Goal: a reusable `player.tscn` with responsive platformer movement.

1. Read the `platformer_2d` guide with `get_guide`. Look at the project (`get_project_overview`) for an existing player, folder layout and naming style, and follow them. If a player already exists, ask before replacing it; offer to improve it instead.
2. Make sure the actions move_left, move_right and jump exist (`add_input_action` if not).
3. Create the scene with `create_scene` (default `res://player/player.tscn`, root `CharacterBody2D` named Player). Add with `add_node`:
   - CollisionShape2D with a CapsuleShape2D or RectangleShape2D sized for a 16-32 px character.
   - A visual: AnimatedSprite2D if the project has character art, otherwise a Polygon2D or ColorRect placeholder the user can replace.
   - Camera2D with position smoothing on.
4. Write the script next to the scene, Godot 4 typed GDScript, with exported tuning values: acceleration and friction, coyote time, jump buffering, variable jump height (cut the jump when the button is released), and a faster fall. Attach it with `set_node_property` (`script`).
5. `save_scene`. If the main scene has no player, offer to instance it there with `instance_scene`.
6. Run the game and check `get_game_output` for errors.

Finish with the exported values the user is most likely to tune and what each one does.
