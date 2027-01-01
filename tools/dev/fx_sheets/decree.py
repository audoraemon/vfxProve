"""Bakes the things the Decree's laws are made of: assets/fx/decree.png with its places in assets/fx/decree.json.

Links of an iron chain (LINK_TURNS ways round, lying flat and standing on edge), an iron cuff, slabs of paving that turn over in the air, a bronze
bell, the great seal's stamp, a page of parchment, a small one, a tag of it (two ends and a middle that repeats), three seals of wax and a
stake. Everything is a solid worked out in the round, lit from the upper left and cut into hard tones, one pixel for one pixel of the game.
Run: python tools/dev/fx_sheets/decree.py [--look out.png]"""
import json, math, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
LINK_TURNS, SLABS, SLAB_TURNS = 16, 3, 8
SWING = [-21, -14, -7, 0, 7, 14, 21]  # the bell on its chain
SHADES = [5, 7, 9, 12, 16, 22, 30, 44, 66]  # half a shadow's breadth
FALLEN_UP = [156, 168, 180, 192, 204]  # the bell the wrong way up
SUN = np.array([-0.58, 0.30, 0.76]) / np.linalg.norm([-0.58, 0.30, 0.76])  # x right, y towards us, z up
SIN, COS = 0.5, 0.8660254  # the game's view: the ground's depth is halved
IRON = ["14151c", "2b2d38", "4a4e5c", "767c8c", "a9b0bf", "e2e7ef"]
BRONZE = ["241305", "4a2b0e", "7d4f1b", "b27c2e", "dcaa4d", "ffeab0"]
STONE = ["38322b", "574e43", "766b5d", "948875", "aea18c", "c9bda6"]
WOOD = ["1f130b", "3d2715", "644325", "8a6238", "ad8450", "cfa873"]
PAPER = ["6e5636", "a88a5c", "cdb084", "e2cda3", "efdfbb", "f8eed2"]
WAX = {"red": ["2f0508", "5c0d12", "8f1a1e", "bd302e", "de5a4c", "ffb09a"], "gold": ["3a2206", "6b430f", "a06d1d", "cf9a34", "ecc262", "fff0bc"],
       "grey": ["23252c", "41444f", "656a78", "8c92a1", "b3b9c6", "e6eaf0"]}
rng = np.random.default_rng(1231)


def rgb(h):
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def tones(light, ramp, alpha=None):
    """Light 0..1 (nan: nothing there) to hard tones, with a dark line round the outside."""
    there = ~np.isnan(light)
    n = len(ramp)
    idx = np.clip((np.nan_to_num(light) * n).astype(int), 0, n - 1)
    out = np.zeros(light.shape + (4,), np.uint8)
    out[..., :3] = np.array([rgb(c) for c in ramp])[idx]
    out[..., 3] = there * 255
    pad = np.pad(there, 1)
    near = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    line = near & ~there
    out[line] = [int(v * 0.42) for v in rgb(ramp[0])] + [235]
    return out


def lit(nx, ny, nz, shine=26.0, gloss=0.55):
    n = np.stack([nx, ny, nz], -1)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
    d = n @ SUN
    half = SUN + np.array([0, COS, SIN])
    half /= np.linalg.norm(half)
    return np.clip(0.20 + 0.52 * np.clip(d, 0, 1) + 0.10 * np.clip(-d, 0, 1) * 0.4 + gloss * np.clip(n @ half, 0, 1) ** shine, 0, 0.999)


def splat(w, h, ox, oy, x, y, z, light):
    """Points in the round (x right, y towards us, z up) onto a cell, the nearest one winning."""
    sx = np.floor(ox + x).astype(int); sy = np.floor(oy + y * SIN - z * COS).astype(int)
    depth = y * COS + z * SIN
    ok = (sx >= 0) & (sx < w) & (sy >= 0) & (sy < h)
    sx, sy, depth, light = sx[ok], sy[ok], depth[ok], light[ok]
    order = np.argsort(depth, kind="stable")
    out = np.full((h, w), np.nan)
    out[sy[order], sx[order]] = light[order]
    return out


def turned(w, h, ox, oy, profile, wear=0.0, shine=26.0, gloss=0.55, lean=0.0, about=0.0, marks=None):
    """A solid of revolution: `profile` is [(radius, height), ...] from its foot up, leaned `lean` degrees round the point `about` up its axis."""
    P = np.array(profile, float)
    seg = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    s = np.linspace(0, seg[-1], int(seg[-1] * 4) + 2)
    r = np.interp(s, seg, P[:, 0]); z = np.interp(s, seg, P[:, 1])
    dr, dz = np.gradient(r), np.gradient(z)
    a = np.linspace(0, 2 * math.pi, int(P[:, 0].max() * 26) + 16, endpoint=False)
    R, A = np.meshgrid(r, a, indexing="ij"); Z = np.broadcast_to(z[:, None], R.shape)
    nx = np.cos(A) * dz[:, None]; ny = np.sin(A) * dz[:, None]; nz = np.broadcast_to(-dr[:, None], R.shape)
    L = lit(nx, ny, nz, shine, gloss)
    if wear:
        spots = rng.random((max(int(s[-1] / 3), 1) + 1, 40))
        L = L - wear * (spots[(s / 3).astype(int)][:, (A[0] / (2 * math.pi) * 40).astype(int) % 40] > 0.80)
    X, Y = R * np.cos(A), R * np.sin(A)
    if lean or marks:
        c, t = math.cos(math.radians(lean)), math.sin(math.radians(lean))
        X, Zl = X * c + (Z - about) * t, about - X * t + (Z - about) * c
        nx, nz = nx * c + nz * t, -nx * t + nz * c
        # Where the eye sees the inner side: lit from its own way, in its own shade.
        inner = ny * COS + nz * SIN < 0
        flip = np.where(inner, -1.0, 1.0)
        L = np.where(inner, 0.45 * lit(nx * flip, ny * flip, nz * flip, shine, 0.0), lit(nx, ny, nz, shine, gloss))
        L = L - np.where(inner, 0.0, marks(A, Z) if marks else 0.0)
        Z = Zl
    return splat(w, h, ox, oy, X.ravel(), Y.ravel(), Z.ravel(), np.clip(L, 0, 0.999).ravel())


def link(turn, edge):
    """One link along `turn` (of LINK_TURNS over half a circle, on the screen): lying flat, an open loop; on edge, a bar with round ends."""
    n, S = 15, 6
    a = math.pi * turn / LINK_TURNS
    ys, xs = np.mgrid[0:n * S, 0:n * S]
    x, y = (xs + 0.5) / S - n / 2, (ys + 0.5) / S - n / 2
    u, v = x * math.cos(a) + y * math.sin(a), -x * math.sin(a) + y * math.cos(a)
    long, wide, bar = 2.6, (0.0 if edge else 2.1), (1.35 if edge else 1.15)
    du = np.maximum(np.abs(u) - long, 0) * np.sign(u)
    d = np.hypot(du, v)
    off = (d - wide) if wide else d
    inside = np.abs(off) < bar
    # The normal of a round bar: outwards from its middle line, and up.
    side = np.clip(off / bar, -1, 1); up = np.sqrt(np.maximum(1 - side ** 2, 0))
    dx, dy = du / np.maximum(d, 1e-6), v / np.maximum(d, 1e-6)
    nx = (dx * math.cos(a) - dy * math.sin(a)) * side; ny = (dx * math.sin(a) + dy * math.cos(a)) * side
    n3 = np.stack([nx, ny, up], -1)
    L = np.clip(0.30 + 0.55 * np.clip(n3 @ (np.array([-0.6, -0.55, 0.58])), 0, 1) + 0.5 * np.clip(n3 @ np.array([-0.42, -0.40, 0.81]), 0, 1) ** 18, 0, 0.999)
    L = L.reshape(n, S, n, S); I = inside.reshape(n, S, n, S)
    share = I.mean((1, 3)); mean = (L * I).sum((1, 3)) / np.maximum(I.sum((1, 3)), 1)
    return tones(np.where(share > 0.42, mean, np.nan), IRON)


def cuff():
    w, h = 21, 15
    out = turned(w, h, 10.5, 9.5, [(6.4, 0), (7.8, 0.4), (8.2, 2.0), (7.8, 3.6), (6.4, 4.0)], 0.0, 18.0)
    img = tones(out, IRON)
    img[6:9, 8:13, 3] = np.where(np.arange(6, 9)[:, None] < 8, 0, img[6:9, 8:13, 3])
    # Its far side is behind the ankles: only the near half is kept, and the two bolts at its sides.
    img[:6] = 0
    return img


def slab(kind, turn):
    """A slab broken out of the paving, turning over as it hangs."""
    n = 34
    long, broad, deep = [(8.5, 6.4, 2.6), (6.0, 5.2, 2.4), (9.0, 4.4, 2.6)][kind]
    p = 2 * math.pi * turn / SLAB_TURNS
    tilt, roll, spin = 0.34 * math.sin(p + kind), 0.30 * math.cos(p * 1.0 + kind * 2), 0.5 + kind * 0.9 + 0.22 * math.sin(p)
    cs, ss, ct, st, cr, sr = math.cos(spin), math.sin(spin), math.cos(tilt), math.sin(tilt), math.cos(roll), math.sin(roll)
    M = np.array([[cs, -ss, 0], [ss, cs, 0], [0, 0, 1]]) @ np.array([[1, 0, 0], [0, ct, -st], [0, st, ct]]) @ np.array([[cr, 0, sr], [0, 1, 0], [-sr, 0, cr]])
    q = np.random.default_rng(40 + kind)
    # A paving stone: four sides, two of its corners broken off.
    corner = np.array([(1.0, 0.92), (0.45, 1.0), (-0.55, 1.0), (-1.0, 0.55), (-0.96, -0.90), (0.30, -1.0), (0.78, -0.94), (1.0, -0.30)]) * [long, broad] * q.uniform(0.92, 1.06, (8, 1))
    g = np.arange(-14, 14, 0.2); X, Y = np.meshgrid(g, g)
    ins = np.ones(X.shape, bool)
    for i in range(8):
        a, b = corner[i], corner[(i + 1) % 8]
        ins &= (b[0] - a[0]) * (Y - a[1]) - (b[1] - a[1]) * (X - a[0]) >= 0
    pts, nor, tint = [], [], []
    rough = q.random((160, 160))
    rx, ry = ((X + 14) / 1.6).astype(int), ((Y + 14) / 1.6).astype(int)
    chip = (rough[ry, rx] > 0.86) * -0.12 + (rough[ry + 40, rx] > 0.90) * 0.10
    for z, up in ((deep / 2, 1.0), (-deep / 2, -1.0)):
        pts.append(np.stack([X[ins], Y[ins], np.full(ins.sum(), z)], -1)); nor.append(np.tile([0, 0, up], (ins.sum(), 1)))
        tint.append(chip[ins] + (0.06 if up > 0 else -0.10))
    for i in range(8):
        a, b = corner[i], corner[(i + 1) % 8]
        L = np.linalg.norm(b - a); m = np.array([(b - a)[1], -(b - a)[0]]) / L
        T, Z = np.meshgrid(np.arange(0, L, 0.2), np.arange(-deep / 2, deep / 2, 0.2))
        P = a + (b - a) * (T.ravel() / L)[:, None]
        pts.append(np.column_stack([P, Z.ravel()])); nor.append(np.tile([m[0], m[1], 0], (T.size, 1)))
        tint.append((rough[(Z.ravel() * 2 + 90).astype(int), (T.ravel() * 0.8).astype(int) + i * 12] > 0.7) * -0.10)
    P, N, C = np.concatenate(pts) @ M.T, np.concatenate(nor) @ M.T, np.concatenate(tint)
    light = np.clip(0.26 + 0.66 * np.clip(N @ SUN, 0, 1) + C, 0, 0.999)
    return tones(splat(n, n, n / 2, n / 2, P[:, 0], P[:, 1], P[:, 2], light), STONE)


def shade(w):
    """The shadow of something overhead, `w` half wide: a flat patch whose edge breaks up."""
    n, m = w * 2 + 3, w + 3
    ys, xs = np.mgrid[0:m, 0:n]
    r = np.hypot((xs - n / 2 + 0.5) / w, (ys - m / 2 + 0.5) / (w / 2))
    q = np.random.default_rng(w)
    a = np.where(r < 0.72, 255, np.where(r + (np.kron(q.random((m // 2 + 1, n // 4 + 1)), np.ones((2, 4)))[:m, :n] - 0.5) * 0.24 < 1.0, 150, 0))
    out = np.zeros((m, n, 4), np.uint8); out[..., 3] = a
    return out


def bell(lean):
    """A bell `lean` degrees out of plumb, hung by the ring on its crown; its clapper hangs (or falls) straighter than it does."""
    w, h = 100, 96
    side = [(25, 0), (26.5, 1), (26, 3), (22.5, 7), (19.5, 13), (17.5, 22), (16.5, 32), (15.5, 40), (12.5, 46), (7, 50), (0.1, 51)]
    up = 57.0
    over = abs(lean) > 90
    ox, oy = 50, (62 if not over else 120)
    def marks(A, Z):
        out = 0.34 * ((np.abs(Z - 9.5) < 0.5) | (np.abs(Z - 34.0) < 0.5)) - 0.12 * ((np.abs(Z - 10.7) < 0.6) | (np.abs(Z - 35.2) < 0.6))
        # Letters of law round its waist.
        n = 22; u = A / (2 * math.pi) * n; i = np.floor(u).astype(int); fu, fz = u - np.floor(u), (Z - 17.0) / 11.0
        ok = (fz > 0) & (fz < 1) & (fu > 0.18) & (fu < 0.86)
        stem = fu < 0.42; bar = (np.abs(fz - np.array([0.9, 0.5, 0.12, 0.7])[i % 4]) < 0.13) | ((i % 3 == 0) & (np.abs(fz - 0.45) < 0.13))
        return out + 0.30 * (ok & (stem | bar))
    kw = dict(lean=lean, about=up)
    # The ring on the crown stays where it is: the bell swings round it.
    y0 = oy
    body_l = turned(w, h, ox, y0, side, 0.06, 22.0, 0.6, marks=marks, **kw)
    clap_lean = lean * 0.35 if not over else 180 + (lean - 180) * 0.3
    clap = tones(turned(w, h, ox, y0, [(0.1, -9), (4, -8), (5, -4.5), (3.5, -1.5), (1.6, 0), (1.5, 6), (1.4, 40)], 0, 20, lean=clap_lean, about=up), IRON)
    crown = tones(turned(w, h, ox, y0, [(4.6, 50), (5.6, 51.4), (4.6, 53), (2.0, 54), (2.0, 57), (4.5, 58), (5.4, 60), (4.4, 62), (2.0, 63)], 0, 18, **kw), BRONZE)
    body = tones(np.clip(body_l + 0.10, 0, 0.999) if over else body_l, BRONZE)
    img = np.where(body[..., 3:] > 0, body, crown)
    if over:
        # Mouth up: the clapper stands in the open mouth, over its inner wall and behind its near lip.
        lip = np.zeros((h, w), bool)
        mouth_y = y0 - (2 * up) * COS
        yy = np.arange(h)[:, None]
        in_front = yy > mouth_y + 7
        put = (clap[..., 3] > 0) & ~in_front
        img[put] = clap[put]
    else:
        put = (img[..., 3] == 0) & (clap[..., 3] > 0)
        img[put] = clap[put]
    return img


def stamp():
    """The great seal: a disc as broad as three paces, and the turned handle it is driven down by."""
    w, h = 152, 190
    side = [(66, 0), (69, 2), (69, 11), (64, 15), (40, 18), (17, 24), (11, 32), (9, 46), (12, 60), (9.5, 74), (8, 84), (13, 92), (17, 102), (15, 113), (8, 120), (0.1, 122)]
    return tones(turned(w, h, 76, 154, side, 0.07, 30.0, 0.55), BRONZE)


def paper(w, h, seed, curl=0, rules=()):
    """Parchment with a torn, browned edge."""
    q = np.random.default_rng(seed)
    ys, xs = np.mgrid[0:h, 0:w]
    def rough(n):
        r = q.integers(0, 3, n // 3 + 2).repeat(3)[:n]
        return r
    l, r_, t, b = rough(h), rough(h), rough(w), rough(w)
    edge = np.minimum(np.minimum(xs - l[ys] - 1, w - 2 - r_[ys] - xs), np.minimum(ys - t[xs] - 1, h - 2 - b[xs] - ys))
    cloud = np.kron(q.random((h // 7 + 2, w // 9 + 2)), np.ones((7, 9)))[:h, :w] * 0.6 + np.kron(q.random((h // 3 + 2, w // 4 + 2)), np.ones((3, 4)))[:h, :w] * 0.4
    L = 0.74 + (cloud - 0.5) * 0.16 - 0.30 * (edge < 1) - 0.14 * ((edge >= 1) & (edge < 3)) + 0.10 * (1 - (xs / w + ys / h) / 2)
    fleck = q.random((h, w)) > 0.985
    L = np.where(fleck, L - 0.18, L)
    if curl:
        for k in range(curl):
            L[k] = np.where(edge[k] >= 0, 0.93 - 0.10 * k, L[k]); L[h - 1 - k] = np.where(edge[h - 1 - k] >= 0, 0.30 + 0.10 * k, L[h - 1 - k])
    for y in rules:
        L[y, 6:w - 6] = np.minimum(L[y, 6:w - 6], 0.42)
    return tones(np.where(edge >= 0, np.clip(L, 0.02, 0.999), np.nan), PAPER)


def tag():
    """A strip of parchment: the left end, a middle that repeats, the right end, rolled a little at both ends."""
    w, h = 12 + 16 + 12, 19
    q = np.random.default_rng(7)
    ys, xs = np.mgrid[0:h, 0:w]
    L = 0.76 + (q.random((h, w)) > 0.93) * -0.10 - 0.16 * (ys > h - 5) + 0.10 * (ys < 4)
    there = (ys >= 1) & (ys < h - 1)
    for x, d in list(zip(range(0, 12), range(12))) + list(zip(range(w - 1, w - 13, -1), range(12))):
        # The rolls: a cylinder at each end, lit on its left.
        if d < 5:
            t = (d - 2) / 2.6 * (1 if x < w / 2 else -1)
            L[:, x] = 0.62 - 0.34 * t + (ys[:, x] < 3) * 0.08
            there[:, x] = (ys[:, x] >= (0 if 0 < d < 4 else 1)) & (ys[:, x] < h - (0 if 0 < d < 4 else 1))
        elif d == 5:
            L[:, x] = 0.34
    return tones(np.where(there, np.clip(L, 0.02, 0.999), np.nan), PAPER)


def wax(name):
    n = 15
    ys, xs = np.mgrid[0:n, 0:n]; x, y = xs - 7, ys - 7
    a = np.arctan2(y, x); r = np.hypot(x, y); rim = 5.6 + 0.7 * np.sin(a * 5 + 1) + 0.4 * np.sin(a * 3)
    L = np.where(r < 3.6, 0.52 - 0.05 * (x + y) * -0.4, 0.55 - 0.055 * (x + y))
    L = np.where((np.abs(r - 3.8) < 0.6), np.where(x + y < 0, 0.28, 0.80), L)
    for px, py in ((0, -2), (0, -1), (0, 0), (0, 1), (0, 2), (-1, -1), (1, -1), (-1, 2), (1, 2)):
        L[7 + py, 7 + px] = 0.22
    L[4, 4] = 0.97
    return tones(np.where(r < rim, np.clip(L, 0.02, 0.999), np.nan), WAX[name])


def stake(lean):
    """A surveyor's stake, its head bound with iron; `lean` degrees over, turned round its middle."""
    w = h = 27
    if not lean: w, h = 9, 24
    ox, oy, mid = w / 2, (20 if not lean else h / 2 + 9 * COS), 9.0
    kw = dict(lean=lean, about=mid) if lean else {}
    img = tones(turned(w, h, ox, oy, [(0.4, -2 if lean else 0), (1.7, 3), (1.7, 17)], 0.12, 10, 0.1, **kw), WOOD)
    cap = tones(turned(w, h, ox, oy, [(2.3, 15), (2.5, 16), (2.5, 18.5), (1.6, 19.6), (0.1, 20)], 0, 18, **kw), IRON)
    return np.where(cap[..., 3:] > 0, cap, img)


def main():
    cells, rows, x, y, tall = {}, [], 0, 0, 0
    def put(name, img):
        nonlocal x, y, tall
        h, w = img.shape[:2]
        if x + w > 640:
            x, y, tall = 0, y + tall + 1, 0
        cells.setdefault(name, []).append([x, y, w, h]); rows.append((x, y, img)); x += w + 1; tall = max(tall, h)
    put("stamp", stamp()); put("page", paper(128, 100, 3, 2, (33, 61, 89))); put("leaf", paper(48, 30, 5, 2)); put("tag", tag())
    for n in ("red", "gold", "grey"): put("wax", wax(n))
    put("stake", stake(0)); put("cuff", cuff())
    for d in range(0, 360, 45): put("stake_fly", stake(d + 0.01))
    for r in SHADES: put("shade", shade(r))
    for k in range(SLABS):
        for t in range(SLAB_TURNS): put("slab", slab(k, t))
    for d in SWING: put("bell", bell(d))
    for d in FALLEN_UP: put("bell_over", bell(d))
    for e in (False, True):
        for t in range(LINK_TURNS): put("link", link(t, e))
    H = y + tall + 1
    sheet = np.zeros((H, 640, 4), np.uint8)
    for px, py, img in rows: sheet[py:py + img.shape[0], px:px + img.shape[1]] = img
    im = Image.fromarray(sheet, "RGBA"); im.save(os.path.join(ROOT, "assets", "fx", "decree.png"))
    json.dump({"cells": cells, "shades": SHADES, "link_turns": LINK_TURNS, "slab_turns": SLAB_TURNS}, open(os.path.join(ROOT, "assets", "fx", "decree.json"), "w", newline="\n"))
    if "--look" in sys.argv:
        bg = Image.new("RGBA", im.size, (150, 142, 128, 255)); bg.alpha_composite(im)
        bg.convert("RGB").resize((im.width * 2, im.height * 2), 0).save(sys.argv[sys.argv.index("--look") + 1])
    print("decree.png", im.size)


main()
