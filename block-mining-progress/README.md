# Block mining progress

A plush miner stands in a lantern-lit mine beside a boulder. A plain press-and-hold mines the boulder in one second, and in the plain version nothing happens
during that second: the rock just vanishes at the end. Four steps fill the same second with something to watch and hear, and the mine still takes exactly
`MINE_SECONDS`:

1. **One value.** Holding the button raises `progress` from 0 to 1. The rock's shader reads it as `uniform float progress` and draws fractures that start as hairlines, widen and darken
   as it climbs, and glow faintly when they are deep.
2. **Debris.** Every `STEPS`-th of the hold the pick lands, and each landing throws a few rock chips that bounce and roll.
3. **Rising taps.** Each landing plays the same soft tap, a little higher in pitch than the last (`PITCH_SEMITONES` per step), so you hear the end coming.
4. **A loud finish.** The last landing bursts the rock into chips and dust and a loud crack, a gold nugget drops out of it and slides to the miner's feet, and the miner picks it up and holds it up to the lamp on its helmet.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment. Everything the scene needs is in this folder: the mine is built
in code, and the sounds are public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Left mouse button, or Space | Mine. Hold for one second. |
| 0 to 4 | Pick a stage and set the mine out again (top-row digits). |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0** and hold to see the plain version, then add **1**, **2**, **3** and **4** one at a time.

## The five stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | Hold for `MINE_SECONDS` and the rock vanishes. The miner holds the pick up and does nothing. |
| 1 | The miner swings and the rock's shader draws fractures from `progress`. |
| 2 | Every landing throws `CHIPS_PER_STEP` chips and a puff of dust. |
| 3 | Every landing plays the tap with `pitch_scale` of 2 to the power of `PITCH_SEMITONES * (step - 1) / 12`. |
| 4 | The last landing bursts the rock (`BURST_CHIPS` chips), plays the burst, and drops a nugget that slides to the miner, who picks it up. |

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [mining.gd](mining.gd) is the whole lesson. `update()` takes the held button and the frame time, raises `held`, and emits `stepped` at each landing and `broke` at the end. Every number is a `const` at the top, and the randomness is seeded. |
| The fractures | [rock.gdshader](rock.gdshader): a few long cracks run from where the pick lands, wander as they go, and lengthen, widen and fork as `progress` climbs, with finer ones opening between them. Each is a line in polar coordinates round the strike point, so it follows the rock's own surface. [rock.gd](rock.gd) builds the rock's rounded mesh and sets the uniform. |
| The debris | [chips.gd](chips.gd): seeded chips with gravity, a bounce, a roll and a short life, each a small rounded mesh stepped by hand from the physics tick. |
| The nugget | [nugget.gd](nugget.gd): a short flight, one hop and an exponential slide to a stop. |
| The miner | [miner.gd](miner.gd): the pick rides in the left paw, the other paw rests on the hip, and the pick's pose is a grip and a shaft direction, solved onto the plush's short arms by [plush_motion.gd](plush_motion.gd). |
| The scene | [mine.gd](mine.gd) is the root: the cameras, the phases of the nugget's pick-up and the sounds. [scenery.gd](scenery.gd) builds the cave. |
| The camera | `RIGS` in [mine.gd](mine.gd): a tall set-up for a portrait window and a wide one for a landscape window. |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md). The sounds are listed in [sounds/CREDITS.md](sounds/CREDITS.md).
