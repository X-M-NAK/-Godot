# OOP and design patterns in GDScript
> Classes, inheritance vs composition, and the patterns that pay off in games, each with when to use it and when to skip it.

## OOP in GDScript, briefly
- Every script is a class. `class_name Enemy` makes it a global type (usable in type hints and `is` checks).
- Single inheritance: `extends CharacterBody2D` or `extends Enemy` (a script) or `extends "res://enemy.gd"`.
- Override and call the parent: `func take_damage(n: int) -> void: super(n)`.
- No interfaces: use duck typing (`if body.has_method("take_damage")`), groups, or a shared base class.
- Encapsulation is by convention: `_private` members; expose a small public API.
- Properties with logic:
```gdscript
var hp: int = 10:
	set(value):
		hp = clampi(value, 0, max_hp)
		health_changed.emit(hp)
```

## Composition over inheritance
Prefer small scenes ("components") attached as children over deep class trees.
- Inheritance: for a real "is a" with shared behavior, 1–2 levels deep (`Enemy` → `Slime`).
- Composition: for capabilities mixed freely (Health, Hitbox, Hurtbox, Knockback, Loot). A barrel and an enemy can both have `Health` without sharing a base class.
- Scene inheritance (New Inherited Scene) works for variations of the same thing (Slime → RedSlime).

## Patterns: use when / skip when

### State machine
- **Simple (default)**: `enum State { IDLE, RUN, JUMP }` + `match state:` in `_physics_process`. Fits most players and enemies.
- **Node-based states** (one script per state): only when states have a lot of their own logic, or there are many (8+).
- Skip: when a couple of booleans can't conflict.

### Observer → signals
Godot's signals are the observer pattern. Use them for "something happened" notifications. Do not poll every frame for changes a signal could announce.

### Command
Wrap an action as an object (`{do(), undo()}`) for undo/redo, input replay, turn-based queues or AI action lists. Skip for normal real-time input.

### Strategy → Resources or Callables
Swap behavior by data: a `WeaponData` resource with an exported `PackedScene` projectile, or a `Callable` for a custom rule. Skip if there is only one behavior.

### Component
Reusable child scenes with one job (`HealthComponent`, `HitboxComponent`). Communicate with the owner via signals and exported references.

### Singleton → autoload
One autoload per truly global concern. See godot_architecture.

### Factory → PackedScene
`scene.instantiate()` is the factory. A spawner function is enough; no factory classes.

### Object pool
Reuse nodes instead of creating/freeing them. Only after the profiler shows instancing cost (usually thousands of bullets/particles per second).

### Data-driven design
Put tunables and content in Resources (`EnemyData`, `LevelData`) so designers change `.tres` files, not code. Worth it once you have several variants of the same thing.

### Patterns to avoid in Godot
- Service locator / DI containers: `@export`, autoloads and the scene tree already cover it.
- Full ECS frameworks in GDScript: fight the engine's node model; use components instead.
- "Manager of managers" hierarchies.

## SOLID, the pragmatic version
- **Single responsibility**: a script should have one reason to change. Split when a script mixes unrelated jobs, not before.
- **Open/closed**: extend with new scenes/resources instead of editing a giant `match` that grows forever, once it actually grows.
- **Liskov**: a subclass must work wherever the parent is used; if you override to do nothing, rethink the hierarchy.
- **Interface segregation**: small focused methods/signals; groups for capabilities.
- **Dependency inversion**: depend on exported references or signals, not on hard-coded node paths.
