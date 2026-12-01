# Combo counter

A plush boxer in red gloves trades punches with a plush sparring partner on a rooftop gym at sunset.
Every punch that lands adds one to a little counter in the corner, and four steps turn that
counter from a number nobody cares about into one players will work to protect:

1. **The count drives the number.** The label's scale, its colour and the hit sound's pitch are all
   worked out from the count, so hit twenty looks and sounds bigger than hit two.
2. **Strain.** Once the count is high, the label jitters a pixel or two every frame.
3. **A fuse.** A thin bar under the number burns down between hits, and every hit tops it up.
4. **A price.** When the fuse runs out, the number breaks into shards, falls off the screen and a low
   note plays.

Every hit counts for exactly one at every stage. Only how the number looks, sounds and feels changes.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders,
so give it a moment. Everything the scene needs is in this folder: the rooftop is built in code, and the
three sounds are public-domain recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Space | Throw the next punch. The boxer alternates hands and ignores a press while a punch is still running. |
| 0 to 4 | Pick a stage and start the fight again (top-row digits). |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0**, punch a few times, then press **1**, **2**, **3** and **4** and punch on a steady rhythm of
about three a second. For step four, stop punching and watch the fuse.

## The five stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | A small white number in the corner. |
| 1 | Label scale and colour, and the hit sound's `pitch_scale`, follow the count. The label grows from half size at hit one to full size at hit twenty, runs white to yellow to orange to red, and the hit sound climbs up to seven semitones. |
| 2 | From hit ten on, the label moves up to two UI pixels in a random direction every frame. |
| 3 | A `ProgressBar` fuse under the number. It drains every frame and each hit tops it up. Letting it run dry only resets the count quietly. |
| 4 | Running dry breaks the number. It cracks and splits where it stands, then the pieces are thrown off to the right and fall off the screen, away from both faces. The partner breathes out and smirks, the boxer's shoulders drop, and a low note plays. |

The partner is never still, and never dances. Each hit makes it flinch and shoves it back, every fifth hit
makes it stagger, and as the streak grows it gets dazed: its head wobbles, its lids droop and its guard
sinks. When the number breaks, it takes a slow breath and relaxes.

## How it is built

| Piece | Where to look |
| --- | --- |
| The counter | [counter.gd](counter.gd) is the whole lesson. `count_hit()` works out the label's scale, colour and the sound's pitch from the count from how far the count has climbed towards `COUNT_AT_MAX`, and `_process()` does the jitter and drains the fuse. Every number it uses is a `const` at the top of the file. |
| Scale and colour | The scale animates with a short tween, `SCALE_SECONDS`, so each hit pops the number. The colour is a lookup along `COLOURS`. |
| Pitch | `pitch_scale` is `pow(2, semitones / 12)` with the semitone count climbing from 0 to `PITCH_SEMITONES_AT_MAX`. The hit sound is a soft, low knock so it stays soft at the top of the ladder. |
| Jitter | A `RandomNumberGenerator` with a fixed seed picks a new offset every `_process()` frame. The UI is drawn on a small canvas (the project's base size) and scaled up, so a UI pixel is a big pixel. Raise the base size in Project Settings and the same two pixels shrink. |
| The fuse | A `ProgressBar`, drained in `_process()`. A hit adds `FUSE_TOP_UP` and clamps it to full. |
| The break | The label is copied into `SHARD_COUNT` copies. [shard.gdshader](shard.gdshader) keeps one Voronoi cell of the digits in each copy. For `SPLIT_SECONDS` the pieces ease apart where the number stood, with a bright flash, so the break is seen before anything moves. Then each shard gets a sideways throw and a spin, falls under `GRAVITY`, and frees itself once it is off the screen. |
| The punches | [boxer.gd](boxer.gd) throws them. `Combo` reads Space as an input event, the boxer winds, reaches, holds and returns on a timer per arm, and `landed` fires on contact. [combo.gd](combo.gd) connects `landed` to the partner's `take_hit()` and the counter's `count_hit()`. |
| The gloves | Each glove sits on a `BoneAttachment3D` on the plush's hand bone (`DEF-hand.L` and `DEF-hand.R`), so it stays on the paw through every pose. [gear.gd](gear.gd) builds it from a lathe, a cuff and a thumb. |
| The arms | [plush_motion.gd](plush_motion.gd) is a `SkeletonModifier3D` with a two-bone IK for each arm. The boxer sets where each hand should be and the arm follows. |
| The partner | [partner.gd](partner.gd) keeps springs for the shove, the snap back and the sway, and a daze that grows with the streak. |
| Characters | Tibo's [Godot Plush Character](https://github.com/gtibo/Godot-Plush-Character) (MIT), under [plush/](plush/). |
| The rooftop | [scenery.gd](scenery.gd) builds the deck, the ring, the bag, the string lights and the city from primitives, with small procedural shaders ([city.gdshader](city.gdshader), [deck.gdshader](deck.gdshader), [motes.gdshader](motes.gdshader)). |

## Tuning order

1. **`FUSE_DRAIN_PER_SECOND` and `FUSE_TOP_UP`** decide how much pressure the player feels. Faster drain
   means less time to land the next hit.
2. **`COUNT_AT_MAX`** decides how soon the number reaches its biggest and reddest.
3. **`JITTER_FROM_COUNT` and `JITTER_PIXELS`** decide when the strain begins and how hard. Jitter that
   reads as a glitch is too much.
4. **`PITCH_SEMITONES_AT_MAX`** is the pitch climb. Keep the hit sound soft: a short, low knock is still
   pleasant after a hundred hits.

## Credits

- Plush character: [Godot Plush Character](https://github.com/gtibo/Godot-Plush-Character) by Tibo, MIT licence.
- Font: Lilita One, SIL Open Font Licence ([fonts/OFL.txt](fonts/OFL.txt)).
- Sounds: CC0, see [sounds/CREDITS.md](sounds/CREDITS.md).
