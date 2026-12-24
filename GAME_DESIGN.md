# Turing Dream Missions

**Game design spec · Draft 0.1 · PC, Mac and console · Godot 4.7**

Turing falls asleep at home and wakes up on his Dream Farm. A steam train is waiting. Today he might have to coax three wandering sheep back through an orchard, or launch himself over a Seattle rooftop to rescue a kitten. The player walks Turing onto the train, explores the destination and figures out who needs help and how to reach them.

The two dreams ask different questions. **The Mini Shepherd** asks where Turing should stand to make someone else move. **Super Turing** asks where he can go if he combines two powers before his paws touch the ground.

## Design direction

These are the decisions carried forward from the design conversations. The playable examples and controls below are proposals for testing them.

- **Let players discover the job.** The station gives them a reason to travel. The destination reveals the problem through tracks, sounds, sightlines and behavior. Give each mission more than one solution.
- **Teach through play.** Let the player see a reaction, try it safely, then use it in a puzzle. Make mistakes easy to recover from. Difficulty comes from combining familiar rules.
- **Keep Turing recognizable.** His markings, movement and small habits carry across dreams. A cape changes what he can do. He still sits down and looks up at the player when left alone.
- **Build two kinds of adventure.** Herding and superhero traversal share a farm, railway and illustrated world. Each dream has its own rules and camera behavior.

### Dream Farm and the train

The farm is the playable home screen. Frame the cottage, pasture and railway together so the player can orient themselves, then follow Turing as he explores. Keep the farm inhabited and worth wandering through. A swing, chickens, a pond and a mailbox give the walk to the platform some character.

Blend the Pacific Northwest and Mexico City in the landscape. A jacaranda shades a terracotta roof, with evergreens and a snowy peak behind the station. Carry those influences into distinct destinations, including Seattle rooftops and the canals of Xochimilco.

1. **Find a job.** A waiting train signals available departures. A special location on the farm can host a temporary event.
2. **Board.** Choose a destination and walk Turing into the carriage. Show him leaving the farm. Load a separate playable location for the mission.
3. **Explore and solve.** Find the animal in trouble, read the terrain and choose a route. Let the player change plans midway.
4. **Come home.** Show the result in the world, return to the farm and make it easy to replay or take another train.

### Worlds and the Dream train

Each world has its own train and its own set of fixed, handmade levels that get steadily harder. They are the same for every player and teach one new idea at a time.

The **Dream train** is separate. It offers a newly generated level on every ride. Finishing a world's fixed levels adds that world to the Dream train, so generated levels only use rules the player already knows. They get harder as the player wins.

Generated levels follow these rules:

- They are assembled from handmade pieces so they still look designed.
- A route is only blocked if the way to open it can be reached.
- Every level is confirmed solvable before the player sees it.
- Difficulty is a budget spent on more sheep, stubborn sheep, sorting, longer routes and extra steps.

Build order: Orchard level 1, more Orchard levels, Orchard on the Dream train, Seattle, then Seattle on the Dream train.

### The Mini Shepherd

The player guides sheep by positioning Turing, barking and changing the terrain. Walking around the flock changes its direction. Backing off gives the animals room to settle. Apples made the early puzzle too easy, so the first mission teaches positioning without a food lure.

| Situation | What the player should see |
| --- | --- |
| Turing approaches a common sheep | It looks up, then moves away from him. Approaching from the other side reverses its path. |
| Turing crowds a stubborn sheep | It stands its ground. A nearby bark moves it away from Turing. It can still wander on its own. |
| Turing leaves the flock alone | Individuals graze, rest, investigate points of interest or rejoin companions. |
| A gate opens or a bridge lowers | The route becomes available to Turing and the sheep. The player can use it in either direction. |
| A mixed flock reaches a fork | Distinctive silhouettes on the pen signs show which breed belongs where. |

**Individual behavior.** Build each sheep's behavior graph at runtime from a breed template. Keep the response to herding fixed by breed. Vary compatible traits such as curiosity, preferred grazing spots, walking speed and how closely the sheep follows others. Two stubborn sheep can spend their idle time differently. Both still need a bark to be driven.

**Progression.** Start with one breed and one pen. Introduce a second response in isolation, then ask the player to sort a mixed flock. Add gates, a rock that can hold down a pressure plate, and a bridge the player can reconnect or lower. A harder puzzle should give the player a reason to decide which route to open and which sheep to move first.

### Super Turing

Explore a connected rooftop maze in three dimensions. The camera helps the player spot a route. The powers let Turing travel it.

| Action | Movement and world response | Camera intent |
| --- | --- | --- |
| Explore | Walk the roof, inspect obstacles and choose a launch point. | Three-quarter view shows the destination and neighboring roofs. |
| Super Jump | Launch high from the ground. At the apex, enter a short, steerable glide that loses altitude. | Rise toward an overhead view so the next fan and landing area are visible. |
| Cross a fan | An active updraft propels Turing upward again. He can resume gliding without landing or pressing Jump again. | Keep his shadow, the fan and the next target in frame. |
| Super Zoomies | Dash in the chosen direction, on the ground or mid-glide. Break cracked barriers on impact. Solid walls block him. | Swing toward a side view so the player can read the dash line and impact. |

**The defining combination** is a Super Jump into a glide, a lift from a fan, then midair Zoomies through a fragile wall. The player must be able to trigger the dash during the camera transition. Label the launch action **Super Jump** in every prompt and menu. Gliding is one phase of that power.

Use height, fan placement and breakable surfaces to shape routes. A player who holds Jump over empty space eventually descends. Make cracks and moving air legible from the preceding safe roof so the player can plan before committing.

## Art, animation and camera

Use a real 3D world for height, collision, depth and occlusion. Place hand-drawn 2D characters and illustrated scenery in that space. Use the colored **Orchard Hollow** concept for the everyday three-quarter composition. Use the **Rooftop Maze** sunset skyline for the visible pencil strokes, layered color and crosshatching. Carry the same hand across Turing, sheep, train, roofs, brickwork, props and interface.

- **Character identity.** Preserve Turing's coat pattern, facial markings and colors across poses and costumes. Compare against the earlier preferred character drawing before approving a sprite sheet. The later rooftop screenshot is a background reference only.
- **Eight directions.** Animate movement facing north, northeast, east, southeast, south, southwest, west and northwest on screen. Keep movement continuous between directions. Check the diagonals and asymmetric markings as the camera turns.
- **Idle.** After about five seconds of inactivity on safe ground, Turing sits. Three seconds later he looks toward the camera and tilts his head. Movement or an action interrupts the pose immediately.
- **Framing.** Start a little higher than Orchard Hollow for navigation and herding. Test roughly 10% of the remaining tilt toward overhead. Ease back to the concept angle near fixed landmarks such as gates and the train. Keep wandering sheep from triggering repeated camera shifts.

## Proposed first playable build

Build a small, offline, single-player loop in the existing Godot project. Offer both jobs at the station from the start. Handcraft the layouts so playtests can isolate sheep behavior, camera changes and movement. The location names and scenarios draw on earlier prototypes. The layouts, bindings and recovery rules here are working proposals.

### Orchard Hollow · Bring three sheep home

From the station path, the player sees an empty pen, tufts of wool on the open gate and a sheep grazing just beyond it. Approaching head-on pushes the sheep farther away. Walking around it lines it up with the gate. Two more sheep are across the creek.

- **Long route.** Circle the orchard and ease the sheep across a broad, permanent crossing.
- **Shortcut.** Drag a rock onto a plate to lower a bridge beside the pen. Leave the rock in place and guide the flock across.
- **Finish.** Each sheep that crosses into the pen stays there. The third delivery closes the gate and brings the flock together. Either route, or a mix of both, works.

For a follow-up test, keep one common sheep and add two stubborn sheep and a second pen. Give one stubborn sheep a preference for resting under the tree and the other a tendency to explore. Put matching carvings on the pen gates. A wrong delivery leaves the sheep free to move. Only the correct pen secures it. This tests sorting before building a larger Xochimilco mission.

### Seattle · Clock Tower Rescue

A kitten calls from the clock tower above the market. A striped awning points toward a cracked wall. A scrap of paper rising above a roof vent shows what the fan does. Let the player break a low barrier and experiment with a fan over safe ground before the first gap.

- **High route.** Super Jump from the awning, glide into the fan and use the extra height to dash through a cracked upper wall. Land beside the tower.
- **Low route.** Break a street-facing barrier with ground Zoomies. Follow the longer service roof, then Super Jump across a gap into a fan's updraft and glide to the tower balcony.
- **Finish.** Reach the kitten and interact to bring it to safety. A missed landing returns Turing to his last safe perch. Broken walls stay open for the attempt.

For the first test, allow one airborne dash between takeoff and landing. A fan restores height only. Preserve the chosen dash direction through camera motion and resume descent after the dash. Test whether the player can judge the gap and chain the moves without fighting the camera.

### Proposed controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | WASD or arrows | Left stick |
| Interact, board, open gate | E | South face button |
| Grab or release a rock | F | West face button |
| Bark | B | East face button |
| Super Jump | Space | Right bumper |
| Super Zoomies | Q | Left bumper |
| Pause, retry or return to farm | Esc | Menu / Options |

Trigger powers directly so the player can steer and chain them in the air. Show prompts for the active device and only the actions available in the current dream. Save completed jobs locally on return. A replay starts with a fresh puzzle and retains the completion record.

### Playtest checks

| Check | Pass condition |
| --- | --- |
| Full journey | With either keyboard or controller alone, board, play each destination, return and replay. Both completions survive a restart. |
| Discovery | A first-time player can identify who needs help and demonstrate a solution without a spoken walkthrough. |
| Herding | Complete both orchard routes. Let sheep wander, then recover them. In the follow-up test, the two stubborn sheep choose different idle activities. Neither yields to proximity and both respond to barking. |
| Sorting | A sheep in the wrong pen can be guided out. A correct delivery stays secure while Turing works elsewhere. |
| Powers | Complete both rooftop routes. Verify the fan lifts without another button press, a midair dash breaks only cracked walls, and repeated Jump presses cannot sustain flight. |
| Camera and character | Steer through a perspective change, inspect all eight directions in each dream and interrupt both idle poses. Check Turing's markings against the preferred drawing. |

## Decisions still open

1. **Character reference.** Which earlier colored Turing sheet should anchor the palette and markings? The preferred sheet is missing from this project.
2. **Power limits.** Compare the one-dash rule with a version where a fan also restores the dash. Can players recover from a mistimed dash without bypassing the rooftop puzzle?
3. **Progression.** Decided: permanent levels in each world, plus generated levels on the Dream train. Still open: how many levels each world has, and whether there is also one shared Dream level a day. A Dream Journal with illustrated tickets is one option for achievements.
4. **Events.** Turing's birthday and Día de Muertos are candidates for seasonal departures. Scheduling, accounts, social sharing and backend services can wait until the replay design is clear.

### Design history

The ChatGPT conversations *Mobile game mechanics* and *Design Turing Mobile Game* document the original dream premise and subsequent prototype feedback. Later decisions take precedence here. The project moved from mobile controls to keyboard and gamepad, from pixel art to colored sketches, and from a standalone shepherd game to two dreams connected by the railway. Earlier HTML prototypes serve as design references. This document describes the intended Godot game.
