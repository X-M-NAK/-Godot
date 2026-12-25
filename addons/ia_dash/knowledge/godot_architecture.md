# Godot architecture: scenes, nodes, signals, resources
> How to split a Godot game into scenes and keep them decoupled with the engine's own tools.

## Scenes are your classes
- One scene = one self-contained thing (Player, Coin, HealthBar, Level01). It should run when opened alone (F6) as far as possible.
- Build big things from small scenes (composition): `Player` = CharacterBody2D + Sprite + Hitbox scene + Health component.
- Keep the root node's script as the scene's public API; children are implementation details.

## "Call down, signal up"
- A parent may call methods on its children directly (it owns them).
- A child never reaches up into its parent; it emits a signal and lets the parent decide.
- Siblings talk through their common parent, or through signals connected by the parent.
```gdscript
# health.gd (child)
signal died
func damage(n: int) -> void:
	hp -= n
	if hp <= 0:
		died.emit()

# player.gd (parent)
func _ready() -> void:
	$Health.died.connect(_on_died)
```

## Where shared things live
| Need | Use |
|---|---|
| Data shared by many objects (stats, item definitions, level config) | a custom `Resource` (`class_name ItemData extends Resource`) saved as `.tres` |
| Global, game-wide state (score, settings, current save) | one small autoload, e.g. `GameState` |
| Act on "all enemies" / "all interactables" | groups: `add_to_group("enemies")`, `get_tree().call_group(...)` |
| Pass a dependency into a scene | `@export var target: Node2D` set in the inspector, or set by the parent before `add_child` |
| Timing | `Timer` node or `get_tree().create_timer()` |
| Animation + timed events | `AnimationPlayer` (it can call methods and toggle hitboxes) |

## Autoloads: few and small
Good: game state, save system, settings, scene transitions, a music player.
Avoid: autoloads that hold references to scene nodes, or one autoload per system "just because". If only one scene uses it, it belongs in that scene.

An event bus autoload (a script with only signals) is fine for truly global events (e.g. `player_died` heard by UI, audio and achievements). Do not route parent-child communication through it.

## Node, RefCounted or Resource?
- **Node**: needs the scene tree (process, physics, children, signals in the editor).
- **RefCounted**: plain logic/data object with no tree (pathfinding helper, parser). Freed automatically.
- **Resource**: data you want to edit in the inspector and save to disk. Remember resources are shared: call `duplicate()` (or enable "Local to Scene") before changing per-instance values.

## Instancing
```gdscript
const BULLET := preload("res://weapons/bullet.tscn")
var b := BULLET.instantiate() as Bullet
b.global_position = muzzle.global_position
get_tree().current_scene.add_child(b)  # or a dedicated container node
```
Set properties before `add_child` when `_ready` depends on them.

## Project layout
Group by feature, not by file type, once the project grows:
```
res://player/ (player.tscn, player.gd, player_sprites.png)
res://enemies/slime/
res://ui/hud/
res://levels/
res://autoload/
```
Small projects can stay flat; do not reorganize without a reason.
