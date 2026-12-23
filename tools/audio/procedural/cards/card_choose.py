"""The tarot card fan's pick (WorldMap.pick_card): a low, warm chime as the chosen card rises.

Two sines a fifth apart (196 and 294 Hz), each with a few soft inharmonic partials that die faster, under a slow bell decay; a faint
swell of low-passed air breathes under the tail. Left and right are slightly detuned for width.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np  # noqa: E402
from procedural import fade, lowpass, pink, rng_for, smoothstep, times, write  # noqa: E402

LENGTH = 1.6


def main():
    rng = rng_for("card_choose")
    n = len(times(LENGTH))
    t = times(LENGTH)
    attack = smoothstep(0.0, 0.012, t)
    partials = ((1.0, 1.0, 1.1), (2.76, 0.18, 0.5), (5.4, 0.07, 0.25))  # (ratio, level, decay seconds scale)
    chans = []
    for k in range(2):
        det = 1.0 + (0.0012 if k else -0.0012)
        voice = np.zeros(n)
        for f0, level, start in ((196.0, 1.0, 0.0), (294.0, 0.8, 0.07)):
            ts = np.maximum(t - start, 0.0)
            for ratio, amp, dec in partials:
                phase = rng.uniform(0.0, 2.0 * np.pi)
                voice += level * amp * np.sin(2.0 * np.pi * f0 * ratio * det * t + phase) * np.exp(-ts / (0.5 * dec + 0.0)) * (t >= start)
        air = lowpass(pink(n, rng), 900.0) * smoothstep(0.1, 0.7, t) * np.exp(-np.maximum(t - 0.7, 0.0) / 0.5) * 0.35
        chans.append((voice + air) * attack)
    write("cards", "card_choose", fade(np.stack(chans, axis=1), 3.0, 150.0), -2.0)


if __name__ == "__main__":
    main()
