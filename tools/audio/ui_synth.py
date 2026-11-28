"""The menus' sounds: clean and modern, but holy -- small bell glints, a harp's pluck and a temple bowl, tuned to the
temple music's D minor, made from sine partials, a plucked string and a touch of filtered noise, so they carry no
recording and no licence. They are the source layer of the tools/audio/foley/ui/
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


def bell(seconds: float, f: float, decay: float, bright: float = 1.0) -> np.ndarray:
    """A small bell: inharmonic partials (a hand-bell's), the high ones dying first, with a soft strike."""
    t = t_of(seconds)
    out = np.zeros(t.size)
    for ratio, gain, life in ((1.0, 1.0, 1.0), (2.0, 0.35, 0.6), (2.76, 0.28 * bright, 0.4), (5.4, 0.12 * bright, 0.2)):
        out += gain * np.sin(2 * np.pi * f * ratio * t) * env(t, 0.0015, decay * life)
    return out


def harp(seconds: float, f: float, decay: float, seed: int) -> np.ndarray:
    """A plucked string (Karplus-Strong), soft and round."""
    rng = np.random.default_rng(seed)
    n = int(SR * seconds)
    period = int(round(SR / f))
    buf = signal.lfilter([0.5, 0.5], [1.0], rng.uniform(-1, 1, period))
    out = np.zeros(n)
    loss = np.exp(-1.0 / (decay * f))
    for i in range(n):
        j = i % period
        out[i] = buf[j]
        buf[j] = loss * 0.5 * (buf[j] + buf[(j + 1) % period])
    return out * env(t_of(seconds), 0.001, decay)


def bowl(f: float) -> np.ndarray:
    """A temple bowl struck softly: a low round tone with a slow beat, for "not now"."""
    t = t_of(0.2)
    x = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.004 * t) + 0.25 * np.sin(2 * np.pi * f * 2.71 * t)
    return np.tanh(1.3 * x * env(t, 0.003, 0.05)) / np.tanh(1.3)


D5, E5, F5, A5, D6, A6, D7 = 587.33, 659.25, 698.46, 880.0, 1174.66, 1760.0, 2349.32


def main() -> None:
    # Hover: the faintest glint of a high bell, a breath of air on it.
    write("ui_hover", mix(0.09, (bell(0.09, D7, 0.018, 0.5), 1.0, 0.0), (air(0.03, 5000, 12000, 0.006, 1), 0.08, 0.0)))
    # Focus: a little bell, a fifth lower and a touch longer.
    write("ui_focus", mix(0.12, (bell(0.12, A6, 0.03, 0.6), 1.0, 0.0)))
    # Click: a harp's pluck with a bell an octave over it -- the god's touch, round, never sharp.
    write("ui_click", mix(0.2, (harp(0.2, D6, 0.07, 3), 1.0, 0.0), (bell(0.15, D7, 0.03, 0.5), 0.35, 0.0)))
    # Back: two bells stepping down, A to D, the second softer.
    write("ui_back", mix(0.3, (bell(0.12, A5, 0.035), 1.0, 0.0), (bell(0.22, D5, 0.06), 0.75, 0.08)))
    # Buzz: a temple bowl struck twice, the second a half step lower (F to E): soft, but plainly "no".
    write("ui_buzz", mix(0.32, (bowl(F5 / 2), 1.0, 0.0), (bowl(E5 / 2), 0.85, 0.11)))


if __name__ == "__main__":
    main()
