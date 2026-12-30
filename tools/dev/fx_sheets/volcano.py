"""Bakes the volcano of Cinderfall Barrage (src/fx/set2/cinderfall_barrage.gd): assets/fx/volcano.png and volcano.json, and its burning boulders.

The mountain is land: a cone with ribs and gullies, a broken crater, lava that finds its own way down the gullies; seen from the game's camera
(orthographic, 30 degrees up, 2:1 ground), the sun from the upper left. RISES pictures of it growing, then FLOWS of it standing while the lava runs.
Each picture comes twice: the rock (all of it), and the lava alone, so the shader can let it glow by night and cool as it sinks.
Run: python tools/dev/fx_sheets/volcano.py [--look out.png]"""
import json, math, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
N = 420
WIDE, TALL = 262, 1.75  # the foot's breadth in px, the height against it
W, H, BASE = 276, 300, 232  # a picture's size, and the row of the foot's middle
RISES, FLOWS = 12, 8
ROCK = np.array([[0.075, 0.065, 0.075], [0.125, 0.108, 0.115], [0.185, 0.160, 0.160], [0.255, 0.222, 0.212], [0.335, 0.292, 0.270], [0.425, 0.372, 0.335]])
FIRE = np.array([[0.36, 0.08, 0.04], [0.62, 0.17, 0.04], [0.88, 0.34, 0.06], [0.98, 0.56, 0.13], [1.0, 0.78, 0.34], [1.0, 0.95, 0.72]])
BOULDERS, TURNS = [9, 12, 15], 8
SLABS = 10  # shapes of broken ground heaved up


def noise(rng, n, cell):
    g = rng.random((int(n / cell) + 3,) * 2); t = np.arange(n) / cell; i = t.astype(int); f = t - i; f = f * f * (3 - 2 * f)
    a = g[np.ix_(i, i)] * (1 - f) + g[np.ix_(i, i + 1)] * f; b = g[np.ix_(i + 1, i)] * (1 - f) + g[np.ix_(i + 1, i + 1)] * f
    return a * (1 - f)[:, None] + b * f[:, None]


def mean(a, k):
    q = np.cumsum(np.cumsum(np.pad(a, k, mode="edge"), 0), 1)
    return ((q[2 * k:, 2 * k:] - q[:-2 * k, 2 * k:] - q[2 * k:, :-2 * k] + q[:-2 * k, :-2 * k]) / (4 * k * k))[:N, :N]


def mountain(seed=3):
    """Its height, the lava (how hot, and how far down its stream) and the crater's pool, on a square of land."""
    rng = np.random.default_rng(seed); c = (np.arange(N) + 0.5) / N * 2 - 1; X, Y = np.meshgrid(c, c)
    bend = lambda: (noise(rng, N, 60) - 0.5) * 0.16 + (noise(rng, N, 24) - 0.5) * 0.07
    x, y = X + bend(), Y + bend(); r = np.hypot(x, y); a = np.arctan2(y, x)
    side = lambda q: 0.30 * q + 0.70 * q ** 1.9  # steep at the top, spreading at the foot
    h = side(np.clip(1 - r / 0.94, 0, 1)); ribs = np.zeros_like(h)
    for m, amp in ((9, 0.075), (17, 0.040), (31, 0.020)):
        ribs += amp * (np.abs(np.sin(a * m + rng.uniform(0, 6.28) + 4.4 * (noise(rng, N, 34) - 0.5) + r * 3)) * 2 - 1)
    h += ribs * np.clip(r * 2.6 - 0.25, 0, 1) * np.clip((0.97 - r) * 2.4, 0, 1)
    h += ((noise(rng, N, 9) - 0.5) * 0.030 + (noise(rng, N, 4.2) - 0.5) * 0.016) * np.clip((0.97 - r) * 4, 0, 1)
    rim = 0.185 * (1 + 0.16 * np.sin(a * 3 + 1.0) + 0.10 * np.sin(a * 5 + 2.0)); lip = side(1 - rim / 0.94)
    h = np.where(r < rim, np.minimum(h, lip - 0.34 * np.sqrt(np.clip(1 - r / rim, 0, 1)) + 0.02), h)
    pool = (r < rim * 0.72) & (h < lip - 0.16)
    h = np.where(pool, lip - 0.17, h); h = np.where(r > 0.985, 0, np.maximum(h, 0))
    lava, way = np.zeros((N, N)), np.zeros((N, N)); gy, gx = np.gradient(h, 2 / N)
    for s, (a0, L) in enumerate(zip((0.35, 1.0, 1.62, 2.25, 2.95, 0.72, 1.9, 4.2, 5.6), (0.70, 0.45, 0.78, 0.5, 0.62, 0.30, 0.34, 0.4, 0.4))):
        px, py = math.cos(a0) * 0.2, math.sin(a0) * 0.2; vx, vy = math.cos(a0), math.sin(a0); go = 0
        while go < L:
            i, j = int((py + 1) / 2 * N), int((px + 1) / 2 * N)
            if not (0 <= i < N and 0 <= j < N):
                break
            q = 1 - go / L; w = (0.013 + 0.020 * q) * (0.8 + 0.5 * math.sin(go * 38 + s)); R = int(w * N / 2) + 2
            yy, xx = np.mgrid[max(i - R, 0):min(i + R + 1, N), max(j - R, 0):min(j + R + 1, N)]
            v = np.clip(1.15 - np.hypot(xx - j, yy - i) / (w * N / 2), 0, 1) * (0.45 + 0.55 * q)
            way[yy, xx] = np.where(v > lava[yy, xx], go + s * 0.37, way[yy, xx]); lava[yy, xx] = np.maximum(lava[yy, xx], v)
            g = np.array([-gx[i, j], -gy[i, j]]); g /= np.hypot(*g) + 1e-6
            vx, vy = 0.80 * vx + 0.20 * g[0], 0.80 * vy + 0.20 * g[1]; m = math.hypot(vx, vy) + 1e-6; vx /= m; vy /= m
            px += vx * 2 / N; py += vy * 2 / N; go += 2 / N
    return h, np.where(pool, 1.0, lava), way, pool


GRAIN = [noise(np.random.default_rng(5 + k), N, c) - 0.5 for k, c in enumerate((5, 22, 16, 7))]
AXIS = (np.arange(N) + 0.5) / N * 2 - 1


def picture(h, lava, way, pool, grown, flow):
    """The mountain `grown` (0-1) of its height; `flow` (0-1): where in the lava's loop. The rock's picture, the lava's."""
    SX, DP = np.meshgrid(AXIS, AXIS); hh = h * grown * TALL * (0.6 + 0.4 * grown)
    gy, gx = np.gradient(hh, 2 / N); n = np.dstack([-gx, -gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    sun = np.array([-0.62, -0.10, 0.55]); sun /= np.linalg.norm(sun)
    lit = 0.40 + 0.66 * (n * sun).sum(2) - 0.34 * np.clip((mean(hh, 9) - hh) * 13, -0.5, 1) + 0.16 * GRAIN[0] + 0.14 * GRAIN[1]
    # The lava runs: brighter surges pass down each stream, a crust between them; the pool seethes.
    surge = 0.78 + 0.30 * np.sin((way * 9.0 - flow) * math.tau) + GRAIN[3] * 0.35
    seethe = 0.62 + 0.55 * (np.sin((GRAIN[2] * 3.0 + flow) * math.tau) * 0.5 + 0.5) + GRAIN[3] * 0.4
    hot = lava * np.where(pool, seethe, surge) * min(1.0, grown * 1.3)
    warm = np.maximum.reduce([mean(hot, k) * g for k, g in ((3, 0.9), (7, 0.8), (13, 0.6))])
    tone = np.clip((lit * 6).astype(int), 0, 5); rock = ROCK[tone] + np.array([0.55, 0.16, 0.02]) * (np.clip(warm, 0, 0.55) * 0.62)[..., None]
    wide = WIDE * (0.50 + 0.50 * grown ** 0.6)  # it shoulders the ground aside as it comes
    X = np.round(W / 2 + SX * wide * 0.5).astype(int)
    Y = np.round(BASE + DP * wide * 0.25 - hh * WIDE * 0.433).astype(int)
    inside = (np.hypot(SX, DP) < 0.985) & (h > 0.004) & (X >= 0) & (X < W)
    img, emi = np.zeros((H, W, 4)), np.zeros((H, W, 4)); flame = FIRE[np.clip((hot * 5.6).astype(int), 0, 5)]
    for row in range(N):  # near over far; each step of land fills the px down to the next
        cols = np.nonzero(inside[row])[0]; below = Y[min(row + 1, N - 1)]
        x, y0, y1 = X[row, cols], Y[row, cols], below[cols]; top, end = np.minimum(y0, y1), np.maximum(y0, y1); is_hot = hot[row, cols] > 0.16
        for k in range(int((end - top).max(initial=-1)) + 1):
            m = (top + k <= end) & (top + k >= 0) & (top + k < H); yy, xx = (top + k)[m], x[m]
            img[yy, xx, :3] = rock[row, cols][m]; img[yy, xx, 3] = 1
            emi[yy, xx, :3] = flame[row, cols][m]; emi[yy, xx, 3] = is_hot[m]
    return img, emi


def boulder(r, turn):
    """A burning rock `r` px in half its breadth: facets lit by its own fire from behind (it flies to the right), glowing seams."""
    n = 2 * r + 5; ys, xs = np.mgrid[0:n, 0:n]; c = n // 2; a = math.tau * turn / TURNS; rng = np.random.default_rng(60 + r)
    x, y = (xs - c) / r, (ys - c) / r; u, v = x * math.cos(a) + y * math.sin(a), -x * math.sin(a) + y * math.cos(a)
    ang = np.arctan2(v, u); shape = 0.92 + sum(rng.uniform(0.015, 0.05) * np.sin(ang * k + rng.uniform(0, 6)) for k in (2, 3, 5, 7))
    d = np.hypot(x, y) / shape; pts = rng.uniform(-1, 1, (9, 2)); q = np.hypot(u[..., None] - pts[:, 0], v[..., None] - pts[:, 1])
    near = np.argsort(q, axis=2)[..., 0]; s = np.sort(q, axis=2); seam = s[..., 1] - s[..., 0]
    facet = np.random.default_rng(9).uniform(-0.18, 0.18, 9)[near]
    lit = 0.45 + facet - 0.34 * x - 0.22 * y; out = np.zeros((n, n, 4))
    out[..., :3] = ROCK[np.clip((lit * 5).astype(int), 0, 4)] * np.array([1.12, 0.92, 0.84]); out[..., 3] = d < 1
    m = (seam < 0.95 / r) & (d < 0.98); out[m, :3] = FIRE[np.clip(((0.70 - 0.45 * d - 0.40 * x) * 6).astype(int), 0, 4)][m]
    rim = (d > 1 - 1.2 / r) & (d < 1) & (x < -0.35); out[rim, :3] = FIRE[2]
    return out


def slab(k):
    """A slab of the ground broken loose and heaved up on end: the paving still on its upper side, raw rock below, its foot glowing."""
    rng = np.random.default_rng(80 + k); w, h = 26, 46; ys, xs = np.mgrid[0:h, 0:w]; out = np.zeros((h, w, 4))
    tall, wide, lean = rng.uniform(24, 41), rng.uniform(6.5, 10), rng.uniform(-0.22, 0.22); up = (h - 3 - ys) / tall
    rag = np.interp(up[:, 0], np.linspace(-0.2, 1.3, 16), rng.uniform(-0.9, 0.9, 16))[:, None]
    mid = w / 2 + lean * (h - 3 - ys); left, right = mid - wide * (1 - 0.35 * up) + rag, mid + wide * (1 - 0.42 * up) - rag[::-1]
    crest = 1.0 - np.abs((xs - mid) / wide - rng.uniform(-0.4, 0.4)) * rng.uniform(0.25, 0.5) + 0.03 * np.sin(xs * 0.9 + k)
    body = (xs >= left) & (xs <= right) & (up <= crest) & (up >= -0.04 + 0.03 * np.abs(xs - mid) / wide)
    fold = mid + rng.uniform(-0.1, 0.45) * wide + rag * 0.8  # where the lit face turns into the shaded side
    tone = np.where(xs < fold, 3.6, 1.7) + np.where(np.sin(up * tall * 0.75 + (xs - mid) * 0.35 + k) > 0.72, -1.0, 0) + (rng.random((h, w)) > 0.86) * 0.8
    tone = np.where((crest - up) * tall < 3.0, 5.0 - (xs >= fold) * 1.4, tone); tone = np.where(np.abs(xs - fold) < 0.8, tone + 0.7, tone)
    out[..., :3] = ROCK[np.clip(tone, 0, 5).astype(int)] * np.array([1.0, 0.95, 0.90]) + np.array([0.55, 0.15, 0.01]) * (np.floor(np.clip(0.22 - up, 0, 0.22) * 18) / 5)[..., None]
    out[..., 3] = body
    return out


def bake():
    land = mountain(); shots = [picture(*land, (i + 1) / RISES, 0.0) for i in range(RISES)] + [picture(*land, 1.0, i / FLOWS) for i in range(1, FLOWS)]
    used = np.maximum.reduce([s[0][..., 3] for s in shots]); ys, xs = np.nonzero(used); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    w, h = int(x1 - x0), int(y1 - y0); across = 7; rows = math.ceil(len(shots) / across)
    stones = [[boulder(r, t) for t in range(TURNS)] for r in BOULDERS]; tall = max(s.shape[0] for row in stones for s in row)
    sheet = np.zeros((rows * h * 2 + tall + 46, across * w, 4))
    for i, (rock, lava) in enumerate(shots):
        x, y = i % across * w, i // across * h
        sheet[y:y + h, x:x + w] = rock[y0:y1, x0:x1]; sheet[rows * h + y:rows * h + y + h, x:x + w] = lava[y0:y1, x0:x1]
    at, x = [], 0
    for row in stones:
        n = row[0].shape[0]; at.append([x, rows * h * 2, n])
        for s in row:
            sheet[rows * h * 2:rows * h * 2 + n, x:x + n] = s; x += n
    for k in range(SLABS):
        sheet[-46:, k * 26:k * 26 + 26] = slab(k)
    # Where the crater's mouth is, from the foot, for what it throws out.
    lava = shots[RISES - 1][1][..., 3] > 0; mouth = np.nonzero(lava.any(axis=1))[0][0]
    info = {"cell": [w, h], "across": across, "rises": RISES, "flows": FLOWS, "lava_down": rows * h, "foot": [W // 2 - int(x0), BASE - int(y0)],
        "mouth": int(mouth) - BASE + 9, "boulders": at, "sizes": BOULDERS, "turns": TURNS,
        "slabs": [0, sheet.shape[0] - 46, 26, 46, SLABS]}
    return Image.fromarray(np.uint8(np.clip(sheet, 0, 1) * 255 + 0.5), "RGBA"), info


if __name__ == "__main__":
    img, info = bake(); out = os.path.join(ROOT, "assets", "fx")
    img.save(os.path.join(out, "volcano.png"), optimize=True)
    with open(os.path.join(out, "volcano.json"), "w", newline="\n") as f:
        json.dump(info, f, separators=(",", ":")); f.write("\n")
    print(img.size, os.path.getsize(os.path.join(out, "volcano.png")) // 1024, "KB", info)
    if "--look" in sys.argv:
        w, h = info["cell"]; back = Image.new("RGB", (w * 4, h + 86), (120, 112, 98))
        for k, i in enumerate((2, 6, 11, 14)):
            for down in (0, info["lava_down"]):
                p = img.crop((i % 7 * w, i // 7 * h + down, i % 7 * w + w, i // 7 * h + down + h)); back.paste(p, (k * w, 0), p)
        s = img.crop((0, info["boulders"][0][1], back.width, img.height)); back.paste(s, (0, h + 2), s)
        back.resize((back.width * 2, back.height * 2), Image.NEAREST).save(sys.argv[sys.argv.index("--look") + 1])
