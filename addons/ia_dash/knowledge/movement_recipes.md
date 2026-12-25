# Top-down 2D and 3D movement recipes
> Top-down 2D characters, 3D first/third-person controllers, cameras, navigation and physics layers.

## Top-down 2D
```gdscript
extends CharacterBody2D
@export var speed := 160.0
@export var acceleration := 1200.0

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = velocity.move_toward(input * speed, acceleration * delta)
	move_and_slide()
```
- Set the body's Motion Mode to Floating (no floor/ceiling logic).
- Y-sort: enable `y_sort_enabled` on the parent so characters draw behind/in front of objects correctly.
- Aim at the mouse: `look_at(get_global_mouse_position())`.

## 3D character (third person)
```gdscript
extends CharacterBody3D
@export var speed := 5.0
@export var jump_velocity := 4.5
@onready var cam_pivot: Node3D = $CameraPivot

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (cam_pivot.global_basis * Vector3(input.x, 0, input.y))
	dir.y = 0.0
	dir = dir.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	move_and_slide()
```
- Camera: `CameraPivot` (Node3D) → `SpringArm3D` → `Camera3D`; the spring arm avoids walls.
- Rotate the model toward movement with `lerp_angle` on its y rotation.

## 3D first person
- Capture the mouse: `Input.mouse_mode = Input.MOUSE_MODE_CAPTURED`; release on Esc.
- In `_unhandled_input`, on `InputEventMouseMotion`: rotate the body on Y by `-event.relative.x * sens`, the head/camera on X by `-event.relative.y * sens`, clamp pitch to about ±89°.
- Expose mouse sensitivity as a setting.

## Navigation (AI movement)
- 2D: `NavigationRegion2D` (or navigation baked into TileSet) + `NavigationAgent2D` on the enemy.
- 3D: `NavigationRegion3D` with a baked mesh + `NavigationAgent3D`.
- Each physics frame: `agent.target_position = target`; move toward `agent.get_next_path_position()`.
- Update the target position a few times per second, not every frame, if there are many agents.

## Physics tips
- `CharacterBody` for things you control; `RigidBody` for things physics should push around; `StaticBody`/`AnimatableBody` for level geometry and moving platforms.
- Raycasts: `RayCast2D/3D` nodes for constant checks (ledge, ground); `PhysicsDirectSpaceState` queries for one-offs.
- Large worlds and fast objects: enable continuous collision detection on small fast rigid bodies.
