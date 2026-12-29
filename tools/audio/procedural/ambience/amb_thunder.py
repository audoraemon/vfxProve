"""amb_thunder: thunder far off, for a storm over the town (TownAir, TownSky.STORM), three takes.

A far thunder has no crack: the air has eaten its highs. It is a string of soft low blows, one after another as the sound arrives from along
the bolt, over a roll that swells, wanders and dies away in the distance. Noise and filters only, no recording.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from procedural import SR, brown, fade, highpass, lowpass, rng_for, smooth_noise, write  # noqa: E402

TAKES = [(6.5, 5, 1.0), (8.0, 7, 0.85), (5.0, 3, 0.7)]  # seconds, blows, how near


def take(name: str, seconds: float, blows: int, near: float) -> np.ndarray:
    rng = rng_for(name)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    swell = np.minimum(t / 0.5, 1.0) * np.exp(-t / (seconds * 0.30))
    wander = 0.55 + 0.45 * np.clip(smooth_noise(n, 2.2, rng), -1.0, 1.0)
    mid = brown(n, rng)
    for side in range(2):
        x = 0.8 * mid + 0.5 * brown(n, rng)
        roll = lowpass(highpass(x, 32.0), 150.0) + 0.30 * near * lowpass(highpass(x, 120.0), 420.0) * np.exp(-t / 1.6)
        out[:, side] = roll / (np.std(roll) + 1e-12) * swell * wander * 0.20
    at = 0.12
    for k in range(blows):
        i = int(at * SR)
        m = min(int(1.3 * SR), n - i)
        if m <= SR // 10:
            break
        u = np.arange(m) / SR
        cut = rng.uniform(170.0, 300.0) * near * (0.85 ** k)
        blow = lowpass(highpass(rng.standard_normal(m), 34.0), max(cut, 70.0))
        blow *= np.minimum(u / 0.05, 1.0) * np.exp(-u / rng.uniform(0.18, 0.42)) / (np.std(blow) + 1e-12)
        gain = 0.26 * (0.80 ** k) * rng.uniform(0.7, 1.1)
        a = (rng.uniform(-0.6, 0.6) + 1.0) * np.pi / 4.0
        out[i:i + m, 0] += blow * gain * np.cos(a)
        out[i:i + m, 1] += blow * gain * np.sin(a)
        at += rng.uniform(0.18, 0.75)
    out = np.tanh(out / 0.8) * 0.8
    return np.stack([fade(out[:, s], 8.0, 900.0) for s in range(2)], axis=1)


for i, (seconds, blows, near) in enumerate(TAKES):
    cue = "amb_thunder_%d" % (i + 1)
    write("ambience", cue, take(cue, seconds, blows, near), peak_db=-3.0)
