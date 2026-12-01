# A capture that makes you wait

A misty morning meadow. A plush in a yellow slicker throws a glass capsule at a grumpy little raincloud. The capsule sucks the
cloud in, drops to the grass, settles, and then it is a coin flip. In the plain version the result shows the moment the capsule
stops. Four steps turn the same odds into a wait that players lean into:

1. **Decide immediately.** One random roll is made on the frame the capsule settles. Nothing after that frame reads the random
   numbers, so the result is already known while the capsule is still moving.
2. **Turn the margin into wobbles.** A roll far from the line skips straight to the ending. A close call earns one, two or three
   wobbles, depending on how close it was.
3. **Stretch the gaps.** Each pause between wobbles is a little longer than the one before it. The plush leans in, holds its
   breath, covers its eyes and peeks.
4. **Write two endings.** A catch presses the cork home with a click, sprays sparkles and settles into a calm sulk. An escape
   pops the cork off on the final wobble, and the cloud floats over to drizzle on the plush.

The odds never change. The same seed gives the same roll, the same margin and the same result at every stage; only the wait
around it differs.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment.
Everything the scene needs is in this folder: the meadow is built in code, and the sounds are public-domain recordings in
[sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Space | Throw the capsule. |
| 0 to 4 | Pick a stage and set the meadow up again (top-row digits). |
| F1 to F8 | Pick which seeded throw comes next. |
| R | Put everything back. |
| H | Show or hide the guide. |

Throw once at stage **0**, then at stage **4** with the same F-key, to see one roll played both ways.

## The five stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | The result shows the frame the capsule settles. The cork seats or pops out on that same frame, and a pill reads CAUGHT or ESCAPED. |
| 1 | The roll is drawn on the settle frame from a generator seeded when the throw starts, and a pin on the chance bar shows where it landed. |
| 2 | `wobbles_for()` turns the margin (the distance from the roll to `CATCH_CHANCE`) into 0 to 3 wobbles, each after a pause of `GAP_SECONDS`. |
| 3 | `gap_seconds()` adds `GAP_GROWTH` for every wobble so far, and the plush's pose follows the pause. |
| 4 | A catch ends with the cork pressed home, a click and sparkles. An escape ends with the cork popping off on its final wobble. |

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [staged_catch.gd](staged_catch.gd) is the whole lesson: `settle()` is the only place that calls `randf()`, `schedule()` is the list of pauses and wobbles, and every number is a `const` at the top. |
| The throw | [meadow.gd](meadow.gd) runs the throw as a tick-stepped state machine (no tweens or timers), calls `settle()` once when the capsule comes to rest, and then plays out `schedule()`. |
| The capsule | [capsule.gd](capsule.gd) turns a glass jar, a brass band and a cork on a lathe from short profiles, with the glass drawn by [glass.gdshader](glass.gdshader). |
| The cloud | [cloud.gd](cloud.gd) builds the raincloud from overlapping balls, a face that follows three numbers, and a field of drizzle streaks. |
| The plush | [catcher.gd](catcher.gd) asks the plush for a pose and eases toward it; [plush_motion.gd](plush_motion.gd) turns the numbers into bones. |
| The meadow | [scenery.gd](scenery.gd) builds the sky, the grass, the wildflowers, the dew, the tree line and the mist. |
| The chance panel | [hud.gd](hud.gd) draws the bar, the pin and the result pill on a small canvas that is scaled up, so it reads on a phone. |

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md). The font is
Lilita One (SIL Open Font Licence), kept with its licence in [fonts/](fonts/OFL.txt).
