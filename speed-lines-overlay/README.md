# Speed lines overlay

A plush on roller skates races down a seaside pier at sunset, past stalls, bunting and lamp posts, with the camera running low ahead of it and keeping up so well that the speed disappears. Gulls on mooring posts hop aside as it passes. Speed lines bring the speed back, and they are one full-screen `ColorRect` with one shader on a `CanvasLayer` under the rest of the HUD. Press 0 to 5 to switch the effect on one step at a time:

0. **No lines.** The skater is going flat out, and on screen it looks like a stroll.
1. **The rectangle.** One `ColorRect` stretched across the whole screen on a `CanvasLayer` under the HUD, shown as a flat wash so the rectangle itself can be seen. The speed gauge stays crisp above it.
2. **Lanes.** Every pixel measures its angle around the skater, and `floor()` cuts the angle into `LANE_COUNT` thin lanes.
3. **Dashes.** Each lane breaks into dashes: `fract()` of the distance plus a phase that slides outward. Every lane gets its own dash length, speed and offset from a hash of its number, or the dashes march in step (press **V** to see that). With nothing else on, the lines cross the skater's face.
4. **Masks.** Two masks are multiplied into the alpha: a fade toward the middle from `EDGE_START`, and a clear disc of `CLEAR_RADIUS` round the skater.
5. **Speed.** An `intensity` uniform is smoothed toward `speed / SPEED_FOR_FULL` and capped at `MAX_ALPHA`. Hold **S** to brake: the lines fade out as the skater slows and vanish when it stops, and come back as it speeds up.

Left out: the parallel-lane version for an orthographic camera, and a clear cone ahead of the character.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment. Everything the scene needs is in this folder: the pier is built in code, and the sounds are public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| 0 to 5 | Pick how much of the effect is on: none, the rectangle, lanes, dashes, masks, then the strength tied to the speed. |
| S, or the down arrow | Brake. Let go and the skater pushes off again. |
| V | Turn each lane's own dash length, speed and offset off and on. |
| C | Swap the camera between the one ahead of the skater and the one behind it. |
| R | Start again. |

## Where to look

The lesson is two files, and every knob is a named constant.

| What | Where |
| --- | --- |
| The shader | [speed_lines.gdshader](speed_lines.gdshader): `LANE_COUNT`, `LANE_SKIP`, `LINE_WIDTH_NEAR`, `LINE_WIDTH_FAR`, `EDGE_START`, `CLEAR_RADIUS` and `CLEAR_SOFT`. Distances are in half short sides of the screen, so the lines are the same size in a tall window and a wide one, and the clear disc is measured in the skater's heights, so it fits however big the skater is on screen. |
| The script | [speed_lines.gd](speed_lines.gd): the `CanvasLayer` and its `ColorRect`, the skater's screen position from `Camera3D.unproject_position()` sent to the shader every frame, and `SPEED_FOR_FULL`, `MAX_ALPHA`, `SMOOTHING` and `DASH_RATE`. The dashes' phase is the script's own clock, not `TIME`, so a run repeats exactly. |

## How the rest is built

| Piece | Where to look |
| --- | --- |
| The scene | [main.gd](main.gd) is the root: the two cameras (`RIGS`, each with a set-up for a tall window and a wide one), the environment, the lights and the keys. [pier.gd](pier.gd) builds the boardwalk as a ring of sections handed forward as the skater races on, so the pier never ends and each section's stalls are a hash of its number. |
| The skater | [skater.gd](skater.gd) moves it by distance and speed, and [hero.gd](hero.gd) dresses and poses the plush: skates, a helmet, a lean and a grin that follow the speed. [plush_motion.gd](plush_motion.gd) poses its body. |
| The gulls | [gull.gd](gull.gd): each sits on its rail until the skater has passed it, then hops aside and flies off. |
| The HUD | [hud.gd](hud.gd): a speed gauge on the 480 x 270 base canvas, above the lines' layer, so the lines slide under it. |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md). The sounds are listed in [sounds/CREDITS.md](sounds/CREDITS.md).
