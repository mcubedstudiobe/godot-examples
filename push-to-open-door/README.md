# A door you push open

An old attic at night, seen from the player's eyes. A wooden door with a brass knob stands shut, and a small round window lets in
the moon. Behind the door is a storage room where a plush in pyjamas is having a midnight snack by a torch. Pressing **E** swings the door
open at once, and nothing in that version can scare anyone. Four steps give the door back to the player:

1. **The mouse on the hinge.** The door is a `RigidBody3D` on a `HingeJoint3D`. Moving the mouse sideways applies torque to it, so
   the player chooses how fast to look.
2. **Keep it dark.** The far room is lit so faintly that the widening gap shows black before anything else. Its light rises smoothly
   with the door's angle, never in a flash.
3. **A groan.** An `AudioStreamPlayer3D` on the free edge of the door loops a soft wooden creak. Its volume and pitch follow the
   door's angular speed, and it fades out when the door is still.
4. **Momentum.** A low angular damping, so the door keeps swinging a little after the mouse stops.

When the door has opened far enough the plush freezes mid-bite, stares into the light and gives a small sheepish wave. It never
chases anyone.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment. Click
the window once to capture the mouse, then move it sideways to push the door. Everything the scene needs is in this folder: the
attic is built in code, and the sounds are public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Mouse, sideways | Push the door (from stage 1). |
| E | Open the door at once (stage 0 only). |
| 0 to 4 | Pick a stage and set the attic up again (top-row digits). |
| R | Start again at the current stage. |
| Esc | Free the mouse. Click the window to capture it again. |
| H | Show or hide the guide. |

Press **0** and **E** to see the plain version, then add **1**, **2**, **3** and **4** one at a time.

## The five stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | **E** turns the door to `SNAP_OPEN_DEGREES` in one tick. The far room is lit. The mouse does nothing. |
| 1 | Each tick, the sideways mouse pixels times `MOUSE_TORQUE` are applied to the door as torque about the hinge. A stiff `STIFF_DAMP` stops the door almost as soon as the mouse stops. |
| 2 | `far_room_light()` is `FAR_ROOM_DARK` while the door is shut, and rises to full between `LIGHT_RISES_FROM_DEGREES` and `LIGHT_RISES_TO_DEGREES`. |
| 3 | The groan's `pitch_scale` goes from `GROAN_PITCH_SLOW` to `GROAN_PITCH_FAST` and its volume from `GROAN_DB_SLOW` to `GROAN_DB_FAST` as the angular speed rises to `GROAN_FULL_SPEED`. Below `GROAN_SILENT_BELOW` it sinks to silence. |
| 4 | The damping drops to `DRIFT_DAMP`, so the door carries on after the mouse stops. |

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [door.gd](door.gd) is the whole lesson. `_physics_process()` turns the mouse into torque and the speed into the groan, and every number is a `const` at the top. |
| The hinge | A `HingeJoint3D` joins a static frame to the door body. The joint is turned so its axis stands upright, and its limits are zero and `OPEN_LIMIT_DEGREES`. |
| The mouse | [attic.gd](attic.gd) captures the mouse and adds the unscaled sideways motion in `_input()`. The door counts it in the next physics tick, so a run repeats exactly. |
| The dark room | `far_room_light()` in [door.gd](door.gd) drives the torch, a fill light and the plush's glow in [attic.gd](attic.gd). |
| The plush | [snacker.gd](snacker.gd): the plush sits on a crate and holds a cookie in a `keep_upright` rider on its hand bone. It freezes when the door reaches `REVEAL_DEGREES`. |
| The attic | [scenery.gd](scenery.gd) builds the shell, the window, the beams, the boxes, the far room and the moonlight with its drifting dust. |
| The camera | `RIGS` in [attic.gd](attic.gd): a tall set-up for a portrait window and a wide one for a landscape window. The player leans in as the door opens. |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md).
