# BuffSolo original sound effects

These effects were created for this project by additive synthesis and filtered
noise. They contain **no third-party recordings, samples, soundfonts, or music**.
There is no external audio author or source pack to credit. The complete synthesis
source lives at `tools/generate_game_sfx.py`.

Regenerate from the repository root with Python 3 and NumPy:

```sh
python3 tools/generate_game_sfx.py
```

Each effect uses a separate deterministic random seed. Files are mono, 44,100 Hz,
16-bit little-endian PCM WAV, with no loop. Every file begins and ends at zero;
the generator applies short fade ramps and checks that the peak is below 0.8.
`manifest.json` records measured durations, peaks, RMS levels, and sizes.

| File | Duration | Peak | Intended use |
| --- | ---: | ---: | --- |
| `ui_click.wav` | 0.14 s | 0.36 | Quiet woody click and chime for interface actions |
| `swing.wav` | 0.24 s | 0.50 | Airy melee weapon sweep |
| `swing_alt.wav` | 0.22 s | 0.50 | Shorter, lower air rush for alternating basic attacks |
| `hit.wav` | 0.20 s | 0.74 | Rounded contact impact |
| `cast_magic.wav` | 0.50 s | 0.57 | Magical release chime |
| `dash.wav` | 0.28 s | 0.53 | Quick movement or blink air rush |
| `heal.wav` | 0.60 s | 0.48 | Gentle recovery confirmation |
| `level_up.wav` | 0.92 s | 0.61 | Ascending upgrade reward |
| `boss_spawn.wav` | 1.10 s | 0.70 | Low warning horn and impact |
| `victory.wav` | 1.55 s | 0.65 | Bright major-key result fanfare |
| `defeat.wav` | 1.35 s | 0.54 | Soft descending result phrase |
| `bow.wav` | 0.22 s | 0.55 | Plucked bowstring and arrow release |

The quieter UI and recovery sounds are intentional. Runtime playback should
limit simultaneous voices and repeated enemy hit/recovery events; normalizing
every event to the same loudness would make crowded battles unnecessarily loud.
