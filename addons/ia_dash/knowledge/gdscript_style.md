# GDScript style and idioms (Godot 4)
> Static typing, naming, script layout, annotations and common Godot 4 gotchas.

## Naming
| Thing | Style | Example |
|---|---|---|
| Files | snake_case | `player_controller.gd`, `main_menu.tscn` |
| class_name, nodes | PascalCase | `class_name HealthComponent` |
| Functions, variables | snake_case | `take_damage()`, `max_speed` |
| Private members | leading underscore | `_velocity_cache`, `_on_timer_timeout()` |
| Constants, enum values | CONSTANT_CASE | `const MAX_HP := 100`, `enum State { IDLE, RUN }` |
| Signals | past tense | `died`, `health_changed(new_value)` |
| Signal handlers | `_on_<node>_<signal>` | `_on_hurtbox_area_entered` |

## Static typing (use it everywhere)
```gdscript
var speed: float = 200.0
var direction := Vector2.ZERO          # inferred
var enemies: Array[Enemy] = []
var scores: Dictionary[String, int] = {}
func take_damage(amount: int) -> void:
```
Typed code catches errors in the editor and runs faster. Turn on warnings in Project Settings > Debug > GDScript (for example "Untyped Declaration") if the team agrees.

## Script layout order
1. `@tool`, `class_name`, `extends`, `##` doc comment
2. `signal`s
3. `enum`s, `const`s
4. `@export` variables (group with `@export_group`)
5. other variables, then `@onready` variables
6. built-in virtuals: `_init`, `_enter_tree`, `_ready`, `_process`, `_physics_process`, `_unhandled_input`
7. public methods, then private methods (`_name`), then signal handlers

## Annotations worth knowing
- `@export`, `@export_range(0, 100, 1)`, `@export_enum("A", "B")`, `@export_file("*.tscn")`, `@export_group("Movement")`
- `@onready var sprite: Sprite2D = $Sprite2D` (node refs, resolved at `_ready`)
- `%UniqueName` access for nodes marked "Access as Unique Name" in the scene
- `@tool` runs the script in the editor: guard gameplay with `if Engine.is_editor_hint(): return`
- `@abstract` for classes/methods that must be extended (Godot 4.5+)
- `##` doc comments show up in the editor help

## Godot 4 idioms
- Signals: `signal hit(damage: int)`, `hit.emit(5)`, `button.pressed.connect(_on_pressed)`, `connect(func(): ...)` for small lambdas.
- Waiting: `await get_tree().create_timer(0.5).timeout`, `await anim.animation_finished`.
- Tweens: `var t := create_tween(); t.tween_property(self, "modulate:a", 0.0, 0.3)`.
- Input: `Input.get_axis("move_left", "move_right")`, `Input.get_vector(...)`, `event.is_action_pressed("jump")`.
- Physics: `move_and_slide()` uses the `velocity` property; no arguments.
- Frame vs physics: movement and collisions in `_physics_process(delta)`; visuals and UI in `_process(delta)`.
- Check validity of freed objects with `is_instance_valid(obj)`.
- Prefer `queue_free()` over `free()` during gameplay.

## Common mistakes
- Forgetting `delta` (speed depends on frame rate).
- Getting nodes in `_init` (the tree is not ready; use `_ready` / `@onready`).
- Connecting the same signal twice (in the scene and in code).
- Comparing floats with `==` (use `is_equal_approx`).
- `@onready` on a node that is added later at runtime.
- Long `get_node("../../..")` paths: export a NodePath/node reference or use a signal instead.
