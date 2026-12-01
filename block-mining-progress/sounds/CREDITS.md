# Sound credits

Every sound is cut from a sound published on Freesound under Creative Commons 0 (public domain). Each licence page was opened and read before use, and each says "Creative Commons 0". Credit is not required, and given here anyway. The cuts were taken from the high-quality MP3 preview that Freesound serves for each recording and converted to mono, 48 kHz.

| File | Source | Author |
| --- | --- | --- |
| `tap.wav` | "Pickaxe3" (760567), https://freesound.org/people/NoisyRedFox/sounds/760567/, layered with "Stone hit" (431019), https://freesound.org/people/CamoMano/sounds/431019/ | NoisyRedFox, CamoMano |
| `burst.wav` | "Rock destroy" (524312), https://freesound.org/people/Bertsz/sounds/524312/ | Bertsz |
| `chime.wav` | "ding2.wav" (515643), https://freesound.org/people/MashedTatoes2/sounds/515643/ | MashedTatoes2 |

## How they were chosen and made

Five candidate recordings were downloaded for each role and measured (onset, how long the sound rings, spectral centroid, the share of energy above 3 kHz). The repeated sound had to be soft and short, so the choice for `tap.wav` went to a dull, low impact with almost no top end over the sharper "clink" recordings.

- `tap.wav`: The pick landing on the rock, played at a higher pitch each step. A dull pick strike (the first 0.164 s of "Pickaxe3", band-passed 140 to 4500 Hz) layered with a stone knock ("Stone hit" from 0.038 s to 0.200 s, band-passed 300 to 3500 Hz) at half its level. 0.160 s long, faded in over 1 ms and out over 50 ms, normalised to a peak of -6.0 dBFS, mono, 48 kHz, 16-bit. Measured on the file: spectral centroid 513 Hz, loudest component at 243 Hz, 90 percent of the energy below 931 Hz, 1.5 percent of the energy above 3 kHz, onset at 4 ms, peak at 23 ms, and the last moment above -20 dB at 116 ms and above -30 dB at 134 ms (5 ms RMS level, counted from the start of the file). It has no single steady pitch, so the rise is heard as the whole knock moving up, which `AudioStreamPlayer.pitch_scale` does for any recording.
- `burst.wav`: The rock bursting. The first 0.85 s of "Rock destroy", band-passed 60 to 7000 Hz, faded in over 0.5 ms and out over 0.3 s, normalised to -6.0 dBFS, mono, 48 kHz, 16-bit. Measured on the file: spectral centroid 1302 Hz, loudest component at 241 Hz, 90 percent of the energy below 2909 Hz, 8.5 percent above 3 kHz, onset at 1 ms and peak at 14 ms. This is the one loud sound, and it plays once per rock.
- `chime.wav`: The nugget coming to rest. A short bright ding cut from 0.02 s to 0.40 s of "ding2.wav", band-passed 500 to 5200 Hz, faded in over 2 ms and out over 0.2 s, normalised to -6.0 dBFS, mono, 48 kHz, 16-bit. 0.334 s long. Measured on the file: spectral centroid 1563 Hz, loudest component at 1154 Hz, 90 percent of the energy below 3094 Hz, onset at 12 ms, peak at 27 ms.
