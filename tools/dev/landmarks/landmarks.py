"""The town's landmarks, modelled in stone and drawn in the game's angle (2026-12-28): the Citadel, the wall towers, the gate, the walls.

usage: python tools/dev/landmarks/landmarks.py [--to=dir] [set ...]     (from the project root; needs numpy, scipy, PIL; no set: all)
Writes each set's intact, damaged and ruins stills, its idle strip, its collapse strip where it has one, the keep's banner stills and
window mask, and its face map (assets/pixellab/faces): the light, the shadows and the sides all come from the one model. Sizes, anchors
and footprints are the manifest's; the towers' walkway doors stand where the walls meet them. The fires, flags, banners and the grass are
the old art's own (parts.py).
"""
import os, sys
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mason import *
from parts import *

T = 5 / 32                                    # a parapet's thickness


# --- models: the front corner is (0, 0), the building stands at negative x and y ---

def crown(m, x0, x1, y0, y1, z, a=0.09, merlon=8, gap=6, high=9, sides="LR"):
    """Corbels, a wall walk behind a parapet, merlons all round; the walk lies at z + 2."""
    for lo, hi, left in ((x0, x1, True), (y0, y1, False)):
        for u in range(3, int((hi - lo) * 32) - 2, 6):
            c = lo + u / 32
            for out, z0, z1 in ((a, z - 7, z), (a * 0.5, z - 10, z - 7)):
                m.box(c, c + 3 / 32, y1 - 0.1, y1 + out, z0, z1) if left else m.box(x1 - 0.1, x1 + out, c, c + 3 / 32, z0, z1)
    m.box(x0 - a, x1 + a, y0 - a, y1 + a, z, z + 7)
    m.box(x0 - a + T, x1 + a - T, y0 - a + T, y1 + a - T, z + 2, z + 7, AIR)
    for lo, hi, across in ((x0 - a, x1 + a, False), (y0 - a, y1 + a, True)):
        length = int((hi - lo) * 32); n = max((length + gap) // (merlon + gap), 1); s = (length - (n * (merlon + gap) - gap)) / 2
        for i in range(n):
            p = lo + (s + i * (merlon + gap)) / 32; q = p + merlon / 32
            for near in (True, False):
                e0, e1 = ((x1 if across else y1) + a - T, (x1 if across else y1) + a) if near else ((x0 if across else y0) - a, (x0 if across else y0) - a + T)
                m.box(e0, e1, p, q, z + 7, z + 7 + high) if across else m.box(p, q, e0, e1, z + 7, z + 7 + high)


def band(m, x0, x1, y0, y1, z, high=2, out=0.03):
    m.box(x0 - out, x1 + out, y0 - out, y1 + out, z, z + high, TRIM)


KW, KB = -0.10, -1.90                          # the keep's walls stand in from its footprint
TURRETS = [(KW - 0.12, KW - 0.12), (KB + 0.12, KW - 0.12), (KW - 0.12, KB + 0.12), (KB + 0.12, KB + 0.12)]


def keep():
    m = Model(2.0, 2.0, 150)
    w, b, c, h = KW, KB, (KW + KB) / 2, 0.22
    m.batter(b, w, b, w, 0, 15, 0.10); m.box(b, w, b, w, 0, 97)
    band(m, b, w, b, w, 15); band(m, b, w, b, w, 55, 3, 0.035)
    m.box(c - 0.2, c + 0.2, w, w + 0.06, 0, 80); m.box(w, w + 0.06, c - 0.2, c + 0.2, 0, 80)     # the buttress a banner hangs on
    m.batter(c - 0.2, c + 0.2, w, w + 0.06, 0, 13, 0.05); m.batter(w, w + 0.06, c - 0.2, c + 0.2, 0, 13, 0.05)
    crown(m, b, w, b, w, 97)
    for cx, cy in TURRETS:
        x0, x1, y0, y1 = cx - h, cx + h, cy - h, cy + h
        m.batter(x0, x1, y0, y1, 0, 15, 0.05); m.box(x0, x1, y0, y1, 0, 112)
        band(m, x0, x1, y0, y1, 55, 3, 0.02)
        m.box(x0 - 0.03, x1 + 0.03, y0 - 0.03, y1 + 0.03, 107, 109); m.box(x0 - 0.06, x1 + 0.06, y0 - 0.06, y1 + 0.06, 109, 116)
        m.box(x0 + 0.08, x1 - 0.08, y0 + 0.08, y1 - 0.08, 113, 116, AIR)
        for ax in (x0 - 0.06, x1 + 0.06 - T):
            for ay in (y0 - 0.06, y1 + 0.06 - T):
                m.box(ax, ax + T, ay, ay + T, 116, 120)
    for side in "LR":
        for at in (-1.40, -0.60):
            m.hole(side, at, w, 64, 5, 14, 2, GLASS, True, 1); m.hole(side, at, w, 29, 3, 13, 3, DARK, True, 1)
        for at in (w - 0.12, b + 0.12):
            m.hole(side, at, w + 0.10, 84, 3, 11, 3)
    return m


def citadel_tower():
    m = Model(1.3, 1.3, 110)
    w, b = -0.09, -1.21
    m.batter(b, w, b, w, 0, 14, 0.09); m.box(b, w, b, w, 0, 71)
    band(m, b, w, b, w, 14); band(m, b, w, b, w, 44)
    for x, y in ((w, w), (b, w), (w, b)):
        m.box(x - 0.12, x + 0.05, y - 0.12, y + 0.05, 0, 62)
    crown(m, b, w, b, w, 71)
    for side in "LR":
        for at in (-0.36, -0.94):
            m.hole(side, at, w, 24, 3, 13, 3, DARK, True, 1)
    m.hole("R", -0.65, w, 47, 5, 13, 2, GLASS, True, 1)
    return m


def curtain(long_, gate=False):
    """A stretch of the Citadel's wall, its long side to the left; with the gateway in it."""
    m = Model(long_, 0.6, 70)
    w, b, r, k = -0.06, -long_, -0.06, -0.54
    m.batter(b, r, k, w, 0, 9, 0.06); m.box(b, r, k, w, 0, 34); band(m, b, r, k, w, 9)
    n = 3 if long_ > 2.5 else 2
    for i in range(n + 1):
        x = b + 0.12 + (long_ - 0.30) * i / n
        if not (gate and 0 < i < n):
            m.box(x - 0.10, x + 0.10, w, w + 0.08, 0, 24); m.batter(x - 0.10, x + 0.10, w, w + 0.02, 24, 30, 0.06)
    crown(m, b + 0.07, r, k, w, 34, 0.07, 8, 6, 8)
    if gate:
        c = -1.50
        m.box(c - 0.52, c + 0.52, w, w + 0.10, 0, 36); m.box(c - 0.52, c + 0.52, w - 0.1, w + 0.16, 34, 42)
        for q in range(3):
            x = c - 0.52 + q * (1.04 - 8 / 32) / 2
            m.box(x, x + 8 / 32, w + 0.16 - T, w + 0.16, 42, 50)
        m.hole("L", c, w + 0.10, 0, 13, 24, 4, DARK, True, 2)
    else:
        for i in range(n):
            m.hole("L", b + 0.12 + (long_ - 0.30) * (i + 0.5) / n, w, 14, 3, 10, 3, DARK, False)
    return m


def town_tower(walk="", high=False):
    """`walk`: the side the wall meets, with the door to its walk (a step higher with `high`)."""
    m = Model(1.6, 1.6, 130)
    w, b = -0.09, -1.51
    m.batter(b, w, b, w, 0, 16, 0.09); m.box(b, w, b, w, 0, 101)
    band(m, b, w, b, w, 16); band(m, b, w, b, w, 80)
    for x, y in ((w, w), (b, w), (w, b)):
        m.box(x - 0.15, x + 0.05, y - 0.15, y + 0.05, 0, 92); m.batter(x - 0.15, x + 0.05, y - 0.15, y + 0.05, 0, 14, 0.04)
    crown(m, b, w, b, w, 101)
    if walk:
        m.hole("L" if walk == "s" else "R", -0.81, w, 61 if high else 45, 11, 19, 5, DARK, True, 1)
    if walk != "e":
        m.hole("R", -0.81, w, 56, 5, 14, 2, GLASS, True, 1); m.hole("L", -0.81, w, 24, 3, 12, 3, DARK, False)
    m.hole("R", -0.79, w, 0, 12, 23, 3, WOOD, True, 2)
    for side in "LR":
        for at in (-1.22, -0.40):
            m.hole(side, at, w, 84, 3, 10, 3, DARK, False)
    return m


def corner_tower(walks=""):
    m = Model(2.0, 2.0, 110)
    w, b = -0.10, -1.90
    m.batter(b, w, b, w, 0, 18, 0.10); m.box(b, w, b, w, 0, 74); band(m, b, w, b, w, 18)
    for x, y in ((w, w), (b, w), (w, b)):
        m.box(x - 0.2, x + 0.06, y - 0.2, y + 0.06, 0, 65); m.batter(x - 0.2, x + 0.06, y - 0.2, y + 0.06, 0, 16, 0.04)
    crown(m, b, w, b, w, 74, 0.09, 9, 7)
    for side, tag in (("L", "s"), ("R", "e")):
        if tag in walks:
            m.hole(side, -1.0, w, 41, 11, 20, 5, DARK, True, 2)
        elif side == "L":
            m.box(-1.2, -0.8, w, w + 0.05, 0, 62)
        else:
            m.box(w, w + 0.05, -1.2, -0.8, 0, 62)
        for at in (-1.50, -0.48):
            m.hole(side, at, w, 42, 4, 12, 2, GLASS if at < -1 else DARK, True, 1); m.hole(side, at, w, 24, 3, 9, 3, DARK, False)
    return m


def town_gate():
    m = Model(2.0, 1.1, 80)
    w, r, b, k, c = -0.08, -0.08, -1.92, -1.02, -1.06
    m.batter(b, r, k, w, 0, 10, 0.07); m.box(b, r, k, w, 0, 54)
    band(m, b, r, k, w, 10); band(m, b, r, k, w, 40)
    for x0, x1 in ((c - 0.70, c - 0.36), (c + 0.36, c + 0.70)):
        m.box(x0, x1, w, w + 0.10, 0, 48); m.batter(x0, x1, w, w + 0.10, 0, 10, 0.05)
    m.box(r - 0.16, r + 0.05, w - 0.16, w + 0.05, 0, 48); m.box(r - 0.16, r + 0.05, k, k + 0.2, 0, 48)
    crown(m, b, r, k, w, 54, 0.08)
    m.hole("L", c, w, 0, 20, 32, 4, DARK, True, 2); m.hole("R", -0.55, w, 20, 4, 12, 2, GLASS, True, 1)
    return m


PERIOD = 1.5


def town_wall():
    """The wall's strip: a run that repeats every 1.5 units (48 px), longer than the picture at both ends."""
    m = Model(2.7 + 2 * PERIOD, 0.7, 60, 1.6)
    x0, x1, w, k = -2.7 - 2 * PERIOD - 1, 1.6, -0.07, -0.63
    m.batter(x0, x1, k, w, 0, 9, 0.07); m.box(x0, x1, k, w, 0, 30); band(m, x0, x1, k, w, 9)
    m.box(x0, x1, w - 0.1, w + 0.03, 26, 28, TRIM)
    m.box(x0, x1, k - 0.05, w + 0.05, 28, 35); m.box(x0, x1, k - 0.05 + T, w + 0.05 - T, 30, 35, AIR)
    for i in range(-5, 3):
        s = -2.7 + PERIOD * i                                       # where the run's u is a whole number of periods
        m.box(s + 0.64, s + 0.86, w, w + 0.08, 0, 21); m.batter(s + 0.64, s + 0.86, w, w + 0.02, 21, 26, 0.06)
        m.hole("L", s, w, 13, 3, 10, 3, DARK, False)
        for q in range(3):
            x = s + (q * 16 + 3) / 32
            m.box(x, x + 9 / 32, w + 0.05 - T, w + 0.05, 35, 43); m.box(x, x + 9 / 32, k - 0.05, k - 0.05 + T, 35, 43)
    return m


# --- hurt, fallen, falling ---

def jag(m, lo, hi, cell, seed):
    """A broken height for every column: `cell` px lumps between lo and hi."""
    g = np.random.default_rng(seed).random((m.nx // cell + 2, m.ny // cell + 2))
    return lo + (hi - lo) * g[(np.arange(m.nx) // cell)[:, None], (np.arange(m.ny) // cell)[None, :]]


def clip(m, height):
    z = np.arange(m.nz)[None, None, :]
    m.m[z >= height[..., None]] = AIR


def around(w, d, n, seed, out=0.14):
    """Where blocks lie along the foot, outside the two walls that show."""
    return [(-w * rnd(seed, i, 1), out * rnd(seed, i, 2) + 0.05) if i % 2 else (out * rnd(seed, i, 2) + 0.05, -d * rnd(seed, i, 1)) for i in range(n)]


def hurt(make, w, d, top, seed):
    """The model after heavy blows: merlons gone, lumps out of the parapet and the walls, blocks at the foot."""
    m = make(); r = lambda *k: rnd(seed, *k)
    for i in range(3 + int((w + d) * 1.6)):
        left = r(i, 1) < w / (w + d)
        x, y = (-w * r(i, 2), 0.02) if left else (0.02, -d * r(i, 2))
        m.bite(x, y, top - 2 + 5 * r(i, 3), 5 + 5 * r(i, 4), seed + i)
    for i in range(2 + int(w + d)):
        left = r(i, 5) < w / (w + d)
        x, y = (-w * (0.12 + 0.76 * r(i, 6)), 0.02) if left else (0.02, -d * (0.12 + 0.76 * r(i, 6)))
        m.bite(x, y, top * (0.25 + 0.55 * r(i, 7)), 3.5 + 4 * r(i, 8), seed + 40 + i, 0.8)
    for x, y in ((0.0, 0.0), (-w, 0.0)):
        m.bite(x, y, top + 2, 8, seed + 80 + int(x * 10))
    m.rubble(around(w, d, int(4 * (w + d)), seed + 3), seed + 4, (3, 6))
    return m


def heap(m, w, d, high, seed, out=0.0):
    """Fallen stone filling a w x d floor, highest in the middle."""
    n = int(w * d * 60)
    for i in range(n):
        x, y = -w * rnd(seed, i, 1), -d * rnd(seed, i, 2)
        e = 1 - max(abs(x + w / 2) / (w / 2), abs(y + d / 2) / (d / 2)) ** 2
        a, b = 3 + 5 * rnd(seed, i, 3), 3 + 5 * rnd(seed, i, 4)
        z = high * (0.25 + 0.75 * e) * (0.55 + 0.6 * rnd(seed, i, 5))
        m.box(x - a / 64 - out, x + a / 64 + out, y - b / 64, y + b / 64, 0, z, STONE if rnd(seed, i, 6) < 0.6 else CORE)


def fallen(make, w, d, seed, stump=(9, 24), corner=16, high=20, thick=0.24):
    """What is left: the walls' stumps, a corner or two still standing, and the heap inside."""
    m = make()
    m.box(-w + thick, -thick, -d + thick, -thick, 3, m.nz, AIR)
    h = jag(m, stump[0], stump[1], 6, seed)
    for i, (x, y) in enumerate(((-w, -d), (-w, 0), (0, -d), (0, 0))):
        near = np.maximum(np.abs(m.X - x), np.abs(m.Y - y)) < 0.34
        h[near] += corner * (1.0 - 0.28 * i) * (0.5 + 0.5 * jag(m, 0, 1, 5, seed + i)[near])
    clip(m, h)
    m.m[(m.m == TRIM) & (rnd(seed, 9) < 0)] = STONE
    heap(m, w - 0.1, d - 0.1, high, seed + 7)
    m.rubble(around(w, d, int(9 * (w + d)), seed + 5), seed + 6, (3, 7))
    return m


def falling(make, w, d, top, seed, k, gone):
    """The fall at k (0..1): the crown sinks into walls that burst below it."""
    m = hurt(make, w, d, top, seed)
    drop = int((top - 26) * k ** 1.7)
    cut = max(top - 26 - drop, 10)
    out = gone()
    keep_ = m.m.copy()
    low = cut + jag(m, -4, 5, 9, seed + 11)
    clip(m, low)
    crown_ = np.zeros_like(keep_)
    slab = keep_[..., top - 24:]
    crown_[..., cut:cut + slab.shape[2]] = slab[..., :max(m.nz - cut, 0)]
    lump = np.random.default_rng(seed + 12).random((m.nx // 7 + 2, m.ny // 7 + 2, (m.nz + drop) // 6 + 2))   # it comes apart in blocks as it goes
    lump = lump[(np.arange(m.nx) // 7)[:, None, None], (np.arange(m.ny) // 7)[None, :, None], ((np.arange(m.nz) + drop) // 6)[None, None, :]]
    height = np.clip((np.arange(m.nz) - cut) / 24.0, 0, 1)[None, None, :]
    crown_[lump < k * (0.35 + 0.75 * height)] = AIR
    m.m = np.where(crown_ > 0, crown_, m.m)
    pile = out.m.copy(); pile[..., int(3 + (m.nz - 3) * k):] = AIR
    m.m = np.where((m.m == AIR) & (pile > 0), pile, m.m) if k < 0.92 else out.m
    m.rubble(around(w, d, int(16 * k * (w + d)), seed + 13, 0.2), seed + 14, (3, 6))
    return m


# --- the sets ---

def wounds(size, anchor, w, d, top, seed):
    """Soot and cracks for a hurt set, in picture px."""
    soot, cracks = [], []
    for i in range(2 + int(w)):
        left = i % 2 == 0 or d < 0.8
        u = (0.15 + 0.7 * rnd(seed, i, 21)) * (w if left else d)
        x = anchor[0] - u * 32 if left else anchor[0] + u * 32
        z = top * (0.35 + 0.4 * rnd(seed, i, 22))
        soot.append((x, anchor[1] - u * 16 - z, 8 + 5 * rnd(seed, i, 23), 2.4))
    for i in range(3 + int(w + d)):
        left = i % 2 == 1
        u = (0.1 + 0.8 * rnd(seed, i, 24)) * (w if left else d)
        x = anchor[0] - u * 32 if left else anchor[0] + u * 32
        z = top * (0.45 + 0.45 * rnd(seed, i, 25))
        cracks.append((x, anchor[1] - u * 16 - z, int(10 + 16 * rnd(seed, i, 26)), seed * 100 + i))
    return soot, cracks


ROW = {   # set: model, picture, front corner, footprint, how high its parapet's foot lies, seed, ramp, damp
    "citadel_keep": (keep, (140, 204), (69, 197), (2.0, 2.0), 104, 22, "pale", 13),
    "citadel_tower": (citadel_tower, (96, 148), (50, 131), (1.3, 1.3), 78, 23, "pale", 12),
    "citadel_gate": (lambda: curtain(2.8, True), (124, 116), (98, 107), (2.8, 0.6), 41, 43, "pale", 8),
    "citadel_wall": (lambda: curtain(2.8), (124, 116), (97, 115), (2.8, 0.6), 41, 41, "pale", 8),
    "citadel_wall_side": (lambda: curtain(2.0), (100, 104), (77, 94), (2.0, 0.6), 41, 42, "pale", 8),
    "town_gate": (town_gate, (112, 152), (70, 131), (2.0, 1.1), 61, 44, "town", 9),
    "town_wall": (town_wall, (152, 172), (127.4, 126.2), (2.7, 0.7), 35, 45, "town", 8),
    "town_postern": (town_wall, (152, 172), (127.4, 126.2), (2.7, 0.7), 35, 45, "town", 8)}
ROW["town_tower"] = (town_tower, (120, 180), (60, 172), (1.6, 1.6), 108, 41, "town", 12)
for _hi in (False, True):
    for _d in "se":
        ROW["town_tower_%s%s" % (_d, "_hi" if _hi else "")] = (lambda d=_d, hi=_hi: town_tower(d, hi), (120, 180), (60, 172), (1.6, 1.6), 108, 41, "town", 12)
for _d in ("", "s", "e", "es"):
    ROW["town_tower_corner" + ("_" + "_".join(_d) if _d else "")] = (lambda d=_d: corner_tower(d), (148, 168), (74, 157), (2.0, 2.0), 81, 46, "town", 14)
FRAMES = {"citadel_keep": 12, "citadel_tower": 6, "citadel_gate": 6, "town_gate": 6}
FALLS = 9


def flame(col):
    return lift(frame("citadel_tower", "idle", col % 6, (96, 148)), (41, 0, 60, 15), "fire")


def torch_flame(col):
    """A torch's own small flame, six frames that run on into each other: a drop of three colours that leans and stretches."""
    im, turn = Image.new("RGBA", (11, 14)), col % 6 / 6 * 2 * np.pi
    for wide, tall, sink, colour in ((3.1, 11.0, 0, (255, 106, 26)), (2.2, 7.6, 0, (255, 176, 64)), (1.2, 4.2, 0, (255, 240, 176))):
        tall += 1.2 * np.sin(turn + wide)
        for q in range(int(round(tall))):
            t = q / tall
            half = wide * (1.0 - t) ** 0.75 * (0.72 + 1.1 * t if t < 0.25 else 1.0)
            lean = 5.0 + 1.5 * t * np.sin(turn - 2.4 * t) + 0.5 * t
            for x in range(11):
                if abs(x - lean) <= half:
                    im.putpixel((x, 13 - q - sink), colour + (255,))
    spark = int(col % 6)
    if spark in (2, 3):
        im.putpixel((6 + spark % 2, 2 - spark % 2), (255, 106, 26, 255))
    return im


def dress(name, im, info, state, col=0, cloth=True):
    """Fires, flags, banners and grass on the bare stone. `state`: intact, damaged; col: the idle strip's frame."""
    size, burnt = ROW[name][1], state == "damaged"
    was = frame(name, "idle", col, size) if name in FRAMES or name.startswith("town_tower") else old(name)
    if burnt:
        was = old(name, "damaged")
    hang = lambda box, x, y: put(im, lift(was, box, "banner"), x, y)
    if name == "citadel_keep":
        if cloth:
            put(im, lift(was, (68, 33, 86, 63), "flag"), 68, 41)
        else:
            put(im, Image.new("RGBA", (2, 22), INK), 69, 41)
        for (x, y), (cx, cy) in zip(((69, 28), (21, 52), (117, 52), (69, 76)), (TURRETS[3], TURRETS[1], TURRETS[2], TURRETS[0])):
            sx, sy = round(69 + (cx - cy) * 32), round(197 + (cx + cy) * 16) - 117
            basket(im, sx, sy, None if burnt and x == 117 else lift(frame(name, "idle", col, size), (x - 8, max(y - 13, 0), x + 9, y + 3), "fire"))
        if cloth:
            for x in (34, 90):
                hang((x, 84, x + 17, 121), x, 87)
    elif name == "citadel_tower":
        basket(im, 50, 17, None if burnt else flame(col), 11)
        hang((22, 48, 46, 92), 21, 51)
    elif name == "citadel_gate":
        grate(im, 40, 60, 50, 90)
        hang((42, 32, 62, 64), 41, 34)
        for sx, sy in ((37, 58), (64, 71)):
            torch(im, sx, sy, None if burnt else torch_flame(col + (sx > 40) * 3))
    elif name == "town_gate":
        gap = np.asarray(was.crop((9, 78, 52, 134))).astype(int).copy(); r, g, b = gap[..., 0], gap[..., 1], gap[..., 2]
        top = gap[..., :3].max(-1)
        wood = (r - b > 14) & (r < 150) & (r > 40) & (g < r * 0.80); dark = top < 52
        on = nd.binary_opening(nd.binary_closing(wood | dark, iterations=1), iterations=1) | dark & (np.indices(dark.shape)[1] < 34)
        lab, _n = nd.label(on); most = np.bincount(lab.ravel()); most[0] = 0
        gap[lab != most.argmax()] = 0
        put(im, Image.fromarray(gap.astype(np.uint8), "RGBA"), 9, 78)
        hang((24, 34, 48, 76), 24, 42)
        for sx, sy in ((19, 82), (53, 99)):
            torch(im, sx, sy, None if burnt else torch_flame(col + (sx > 40) * 3))
        tufts(im, (70, 131), 0.5, 1.1, 9)
    elif name.startswith("town_tower_corner"):
        basket(im, 74, 42, None if burnt else flame(col), 10)
        for x, tag in ((33, "s"), (98, "e")):
            if tag not in name.split("corner")[1].split("_"):
                hang((x, 58, x + 19, 100), x, 60)
        tufts(im, (74, 157), 2, 2, 5)
    elif name.startswith("town_tower"):
        basket(im, 60, 34, None if burnt else flame(col), 11)
        if "_s" not in name:
            hang((16, 66, 48, 120), 16, 68)
        tufts(im, (60, 172), 1.6, 1.6, 7)
    planks(im, info)
    return im


def wall_torch(to):
    """The torch the walls carry over their picture (Structure.WALL_TORCH): six frames, the flame's foot at (7, 14)."""
    sheet = Image.new("RGBA", (15 * 6, 24))
    for c in range(6):
        im, fire = Image.new("RGBA", (15, 24)), torch_flame(c)
        for q in range(14, 24):
            im.putpixel((7, q), (52, 35, 28, 255)); im.putpixel((8, q), (30, 21, 20, 255))
        for x0, x1, y in ((4, 11, 14), (5, 10, 15), (6, 9, 16)):
            for x in range(x0, x1):
                im.putpixel((x, y), IRON_ if y < 16 and x0 < x < x1 - 1 else INK)
        box = fire.getbbox()
        put(im, fire.crop(box), 7 - (box[2] - box[0]) // 2, 15 - (box[3] - box[1]))
        sheet.paste(im, (15 * c, 0))
    sheet.save(os.path.join(to or "assets/pixellab", "wall_torch.png"))


def grown(name, im):
    """The old wall's bushes over the new wall's foot (its picture repeats as the wall does)."""
    put(im, green(old(name)), 0, 0)
    a = np.array(im); a[:, :20] = 0
    return Image.fromarray(a, "RGBA")


def build(name, to):
    make, size, anchor, (w, d), top, seed, ramp, damp = ROW[name]
    home, faces = (HOME + name, "assets/pixellab/faces") if to is None else (os.path.join(to, name),) * 2
    os.makedirs(home, exist_ok=True)
    strip = name in ("town_wall", "town_postern")
    lit = name == "citadel_keep"
    band_z = {"citadel_keep": 87, "citadel_tower": 61, "town_gate": 44}.get(name, 91 if name.startswith("town_tower") and "corner" not in name else 64)
    streaks = [] if strip or "wall" in name or name == "citadel_gate" else [(0, 400, band_z, 20, 1), (0, 400, band_z, 20, 2)]
    look = dict(ramp=ramp, seed=seed, damp=damp, streaks=streaks, period=int(PERIOD * 32) if strip else 0, lit=lit)
    save = lambda im, still: im.save(os.path.join(home, still + ".png"))
    raw, faced, info = draw(make(), size, anchor, **look)
    stone = Image.fromarray(raw, "RGBA")
    Image.fromarray(faced, "RGBA").save(os.path.join(faces, (name if to is None else "face") + ".png"))
    if strip:
        save(grown(name, stone), "intact")
    else:
        save(dress(name, stone.copy(), info, "intact"), "intact")
        n = FRAMES.get(name, 6 if name.startswith("town_tower") else 0)
        if n:
            sheet = Image.new("RGBA", (size[0] * n, size[1]))
            for c in range(n):
                sheet.paste(dress(name, stone.copy(), info, "intact", c), (c * size[0], 0))
            save(sheet, "idle")
    if lit:
        pane = info["hit"] & (info["mat"] == GLASS)
        save(Image.fromarray((np.dstack([pane] * 4) * 255).astype(np.uint8), "RGBA"), "glow_mask")
    soot, cracks = wounds(size, anchor, w, d, top, seed)
    if strip:                                                      # the same wounds in every period
        broken = make()
        for i in range(-5, 3):
            s = -2.7 + PERIOD * i
            for q, (u, z, r) in enumerate(((0.35, 40, 8), (0.95, 42, 6), (1.15, 17, 5), (0.45, 24, 4))):
                broken.bite(s + u, 0.02, z, r, seed + q, 0.9)
        soot = [(41 + 48 * i + 22, 83 + 24 * i + 11 - 30, 9, 2.0) for i in range(-1, 4)]
        cracks = [(41 + 48 * i + u, 83 + 24 * i + u // 2 - 26, 18, seed + u) for i in range(-1, 4) for u in (8, 40)]
        wreck_ = broken
    else:
        wreck_ = hurt(make, w, d, top, seed)
    raw, _f, info2 = draw(wreck_, size, anchor, soot=soot, cracks=cracks, **look)
    hurt_ = Image.fromarray(raw, "RGBA")
    save(grown(name, hurt_) if strip else dress(name, hurt_.copy(), info2, "damaged"), "damaged")
    if name == "citadel_keep":                                      # its cloth falls by itself: the stills without it, and it alone
        for still, bare, inf in (("intact", stone, info), ("damaged", hurt_, info2)):
            on, off = dress(name, bare.copy(), inf, still), dress(name, bare.copy(), inf, still, 0, False)
            save(off, still + "_fallen")
            a, b = np.array(on), np.array(off); a[(a == b).all(-1)] = 0
            save(Image.fromarray(a, "RGBA"), "banners_" + still)
    if strip:
        gone = make(); h = jag(gone, 0, 1, 6, seed)
        u = np.floor(((gone.X[:, 0] + 2.7) % PERIOD) * 32 / 6).astype(int)
        cells = np.random.default_rng(seed + 1).random((9, gone.ny // 6 + 2))
        clip(gone, 10 + 15 * cells[u][:, np.arange(gone.ny) // 6])
        for i in range(-5, 3):
            for q in range(9):
                x, y = -2.7 + PERIOD * i + PERIOD * rnd(seed, q, 1), 0.16 * rnd(seed, q, 2) + 0.02
                gone.rubble([(x, y)], seed + q, (3, 7))
    else:
        flat = d < 0.8
        gone = fallen(make, w, d, seed, (6, 14) if flat else (9, 24), 8 if flat else 16, 11 if flat else 20, 0.16 if flat else 0.24)
    raw, _f, _i = draw(gone, size, anchor, **{**look, "streaks": (), "lit": False})
    ruin = Image.fromarray(raw, "RGBA")
    if strip:
        ruin = grown(name, ruin)
    elif name.startswith("town") or name == "citadel_keep" or name == "citadel_tower":
        a = np.asarray(old(name, "ruins")).astype(int); blue = (a[..., 3] > 0) & (a[..., 2] > a[..., 0] + 40) & (a[..., 2] > 90)
        ys, xs = np.nonzero(blue)
        if len(xs):
            put(ruin, lift(old(name, "ruins"), (int(xs.min()) - 2, int(ys.min()) - 2, int(xs.max()) + 3, int(ys.max()) + 3), "banner"), int(xs.min()) - 2, int(ys.min()) - 2)
        if name.startswith("town"):
            tufts(ruin, anchor, w, d, 7)
    save(ruin, "ruins")
    if name.startswith("citadel"):
        sheet = Image.new("RGBA", (size[0] * FALLS, size[1]))
        for c in range(FALLS):
            k = (c + 1) / FALLS
            m = falling(make, w, d, top, seed, k, lambda: fallen(make, w, d, seed, (6, 14) if d < 0.8 else (9, 24), 8 if d < 0.8 else 16, 11 if d < 0.8 else 20, 0.16 if d < 0.8 else 0.24))
            raw, _f, _i = draw(m, size, anchor, soot=soot if k < 0.4 else (), **{**look, "streaks": (), "lit": False})
            sheet.paste(Image.fromarray(raw, "RGBA"), (c * size[0], 0))
        save(sheet, "collapse")
    return name


def main():
    to = next((a[5:] for a in sys.argv[1:] if a.startswith("--to=")), None)
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(ROW)
    wall_torch(to)
    with ProcessPoolExecutor(4) as pool:
        for done in pool.map(build, names, [to] * len(names)):
            print(done, flush=True)


if __name__ == "__main__":
    main()
