# Godot 3 → 4 cheat sheet
> Renamed nodes, new GDScript syntax and API changes, for fixing old tutorials and code.

## GDScript syntax
| Godot 3 | Godot 4 |
|---|---|
| `export var x = 1` | `@export var x := 1` |
| `onready var n = $N` | `@onready var n := $N` |
| `tool` | `@tool` |
| `yield(obj, "signal")` | `await obj.signal` |
| `yield(get_tree().create_timer(1), "timeout")` | `await get_tree().create_timer(1).timeout` |
| `var x setget set_x` | `var x: set = set_x` or inline `set(value):` |
| `emit_signal("hit", 5)` | `hit.emit(5)` |
| `connect("pressed", self, "_on_pressed")` | `pressed.connect(_on_pressed)` |
| `funcref(obj, "f")` | `obj.f` (Callable) or `Callable(obj, "f")` |
| `.function()` (call parent) | `super.function()` / `super()` |
| `PoolStringArray` | `PackedStringArray` |
| `rand_range(a, b)` | `randf_range(a, b)` |
| `str2var` / `var2str` | `str_to_var` / `var_to_str` |
| `deg2rad` / `rad2deg` | `deg_to_rad` / `rad_to_deg` |
| `instance()` | `instantiate()` |

## Nodes and classes
| Godot 3 | Godot 4 |
|---|---|
| `KinematicBody2D/3D` | `CharacterBody2D/3D` |
| `move_and_slide(velocity, Vector2.UP)` | set `velocity`, call `move_and_slide()` |
| `Spatial` | `Node3D` |
| `Position2D/3D` | `Marker2D/3D` |
| `VisibilityNotifier2D` | `VisibleOnScreenNotifier2D` |
| `Particles` | `GPUParticles2D/3D` |
| `TileMap` | `TileMapLayer` (one node per layer) |
| `Tween` node | `create_tween()` |
| `File` / `Directory` | `FileAccess` / `DirAccess` (static open) |
| `YSort` | `y_sort_enabled` on any CanvasItem |
| `Navigation2D` | `NavigationRegion2D` + `NavigationAgent2D` |

## Other changes
- `change_scene("path")` → `change_scene_to_file("path")`.
- `rotation_degrees` still exists; `rotation` is radians.
- Signals in the editor connect to methods with the same argument count.
- `OS.get_ticks_msec()` → `Time.get_ticks_msec()`.
- `OS.window_size` / fullscreen → `DisplayServer` / `get_window()`.
- Gravity for bodies: `get_gravity()` (uses project and Area overrides).
