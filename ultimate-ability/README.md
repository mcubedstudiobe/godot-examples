# Ultimate ability

A plush wizard stands in a ruined stone circle on a misty moor at dusk and casts a long-cooldown, big-damage spell at three plush
trainees in padded armour. A plain cast does what every other cast does. Five steps turn it into a moment:

1. **A gather.** For a second the caster gathers energy: soft motes flow in from a shell round it to the glowing orb on its
   staff, and a tone climbs with `AudioStreamPlayer.pitch_scale`.
2. **A darkening.** The sky, the ambient light, the fog and the scene's lights go down, while the caster keeps its own light
   (a `SpotLight3D` and the orb's `OmniLight3D`, on a render layer only the caster is on). The trainees get a soft light of their own on a layer only they are on, so their shields and faces still read.
3. **A slowdown.** For the last half second of the gather `Engine.time_scale` drops. The caster's `PlushMotion` divides the
   scale back out of its delta, so only the world slows and the caster keeps full speed.
4. **A push.** `Camera3D.fov` narrows through the gather, snaps wide on the release and settles; the camera turns a little toward the caster as it narrows.
5. **The release.** A bright pulse that ramps up over several frames (never a flash), a wave that crosses every edge, a long
   tremor, a boom from every speaker, and the trainees blown onto their backs with their caps flying. They sit up dazed.

Every cast is worth the same damage at every stage. Only how it looks, sounds and feels changes.

## Run it

Open `project.godot` in **Godot 4.7** (Forward+) and press **F5**. The first launch compiles the shaders, so give it a moment.
Everything the scene needs is in this folder: the moor is built in code, and the sounds are public-domain recordings in
[sounds/](sounds/CREDITS.md).

| Key | Action |
| --- | --- |
| Space | Cast. A press while a cast is still playing is ignored. |
| 0 to 5 | Pick a stage and set the moor out again (top-row digits). |
| R | Start again at the current stage. |
| H | Show or hide the guide. |

Press **0** and cast to see the plain spell, then press **1** and cast again, and add **2**, **3**, **4** and **5** one at a time.

## The six stages

Each stage keeps everything below it.

| Stage | What it adds |
| --- | --- |
| 0 | The spell fires at once with a small effect. The trainees flinch. |
| 1 | A gather of `GATHER_SECONDS`: inward motes and a tone from `TONE_PITCH_FROM` to `TONE_PITCH_TO`. |
| 2 | The moor darkens over `DARKEN_SECONDS` and comes back over `LIGHTS_BACK_SECONDS`. |
| 3 | The last `SLOW_SECONDS` of the gather run at `SLOW_SCALE`. |
| 4 | The field of view narrows to `PUSH_FOV`, snaps to `PULL_FOV` over `PULL_SECONDS` and settles over `SETTLE_SECONDS`. |
| 5 | The pulse (`PULSE_PEAK`, ramped over `PULSE_RAMP_SECONDS`), the wave (`WAVE_SECONDS`), the tremor (`TREMOR_SECONDS`, `TREMOR_METRES`) and the boom. |

The plushes never dance. The trainees huddle and peek as the charge builds, and are blown over and sit up dazed.

## How it is built

| Piece | Where to look |
| --- | --- |
| The lesson | [ultimate.gd](ultimate.gd) is the whole lesson. `cast()` starts it, `advance()` runs the gather, `_release()` and `_impact()` fire the spell, and `_camera()` drives the field of view and the tremor. Every number is a `const` at the top of the file, and the randomness is seeded. |
| The clock | There are no timers and no tweens in the gather: one clock, `gather_clock`, counts real seconds (the frame's delta divided by the `Engine.time_scale` the frame began with), and every step is a function of it. A reset has nothing left running to cancel, and `Engine.time_scale` is put back to 1.0 on the release, on every reset and when the scene is left. |
| The slowdown | `Engine.time_scale = SLOW_SCALE` for the last `SLOW_SECONDS`. The caster is stepped by real time (`Ultimate.real_seconds` divides the scale out of the frame's delta); [plush_motion.gd](plush_motion.gd) divides the scale out of its own delta when `ignores_time_scale` is set. The trainees take the scaled delta, so they slow with the world. |
| The darkening | [scenery.gd](scenery.gd) holds the `DARK_*` multipliers and a `dark` value from 0 to 1 that scales the sky, the ambient light, the fog and the scene lights. The caster's lights only reach render layer 2, which only the caster is on, and `trainee_key` only reaches layer 3, which only the trainees are on. |
| The motes | [motes.gd](motes.gd): a `MultiMesh` of camera-facing quads with the soft [glow.gdshader](glow.gdshader). Each mote's place is a function of the clock and a seeded phase, so the charge always looks the same. |
| The pulse and the wave | [screen_fx.gd](screen_fx.gd) draws two `ColorRect`s under the interface. [pulse.gdshader](pulse.gdshader) adds a warm light that is held back round the caster. [wave.gdshader](wave.gdshader) is a soft ring that grows from the caster until it has crossed every edge, and bends the picture a little where it passes. |
| The tremor | A decaying wobble added to the camera's transform, along its own right and up axes, with a little roll. |
| The staff | In the caster's right paw: a `BoneAttachment3D` on the plush's hand bone (`DEF-hand.R`) with the staff as its child, so the paw carries it wherever it goes. The pose is set by where the hand goes and which way the glove's thumb points. |
| The trainees | [trainee.gd](trainee.gd) walks a trainee through fear, huddle, peek, blow, lie and sit up. Its cap and shield are separate bodies thrown with a little ballistics. |
| The interface | [hud.gd](hud.gd) draws the ability slot and the damage number on a 480 by 270 canvas, scaled up. The slot shows the damage and the cooldown, and a cooldown sweep runs after a cast. |
