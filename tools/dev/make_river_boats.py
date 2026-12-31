"""Draws the river's boats (RiverLife) from small solid models, in the game's own isometric view: one pixel a point, light from the upper
left, five tones a material, a dark outline. No generated art.

Usage (from the project root):  python tools/dev/make_river_boats.py [--out DIR]
Writes <kind>_<down|up>.png (bow to the lower right, or to the upper left; its anchor, the hull's middle at the waterline, and its lowest pixel in each column are in boats.json)
and <kind>_<way>_front.png, the near side of the hull, to lay over the crew.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

OUT = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else "assets/pixellab/river/"
LINE = (31, 23, 22)
RAMPS = {
    "oak": [(58, 34, 20), (88, 52, 28), (118, 72, 38), (150, 96, 52), (186, 128, 74)],
    "tar": [(36, 27, 25), (52, 38, 32), (70, 51, 41), (92, 68, 52), (120, 92, 70)],
    "blue": [(28, 44, 66), (38, 62, 92), (50, 84, 120), (72, 112, 148), (108, 148, 178)],
    "red": [(72, 26, 24), (104, 36, 30), (138, 50, 38), (168, 70, 50), (196, 100, 72)],
    "floor": [(38, 24, 16), (54, 34, 21), (72, 46, 28), (92, 60, 36), (112, 76, 46)],
    "rail": [(92, 56, 30), (122, 78, 42), (156, 104, 58), (188, 134, 80), (214, 166, 108)],
    "hay": [(98, 68, 32), (134, 96, 44), (170, 126, 58), (202, 156, 78), (226, 186, 104)],
    "sack": [(92, 76, 56), (122, 102, 76), (152, 130, 98), (182, 160, 124), (208, 188, 152)],
    "cask": [(62, 38, 24), (90, 56, 32), (120, 78, 44), (150, 102, 60), (178, 130, 82)],
    "hoop": [(44, 46, 52), (62, 66, 72), (84, 88, 96), (108, 112, 120), (136, 140, 146)],
    "net": [(52, 58, 48), (70, 78, 62), (92, 100, 80), (116, 124, 100), (144, 150, 124)],
    "cork": [(120, 66, 34), (150, 86, 44), (182, 110, 58), (206, 136, 78), (224, 164, 106)],
    "fish": [(84, 100, 112), (112, 130, 142), (142, 160, 170), (176, 192, 200), (210, 222, 226)],
    "sail": [(150, 138, 118), (178, 166, 144), (204, 194, 172), (226, 218, 198), (242, 236, 220)],
    "rope": [(84, 66, 44), (108, 86, 58), (134, 110, 76), (160, 134, 96), (184, 160, 120)],
}
# Old wood is greyer than new: the same weathered tone as the boats that lie moored (make_painted_buildings.py).
for _wood in ("oak", "tar", "floor", "rail", "cask"):
    RAMPS[_wood] = [tuple(int(round(sum(c) / 3.0 * 0.20 + v * 0.80)) for v in c) for c in RAMPS[_wood]]
SUN = np.array([-0.30, 0.50, 0.81])
SUN = SUN / np.linalg.norm(SUN)
W, H, OX, OY = 220, 200, 110, 140


class Model:
    """Points of surfaces, the nearest to the eye winning each pixel. x: along the hull to the bow, y: across, z: px up."""

    def __init__(self, up):
        self.flip = -1.0 if up else 1.0
        self.depth = np.full((H, W), -1e9)
        self.rgb = np.zeros((H, W, 3), np.uint8)
        self.part = np.zeros((H, W), np.int32)
        self.near = np.zeros((H, W), bool)
        self.now_near = False

    def add(self, p, n, mat, part, dark=0.0):
        """p, n: (k,3) points and normals (x, y in ground units, z in px / 32 for the normal's sake)."""
        p = p.reshape(-1, 3).astype(float).copy()
        n = np.broadcast_to(np.asarray(n, float), p.shape).reshape(-1, 3).copy()
        p[:, :2] *= self.flip
        n[:, :2] *= self.flip
        sx = np.floor((p[:, 0] - p[:, 1]) * 32.0 + OX).astype(int)
        sy = np.floor((p[:, 0] + p[:, 1]) * 16.0 - p[:, 2] + OY).astype(int)
        d = (p[:, 0] + p[:, 1]) * 16.0 + p[:, 2]
        ln = np.linalg.norm(n, axis=1)
        lit = (n @ SUN) / np.maximum(ln, 1e-6)
        dark = np.broadcast_to(np.asarray(dark, float), lit.shape) if np.ndim(dark) else np.full(lit.shape, dark)
        tone = np.clip(np.round(1.55 + 2.35 * np.clip(lit, -0.4, 1.0) - dark), 0, 4).astype(int)
        ramp = np.array(RAMPS[mat], np.uint8)
        ok = (sx >= 0) & (sx < W) & (sy >= 0) & (sy < H)
        o = np.argsort(d[ok], kind="stable")
        sx, sy, d, tone = sx[ok][o], sy[ok][o], d[ok][o], tone[ok][o]
        # The last written of the same pixel is the nearest.
        best = {}
        idx = sy * W + sx
        uniq, last = np.unique(idx[::-1], return_index=True)
        last = len(idx) - 1 - last
        near = d[last] > self.depth.reshape(-1)[uniq]
        u = uniq[near]
        l = last[near]
        self.depth.reshape(-1)[u] = d[l]
        self.rgb.reshape(-1, 3)[u] = ramp[tone[l]]
        self.part.reshape(-1)[u] = part
        self.near.reshape(-1)[u] = self.now_near

    # -- shapes --
    def box(self, x0, x1, y0, y1, z0, z1, mat, part, dark=None):
        a = np.arange(x0, x1, 1 / 80.0)
        b = np.arange(y0, y1, 1 / 80.0)
        c = np.arange(z0, z1, 0.4)
        g = np.stack(np.meshgrid(a, b, [z1], indexing="ij"), -1)
        self.add(g, (0, 0, 1), mat, part, 0.0 if dark is None else dark)
        for y, s in ((y1, 1), (y0, -1)):
            g = np.stack(np.meshgrid(a, [y], c, indexing="ij"), -1)
            self.add(g, (0, s, 0), mat, part, 0.0 if dark is None else dark)
        for x, s in ((x1, 1), (x0, -1)):
            g = np.stack(np.meshgrid([x], b, c, indexing="ij"), -1)
            self.add(g, (s, 0, 0), mat, part, 0.0 if dark is None else dark)

    def cask(self, x, y, z, r, h, part):
        t = np.linspace(0, 2 * math.pi, 140)
        for zz in np.arange(0, h, 0.4):
            f = zz / h
            rr = r * (0.84 + 0.16 * math.sin(math.pi * f))
            hoop = abs(f - 0.22) < 0.07 or abs(f - 0.78) < 0.07
            p = np.stack([x + rr * np.cos(t), y + rr * np.sin(t), np.full_like(t, z + zz)], -1)
            stave = (np.floor(t * 5) % 2) * 0.35
            self.add(p, np.stack([np.cos(t), np.sin(t), np.zeros_like(t)], -1), "hoop" if hoop else "cask", part, 0.0 if hoop else stave)
        for rr in np.linspace(0, r * 0.84, 12):
            p = np.stack([x + rr * np.cos(t), y + rr * np.sin(t), np.full_like(t, z + h)], -1)
            self.add(p, (0, 0, 1), "cask", part, 0.6)

    def heap(self, x, y, z, rx, ry, h, mat, part, bumps=0.0, seed=1):
        """A soft heap: hay, a sack, a net."""
        u = np.linspace(0, 2 * math.pi, 200)
        v = np.linspace(0, 1, 46)
        U, V = np.meshgrid(u, v, indexing="ij")
        r = np.sin(V * math.pi / 2) ** 0.8
        k = 1.0 + bumps * (np.sin(U * 5 + seed) * 0.5 + np.sin(U * 9 + seed * 2.3) * 0.5) * (0.3 + 0.7 * r)
        X, Y = x + rx * r * np.cos(U) * k, y + ry * r * np.sin(U) * k
        Z = z + h * np.cos(V * math.pi / 2) ** 0.9
        n = np.stack([np.cos(U) * r, np.sin(U) * r, np.cos(V * math.pi / 2) + 0.05], -1)
        streak = ((np.floor(U * 11) + np.floor(V * 7) * 2 + seed) % 4 == 0) * 0.7 if mat in ("hay", "net") else 0.0
        self.add(np.stack([X, Y, Z], -1), n.reshape(-1, 3), mat, part, np.asarray(streak).reshape(-1) if np.ndim(streak) else streak)

    def pole(self, a, b, mat, part, wide=0.02):
        a, b = np.array(a, float), np.array(b, float)
        for t in np.linspace(0, 1, 300):
            p = a + (b - a) * t
            o = np.linspace(-wide, wide, 5)
            self.add(np.stack([p[0] + o, p[1] - o, np.full_like(o, p[2])], -1), (0, 0.6, 0.5), mat, part)

    # -- the finish --
    def image(self):
        a = self.part > 0
        img = np.zeros((H, W, 4), np.uint8)
        img[a, :3] = self.rgb[a]
        img[a, 3] = 255
        # A darker line where a part stands before another one.
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            q = np.roll(self.part, (dy, dx), (0, 1))
            dq = np.roll(self.depth, (dy, dx), (0, 1))
            edge = a & (q > 0) & (q != self.part) & (dq - self.depth > 3.0)
            img[edge, :3] = (img[edge, :3] * 0.55).astype(np.uint8)
        out = np.zeros_like(a)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            out |= np.roll(a, (dy, dx), (0, 1))
        out &= ~a
        img[out] = LINE + (255,)
        # The near side alone, laid over whoever sits inside: with the outline that touches it, below or beside.
        front = img.copy()
        keep = self.near & a
        for x in np.flatnonzero(keep.any(0)):
            rows = np.flatnonzero(keep[:, x])
            keep[rows[0]:rows[-1] + 1, x] = a[rows[0]:rows[-1] + 1, x]
        rim = np.zeros_like(a)
        for dy, dx in ((0, 1), (1, 0), (0, -1)):
            rim |= np.roll(keep, (dy, dx), (0, 1))
        front[~(keep | (rim & out))] = 0
        return Image.fromarray(img), Image.fromarray(front)


def hull(m, length, half, high, rise, mat, blunt=2.6, stern=0.62, stripe=None, floor=2.5):
    """The hull: planks along it, a rail, the floor inside. Returns w(s): half its width at s."""
    s = np.arange(-length / 2, length / 2, 1 / 110.0)
    f = s / (length / 2)

    def wide(q):
        q = np.asarray(q, float)
        bow = np.clip(1.0 - np.abs(np.clip(q, 0, 1)) ** blunt, 0, 1) ** 0.62
        aft = 1.0 - (1.0 - stern) * np.abs(np.clip(q, -1, 0)) ** 2.4
        return half * np.where(q > 0, bow, aft)

    def top(q):
        q = np.asarray(q, float)
        return high + rise * np.where(q > 0, np.abs(q) ** 2.2 * 1.25, np.abs(q) ** 2.0 * 0.8)

    w, t = wide(f), top(f)
    dw = np.gradient(w, s)
    thick = 0.035
    for z01 in np.linspace(0, 1, 60):
        z = t * z01
        k = 0.74 + 0.26 * z01
        for side in (1, -1):
            m.now_near = side * m.flip > 0
            p = np.stack([s, side * w * k, z], -1)
            # The planks' seams follow whole pixels, or they would break up into dots.
            base = (s + side * w * k) * m.flip * 16.0
            zp = np.round((base - np.floor(base - z)) * 2.0) / 2.0
            plank = np.floor(zp / 3.0)
            seam = (zp % 3.0) < 1.0
            butt = (np.floor((s + 9) * 3.1 + plank * 1.7) % 5 == 0) & (((s + 9) * 3.1 + plank * 1.7) % 1 < 0.10)
            dark = seam * 0.95 + butt * 1.0 + (z < 1.2) * 0.8
            n = np.stack([-dw, np.full_like(s, side), np.full_like(s, -0.12)], -1)
            use = "rail" if z01 > 0.9 else mat
            if stripe and 0.68 < z01 <= 0.9:
                use = stripe
            m.add(p, n, use, 1, dark if use != "rail" else 0.0)
            # Inside.
            m.now_near = False
            pi = np.stack([s, side * np.maximum(w * k - thick, 0), np.maximum(z, floor)], -1)
            m.add(pi, np.stack([dw, np.full_like(s, -side), np.full_like(s, 0.2)], -1), "floor", 2, seam * 0.6)
        # The transom, the near end of a boat that goes away from us.
        m.now_near = m.flip < 0
        y = np.linspace(-w[0] * k[0] if np.ndim(k) else -w[0] * k, w[0] * k, 60)
        zz = np.full_like(y, t[0] * z01)
        m.add(np.stack([np.full_like(y, s[0]), y, zz], -1), (-1, 0, 0), "rail" if z01 > 0.9 else mat, 1, (zz % 2.6 < 0.75) * 0.95)
        m.now_near = False
        m.add(np.stack([np.full_like(y, s[0] + thick), y * 0.95, np.maximum(zz, floor)], -1), (1, 0, 0.2), "floor", 2, 0.3)
    for o in np.linspace(0, thick, 5):
        for side in (1, -1):
            m.now_near = side * m.flip > 0
            m.add(np.stack([s, side * np.maximum(w - o, 0), t], -1), (0, 0, 1), "rail", 1)
    m.now_near = m.flip < 0
    y = np.linspace(-w[0], w[0], 80)
    for o in np.linspace(0, thick, 4):
        m.add(np.stack([np.full_like(y, s[0] + o), y, np.full_like(y, t[0])], -1), (0, 0, 1), "rail", 1)
    m.now_near = False
    # The floor's boards.
    for b in np.linspace(-1, 1, 90):
        ww = np.maximum(w * 0.78 - thick, 0) * b
        board = np.floor((ww + 5) / 0.085)
        line = ((ww + 5) % 0.085) < 0.018
        m.add(np.stack([s, ww, np.full_like(s, floor)], -1), (0, 0, 1), "floor", 2, line * 1.2 + 0.7)
    return wide


def thwart(m, wide, length, at, z, part=3):
    w = float(wide(at / (length / 2))) * 0.93
    m.box(at - 0.055, at + 0.055, -w, w, z - 1.2, z, "rail", part, 0.4)


def skiff(up):
    m = Model(up)
    L = 1.5
    w = hull(m, L, 0.25, 7.0, 3.6, "oak")
    for at in (-0.42, 0.0, 0.36):
        thwart(m, w, L, at, 5.6)
    return m


def fisher(up):
    m = Model(up)
    L = 1.7
    w = hull(m, L, 0.29, 8.0, 4.2, "tar", stripe="blue")
    thwart(m, w, L, -0.10, 6.2)
    thwart(m, w, L, 0.42, 6.6)
    # The net in a heap aft, its corks along the rail, and a basket of fish.
    m.heap(-0.52, 0.0, 3.0, 0.24, 0.17, 7.5, "net", 5, 0.10, 3)
    for i in range(4):
        m.heap(-0.66 + i * 0.11, 0.07 * math.sin(i * 2.1), 9.3 - abs(i - 1.3) * 0.9, 0.034, 0.034, 1.8, "cork", 6)
    m.cask(0.17, -0.07, 2.6, 0.085, 5.0, 7)
    m.heap(0.17, -0.07, 7.4, 0.07, 0.07, 1.8, "fish", 8, 0.12, 2)
    return m


def barge(up, load):
    m = Model(up)
    L = 2.7
    w = hull(m, L, 0.40, 8.0, 3.0, "oak" if load != "casks" else "tar", blunt=4.2, stern=0.8, stripe="red" if load == "casks" else None)
    thwart(m, w, L, -1.02, 7.0)
    thwart(m, w, L, 0.98, 7.4)
    if load == "hay":
        for i, (x, y, r, h) in enumerate(((-0.42, 0.0, 0.40, 15.0), (0.22, 0.02, 0.44, 18.0), (0.62, -0.02, 0.30, 11.0))):
            m.heap(x, y, 3.0, r, 0.31, h, "hay", 5 + i, 0.05, i + 1)
    elif load == "casks":
        k = 5
        for i in range(5):
            for y in (-0.15, 0.15):
                m.cask(-0.62 + i * 0.29, y, 2.6, 0.125, 11.0, k)
                k += 1
        for i in range(2):
            m.cask(-0.2 + i * 0.3, 0.0, 13.4, 0.12, 10.0, k)
            k += 1
    else:
        k = 5
        def sack(x, y, z):
            nonlocal k
            m.heap(x, y, z, 0.165, 0.145, 8.0, "sack", k, 0.05, k)
            m.heap(x + 0.03, y + 0.02, z + 7.0, 0.045, 0.045, 3.2, "sack", k + 1, 0.0, 1)
            m.heap(x + 0.03, y + 0.02, z + 6.8, 0.05, 0.05, 1.0, "rope", k + 1, 0.0, 1)
            k += 2
        for i in range(4):
            for y in (-0.16, 0.14):
                sack(-0.56 + i * 0.34, y + 0.02 * (i % 2), 3.0)
        for i in range(2):
            sack(-0.36 + i * 0.36, 0.0, 9.0)
        m.box(0.70, 0.94, -0.16, 0.10, 2.6, 11.0, "rail", k, 0.5)
    return m


KINDS = {"skiff": skiff, "fisher": fisher, "barge_hay": lambda u: barge(u, "hay"), "barge_casks": lambda u: barge(u, "casks"),
         "barge_sacks": lambda u: barge(u, "sacks")}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    table = {}
    for kind, make in KINDS.items():
        for way in ("down", "up"):
            im, front = make(way == "up").image()
            box = im.getbbox()
            im.crop(box).save(os.path.join(OUT, "%s_%s.png" % (kind, way)))
            front.crop(box).save(os.path.join(OUT, "%s_%s_front.png" % (kind, way)))
            solid = np.array(im.crop(box))[:, :, 3] > 127
            low = [int(np.nonzero(solid[:, x])[0].max()) if solid[:, x].any() else 0 for x in range(solid.shape[1])]
            table["%s_%s" % (kind, way)] = {"anchor": [OX - box[0], OY - box[1]], "size": [box[2] - box[0], box[3] - box[1]], "low": low}
    with open(os.path.join(OUT, "boats.json"), "w", newline="\n") as f:
        f.write("{\n%s\n}\n" % ",\n".join(" %s: %s" % (json.dumps(k), json.dumps(v)) for k, v in table.items()))
