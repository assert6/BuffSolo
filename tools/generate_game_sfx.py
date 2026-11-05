#!/usr/bin/env python3
"""Generate BuffSolo's original synthetic effects (numpy + Python standard library).

No recordings, samples, soundfonts, or third-party audio are used. Each effect has
its own fixed random seed, so changing another effect cannot change its waveform.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import wave

import numpy as np


SAMPLE_RATE = 44_100
SEED = 20261105


def timeline(seconds: float) -> np.ndarray:
    return np.arange(round(seconds * SAMPLE_RATE), dtype=np.float64) / SAMPLE_RATE


def envelope(t: np.ndarray, attack: float, decay: float) -> np.ndarray:
    return (1.0 - np.exp(-t / attack)) * np.exp(-t / decay)


def chirp(t: np.ndarray, start: float, end: float, falloff: float) -> np.ndarray:
    phase = end * t + (start - end) * falloff * (1.0 - np.exp(-t / falloff))
    return np.sin(2.0 * np.pi * phase)


def band_noise(rng: np.random.Generator, t: np.ndarray, center: float, width: float) -> np.ndarray:
    noise = rng.standard_normal(len(t))
    frequencies = np.fft.rfftfreq(len(t), 1.0 / SAMPLE_RATE)
    response = np.exp(-0.5 * ((frequencies - center) / width) ** 2)
    response *= np.minimum(frequencies / 100.0, 1.0)
    output = np.fft.irfft(np.fft.rfft(noise) * response, n=len(t))
    return output / max(float(np.sqrt(np.mean(output * output))), 1e-12)


def bell(t: np.ndarray, frequency: float, decay: float = 0.2) -> np.ndarray:
    # Slightly inharmonic overtones give short chimes a softer struck-metal body.
    return (
        np.sin(2.0 * np.pi * frequency * t) * envelope(t, 0.0025, decay)
        + 0.24 * np.sin(2.0 * np.pi * frequency * 2.006 * t) * envelope(t, 0.002, decay * 0.4)
        + 0.07 * np.sin(2.0 * np.pi * frequency * 3.99 * t) * envelope(t, 0.001, decay * 0.2)
    )


def soft_horn(t: np.ndarray, frequency: float, decay: float) -> np.ndarray:
    tone = sum(
        amplitude * np.sin(2.0 * np.pi * frequency * harmonic * t)
        for harmonic, amplitude in [(1, 1.0), (2, 0.28), (3, 0.12), (4, 0.035)]
    )
    return tone * envelope(t, 0.016, decay)


def add_note(output: np.ndarray, at: float, frequency: float, duration: float,
             gain: float = 1.0, instrument: str = "bell") -> None:
    start = round(at * SAMPLE_RATE)
    count = min(round(duration * SAMPLE_RATE), len(output) - start)
    if count <= 0:
        return
    t = np.arange(count) / SAMPLE_RATE
    note = soft_horn(t, frequency, duration * 0.4) if instrument == "horn" else bell(t, frequency, duration * 0.3)
    # Tail ramps avoid a discontinuity when short notes stop before file end.
    ramp = min(round(0.015 * SAMPLE_RATE), count)
    note[-ramp:] *= np.linspace(1.0, 0.0, ramp)
    output[start:start + count] += note * gain


def build_effect(name: str, seconds: float, rng: np.random.Generator) -> np.ndarray:
    t = timeline(seconds)
    output = np.zeros_like(t)
    if name == "ui_click":
        output = 0.65 * chirp(t, 850, 540, 0.008) * envelope(t, 0.001, 0.025)
        output += 0.15 * bell(t, 1180, 0.025)
        output += 0.035 * band_noise(rng, t, 1500, 850) * envelope(t, 0.0006, 0.007)
    elif name == "swing":
        body = band_noise(rng, t, 1750, 1100)
        air = band_noise(rng, t, 4000, 1350)
        output = body * np.sin(np.pi * np.minimum(t / seconds, 1.0)) ** 2
        output += 0.18 * air * np.exp(-((t - 0.08) / 0.035) ** 2)
    elif name == "swing_alt":
        # A shorter, lower air rush with an early whip transient, rather than
        # a pitch-shifted copy. It also fits a staff flick or arrow release.
        output = band_noise(rng, t, 1050, 700) * envelope(t, 0.012, 0.065)
        output += 0.28 * band_noise(rng, t, 2800, 950) * np.exp(-((t - 0.045) / 0.023) ** 2)
        output += 0.22 * chirp(t, 420, 160, 0.03) * envelope(t, 0.003, 0.052)
    elif name == "hit":
        output = 1.1 * chirp(t, 225, 85, 0.019) * envelope(t, 0.0008, 0.041)
        output += 0.32 * band_noise(rng, t, 1150, 950) * envelope(t, 0.0005, 0.018)
        output += 0.12 * bell(t, 520, 0.022)
    elif name == "cast_magic":
        add_note(output, 0.0, 783.99, 0.35, 0.7)
        add_note(output, 0.075, 1174.66, 0.4, 0.5)
        output += 0.12 * chirp(t, 350, 1400, 0.1) * envelope(t, 0.03, 0.11)
        output += 0.06 * band_noise(rng, t, 2800, 900) * np.exp(-((t - 0.1) / 0.055) ** 2)
    elif name == "dash":
        output = band_noise(rng, t, 980, 820) * envelope(t, 0.012, 0.055)
        output += 0.28 * band_noise(rng, t, 3000, 1050) * np.exp(-((t - 0.085) / 0.04) ** 2)
        output += 0.16 * chirp(t, 240, 95, 0.055) * envelope(t, 0.006, 0.055)
    elif name == "heal":
        for at, frequency, gain in [(0.0, 659.25, 0.65), (0.09, 830.61, 0.55), (0.18, 987.77, 0.45)]:
            add_note(output, at, frequency, seconds - at, gain)
    elif name == "level_up":
        for index, frequency in enumerate([523.25, 659.25, 783.99, 1046.5]):
            add_note(output, index * 0.105, frequency, seconds - index * 0.105, 0.75)
        add_note(output, 0.315, 523.25, 0.56, 0.22, "horn")
    elif name == "boss_spawn":
        output = 0.6 * chirp(t, 130, 65, 0.09) * envelope(t, 0.004, 0.25)
        output += 0.15 * band_noise(rng, t, 450, 310) * envelope(t, 0.035, 0.14)
        for frequency, gain in [(82.41, 0.6), (123.47, 0.3), (164.81, 0.2)]:
            add_note(output, 0.1, frequency, 0.96, gain, "horn")
    elif name == "victory":
        for at, frequency in [(0.0, 523.25), (0.16, 659.25), (0.32, 783.99), (0.56, 1046.5)]:
            add_note(output, at, frequency, 0.32 if at < 0.5 else 0.95, 0.72, "horn")
        for frequency in [261.63, 329.63, 392.0]:
            add_note(output, 0.56, frequency, 0.97, 0.28, "horn")
        add_note(output, 0.56, 1046.5, 0.9, 0.24)
    elif name == "defeat":
        for at, frequency in [(0.0, 440.0), (0.23, 392.0), (0.47, 329.63)]:
            add_note(output, at, frequency, 0.4 if at < 0.4 else 0.85, 0.5, "horn")
        for frequency in [220.0, 261.63]:
            add_note(output, 0.47, frequency, 0.85, 0.22, "horn")
    elif name == "bow":
        output = 0.65 * chirp(t, 400, 225, 0.018) * envelope(t, 0.001, 0.04)
        output += 0.2 * np.sin(2 * np.pi * 670 * t) * envelope(t, 0.001, 0.023)
        output += 0.2 * band_noise(rng, t, 2600, 1500) * envelope(t, 0.003, 0.035)
    else:
        raise ValueError(f"Unknown effect: {name}")
    return output


EFFECTS = [
    ("ui_click", 0.14, 0.36, "Soft wooden click with a small high chime"),
    ("swing", 0.24, 0.50, "Short airy weapon sweep"),
    ("hit", 0.20, 0.74, "Rounded impact with a muted woody transient"),
    ("cast_magic", 0.50, 0.57, "Rising magical two-note chime"),
    ("dash", 0.28, 0.53, "Low, fast air rush"),
    ("heal", 0.60, 0.48, "Gentle ascending major triad"),
    ("level_up", 0.92, 0.61, "Four-note ascending reward chime"),
    ("boss_spawn", 1.10, 0.70, "Deep warning horn and rounded low impact"),
    ("victory", 1.55, 0.65, "Short major fanfare"),
    ("defeat", 1.35, 0.54, "Soft descending minor resolution"),
    ("bow", 0.22, 0.55, "Plucked bowstring and arrow air transient"),
    # Append new entries so existing effects retain their seed and waveform.
    ("swing_alt", 0.22, 0.50, "Short low weapon air rush with an early whip transient"),
]


def main() -> None:
    default_output = Path(__file__).resolve().parents[1] / "godot/assets/audio/sfx"
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=default_output)
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    manifest = []
    for index, (name, seconds, peak, description) in enumerate(EFFECTS):
        output = build_effect(name, seconds, np.random.default_rng(SEED + index))
        output -= np.mean(output)
        # All files start/end at zero, including noise effects and stingers.
        fade_in = min(round(0.0015 * SAMPLE_RATE), len(output))
        fade_out = min(round(0.02 * SAMPLE_RATE), len(output))
        output[:fade_in] *= np.linspace(0.0, 1.0, fade_in)
        output[-fade_out:] *= np.linspace(1.0, 0.0, fade_out)
        output *= peak / max(float(np.max(np.abs(output))), 1e-12)
        pcm = np.rint(output * 32767.0).astype("<i2")
        path = args.output_dir / f"{name}.wav"
        with wave.open(str(path), "wb") as wav:
            wav.setnchannels(1)
            wav.setsampwidth(2)
            wav.setframerate(SAMPLE_RATE)
            wav.writeframes(pcm.tobytes())
        measured = pcm.astype(np.float64) / 32768.0
        assert np.isfinite(measured).all()
        assert np.max(np.abs(measured)) <= 0.8
        assert pcm[0] == 0 and pcm[-1] == 0
        row = {
            "file": path.name,
            "duration_seconds": round(len(pcm) / SAMPLE_RATE, 4),
            "peak": round(float(np.max(np.abs(measured))), 4),
            "rms_dbfs": round(20.0 * np.log10(max(float(np.sqrt(np.mean(measured * measured))), 1e-12)), 1),
            "bytes": path.stat().st_size,
            "description": description,
        }
        manifest.append(row)
        print(f"{path.name:18} {row['duration_seconds']:>5.2f}s peak={row['peak']:.4f} RMS={row['rms_dbfs']:>5.1f} dBFS")
    (args.output_dir / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
