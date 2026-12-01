# Boss phase transition

A big plush boss in a horned helmet fights a small plush knight in a forge. At half health the boss changes
phase. In the plain version nothing tells you: its attacks quietly change and most players never notice. Five
steps turn that into a moment players remember:

1. **Call a timeout.** The boss cannot be hurt, and a shockwave pushes the knight back to a safe distance.
2. **Undo their work.** The health bar climbs back slowly, in a new colour, while a tone rises with it.
3. **Announce it.** The camera shakes, the boss flashes and chunks of the floor fly up.
4. **Show it is angry.** A new tint, more glow, narrowed eyes and a quicker idle loop.
5. **Change the rules.** The boss loads a fresh set of attacks, so it is a new fight, not the same one with more
   health.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it
a moment. Everything the scene needs is in this folder: the forge is built in code and the sounds are public-domain
recordings in [sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| A / D (or the arrows) | Step back from the boss / toward it. |
| Space | Cut with the sword. |
| Shift | Hold the shield up. |
| 0 to 5 | Pick a stage and start the fight again (top-row digits). |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0**, walk in, and cut the boss down to half health: the plain switch. Then press **1** and do it again, and
so on up to **5**.

## The six stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | The plain switch. Half health, and the boss quietly draws its attacks from a new list. Nothing tells you. |
| 1 | A timeout. The boss cannot be hurt. Your cuts are met with a dull bonk and no damage, and a shockwave pushes the knight out to a safe distance. |
| 2 | The bar climbs back to full over a couple of seconds in a new colour, and a tone's `pitch_scale` rises with it. |
| 3 | The announcement: a camera shake, a flash on the boss and chunks of the floor thrown up. |
| 4 | Anger: a new tint, more glow, narrowed eyes and a quicker idle loop. |
| 5 | All five steps, and a fresh attack list on top: the boss that slammed its club now sweeps it round and jumps. |

The fight is the same at every stage: the same seed, the same stances. Only the moment at half health changes.

## How it is built

| Piece | Where to look |
| --- | --- |
| The phase | [phase_director.gd](phase_director.gd) is the whole lesson. It is a small state machine (`FIGHT_ONE`, `TIMEOUT`, `REFILL`, `ANNOUNCE`, `ANGER`, `FIGHT_TWO`) with a table, `STAGE_STEPS`, that says which step each stage turns on. Every number is a `const` at the top of the file. |
| The timeout | `invulnerable` is set when the fight leaves `FIGHT_ONE`, and a cut that lands on the boss reads it: no damage, a dull bonk instead of the hit sound. The shockwave comes `SHOCKWAVE_DELAY` later, so there is time to try a cut first. It is a [shockwave.gd](shockwave.gd) ring; the knight is pushed with an analytic ease-out slide that ends exactly on `SAFE_DISTANCE`. |
| The refill | The bar value is eased from its current value to full over `REFILL_SECONDS`, its colour is mixed over to the new one in `COLOUR_SECONDS` (`colour_mix`), and the tone's `pitch_scale` runs from `TONE_PITCH_FROM` to `TONE_PITCH_TO` with the bar. |
| The announcement | Three effects, one after another: a fixed-seed shake offset on the camera from the start, a flash from `FLASH_AT` that decays in `FLASH_SECONDS`, and `DEBRIS_COUNT` chunks launched from the floor round the boss at `DEBRIS_AT`. They age on the physics tick. |
| The anger | Four properties on the boss's material and animation: `anger` (the tint, with the narrowed eyes, over `TINT_SECONDS`), `glow` (from `GLOW_AT`) and `idle_speed`, the playback rate of the idle loop (from `IDLE_AT`), each with its own start so the change reads one property at a time. |
| The attacks | `ATTACKS_ONE` and `ATTACKS_TWO`, chosen by the `new_attacks` flag in `STAGE_STEPS`. Stage 0 and stage 5 draw from the second list after the transition; stages 1 to 4 keep the first, so each of those steps is the same fight with more health. The second list is dealt in a seeded random order, every attack once before any repeats, so both are on show within two attacks. The sweep leaves a trail ([trail.gd](trail.gd)); the jump slam leaves the floor and lands its own pale double ring. |
| The boss and the knight | [boss.gd](boss.gd) and [knight.gd](knight.gd). Each is a plush driven by a pose and a clip: no animation of the lesson's own. The club and the sword sit on `BoneAttachment3D` nodes on the hand bone (`DEF-hand.R`), so the grip stays in the paw through every pose. |
| The arms | [plush_motion.gd](plush_motion.gd) is a `SkeletonModifier3D` with a two-bone IK for each arm. The fighters set where each hand should be and the arm follows. |
| The camera | [fight.gd](fight.gd) sets the camera, turns each fighter a little toward it so both faces show, and trails the pair sideways so the knight stays in frame when it is pushed back. |
| The forge | [forge.gd](forge.gd) builds the arena, the lava, the braziers and the gantry in code. The shaders are the `.gdshader` files beside it. |

The UI is drawn on a small canvas (the project's base size) and scaled up, so a UI pixel is a big pixel. Everything
the fight does is stepped on the physics tick with a fixed seed, so it plays the same every time and pauses cleanly.

## Credits

- The plush character is [Godot Plush Character](https://github.com/gtibo/Godot-Plush-Character) by Tibo, under the
  MIT licence. The notices are in [plush/](plush/).
- The sounds are CC0 recordings from Freesound, listed in [sounds/CREDITS.md](sounds/CREDITS.md).
