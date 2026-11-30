# Chest reward reveal

A plush in a pirate bandana stands in a treasure cave beside a chest, with a shaft of daylight falling
from a hole in the roof. Press F5, then Space. The chest opens, and the reward (a sword) arrives with a
build-up: a tease, light from inside, a pause, and a catch. The same chest, plush and sword are used for
a plain opening, so the only difference is what happens before the lid goes up.

| Key | What it does |
| --- | --- |
| `Space` | Open the chest with the stage that is selected. |
| `0` to `4` | Pick the stage, then reset. |
| `R` | Reset. |
| `H` | Hide or show the guide text. |

## The stages

| Stage | What the opening does |
| --- | --- |
| `0` | Plain: the lid flips open, the sword lies flat inside, the plush looks underwhelmed. |
| `1` | The tease: something inside bumps the lid twice before anyone touches it. The plush hops back at the first bump. |
| `2` | Light inside: the lid lifts a few degrees, a bright light shines out of the gap, gold light spills and the room darkens. |
| `3` | The pause: the game is paused, and only the chest, the plush and the sword keep running. The water drips and the dust in the shaft stop in mid-air. |
| `4` | The reward: the sword floats up and turns once, the plush catches it and holds it out to the camera, a short fanfare plays, and the game is unpaused. |

Each stage adds to the one before it.

## Where things are

- `cave.gd`: the lesson. Every knob is a named constant at the top. `open_chest()` builds the whole
  sequence as one Tween on the chest; `_pause_the_game()` sets `get_tree().paused` and
  `_unpause_the_game()` clears it. `_ready()` sets the chest, the plush and the reward to
  `PROCESS_MODE_ALWAYS`, and everything else keeps the default.
- `chest.gd`: the chest, its lid, its light, and the burst of sparks the chest owns (so they keep
  running in the pause).
- `hero.gd`: the plush's reactions, and the `BoneAttachment3D` the sword is reparented onto at the catch.
- `ambient.gd`: the water drips and dust motes. They are on the default process mode, which is why they
  freeze in the pause.
- `plush_motion.gd`: breathing, blinking, and the reach that puts both paws on the sword.
- `scenery.gd`, `props.gd` and the `.gdshader` files: the cave, the gold, the barrels, the sword.
- `plush/`: the Godot Plush character by Tibo (MIT, see `plush/license.md`).
- `sounds/`: CC0 recordings, credited in `sounds/CREDITS.md`.

Open `project.godot` in **Godot 4.7** (Forward+, Jolt physics) and press **F5**. The first launch
compiles the shaders, so give it a moment.
