#!/usr/bin/env python3
"""The War Field's ground textures (Crusade War 3, spec 4.1 and 13.2).

The game reads one finished, seamless picture per terrain from assets/pixellab/warfield/terrain/<name>.png: 256 x 128 px, or any larger power
of two, repeating in screen space (WarFieldTerrain, src/game/war/war_field_terrain.gd). A name with no file falls back to the game's own
palette stand-in, and with no file at all the floor paints CW2's palette fills.

  --placeholder   write a placeholder for every terrain, noise-quantised from the town's palettes (seamless 256 x 128), so the shader path runs
                  before the art is in. Existing finished files are left alone unless --force.
  --check         report each file's size, whether it is a power of two, and how well it tiles (the seam against the picture's own grain).
  --dir DIR       the terrain folder (default assets/pixellab/warfield/terrain).

Plain Python 3 with numpy and PIL.
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image

NAMES = ["meadow", "trampled", "forest", "bank", "water", "ford", "road", "hill", "wheat", "plow", "stubble", "burnt", "camp"]

H = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
GRASS = [H(c) for c in ("8aab4c", "7a9d43", "6c8f3c", "5e8036", "507030")]
FOREST = [H(c) for c in ("5c7e34", "4f712f", "43632a", "385524")]
EARTH = [H(c) for c in ("b09468", "a4885e", "987c55", "8a704c")]
DIRT = [H(c) for c in ("c49a62", "b08a56", "94744a")]
SAND = [H(c) for c in ("cdb07e", "c4a674", "b89a68")]
WATER = [H(c) for c in ("3a82b4", "2b70a4", "225f93")]
BANK = H("4a4a38")
WHEAT = [H(c) for c in ("d2b152", "c29a3c", "dec066", "ad8532")]
PLOW = [H(c) for c in ("6e4f35", "5a3f2a", "7c5a3d", "4a3322")]
STUBBLE = [H(c) for c in ("a89a58", "95894c", "b5a866", "857a42")]
BURNT = [H(c) for c in ("2f2a25", "3d352c", "25211d", "4a4036")]


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def light(c, k):
    return tuple(min(255, round(x + (255 - x) * k)) for x in c)


def dark(c, k):
    return tuple(round(x * (1 - k)) for x in c)


PALETTES = {
    "meadow": GRASS,
    "trampled": [mix(EARTH[0], GRASS[4], 0.22), EARTH[1], EARTH[2], EARTH[3]],
    "forest": FOREST,
    "bank": [light(BANK, 0.1), BANK, dark(BANK, 0.12), dark(BANK, 0.22)],
    "water": WATER,
    "ford": [mix(SAND[0], (150, 150, 140), 0.45), mix(SAND[1], (140, 140, 130), 0.45), mix(SAND[2], (130, 130, 120), 0.45), WATER[0]],
    "road": [mix(DIRT[0], EARTH[1], 0.4), mix(DIRT[1], EARTH[1], 0.4), DIRT[2], dark(DIRT[2], 0.1)],
    "hill": [light(GRASS[0], 0.09), light(GRASS[1], 0.08), light(GRASS[2], 0.06), light(GRASS[3], 0.04)],
    "wheat": WHEAT,
    "plow": PLOW,
    "stubble": STUBBLE,
    "burnt": BURNT,
    "camp": [mix(c, GRASS[4], 0.18) for c in EARTH],
}


def periodic_noise(w, h, rng):
    """Seamless value noise in [0, 1): two octaves of a random lattice, bilinearly blended with wrap-around."""
    out = np.zeros((h, w))
    for cells, weight in ((8, 0.7), (24, 0.3)):
        gw, gh = cells, max(cells // 2, 2)
        grid = rng.random((gh, gw))
        ys = np.arange(h) / h * gh
        xs = np.arange(w) / w * gw
        y0 = np.floor(ys).astype(int)
        x0 = np.floor(xs).astype(int)
        fy = ys - y0
        fx = xs - x0
        fy = fy * fy * (3 - 2 * fy)
        fx = fx * fx * (3 - 2 * fx)
        a = grid[np.ix_(y0 % gh, x0 % gw)]
        b = grid[np.ix_(y0 % gh, (x0 + 1) % gw)]
        c = grid[np.ix_((y0 + 1) % gh, x0 % gw)]
        d = grid[np.ix_((y0 + 1) % gh, (x0 + 1) % gw)]
        top = a + (b - a) * fx[None, :]
        bot = c + (d - c) * fx[None, :]
        out += (top + (bot - top) * fy[:, None]) * weight
    return out


def placeholder(name, w=256, h=128):
    rng = np.random.default_rng(1000 + NAMES.index(name))
    v = np.clip(periodic_noise(w, h, rng) * 1.25 - 0.1, 0.0, 0.999)
    pal = np.array(PALETTES[name], dtype=np.uint8)
    idx = (v * len(pal)).astype(int)
    return Image.fromarray(pal[idx], "RGB")


def seam(img):
    """How much worse the wrap-around seams are than the picture's own neighbouring columns/rows (1.0 = as smooth as the interior)."""
    a = np.asarray(img.convert("RGB"), dtype=float)
    inner_x = np.abs(np.diff(a, axis=1)).mean()
    inner_y = np.abs(np.diff(a, axis=0)).mean()
    seam_x = np.abs(a[:, 0] - a[:, -1]).mean()
    seam_y = np.abs(a[0] - a[-1]).mean()
    return seam_x / max(inner_x, 1e-6), seam_y / max(inner_y, 1e-6)


def pot(n):
    return n > 0 and n & (n - 1) == 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--placeholder", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--dir", default="assets/pixellab/warfield/terrain")
    args = ap.parse_args()
    os.makedirs(args.dir, exist_ok=True)
    if args.placeholder:
        for name in NAMES:
            path = os.path.join(args.dir, name + ".png")
            if os.path.exists(path) and not args.force:
                print("keep  ", path)
                continue
            placeholder(name).save(path)
            print("wrote ", path)
    if args.check or not args.placeholder:
        bad = 0
        for name in NAMES:
            path = os.path.join(args.dir, name + ".png")
            if not os.path.exists(path):
                print("%-9s missing (the game paints its palette stand-in)" % name)
                continue
            img = Image.open(path)
            sx, sy = seam(img)
            note = "ok"
            if not (pot(img.width) and pot(img.height)) or img.width < 16 or img.height < 16:
                note = "NOT A POWER OF TWO (the game refuses it)"
                bad += 1
            elif max(sx, sy) > 2.5:
                note = "seam (the picture does not tile)"
            print("%-9s %4dx%-4d seam x%.2f y%.2f  %s" % (name, img.width, img.height, sx, sy, note))
        return 1 if bad else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
