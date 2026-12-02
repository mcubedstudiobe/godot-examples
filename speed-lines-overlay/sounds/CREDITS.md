# Sound credits

Every sound is cut from a sound published on Freesound under Creative Commons 0 (public domain). Each licence page was opened and read before use, and each says "Creative Commons 0". Credit is not required, and given here anyway. The cuts were taken from the high-quality MP3 preview that Freesound serves for each recording and converted to mono, 48 kHz.

| File | Source | Author |
| --- | --- | --- |
| `roll.wav` | "roller skates.mp3" (141462), https://freesound.org/people/ItsFunnyInc/sounds/141462/ | ItsFunnyInc |
| `gull.wav` | "R01-71-Close up Seagull.wav" (479595), https://freesound.org/people/craigsmith/sounds/479595/ | craigsmith |

## How they were chosen and made

- `roll.wav`: the skates rolling, looped while the skater moves, louder and higher in pitch the faster it goes and silent when it has stopped. Five skate and skateboard recordings were compared by level, steadiness and spectrum; this one has a steady stretch (0.9 s to 2.7 s into the recording, its level within about 2 dB) whose energy sits low (spectral centroid 1.2 to 1.5 kHz, 0.2% of the energy above 3 kHz), where the others are hissier (2 to 4 kHz). The stretch was joined to itself with a 0.4 s equal-power cross-fade so the end runs into the start, band-passed at 80 Hz and 3.5 kHz (4th-order Butterworth, run forward and backward over three repeats of the loop so the seam is filtered too) and levelled by dividing it by its own 40 ms RMS envelope (gain at most 10 dB, also over the three repeats) so that no gap or knock comes round once per loop, and normalised to a peak of -6.0 dBFS. Measured on the file: 1.4 s long, spectral centroid 792 Hz, 0.16% of the energy above 2.5 kHz, a step of 0.0084 between the last and the first sample (the median step is 0.0024), so the loop point has no click. Its level in 50 ms windows stays within 2.5 dB (standard deviation); before the levelling the recording had a gap that dropped 20 dB below the rest once per loop. The file's import sets the loop mode to forward.
- `gull.wav`: one gull call, the call from 0.55 s to 1.17 s of the recording (the first of its three), with a 6 ms fade-in and a 120 ms fade-out, band-passed at 250 Hz and 2.2 kHz so it is never shrill. Measured: 0.62 s long, spectral centroid 1.43 kHz, 2.7% of the energy above 2.5 kHz, peak -6.0 dBFS. The demo plays it at a low level (`CALL_DB` in `gull.gd`) with a pitch that depends on the gull, for one gull in twelve, so it never repeats like a loop.
- Nothing was judged by ear. The choices rest on the level, spectrum and onset analysis of the candidates and on measurements of recordings of the running demo.

## Measurements of the running demo

Recorded from the demo at 60 frames a second under a fixed clock:

| Sound | Measured |
| --- | --- |
| Roll at top speed | -35 to -46 dBFS in 50 ms windows (median -37 dBFS, the loop's own texture), falling with the speed to -52 dBFS at 5.6 m/s and to digital silence once the skater has stopped, and back up as it speeds up |
| A gull's call | -35 to -38 dBFS in 50 ms windows, about 5 dB above the roll's median (-42.6 dBFS in the same take); one call per 5 s stage, since one gull in twelve calls |
