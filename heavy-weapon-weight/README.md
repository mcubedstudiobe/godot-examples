# Heavy weapon weight

Two plushes in woolly hats stand on a frozen lake at dawn, each holding the same giant mallet in
both hands over a tile of ice with a fish under it. Press F5, then swing. Both mallets do the same
damage. The left plush swings it with a plain linear tween. The right one swings it with weight:
it hesitates, accelerates, lands and has trouble lifting the head out again. Only the timing differs.

| Key | What it does |
| --- | --- |
| `Space` | Swing both mallets. |
| `Left` / `Right` | Swing only the light / the heavy one. |
| `0` to `4` | Pick how much weight the heavy swing gets, then reset. |
| `E` | Turn the impact extras (camera jolt, dust ring, ice chips, the fish leaping) on or off. With them off the heavy swing changes nothing but its timing, hit-stop included. |
| `R` | Reset. |
| `H` | Hide or show the guide text. |

## The stages

| Stage | What the heavy swing does |
| --- | --- |
| `0` | The same linear swing as the light one. |
| `1` | It hesitates: the mallet is lifted back and held there for a moment. |
| `2` | It accelerates: an ease-in, slow at the top and fast at the bottom. |
| `3` | It lands: a few frames of hit-stop, a camera jolt, a ring of dust, and the fish leaps out. |
| `4` | It is hard to lift: the head stays buried for a beat, then the plush hauls it back slowly. |

## Where things are

- `lake.gd`: the lesson. Every knob is a named constant at the top; `swing_light()` is the linear
  tween and `swing_heavy()` is the Tween chain with the lift, hold, swing, hit-stop and haul back.
- `lane.gd`: one plush, its tile, its hole and its fish. The mallet rides a `BoneAttachment3D`.
- `plush_motion.gd`: breathing, blinking, and the reach that keeps both paws on the handle through
  the swing.
- `props.gd`, `scenery.gd`, and the `.gdshader` files: the mallet, the hut and pines, the ice.
- `plush/`: the Godot Plush character by Tibo (MIT, see `plush/license.md`).
- `sounds/`: CC0 recordings, credited in `sounds/CREDITS.md`.

Open `project.godot` in **Godot 4.7** (Forward+, Jolt physics) and press **F5**. The first launch
compiles the shaders, so give it a moment.
