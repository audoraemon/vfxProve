"""The descend transition's parting (DescendTransition.PART): the cloud walls drawing aside -- a soft, wide whoosh of air.

Two soft streams of air, one for each wall: pink noise through a wide band-pass that sinks from about 900 to 380 Hz as the walls
gather speed, low-passed so it stays soft, swelling in over 0.35 s (the breath, then the walls moving) and dying away slowly. They start
together in the middle and pan out, one to each side (equal-power), as the walls slide off their own sides; a little slow flutter of
level keeps it alive. No crack, no grain.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np  # noqa: E402
from procedural import SR, fade, lowpass, pink, rng_for, smooth_noise, smoothstep, sweep_band, times, write  # noqa: E402

LENGTH = 1.9


def main():
    rng = rng_for("descend_part")
    n = int(LENGTH * SR)
    t = times(LENGTH)
    swell = smoothstep(0.0, 0.38, t) * np.exp(-np.maximum(t - 0.45, 0.0) / 0.42)
    centre = 900.0 * (380.0 / 900.0) ** smoothstep(0.1, 1.1, t)
    spread = smoothstep(0.1, 0.95, t)  # 0 = both in the middle, 1 = one hard to each side
    left = np.zeros(n)
    right = np.zeros(n)
    for k, side in enumerate((-1.0, 1.0)):
        air = pink(n, rng)
        flutter = 1.0 + 0.18 * smooth_noise(n, 5.0, rng) + 0.1 * smooth_noise(n, 1.5, rng)
        stream = lowpass(sweep_band(air, centre * (1.0 + 0.06 * k), 1.8), 2600.0) * swell * flutter
        pan = side * spread  # -1..1
        angle = (pan + 1.0) * np.pi / 4.0
        left += stream * np.cos(angle)
        right += stream * np.sin(angle)
    write("descend", "descend_part", fade(np.stack([left, right], axis=1), 3.0, 120.0), -2.0)


if __name__ == "__main__":
    main()
