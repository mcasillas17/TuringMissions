# Orchard Hollow Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One complete herding mission with placeholder art, plus a small scene that tests the hand-drawn style.

**Architecture:** A 3D level where every walkable surface is at y = 0, so nothing needs gravity. Turing, sheep and rock are `CharacterBody3D` nodes drawn as camera-facing sprites. The level is built at load from a `LevelData` resource. Pieces talk through signals, and only the level knows about the mission.

**Tech Stack:** Godot 4.7.2 standard build, GDScript, Jolt physics. Python 3 standard library for generating SVG art. No addons.

**Spec:** `docs/superpowers/specs/2026-12-24-orchard-hollow-design.md`

## Global Constraints

- Statically typed GDScript. Renderer is Forward+.
- The camera never orbits. Tilt is 20 degrees, matching the concept art, with the horizon always in view. Tilt, distance and follow speed are exported.
- Speeds: Turing 5 m/s, fleeing sheep 3.5 m/s, startled sheep 5 m/s. Radii: alert 5 m, flee 3.5 m, bark 7 m.
- Every tuning value is an `@export` or a named constant at the top of its file.
- Sprites are never mirrored. Characters animate at 12 drawings per second.
- The game never loads files from `references/` directly. Approved GPT art is cut out and copied into `art/`. Images found online are never traced or shipped. Turing's photos never enter the repo.
- Commit locally on the `orchard-hollow` branch. Do not push.

**Axes:** +x is screen right, +z is towards the camera. The camera looks towards -z.

**Collision layers**

| Layer | Name | Collides with |
| --- | --- | --- |
| 1 | world | - |
| 2 | turing | 1, 4 |
| 3 | sheep | 1, 4, and 6 while calm |
| 4 | rock | 1, 5 |
| 5 | rock_barrier | - |
| 6 | wander_barrier | - |

Turing and sheep never block each other, so a cornered sheep can slip past him.

**Layout of `levels/orchard_1.tres` (metres, x and z)**

| Thing | Position |
| --- | --- |
| Map edge | x -20 to 20, z -16 to 14 |
| Creek | z -3 to 0, full width |
| Permanent crossing | x -18 to -13 |
| Bridge | x 3 to 5.5 |
| Pen | x 8 to 16, z 4 to 11; gate opening on the west side, z 6 to 9 |
| Turing's start | (5, 12) |
| Sheep | blue (1, 7), pink (1, -9), yellow (-4, -11) |
| Rock / plate | (-6, 11) / (0, 2) |

## Review Focus

1. **Turing standing exactly on a sheep:** it still picks a direction and moves; positions never become invalid. (Task 3)
2. **Rock dragged into a map corner:** it can be dragged back out. (Task 4)
3. **Two sheep entering the pen in the same frame:** each counts exactly once. (Task 5)
4. **Finishing while Turing is in the pen or a direction is held:** he stops, nothing breaks, and replay works. (Task 6)
5. **Restarting while paused and dragging the rock:** the new attempt is unpaused, with nothing held. (Task 7)

---

### Task 1: Project setup, test runner and eight-direction sprite

**Files:**
- Modify: `project.godot`, `.gitignore`
- Create: `tests/run.gd`, `tests/run.sh`, `tests/test_directional_sprite.gd`
- Create: `game/directional_sprite.gd`, `tools/make_placeholders.py`, `art/placeholder/turing.svg`, `art/placeholder/sheep.svg`

**Interfaces:**
- Produces: `class_name DirectionalSprite extends Sprite3D` with `static func nearest_row(dir: Vector3, current_row: int) -> int`, `func face(dir: Vector3) -> void`, `var moving: bool`, `var row: int`
- Produces: `tests/run.sh [filter]`. Test files are `tests/test_*.gd`, extend `RefCounted`, and have `func test_x(t) -> void` methods that may `await`.
- Produces: the runner passed as `t`, with `t.check(condition: bool, message: String)`, `t.add(node: Node) -> Node` (freed after each test) and `t.seconds(s: float)` (awaitable, counted in physics ticks)

- [ ] **Step 1: Save a baseline.** Add `references/` to `.gitignore` (about 190 MB, including a 63 MB zip). Commit the project files, `GAME_DESIGN.md` and `docs/` on `main` as `chore: project baseline and design docs`, then run `git switch -c orchard-hollow`.
- [ ] **Step 2: Configure the project.** Set `rendering/renderer/rendering_method` to `forward_plus` and replace `"Mobile"` with `"Forward Plus"` in `config/features`. Name the six collision layers. Add these input actions with a 0.2 deadzone, using physical keycodes:

| Action | Keys | Gamepad |
| --- | --- | --- |
| `move_left` / `move_right` / `move_up` / `move_down` | A, D, W, S and arrows | Left stick |
| `bark` | B | East button |
| `grab` | F | West button |
| `pause` | Esc | Start |

- [ ] **Step 3: Write the test runner.** `run.gd` extends `SceneTree`, runs every matching test in turn, prints each failure, and prints `ALL PASSED` only when no check failed. `run.sh` runs Godot with `--headless --import`, then with `--headless --fixed-fps 60 --quit-after 200000 --script tests/run.gd -- [filter]`. It exits non-zero if the output contains `SCRIPT ERROR` or lacks `ALL PASSED`; this also catches a test that crashes mid-`await`. Default the binary to `/Applications/Godot.app/Contents/MacOS/Godot`, overridable with `GODOT`.
- [ ] **Step 4: Prove the runner can fail.** Run it with a temporary `t.check(false, "x")` and confirm a non-zero exit, then remove that line.
- [ ] **Step 5: Write the failing sprite tests.** Rows are 0 E, 1 SE, 2 S, 3 SW, 4 W, 5 NW, 6 N, 7 NE.

```gdscript
func test_all_eight_directions(t) -> void:
    for row in 8:
        var a := row * PI / 4.0
        t.check(DirectionalSprite.nearest_row(Vector3(cos(a), 0, sin(a)), (row + 4) % 8) == row, "row %d" % row)

func test_borderline_angle_keeps_current_row(t) -> void:
    var a := deg_to_rad(25.0)  # just past the 22.5 degree E/SE border
    var dir := Vector3(cos(a), 0, sin(a))
    t.check(DirectionalSprite.nearest_row(dir, 0) == 0, "stays E")
    t.check(DirectionalSprite.nearest_row(dir, 1) == 1, "stays SE")

func test_zero_direction_keeps_current_row(t) -> void:
    t.check(DirectionalSprite.nearest_row(Vector3.ZERO, 5) == 5, "unchanged")
```

- [ ] **Step 6: Run `tests/run.sh directional`.** Expected: FAIL, `DirectionalSprite` not found.
- [ ] **Step 7: Implement `DirectionalSprite`.** Keep the current row until the angle is 8 degrees past the border. The sheet has 8 rows and 4 columns: column 0 is standing, and all four play at 12 fps while `moving`. Use full billboard, alpha-cut discard, and an offset that puts the feet at the origin. Add a child shadow: a flat, soft, dark ellipse at y = 0.02.
- [ ] **Step 8: Generate placeholders.** `make_placeholders.py` writes both sheets as simple shapes whose facing is obvious in every row. Turing is silver with a red bandana; the sheep is cream with a dark face and a white ribbon area that can be tinted by `modulate` on a separate `Ribbon` sprite.
- [ ] **Step 9: Run `tests/run.sh`.** Expected: `ALL PASSED`.
- [ ] **Step 10: Commit** as `feat: test runner and eight-direction sprites`.

---

### Task 2: Turing

**Files:**
- Create: `game/turing.tscn`, `game/turing.gd`, `tests/test_turing.gd`

**Interfaces:**
- Consumes: `DirectionalSprite`
- Produces: `class_name Turing extends CharacterBody3D` with `signal barked(origin: Vector3)`, `func bark() -> void`, `var can_control: bool = true`, `const SPEED := 5.0`, `const BARK_RADIUS := 7.0`, `const BARK_COOLDOWN := 0.6`

- [ ] **Step 1: Write the failing tests.** Drive movement with `Input.action_press` / `action_release`, releasing everything at the end of each test.

```gdscript
# test_moves_at_full_speed:       hold move_right 1 s -> x between 4.5 and 5.1, abs(z) < 0.01
# test_diagonal_is_not_faster:    hold move_right + move_down 1 s -> distance <= 5.1
# test_up_moves_away_from_camera: hold move_up 0.5 s -> z < -2
# test_bark_has_cooldown:         bark() twice in one frame -> 1 signal; after 0.7 s bark() -> 2 signals
# test_no_control_means_no_move:  can_control = false, hold move_right 0.5 s -> has not moved; bark() emits nothing
```

- [ ] **Step 2: Run `tests/run.sh turing`.** Expected: FAIL.
- [ ] **Step 3: Implement.** Capsule radius 0.35. Read movement with `Input.get_vector`. `bark()` shows a flat ring that grows to `BARK_RADIUS` and fades over 0.4 s.
- [ ] **Step 4: Run `tests/run.sh`.** Expected: `ALL PASSED`.
- [ ] **Step 5: Commit** as `feat: Turing moves and barks`.

---

### Task 3: Sheep

**Files:**
- Create: `game/sheep.tscn`, `game/sheep.gd`, `tests/test_sheep.gd`

**Interfaces:**
- Consumes: `DirectionalSprite`
- Produces: `class_name Sheep extends CharacterBody3D` with `enum State { GRAZE, WANDER, ALERT, FLEE, STARTLED, SLIP, PENNED }`, `var state: State`, `var turing: Node3D`, `var flock: Array[Sheep]`, `var nudge: Vector3`, `func hear_bark(origin: Vector3) -> void`, `func secure(rest_spot: Vector3) -> void`
- Exports: `ribbon_color: Color`, `rng_seed: int`, `wander_speed: float = 1.2`, `wander_wait: float = 4.0`, `flock_pull: float = 0.3`

- [ ] **Step 1: Write the failing tests.** Use a plain `Node3D` as Turing and build walls from `StaticBody3D` boxes on layer 1.

```gdscript
# test_alert_then_flee:          Turing 4.5 m away -> ALERT, speed 0; moved to 3 m -> FLEE and distance grows
# test_reverses_from_other_side: Turing at +x -> sheep moves -x; Turing at -x -> sheep moves +x
# test_settles_when_left_alone:  FLEE, then Turing 20 m away for 1 s -> GRAZE or WANDER
# test_bark_scatters:            two sheep 1 m apart, bark between them -> both STARTLED, gap after 1.5 s > 4 m
# test_bark_out_of_range:        bark 7.5 m away -> not STARTLED
# test_escapes_corner:           sheep in a corner, Turing 1.5 m out on the diagonal for 6 s -> sheep over 3 m from the corner
# test_turing_on_top_of_sheep:   same position -> after 0.5 s position is finite and distance > 0.5 m
# test_penned_ignores_everything: secure(spot), Turing beside it, bark -> stays PENNED and ends within 0.5 m of spot
# test_wander_stops_at_barrier:  sheep inside a 4 m box of layer 6 walls, 60 s -> never leaves the box
# test_flee_passes_barrier:      Turing pushes sheep at a layer 6 wall -> sheep gets through
```

- [ ] **Step 2: Run `tests/run.sh sheep`.** Expected: FAIL.
- [ ] **Step 3: Implement the state machine.**

| State | Enter | Leave | Movement |
| --- | --- | --- | --- |
| GRAZE | start; Turing beyond 5 m | after `wander_wait` × 0.5 to 1.5, to WANDER | none |
| WANDER | from GRAZE | arrived or 4 s, to GRAZE | `wander_speed` to a point within 4 m of where it settled, blended towards the flock center by `flock_pull` |
| ALERT | Turing within 5 m while calm, or FLEE with Turing between 3.5 m and 5 m for 0.5 s | nearer or farther | none; faces Turing |
| FLEE | Turing within 3.5 m | see ALERT; beyond 5 m, to GRAZE | 3.5 m/s |
| STARTLED | `hear_bark` within 7 m, unless SLIP or PENNED | after 1.5 s, to FLEE or GRAZE by distance | 5 m/s, no flock pull |
| SLIP | FLEE or STARTLED and moved under 0.3 m in 0.75 s | after 1.2 s, to FLEE | 5 m/s in one fixed direction |
| PENNED | `secure()` | never | walks to `rest_spot`, then stands |

Capsule radius 0.4. Layer 6 is in the mask only for GRAZE, WANDER and ALERT. Steering, which the tests do not fully determine:

```gdscript
func _flee_direction() -> Vector3:
    var away := global_position - turing.global_position
    away.y = 0.0
    # Standing exactly on the sheep gives no direction, so use the way it already faces.
    away = away.normalized() if away.length() > 0.01 else _facing
    var dir := away + nudge
    if state == State.FLEE:
        dir += _to_flock_center() * flock_pull   # unit vector, or zero with no unpenned sheep within 6 m
    dir = dir.normalized()
    var hit := _cast(dir, 1.2)                   # ray on layers 1 and 4; empty when clear
    if hit:
        var along := dir.slide(hit.normal)
        if along.length() > 0.2:                 # head-on gives no sideways direction; SLIP handles it
            dir = along.normalized()
    return dir

func _slip_direction() -> Vector3:
    # Past Turing, 50 degrees to whichever side has more room.
    var to_turing := -_away_from_turing()
    var left := to_turing.rotated(Vector3.UP, deg_to_rad(50.0))
    var right := to_turing.rotated(Vector3.UP, deg_to_rad(-50.0))
    return left if _clearance(left, 4.0) >= _clearance(right, 4.0) else right
```

- [ ] **Step 4: Run `tests/run.sh`.** Expected: `ALL PASSED`.
- [ ] **Step 5: Commit** as `feat: common sheep behavior`.

---

### Task 4: Rock, plate and bridge

**Files:**
- Create: `game/rock.tscn`, `game/rock.gd`, `game/bridge.tscn`, `game/bridge.gd`, `tests/test_rock_and_bridge.gd`
- Modify: `game/turing.gd`

**Interfaces:**
- Consumes: `Turing`, `Sheep`
- Produces: `class_name Rock extends CharacterBody3D` (group `rocks`) with `func drag(wanted: Vector3) -> Vector3`, which moves the rock and returns its real velocity
- Produces: `class_name Bridge extends Node3D` with `var lowered: bool`; children `Plate` (Area3D, moved by the level), `Deck`, `Occupied` (Area3D) and `Gap` (StaticBody3D, layer 1)
- Adds to `Turing`: `func toggle_grab() -> void`, `var held_rock: Rock`, `const DRAG_SPEED := 2.0`, `const GRAB_RANGE := 1.5`

- [ ] **Step 1: Write the failing tests.**

```gdscript
# test_drag_is_slow:               grab, hold move_right 1 s -> rock moved 1.7 to 2.1 m, Turing the same
# test_grab_needs_range:           rock 2 m away -> held_rock == null
# test_can_bark_while_dragging:    bark() while holding -> signal emitted, still holding
# test_rock_stops_at_barrier:      drag into a layer 5 wall for 3 s -> rock never passes it
# test_rock_leaves_corner:         drag into a corner, release, grab again, pull out 1 s -> moved over 1.5 m
# test_rock_lowers_bridge:         rock on plate -> lowered, a sheep-sized body can cross
# test_turing_does_not_trigger:    Turing on plate -> not lowered
# test_bridge_waits_for_occupants: lowered, sheep on deck, rock removed -> still lowered; sheep leaves -> raised
```

- [ ] **Step 2: Run `tests/run.sh rock`.** Expected: FAIL.
- [ ] **Step 3: Implement.** Rock radius 0.6, plate radius 0.6 with a mask of layer 4 only. While held, Turing uses the velocity returned by `drag()`, so both stop together; add a collision exception between them and release automatically beyond 2.2 m. `Occupied` covers the deck plus 0.3 m and masks layers 2 and 3. `Gap` switches on the moment the bridge starts to rise; the deck swing is a 0.4 s visual tween.
- [ ] **Step 4: Run `tests/run.sh`.** Expected: `ALL PASSED`.
- [ ] **Step 5: Commit** as `feat: rock, plate and bridge`.

---

### Task 5: Pen

**Files:**
- Create: `game/pen.tscn`, `game/pen.gd`, `tests/test_pen.gd`

**Interfaces:**
- Consumes: `Sheep.secure`, `Sheep.nudge`
- Produces: `class_name Pen extends Node3D` with `signal sheep_secured(total: int)`, `func close_gate() -> void`, `var closed: bool`

- [ ] **Step 1: Write the failing tests.**

```gdscript
# test_secures_once:           sheep enters -> signal total 1; 5 s later still 1 signal, state PENNED
# test_two_in_the_same_frame:  two sheep placed inside together -> totals 1 then 2, different rest spots
# test_nudge_only_at_gate:     fleeing sheep 1 m from the gate and 1 m off center -> nudge points to the center line;
#                              3 m from the gate -> nudge == Vector3.ZERO
# test_closed_gate_blocks:     close_gate() -> a body moving at the opening does not enter
```

- [ ] **Step 2: Run `tests/run.sh pen`.** Expected: FAIL.
- [ ] **Step 3: Implement.** The pen's origin is the middle of the gate opening, with the interior towards +x. The securing area starts 1 m inside. Rest spots are (5, -1.5), (5.5, 0) and (5, 1.5), relative to the gate. The nudge area reaches 1.5 m out from the gate; nudge strength is 0.35 and only ever sideways, towards the center line. Reset `nudge` to zero when a sheep leaves the area. Put layer 5 and layer 6 barriers across the opening.
- [ ] **Step 4: Run `tests/run.sh`.** Expected: `ALL PASSED`.
- [ ] **Step 5: Commit** as `feat: pen secures sheep`.

---

### Task 6: Orchard Hollow level and both routes

**Files:**
- Create: `game/level_data.gd`, `levels/orchard_1.tres`, `game/herding_level.tscn`, `game/herding_level.gd`, `game/follow_camera.gd`, `tests/driver.gd`, `tests/test_orchard_hollow.gd`
- Modify: `project.godot` (main scene)

**Interfaces:**
- Consumes: everything above
- Produces: `class_name LevelData extends Resource`, exporting `bounds: Rect2`, `creek: Rect2`, `crossings: Array[Rect2]`, `bridges: Array[Rect2]`, `plates: Array[Vector2]` (one per bridge, same order), `pen: Vector2` (middle of the gate opening), `rocks: Array[Vector2]`, `turing_start: Vector2`, `sheep_positions: Array[Vector2]`, `sheep_ribbons: Array[Color]`, `trees: Array[Vector2]`. Vector2 and Rect2 hold x and z.
- Produces: `class_name HerdingLevel extends Node3D` with `@export var data: LevelData`, `signal progress(total: int, goal: int)`, `signal completed`, `func restart() -> void`, and `turing: Turing`, `sheep: Array[Sheep]`, `rocks: Array[Rock]`, `bridges: Array[Bridge]`, `pen: Pen`, `camera: Camera3D`

- [ ] **Step 1: Write `tests/driver.gd`,** which plays through the real input actions. `go_to(point)` holds movement towards a point until within 0.4 m. `herd(sheep, waypoints)` repeats, for each waypoint: aim for the spot 2.5 m behind the sheep on the line from the waypoint; if Turing is on the wrong side, circle at 5.5 m first; stop when the sheep is within 1.5 m of the waypoint or PENNED. Fail after 240 simulated seconds.
- [ ] **Step 2: Write the failing tests.**

```gdscript
# test_bridge_route:              drag rock to plate, herd all three, far sheep over the bridge -> completed emitted once, pen.closed
# test_long_route:                never touch the rock, far sheep over the permanent crossing -> completed emitted once
# test_does_not_solve_itself:     Turing idle for 300 s -> 0 secured, every sheep still on its starting bank
# test_creek_blocks:              Turing holds move_up at x = 10 for 5 s -> z > 0; bridge raised, same at x = 4
# test_rock_cannot_block:         rock dragged at the pen gate, bridge and crossing -> enters none of them
# test_finish_with_input_held:    third sheep secured while Turing is in the pen holding move_right -> he stops, no errors
# test_other_level_works:         LevelData made in the test: no bridge or rock, one sheep on the near bank -> completes, progress(1, 1)
# test_camera_never_turns:        Turing visits all four corners -> camera rotation unchanged, Turing always on screen
```

- [ ] **Step 3: Run `tests/run.sh orchard`.** Expected: FAIL.
- [ ] **Step 4: Build the level from data.** Fill in `orchard_1.tres` from the layout table; `herding_level.gd` creates everything in `_ready()` and contains no Orchard-specific positions. The pen is always 8 by 7 m, opening west. The creek is sunk 0.5 m and split into blocking segments around the crossing and bridge. Put layer 5 and layer 6 barriers, 0.2 m thick, at both ends of the bridge and crossing. Trees and fences are simple shapes, with loose wool tufts by the gate and trees kept clear of both routes. Connect `barked` to every sheep, use its index as its seed, and vary `wander_speed`, `wander_wait` and `flock_pull` by up to 25% from that seed. `FollowCamera` exports `tilt_degrees = 20.0`, `distance = 11.0` and `follow_speed = 5.0`.
- [ ] **Step 5: Handle completion.** When every sheep is secured: close the gate, set `can_control = false`, then emit `completed`. `restart()` unpauses the tree and reloads the current scene.
- [ ] **Step 6: Run `tests/run.sh`.** Expected: `ALL PASSED`. If a route fails, fix the driver or the layout, and update the layout table here. Do not weaken a sheep rule to make a route pass.
- [ ] **Step 7: Look at it.** Run the scene with `--write-movie <scratchpad>/orchard.png --quit-after 60`, open a frame, and confirm the pen, a sheep and Turing are visible from the start.
- [ ] **Step 8: Commit** as `feat: Orchard Hollow mission`.

---

### Task 7: Counter, pause and completion screens

**Files:**
- Create: `game/hud.tscn`, `game/hud.gd`, `tests/test_hud.gd`
- Modify: `game/herding_level.tscn`

**Interfaces:**
- Consumes: `HerdingLevel.progress`, `completed`, `restart()`
- Produces: `class_name Hud extends CanvasLayer` with `func pause() -> void`, `func resume() -> void`

- [ ] **Step 1: Write the failing tests.**

```gdscript
# test_counter:                    progress(2, 3) -> text "2 / 3"
# test_pause_stops_the_world:      pause() -> tree paused, "Resume" has focus; resume() -> unpaused
# test_completed_screen:           completed -> "Play again" visible and focused; pause() does nothing
# test_restart_while_dragging:     holding the rock and paused, press Restart -> unpaused, held_rock == null, counter "0 / 3"
# test_controller_unplugged:       joy_connection_changed(0, false) during play -> paused
```

- [ ] **Step 2: Run `tests/run.sh hud`.** Expected: FAIL.
- [ ] **Step 3: Implement.** The HUD always processes. Exact text: `Paused`, `Resume`, `Restart`, `All three sheep are home!`, `Play again`. A corner label reads `Move: WASD / stick   Bark: B / east button   Grab: F / west button`. Menus work with keyboard or gamepad alone.
- [ ] **Step 4: Run `tests/run.sh`.** Expected: `ALL PASSED`.
- [ ] **Step 5: Commit** as `feat: counter, pause and completion screens`.
- [ ] **Step 6: Human playtest.** Ask the user to play with keyboard only and gamepad only, and to judge whether herding feels fair, whether the solution is discoverable, and the camera. Record tuning changes in the spec's starting values.

---

### Task 8: Art test

**Outcome (2026-12-24):** built, shown to the user and rejected; the files were removed. Final art now comes from GPT. The steps below are kept as a record. The replacement test puts GPT's approved run cycle into the game first.

Depends only on Task 1. It can run at any point after it.

**Files:**
- Create: `tools/draw_art_test.py`, `art/test/turing_run_east.svg`, `art/test/tree.svg`, `art/test/ground.svg`, `art_test/art_test.tscn`, `art_test/art_test.gd`

- [ ] **Step 1: Draw original art as generated SVG.** The script has one shared ink function (dark, wobbly, overshooting strokes of varying width) and one shared hatching function, both seeded so output is repeatable. Follow the spec's style rules and markings table. Turing runs east in 6 frames, so his **right** side shows: blue eye, black ear with a silver-white patch near the tip, copper front leg with white toes, large black patches, plume tail with a white tip, red bandana.
- [ ] **Step 2: Build the scene.** Turing runs in place at 12 drawings per second beside the tree, on hatched ground, while a camera with the game's tilt and distance slides from side to side.
- [ ] **Step 3: Capture and inspect.** Record 3 seconds with `--write-movie` and open several frames. Check that the hatching stays fixed to the ground, no frame drops a marking, and Turing is the strongest thing on screen. Redraw until all three hold.
- [ ] **Step 4: Commit** as `feat: hand-drawn style test`.
- [ ] **Step 5: Stop for approval.** Show the user the frames and how to run the scene. No other final art is made until they approve the look.
