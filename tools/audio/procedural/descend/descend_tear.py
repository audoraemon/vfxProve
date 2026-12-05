"""The descend transition's rip (DescendTransition.TEAR): the cloud cover torn open -- a dense rush of air, not a crack.

Pink and white noise through a wide band-pass that sweeps down from about 2.8 kHz to 450 Hz as the air pours through (a
pass-by), swelling in over 0.1 s and dying away; a soft rough texture (the cloud's fibres) from a light, fast random
flutter of its level; a low rush of air under it, a little later and longer; the two sides drift apart as it opens.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np  # noqa: E402
from procedural import SR, fade, highpass, lowpass, pink, rng_for, smooth_noise, smoothstep, sweep_band, times, write  # noqa: E402

LENGTH = 1.5


def main():
    rng = rng_for("descend_tear")
    n = int(LENGTH * SR)
    t = times(LENGTH)
    centre = 2800.0 * (450.0 / 2800.0) ** smoothstep(0.03, 0.75, t)
    swell = smoothstep(0.0, 0.11, t) * np.exp(-np.maximum(t - 0.16, 0.0) / 0.3)
    low_env = smoothstep(0.03, 0.2, t) * np.exp(-np.maximum(t - 0.25, 0.0) / 0.45)
    shared = pink(n, rng)
    out = []
    for k in range(2):
        own = pink(n, rng) * 0.6 + rng.uniform(-0.25, 0.25, n)
        width = 0.25 + 0.5 * smoothstep(0.05, 0.5, t)
        air = shared * (1.0 - width) + own * width
        rough = 1.0 + 0.22 * smooth_noise(n, 38.0, rng) + 0.1 * smooth_noise(n, 11.0, rng)
        rush = sweep_band(air, centre * (1.0 + 0.04 * k), 1.8) * swell * rough
        low = highpass(lowpass(air, 380.0), 90.0) * low_env * 0.45
        out.append(rush + low)
    write("descend", "descend_tear", fade(np.stack(out, axis=1), 3.0, 80.0), -1.5)


if __name__ == "__main__":
    main()
