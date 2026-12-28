"""The cathedral's big faces told apart for the town's sun (2026-12-28).

usage: python tools/dev/small_decor/sunlit_cathedral.py [--from=dir] [--to=dir]     (from the project root; needs numpy, PIL)
It was painted with its long side bright and its front dark, as if the light stood on the right; the town's sun stands up and to
the left. The front (and the tower's left half) is lifted and the long side laid back, each as a whole, so joints, window recesses
and buttresses keep the depth they were painted with; glass, copper and dark outlines stay. Writes the three states; a
set that is done already is left alone. tools/dev/face_maps.py takes the sides from right_faces().
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HOME = Path("assets/pixellab/buildings/cathedral")
FRONT, SIDE = 1.27, 0.92
OUTLINE = 0.20
LUM = np.array([0.299, 0.587, 0.114])


def right_faces(h, w):
    """The tower's right half, the nave's long side and the right face of the front's corner pier; the aisle's own front is a front."""
    y, x = np.mgrid[0:h, 0:w]
    right = np.where(y < 108, x >= 109, x >= 112)
    return right & ~((y >= 160) & (x >= 118) & (x < 134))


def stone(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    top, low = a[..., :3].max(-1), a[..., :3].min(-1)
    copper = (g > r + 0.03) & (b > r + 0.02)
    return (a[..., 3] > 0.5) & ~copper & (r >= b - 0.02) & ((top - low) / np.maximum(top, 1e-3) < 0.45)


def main():
    opt = dict(s[2:].split("=", 1) for s in sys.argv[1:] if "=" in s)
    src, to = Path(opt.get("from", HOME)), Path(opt.get("to", HOME))
    for state in ("intact", "damaged", "ruins"):
        a = np.asarray(Image.open(src / f"{state}.png").convert("RGBA")).astype(float) / 255
        right, on = right_faces(*a.shape[:2]), stone(a)
        lum = a[..., :3] @ LUM
        if state == "intact" and np.median(lum[on & ~right]) > 0.8 * np.median(lum[on & right]):  # (0.65 as it was painted, 0.9 done)
            print("done already")
            return
        if state != "ruins":      # (the ruin has no faces left: its blocks lie every way)
            k = 1 + (np.where(right, float(opt.get("side", SIDE)), float(opt.get("front", FRONT))) - 1) * np.clip((lum - OUTLINE) / 0.10, 0, 1)
            a[..., :3] = np.where(on[..., None], np.clip(a[..., :3] * k[..., None], 0, 0.97), a[..., :3])
        Image.fromarray((a * 255).round().astype(np.uint8), "RGBA").save(to / f"{state}.png")
        print(state, "done")


if __name__ == "__main__":
    main()
