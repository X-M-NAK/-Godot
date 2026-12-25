# 2D platformer recipes
> CharacterBody2D movement that feels good: acceleration, coyote time, jump buffering, variable jump, tiles, camera, combat boxes.

## Movement core
```gdscript
extends CharacterBody2D

@export var max_speed := 220.0
@export var acceleration := 1400.0
@export var friction := 1800.0
@export var jump_velocity := -420.0
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.12
@export var jump_cut := 0.5  # release early = lower jump

var _coyote := 0.0
var _buffer := 0.0

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_coyote = coyote_time if is_on_floor() else _coyote - delta
	_buffer = jump_buffer_time if Input.is_action_just_pressed("jump") else _buffer - delta

	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = jump_velocity
		_buffer = 0.0
		_coyote = 0.0
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut

	var dir := Input.get_axis("move_left", "move_right")
	var target := dir * max_speed
	var rate := acceleration if dir != 0.0 else friction
	velocity.x = move_toward(velocity.x, target, rate * delta)
	move_and_slide()
```
Optional feel upgrades (add only when asked): faster fall (multiply gravity when `velocity.y > 0`), max fall speed, separate air acceleration, apex hang time.

## States
Use an enum (`IDLE, RUN, JUMP, FALL, ...`) and pick the animation from it, instead of flags. Add wall-slide/dash states only when needed.

## Animation
- `AnimatedSprite2D` for frame animations; `AnimationPlayer` when you also animate hitboxes, sounds or properties.
- Flip with `sprite.flip_h = velocity.x < 0` only when `velocity.x != 0`.

## Levels
- Use `TileMapLayer` nodes (one per layer: ground, decoration, hazards). The old `TileMap` node is deprecated.
- Add physics layers and one-way collision in the TileSet; one-way platforms let the player jump through from below.
- Drop through one-way platforms by briefly disabling the collision mask bit or moving the body down 1 px.

## Camera
- `Camera2D` as a child of the player, with `position_smoothing_enabled`, limits set to the level bounds, and drag margins for look-ahead.
- Screen shake: offset the camera with a decaying random value; keep it short.

## Combat and pickups
- Hitbox (Area2D on the attacker) / Hurtbox (Area2D on the target) with their own collision layers.
- Pickups: Area2D + `body_entered`; check `body is Player` or the group, then `queue_free()`.
- Brief invincibility after a hit: a Timer + blinking via Tween on `modulate:a`.

## Checklist when movement "feels off"
- Is movement in `_physics_process` and using `delta`?
- Are gravity and jump velocity tuned together (jump height = v² / 2g)?
- Is there coyote time and jump buffering?
- Is the collision shape a capsule/rectangle slightly narrower than the sprite?
- Is physics interpolation or camera smoothing causing jitter (try Physics > Common > Physics Interpolation)?
