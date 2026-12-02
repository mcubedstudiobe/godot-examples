# Sound credits

Every sound is cut from a recording published on Freesound under Creative Commons 0 (public domain). Each licence page was opened and read before use, and each shows the Creative Commons 0 deed (`creativecommons.org/publicdomain/zero/1.0`). Credit is not required, and is given here anyway. The cuts were taken from the high-quality MP3 preview that Freesound serves for each recording and converted to mono, 48 kHz, 16-bit.

| File | Source recording | Author |
| --- | --- | --- |
| `murmur.wav` | "Cacophony and People Talking Stadium 2.mp3" (381367), https://freesound.org/people/FunWithSound/sounds/381367/ | FunWithSound |
| `pop.wav` | "Cork pop" (335357), https://freesound.org/people/Andre_Desartistes/sounds/335357/, with "Glass Tap" (427389), https://freesound.org/people/zembacraftworks/sounds/427389/ | Andre_Desartistes, zembacraftworks |
| `tap.wav` | "Pickaxe3" (760567), https://freesound.org/people/NoisyRedFox/sounds/760567/, with "Stone hit" (431019), https://freesound.org/people/CamoMano/sounds/431019/ | NoisyRedFox, CamoMano |
| `swoosh.wav` | "Swinging staff whoosh (strong) 04.wav" (422513), https://freesound.org/people/Nightflame/sounds/422513/ | Nightflame |

## How they were chosen

Nothing was judged by ear. Candidates were picked from their descriptions and then measured (onset, how long the sound rings, spectral centroid, the share of energy above 2 kHz and 4 kHz). The sounds the demo repeats had to be soft and short, so the dull ones won over the sharp ones.

- `murmur.wav`: the crowd under the stand. The recording is a stadium crowd, 140 s long. Three recordings of crowds were measured for steadiness in one-second loudness; this one had the steadiest stretch, 12 s from 60 s in, where the loudness moves by 1.1 dB. That stretch was band-passed 110 Hz to 3 kHz (4th order, forward and backward) so no voice stands out, then its last 1.5 s was cross-faded into its first 1.5 s so the end runs straight into the start. 11.5 s long, peak -6.0 dBFS. Measured on the file: spectral centroid 758 Hz, 1.1 percent of the energy above 2 kHz and none above 4 kHz. The step from the last sample to the first is 0.23 of the 99th percentile sample step, so the loop point does not click. The demo plays it looped and raises its level as the stand fills.
- `pop.wav`: one row appearing, a soft cork-and-glass pop. The first of the shared recordings used by the other demos in this repository, reused as it was cut there: 0.4 s long, peak -7.0 dBFS, spectral centroid 881 Hz, 0.2 percent of the energy above 2 kHz, onset at 3 ms and peak at 10 ms, the last moment above -20 dB at 128 ms. It is played at a slightly higher pitch for each row.
- `tap.wav`: a ball landing in a hand. A dull knock reused as it was cut for the pickaxe demo: 0.16 s long, peak -6.0 dBFS, spectral centroid 514 Hz, 1.2 percent of the energy above 4 kHz, onset at 3 ms and peak at 23 ms, the last moment above -20 dB at 116 ms. It is played quietly at one of three pitches.
- `swoosh.wav`: the stand being swept away when the scene changes. A staff swung through the air, 0.26 s long, peak -3.0 dBFS, spectral centroid 317 Hz, 0.05 percent of the energy above 4 kHz, onset at 29 ms and peak at 75 ms.
