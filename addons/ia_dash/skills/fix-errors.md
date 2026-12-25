---
title: Fix errors
description: Run the game, read its errors and fix them until the log is clean.
icon: Debug
start: true
---
Goal: the game runs without errors or warnings that come from the project.

1. Call `run_diagnostics` for script and project problems the editor already knows.
2. Call `run_game` (main scene, unless the user named another), wait a few seconds, then `get_game_output`. Call `stop_game` once you have the output.
3. Group what you found by cause, not by line: one missing input action can print the same error hundreds of times. List the causes in one short message, most serious first.
4. Fix one cause at a time with the smallest correct change. Read the script before editing it. Missing input actions: use `add_input_action` with sensible default keys instead of renaming the code's actions. Missing nodes or wrong paths: check `get_scene_tree` first.
5. After each fix, run the game again and read the output to confirm that error is gone and nothing new appeared.
6. Stop when the log is clean, or when the next fix needs a decision from the user (a design choice, deleting something, a big refactor); then ask.

Finish with: what was wrong, what you changed (file and line), and anything left for the user. Do not claim the game is fixed without a clean run.
