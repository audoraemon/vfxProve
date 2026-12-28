"""amb_rain: the light rain that now and then passes over the town (TownAir), a seamless stereo loop.

Rain is not hiss: it is very many small drops. So it is built of drops: a fine patter of tiny ones all round, nearer ones that tick on
stone, thatch and canvas, now and then one that plinks in a puddle, and under them the soft wash of the rain further off. Everything that
runs past the loop's end is wrapped to its start.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from procedural import SR, highpass, lowpass, pink, rng_for, write  # noqa: E402

LENGTH = 28.0
rng = rng_for("amb_rain")
N = int(LENGTH * SR)


def loop_curve(points: int, lo: float, hi: float) -> np.ndarray:
    """A slow swell that ends where it began."""
    p = rng.uniform(lo, hi, points)
    x = np.linspace(0.0, points, N, endpoint=False)
    i = x.astype(int)
    f = x - i
    f = f * f * (3.0 - 2.0 * f)
    return p[i % points] * (1.0 - f) + p[(i + 1) % points] * f


def looped(x: np.ndarray, over: int) -> np.ndarray:
    """N samples from a longer noise, its tail crossfaded over its head."""
    y = x[:N].copy()
    k = np.linspace(0.0, 1.0, over)
    y[:over] = y[:over] * np.sqrt(k) + x[N:N + over] * np.sqrt(1.0 - k)
    return y


def add(out: np.ndarray, x: np.ndarray, at: int, pan: float, gain: float) -> None:
    idx = (at + np.arange(len(x))) % N
    a = (pan + 1.0) * np.pi / 4.0
    out[idx, 0] += x * gain * np.cos(a)
    out[idx, 1] += x * gain * np.sin(a)


def patter(out: np.ndarray, per_second: float) -> None:
    """Tiny drops: clicks scattered at random, each side its own, rounded by the filters."""
    for side in range(2):
        hits = np.zeros(N + SR)
        k = rng.poisson(per_second * (LENGTH + 1.0))
        size = np.minimum(rng.lognormal(0.0, 0.7, k), 4.0)
        hits[rng.integers(0, N + SR, k)] = rng.choice([-1.0, 1.0], k) * size
        soft = lowpass(highpass(hits, 1100.0), 4200.0) + 0.22 * lowpass(highpass(hits, 3000.0), 6500.0)
        out[:, side] += looped(soft, SR // 2) * loop_curve(9, 0.75, 1.0)


def ticks(out: np.ndarray, per_second: float) -> None:
    """Nearer drops: a short dull knock, its pitch by what it falls on."""
    for at in rng.integers(0, N, rng.poisson(per_second * LENGTH)):
        t = np.arange(int(0.045 * SR)) / SR
        f = rng.choice([620.0, 900.0, 1350.0, 2100.0]) * rng.uniform(0.85, 1.2)
        ring = np.sin(2.0 * np.pi * f * t + rng.uniform(0.0, 6.28)) * np.exp(-t / rng.uniform(0.0025, 0.008))
        tap = lowpass(rng.standard_normal(len(t)), min(f * 2.5, 6000.0)) * np.exp(-t / 0.002)
        x = (0.7 * ring + 0.5 * tap) * np.minimum(t / 0.0006, 1.0)
        add(out, x, int(at), rng.uniform(-0.9, 0.9), 0.24 * min(rng.lognormal(-0.5, 0.6), 1.6))


def plinks(out: np.ndarray, per_second: float) -> None:
    """A drop in a puddle: the small bubble it takes under rings upward."""
    for at in rng.integers(0, N, rng.poisson(per_second * LENGTH)):
        t = np.arange(int(0.10 * SR)) / SR
        f0 = rng.uniform(700.0, 1500.0)
        f = f0 * (1.0 + 0.55 * (1.0 - np.exp(-t / 0.03)))
        x = np.sin(2.0 * np.pi * np.cumsum(f) / SR) * np.exp(-t / rng.uniform(0.012, 0.026)) * np.minimum(t / 0.0015, 1.0)
        add(out, x, int(at), rng.uniform(-0.8, 0.8), 0.12 * min(rng.lognormal(-0.3, 0.5), 1.5))


def wash(out: np.ndarray) -> None:
    """The rain further off: a low soft bed, a little different on each side."""
    n = N + SR
    mid = pink(n, rng)
    for side in range(2):
        x = 0.7 * mid + 0.7 * pink(n, rng)
        out[:, side] += looped(lowpass(highpass(x, 260.0), 2600.0), SR // 2) * loop_curve(6, 0.7, 1.0) * 0.55


mix = np.zeros((N, 2))
patter(mix, 2600.0)
mix *= 0.09 / (np.sqrt(np.mean(mix ** 2)) + 1e-12)
bed = np.zeros((N, 2))
wash(bed)
mix += bed * 0.05 / (np.sqrt(np.mean(bed ** 2)) + 1e-12)
ticks(mix, 34.0)
plinks(mix, 2.6)
mix = np.tanh(mix / 0.5) * 0.5  # the few loudest drops are rounded off, so none jumps out of the bed
write("ambience", "amb_rain", mix, peak_db=-4.0)
