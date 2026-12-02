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
  centroid about 1 kHz, with echoes at 0.2 to 1.5 s). Under it sits the thump of the second recording, low-passed at 500 Hz (its energy is 49 % below
  120 Hz, centroid about 300 Hz) for its first 1.2 s. The third recording, low-passed at 1.8 kHz and faded in over 0.4 s, carries the long tail. A downward compressor (threshold about 32 dB under the peak, ratio 4.5, 3 ms attack, 0.3 s release)
  evens the three so the ring sits close under the crack, then the file is peaked at -6 dBFS with a 2 ms fade in and a 1 s fade out.
  Measured on the finished file: onset in the first 10 ms, centroid about 800 Hz, 11 % of its energy under 120 Hz, 29 % between 120 and 400 Hz, 47 % between
  400 Hz and 1.5 kHz, and the level never falls 30 dB under the peak until 2.6 s.
- `launch.wav` (1.5 s) is the first part of the rocket recording after its onset, band-passed from 160 Hz to 3.2 kHz (the source's energy is 92 % above
  1.5 kHz, centroid about 3.9 kHz, which is shrill when it repeats) with a 40 ms fade in and a 0.7 s fade out, peaked at -12 dBFS. It plays at most
  three times in a run, and softly.
- Both files are 48 kHz, 16 bit, mono.
- The lesson sets the loudness: `BANG_DB` in `effects.gd` and `WHOOSH_DB` in `launcher.gd`.

## What the bang's length shows

A node that is freed stops all of its sounds at once, and a sound started on the tick its node is freed is never heard. The plain version frees the
rocket a quarter of a second after the explosion (`LINGER_TIME` in `rocket.gd`), so only the first 0.25 s of the bang is ever heard. With the three steps
on, the bang plays to its end, 3.4 s. Freeing the rocket on the very tick of the explosion plays none of it.
