# Sound credits

Every sound is cut from a sound published on Freesound under Creative Commons 0 (public domain). Each licence page was opened and
read before use, and each says "Creative Commons 0". Credit is not required, and given here anyway. The cuts were taken from the
high-quality MP3 preview that Freesound serves for each recording and converted to mono, 48 kHz.

| File | Source | Author |
| --- | --- | --- |
| `groan.wav` | "Creaking Door" (709418), https://freesound.org/people/eqavox/sounds/709418/ | eqavox |
| `latch.wav` | "Door Handle Click .wav" (330828), https://freesound.org/people/MarcusGraham325/sounds/330828/ | MarcusGraham325 |
| `gulp.wav` | "Gulp - Hard Swallow" (531755), https://freesound.org/people/magnuswaker/sounds/531755/ | magnuswaker |

## How they were chosen and made

- `groan.wav`: The hinge's groan, which loops while the door turns. Most door creaks on Freesound are shrill (spectral centroids of 3
  to 8 kHz, with sharp squeals), which is wrong for a groan that gets louder and higher as the door speeds up. This one has long, low
  creaks. A 4.0 s stretch was cut from 24.0 s into the recording, and its last 0.5 s was cross-faded into its first 0.5 s (equal
  power), so the end runs straight into the start when the door plays it in a loop. The result was high-passed at 60 Hz and low-passed
  at 2000 Hz (4th-order Butterworth, run forward and backward over three repeats of the loop so the seam is filtered too), and
  normalised to a peak of -6.0 dBFS, mono, 48 kHz, 16-bit. Measured on the file: 3.500 s long, spectral centroid 753 Hz, 0.14% of the
  energy above 2 kHz and 0.0001% above 3 kHz. At the highest pitch the demo plays it at (1.28), the centroid is 963 Hz and 0.02% of the
  energy is above 3 kHz, so it stays soft. It is a creak, not a note: it has no single steady pitch, so a rising pitch is heard as the
  whole texture moving up.
- `latch.wav`: The latch lifting when **E** is pressed in the plain version. A short click from a recording of a door handle. Cut from
  0.82 s to 1.04 s, 0.220 s long, high-passed at 80 Hz and low-passed at 2200 Hz (4th-order Butterworth, run forward and backward),
  faded in over 3 ms and out over 60 ms, normalised to a peak of -6.0 dBFS, mono, 48 kHz, 16-bit. Measured on the file: spectral
  centroid 529 Hz and 0.01% of the energy above 3 kHz.
- `gulp.wav`: The plush's swallow when the door opens and it freezes mid-bite. Cut from 0.00 s to 0.56 s, 0.558 s long, with the same
  filters, fades and normalisation as the latch. Measured on the file: spectral centroid 398 Hz and no energy above 3 kHz.
