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


def main():
    for out, (stem, sigma, keep, colours) in MAP.items():
        img = Image.open(os.path.join(SRC, stem + ".png")).convert("RGB")
        a = np.array(img).astype(float)
        if sigma > 0:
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
