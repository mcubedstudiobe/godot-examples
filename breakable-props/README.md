# Breakable props

A plush in safety goggles and overalls walks along a row of wooden crates and clay pots in a
workshop and smashes each one with a baseball bat. Press F5, then use the keys to pick how much of a
break each hit gets. The same swing goes from a crate that simply vanishes to one that flashes,
bursts into pieces, rattles on the floor and shrinks away.

| Key | What it does |
| --- | --- |
| `Space` | Swing at the next prop. Once the row is used up, `Space` sets it out again. |
| `0` to `4` | Pick a stage and reset. |
| `R` | Reset. |
| `H` | Hide or show the guide text. |

## The stages

| Stage | What the hit does |
| --- | --- |
| `0` | Nothing. The prop is gone the moment the bat lands. |
| `1` | The hit lands: for a frame or two the prop turns bright and pinches inward, then it is gone. |
| `2` | The swap: the whole prop is hidden and a pre-cut copy made of separate rigid bodies takes its place. Every piece is pushed away from the impact point with `apply_impulse`, with a little spin. |
| `3` | Noise: the break crack plays, and each piece plays a small knock the first time it touches the floor, so the sound outlasts the swing. |
| `4` | Clean-up: the debris stays for a few seconds, then every piece shrinks to nothing. |

## Where things are

- `smash.gd`: the whole lesson. Every knob is a named constant at the top, `_hit()` is stage one,
  `_swap()` is stage two, `_on_piece_touched()` is stage three and `_step_debris()` is stage four.
- `prop.gd`, `breakables.gd`, `lathe.gd`: each prop as a whole model plus a pre-cut copy. The crate
  is made of slats, posts and plates; the pot is lathed and split into jagged shards.
- `plush.gd`, `plush_motion.gd`, `gear.gd`: the hero. The bat sits on a `BoneAttachment3D` on the
  right hand bone, so it goes wherever the hand goes through the swing. The arm swing is procedural
  bone motion, a `SkeletonModifier3D`.
- `scenery.gd`: the workshop.
- `plush/`: the Godot Plush Character by Tibo (MIT, see `plush/license.md`).
- `sounds/`: CC0 recordings, credited in `sounds/CREDITS.md`.

Open `project.godot` in **Godot 4.7** (Forward+, Jolt physics) and press **F5**. The first launch
compiles the shaders, so give it a moment.

## Credits

- Character: Tibo's [Godot Plush Character](https://github.com/gtibo/Godot-Plush-Character), MIT, see
  [plush/license.md](plush/license.md).
- Sounds: public domain (CC0), with sources and authors in [sounds/CREDITS.md](sounds/CREDITS.md).
- Everything else in this folder, including the workshop and the props: MIT, see the repository
  [LICENSE](../LICENSE).
