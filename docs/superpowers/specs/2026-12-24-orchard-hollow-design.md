# Orchard Hollow: Stage 1 Design

**Turing Dream Missions · Godot 4.7 · GDScript · PC first, consoles later**
Status: waiting for review. Builds on `GAME_DESIGN.md`, Draft 0.1. Where the two differ, this document wins for stage 1.

## Goal

Prove that herding sheep as Turing is fun, using one complete mission with placeholder art. Alongside it, prove that the hand-drawn look works in a 3D world, using one small art test.

Stage 1 succeeds when:

- A first-time player can bring all three sheep home without being told how.
- Both routes, the long way and the bridge, can be completed.
- The level is built from a data file, so another level can be made without new code.
- The art test looks like a sketchbook drawing while the camera is moving.

## Not in stage 1

Generated levels, stubborn sheep, sorting, the farm, the train, saving, Seattle, music, Turing's sit and head-tilt idle, final art for all eight directions, and camera easing near landmarks.

## World and camera

- The world is real 3D: ground, creek, fences, bridge and pen have height and collision. Trees and small props are flat drawings standing in it.
- The camera follows Turing smoothly. It **never orbits**: it always faces the same way, at a fixed downward tilt. It matches the perspective of the Orchard Hollow concept (`references/images/orchard-hollow.png`), only slightly higher: about 20 degrees, with the horizon and mountains always visible near the top of the screen. Tilt, distance and follow speed are adjustable in the editor.
- Characters are sprites facing the camera, anchored at their feet, each with a soft shadow on the ground.
- The renderer changes from Mobile to Forward+.

### Layout

- **Near bank:** the start, the open pen, one sheep just beyond the pen, the rock and the pressure plate.
- **Creek:** separates the banks. Neither Turing nor the sheep can enter the water.
- **Far bank:** the orchard and the other two sheep.
- **Long route:** a broad, permanent crossing far from the pen.
- **Shortcut:** a raised bridge beside the pen, lowered by the plate.

## Turing

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | WASD or arrows | Left stick |
| Bark | B | East button |
| Grab or release rock | F | West button |
| Pause: resume or restart | Esc | Menu |

- Movement is relative to the screen and continuous in every direction. The sprite shows the nearest of eight directions, without flickering between two when the angle is borderline.
- Bark has a short cooldown and a visible ring showing its reach.
- While dragging the rock, Turing moves slowly. He can still bark.

## Common sheep

Each sheep is one small state machine. Starting values below are for tuning, not promises.

| State | Behavior |
| --- | --- |
| Graze | Stands and eats, then sometimes wanders. |
| Wander | Strolls near where it last settled, preferring to stay near other sheep. |
| Alert | Turing is within 5 m: it stops and looks at him. |
| Flee | Turing is within 3.5 m: it moves away from him, staying loosely with nearby sheep and steering around obstacles. |
| Startled | A bark within 7 m: it runs away faster for 1.5 s and ignores the flock, so sheep scatter. |
| Slip | It is trying to flee but has barely moved for 0.75 s: it runs past Turing along the more open side. |
| Penned | It has crossed into the pen: it stays there and ignores Turing and barking. |

- Speeds: Turing 5 m/s, fleeing sheep 3.5 m/s, startled sheep 5 m/s.
- When Turing backs off, sheep calm down and return to grazing.
- Sheep that are only wandering never enter the pen or cross the creek, so the mission cannot solve itself.
- Sheep are steered only by Turing, the flock and obstacles. There is no hidden pull towards the pen, except a small nudge right at the gate so they do not catch on the posts.
- The three sheep wear different colored ribbons (blue, pink and yellow) so players can tell them apart.
- Each sheep has its own walking speed, wander frequency and attachment to the flock.

## Rock, plate, bridge and pen

- The rock is too heavy for sheep to move. It cannot enter the pen, the bridge or the permanent crossing, so it cannot block the mission.
- The bridge is down while the rock is on the plate. Turing's own weight does not trigger it.
- If the rock is removed while anyone is on the bridge, the bridge waits until it is clear before rising.
- Each sheep that enters the pen is secured. The third closes the gate, gathers the flock and shows a completion message with a replay option.
- Restart returns everything to its starting state.

## Structure

| File | Responsibility |
| --- | --- |
| `level_data.gd` | What a level contains: creek, crossings, bridges, pen, rocks, sheep, trees |
| `levels/orchard_1.tres` | The Orchard Hollow layout |
| `herding_level.tscn` / `.gd` | Builds a level from its data; completion, restart |
| `turing.tscn` / `.gd` | Input, movement, bark, dragging |
| `sheep.tscn` / `.gd` | State machine and its tuning values |
| `rock.tscn` / `.gd` | Being dragged, staying out of forbidden areas |
| `bridge.tscn` / `.gd` | Plate and bridge |
| `pen.tscn` / `.gd` | Securing sheep, closing the gate |
| `directional_sprite.gd` | Choosing one of eight directions, shared by Turing and sheep |

Turing announces a bark with a signal, and the level passes it to the sheep. The pen reports each secured sheep to the level. Sheep know Turing's position but nothing about the mission.

## Art

### Style rules

- The style target is `references/images/railway/apple-orchard.png`: cream paper showing through, scribbled hatching and rough ink edges.
- Dark, loose ink lines with pencil grain on everything, including menus.
- Shading by hatching, not smooth gradients. Hatching sticks to objects and does not slide with the camera.
- Turing has the richest color and darkest outline. Backgrounds are lighter and looser.
- Characters animate at about 12 drawings per second while moving smoothly through the world.

### Where the art comes from

Final art is generated with GPT for this project, following the style rules and markings here, then checked, cut out, aligned and animated for the game. Code-drawn art was tried on 2026-12-24 and rejected. Images found online are inspiration only and are never traced or shipped.

### Turing's markings

Taken from photos of the real Turing. These override every concept image. Left and right are **his own**.

| Part | Marking |
| --- | --- |
| Eyes | Right is pale blue, left is brown |
| Ears | Both black, floppy and feathered. The right has a small silver-white patch near the tip. The left is solid black. |
| Face | White blaze and muzzle, black nose, copper cheeks and eyebrows, small dark marks above the eyes |
| Body | Light silver-gray merle with a few **large** black patches: behind the shoulder, across the middle of the back, and a smaller one on the left thigh. Not many small spots. |
| Chest | Long, full white ruff |
| Front legs | Left: copper at the top with a tall white sock. Right: copper almost to the foot, with white toes. |
| Back legs | Copper with white feet |
| Tail | Big plume of mixed silver and charcoal with a white tip. It curls up over his back when he stands and trails behind him when he lies down. |

He wears a red bandana. Drawings are not mirrored, because that would swap his eyes and front legs.

### Art test

A separate scene with a Turing run cycle in one direction, one tree and a patch of ground, in the final style with the game camera. It is approved or revised before any other final art is made. Herding work does not wait for it.

## Testing

**Automated, run headless from the terminal:**

- Sheep flee away from Turing, settle when he leaves, scatter on a bark and escape a corner.
- Wandering sheep never enter the pen or cross the creek.
- Penned sheep stay penned.
- The bridge follows the plate and never rises under anyone.
- A scripted Turing completes the mission by each route.
- A second, tiny level file builds and can be completed with no code changes.

**By a person:** whether herding feels fair and fun, whether the solution is discoverable, the camera, and full playthroughs using only the keyboard and only a gamepad.
