"""The descend transition's landing (DescendTransition.LAND): a soft low "whump" of air as the fall stops, not a hit.

A low sine falling from 85 to 42 Hz over 0.3 s with a soft attack and a short decay, under a short puff of low-passed
noise (the air pushed down), and a breath of mid air trailing off, wider than the thump.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np  # noqa: E402
from procedural import SR, fade, lowpass, pink, rng_for, smoothstep, sweep_band, times, write  # noqa: E402

LENGTH = 1.3


def main():
    rng = rng_for("descend_land")
    n = int(LENGTH * SR)
    t = times(LENGTH)
    freq = 42.0 + 43.0 * np.exp(-t / 0.12)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    thump = np.sin(phase) * smoothstep(0.0, 0.012, t) * np.exp(-t / 0.26)
    puff_env = smoothstep(0.0, 0.008, t) * np.exp(-t / 0.1)
    shared = pink(n, rng)
    out = []
    for _side in range(2):
        own = pink(n, rng)
        puff = lowpass(0.8 * shared + 0.4 * own, 260.0, 3) * puff_env * 2.2
        breath = sweep_band(0.5 * shared + 0.7 * own, np.full(n, 520.0), 1.5) * smoothstep(0.0, 0.03, t) * np.exp(-t / 0.35) * 0.35
        out.append(thump + puff + breath)
    write("descend", "descend_land", fade(np.stack(out, axis=1), 2.0, 60.0), -1.0)


if __name__ == "__main__":
    main()
