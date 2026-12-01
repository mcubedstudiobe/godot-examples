# Sound credits

Every sound here is public domain (CC0 1.0). Each Freesound page was opened and its licence read as Creative Commons 0, and the
three that come from other demos in this repository carry the same licence there. Credit is not required, and given here anyway.

None of these were listened to by whoever made them, so each was chosen from its page text and then measured: its length, how
fast it starts, how long it takes to fade 30 dB, where its energy sits in the spectrum, and for the stereo ones how far apart
the two channels are. Repeated sounds are kept soft and short so they do not wear.

| File | Made from | Why it fits |
| --- | --- | --- |
| `cast_small.wav` | [short_hard_blow.wav](https://freesound.org/people/Mikes-MultiMedia/sounds/671503/) by Mikes-MultiMedia | A puff of air, rounded off above 2.8 kHz and cut to 0.32 s: a small, soft cast for the plain version. |
| `charge_tone.wav` | ["Synth Pad Molten Iron in F3"](https://freesound.org/people/MathewHenry/sounds/699874/) by MathewHenry | A steady stretch of the pad, one clean note slowed two octaves down to about 350 Hz so it is a round hum. The demo raises it with `AudioStreamPlayer.pitch_scale` through the gather. |
| `release_boom.wav` | ["Cinematic Boom, Deep Synth Hit Stab"](https://freesound.org/people/DanJFilms/sounds/845165/) by DanJFilms | A stereo boom with nothing above 400 Hz (a quarter of its energy under 60 Hz), 3.4 s long. A soft-clipped copy, band-limited to 120 Hz to 1.2 kHz, is mixed under it so the weight survives a phone speaker. |
| `rumble.wav` | ["Low Rumble_Sound Designed"](https://freesound.org/people/KaleidacousticsAudio/sounds/628992/) by KaleidacousticsAudio | A stereo rumble whose two channels are out of phase with each other (correlation near -0.2), swelling in and fading out over 3.2 s under the tremor. |
| `wave_whoosh.wav` | `blanket-movement-6` from [Sound Effects Pack](https://opengameart.org/content/sound-effects-pack) by OwlishMedia (also used by `level-up-moment`) | A swell of moving cloth with the rumble and the hiss filtered away: soft, and it plays under the wave. |
| `thump.wav` | ["Hit on stuffed animals - ZOOM H2N"](https://freesound.org/people/RanneM/sounds/476519/) by RanneM (also used by `enemy-death-payoff`) | A dull hit on plush toys, 0.24 s, most of it under 500 Hz: it plays once for each trainee that lands on its back. |
