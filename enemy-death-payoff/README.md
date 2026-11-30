# Enemy death payoff

A plush in a hard hat swings a rubber mallet at a row of wary plush factory rejects, on a toy
factory floor after hours. Press F5, then use the keys to pick how much of a payoff each kill gets.
The same swing goes from an enemy that simply vanishes to one that swells, holds, breaks into
pieces of itself and leaves the room ringing.

| Key | What it does |
| --- | --- |
| `Space` | Swing the mallet. Once an enemy is down, `Space` brings up the next one. |
| `0` to `5` | Pick a stage and reset. |
| `R` | Reset. |
| `H` | Hide or show the guide text. |

## The stages

| Stage | What the kill does |
| --- | --- |
| `0` | Nothing. The enemy is gone the moment the mallet lands. |
| `1` | A warning: the enemy swells for a few frames, then it is gone. |
| `2` | A hold: the swell, then the whole game crawls for a moment (hit-stop). |
| `3` | The break: the enemy is swapped for pieces of itself and tufts of stuffing, launched away from the blow with `apply_impulse`. |
| `4` | The impact: the camera jolts, a deep boom plays, the pieces linger and then shrink away. |
| `5` | A boss: the colour drains out of the world and time crawls before its pieces fly. |

## Where things are

- `factory.gd`: the whole payoff. Every knob is a named constant at the top, and `resolve_hit()` is
  where each stage adds its beat.
- `looks.gd`: each reject's patch or button, the pieces (cut from the plush's own mesh), the tufts
  of stuffing and the puff.
- `plush_motion.gd`: the hero's mallet swing and the enemies' wary stance, written as procedural
  bone motion.
- `scenery.gd`: the factory.
- `plush/`: the Godot Plush character by Tibo (MIT, see `plush/license.md`), plus `plush_pieces.glb`,
  its mesh cut at the seams into pieces.
- `sounds/`: CC0 recordings, credited in `sounds/CREDITS.md`.

Open `project.godot` in **Godot 4.7** (Forward+, Jolt physics) and press **F5**. The first launch
compiles the shaders, so give it a moment.

## Credits

- Character: Tibo's [Godot Plush Character](https://github.com/gtibo/Godot-Plush-Character), MIT, see
  [plush/license.md](plush/license.md).
- Sounds: public domain (CC0), with sources and authors in [sounds/CREDITS.md](sounds/CREDITS.md).
- Everything else in this folder, including the factory and the props: MIT, see the repository
  [LICENSE](../LICENSE).
