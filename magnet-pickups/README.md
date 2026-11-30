# Magnet pickups

A glowing mushroom forest at dusk, and a plush running down a winding path past a scatter of coins and gems.
A counter sits in the corner of the screen. Press F5. The pickups start out plain: touch one and it simply
vanishes. Press `1` to `4` and each key adds one more step to the one before, until collecting feels like
a small celebration.

The plush looks greedier as the counter climbs: its eyes widen and turn gold, it leans forward and hops
and runs a little faster. At the end of the path there is one last coin, off to the side, and from stage 3 the
plush makes a visible detour for it.

| Key | What it does |
| --- | --- |
| `0` to `4` | Pick the stage, then restart the run. |
| `R` | Restart the run at the current stage. |

## The stages

| Stage | What happens when the plush reaches a pickup |
| --- | --- |
| `0` | Plain: it must touch the coin, and the coin is gone, in silence. |
| `1` | A magnet: an `Area3D` around the plush. A pickup that enters it lifts, wobbles, then homes in on the plush, faster every frame (`speed += HOME_ACCELERATION * delta`), so it never takes the same time twice. |
| `2` | A copy of the pickup flies from its place on screen (`Camera3D.unproject_position`) to the counter, along a curve, and the counter adds it when the copy lands. |
| `3` | A rising scale: every pickup plays a note, one step higher than the last, by setting `AudioStreamPlayer.pitch_scale` to `2^(semitones / 12)`. A `Timer` restarts on every pickup, and when it runs out the scale starts again from the bottom. |
| `4` | The counter puffs up and settles back on every pickup. |

Each stage adds to the one before it.

## Where things are

- `loot.gd`: the lesson. The magnet, the pickup states, the flying copy, the scale and the streak timer. Every
  knob is a named constant at the top.
- `pickup.gd`: one coin or gem, an `Area3D` with a small state machine (lying, lifting, wobbling, homing).
- `hud.gd` and `coin_icon.gd`: the counter, its puff and the flying copy.
- `runner.gd`: the plush's run along the path, its growing greed and the detour.
- `trail.gd`: the path and where every coin and gem lies on it. Randomness is seeded, so every run is the same.
- `forest.gd`: the scene, the camera for each window shape (wide on a monitor, tall on a phone) and the keys.
- `scenery.gd`, `props.gd`, `lathe.gd` and the `.gdshader` files: the forest, the path, the coins and the sky.
- `plush/`: the Godot Plush character by Tibo (MIT, see `plush/license.md`).
- `fonts/`: Lilita One (SIL Open Font License, see `fonts/OFL.txt`).
- `sounds/`: a CC0 recording, credited in `sounds/CREDITS.md`.

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so
give it a moment.
