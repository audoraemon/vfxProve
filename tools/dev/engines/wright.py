"""Engines of timber, rope, hide and iron, drawn in the game's angle with the sun, ramps and outline of tools/dev/landmarks/mason.py.

A Work is a list of solids in metres: x along the engine's way, y across it, z up, (0, 0, 0) on the ground under its middle. A man is 1.75 m and
15 px. render() casts one ray a pixel, lights it from the sun's side with cast shadows and dark corners, and lays the material's own texture;
shadow() is what it casts on the ground; collapse() is the same engine burnt and fallen in.
"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "landmarks"))
from mason import SUN, RAMPS, rnd

UNIT = 4.57                                     # metres to a ground unit
PX, PY, PZ = 32 / UNIT, 16 / UNIT, 39.2 / UNIT  # px to a metre: right and down along the ground, up
VIEW = np.array([1.0, 1.0, 2 * PY / PZ]); VIEW /= np.linalg.norm(VIEW)
L = SUN / np.linalg.norm(SUN)
INK = (30, 25, 35)
CAST = np.array([-0.60, 0.0, 1.0]) / np.hypot(0.60, 1.0)     # the way to the sun by which all the field's shadows are laid (WarFieldFloor.ShadePaint)
RAMPS = dict(RAMPS)
RAMPS.update({
    "oak":  [(28, 19, 20), (50, 33, 28), (76, 50, 35), (104, 71, 46), (134, 95, 60), (163, 121, 78), (188, 148, 102), (210, 176, 130)],
    "grey": [(28, 22, 25), (49, 38, 37), (74, 57, 49), (101, 80, 65), (129, 104, 83), (156, 129, 103), (182, 155, 126), (205, 181, 149)],
    "hide": [(30, 20, 22), (54, 34, 32), (82, 52, 43), (110, 73, 56), (138, 97, 73), (164, 123, 94), (188, 150, 118), (208, 176, 144)],
    "ox":   [(28, 17, 20), (50, 28, 28), (76, 41, 36), (102, 57, 46), (128, 76, 58), (152, 98, 74), (176, 124, 96), (198, 152, 122)],
    "calf": [(38, 32, 34), (68, 58, 56), (100, 87, 80), (132, 116, 104), (162, 145, 128), (188, 171, 152), (210, 194, 174), (228, 214, 196)],
    "rope": [(44, 34, 28), (74, 58, 42), (106, 85, 58), (138, 113, 76), (168, 141, 97), (194, 167, 120), (214, 190, 146), (230, 210, 172)],
    "ivory": [(70, 62, 74), (104, 94, 102), (140, 130, 130), (174, 164, 156), (202, 193, 180), (222, 214, 198), (238, 231, 214), (250, 244, 230)],
    "char": [(16, 14, 17), (24, 21, 24), (34, 30, 32), (46, 41, 42), (60, 53, 53), (77, 69, 67), (96, 87, 83), (116, 107, 101)],
    "stone": [(40, 38, 48), (64, 62, 72), (90, 88, 96), (116, 114, 120), (142, 140, 143), (166, 164, 164), (188, 186, 184), (208, 206, 202)],
    "earth": [(34, 26, 25), (52, 40, 34), (72, 56, 45), (93, 73, 57), (114, 91, 70), (135, 110, 85), (156, 130, 102), (176, 150, 120)],
    "cut":  [(70, 50, 38), (104, 78, 54), (138, 107, 74), (168, 136, 96), (194, 163, 120), (214, 186, 144), (230, 206, 168), (242, 224, 192)],
    "sack": [(48, 40, 34), (76, 64, 52), (104, 89, 71), (132, 114, 91), (158, 139, 112), (180, 162, 134), (200, 184, 157), (218, 204, 180)],
})
EARTH, CUT, SACK = "earth cut sack".split()
OAK, GREY, HIDE, ROPE, IRON, CLOTH, STONE, WHEEL, GOLD, DARK = "oak grey hide rope iron cloth stone wheel gold dark".split()


def turn(axis, deg):
    a = np.deg2rad(deg); c, s = np.cos(a), np.sin(a)
    return {"x": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), "y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), "z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[axis]


class Work:
    def __init__(self):
        self.s = []

    def add(self, kind, c, R, h, mat, **k):
        self.s.append(dict(kind=kind, c=np.array(c, float), R=np.array(R, float), h=np.array(h, float), mat=mat, id=len(self.s), **k)); return self.s[-1]

    def box(self, x0, x1, y0, y1, z0, z1, mat=OAK, **k):
        return self.add("box", ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), np.eye(3), ((x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2), mat, **k)

    def beam(self, a, b, w, t=None, mat=OAK, up=(0, 0, 1), **k):
        """A squared timber from a to b, `w` wide and `t` thick."""
        a, b = np.array(a, float), np.array(b, float); d = b - a; n = np.linalg.norm(d); d /= n
        u = np.array(up, float); s = np.cross(u, d)
        if np.linalg.norm(s) < 1e-3:
            s = np.cross((0, 1, 0), d)
        s /= np.linalg.norm(s); u = np.cross(d, s)
        return self.add("box", (a + b) / 2, np.stack([d, s, u], 1), (n / 2, w / 2, (t or w) / 2), mat, **k)

    def rod(self, a, b, r, mat=OAK, **k):
        a, b = np.array(a, float), np.array(b, float); d = b - a; n = np.linalg.norm(d); d /= n
        s = np.cross((0, 0, 1), d) if abs(d[2]) < 0.95 else np.cross((0, 1, 0), d)
        s /= np.linalg.norm(s); u = np.cross(d, s)
        return self.add("rod", (a + b) / 2, np.stack([d, s, u], 1), (n / 2, r, r), mat, **k)

    def ball(self, c, r, mat=STONE, **k):
        return self.add("ball", c, np.eye(3), (r, r, r), mat, **k)

    def wheel(self, x, y, z, r, thick, deg=0.0, **k):
        """A plank wheel that rolls along x, its axle across."""
        R = np.stack([(0, 1, 0), (0, 0, 1), (1, 0, 0)], 1).astype(float)
        self.add("rod", (x, y, z), R, (thick / 2, r, r), WHEEL, deg=deg, **k)
        self.add("rod", (x, y, z), R, (thick / 2 + 0.09, r * 0.24, r * 0.24), IRON, hub=True, **k)


def cast(s, P, D):
    """Where the rays P + t D enter solid s: (t, local point, local normal, local axis hit); t is inf where they miss."""
    p = (P - s["c"]) @ s["R"]; d = np.broadcast_to(D @ s["R"], p.shape); h = s["h"]
    with np.errstate(divide="ignore", invalid="ignore"):
        if s["kind"] == "ball":
            b = (p * d).sum(-1); c = (p * p).sum(-1) - h[0] ** 2; q = b * b - c; t = np.where(q > 0, -b - np.sqrt(np.maximum(q, 0)), np.inf); far = t + 1
            hit = p + t[..., None] * d; n = hit / h[0]; ax = np.zeros(t.shape, int)
        elif s["kind"] == "box":
            a = (-h - p) / d; b = (h - p) / d; lo, hi = np.minimum(a, b), np.maximum(a, b); lo = np.where(np.isnan(lo), -np.inf, lo); hi = np.where(np.isnan(hi), np.inf, hi)
            t, far, ax = lo.max(-1), hi.min(-1), lo.argmax(-1); t = np.where(t <= far, t, np.inf)
            hit = p + np.where(np.isfinite(t), t, 0)[..., None] * d; n = np.zeros(p.shape); np.put_along_axis(n, ax[..., None], -np.sign(np.take_along_axis(d, ax[..., None], -1)), -1)
        else:
            A = d[..., 1] ** 2 + d[..., 2] ** 2; B = p[..., 1] * d[..., 1] + p[..., 2] * d[..., 2]; C = p[..., 1] ** 2 + p[..., 2] ** 2 - h[1] ** 2
            q = B * B - A * C; r = np.sqrt(np.maximum(q, 0)); a, b = np.where(A > 1e-12, (-B - r) / A, np.where(C < 0, -np.inf, np.inf)), np.where(A > 1e-12, (-B + r) / A, np.inf)
            u, v = (-h[0] - p[..., 0]) / d[..., 0], (h[0] - p[..., 0]) / d[..., 0]; lo, hi = np.minimum(u, v), np.maximum(u, v)
            t = np.maximum(a, lo); far = np.minimum(b, hi); cap = lo > a; t = np.where((q > 0) & (t <= far), t, np.inf)
            hit = p + np.where(np.isfinite(t), t, 0)[..., None] * d; n = np.zeros(p.shape); n[..., 0] = np.where(cap, -np.sign(d[..., 0]), 0)
            for k in (1, 2):
                n[..., k] = np.where(cap, 0, hit[..., k] / h[1])
            ax = np.where(cap, 0, 1)
    t = np.where(t > 1e-4, t, np.inf)
    return t, hit, n, ax


def noise(seed, u, v, w=1.0, h=1.0):
    a = np.random.default_rng(seed).random((97, 89))
    return a[np.floor(u / w).astype(int) % 97, np.floor(v / h).astype(int) % 89]


def skin(s, p, ax):
    """(ramp name, tone) of the material at the local points p."""
    m, i, h = s["mat"], s["id"], s["h"]; seed = s.get("seed", i * 13 + 5)
    k = np.ones(len(p)); name = np.full(len(p), m, object)
    u = p[:, 0]; v = np.where(ax == 2, p[:, 1], p[:, 2]) if s["kind"] == "box" else np.arctan2(p[:, 2], p[:, 1]) * h[1]
    if m in (OAK, GREY):
        wide = s.get("plank", 0)
        if wide:
            q = np.floor((v + 50) / wide); f = (v + 50) / wide - q; tone = noise(seed, q, q * 0)
            k *= 0.84 + 0.30 * tone; k[f < 0.30 * min(1, 0.32 / wide)] *= 0.62
            name[(noise(seed + 1, q, q * 0) > 0.62)] = GREY if m == OAK else OAK
            v = f + q * 7
        else:
            k *= 0.94 + 0.12 * rnd(seed, 3)
        k *= 0.92 + 0.15 * noise(seed + 2, u + 40, v * 6 + 40, 0.75, 1.0)     # the grain runs along it
        end = (ax == 0) if s["kind"] == "box" else (ax == 0)
        k[end] *= 1.12
        for b in s.get("bands", ()):                                          # iron straps round it
            on = np.abs(u - b) < 0.075; name[on] = IRON; k[on] = 1.05
    elif m == HIDE:
        W, H = s.get("cell", (1.25, 0.80)); sign = s.get("down", 1.0); d = v * sign + 40      # skins laid like tiles, each over the one below it
        wob = 0.13 * np.sin(u * 3.1 + seed) + 0.09 * np.sin(u * 7.3 + seed * 2) + 0.16 * (noise(seed + 6, u + 40, u * 0, 0.45, 1) - 0.5)
        r = np.floor((d + wob) / H); f = (d + wob) / H - r; c = u / W + 0.5 * (r % 2) + 40 + 0.10 * np.sin(d * 5 + r); q = np.floor(c); g = c - q
        own = noise(seed + 2, q, r); name = np.where(own < 0.46, "hide", np.where(own < 0.80, "ox", "calf")).astype(object)
        k *= (0.72 + 0.20 * ((own * 7) % 1)) * np.where(name == "calf", 0.88, 1.0)
        k *= 1.10 - 0.24 * f; k[f > 0.86] *= 0.62; k[(g < 0.09) & (f > 0.15)] *= 0.70; k[f < 0.14] *= 0.86
        k *= 0.95 + 0.10 * noise(seed + 4, u * 1 + 40, d, 0.24, 0.5)
    elif m == ROPE:
        k *= np.where(np.floor((u * 1.0 + v * 1.6 + 50) / 0.13) % 2 > 0, 1.10, 0.78)
    elif m == IRON:
        k *= 0.95 + 0.12 * noise(seed, u + 40, v + 40, 0.2, 0.2)
    elif m in (STONE, EARTH, SACK):
        k *= 0.88 + 0.22 * noise(seed, p[:, 0] + 40, p[:, 1] + p[:, 2] * 1.7 + 40, 0.16, 0.16)
    elif m == CLOTH:
        name[:] = "ivory"; k *= 0.80 + 0.07 * np.sin(u * s.get("fold", 5.0) + 0.7 * np.sin(v * 3))
        c = s.get("cross")
        if c:                                                                 # the sun-cross: (middle u, middle v, arm, half width)
            a, b = np.abs(u - c[0]), np.abs(v - c[1]); on = (a < c[3]) & (b < c[2]) | (b < c[3]) & (a < c[2]); name[on] = "gold"; k[on] = 0.66
        e = s.get("hem", 0)
        if e:
            on = (h[0] - np.abs(u) < e); name[on] = "gold"; k[on] = 0.60
    elif m == WHEEL:
        r = np.hypot(p[:, 1], p[:, 2]) / h[1]; a = np.arctan2(p[:, 2], p[:, 1]) - np.deg2rad(s["deg"]); x, y = r * np.cos(a), r * np.sin(a)
        name[:] = OAK; k *= np.where(np.abs(x) < 0.33, 1.06, 0.84); k[np.abs(np.abs(x) - 0.33) < 0.10] *= 0.60      # three planks: the same after half a turn
        b = np.abs(np.abs(y) - 0.46) < 0.13; name[b] = GREY; k[b] = 1.02
        rim = (r > 0.84) | (ax != 0); name[rim] = IRON; k[rim] = 1.10; k[rim & (ax != 0)] *= 0.95
    elif m == GOLD:
        k *= 1.0
    return name, k


FLIP = np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1.0]])


def spot(p, flip=False):
    """Where the point p (metres) is drawn, in px from the drawing of (0, 0, 0)."""
    x, y, z = FLIP @ np.array(p, float) if flip else p
    return np.array([(x - y) * PX, (x + y) * PY - z * PZ])


def turned(work, flip):
    return [dict(s, c=FLIP @ s["c"], R=FLIP @ s["R"]) for s in work.s] if flip else [dict(s) for s in work.s]


def rays(size, anchor):
    w, h = size
    px, py = np.meshgrid(np.arange(w) + 0.5, np.arange(h) + 0.5)
    a, b = (px - anchor[0]) / PX, (py - anchor[1]) / PY
    return np.stack([(a + b) / 2, (b - a) / 2, np.zeros((h, w))], -1).reshape(-1, 3)


def render(work, size, anchor, flip=False, corners=20):
    """The picture (h, w, 4; floats, not yet brought to one palette) and which solid each pixel shows (-1: none). `flip`: the engine goes to the
    south-west instead of the south-east. A solid with `soft` casts no shadow on a wheel, so the wheels' frames fit every pose of the moving part."""
    w, h = size; S = work.s; O = rays(size, anchor) + VIEW * 60; D = -VIEW; solids = turned(work, flip)
    n = len(O); T = np.full(n, np.inf); who = np.full(n, -1); N = np.zeros((n, 3)); Q = np.zeros((n, 3)); X = np.zeros(n, int)
    for q, s in enumerate(solids):
        t, p, nn, ax = cast(s, O, D); on = t < T
        T[on], who[on], Q[on], X[on] = t[on], q, p[on], ax[on]; N[on] = nn[on] @ s["R"].T
    under = (who >= 0) & (O[:, 2] + np.where(who >= 0, T, 0) * D[2] < -0.02); who[under], T[under] = -1, np.inf     # what is in the ground is not seen
    hit = who >= 0; idx = np.nonzero(hit)[0]; P = O[idx] + T[idx, None] * D; Nn = N[idx]; Po = P + Nn * 0.03
    wheel = np.array([s["mat"] == WHEEL or s.get("hub", False) for s in solids])[who[idx]]
    shade = np.zeros(len(idx), bool)
    for s in solids:
        b = np.isfinite(cast(s, Po, L)[0]); shade |= b & ~wheel if s.get("soft") else b
    gen = np.random.default_rng(4); dirs = gen.normal(size=(corners, 3)); dirs /= np.linalg.norm(dirs, axis=1)[:, None]; dark = np.zeros(len(idx))
    reach = [np.linalg.norm(s["h"]) + 1.35 for s in solids]
    near = [np.linalg.norm(Po - s["c"], axis=1) < r for s, r in zip(solids, reach)]
    near = [m & ~wheel if s.get("soft") else m for s, m in zip(solids, near)]
    for d in dirs:                                                            # dark corners: how much of the sky round it is built up
        f = Nn @ d; dd = np.where(f[:, None] < 0, d - 2 * f[:, None] * Nn, d); full = np.zeros(len(idx), bool)
        for s, m in zip(solids, near):
            m = m & ~full
            if m.any():
                full[m] = cast_many(s, (Po[m] - s["c"]) @ s["R"], dd[m] @ s["R"]) < 1.3
        dark += full | (Po[:, 2] + 1.3 * dd[:, 2] < 0) * (dd[:, 2] < -0.3)
    dark = np.clip((dark / corners - 0.12) / 0.75, 0, 1)
    lam = np.clip(Nn @ L, 0, 1); light = 0.42 + 0.74 * lam * (1 - 0.78 * shade) + 0.05 * Nn[:, 2] - 0.34 * dark
    k = np.ones(len(idx)); name = np.full(len(idx), "oak", object); burnt = np.zeros(len(idx)); glow = np.zeros(len(idx), bool)
    for q, s in enumerate(solids):
        on = who[idx] == q
        if on.any():
            name[on], k[on] = skin(S[q], Q[idx][on], X[idx][on]); k[on] *= s.get("lift", 1.0)
            c = s.get("char", 0.0)
            if c:                                                              # burnt in blotches, embers in the cracks
                u = Q[idx][on]; a = noise(s["id"] * 7 + 1, u[:, 0] + 40, u[:, 1] + u[:, 2] * 1.7 + 40, 0.42, 0.34)
                burnt[on] = np.clip((c * 1.5 - a) / 0.35, 0, 1); e = s.get("ember", 0.0)
                if e:
                    glow[on] = (noise(s["id"] * 7 + 3, u[:, 0] + 40, u[:, 1] + u[:, 2] * 1.7 + 40, 0.62, 0.14) < e) & (noise(s["id"] * 7 + 4, u[:, 0] + 40, u[:, 1] + u[:, 2] + 40, 0.9, 0.8) < 0.45) & (burnt[on] > 0.6)
    k *= np.where(P[:, 2] < 0.5, 0.86 + 0.28 * np.clip(P[:, 2], 0, 0.5), 1)    # mud at its foot
    lum = light * k; p = np.clip(np.round(np.clip(lum - 0.16, 0, 0.9) / 0.9 * 7 * 2) / 2, 0, 7); lo = np.floor(p).astype(int); f = (p - lo)[:, None]
    ramp = lambda m: np.array(RAMPS[{"dark": "iron", "wheel": "oak", "cloth": "ivory"}.get(m, m)], float); tone = lambda c: c[lo] * (1 - f) + c[np.minimum(lo + 1, 7)] * f
    col = np.zeros((len(idx), 3))
    for m in sorted(set(name)):
        on = name == m; col[on] = tone(ramp(m))[on]
        if m == DARK:
            col[on] *= 0.45
    if burnt.any():
        col = col * (1 - burnt[:, None] * 0.92) + tone(ramp("char")) * burnt[:, None] * 0.92
        col[glow] = np.array([[226, 92, 30], [250, 156, 52]])[(np.arange(len(idx)) % 3 == 0).astype(int)][glow]
    out = np.zeros((n, 4)); out[idx, :3] = col; out[idx, 3] = 255; out = out.reshape(h, w, 4)
    H, depth = hit.reshape(h, w), np.where(hit, T, 0).reshape(h, w)
    far = np.zeros((h, w), bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):                          # what stands behind something nearer gets a dark line beside it
        o, oh = np.roll(depth, (dy, dx), (0, 1)), np.roll(H, (dy, dx), (0, 1)); far |= H & oh & (depth - o > 0.30)
    lab, m = nd.label(far, np.ones((3, 3))); far &= np.isin(lab, 1 + np.nonzero(nd.sum(far, lab, range(1, m + 1)) >= 5)[0]) if m else far
    far &= ~glow_map(glow, idx, (h, w)); out[far, :3] *= 0.55
    line = nd.binary_dilation(H, structure=[[0, 1, 0], [1, 1, 1], [0, 1, 0]]) & ~H
    out[line] = [*INK, 255]
    return out, who.reshape(h, w)


def glow_map(glow, idx, shape):
    m = np.zeros(shape[0] * shape[1], bool); m[idx[glow]] = True; return m.reshape(shape)


def shadow(work, size, anchor, flip=False):
    """The ground the engine keeps the sun from: (h, w), 0 to 1, soft at its edge."""
    G = rays(size, anchor); G[:, 2] = 0.02; dark = np.zeros(len(G), bool)
    for s in turned(work, flip):
        dark |= np.isfinite(cast(s, G, CAST)[0])
    return nd.uniform_filter(dark.reshape(size[1], size[0]).astype(float), 3)


def outline(work, flip=False, low=3.2):
    """The engine's outline on the ground (convex, px from the drawing of (0, 0, 0)): all of it that is under `low` metres."""
    P = []
    for s in turned(work, flip):
        for a in (-1, 1):
            for b in (-1, 1):
                for c in (-1, 1):
                    p = s["c"] + s["R"] @ (s["h"] * (a, b, c))
                    if p[2] < low and not s.get("over") and s["mat"] not in (HIDE, CLOTH):
                        P.append(((p[0] - p[1]) * PX, (p[0] + p[1]) * PY))
    P = sorted(set((round(x, 2), round(y, 2)) for x, y in P)); hull = []
    for run in (P, P[::-1]):
        part = []
        for q in run:
            while len(part) > 1 and (part[-1][0] - part[-2][0]) * (q[1] - part[-2][1]) - (part[-1][1] - part[-2][1]) * (q[0] - part[-2][0]) <= 0:
                part.pop()
            part.append(q)
        hull += part[:-1]
    return hull


def near_edge(hull, x):
    """The screen height of the outline's side towards us at column x (the end's, beyond its ends)."""
    xs = [p[0] for p in hull]; x = min(max(x, min(xs) + 0.01), max(xs) - 0.01); best = -1e9
    for (ax, ay), (bx, by) in zip(hull, hull[1:] + hull[:1]):
        if min(ax, bx) <= x <= max(ax, bx) and ax != bx:
            best = max(best, ay + (by - ay) * (x - ax) / (bx - ax))
    return best


def axis_turn(a, b, k):
    """The turn that brings the unit vector a a share k of its way to b."""
    v = np.cross(a, b); s = np.linalg.norm(v); g = np.arctan2(s, a @ b) * k
    if s < 1e-6:
        return np.eye(3)
    v /= s; K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + np.sin(g) * K + (1 - np.cos(g)) * K @ K


def collapse(work, k, seed=3, fire=True, stand=0.72):
    """The engine burnt (`fire`) and falling in on itself, k from 0 (it stands) to 1 (a heap of beams)."""
    out = Work(); gen = np.random.default_rng(seed); top = max(s["c"][2] for s in work.s); lead = {}
    for s in work.s:
        r = gen.random(8); g = s.get("piece")
        if g in lead:                                                          # the rest of a piece goes with its first solid
            c0, R0, c1, R1 = lead[g]; M = R1 @ R0.T; s = dict(s); s.update(c=c1 + M @ (s["c"] - c0), R=M @ s["R"], char=0.45 + 0.55 * min(1.0, 0.35 + k), ember=0.0); out.s.append(s); continue
        if s["kind"] == "ball" and s["mat"] == GOLD and k > 0:
            continue
        s = dict(s); h = s["h"].copy(); c = s["c"].copy(); R = s["R"]
        panel = s["kind"] == "box" and h.min() < 0.13 and np.sort(h)[1] > 0.4; skin_ = s["mat"] in (HIDE, CLOTH)
        if s["mat"] == DARK and k > 0.1 or (skin_ or s["mat"] == ROPE) and k > 0.25 + 0.3 * r[0]:
            continue                                                            # hide, cloth and rope are the first to go
        late = 0.30 * (1 - c[2] / top) + 0.15 * r[1]; t = np.clip((k - late) / (1 - late), 0, 1); fall = t * t * (3 - 2 * t)
        low = c[2] < 1.35 and not panel; stay = low and (r[2] < stand or s["mat"] == EARTH)            # most of the undercarriage stays where it is
        long = int(np.argmax(h)); a = R[:, long]
        if panel:                                                               # a wall of planks: it breaks up and lies slanting
            flat = int(np.argmin(h)); n = R[:, flat]; to = np.array([0.35 * (r[3] - 0.5), 0.35 * (r[4] - 0.5), 1.0]); to /= np.linalg.norm(to)
            R = axis_turn(n if n[2] >= 0 else -n, to, fall) @ R; h = h * np.where(np.arange(3) == flat, 1, 1 - fall * (0.30 + 0.25 * r[5])); rest = 0.25 + 0.55 * r[6]
        elif stay:
            rest = c[2] - 0.12 * r[6]; R = axis_turn(np.array([0, 0, 1.0]), np.array([0.10 * (r[3] - 0.5), 0.10 * (r[4] - 0.5), 1]) / np.linalg.norm([0.10 * (r[3] - 0.5), 0.10 * (r[4] - 0.5), 1]), fall) @ R
        else:
            ang = r[3] * np.pi * 2; to = np.array([np.cos(ang), np.sin(ang), 0.42 * (r[4] - 0.35)]); to /= np.linalg.norm(to)
            R = axis_turn(a, to if a @ to > 0 else -to, fall) @ R; rest = 0.20 + 0.85 * r[6] * min(1.0, c[2] / 3); h = h * np.where(np.arange(3) == long, 1 - 0.25 * fall * r[5], 1)
        c[2] = c[2] + (rest - c[2]) * fall; c[:2] += (r[5:7] - 0.5) * (0.5 if stay else 1.5) * fall * (0.4 if stay else 1.0)
        if g:
            lead[g] = (s["c"], s["R"], c, R); h = s["h"]
        s.update(c=c, R=R, h=h, char=(0.45 + 0.55 * min(1.0, 0.35 + k)) * fire, ember=0.16 * (1 - 0.5 * k) * fire, bands=s.get("bands", ()) if h[long] == s["h"][long] else (), hem=0); out.s.append(s)
    return out


def cast_many(s, p, d):
    """The same as cast(), for rays that each have their own way, in the solid's own frame; only how far."""
    h = s["h"]
    with np.errstate(divide="ignore", invalid="ignore"):
        if s["kind"] == "ball":
            b = (p * d).sum(-1); q = b * b - (p * p).sum(-1) + h[0] ** 2; t = np.where(q > 0, -b - np.sqrt(np.maximum(q, 0)), np.inf)
        elif s["kind"] == "box":
            a, b = (-h - p) / d, (h - p) / d; lo, hi = np.fmin(a, b).max(-1), np.fmax(a, b).min(-1); t = np.where(lo <= hi, lo, np.inf)
        else:
            A = d[..., 1] ** 2 + d[..., 2] ** 2 + 1e-12; B = p[..., 1] * d[..., 1] + p[..., 2] * d[..., 2]; q = B * B - A * (p[..., 1] ** 2 + p[..., 2] ** 2 - h[1] ** 2)
            r = np.sqrt(np.maximum(q, 0)); u, v = (-h[0] - p[..., 0]) / d[..., 0], (h[0] - p[..., 0]) / d[..., 0]
            lo, hi = np.maximum((-B - r) / A, np.fmin(u, v)), np.minimum((-B + r) / A, np.fmax(u, v)); t = np.where((q > 0) & (lo <= hi), lo, np.inf)
    return np.where(t > 1e-4, t, np.inf)
