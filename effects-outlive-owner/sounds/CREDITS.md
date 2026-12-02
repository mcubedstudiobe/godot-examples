# Sound credits

Every file is cut from CC0 (public domain dedication) recordings on Freesound. The licence of each was read on its own page
(`creativecommons.org/publicdomain/zero/1.0/`), so nothing here needs credit; it is given anyway.

| File | Source recordings | Author | Licence |
| --- | --- | --- | --- |
| `bang.wav` | "Fireworks3", Freesound 736643 (the body of the bang and its echoes), "Single Firework", Freesound 455453 (its low thump), "FRWKRec_Single Firework With City Reverb_Jaku5.wav", Freesound 552699 (its long tail) | vialgames, richwise, jakubp.jp | CC0 1.0 |
| `launch.wav` | "Rocket Launch", Freesound 840511 | qubodup | CC0 1.0 |

## How they were chosen and cut

The lesson is the bang, so the bang had to have a real crack, a body that rings, and an echo, so that a cut-off one and a whole one are easy to tell apart.
Candidates were compared by onset and spectrum, not by title; nothing was judged by ear.

- `bang.wav` (3.4 s) layers three recordings. The body is the loudest firework recording, trimmed to its onset (a single sharp rise at the start of the file,
  with echoes at 0.2 to 1.5 s) and high-passed at 90 Hz. Under it, louder, sits the thump of the second recording, low-passed at 500 Hz, for its first 1.2 s.
  The third recording, low-passed at 1.8 kHz and faded in over 0.4 s, carries the long tail. A heavy downward compressor (threshold about 42 dB under the
  peak, ratio 9, 4 ms attack, 30 ms release), a soft clip and a 5.5 kHz low-pass then flatten the opening crack into the boom under it, so the bang is a
  full, rich boom that holds its level for its first 0.4 s (every 10 ms window from 0.05 s to 0.4 s is within 3 to 8 dB of the loudest) instead of a
  crack that dies away; after that it decays steadily, about 8 dB by 1 s, 15 dB by 1.5 s and 21 dB by 2 s, with the recording's own echoes riding on it.
  Measured on the finished file: centroid about 920 Hz, 0.2 % of its energy above 4 kHz, 6 % below 120 Hz; peaked at -6 dBFS (about -19 LUFS integrated)
  with a 2 ms fade in and a 1 s fade out. Heard cut off, it stops dead.
- `launch.wav` (1.5 s) is the first part of the rocket recording after its onset, band-passed from 160 Hz to 3.2 kHz (the source's energy is 92 % above
  1.5 kHz, centroid about 3.9 kHz, which is shrill when it repeats) with a 40 ms fade in and a 0.7 s fade out, peaked at -12 dBFS. It plays at most
  three times in a run, and softly.
- Both files are 48 kHz, 16 bit, mono.
- The lesson sets the loudness: `BANG_DB` in `effects.gd` and `WHOOSH_DB` in `launcher.gd`.

## What the bang's length shows

A node that is freed stops all of its sounds at once, and a sound started on the tick its node is freed is never heard. The plain version frees the
rocket a quarter of a second after the explosion (`LINGER_TIME` in `rocket.gd`), so only the first 0.25 s of the bang is ever heard. With the three steps
on, the bang plays to its end, 3.4 s. Freeing the rocket on the very tick of the explosion plays none of it.
