# Springy jump pad

A plush ringmaster runs off a low ledge, lands on a drum-skin jump pad inside a small circus tent, and the pad launches it to a high ledge. Open this folder in Godot 4.7 and press F5. Everything is code and small shaders; the only imported assets are the plush model and its textures and the four sounds.

## Keys

| Key | Does |
| --- | --- |
| A / D or arrows | Run |
| Space | Hop |
| 0 to 5 | Pick a stage and set the tent out again |
| Enter | A scripted run to the pad |
| R | Reset |
| P | Hold the game (the plush keeps breathing) |
| H | Hide the guide text |

## The stages

Each stage adds one step on top of the last. The lesson is in `jump_pad.gd`.

0. **Plain pad.** A trigger sets the launch velocity the moment the plush lands.
1. **Load the spring.** The pad takes the plush's weight and sinks under it for a moment first.
2. **Fire it.** The pad snaps up past rest and settles with an elastic wobble.
3. **Shape the player.** The plush's `Visual` squashes while the pad sinks and stretches at take-off. The collision shape never scales.
4. **One launch velocity.** A sparks trail marks the plush's real position every few ticks. The pad only sets the velocity once; gravity draws the whole arc.
5. **Dust, ripple and a twang.** A soft puff of sawdust, a ripple across the skin and the sounds.

Every knob is a named constant at the top of its script, and all randomness is seeded, so every run looks the same.

## Credits

The plush model and textures are the Godot Plush Character by Tibo (MIT, see `plush/`). The sounds are CC0 recordings, listed in `sounds/CREDITS.md`.
