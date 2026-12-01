# Sound credits

Every sound is cut from a sound published on Freesound under Creative Commons 0 (public domain). Each licence page says "Creative Commons 0". Credit is not required, and given here anyway. The cuts were taken from the high-quality MP3 preview that Freesound serves for each recording, band-passed (4th-order Butterworth, run forward and backward) to keep them soft, and saved as mono, 48 kHz, 16-bit WAV with a peak of -6.0 dBFS. The game sets how loud each one is.

| File | Source | Author |
| --- | --- | --- |
| `roll.wav` | "Skateboard rolling down wooden bridge.wav" (243762), https://freesound.org/people/Bruno_Garcez/sounds/243762/ | Bruno_Garcez |
| `finish.wav` | "Thin bell ding 2" (333695), https://freesound.org/people/Khrinx/sounds/333695/ | Khrinx |
| `surf.wav` | "oceanwaves-10.wav" (156598), https://freesound.org/people/Rmutt/sounds/156598/ | Rmutt |
| `gull.wav` | "Seagull single call" (263786), https://freesound.org/people/steaq/sounds/263786/ | steaq |

## How they were made

- `roll.wav`: The soft wooden rolling loop under the race. An unridden skateboard rolling down a small wooden bridge gives hard wheels on boards, a low textured rumble. Cut from 2.000 to 5.400 s, with the last 0.4 s cross-faded into the first 0.4 s so the end runs into the start. Band-passed 80 to 2000 Hz. Measured: 3.000 s, spectral centroid 427 Hz, 0.0009% of the energy above 2.5 kHz, 100 ms RMS level standard deviation 1.5 dB (range 6.3 dB), strongest tonal peak 4.5 dB above the local median, loop seam step 0.00163 against a median sample step of 0.00242.
- `finish.wav`: A soft ding-ding for the finish line. The first ding is the recording from 0.070 to 0.800 s; the second is the same strike resampled by 4/5 (pitched up a major third) and mixed in 0.20 s later at 0.7 gain, so the pair rises a little. Band-passed 200 to 4000 Hz, 2 ms fade-in and 0.2 s fade-out. Measured: 0.834 s long, attack (10 to 90 percent) 6 ms, last above -20 dB at 515 ms and above -30 dB at 635 ms, spectral centroid 1081 Hz, 0.53% of the energy above 3 kHz.
- `surf.wav`: A quiet wave wash that loops behind the race, taken from 7.0 to 13.0 s of a recording of ocean waves at Point Reyes, with the last 1.0 s cross-faded into the first 1.0 s. Band-passed 70 to 1800 Hz. Measured: 5.000 s, centroid 421 Hz, 0.0008% of the energy above 2.5 kHz, 100 ms RMS level standard deviation 2.2 dB, loop seam step 0.00269 against a median step of 0.00223.
- `gull.wav`: One distant gull cry, the whole 0.395 s call, band-passed 400 to 3500 Hz with a 4 ms fade-in and an 80 ms fade-out. Measured: 0.445 s long, spectral centroid 1249 Hz, 0.021% of the energy above 3 kHz, attack 28 ms, last above -20 dB at 205 ms and above -30 dB at 270 ms.
