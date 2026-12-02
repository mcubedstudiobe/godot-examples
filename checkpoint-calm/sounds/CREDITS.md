# Sound credits

Every file but the drone is cut from a CC0 (public domain dedication) recording on Freesound. The licence of each was read on its own page
(`creativecommons.org/publicdomain/zero/1.0/`), so nothing here needs credit; it is given anyway. The drone is synthesised for this demo (below).

| File | Source | Author | Licence |
| --- | --- | --- | --- |
| `drums.wav` | "Drums 120 Bpm", Freesound 815679 | FlavioConcini | CC0 1.0 |
| `lead.wav` | "Random synth loop 191 wet long loop 120 bpm", Freesound 620817 | josefpres | CC0 1.0 |
| `drone.wav` | synthesised for this demo, no source recording | this repository | CC0 1.0 |
| `chime.wav` | "Gentle Reminder Chime", Freesound 879795 | Qvantor | CC0 1.0 |
| `whoomph.wav` | "Basic Fire Whoosh 2", Freesound 260555 | LookIMadeAThing | CC0 1.0 |
| `thunk.wav` | "Soft Impact - Pillow Hit", Freesound 872227 | KoimeMatsuchiya | CC0 1.0 |

## How they were cut

- The three music loops are each exactly 8 s (four bars at 120 BPM) at 48 kHz, so they start and end on the same tick and stay in step as they loop.
  `lead.wav` is one steady-state cycle of its source; `drums.wav` is one bar of its source repeated four times.
- `chime.wav` (0.9 s), `whoomph.wav` (1.3 s) and `thunk.wav` (0.4 s) are the first part of each recording with a short fade in and a fade out.
- Every file is trimmed to a peak of -6 dBFS; the lesson sets the loudness (`DRUMS_DB`, `LEAD_DB`, `DRONE_DB` in `checkpoint.gd`; the cue levels in the
  same file and in `hazards.gd`).
- Nothing was judged by ear. The choices rest on the tempo, key and onset analysis of the candidates and on the recordings below.

## Keys

| Layer | Key and root, by chroma analysis of the file |
| --- | --- |
| `lead.wav` | centres on A major (bar one is an A chord, E and C-sharp over it); its relative F-sharp minor and C-sharp minor score within a hair of it, as the loop moves through D and G chords too |
| `drone.wav` | A, with its fifth E: a pure open fifth, so no third to pull it towards major or minor. A is the tonic of A major, the third of F-sharp minor and the fifth of D major, so the drone alone sounds settled under any of the lead's readings |
| `drums.wav` | unpitched |

The Freesound loop first chosen for the drone is a chord progression in F-sharp minor, not a drone: its root sat a third off the lead's tonic. It was replaced by a
synthesised drone: five sine-harmonic voices on A1, E2, A2, E3 and A3 (just fifth), each a pair a quarter of a hertz apart for a slow shimmer, with a slow swell, at
48 kHz, 8 s, every partial a whole number of cycles per loop so the loop closes without a click.

## Measurements

Measured from recordings of the running demo, one layer at a time, over three loops (24 s):

| Layer | Loop-to-loop lag | Correlation of one loop with the next |
| --- | --- | --- |
| drums | 1 sample at 48 kHz | 0.973 |
| lead | 1 sample at 48 kHz | 0.994 |
| drone | 1 sample at 48 kHz | 0.996 |

The drums land every 500 ms, on the same offsets in every loop (2.1 ms after the loop start, then every 500 ms). The three layers' playback positions
agree to five decimal places on every frame of a 25 s recording. The lag is one sample on every loop, so the loops do not drift. Why the correlation sits a little below 1 was not investigated.

Each music `.wav` has an import file that sets `loop_mode` to forward, so the players loop without a gap.
