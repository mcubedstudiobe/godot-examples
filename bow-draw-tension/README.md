# Bow draw tension

A plush archer stands on a summer-camp range by a lake, several metres up the range from a painted target. A nervous plush in a bucket hat
peeks over a hay-bale wall nearby. A plain click fires an arrow, and every arrow feels the same. Four steps make each shot a
decision:

1. **One value.** Holding the button raises `draw` from 0 to 1. The meter, the bow and the string follow it.
2. **A tighter view.** The camera's field of view narrows by `FOV_TIGHTEN_DEGREES` as `draw` grows, so the target fills more of the screen.
3. **A groan.** A wooden groan loops while the string is held. Its `pitch_scale` and volume rise with `draw`.
4. **A release.** A tiny hit-stop, a camera kick, and the arrow leaves faster the longer the draw was held.

Every shot lands in the target. Only how it looks, sounds and feels changes.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment.
Everything the scene needs is in this folder: the range is built in code, and the sounds are public-domain recordings in
[sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Left mouse button, or Space | Draw. Hold to draw, let go to loose. |
| 0 to 4 | Pick a stage and set the range out again (top-row digits). |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0** and click to see the plain version, then add **1**, **2**, **3** and **4** one at a time.

## The five stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | A click fires an arrow at `ARROW_SPEED_FIXED`. Nothing is drawn. |
| 1 | Holding raises `draw` over `DRAW_SECONDS`. The meter, the bow's bend and the string pulled back to the archer's cheek follow it. Letting go sends the arrow at the same fixed speed. |
| 2 | `camera.fov` is `fov_rest - FOV_TIGHTEN_DEGREES * draw`. |
| 3 | A looping groan plays while the string is held. `pitch_scale` goes from `GROAN_PITCH_SLACK` to `GROAN_PITCH_FULL` and the volume from `GROAN_DB_SLACK` to `GROAN_DB_FULL` as `draw` goes from 0 to 1. |
| 4 | On release the game is held for `HIT_STOP_FRAMES` frames at `HIT_STOP_SCALE`, then the arrow leaves at a speed between `ARROW_SPEED_SLACK` and `ARROW_SPEED_FULL`, and the camera is kicked back `KICK_METRES` and tipped up `KICK_DEGREES`, both scaled by how far the draw was. |

The nervous plush ducks as soon as the draw passes `DUCK_AT` and creeps back out after an arrow lands.

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [draw.gd](draw.gd) is the whole lesson. `press()` and `release()` take the button, `_process()` raises and relaxes `draw` and reads it for the field of view, the groan and the kick, and `_loose()` turns the draw into a launch speed. Every number is a `const` at the top, and the randomness is seeded. |
| One value | Everything reads `Draw.draw`: the meter in [hud.gd](hud.gd), the bow and string in [archer.gd](archer.gd), the camera, the groan and the arrow's speed. Nothing else keeps its own copy. |
| The field of view | `draw.gd` sets `camera.fov` from the rest value it is given every frame, so the rest value is never lost and a reset puts it back. |
| The groan | One `AudioStreamPlayer` with a looping `AudioStreamWAV`. The loop covers the whole file, and the file was cut so its end runs into its start. |
| The hit-stop | `Engine.time_scale` drops for `HIT_STOP_FRAMES` frames, counted in `Draw._process`, so a paused tree waits for it and never skips it. It is put back to 1.0 when the hit-stop ends, on every reset and when the scene is left. The arrow leaves when it ends. |
| The kick | A short offset of the camera's position and pitch, scaled by the draw at release, that settles over `KICK_SECONDS`. |
| The bow | [archer.gd](archer.gd): the bow rides on a `BoneAttachment3D` on the left hand bone. The string is two thin cylinders from the bow's tips to the right paw, drawn again every frame after the skeleton has moved. |
| The arrow | [arrow.gd](arrow.gd) is a `RigidBody3D` that flies along its own velocity under a gentle gravity, so a slow arrow drops further than a fast one, and sticks where it lands. |
| The range | [scenery.gd](scenery.gd) builds the lawn, the lake, the far shore, the pines, the targets, the bales and the camp. [range.gd](range.gd) is the scene's root: the cameras, the aim, the arrows, and the nervous plush's timing. |
| The camera | `RIGS` in [range.gd](range.gd): a tall set-up for a portrait window and a wide one for a landscape window. |
| The interface | [hud.gd](hud.gd) draws the meter on a 480 by 270 canvas, scaled up. |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md).
