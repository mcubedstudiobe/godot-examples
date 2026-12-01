# Sound credits

Every sound is cut from recordings published on Freesound under Creative Commons 0 (public domain). Each licence page was opened and
read before use, and each shows the Creative Commons 0 deed (`creativecommons.org/publicdomain/zero/1.0`). Credit is not required,
and is given here anyway. The cuts were taken from the high-quality MP3 preview that Freesound serves for each recording, and
converted to mono, 48 kHz, 16-bit.

| Source recording | Author | Used for |
| --- | --- | --- |
| "Glass Tap" (427389), https://freesound.org/people/zembacraftworks/sounds/427389/ | zembacraftworks | `tick`, and the glass part of `click`, `pop` and `thud` |
| "Cork pop" (335357), https://freesound.org/people/Andre_Desartistes/sounds/335357/ | Andre_Desartistes | the cork part of `click`, `pop` and `thud` |
| "cartoon_wink_magic_sparkle.wav" (511485), https://freesound.org/people/MLaudio/sounds/511485/ | MLaudio | `shimmer` |
| "Forest, light rain.wav" (523391), https://freesound.org/people/Anya_Media/sounds/523391/ | Anya_Media | `drizzle` |
| "Morning Birds in a Quiet Urban Garden" (798842), https://freesound.org/people/WhisperingEarth/sounds/798842/ | WhisperingEarth | `birds` |

## How they were chosen and made

You cannot listen to a sound in a build log, so each was chosen and checked by measurement: its spectral centroid, how much of its
energy sits above 4 kHz, how fast it decays, and where its onsets fall. Every sound that repeats has to be short, dull and quiet; the
owner has twice objected to repeated sounds that grate. Nothing below has more than a few percent of its energy above 4 kHz except
the birds, which are the song band of a recording and play far under everything else.

- `tick.wav`: the soft glass tick that ends each wobble, 0.16 s. It repeats up to three times a throw, so it has to be dull. The
  tap recording itself is bright (nearly half its energy is above 4 kHz), and another glass tap (Freesound 262958) peaked at 2.8
  kHz with a sharp 40 ms ring, so this one was cut from 4 ms before the tap's onset and band-passed at 150 Hz to 2.8 kHz (4th-order
  Butterworth, forward and backward), faded in over 3 ms and out over 80 ms, and set to a peak of -9 dBFS. Measured on the file:
  spectral centroid 1.56 kHz, 85% of the energy below 1.96 kHz, nothing above 4 kHz.
- `click.wav`: the cork seating in the glass neck on a catch, 0.2 s. The cork recording is a dull plop (its centroid is 210 Hz, so a
  phone speaker would not play it), so its first 0.16 s was sped up by 1.8 (which raises the pitch by the same factor) and
  band-passed at 220 Hz to 2.6 kHz, then the glass tap (400 Hz to 3.2 kHz, at 55% level) was laid 12 ms after it, the hard
  edge of the stopper meeting the glass. Peak -8 dBFS. Measured: centroid 0.995 kHz, 85% below 1.19 kHz.
- `shimmer.wav`: the sparkle that follows the click, 0.95 s, under the one second the lesson allows. A second sparkle recording
  (Freesound 880770) is one bell-like tone at 2.0 kHz, which rings rather than shimmers, so it was passed over. The first 0.95 s of
  this recording was band-passed at 300 Hz to 6.5 kHz, faded in over 10 ms and out over 450 ms, and set to a peak of -12 dBFS.
  Measured: centroid 2.58 kHz, 85% below 3.14 kHz.
- `pop.wav`: the cork leaving the neck on an escape, 0.4 s. The first 0.5 s of the cork recording was sped up by 2.2 (centroid up
  from 210 Hz so a phone speaker plays it), band-passed at 160 Hz to 3.2 kHz, then the glass tap (500 Hz to 3.0 kHz, at 35%
  level) was laid 6 ms under it. Peak -7 dBFS. Measured: centroid 0.76 kHz, 85% below 1.42 kHz.
- `thud.wav`: the capsule landing on grass, 0.3 s, quieter than the others (peak -11 dBFS). The cork recording sped up by 1.5 and
  band-passed at 120 Hz to 2.2 kHz, with the glass tap at 25% level. Measured: centroid 0.62 kHz.
- `drizzle.wav`: a very quiet loop of the cloud's drizzle, 6.2 s. The rain recording is very quiet (its peak is -44 dBFS), so 7 s
  from 10 s into it, a steady stretch with no drops standing out, was band-passed at 250 Hz to 6 kHz, then the last 0.8 s was
  cross-faded into the first (equal power) so the end runs straight into the start. Peak -14 dBFS. Measured: centroid 0.92 kHz,
  1% of the energy above 4 kHz. The demo plays it at about -16 dB while the cloud rains on the plush, and silent otherwise.
- `birds.wav`: a barely-there morning, 12 s. The garden recording is mostly traffic rumble (its centroid is 213 Hz), so 13 s of it
  were band-passed at 1.8 kHz to 7.5 kHz, which leaves the song and drops the rumble, then cross-faded into a loop the same way
  as the drizzle. Peak -14 dBFS, and an RMS of -42 dBFS, so the demo's -22 dB leaves it faint under everything.
