# Dodge roll with i-frames

A sunny jungle-temple court. A plush explorer jogs on the spot in front of a carved stone totem that spits
suction-cup darts at its forehead. Press F5, then `Space` to roll toward the totem. The roll starts out plain: it
moves the plush and nothing else, so a dart still sticks. Press `1` to `4` and each key adds one more step to the one before,
until the dart flies straight through.

| Key | What it does |
| --- | --- |
| `Space` or pad `A` | Roll. |
| `0` to `4` | Pick the stage, then restart the run. |
| `R` | Restart the run at the current stage. |

## The stages

| Stage | What the roll does |
| --- | --- |
| `0` | Plain: the plush moves, the hurtbox stays on, the dart lands. |
| `1` | I-frames: from the first frame of the roll the hurtbox's `Area3D.monitorable` is `false`, and it comes back after `PROTECTED_SECONDS`. The dart's own `Area3D` only reports a monitorable hurtbox, so it never sees the plush. |
| `2` | Show it: the plush fades while it is protected, and fading copies of its pose are left behind. |
| `3` | Speed: the roll launches at full speed and slows through a `Curve` sampled over the roll. |
| `4` | Dust where the plush pushes off, and a short swish whose `pitch_scale` follows the speed. |

Each stage adds to the one before it. The thin rim around the plush is the hurtbox: it shows while the hurtbox is on
and disappears while it is off, from stage 1 on.

## Where things are

- `roll.gd` is the lesson: the roll, the i-frames, the fade, the afterimages, the speed curve, the dust and the swish.
- `dart.gd` is the dart and its `Area3D`.
- `temple.gd` runs the scene, the camera and the plush's reactions. `scenery.gd`, `head.gd`, `puffs.gd`,
  `hat.gd` and the `*.gdshader` files make the court and the effects.
- `plush/` and `plush.gd` are Godot Plush by Tibo (MIT), with its licence beside it. See `CREDITS.md`.

Everything random uses a generator with a fixed seed, so a run plays the same every time.
