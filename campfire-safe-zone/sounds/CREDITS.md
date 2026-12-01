# Sound credits

All three loops are cut from CC0 (public domain dedication) recordings on Freesound. The licence of each was read on its own page
(`creativecommons.org/publicdomain/zero/1.0/`), so nothing here needs credit; it is given anyway.

| File | Source | Author | Licence |
| --- | --- | --- | --- |
| `wind.wav` | "Wind through trees (loop)", Freesound 444921 | NomadApe | CC0 1.0 |
| `crackle.wav` | "Fireplace", Freesound 852107 (the pops), with a small-fire recording, Freesound 836535 (the low rumble under them) | myLoop, SilverIllusionist | CC0 1.0 |
| `melody.wav` | "Music Box Lullaby Clip", Freesound 163644 | AudioBitsAndBytes | CC0 1.0 |

## How they were chosen

The pieces were picked from the descriptions of about a dozen CC0 candidates (a wind that is a low, steady rush rather than gusts, a
campfire that is mostly crackle and rumble, a music box with nothing else in the recording), then cut and measured. Nothing was
judged by ear, so each choice rests on the measurements below.

## How they were cut

- `wind.wav`: 14 s of the recording from 0.5 s, high-passed at 55 Hz and low-passed at 1.6 kHz so it stays a soft rush, joined to
  itself with a 1.5 s equal-power crossfade. 12.5 s, mono, 48 kHz.
- `crackle.wav`: the pops of the first recording from 47 s on, and the second recording's rumble underneath, band-limited to 70 Hz to
  3.6 kHz so no sharp tick dominates, joined with a 0.6 s crossfade. About 8 s, mono, 48 kHz.
- `melody.wav`: one full period of the music box (7.665 s long, picked so the phrase ends where it began, checked by the mean squared difference across the seam), low-passed
  at 3.2 kHz, joined with a 30 ms crossfade. 7.6 s, mono, 48 kHz.

## Measurements

| File | Spectral centroid | Energy above 2 kHz | Energy above 4 kHz | Seam jump against the 99th percentile sample step |
| --- | --- | --- | --- | --- |
| `wind.wav` | 401 Hz | 0.02 % | 0 % | 0.37 |
| `crackle.wav` | 448 Hz | 2.95 % | 0.07 % | 0.20 |
| `melody.wav` | 385 Hz | 0.08 % | 0 % | 0.18 |

A seam jump below 1 means the step from the last sample back to the first is smaller than the steps inside the loop, so the loop point
cannot click. Every file is trimmed to a true peak of -6 dBFS; the lesson sets the loudness (`WIND_DB`, `CRACKLE_DB`, `MELODY_DB` in
`campfire.gd`).

Each `.wav` has an import file that sets `loop_mode` to forward, so the players loop without a gap.
