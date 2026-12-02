# Sound credits

Every file is cut from a CC0 (public domain dedication) recording on Freesound. The licence of each was read on its own page
(`creativecommons.org/publicdomain/zero/1.0/`), so nothing here needs credit; it is given anyway.

| File | Source | Author | Licence |
| --- | --- | --- | --- |
| `drums.wav` | "Drums 120 Bpm", Freesound 815679 | FlavioConcini | CC0 1.0 |
| `lead.wav` | "Random synth loop 191 wet long loop 120 bpm", Freesound 620817 | josefpres | CC0 1.0 |
| `drone.wav` | "Random synth loop 192 wet long loop 120 bpm", Freesound 621192 | josefpres | CC0 1.0 |
| `chime.wav` | "Gentle Reminder Chime", Freesound 879795 | Qvantor | CC0 1.0 |
| `whoomph.wav` | "Basic Fire Whoosh 2", Freesound 260555 | LookIMadeAThing | CC0 1.0 |
| `thunk.wav` | "Soft Impact - Pillow Hit", Freesound 872227 | KoimeMatsuchiya | CC0 1.0 |

## How they were cut

- The three music loops are each exactly 8 s (four bars at 120 BPM) at 48 kHz, so they start and end on the same tick and stay in step as they loop.
  `lead.wav` and `drone.wav` are one steady-state cycle of their sources; `drums.wav` is one bar of its source repeated four times.
- `chime.wav` (0.9 s), `whoomph.wav` (1.3 s) and `thunk.wav` (0.4 s) are the first part of each recording with a short fade in and a fade out.
- Every file is trimmed to a peak of -6 dBFS; the lesson sets the loudness (`DRUMS_DB`, `LEAD_DB`, `DRONE_DB` in `checkpoint.gd`; the cue levels in the
  same file and in `hazards.gd`).
- Nothing was judged by ear. The choices rest on the tempo, key and onset analysis of the candidates and on the recordings below.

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
