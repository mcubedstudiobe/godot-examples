# Checkpoint calm

A plush dashes up a cobbled path in a toy garden at dusk, past a rolling ball, a swinging hammer and a stamping piston, to a lantern post: the
checkpoint. The plain version (stage 0) saves the game when the plush runs onto the landing and tells the player nothing. The action music
plays on, the lantern stays dark, the health bar stays where the ball left it and the plush stays tense, fists up, watching the hazards that
keep moving behind it. Four tricks each add one thing to the ones before, and together they make the save felt:

1. **The music.** The drums and the lead sit on their own `Action` audio bus. The save fades that bus down with `AudioServer.set_bus_volume_db`, and the drone on its own `Drone` bus plays on.
2. **A light.** The lantern bursts alight, settles to a steady glow and stays lit for the rest of the run, a beacon for the next attempt.
3. **A top-up.** Health sweeps from where it is to full in one smooth tween, with a soft chime.
4. **A signal.** A small saved icon fades in, lingers and fades out.

The hazards are the same at every stage. The level never gets safer, only the player's reading of it, and the plush shows it: tense at stage 0, shoulders
down, eyes soft and a long breath out at stage 4.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment. Everything the scene needs
is in this folder: the garden is built in code, and the sounds are public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| W, or the up arrow | Run up the path. |
| S, or the down arrow | Duck. Hold it to go under the hammer. |
| Space | Hop. Use it to clear the piston. |
| E | Sit down at the lantern, once you are on the landing. |
| X | Respawn: back to the foot of the path, with the checkpoint left as it was (a lit lantern stays lit). |
| 0 to 4 | Pick a stage: the plain version, then each trick added on top of the one before. |
| R | Start again at the current stage. |
| C | Swap the shot. The camera follows the plush up the path and cuts to the tight landing shot by itself once you are on the landing; C overrides it. |
| H | Show or hide the guide. |

Press **0** and run to the lantern to see the plain version, then press **R** and **1**, then **2**, **3** and **4**, and run it again each time. The ball
takes a bite out of the health bar if it catches you, which makes the top-up visible.

## The four tricks

Every knob is a `const` at the top of [checkpoint.gd](checkpoint.gd), which is the whole lesson.

| Trick | Where to look |
| --- | --- |
| The checkpoint | `_make_area()`: an `Area3D` with a cylinder shape the size of the landing. `_on_body()` saves when the runner's body enters, and then starts each trick `MUSIC_AT`, `LANTERN_AT`, `HEALTH_AT` and `ICON_AT` seconds later, on tweens the lesson can stop. |
| 1 The music | `ACTION_BUS` and `DRONE_BUS`, `FADE_SECONDS` and `FADE_FLOOR_DB`. `_set_action_fade()` moves the bus with `AudioServer.set_bus_volume_db`, evenly in decibels. The buses are in [default_bus_layout.tres](default_bus_layout.tres). All three loops are the same length and start on the same tick, so they stay in step. |
| 2 A light | `LANTERN_BURST`, `LANTERN_GLOW`, `BURST_RISE_SECONDS` and `BURST_SETTLE_SECONDS`. `_light_lantern()` tweens the `OmniLight3D` up to its burst and settles it; nothing turns it off. |
| 3 A top-up | `SWEEP_SECONDS`. `_refill_health()` plays the chime and tweens `runner.health` to 1.0; the bar only draws that value. |
| 4 A signal | `ICON_FADE_IN_SECONDS`, `ICON_HOLD_SECONDS` and `ICON_FADE_OUT_SECONDS`. `_show_saved()` asks the HUD to fade the icon. |
| The plush's calm | `CALM_PER_TRICK` and `CALM_SECONDS`: every trick that has fired adds a quarter, eased in, and [hero.gd](hero.gd) turns the number into posture. |

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [checkpoint.gd](checkpoint.gd). |
| The scene | [main.gd](main.gd) is the root: the camera shots (`RIGS`: a following wide shot and a fixed tight shot, each with a set-up for a portrait window and one for a landscape window), the environment, the lights and the keys. [course.gd](course.gd) builds the path, the hedges, the clock tower and the lantern post. |
| The hazards | [hazards.gd](hazards.gd): the ball, the hammer and the piston are functions of one clock that advances in `_physics_process`, so they are in the same place at the same tick on every run. Hits are analytic; nothing is random. |
| The plush | [runner.gd](runner.gd) is its body (a `CharacterBody3D` with a tiny collision shape at its middle, so the `Area3D` fires when the plush really crosses the landing's edge); [hero.gd](hero.gd) decides how it carries itself; [plush_motion.gd](plush_motion.gd) and [sit_modifier.gd](sit_modifier.gd) pose it. |
| The HUD | [hud.gd](hud.gd): the bar and the saved icon, drawn on a 480 x 270 base canvas so they stay big on a phone. |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md). The sounds are listed in [sounds/CREDITS.md](sounds/CREDITS.md).
