# Effects that outlive their owner

A plush in a party hat lights rockets standing in a row of bottles on a city rooftop on New Year's Eve, and a second plush watches, puts its paws over
its ears as each fuse catches, flinches at the bang and cheers if the bang rings out. The camera sits low and looks up, so the bursts fill the sky. Each rocket is a node with three children: a looping spark trail (`GPUParticles3D`), a one-shot burst
(`GPUParticles3D`) and a bang (`AudioStreamPlayer3D`). The plain version (stage 0) frees the rocket the moment it explodes. A freed node takes its
children with it, so the burst vanishes in mid-air after a quarter of a second, the trail blinks out and the bang is cut off. Three steps each add one
fix on top of the ones before:

1. **Reparent.** Before the rocket goes, `reparent()` the trail, the burst and the bang to the level. Each keeps its global transform, and a sound
   already playing and particles already flying carry on across the move.
2. **Stop the trail.** `emitting = false` only stops new sparks. The ones already flying finish on their own.
3. **Clean up.** The burst and the bang both emit `finished`, so free each on it. The trail never does, because it is not a one-shot emitter, so free it
   after one particle lifetime.

The small scene-tree panel shows what step 3 is for. It lists each lit rocket with its Trail, Burst and Bang under it, and, once they are reparented, each
effect on its own under the level. A line fades out at the moment its node is freed: with the plain version the rocket and its three effects all fade
together, mid-sound; with step 1 the effects' lines stay for ever; with step 3 each one fades when it has finished.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment. Everything the scene
needs is in this folder: the rooftop is built in code, and the sounds are public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Space, or L | The celebrant lights the next rocket in the row. |
| 0 to 3 | Pick a stage: the plain version, then each step added on top of the one before. |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0** and light a rocket to see the plain version, then press **R** and **1**, then **2**, then **3**, and light one each time.

## The lesson

Every knob is a `const` at the top of [rocket.gd](rocket.gd), which is the whole lesson.

| Step | Where to look |
| --- | --- |
| The plain version | `_detonate()`: starts the burst with `restart()` and the bang with `play()`, waits `LINGER_TIME`, then `queue_free()`s the rocket. The wait is there because a sound started on the tick its node is freed is never heard; it is the same in every stage, so the steps are the only difference between them. |
| 1 Reparent | `_hand_over()`: `reparent(level)` on each of the three effects. |
| 2 Stop the trail | `_hand_over()`: `trail.emitting = false`. |
| 3 Clean up | `_hand_over()`: `finished.connect(queue_free)` on the burst and the bang, and `get_tree().create_timer(trail.lifetime)` for the trail. |
| The constants | `FUSE_TIME` (the rocket's flight), `TRAIL_LIFETIME` and `BURST_LIFETIME` (one spark's life and one star's life). A one-shot burst finishes `lifetime * (2 - explosiveness)` seconds after it starts, so the burst here finishes 1.7 * 1.15 = 1.955 s in; `BURST_EXPLOSIVENESS` is in [effects.gd](effects.gd). |

The burst is started with `restart()` alone. Left out on purpose:
fading live particles through a draw-material uniform, keeping process materials in a bank, and pooling the effects.

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [rocket.gd](rocket.gd). |
| The effects | [effects.gd](effects.gd) builds the trail, the burst, the bang player and the rocket's body: soft additive sprites with a seeded start, so a run repeats exactly; a trail spark that reaches the deck goes out (a `GPUParticlesCollisionBox3D` in [rooftop.gd](rooftop.gd)). |
| The row | [launcher.gd](launcher.gd): the bottles, a rocket in each, the order of a launch and where each burst goes. |
| The scene | [main.gd](main.gd) is the root: the camera (a tall window and a wide one), the sky, the lights, the keys. [rooftop.gd](rooftop.gd) builds the deck, the parapet, the skyline, the water tanks, the fairy lights and the confetti. |
| The plushes | [lighter.gd](lighter.gd) (a party hat and a sparkler) and [watcher.gd](watcher.gd) (a scarf, paws over its ears, then a cheer); [plush.gd](plush.gd) and [plush_motion.gd](plush_motion.gd) pose them. |
| The scene-tree panel | [hud.gd](hud.gd): drawn on a 480 x 270 base canvas so it stays big on a phone. |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md). The sounds are listed in
[sounds/CREDITS.md](sounds/CREDITS.md).
