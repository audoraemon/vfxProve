"""The tarot card fan's flip (WorldMap.flip): a card turned over like paper.

Two close snaps of noise about 30 ms apart (band 2-6 kHz, the second a little softer and brighter) over a soft low puff of air
(low-passed pink noise) that swells and dies under them.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np  # noqa: E402
from procedural import fade, highpass, lowpass, pink, rng_for, smoothstep, times, write  # noqa: E402

LENGTH = 0.3


def snap(t, at, decay):
    s = np.maximum(t - at, 0.0)
    return (t >= at) * smoothstep(0.0, 0.002, s) * np.exp(-s / decay)


def main():
    rng = rng_for("card_flip")
    n = len(times(LENGTH))
    t = times(LENGTH)
    chans = []
    for k in range(2):
        grain = highpass(lowpass(pink(n, rng), 6000.0), 2000.0)
        snaps = grain * (snap(t, 0.004, 0.012) * 1.0 + snap(t, 0.036, 0.016) * 0.7)
        puff = lowpass(pink(n, rng), 420.0) * smoothstep(0.0, 0.05, t) * np.exp(-np.maximum(t - 0.05, 0.0) / 0.07)
        chans.append(snaps * 1.0 + puff * 1.4)
    write("cards", "card_flip", fade(np.stack(chans, axis=1), 2.0, 60.0), -2.0)


if __name__ == "__main__":
    main()
