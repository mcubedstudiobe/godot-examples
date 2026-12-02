# Campfire safe zone

A plush warms its paws on a log beside a campfire in a night forest, ringed by pines. Out in the dark a cold plush in a woolly hat waits to walk in. In the plain version
(stage 0) one neutral light lights the whole forest, there is no fog, the fire burns steadily and the same wind blows everywhere, so the forest and the camp
look and sound alike. Four layers each add one thing to the one before, and together they make the camp feel like the one safe place:

1. **Temperature.** The moon, a `DirectionalLight3D`, turns pale blue and the fire's `OmniLight3D` is the one orange light, so the eye goes straight to it.
2. **Clear air.** `Environment` volumetric fog and a drifting mist fill the forest, lit pale blue by the moon (the moon light's `light_volumetric_fog_energy`), so each pine fades into the haze a little more than the one nearer. Then a `FogVolume` with a negative density, as wide as the fire light's reach, opens a clear dome round the camp: crisp inside, a wall of fog outside. The fire light's range, the fog volume and the Area3D all share one size.
3. **Flicker.** The fire light's energy is its base energy times one plus a little seeded `FastNoiseLite` noise, so the shadows breathe.
4. **Sound.** An `Area3D` as wide as the fire light's reach crossfades the sound as the traveller crosses its edge: only wind outside, a crackle and a soft melody inside.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment. Everything the scene needs is in this
folder: the forest is built in code, and the sounds are public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| W A S D, or the arrow keys | Walk the traveller. It starts out in the fog behind the camp, to the left, and the walk is the same whichever way the camera looks. |
| Space (or E) | Sit on the log, when you are by the fire. |
| 0 to 4 | Pick a stage: the plain version, then each layer added on top of the one before. A layer eases in over `BLEND_SECONDS`. |
| C | Swap the shot: wide (from the edge of the clear air, across the camp to the fog wall) or tight (the two plushes at the fire). The camera glides between them. |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0** to see the plain version, then add **1**, **2**, **3** and **4** one at a time, and walk the traveller in with the sound on.

## The four layers

Every knob is a `const` at the top of [campfire.gd](campfire.gd), which is the whole lesson.

| Layer | Where to look |
| --- | --- |
| 1 Temperature | `MOON_COLOUR` and `FIRE_COLOUR` (the plain version uses the one neutral `PLAIN_COLOUR` for both), `AMBIENT_COLOUR`. `_temperature()` blends every colour from neutral to its night colour. |
| 2 Clear air | `FOG_DENSITY` for the volumetric fog, `MIST_DENSITY` for the drifting mist in [mist.gdshader](mist.gdshader), and the clearing: a `FogVolume` in the ellipsoid shape whose `size` is `FIRE_RANGE * 2.0` (its range is a radius, its size is a width), with a `FogMaterial` whose `density` is `CLEAR_DENSITY`, negative and stronger than the fog it cancels. The fire light's `omni_range` and the Area3D's sphere radius are the same `FIRE_RANGE`. `CLEAR_DELAY_SECONDS` holds the fog a few seconds before the air opens, and `CLEAR_SECONDS` and `CLEAR_CURVE` set how long and how it eases open. |
| 3 Flicker | `FLICKER_DEPTH`, `FLICKER_SPEED` and `FLICKER_SEED`: `fire.light_energy = base_energy * (1.0 + FLICKER_DEPTH * t * wobble)` with `wobble` read from a seeded `FastNoiseLite`. |
| 4 Sound | `WIND_DB`, `CRACKLE_DB`, `MELODY_DB` and `CROSSFADE_SECONDS`. The `Area3D` tells the lesson when the traveller is inside; the lesson eases `inside_mix` and sets three `AudioStreamPlayer` volumes with an equal-power crossfade, so the loudness stays even through the edge. |

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [campfire.gd](campfire.gd): the four layers, each a function of one number that eases from 0 to 1. A layer is state, not a tween, so starting a stage again needs nothing to be killed. |
| The scene | [camp.gd](camp.gd) is the root: the camera shots (`RIGS`: a wide and a tight shot, each with a set-up for a portrait window and one for a landscape window), the environment, the keys. [scenery.gd](scenery.gd) builds the forest, the log, the stone ring and the fire. |
| The plushes | [camper.gd](camper.gd) warms its paws and glances at the traveller; the plush shader ([plush.gdshader](plush.gdshader)) adds a soft warm fill from the fire, set by the lesson so it flickers with the firelight, and a faint moon rim; [traveller.gd](traveller.gd) and [walker.gd](walker.gd) walk in from the cold, shiver, relax as they cross the edge and sit. [plush_motion.gd](plush_motion.gd) and [sit_modifier.gd](sit_modifier.gd) pose the plush. |
| The sky and the ground | [sky.gdshader](sky.gdshader) (gradient, stars, moon), [ground.gdshader](ground.gdshader), [pine.gdshader](pine.gdshader), [bark.gdshader](bark.gdshader), [stone.gdshader](stone.gdshader) |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md). The sounds are listed in [sounds/CREDITS.md](sounds/CREDITS.md).
