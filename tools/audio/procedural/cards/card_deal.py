"""The tarot card fan's deal (WorldMap): one card landing -- a short, soft swish of paper through air.

Band-passed pink noise whose centre sweeps up from about 1.5 to 4 kHz, a soft attack and a quick decay; each ear gets its own noise
(slightly wide stereo). Played once per card as it lands, staggered, so a handful of them overlap into a shuffle.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np  # noqa: E402
from procedural import fade, lowpass, pink, rng_for, smoothstep, sweep_band, times, write  # noqa: E402

LENGTH = 0.25


def main():
    rng = rng_for("card_deal")
    n = len(times(LENGTH))
    t = times(LENGTH)
    centre = 1500.0 * (4000.0 / 1500.0) ** smoothstep(0.0, 0.2, t)
    env = smoothstep(0.0, 0.05, t) * np.exp(-np.maximum(t - 0.05, 0.0) / 0.055)
    chans = []
    for k in range(2):
        swish = lowpass(sweep_band(pink(n, rng), centre * (1.0 + 0.04 * k), 1.6), 6000.0) * env
        chans.append(swish)
    write("cards", "card_deal", fade(np.stack(chans, axis=1), 4.0, 40.0), -2.0)


if __name__ == "__main__":
    main()
