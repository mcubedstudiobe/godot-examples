# Rubber-band racers

Four plush racers in wooden soapbox carts drive three laps of a stadium-shaped sunny beach track: a packed-sand road with kerbs, rope-and-post borders and a boardwalk
stretch. You drive the blue cart. The other three are
rivals, and an invisible rope keeps the race close without ever showing: each rival's top speed is nudged by how far it is from
you along the path. Four steps build the rope:

1. **Compare progress, not position.** Every racer follows the same looped `Path3D` on a `PathFollow3D`, so the gap between a
   rival and you is `progress_gap`: the difference in `progress` along the path, taken the short way round the loop. Metres, not
   screen space.
2. **Stretch.** A rival behind you gets a bonus to its top speed, a rival ahead loses some, in proportion to the gap
   (`BONUS_PER_METRE`, 5 % of top speed per metre of gap). A bar above each rival shows its bonus. That is steep on purpose: a
   rival one metre off already reaches the cap, so a close field shows the cap most of the time.
3. **A cap.** The bonus is clamped to `BONUS_CAP`, so a rival never gets more than a few percent. The cap is marked on each bar.
4. **Smooth it, and let go at the line.** Speed changes blend over `SMOOTH_SECONDS`, so nothing jumps. Inside
   `FINISH_ZONE_METRES` (15 m) of the finish the rope is let go, so the finish is decided by driving.

Without the rope, the field spreads out lap after lap. With it, the rivals stay close to you.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment.
The track, the beach and the carts are built in code, and the sounds are public-domain recordings in
[sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| W, Up arrow, Space, or the right trigger | Throttle. Hold it to drive. |
| 0 to 4 | Pick a stage and start the race again (top-row digits). |
| R | Start again at the current stage. |
| K | Skip the race clock ahead 10 seconds. |
| J | Skip the race clock ahead 1 second. |
| E | Skip to the last stretch before the finish. |
| C | Cycle the cameras: follow, high overview of the whole field, and the finish-line camera. |
| H | Show or hide the guide. |

A full race takes about four minutes, because the rope can only cancel differences in pace and the plain race needs time to
spread out (about 23 seconds first to last). The skip keys run the same fixed step without drawing frames, with your throttle held as it is, so you can reach the
interesting stretches fast. Press **0** and hold the throttle to see the plain race, then add **1**, **2**, **3** and **4** one at
a time.

## The five stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | No rope. Every racer holds its own pace, and the leader pulls away from the tail. |
| 1 | `progress_gap` compares each rival's `progress` with yours. A tag above each rival shows the gap in metres. Nothing changes the race yet. |
| 2 | The target bonus is `gap * BONUS_PER_METRE`: positive for a rival behind you, negative for one ahead. A bar shows it. |
| 3 | The bonus is clamped to plus or minus `BONUS_CAP`. A bar that hits the cap is marked. |
| 4 | The bonus blends toward its target over `SMOOTH_SECONDS`, and is zero inside `FINISH_ZONE_METRES` of the finish. |

## Where to look

- [rubber_band.gd](rubber_band.gd): the whole lesson, three small functions and the constants that tune them.
- [race.gd](race.gd): the race: the fixed step, the player, the rivals, the camera and the keys.
- [track.gd](track.gd), [scenery.gd](scenery.gd), [cart.gd](cart.gd), [driver.gd](driver.gd), [hud.gd](hud.gd): the track and
  the beach, the carts, the plush drivers and the interface.

The numbers that tune the lesson are named constants at the top of `rubber_band.gd` and `race.gd`, and all randomness is seeded,
so a race plays out the same way every time.

The gap is measured along the path and wraps at one lap, so a racer a whole lap ahead reads as level. The tags in step 1 show a
rival's gap as metres ahead of you (positive) or behind you (negative).

## Credits

The plush character is Godot Plush Character by Tibo (MIT), kept with its licence in [plush/](plush/license.md). The interface
font is Lilita One (SIL Open Font Licence, [fonts/OFL.txt](fonts/OFL.txt)). The sounds are CC0 recordings, credited in
[sounds/CREDITS.md](sounds/CREDITS.md).
