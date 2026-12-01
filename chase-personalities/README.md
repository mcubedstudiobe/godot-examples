# Chase personalities

A plush thief runs off with a loaf through a market square, and three plush bakers chase it. The thief is yours: run it with
the keys. Each baker is the same script with one different line, the point it runs toward, and that line is the whole lesson.

1. **The hunter** runs at the thief's position. Three hunters are one blob, because they all take the same path.
2. **The interceptor** runs at where the thief will be a moment from now: its position plus its velocity, one second ahead. It
   cuts corners and meets the thief on the far side of a stall.
3. **The circler** runs at a point on a ring round the thief. The point slides round the ring, so the circler goes round the
   thief and keeps it from slipping away on that side.
4. **Mix them.** One hunter, one interceptor and one circler close in from three sides, and the thief gives up its loaf.

The thief, the stalls and the bakers' speed are the same at every stage. Only the personality value changes what a baker does; each stage also sets the thief and the bakers out where its idea shows best (`steps.gd`), so the idea is easy to see.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment.
Everything the scene needs is in this folder: the square is built in code, and the sounds are public-domain recordings in
[sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| W A S D or the arrows | Run the thief. |
| Shift | Tiptoe: slower, so the circler can keep its ring. |
| 0 to 5 | Pick a stage and set the square out again (top-row digits). |
| R | Set the square out again at the current stage. |
| L | Show or hide the lines that show where each baker is heading. |
| H | Show or hide the guide text. |

## The six stages

| Stage | Who chases |
| --- | --- |
| 0 | Three hunters. They bunch up into one blob. |
| 1 | The same chase. Read the one line in `chaser.gd` that picks the target. |
| 2 | The hunter alone. A line runs from the baker to the thief. |
| 3 | The interceptor alone. A second line runs from the thief to the point it is aiming at. |
| 4 | The circler alone, with its ring drawn round the thief and the sliding point marked. |
| 5 | The hunter, the interceptor and the circler together. |

A baker that is not chasing is not on the field: it is hidden and cannot bump anyone, so each stage shows one idea.

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [chaser.gd](chaser.gd). `target()` is the only thing that differs between personalities. Everything else (speed, turning, the way round a stall) is shared. |
| Who has which personality | [steps.gd](steps.gd). |
| The thief | [thief.gd](thief.gd) reads the keys in world directions. Nothing in the simulation reads the camera. |
| The paths | [plaza.gd](plaza.gd) builds the stalls, crates, barrels and fountain as colliders and bakes a navigation mesh from them, so a baker walks round things. [scenery.gd](scenery.gd) dresses the same table of places, so what you see and what the bakers avoid cannot drift apart. |
| The picture | [debug_lines.gd](debug_lines.gd) draws the lines and the ring flat on the ground. [baker.gd](baker.gd) and [thief_look.gd](thief_look.gd) dress the plushes. |
| The flow | [square.gd](square.gd) sets the stages out, runs the camera and decides when the thief gives up: when it has run a little and stopped, and every chasing baker is within reach on enough sides. |

The simulation is fixed-step and deterministic: the ring angle moves by a fixed amount each physics tick, a reset puts every
value back, and the same keys give the same chase every time.

## Credits

The plush is the Godot Plush Character by Tibo (MIT), see [plush/license.md](plush/license.md). The sounds are listed in
[sounds/CREDITS.md](sounds/CREDITS.md).
