"""The flames of a burning engine: two large ones and two small ones, each a loop of FRAMES pictures. A flame has a rounded foot that dies away in red, so it sits on a beam and is never cut off flat, and a torn tip.

    python tools/dev/engines/flames.py OUT.png      (a contact sheet, eight times as large, on dark wood)
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

FRAMES = 14
KINDS = {"big": (24, 36, 3), "big2": (22, 31, 8), "small": (12, 18, 5), "small2": (11, 15, 12)}
GLOW = (190, 96)
FIRE = np.array([(98, 24, 20), (176, 44, 20), (226, 88, 24), (248, 146, 36), (255, 204, 84), (255, 240, 176)], float)
STEPS = [0.0, 0.13, 0.30, 0.50, 0.74, 1.02]


def noise(gen, wide, period):
    return gen.random((period, wide))


def at(grid, x, y):
    """Smooth noise between the points of `grid`, which repeats upward."""
    h, w = grid.shape; x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int); fx = x - x0; fy = y - y0; fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    g = lambda a, b: grid[b % h, a % w]
    return (g(x0, y0) * (1 - fx) + g(x0 + 1, y0) * fx) * (1 - fy) + (g(x0, y0 + 1) * (1 - fx) + g(x0 + 1, y0 + 1) * fx) * fy


def flame(kind, k):
    """Frame `k`: (picture with colour and alpha, x, y), x and y from the flame's foot."""
    w, h, seed = KINDS[kind]; gen = np.random.default_rng(seed); coarse, fine = noise(gen, 9, 4), noise(gen, 17, 8); t = k / FRAMES; pad = 5
    ys, xs = np.mgrid[0:h, 0:w + 2 * pad]; v = (h - 0.5 - ys) / h; x = xs + 0.5 - pad - w / 2
    x = x - w * 0.17 * v * np.sin(2 * np.pi * (t - v * 0.9) + seed) - w * 0.07 * v * np.sin(2 * np.pi * (2 * t - v * 1.7) + seed * 2.0)
    wide = w / 2 * np.clip(v * 7.0 + 0.32, 0, 1) ** 0.6 * np.clip(1.02 - v, 0, 1) ** 0.62
    body = 1.0 - np.abs(x) / np.maximum(wide, 0.01)
    n = 0.62 * at(coarse, x / w * 4.0 + 20, v * 3.0 - t * 4 + 40) + 0.38 * at(fine, x / w * 9.0 + 40, v * 6.5 - t * 8 + 80)
    heat = body * (1.28 - 0.62 * v) + (n - 0.52) * (0.55 + 1.75 * v) - 0.36 * v - np.clip(v - 0.86, 0, 1) * 5.0; heat -= np.clip(0.09 - v, 0, 1) * 4.5
    lit = heat > STEPS[0]; lab, m = nd.label(lit)
    for i in range(1, m + 1):                                               # (a fleck of one or two pixels only flickers)
        if (lab == i).sum() < 3:
            lit[lab == i] = False
    pic = np.zeros((*lit.shape, 4)); step = np.clip(np.searchsorted(STEPS, heat) - 1, 0, len(FIRE) - 1); pic[lit, :3] = FIRE[step[lit]]; pic[lit, 3] = 255
    yy, xx = np.nonzero(lit); y0, y1, x0, x1 = yy.min(), yy.max() + 1, xx.min(), xx.max() + 1
    return pic[y0:y1, x0:x1], int(x0 - pad - w // 2), int(y0 - h)


def glow():
    """The light of a large fire on the ground round it, in steps like the rest of the art; white, to be coloured and added."""
    w, h = GLOW; ys, xs = np.mgrid[0:h, 0:w]; r = np.hypot((xs + 0.5 - w / 2) / (w / 2), (ys + 0.5 - h / 2) / (h / 2)); a = np.clip(1 - r, 0, 1) ** 1.6
    grain = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[ys % 4, xs % 4] / 16.0 - 0.47
    pic = np.zeros((h, w, 4)); pic[..., :3] = 255; pic[..., 3] = np.clip(np.floor(a * 9 + 0.5 + grain * 0.7) / 9, 0, 1) * 255
    return pic, -w // 2, -h // 2


if __name__ == "__main__":
    img = np.zeros((4 * 42, FRAMES * 36, 3), np.uint8); img[:] = (52, 38, 32)
    for r, kind in enumerate(KINDS):
        for k in range(FRAMES):
            pic, x, y = flame(kind, k); on = pic[..., 3] > 0; a, b = 18 + k * 36 + x, r * 42 + 40 + y; img[b:b + pic.shape[0], a:a + pic.shape[1]][on] = pic[on][:, :3]
    Image.fromarray(img).resize((img.shape[1] * 4, img.shape[0] * 4), Image.NEAREST).save(sys.argv[1])
