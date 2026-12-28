"""Paint the river's cliff (assets/town/cliff.png): a strip of cracked rock that repeats along its length, drawn flat; TownFall leans it
along the ground. Rows 0..5 the uneven lip under its grass, down to 47 the face, below that boulders standing in the water.

    python tools/dev/small_decor/make_cliff.py [--out sheet.png]
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
W, FACE, H = 512, 48, 60
ROCK = ["2c2a28", "45413b", "5f594f", "7a7263", "968c78", "b0a58c", "c6bb9f"]
MOSS = ["39452a", "4d5c33", "667741"]
GRASS = ["55702f", "6d8a3a", "87a347"]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def wave(rng, parts):
    """A line that wanders and meets itself at the strip's end."""
    waves = [(n, rng.random() * math.tau, a) for n, a in parts]
    return lambda x: sum(a * math.sin(x / W * math.tau * n + ph) for n, ph, a in waves)


def paint():
    rng = random.Random(4)
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    lip = wave(rng, ((3, 1.2), (7, 1.0), (19, 0.8), (41, 0.6)))
    foot = wave(rng, ((5, 1.0), (11, 0.8), (23, 0.6)))
    # Beds of rock, thicker and thinner along the strip; each bed broken into blocks.
    beds = []
    y = -2.0
    while y < FACE + 4:
        tall = rng.choice((5, 6, 7, 9, 11))
        cuts, x = [], rng.random() * 20.0
        while x < W:
            cuts.append(x)
            x += rng.choice((7, 10, 13, 17, 22, 28))
        beds.append((y, tall, wave(rng, ((2, 1.6), (5, 1.2), (13, 0.7))), cuts, [rng.random() for _ in cuts], [rng.random() for _ in cuts]))
        y += tall
    lean = wave(rng, ((9, 1.4), (17, 1.0)))

    def block(x, y):
        """The bed and block a pixel lies in, and how far it is from the block's top, left, right and bottom."""
        for i in range(len(beds) - 1, -1, -1):
            top = beds[i][0] + beds[i][2](x)
            if y >= top:
                under = beds[i + 1][0] + beds[i + 1][2](x) if i + 1 < len(beds) else 999.0
                xx = (x + lean(y * 9.0) + (y - top) * 0.25) % W
                cuts = beds[i][3]
                j = max((k for k, c in enumerate(cuts) if c <= xx), default=len(cuts) - 1)
                a, b = cuts[j], cuts[(j + 1) % len(cuts)]
                return i, j, y - top, (xx - a) % W, (b - xx) % W, under - y
        return 0, 0, 0.0, 9.0, 9.0, 9.0

    for x in range(W):
        top, bottom = 3 + round(lip(x)), FACE - 1 + round(foot(x) * 0.7)
        for y in range(max(0, top), bottom + 1):
            i, j, dt, dl, dr, db = block(x, y)
            own, out = beds[i][4][j], beds[i][5][j]
            # How far a block stands out decides its light; the deep ones are shade between their neighbours.
            t = 2.6 + 1.6 * own + (0.7 if out > 0.7 else (-0.9 if out < 0.2 else 0.0))
            t += 1.3 if dt < 1.0 else (0.5 if dt < 2.0 else 0.0)
            t += 0.7 if dl < 1.2 else 0.0
            t -= 1.5 if dr < 1.0 else 0.0
            t -= 1.2 if db <= 1.0 else 0.0
            t -= 1.9 * max(0.0, (y - FACE + 13) / 13.0)
            t += (rng.random() - 0.5) * 0.55
            c = rgb(ROCK[max(0, min(6, round(t)))])
            wet = y > bottom - 5
            if dt < 2.2 and out > 0.45 and own < 0.55 and rng.random() < 0.8:
                c = rgb(MOSS[max(0, min(2, round(t - 2.8)))])
            elif wet and rng.random() < 0.55:
                c = tuple(round(v * k) for v, k in zip(c, (0.66, 0.78, 0.70)))
            px[x, y] = c + (255,)
    # Crevices running down through the beds.
    x = 14.0
    while x < W - 10:
        cx, y = x, 4 + rng.randrange(6)
        for _ in range(rng.choice((9, 14, 22, 34))):
            for d, c in ((0, ROCK[0 if y % 5 else 1]), (1, ROCK[2])):
                at = (int(cx) + d) % W
                if y < FACE - 1 and px[at, y][3]:
                    px[at, y] = rgb(c) + (255,)
            y += 1
            cx += rng.choice((-1, -1, 0, 0, 1, 1))
        x += rng.choice((23, 37, 52, 66))
    # The meadow's grass hanging over the lip, in tufts.
    for x in range(W):
        top = max(0, 3 + round(lip(x)))
        drop = 1 + (rng.random() < 0.55) + (rng.random() < 0.28) * rng.choice((1, 2, 3))
        for k in range(-1, drop):
            if 0 <= top + k < H:
                px[x, top + k] = rgb(GRASS[2 if k < 0 else (1 if k < drop - 1 else 0)]) + (255,)
    # Hanging plants and small ferns on the ledges.
    for _ in range(26):
        cx, cy = rng.randrange(W), rng.randrange(10, FACE - 12)
        for _ in range(rng.choice((9, 14, 20))):
            x, y = (cx + round(rng.gauss(0, 2.4))) % W, cy + round(abs(rng.gauss(0, 2.6)))
            if y < FACE - 3:
                px[x, y] = rgb(MOSS[2 if y == cy else rng.choice((0, 1, 1, 2))]) + (255,)
    # Fallen boulders with their feet in the water.
    for _ in range(38):
        cx, r = rng.randrange(W), rng.choice((2.2, 2.8, 3.4, 4.4, 5.4))
        cy = FACE + rng.choice((-2, 0, 2, 4)) - r * 0.2
        own = rng.random()
        for dy in range(-6, 6):
            for dx in range(-7, 8):
                u, v = dx / (r * 1.25), dy / (r * 0.86)
                bulge = 1.0 + 0.14 * math.sin(math.atan2(v, u) * 3.0 + own * 9.0)
                y = round(cy + dy)
                if u * u + v * v > bulge or not 0 <= y < H:
                    continue
                t = 3.4 - 1.5 * u - 2.0 * v + own * 0.8 + (rng.random() - 0.5) * 0.5
                c = rgb(ROCK[max(0, min(6, round(t)))])
                if v > 0.45:
                    c = tuple(round(q * k) for q, k in zip(c, (0.62, 0.74, 0.70)))
                elif v < -0.55 and own > 0.6:
                    c = rgb(MOSS[1 if u > 0 else 2])
                px[(cx + dx) % W, y] = c + (255,)
    return im


def main():
    im = paint()
    if "--out" in sys.argv:
        big = Image.new("RGB", (W * 2, H * 4 + 20), (90, 120, 120))
        for i in range(2):
            part = im.crop((i * W // 2, 0, (i + 1) * W // 2, H)).resize((W * 2, H * 4), 0)
            row = Image.new("RGB", big.size, (90, 120, 120))
            row.paste(part, (0, 10), part)
            big = row if i == 0 else Image.new("RGB", (W * 2, big.height * 2), (90, 120, 120))
            if i == 0:
                first = row
            else:
                big.paste(first, (0, 0))
                big.paste(row, (0, row.height))
        big.save(sys.argv[sys.argv.index("--out") + 1])
        return
    im.save(ROOT / "assets" / "town" / "cliff.png")


if __name__ == "__main__":
    main()
