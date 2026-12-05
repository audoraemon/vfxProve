"""The descend transition's wind (DescendTransition.WIND): air rushing past a falling camera, building through the dive.

Pink and brown noise through a band-pass whose centre climbs from 260 to 900 Hz as the fall speeds up, wobbling with
gusts (slow random swells of level and pitch); a low body of rushing air under it; a faint airy whistle high up; each
side its own noise and gusts, partly shared, so it is wide but centred. It builds over the first 2.1 s (the dive is
2.2 s) and holds a little past it: the game fades it out over the landing into the town's own ambience.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np  # noqa: E402
from procedural import SR, brown, fade, highpass, lowpass, pink, rng_for, smooth_noise, smoothstep, sweep_band, times, write  # noqa: E402

LENGTH = 3.4
BUILD = 2.1


def side(rng, shared, n, t, build):
    own = pink(n, rng)
    air = 0.7 * shared + 0.5 * own
    gust = 1.0 + 0.35 * smooth_noise(n, 1.6, rng) + 0.15 * smooth_noise(n, 0.5, rng)
    centre = (260.0 + 640.0 * build ** 1.2) * (1.0 + 0.18 * smooth_noise(n, 1.2, rng))
    rush = sweep_band(air, centre, 2.0)
    body = highpass(lowpass(brown(n, rng), 170.0), 45.0) * (0.35 + 0.65 * build)
    whistle = sweep_band(own, centre * 2.4, 0.25) * 0.18 * (0.5 + 0.5 * smooth_noise(n, 0.8, rng)) * build
    hiss = highpass(own, 2000.0) * 0.12 * build
    return (rush * 1.0 + body * 0.32 + whistle + hiss) * gust


def main():
    rng = rng_for("descend_wind")
    n = int(LENGTH * SR)
    t = times(LENGTH)
    build = smoothstep(0.0, BUILD, t)
    shared = pink(n, rng)
    left = side(rng, shared, n, t, build)
    right = side(rng, shared, n, t, build)
    level = (0.12 + 0.88 * build ** 1.4) * (1.0 - 0.25 * smoothstep(BUILD + 0.3, LENGTH, t))
    write("descend", "descend_wind", fade(np.stack([left * level, right * level], axis=1), 20.0, 120.0), -2.0)


if __name__ == "__main__":
    main()
