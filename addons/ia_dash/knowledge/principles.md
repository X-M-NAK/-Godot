# Engineering principles: simple first
> How much structure a Godot project needs, and how to avoid overengineering (and underengineering).

## The rule
Write the simplest code that solves today's problem clearly. Add structure when the code asks for it, not before.

- **KISS**: a direct `if`/`match` beats a framework.
- **YAGNI**: do not build for features nobody asked for ("we might need multiplayer later").
- **Rule of three**: copy once, copy twice, abstract on the third real use.
- **Small, reversible steps**: one change at a time, run the game, then continue.
- **Godot already is the architecture**: nodes, scenes, signals, resources and groups cover most needs. Use them before inventing layers.

## Signs of overengineering
- An interface or base class with only one implementation.
- A "Manager" autoload for every system (AudioManager, UIManager, EnemyManager...) when a node in the scene would do.
- A global event bus for messages that have one sender and one receiver.
- A node-based state machine for an object with 2–3 states (an `enum` + `match` is enough).
- Dependency-injection containers, service locators, factories for objects created in one place.
- Deep inheritance (`Entity > Character > Enemy > FlyingEnemy > Bat`) instead of small composable scenes.
- Generic "configurable everything" code where `@export` on a few variables would do.
- Object pools or caching without a profiler showing a problem.

## Signs of underengineering (time to add structure)
- The same block of code pasted in 3+ places.
- A script over ~400 lines doing several unrelated jobs.
- Nodes reaching far up or across the tree (`get_parent().get_parent()`, `get_node("/root/Main/UI/HUD/Label")`).
- Many boolean flags that must stay in sync (`is_jumping`, `is_attacking`, `is_dead`) → use a state enum.
- Gameplay numbers hard-coded everywhere → `@export` them or move them to a Resource.
- A change in one feature keeps breaking another.

## Decision checklist before adding an abstraction
1. What concrete problem does it solve right now?
2. Does Godot already have a feature for it (signal, group, Resource, AnimationPlayer, Timer)?
3. Will it be used in at least 2–3 places?
4. Is the code easier to read after the change?
If any answer is "no", keep it simple.

## When suggesting changes
- Fix the asked problem with the smallest clear change; mention bigger refactors as optional, with the reason.
- Prefer readable over clever. Prefer explicit over magic.
- Keep the user's existing style and structure unless it is causing the problem.
