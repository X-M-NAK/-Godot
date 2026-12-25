# Performance, debugging and testing
> Measure before optimizing, the usual real wins, and how to debug and test Godot projects.

## Performance: measure first
1. Run the game and open Debugger > Profiler / Monitors (FPS, process time, physics time, draw calls, object count).
2. Find the actual hot spot. Optimize only that.
3. Re-measure.

## Usual real wins
- Turn off processing for things that are idle or off-screen (`VisibleOnScreenEnabler2D/3D`, `set_physics_process(false)`).
- Replace per-frame `get_node()`/`find_child()` with `@onready` references.
- Avoid creating Arrays/Dictionaries/strings every frame in hot loops.
- Use static typing in hot code.
- Use `Timer`s or signals instead of checking a condition every frame.
- Many identical sprites/meshes: `MultiMeshInstance2D/3D`; many particles: `GPUParticles`.
- Heavy loading: background loading (`ResourceLoader.load_threaded_request`).
- Physics: simple collision shapes (circles/capsules/boxes), fewer active bodies, sensible collision masks.
- Pooling only for objects spawned in large numbers per second, after profiling.

## Debugging
- Breakpoints (click the gutter or `breakpoint` keyword), step through, inspect variables in the Debugger.
- Remote scene tree (Scene dock > Remote while the game runs) to inspect live nodes and properties.
- `print()`, `print_debug()` (with file:line), `push_warning()`, `push_error()`.
- `assert(condition, "message")` for things that must never happen (only runs in debug builds).
- Visible collision shapes / navigation: Debug menu toggles.
- Errors from signals: check the connection target exists and the argument count matches.

## Testing
- Make scenes runnable on their own (F6) with sensible defaults: the fastest test loop.
- Small test scenes for tricky mechanics (a room to test the jump, an arena for one enemy).
- Unit tests: the GUT or gdUnit4 addons; test pure logic (damage formulas, inventory, save/load), not visuals.
- Keep logic that needs tests in plain functions or RefCounted classes so it is easy to call.

## Exports
- Check Project > Export presets early; test an exported build before deadlines.
- `OS.is_debug_build()` to hide debug tools in release.
- Files under `res://` are read-only in exports; write to `user://`.
