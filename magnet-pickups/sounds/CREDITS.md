# Sound credits

`pluck.wav` is cut from a real recording published on Freesound under Creative Commons 0 (public
domain). The licence page was opened and read before use. Credit is not required, and given here anyway.

| File | Made from | Why it fits |
| --- | --- | --- |
| `pluck.wav` | "G4 soft - kalimba" by hollandm (691805), the first note | A soft kalimba note with a clean pitch and a short tail. It is the one sound the lesson plays, once for every pickup, so it has to survive being repeated and being pitched up an octave. |

The recording was lowered by five semitones so that it sits on a plain D (about 588 Hz), then high-passed
at 120 Hz and low-passed at 4.5 kHz so the rising notes never turn shrill, cut to half a second, faded in
and out, and normalised to a peak of -6 dBFS. The demo raises it with `AudioStreamPlayer.pitch_scale`: the
scale in `loot.gd` is a major scale, so the notes climb from about 588 Hz to about 1175 Hz.

Source: https://freesound.org/people/hollandm/sounds/691805/
