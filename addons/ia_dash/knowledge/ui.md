# UI with Control nodes
> Containers, anchors, themes, HUD decoupling, menus and gamepad focus.

## Layout
- Use containers (`VBoxContainer`, `HBoxContainer`, `GridContainer`, `MarginContainer`) instead of placing controls by hand.
- Size flags: Expand/Fill to share space; `custom_minimum_size` for minimum sizes.
- Anchors presets (Full Rect, Center, Bottom Wide) for the root of each screen.
- Project Settings > Display > Window > Stretch: mode `canvas_items` and aspect `expand` work for most games; pixel art uses `viewport` + integer scaling.

## Theme
Create one `Theme` resource and set it on the root Control (or in Project Settings > GUI > Theme). Style once; avoid per-node overrides except for exceptions.

## HUD
- Put the HUD under a `CanvasLayer` so it ignores the game camera.
- The HUD listens to signals (`GameState.score_changed.connect(_on_score_changed)`); gameplay code never touches labels directly.

## Menus
- Buttons: connect `pressed`.
- Set focus on the first button when a menu opens (`button.grab_focus()`) so keyboard/gamepad navigation works.
- Pause menu: `process_mode = PROCESS_MODE_ALWAYS`.
- Hide with `visible = false`, or free menus you won't reuse.

## Text
- `Label` for plain text, `RichTextLabel` with `bbcode_enabled` for formatted text.
- Use `tr()` / translation keys if localization is possible.
- Use `autowrap_mode` for paragraphs.

## Common problems
- Controls swallowing clicks meant for the game: set `mouse_filter = MOUSE_FILTER_IGNORE` on decorative controls.
- UI blurry or wrong size: check stretch settings and avoid scaling Control nodes; change font size instead.
- Input reaching gameplay while a menu is open: handle gameplay input in `_unhandled_input`, so the GUI consumes events first.
