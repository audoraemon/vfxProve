"""Draws the harvest for FarFarms from the town's own wheat field: the field half cut, with the standing corn's edge and the stubble in
rows, the sheaves set up in stooks, and a haystack. No generated art.

Usage (from the project root):  python tools/dev/make_harvest.py
Writes assets/pixellab/farm/field_cut.png (the wheat field's size and anchor), stook_1..3.png and haystack.png (anchor: middle, 2 px up).
"""
import colorsys
import math
import random

from PIL import Image

SRC = "assets/pixellab/buildings/field_0/intact.png"
OUT = "assets/pixellab/farm/"
ANCHOR = (163, 147)
SIZE = (5.0, 3.45)
CUT = 1.55        # the corn stands behind this line (ground units across the field)
TALL = 10         # how high it stands, px
STALK = [(126, 88, 38), (168, 122, 52), (198, 150, 70), (146, 102, 44)]
EAR = [(226, 184, 98), (206, 160, 78), (238, 204, 124)]
STUBBLE = [(150, 116, 62), (168, 132, 74), (138, 104, 56)]
TICK = [(206, 172, 104), (188, 152, 88)]
EARTH = [(112, 82, 48), (122, 92, 54)]
LINE = (46, 32, 22)


def ground(x, y):
    a, b = (x - ANCHOR[0]) / 32.0, (y - ANCHOR[1]) / 16.0
    return SIZE[0] + (a + b) / 2.0, SIZE[1] + (b - a) / 2.0


def fence_like(p):
    r, g, b, a = p
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return a > 0 and (s < 0.42 or v < 0.3)


def field():
    rnd = random.Random(5)
    im = Image.open(SRC).convert("RGBA")
    src = im.copy().load()
    px = im.load()
    for x in range(im.width):
        # The foot of the standing corn in this column: the lowest pixel still behind the line.
        foot = None
        for y in range(im.height):
            u, v = ground(x, y)
            if 0.18 < u < SIZE[0] - 0.12 and abs(v - CUT) < 0.035:
                foot = y
        for y in range(im.height):
            u, v = ground(x, y)
            if not (0.16 < u < SIZE[0] - 0.06 and v > CUT and v < SIZE[1] - 0.05) or src[x, y][3] == 0:
                continue
            edge = u > SIZE[0] - 0.42 or v > SIZE[1] - 0.42 or u < 0.3
            if edge and fence_like(src[x, y]):
                continue
            row = (v / 0.17) % 1.0
            c = EARTH[(x * 7 + y * 3) % 2] if row > 0.72 else STUBBLE[(x // 2 + y * 5) % 3]
            if row < 0.4 and (x * 5 + int(v / 0.17) * 3) % 4 == 0:
                c = TICK[(x + y) % 2]
            px[x, y] = c + (255,)
        if foot is not None:
            top = TALL + (x * 13 % 5 == 0) - (x * 7 % 4 == 0)
            for k in range(top):
                y = foot - k
                if k >= top - 3:
                    c = EAR[(x * 3 + k) % 3]
                else:
                    c = STALK[(x * 5 + (k // 4)) % 4]
                    if k < 2:
                        c = tuple(int(q * 0.62) for q in c)
                px[x, y] = c + (255,)
            # Its shade on the stubble (the sun stands at the upper left).
            for k in range(1, 4):
                if foot + k < im.height and px[x, foot + k][3]:
                    r, g, b, a = px[x, foot + k]
                    m = 0.62 + 0.1 * k
                    px[x, foot + k] = (int(r * m), int(g * m), int(b * (m + 0.06)), a)
    im.save(OUT + "field_cut.png")


def outline(im):
    src = im.copy().load()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if src[x, y][3]:
                continue
            for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= x + i < im.width and 0 <= y + j < im.height and src[x + i, y + j][3]:
                    px[x, y] = LINE + (255,)
                    break
    return im


def stook(n):
    """Sheaves leaning together: a tied waist, the ears spread over it, the feet spread under it."""
    rnd = random.Random(20 + n)
    w, h = 15, 17
    im = Image.new("RGBA", (w, h))
    px = im.load()
    mid = w // 2
    half = [2, 3, 4, 4, 3, 3, 2, 3, 3, 4, 4, 5, 5, 5]
    for i, r in enumerate(half):
        y = 1 + i
        for x in range(mid - r, mid + r + 1):
            side = (x - mid) / (r + 0.5)
            lean = x + (1 if i > 7 and side > 0 else 0)
            if i < 5:
                c = EAR[(lean * 3 + i * 2 + n) % 3] if side < 0.35 else EAR[1]
            else:
                c = STALK[(lean * 5 + n) % 3 + (1 if side < 0 else 0)] if side < 0.4 else STALK[0]
            if i in (6, 7) and abs(side) < 0.95:
                c = (122, 78, 36) if i == 7 else (176, 122, 58)
            if i == len(half) - 1 and (x + n) % 3 == 0:
                continue
            px[x, y] = c + (255,)
    outline(im).save(OUT + "stook_%d.png" % n)


def haystack():
    w, h = 34, 31
    im = Image.new("RGBA", (w, h))
    px = im.load()
    mid = w // 2
    for y in range(2, h - 2):
        t = (y - 2) / float(h - 5)
        r = int(round(13.5 * math.sin(min(1.0, t * 1.12 + 0.1) * math.pi * 0.5) ** 0.8))
        for x in range(mid - r, mid + r + 1):
            if y > h - 9 + 5.8 * math.sqrt(max(0.0, 1.0 - ((x - mid) / 13.6) ** 2)):
                continue  # (it stands on a round foot)
            s = (x - mid) / (r + 0.01)
            light = 0.62 - 0.42 * s - 0.28 * t
            n = ((x * 7 + (y // 3) * 11) % 5) / 5.0
            v = light + (n - 0.4) * 0.22
            ramp = [(98, 68, 32), (134, 96, 44), (170, 126, 58), (202, 156, 78), (226, 186, 104)]
            c = ramp[max(0, min(4, int(v * 5.0 + 0.6)))]
            px[x, y] = c + (255,)
    # The pole it is built round, and the rope over it.
    for y in range(0, 4):
        px[mid, y] = (112, 78, 44, 255)
    for x in range(mid - 9, mid + 10):
        y = 11 + int(round(2.0 * (1.0 - ((x - mid) / 9.0) ** 2)))
        if px[x, y][3]:
            px[x, y] = (118, 82, 40, 255)
    outline(im).save(OUT + "haystack.png")


field()
for k in (1, 2, 3):
    stook(k)
haystack()
