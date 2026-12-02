# Sound credits

Every file is cut from a CC0 (public domain dedication) recording on Freesound. The licence of each was read on its own page and says "Creative Commons 0",
so nothing here needs credit; it is given anyway. The cuts were taken from the high-quality MP3 preview that Freesound serves for each recording, filtered
(4th-order Butterworth) and saved as mono, 48 kHz, 16-bit WAV with a peak of -6.0 dBFS. The game sets how loud each one is.

| File | Source recordings | Author | Licence |
| --- | --- | --- | --- |
| `pumpkin_thud.wav` | "Pumpkin Banging", Freesound 456444 (the body), "Wooden mallet", Freesound 535629 (a board tapped with a mallet, for the knock) | brandonmoeller, leo153 | CC0 1.0 |
| `pumpkin_crack.wav` | "Pumpkin Banging", Freesound 456444 (the body), "Cutting Ripe Watermelon", Freesound 752214 (the crack and squelch) | brandonmoeller, qubodup | CC0 1.0 |
| `roll_loop.wav` | "Rolling Ball Loop", Freesound 260778 (a bowling ball) | SquirmTheVerm | CC0 1.0 |
| `hop.wav` | "Swishes_9_hill_curve_stronger.wav", Freesound 614169 (the same file as in the forgiving-platformer-jump example) | videofueralle | CC0 1.0 |
| `ding.wav` | "Thin bell ding 2", Freesound 333695 (the same file as `finish.wav` in the rubber-band-racers example) | Khrinx | CC0 1.0 |

## How they were chosen and cut

Candidates were compared by onset, spectrum and level, not by title, and nothing was judged by ear.

- `pumpkin_thud.wav` (0.30 s) layers two recordings with their onsets aligned: the heaviest of the four hand-whacks of a pumpkin in its source (cut from
  2.179 s), band-passed 220 Hz to 1.1 kHz, and a knock of a mallet on a board (cut from 7.535 s), band-passed 200 Hz to 1 kHz at -4.4 dB. A 70 ms
  exponential decay keeps it short; a 3 ms fade in and a 60 ms fade out. The first version of this thud sat at 60 to 250 Hz, which a phone speaker
  does not play, so the body was moved up. Measured: centroid 446 Hz, 84 % of the energy between 200 and 800 Hz, nothing under 150 Hz, 0.00 % above
  2.5 kHz, peak 8.8 ms in. It is the soft knock of the pumpkin on the stop beam and the deck.
- `pumpkin_crack.wav` (0.5 s) layers two recordings with their onsets aligned: the pumpkin whack, low-passed at 1.8 kHz, for the body, and the
  watermelon crack and the squelch after it, high-passed at 60 Hz and low-passed at 4 kHz at -8 dB. Measured: centroid 707 Hz, 8.3 % of the energy above
  2.5 kHz and 1.1 % above 5 kHz. It plays once, when the slice breaks off.
- `roll_loop.wav` (3.0 s): a bowling ball rolling, cut from 1.0 s to 4.4 s, high-passed at 60 Hz and low-passed at 1.5 kHz, the first 0.4 s an equal-power
  cross-fade with the source's 4.0 to 4.4 s so the end runs into the start. Measured: centroid 175 Hz, 99.9 % of the energy under 600 Hz, nothing above
  2.5 kHz; the step at the loop point is 0.65 of the median sample step. The scene plays it while the pumpkin is on the boards, louder and higher in
  pitch the faster it goes.
- `hop.wav` (0.24 s) and `ding.wav` (0.83 s) are reused unchanged: the judge's hop out of the way, and the soft ding of the scale. Their cuts and
  measurements are in the credits of the examples named above.
- All files are 48 kHz, 16 bit, mono. The loudness is set in `main.gd`: `THUD_DB`, and the volume of each player.
