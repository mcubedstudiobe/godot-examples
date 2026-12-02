# Sound credits

Every sound is cut from recordings published on Freesound under Creative Commons 0 (public domain). Each licence page was opened
and shows the Creative Commons 0 deed (`creativecommons.org/publicdomain/zero/1.0`). Credit is not required, and is given here
anyway. The cuts were taken from the high-quality MP3 preview that Freesound serves for each recording, and converted to mono,
48 kHz, 16-bit.

| Source recording | Author | Used for |
| --- | --- | --- |
| "Large Wooden Ratchet" (870838), https://freesound.org/people/CHallSmith/sounds/870838/ | CHallSmith | `tick`, and the click that gives `thunk` and `press` their edge |
| "Wood_Knocks_Muffled_1.aif" (104002), https://freesound.org/people/RutgerMuller/sounds/104002/ | RutgerMuller | the low body of `thunk` and `press` |
| "Hand Crank Music Box [G5 Note]" (732943), https://freesound.org/people/moodyfingers/sounds/732943/ | moodyfingers | `rise` |
| "Small Bell #2" (452379), https://freesound.org/people/steffcaffrey/sounds/452379/ | steffcaffrey | `chime` |

## How they were chosen and made

You cannot listen to a sound in a build log, so each was chosen and checked by measurement: its spectral centroid, how much of its
energy sits above 4 kHz, where its loudest hit begins, and how fast it decays. A sound that repeats has to be short, dull and
quiet, because a repeated bright sound grates, and none of these has any energy above 4 kHz.

- `tick.wav`: one click of the ratchet, 0.09 s. It plays each time the last wheel still turning passes a symbol, so it repeats
  dozens of times a spin and is the quietest cue (peak -17 dBFS, and the shop plays it a further 8 dB down). The recording's first
  click was cut from 4 ms before its onset, band-passed at 180 Hz to 2.6 kHz (4th-order Butterworth, forward and backward) and
  faded out over 50 ms. Measured: spectral centroid 0.77 kHz, 85% of the energy below 1.29 kHz.
- `thunk.wav`: a wheel stopping, 0.15 s. The muffled wood knock is a pure low thump (its energy sits near 120 Hz, which a phone
  speaker cannot play), so it was sped up by 2, band-passed at 90 Hz to 1.8 kHz and mixed under the ratchet's click. The cut starts
  where the knock's loudest hit begins, so a wheel's sound and its stop land on the same frame. Peak -9 dBFS. Measured: centroid
  0.75 kHz, 85% below 1.31 kHz.
- `press.wav`: the button seating under the paw, 0.08 s. The same knock sped up four times, with the click sped up by 1.3 on top.
  Peak -11 dBFS. Measured: centroid 0.97 kHz, 85% below 1.67 kHz.
- `rise.wav`: the climbing tone. It is one steady note of a music box, 0.24 s, taken from the body of the note (0.30 s to 0.62 s of
  the recording) and joined into a loop with two equal-power crossfades, so it never clicks when it repeats. The shop plays it on a
  loop and raises its pitch scale from 1.0 to 1.5 while the last wheel slows. Measured on the file: a single peak at 795 Hz, so the
  tone climbs from about 0.8 kHz to 1.2 kHz, nowhere near the shrill range. Peak -14 dBFS.
- `chime.wav`: the small bell that rings when the treat appears, 0.9 s. The first half second of the recording was pitched down an
  octave (the original is a bright 4 kHz bell), low-passed at 3 kHz, high-passed at 300 Hz and faded out over 450 ms. Peak -12 dBFS.
  Measured: centroid 2.0 kHz, single peak at 2.0 kHz.

`sounds/*.wav` are the cuts; the recordings are not stored here.
