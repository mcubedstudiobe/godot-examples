# Weighty landing

A plush hops across a kid's bedroom desk at night, lit by one lamp and a window of moonlight:
toy building blocks, a toy drum, a stack of books and a rubber duck. Every landing has weight.
The plush stretches along its velocity in the air, squashes when it lands and a spring pulls it
back to rest; dust bunnies puff out from its feet, the camera dips, the drum booms and its skin
ripples, the duck squeaks and squashes under it. A second jump in the air is weaker and puffs a
ring of air, and every fall is pulled down harder than every rise. The four tricks are named
constants in one short script, so every number is easy to find and change.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. Everything the scene needs is
in this folder: the desk, the toys and the room are built in code and by small shaders, and the
sounds are public-domain recordings in [sounds/](sounds/CREDITS.md). The first launch compiles
the shaders, so give it a moment.

| Key | Action |
| --- | --- |
| A / D or the arrows | Run. |
| Space (or W, Up, Z) | Jump. Press again in the air for the second jump. |
| 0–4 | How many tricks the plush has (top-row digits), and reset the run. |
| C | Draw the collision capsule. It never changes shape. |
| N | Next start: the desk, the blocks, the drum, the books. |
| Enter | Reset and replay the scripted run, the same one every time. |
| R | Reset to the start. |
| P | Pause. The plush keeps breathing and blinking, and the dust holds in the air. |
| H | Show or hide the guide. |

Start on **0**: the plush hops like a block of wood. Press **1**, **2**, **3**, **4** and run the
same hops again; press **C** at any point to see the capsule the physics uses while the plush
bends around it.

## The four tricks

Each stage keeps everything below it. Stage 0 is a plain hop with no feel at all.

| Stage | Trick | What it adds |
| --- | --- | --- |
| 1 | Stretch | While in the air the plush is longer along its velocity and thinner across it, the same volume. |
| 2 | Squash and spring | A landing flattens it for a moment, harder for a harder landing, then a spring settles it back with a little wobble after a big one. |
| 3 | The ground answers | Dust bunnies puff out, the camera dips and springs back, a thud sounds, and the thing it landed on reacts: the drum skin ripples, the duck squashes. |
| 4 | Second jump | A press in the air jumps again, weaker, with a ring of air; falling is pulled down harder, so jumps feel snappy instead of floaty. |

## How it is built

| Piece | Where to look |
| --- | --- |
| The tricks | [hopper.gd](hopper.gd) is an axis-locked `CharacterBody3D` with an unscaled capsule. Every number is a `const` at the top: `STRETCH_PER_SPEED`, `STRETCH_MAX`, `SQUASH_PER_SPEED`, `SQUASH_MAX`, `SQUASH_SECONDS`, `SPRING_SECONDS`, `WOBBLE_SPEED`, `AIR_JUMP_SPEED`, `FALL_GRAVITY_MULTIPLIER`, and the run speed, jump speed and gravity they bend. |
| Never scale the collision | The plush model sits under a `Visual` node. Stretch and squash are written to `Visual.basis` in `_shape_visual()`; the `CollisionShape3D` is never touched, so a squashed plush still collides like a capsule. Press **C** to prove it. |
| Stretch | `along` is a symmetric matrix that lengthens the model along its velocity by `1 + speed * STRETCH_PER_SPEED` (capped at `STRETCH_MAX`) and thins it across by `1 / sqrt(length)`, so the volume stays the same. |
| Squash and spring | `_squash_and_spring()` (called from `_land()`) tweens `squash` up quickly over `SQUASH_SECONDS` and back with `TRANS_ELASTIC` over `SPRING_SECONDS`. The impact speed is taken *before* `move_and_slide()` stops the body, because afterwards it is gone. |
| Second jump | `air_jumps_left` refills on the floor; the jump in the air uses `AIR_JUMP_SPEED`. `FALL_GRAVITY_MULTIPLIER` applies while `velocity.y` is negative. |
| The ground answers | [bedroom.gd](bedroom.gd) listens to `landed` and `jumped`: it spawns dust from [effects.gd](effects.gd), dips the camera on a spring (`DIP_*`), plays the sound and tells the prop. Landings softer than `SETTLE_IMPACT` do nothing. |
| Dust bunnies | `Effects.dust()` is a pair of one-shot `GPUParticles3D` with a fixed seed, one hopping each way. The sprite is drawn once in code, with fine hairs, ears and eyes. The air burst is a ring shader plus a few soft puffs. |
| The toys | [course.gd](course.gd) lists the props and the scripted run. [props.gd](props.gd) builds the blocks, drum, books and duck from rounded boxes ([shapes.gd](shapes.gd)) and ellipsoids; [prop.gd](prop.gd) is what a prop does when it is landed on. [drum_skin.gdshader](drum_skin.gdshader) is a ripple, [toy_block.gdshader](toy_block.gdshader) paints the blocks. |
| The room | [room.gd](room.gd) builds the desk, the wall, the window and its moonlight, the lamp and its light, the shelf and the pictures. One warm spotlight, one cool directional light. |
| Characters | Tibo's [Godot Plush Character](https://github.com/gtibo/Godot-Plush-Character). [plush.gd](plush.gd) blends the model's own clips; [plush_motion.gd](plush_motion.gd) adds the wobble and the startled look over them and keeps breath and blinks going. |
| Same hops every time | A seeded random generator and a scripted list of `[tick, event]` pairs in [course.gd](course.gd) mean the run is identical every time it is played. |

Two details that are easy to miss:

- **The plush keeps alive on pause.** `hold()` pauses the tree but keeps the plush skeleton
  processing, so a held moment still breathes and blinks.
- **The drum's skin is a mesh, not a texture.** The ripple is a real dent in a disc of rings that
  [drum_skin.gdshader](drum_skin.gdshader) moves in the vertex stage, so the light catches it.

## Tuning order

1. Get the plain hop right first (stage 0): `RUN_SPEED`, `JUMP_SPEED` and `GRAVITY`.
2. Add the stretch. A little is a lot: `0.045` per metre per second already reads.
3. Add the squash. Keep the squash quick and the spring slow; a squash that lasts is a sticky floor.
4. Add the ground's answer. Dust and camera dip should scale with the impact, never be constant.
5. Add the second jump last, and re-test every landing: the stronger fall gravity moves them.

## Credits

- Godot Plush Character by Tibo, MIT licence: [plush/license.md](plush/license.md).
- Sounds: public domain (CC0), with sources and authors in [sounds/CREDITS.md](sounds/CREDITS.md).
- Everything else in this folder, including the room and the toys: MIT, see the repository
  [LICENSE](../LICENSE).
