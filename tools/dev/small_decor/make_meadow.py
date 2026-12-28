"""Paint what lies in the meadow (assets/town/meadow.png, a row of 32 x 24 cells; MeadowDetail paints them into the floor): haycocks and
stooks of corn by the wheat, molehills, and tall wild flowers in clumps.

    python tools/dev/small_decor/make_meadow.py [--out sheet.png]
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets" / "town" / "meadow.png"
W, H = 32, 24
FOOT = 20  # the row a piece stands on; its shadow falls to the right of it
HAY = ["4a3a1e", "6b5428", "8f7238", "ad8d49", "c6a75e", "d9bf7c"]
EARTH = ["2e2118", "46331f", "5f4629", "7a5c38", "95754b"]
GREEN = ["2c4420", "41602b", "5b7d36", "7d9c4a"]
FLOWERS = [("a8382c", "d2564a"), ("4a62a0", "7f97cc"), ("c9c2aa", "f2ecd9"), ("c0942c", "e8c75a"), ("8a5a94", "b98ac0")]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class Cell:
    def __init__(self, seed):
        self.im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        self.px = self.im.load()
        self.rng = random.Random(seed)

    def put(self, x, y, c, a=255):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < W and 0 <= y < H:
            self.px[x, y] = rgb(c) + (a,)

    def shade(self, cx, cy, rx, ry):
        for y in range(H):
            for x in range(W):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1.0 and self.px[x, y][3] == 0:
                    self.put(x, y, "1c2a18", 92)


def haycock(seed, half, tall):
    c = Cell(seed)
    c.shade(15 + half * 0.7, FOOT, half * 1.1, 3.2)
    for x in range(-half - 1, half + 2):
        u = x / half
        top = tall * max(0.0, 1.0 - abs(u) ** 1.9) ** 0.72 + c.rng.random() * 1.2
        foot = 2.6 * math.sqrt(max(0.0, 1.0 - min(1.0, u * u)))
        for y in range(-round(foot), round(top)):
            high = y / tall
            t = 3.0 - 1.7 * u + 1.1 * high + (c.rng.random() - 0.5) * 1.7
            # Wisps hang down it.
            t -= 1.0 if (x * 7 + y * 3 + seed) % 9 == 0 else 0.0
            t = min(t, 1.4) if y < -foot + 1.2 else t
            c.put(15 + x, FOOT - y, HAY[max(0, min(5, round(t)))])
    for _ in range(9):  # loose hay round its foot
        c.put(15 + (c.rng.random() - 0.5) * 2.7 * half, FOOT + 1 + c.rng.random() * 3, HAY[c.rng.choice((2, 3, 4))])
    return c.im


def stook(seed, half, tall):
    """Sheaves of cut corn leaned together: wide at the foot, tied near the top, the ears standing out over the tie."""
    c = Cell(seed)
    c.shade(15 + half * 0.9, FOOT, half * 1.15, 3.0)
    tie = tall * 0.62
    tones = [c.rng.random() for _ in range(W)]
    for y in range(tall + 1):
        wide = half - (half - 3.4) * (y / tie) if y < tie else 3.4 + 1.5 * math.sin(min(1.0, (y - tie) / (tall - tie)) * 2.6)
        for x in range(-math.ceil(wide), math.ceil(wide) + 1):
            if abs(x) > wide:
                continue
            u = x / wide
            stalk = round(u * half)  # a stalk runs from the foot up to the tie
            t = 2.9 - 1.3 * u + (tones[stalk + 15] - 0.5) * 2.2
            t += 1.2 if y > tie + 1 else 0.0
            t -= 1.6 if abs(y - tie) < 0.8 else 0.0
            if y < 4 and tones[stalk + 15] < 0.22 and abs(u) > 0.2:  # the dark between two sheaves' feet
                t = 0.0
            if y > tall - 3 and abs(u) > (0.6 if y == tall else 0.9):  # the ears make a round brush, not two horns
                continue
            if y == tall and tones[stalk + 15] < 0.3:
                continue
            c.put(15 + x, FOOT + (1 if abs(u) < 0.6 else 0) - y, HAY[max(0, min(5, round(t)))])
    return c.im


def molehills(seed, hills):
    c = Cell(seed)
    for hx, hy, r in hills:
        c.shade(hx + r * 0.6, hy + 0.5, r * 1.1, r * 0.55)
        for y in range(-math.ceil(r), math.ceil(r) + 1):
            for x in range(-math.ceil(r) - 1, math.ceil(r) + 2):
                d = math.hypot(x / r, (y if y < 0 else y * 1.8) / (r * 0.72))
                if d > 1.0 + 0.12 * math.sin(x * 2.0 + seed):
                    continue
                t = 2.3 - 0.95 * x / r - 1.2 * y / r + (c.rng.random() - 0.5) * 1.6
                c.put(hx + x, hy + y, EARTH[max(0, min(4, round(t)))])
        for _ in range(4):
            c.put(hx + (c.rng.random() - 0.5) * 3.6 * r, hy + 1 + c.rng.random() * r, EARTH[c.rng.choice((1, 2, 3))])
    return c.im


def flowers(seed, kinds, wide, stems):
    c = Cell(seed)
    for i in range(stems):
        x = 15 + (c.rng.random() + c.rng.random() - 1.0) * wide
        foot = FOOT + (c.rng.random() - 0.5) * 5.0
        tall = 3 + c.rng.random() * 5
        lean = (c.rng.random() - 0.5) * 0.5
        for j in range(round(tall)):
            c.put(x + lean * j, foot - j, GREEN[min(3, (0 if j < 2 else 1) + (c.rng.random() > 0.5))])
        if c.rng.random() < 0.72:
            dark, light = FLOWERS[kinds[i % len(kinds)]]
            tx, ty = x + lean * tall, foot - round(tall)
            c.put(tx, ty, light)
            c.put(tx + 1, ty, dark)
            if c.rng.random() < 0.5:
                c.put(tx, ty - 1, light)
    return c.im


def cells():
    """In MeadowDetail's order: 3 haycocks, 2 stooks, 2 molehills, 10 clumps of flowers, two of each kind."""
    return [haycock(3, 8, 12), haycock(8, 6, 9), haycock(5, 9, 11), stook(4, 7.0, 12), stook(9, 6.0, 11),
        molehills(2, [(12, 17, 3.4), (20, 20, 2.6)]), molehills(6, [(16, 19, 3.0)]),
        flowers(11, (0, 0, 2), 9, 26), flowers(21, (0, 2), 6, 15), flowers(12, (1, 2), 8, 22), flowers(22, (1, 1, 2), 5, 13),
        flowers(13, (2, 3), 10, 28), flowers(23, (2,), 6, 16), flowers(14, (3, 3, 0), 8, 20), flowers(24, (3,), 5, 12),
        flowers(15, (4, 2, 4), 9, 24), flowers(25, (4,), 6, 14)]


def main():
    made = cells()
    sheet = Image.new("RGBA", (W * len(made), H), (0, 0, 0, 0))
    for i, im in enumerate(made):
        sheet.paste(im, (i * W, 0))
    if "--out" in sys.argv:
        big = Image.new("RGB", (W * 6 * 6, H * 18), (118, 150, 58))
        for i, im in enumerate(made):
            k = im.resize((W * 6, H * 6), 0)
            big.paste(k, (i % 6 * W * 6, i // 6 * H * 6), k)
        big.save(sys.argv[sys.argv.index("--out") + 1])
        return
    sheet.save(OUT)
    print("painted %d meadow pieces" % len(made))


if __name__ == "__main__":
    main()
