"""The town's two loudest colours laid back into its palette (2026-12-29): the cathedral's glass and the fountain's water.

usage: python tools/dev/small_decor/calm_colours.py [--from=dir] [--to=dir]     (from the project root; needs numpy, PIL)
The glass was pure screen blue with lemon panes and the water neon cyan, while everything round them is stone, straw and oak.
Each colour keeps its place and its order from dark to light and takes the matching step of a painted row: leaded glass in slate blue,
wine and old gold, water in the river's grey green. Writes the sets' stills and loops; a set that is done already is left alone.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HOME = Path("assets/pixellab/buildings")
LUM = np.array([0.299, 0.587, 0.114])
GLASS = ["151c2d", "1e2c48", "2a4470", "3b6192", "6590b4"]
GOLD = ["8a5f2c", "b98a3e", "d8b566"]
WINE = ["3a2233", "5c3247", "7d4a58"]
WATER = ["1d3640", "27505c", "356973", "4a838a", "6fa3a5", "a3c8c4", "d6e8e0"]


def row(names):
    return np.array([[int(n[i:i + 2], 16) for i in (0, 2, 4)] for n in names]) / 255.0


def hsv(a):
    top, low = a.max(-1), a.min(-1)
    d = np.maximum(top - low, 1e-6)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    h = np.where(top == r, ((g - b) / d) % 6, np.where(top == g, (b - r) / d + 2, (r - g) / d + 4)) / 6
    return h, np.where(top > 0, (top - low) / np.maximum(top, 1e-6), 0), top


def lay(a, on, names):
    """The pixels `on`, sorted by brightness into as many steps as `names` has, take its colours; one step never holds two far-apart shades."""
    if not on.any():
        return
    lum = a[..., :3] @ LUM
    lo, hi = np.percentile(lum[on], [2, 98])
    ramp = row(names)
    k = np.clip((lum - lo) / max(hi - lo, 1e-3) * (len(names) - 1), 0, len(names) - 1).round().astype(int)
    a[..., :3] = np.where(on[..., None], ramp[k], a[..., :3])


def cathedral(a):
    h, s, v = hsv(a[..., :3])
    seen = a[..., 3] > 0.5
    lay(a, seen & (h > 0.60) & (h < 0.69) & (s > 0.62) & (v > 0.25), GLASS)
    lay(a, seen & (h >= 0.69) & (h < 0.80) & (s > 0.45), WINE)
    lay(a, seen & (h > 0.11) & (h < 0.18) & (s > 0.7) & (v > 0.7), GOLD)


def fountain(a):
    h, s, v = hsv(a[..., :3])
    lay(a, (a[..., 3] > 0.5) & (h > 0.45) & (h < 0.70) & (s > 0.28), WATER)


def main():
    opt = dict(x[2:].split("=", 1) for x in sys.argv[1:] if "=" in x)
    src, to = Path(opt.get("from", HOME)), Path(opt.get("to", HOME))
    for name, paint in (("cathedral", cathedral), ("fountain", fountain)):
        for f in ("intact", "damaged", "ruins", "idle"):
            if not (src / name / f"{f}.png").exists():
                continue
            a = np.asarray(Image.open(src / name / f"{f}.png").convert("RGBA")).astype(float) / 255
            has = {tuple(c) for c in (a[a[..., 3] > 0.5][:, :3] * 255).round().astype(int)}
            if sum(tuple((c * 255).round().astype(int)) in has for c in row(GLASS + WATER)) >= 3:
                print(name, f, "is done")
                continue
            before = a.copy()
            paint(a)
            (to / name).mkdir(parents=True, exist_ok=True)
            Image.fromarray((a * 255).round().astype(np.uint8), "RGBA").save(to / name / f"{f}.png")
            print(name, f, int((np.abs(a - before).max(-1) > 0.01).sum()), "px")


if __name__ == "__main__":
    main()
