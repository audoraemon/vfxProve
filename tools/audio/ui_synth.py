"""The menus' modern sounds: soft, clean, rounded ticks and pops, made from sine tones, a touch of filtered noise and
short envelopes, so they carry no recording and no licence. They are the source layer of the tools/audio/foley/ui/
recipes (hover, click, focus, back, buzz), which set their loudness.

Usage:
    python tools/audio/ui_synth.py     # writes tools/audio/ui_render/<cue>_tone.wav
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
OUT = Path(__file__).resolve().parent / "ui_render"


def t_of(seconds: float) -> np.ndarray:
    return np.arange(int(SR * seconds)) / SR


def env(t: np.ndarray, attack: float, decay: float) -> np.ndarray:
    """A soft attack (no click) into an exponential decay."""
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    a = 0.5 - 0.5 * np.cos(np.pi * a)
    return a * np.exp(-np.maximum(t - attack, 0.0) / decay)


def tone(seconds: float, f0: float, f1: float, attack: float, decay: float, harm: float = 0.0) -> np.ndarray:
    """A sine gliding from f0 to f1 (exponentially), with an optional soft second harmonic."""
    t = t_of(seconds)
    f = f0 * (f1 / f0) ** (t / seconds)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + harm * np.sin(2 * ph)
    return x * env(t, attack, decay)


def air(seconds: float, lo: float, hi: float, decay: float, seed: int) -> np.ndarray:
    """A whisper of band-passed noise for the tick's edge."""
    rng = np.random.default_rng(seed)
    t = t_of(seconds)
    b, a = signal.butter(2, [lo / (SR / 2), hi / (SR / 2)], "band")
    return signal.lfilter(b, a, rng.standard_normal(t.size)) * env(t, 0.0005, decay)


def pad(x: np.ndarray, seconds: float, at: float = 0.0) -> np.ndarray:
    out = np.zeros(int(SR * seconds))
    i = int(SR * at)
    n = min(x.size, out.size - i)
    out[i:i + n] += x[:n]
    return out


def write(name: str, x: np.ndarray) -> None:
    x = x / max(np.max(np.abs(x)), 1e-9) * 0.89
    OUT.mkdir(exist_ok=True)
    wavfile.write(OUT / f"{name}_tone.wav", SR, (x * 32767).astype(np.int16))
    print(name, round(x.size / SR, 3), "s")


def mix(seconds: float, *parts: tuple) -> np.ndarray:
    """Each part is (signal, gain, start in seconds), summed into `seconds` of sound."""
    out = np.zeros(int(SR * seconds))
    for x, gain, at in parts:
        out += gain * pad(x, seconds, at)
    return out


def thud(f: float) -> np.ndarray:
    """A low rounded thud, softly saturated so it reads on small speakers."""
    x = tone(0.11, f, f * 0.92, 0.002, 0.03, 0.35)
    return np.tanh(1.6 * x) / np.tanh(1.6)


def main() -> None:
    # Hover: the lightest tick, high and very short.
    write("ui_hover", mix(0.06, (tone(0.05, 2600, 2400, 0.0008, 0.010), 1.0, 0.0), (air(0.02, 3000, 9000, 0.004, 1), 0.15, 0.0)))
    # Focus: a touch lower and rounder than the hover.
    write("ui_focus", mix(0.08, (tone(0.07, 1900, 1750, 0.001, 0.016, 0.1), 1.0, 0.0), (air(0.02, 2500, 8000, 0.005, 2), 0.12, 0.0)))
    # Click: a rounded pop, a quick downward glide with a soft low body under it.
    write("ui_click", mix(0.1, (tone(0.09, 1500, 950, 0.0008, 0.022, 0.15), 1.0, 0.0), (tone(0.06, 420, 360, 0.001, 0.014), 0.45, 0.0),
                          (air(0.015, 2000, 7000, 0.003, 3), 0.18, 0.0)))
    # Back: two soft notes stepping down (a fifth), the second softer.
    write("ui_back", mix(0.2, (tone(0.08, 1320, 1240, 0.001, 0.020, 0.1), 1.0, 0.0), (tone(0.1, 880, 830, 0.001, 0.028, 0.1), 0.7, 0.065)))
    # Buzz: a gentle "no" - two low rounded thuds, the second a step lower; soft, never harsh.
    write("ui_buzz", mix(0.24, (thud(260), 1.0, 0.0), (thud(220), 0.85, 0.095)))


if __name__ == "__main__":
    main()
