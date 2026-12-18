#!/usr/bin/env python3
"""Turn the Codex ground swatches (terrain/src/g*.png) into the game's terrain files (terrain/<name>.png), pulling down the large-scale tone
contrast so the field reads as calm grass and water, not camouflage. The fine grain is kept: only a wrap-around low-pass of the picture is
scaled toward its own mean (KEEP = how much of that tone survives), then the colours are re-quantised.
Plain Python 3 with numpy and PIL. Originals live in C:/BURIN_NITRO/Godot/art_archive/crusade_2026-12-18/ground_src_original."""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
TERR = os.path.join(HERE, "..", "..", "assets", "pixellab", "warfield", "terrain")
SRC = os.path.join(TERR, "src")

# out name -> (source stem, sigma of the tone blur in px, KEEP fraction of the large-scale tone, colours)
MAP = {
    "meadow": ("g1_meadow", 12, 0.35, 20),
    "meadow_c": ("g1_meadow_c", 12, 0.30, 20),
    "trampled": ("g1_trampled", 12, 0.45, 18),
    "forest": ("g2_forest", 12, 0.55, 18),
    "bank": ("g3_bank", 12, 0.6, 16),
    "water": ("g4_water", 10, 0.30, 18),
    "ford": ("g5_ford", 0, 1.0, 0),
    "road": ("g6_road", 12, 0.5, 18),
    "hill": ("g7_hill", 12, 0.35, 20),
    "hill_b": ("g7_hill_b", 12, 0.30, 20),
    "wheat": ("g8_wheat", 12, 0.6, 18),
    "plow": ("g9_plow", 12, 0.6, 18),
    "stubble": ("g10_stubble", 12, 0.6, 18),
    "burnt": ("g11_burnt", 12, 0.7, 16),
    "camp": ("g12_camp", 12, 0.45, 18),
}


def lowpass(a, sigma):
    h, w = a.shape[:2]
    big = np.tile(a, (3, 3, 1)).astype(np.uint8)
    img = Image.fromarray(big).filter(ImageFilter.GaussianBlur(sigma))
    return np.array(img).astype(float)[h:2 * h, w:2 * w]


def ford(a):
    """The ford: the stepping stones kept (neutral grey, no pink), the broken stone flecks dropped, the water tone drawn to the stream's blue, a little lighter (shallow)."""
    from collections import deque
    h, w = a.shape[:2]
    stone = (a[..., 0] > 110) & (a[..., 0] - a[..., 1] >= 6)
    seen = np.zeros((h, w), bool)
    keep = np.zeros((h, w), bool)
    for y0 in range(h):
        for x0 in range(w):
            if not stone[y0, x0] or seen[y0, x0]:
                continue
            comp, q = [], deque([(y0, x0)])
            seen[y0, x0] = True
            while q:
                y, x = q.popleft()
                comp.append((y, x))
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                    yy, xx = (y + dy) % h, (x + dx) % w
                    if stone[yy, xx] and not seen[yy, xx]:
                        seen[yy, xx] = True
                        q.append((yy, xx))
            if len(comp) >= 90:
                for y, x in comp:
                    keep[y, x] = True
    out = a.copy()
    water = np.array([40.0, 112.0, 164.0])
    base = a - a[~stone].mean(0) + water + np.array([10.0, 10.0, 6.0])
    base[stone & ~keep] = water + np.array([14.0, 12.0, 6.0])
    out = base
    out[keep] = np.array([150.0, 154.0, 156.0]) + (a[keep][:, 0:1] - 164) * 0.5
    return np.clip(out, 0, 255)


def main():
    for out, (stem, sigma, keep, colours) in MAP.items():
        img = Image.open(os.path.join(SRC, stem + ".png")).convert("RGB")
        a = np.array(img).astype(float)
        if out == "ford":
            a = ford(a)
        elif sigma > 0:
            lo = lowpass(a, sigma)
            mean = lo.mean((0, 1))
            a = np.clip(a - (1.0 - keep) * (lo - mean), 0, 255)
        res = Image.fromarray(a.astype(np.uint8))
        if colours:
            res = res.quantize(colours, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        res.convert("RGBA").save(os.path.join(TERR, out + ".png"))
        print(out, res.size, "std", np.array(res).astype(float).std((0, 1)).round(1))


if __name__ == "__main__":
    sys.exit(main())
