"""Bakes the sheet every puff and flying piece is drawn from (src/fx/puff_art.gd): assets/fx/puffs.png and puffs.json.

Puffs: billows of round lobes lit from the upper left, in every radius of RADII, VARIANTS shapes, and STAGES of breaking up
(whole, frayed, holed, wisps), and each once more with only its lit side. Flames: tongues, hot in the middle, redder at the edge. Pieces: stones, beams, tiles
and shards of ice, in SIZES and TURNS. All in grey (flames: near it), so the particle's own colour tints them.
Run: python tools/dev/fx_sheets/puffs.py [--look out.png]"""
import json, math, os, sys
import numpy as np
from PIL import Image

RADII = list(range(2, 17)) + [18, 20, 23, 26, 30, 35, 40]
VARIANTS, STAGES = 4, 4
SIZES = [2, 3, 4, 5, 6, 7, 9]
TURNS = 8
KINDS = ["stone", "beam", "tile", "shard"]
WIDE = 1408
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
LIGHT = np.array([-0.55, -0.70, 0.46]); LIGHT /= np.linalg.norm(LIGHT)
TONES = np.array([0.62, 0.75, 0.88, 1.00, 1.10])


def noise(rng, n, cells):
    """Smooth value noise over an n x n square, 0 to 1."""
    g = rng.random((cells + 2, cells + 2))
    t = np.linspace(0, cells, n, endpoint=False)
    i = t.astype(int); f = t - i; f = f * f * (3 - 2 * f)
    a = g[np.ix_(i, i)] * (1 - f)[None, :] + g[np.ix_(i, i + 1)] * f[None, :]
    b = g[np.ix_(i + 1, i)] * (1 - f)[None, :] + g[np.ix_(i + 1, i + 1)] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]


def lobes_of(variant, size):
    rng = np.random.default_rng(100 + variant)
    out = [(0.0, 0.08, 0.60, 0.10)]
    n = 6
    for i in range(n):
        a = math.tau * (i + rng.uniform(-0.28, 0.28)) / n + variant * 0.7
        d = rng.uniform(0.42, 0.56)
        r = rng.uniform(0.30, 0.46)
        out.append((math.cos(a) * d, math.sin(a) * d * 0.88, r, rng.uniform(-0.05, 0.22)))
    if size >= 9:  # smaller billows on the big ones, where there is room to see them
        for i in range(7 if size < 18 else 13):
            a = rng.uniform(0, math.tau); d = math.sqrt(rng.uniform(0.02, 0.62))
            out.append((math.cos(a) * d, math.sin(a) * d * 0.9, rng.uniform(0.15, 0.26), 0.62 * math.sqrt(max(0.0, 1 - d * d)) + rng.uniform(0.0, 0.14)))
    return out


def puff(r, variant, stage, lit_only=False):
    n = 2 * r + 5
    c = n // 2
    ys, xs = np.mgrid[0:n, 0:n]
    x = (xs - c) / r; y = (ys - c) / r
    best = np.full((n, n), -9.0); second = best.copy(); nx = np.zeros((n, n)); ny = nx.copy(); nz = nx.copy()
    spread = 1.0 + 0.07 * stage
    for (lx, ly, lr, lz) in lobes_of(variant, r):
        dx, dy = x - lx * spread, y - ly * spread
        d2 = lr * lr - dx * dx - dy * dy
        z = np.where(d2 > 0, np.sqrt(np.maximum(d2, 0)) + lz, -9.0)
        win = z > best
        second = np.where(win, best, np.maximum(second, z))
        best = np.where(win, z, best)
        nx = np.where(win, dx / lr, nx); ny = np.where(win, dy / lr, ny)
        nz = np.where(win, np.sqrt(np.maximum(d2, 0)) / lr, nz)
    inside = best > -5
    big = np.sqrt(np.maximum(1.1 - x * x - y * y, 0.02))
    lit = 0.44 * (nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]) + 0.56 * (x * LIGHT[0] + y * LIGHT[1] + big * LIGHT[2])
    if r >= 5:
        lit = np.where((best - second < 0.05) & (second > -5), lit - 0.06, lit)  # the crease between two lobes
    rng = np.random.default_rng(7 * variant + 3)
    grain = noise(rng, n, max(2, min(9, r // 2 + 1)))
    lit = lit + (grain - 0.5) * 0.30
    body = np.clip(best, 0, 1)
    keep = 0.62 * body + 0.62 * noise(np.random.default_rng(31 * variant + 11), n, max(2, min(8, r // 2 + 1)))
    if r >= 5:  # never a clean edge
        keep = keep + 0.10 * (np.random.default_rng(variant).random((n, n)) - 0.5)
    level = [0.17 if r >= 5 else 0.0, 0.42, 0.56, 0.70][stage]
    while stage and (inside & (keep > level)).sum() < 0.05 * inside.sum() + 1:
        level -= 0.02  # some wisp is always left
    inside &= keep > level
    tone = np.digitize(lit, [-0.04, 0.24, 0.54, 0.84])
    out = np.zeros((n, n, 4))
    out[..., :3] = TONES[tone][..., None]
    out[..., 3] = inside & (tone >= 2) if lit_only else inside
    return out


def lit(r, variant, stage):
    """Only what the light falls on: laid over a whole cloud's bodies, it joins them into one mass."""
    return puff(r, variant, stage, True)


def flame(r, variant, stage):
    """Tongues of fire rising from a round foot."""
    n = 2 * r + 5
    c = n // 2
    ys, xs = np.mgrid[0:n, 0:n]
    x = (xs - c) / r; y = (ys - c) / r
    rng = np.random.default_rng(500 + variant)
    heat = np.zeros((n, n))
    for i in range(4):
        fx = [-0.42, 0.02, 0.40, -0.12][i] + rng.uniform(-0.1, 0.1)
        top = [-0.55, -1.02, -0.72, -0.85][(i + variant) % 4] - 0.06 * stage
        foot = 0.62 + rng.uniform(-0.08, 0.1)
        w = [0.36, 0.46, 0.36, 0.40][i] * (1 - 0.13 * stage)
        t = np.clip((foot - y) / (foot - top), 0, 1.0001)
        lean = fx + 0.16 * np.sin(t * 3.0 + variant * 1.7 + i) * t
        half = w * np.sqrt(np.clip(1 - t, 0, 1)) * (0.55 + 0.9 * np.clip(t * 2.2, 0, 1) * (1 - t))+ 1e-6
        h = np.where((y <= foot) & (y >= top), 1 - np.abs(x - lean) / half, -1)
        heat = np.maximum(heat, h * (0.62 + 0.5 * (1 - t)))
    foot_ball = 1 - np.sqrt((x / 0.62) ** 2 + ((y - 0.38) / 0.46) ** 2)
    heat = np.maximum(heat, foot_ball * 1.25)
    if stage:
        heat = heat - noise(np.random.default_rng(900 + variant), n, max(2, min(7, r // 2 + 1))) * 0.2 * stage
    tone = np.digitize(heat, [0.16, 0.42, 0.74])
    cols = np.array([[0.94, 0.66, 0.50], [1.0, 0.86, 0.70], [1.05, 0.98, 0.80], [1.12, 1.08, 0.86]])
    out = np.zeros((n, n, 4))
    out[..., :3] = cols[tone]
    out[..., 3] = heat > (0.02 if r > 3 else -0.05 + 0.05)
    return out


def poly_mask(n, pts, up=4):
    from PIL import ImageDraw
    i = Image.new("L", (n * up, n * up)); ImageDraw.Draw(i).polygon([(px * up, py * up) for px, py in pts], fill=255)
    return np.asarray(i.resize((n, n), Image.BOX)) > 120


def piece(kind, s, turn):
    n = 2 * s + 7
    c = n / 2.0
    a = math.tau * turn / TURNS
    out = np.zeros((n, n, 4))
    rng = np.random.default_rng(1000 + KINDS.index(kind) * 97 + (turn % 4) * 13)

    def put(mask, tone):
        out[mask, :3] = tone; out[mask, 3] = 1

    if kind == "stone":  # a broken block: a lit top, a front in the light and an end in the shade
        k = 5 + turn % 2
        ang = [a + math.tau * i / k + rng.uniform(-0.3, 0.3) for i in range(k)]
        rr = [s * rng.uniform(0.78, 1.05) for _ in ang]
        body = [(c + math.cos(t) * q, c + math.sin(t) * q * 0.86) for t, q in zip(ang, rr)]
        put(poly_mask(n, body), 0.72)
        top = [(c + (px - c) * 0.74 - s * 0.10, c + (py - c) * 0.58 - s * 0.32) for px, py in body]
        ys, xs = np.mgrid[0:n, 0:n]
        m = out[..., 3] > 0
        out[m & (xs + 0.5 > c + s * 0.18 + (ys - c) * 0.22), :3] = 0.52
        put(poly_mask(n, top) & m, 1.06)
    elif kind == "beam":
        half, thick = s * 1.25, max(1.0, s * 0.30)
        d = np.array([math.cos(a / 2), math.sin(a / 2)]); q = np.array([-d[1], d[0]])
        ys, xs = np.mgrid[0:n, 0:n]
        u = (xs + 0.5 - c) * d[0] + (ys + 0.5 - c) * d[1]; v = (xs + 0.5 - c) * q[0] + (ys + 0.5 - c) * q[1]
        ends = half - np.abs(np.sin(v * 2.1 + turn)) * s * 0.35  # splintered ends
        m = (np.abs(u) <= ends) & (np.abs(v) <= thick)
        put(m, 0.80)
        side = q[0] * LIGHT[0] + q[1] * LIGHT[1]
        put(m & (v * np.sign(side) > thick - 1.05), 1.10)
        put(m & (v * np.sign(side) < -thick + 1.05) & (thick > 1.1), 0.55)
    elif kind == "tile":
        w, h = s * 0.82, s * 0.62 * (0.45 + 0.55 * abs(math.cos(a)))
        d = np.array([math.cos(a * 0.5 + 0.3), math.sin(a * 0.5 + 0.3)]); q = np.array([-d[1], d[0]])
        pts = [(c + d[0] * w * i + q[0] * h * j, c + d[1] * w * i + q[1] * h * j) for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]]
        m = poly_mask(n, pts)
        put(m, 0.92)
        put(m & ~np.roll(m, -1, axis=0), 0.56)
        put(m & ~np.roll(m, 1, axis=0), 1.12)
    else:  # shard
        L = s * 1.35
        d = np.array([math.cos(a / 2 + 0.4), math.sin(a / 2 + 0.4)]); q = np.array([-d[1], d[0]])
        w = max(1.1, s * 0.42)
        tip, tail = (c + d[0] * L, c + d[1] * L), (c - d[0] * L * 0.8, c - d[1] * L * 0.8)
        l, r_ = (c + q[0] * w, c + q[1] * w), (c - q[0] * w, c - q[1] * w)
        put(poly_mask(n, [tip, l, tail, r_]), 0.80)
        lit = l if q[0] * LIGHT[0] + q[1] * LIGHT[1] > 0 else r_
        put(poly_mask(n, [tip, lit, tail]) & (out[..., 3] > 0), 1.12)
    return out


def bake():
    rows = []
    for make in (puff, flame, lit):
        for r in RADII:
            rows.append([make(r, v, st) for v in range(VARIANTS) for st in range(STAGES)])
    for kind in KINDS:
        for s in SIZES:
            rows.append([piece(kind, s, t) for t in range(TURNS)])
    # Each row's cells share one size; rows are packed side by side in bands as they fit.
    at, bands, x, y, tall = [], [], 0, 0, 0
    for row in rows:
        n = row[0].shape[0]; w = (n + 1) * len(row)
        if x + w > WIDE:
            x, y, tall = 0, y + tall + 1, 0
        at.append([x, y, n]); x += w; tall = max(tall, n)
    sheet = np.zeros((y + tall, WIDE, 4))
    for (x0, y0, n), row in zip(at, rows):
        for i, cell in enumerate(row):
            sheet[y0:y0 + n, x0 + i * (n + 1):x0 + i * (n + 1) + n] = cell
    # Tones above 1 need room: the sheet holds them at 0.8, and PuffArt.GAIN gives it back.
    rgb = np.clip(sheet[..., :3] * 0.8 * 255 + 0.5, 0, 255); a = sheet[..., 3:] * 255
    img = Image.fromarray(np.concatenate([rgb * (a > 0), a], axis=2).astype(np.uint8), "RGBA")
    k = len(RADII)
    places = {"radii": RADII, "variants": VARIANTS, "stages": STAGES, "sizes": SIZES, "turns": TURNS, "kinds": KINDS,
              "puffs": at[:k], "flames": at[k:2 * k], "lit": at[2 * k:3 * k], "pieces": at[3 * k:]}
    return img, places


if __name__ == "__main__":
    img, places = bake()
    img.save(os.path.join(ROOT, "assets/fx/puffs.png"), optimize=True)
    with open(os.path.join(ROOT, "assets/fx/puffs.json"), "w", newline="\n") as f:
        f.write(json.dumps(places) + "\n")
    print(img.size, os.path.getsize(os.path.join(ROOT, "assets/fx/puffs.png")))
    if "--look" in sys.argv:
        def tint(cell, col, k):
            c = cell.copy(); c[..., :3] = np.clip(c[..., :3] * np.array(col), 0, 255); c[..., 3] *= 255
            return Image.fromarray(c.astype(np.uint8), "RGBA").resize((cell.shape[1] * k, cell.shape[0] * k), 0)
        L = Image.new("RGBA", (1900, 1130), (146, 132, 110, 255))
        y = 8
        for r, col in ((4, (178, 160, 136)), (7, (178, 160, 136)), (11, (150, 138, 124)), (16, (84, 74, 70))):
            x = 8
            for v in range(4):
                for st in range(4):
                    i = tint(puff(r, v, st), col, 3 if r < 16 else 3); L.alpha_composite(i, (x, y)); x += i.width + 4
            y += i.height + 6
        for r, col in ((3, (255, 193, 74)), (6, (255, 138, 40)), (10, (255, 160, 60))):
            x = 8
            for v in range(4):
                for st in range(4):
                    i = tint(flame(r, v, st), col, 3); L.alpha_composite(i, (x, y)); x += i.width + 4
            y += i.height + 6
        for kind, col in (("stone", (168, 156, 140)), ("beam", (122, 84, 52)), ("tile", (176, 74, 48)), ("shard", (150, 205, 240))):
            x = 8
            for s in (2, 4, 6, 9):
                for t in range(8):
                    i = tint(piece(kind, s, t), col, 3); L.alpha_composite(i, (x, y)); x += i.width + 2
                    if x > 1820: break
            y += 74
        L.convert("RGB").save(sys.argv[sys.argv.index("--look") + 1])
