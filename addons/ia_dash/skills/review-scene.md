---
title: Review scene
description: Review the open scene's structure and suggest improvements. Changes nothing.
icon: PackedScene
start: true
---
This is a review: do not change anything until the user picks what to apply.

1. Call `get_editor_state` and `get_scene_tree` for the scene open in the editor (or the one the user named). Read the scripts attached to its nodes.
2. Read `godot_architecture` with `get_guide` if you need the reference.
3. Check:
   - Node types: the right body (CharacterBody2D, Area2D, StaticBody2D…), missing or extra collision shapes.
   - Composition: parts that should be their own scene (enemies, pickups, UI), deep or flat trees that are hard to follow, unclear names.
   - Coupling: `get_node` paths that reach far up or across the tree, logic that should talk through signals, groups or exported references.
   - Signals connected in the editor whose methods do not exist, and the reverse.
   - Settings that commonly cause bugs: process mode, collision layers and masks, one-way collisions, camera limits.
4. Write the findings as a short numbered list, most valuable first. For each: what, why it matters, and the concrete change.

End by asking which items to apply.
