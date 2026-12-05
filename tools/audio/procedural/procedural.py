"""Shared DSP for the procedural sounds (tools/audio/procedural/<category>/<cue>.py).

A procedural sound is made from noise and oscillators only -- no recording, no sample, no generated take -- by a script
in this folder that writes assets/audio/<category>/<cue>.wav, so the source of every such WAV is the script beside the
others' (tests/test_sfx_catalog.gd: a GodotSfxr resource or score, a recipe of recordings, a music score, or one of these).
Each script seeds its own generator, so a rebuild writes the same file. Needs numpy and scipy.

    python tools/audio/procedural/descend/descend_wind.py     # one cue
"""
from __future__ import annotations

import os
import zlib
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.interpolate import CubicSpline
from scipy.io import wavfile

SR = 44100
ROOT = Path(__file__).resolve().parents[3]
# Where write() puts the WAVs: the game's assets, or (KAK_PROCEDURAL_OUT, tools/dev/descend_sound_check.py) a scratch folder to compare.
OUT = Path(os.environ.get("KAK_PROCEDURAL_OUT", ROOT / "assets" / "audio"))


def rng_for(name: str) -> np.random.Generator:
    return np.random.default_rng(zlib.crc32(name.encode()))


def times(seconds: float) -> np.ndarray:
    return np.arange(int(round(seconds * SR))) / SR


def pink(n: int, rng: np.random.Generator) -> np.ndarray:
    """Pink noise (1/f power), made by shaping white noise's spectrum."""
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1.0 / SR)
    spec[1:] /= np.sqrt(f[1:])
    spec[0] = 0.0
    x = np.fft.irfft(spec, n)
    return x / (np.max(np.abs(x)) + 1e-12)


def brown(n: int, rng: np.random.Generator) -> np.ndarray:
    x = np.cumsum(rng.standard_normal(n))
    x = signal.sosfilt(signal.butter(1, 18.0, "highpass", fs=SR, output="sos"), x)
    return x / (np.max(np.abs(x)) + 1e-12)


def smooth_noise(n: int, rate: float, rng: np.random.Generator) -> np.ndarray:
    """A slow random curve about 0 (-1..1): random points `rate` times a second, joined smoothly (cubic)."""
    k = max(int(n / SR * rate) + 4, 4)
    pts = rng.uniform(-1.0, 1.0, k)
    xs = np.linspace(0.0, n, k)
    return np.clip(CubicSpline(xs, pts)(np.arange(n)), -1.0, 1.0)


def lowpass(x: np.ndarray, f: float, order: int = 2) -> np.ndarray:
    return signal.sosfilt(signal.butter(order, f, "lowpass", fs=SR, output="sos"), x)


def highpass(x: np.ndarray, f: float, order: int = 2) -> np.ndarray:
    return signal.sosfilt(signal.butter(order, f, "highpass", fs=SR, output="sos"), x)


def sweep_band(x: np.ndarray, centre: np.ndarray, octaves: float, blocks: int = 256) -> np.ndarray:
    """A band-pass whose centre follows `centre` (Hz per sample), `octaves` wide; re-designed per block with its state
    carried across, so the sweep is smooth."""
    n = len(x)
    out = np.zeros(n)
    edges = np.linspace(0, n, blocks + 1).astype(int)
    zi = None
    half = 2.0 ** (octaves / 2.0)
    for b in range(blocks):
        s, e = edges[b], edges[b + 1]
        if e <= s:
            continue
        fc = float(np.mean(centre[s:e]))
        lo, hi = max(fc / half, 20.0), min(fc * half, SR * 0.45)
        sos = signal.butter(2, [lo, hi], "bandpass", fs=SR, output="sos")
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        out[s:e], zi = signal.sosfilt(sos, x[s:e], zi=zi)
    return out


def smoothstep(e0: float, e1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def fade(x: np.ndarray, ms_in: float = 5.0, ms_out: float = 30.0) -> np.ndarray:
    a, b = int(SR * ms_in / 1000.0), int(SR * ms_out / 1000.0)
    x = x.copy()
    if a:
        x[:a] *= np.linspace(0.0, 1.0, a)[:, None] if x.ndim == 2 else np.linspace(0.0, 1.0, a)
    if b:
        x[-b:] *= np.linspace(1.0, 0.0, b)[:, None] if x.ndim == 2 else np.linspace(1.0, 0.0, b)
    return x


def write(category: str, cue: str, stereo: np.ndarray, peak_db: float = -1.0) -> Path:
    """Normalises to `peak_db` and writes 16-bit assets/audio/<category>/<cue>.wav (stereo: n x 2)."""
    x = stereo / (np.max(np.abs(stereo)) + 1e-12) * 10.0 ** (peak_db / 20.0)
    out = OUT / category / (cue + ".wav")
    out.parent.mkdir(parents=True, exist_ok=True)
    wavfile.write(out, SR, np.round(x * 32767.0).astype(np.int16))
    print(f"{cue:20s} {len(x) / SR:6.3f} s -> {out}")
    return out
