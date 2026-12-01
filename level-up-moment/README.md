# Level-up moment

A plush gardener in a sunny turnip garden pulls turnips out of a raised bed, and each pull adds XP to a bar
beside a level number. The last one is a giant: the bar tops out, the level goes from four to five, and the
gardener hoists the giant overhead. A plain level-up is just that. Five steps turn it into a moment:

1. **An eased fill.** The bar's value is tweened with `Tween.EASE_IN`, so the fill picks up speed as it nears the end.
   A soft blip rises up a scale for every chunk of XP the bar crosses, so you hear it speed up.
2. **A hold.** The bar sits full for a quarter of a second with nothing happening: no sound and no motion in the UI.
   The gardener stays mid-strain on the giant, breathing and wobbling.
3. **A shockwave.** A ring shader expands from the bar and fades. It is a soft circle of light, not a drawn shape.
4. **A banner.** The words arrive oversized and bounce down to their real size with `Tween.TRANS_BACK`, which
   overshoots and settles.
5. **Counted stats.** Each stat counts up to its new value, one step at a time, with a soft tick on every step.

Every pull is worth the same XP at every stage. Only how the level-up looks, sounds and feels changes.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it
a moment. Everything the scene needs is in this folder: the garden is built in code, and the five sounds are
public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Space | Pull the next turnip. A press while the gardener is still working is ignored. The fourth is the giant. |
| 0 to 5 | Pick a stage and set the garden out again (top-row digits). |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0**, then Space four times to see the plain level-up. Press **1** and pull again, then add **2**, **3**,
**4** and **5** one at a time.

## The six stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | A linear fill, the number going from 4 to 5, and the gardener tossing the giant in the crate like the rest. |
| 1 | The fill is eased in (`FILL_TRANS`, `FILL_EASE`), and the fill's blips rise with it. |
| 2 | A hold of `HOLD_SECONDS` before the level-up, and the gardener hoists the giant overhead. |
| 3 | A ring of light expands from the bar (`RING_SECONDS`, `RING_END_RADIUS`). |
| 4 | The banner starts at `BANNER_START_SCALE` and bounces down to 1.0 with `Tween.TRANS_BACK`. |
| 5 | The stats count up one step every `STAT_STEP_SECONDS`, with a tick on each. |

The gardener never dances. It leans, strains and hoists, and its face stays turned toward the camera.

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [level_up.gd](level_up.gd) is the whole lesson. `start_fill()` is the eased fill, `_topped_out()` the hold, `_start_ring()`, `_start_banner()` and `_start_stats()` the rest. Every number is a `const` at the top of the file, and the randomness is seeded. |
| The fill | A `ProgressBar`. `tween_property(bar, "value", XP_PER_LEVEL, FILL_SECONDS)` with `set_trans(FILL_TRANS)` and `set_ease(FILL_EASE)`. A blip plays for each `CHUNK_XP` the value crosses. |
| The hold | A timer of `HOLD_SECONDS`, in physics ticks. While it runs the UI does nothing and nothing plays. |
| The ring | A `ColorRect` the size of the screen with [ring.gdshader](ring.gdshader). The shader draws a soft band round `radius` and tints the picture with it, so no rectangle is ever seen. A tween drives `radius` and `alpha`. |
| The banner | A `Control` whose `scale` is tweened from `BANNER_START_SCALE` to one with `Tween.TRANS_BACK`. |
| The stats | One tween step per count: a callback that sets the number and plays the tick, then an interval. |
| The pulls | [gardener.gd](gardener.gd) walks the gardener through reach, strain, yank, carry and throw, or hoist. [garden.gd](garden.gd) hands each pull's XP to the bar. |
| The turnip in the paws | Each paw sits on a `BoneAttachment3D` on the plush's hand bone (`DEF-hand.L` and `DEF-hand.R`). The caught turnip becomes a child of it, so the paw carries it. For the hoist the gardener moves the turnip upright between the paws from the paw's position each tick. |
| The arms | [plush_motion.gd](plush_motion.gd) is a `SkeletonModifier3D` with a two-bone IK for each arm. The reach is made longer by moving the joints apart, never by scaling a bone, so the shading stays clean. |
| The plush | The Godot Plush Character by Tibo (MIT), in [plush/](plush/license.md). |
