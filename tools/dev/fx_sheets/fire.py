"""Bakes the sheet fire is drawn from (src/fx/fire_art.gd): assets/fx/fire.png and fire.json.

Blasts: burning gas thrown out of the ground in lobes; white-hot, it rolls up, cools into dark smoke lit from the upper left and by its own fire,
and tears apart. Flames: tongues that lick, a loop. Soot: what a blast leaves on the ground, hot, cooling and cold.
Every picture is in whole art pixels and a few hard tones, trimmed; the json holds where it lies and how far it stands from its foot.
Run: python tools/dev/fx_sheets/fire.py [--look out.png]"""
import json, math, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
WIDE = 2048
LIGHT = np.array([-0.55, -0.70, 0.46]); LIGHT /= np.linalg.norm(LIGHT)
# Soot-dark to white-hot: the tones of the Light of Solaris (solar_beam.gdshader) from the third on. The town's grade keeps the bright ones white-hot by night.
FIRE = np.array([[0.20, 0.09, 0.06], [0.43, 0.12, 0.04], [0.70, 0.20, 0.04], [0.89, 0.36, 0.06], [0.98, 0.55, 0.12], [1.0, 0.73, 0.26], [1.0, 0.87, 0.50], [1.0, 0.98, 0.86]])
SMOKE = np.array([[0.105, 0.095, 0.10], [0.155, 0.14, 0.14], [0.215, 0.195, 0.19], [0.285, 0.26, 0.245], [0.36, 0.33, 0.305]])
BLASTS = [(9, 3), (13, 3), (19, 3), (27, 3), (38, 3), (52, 2)]  # half width in px, how many shapes
BLAST_FRAMES, BLAST_FPS = 16, 15.0
FLAMES = [(10, 3), (15, 3), (22, 3), (32, 3), (46, 2)]  # height in px, how many shapes
FLAME_FRAMES = 10
SOOTS = [(14, 3), (22, 3), (34, 3), (52, 3), (80, 2)]  # half width in px, how many shapes
SOOT_STAGES = 4


def noise(rng, h, w, cell, loop=False):
    """Smooth value noise, 0 to 1; with `loop` the rows run round."""
    gh, gw = max(1, round(h / cell)) if loop else int(h / cell) + 3, int(w / cell) + 3
    g = rng.random((gh, gw)); y = np.arange(h) * (gh / h if loop else 1 / cell); x = np.arange(w) / cell
    i, j = y.astype(int), x.astype(int); fy, fx = y - i, x - j
    fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
    i0, i1 = (i % gh, (i + 1) % gh) if loop else (i, i + 1)
    a = g[np.ix_(i0, j)] * (1 - fx) + g[np.ix_(i0, j + 1)] * fx
    b = g[np.ix_(i1, j)] * (1 - fx) + g[np.ix_(i1, j + 1)] * fx
    return a * (1 - fy)[:, None] + b * fy[:, None]


def blast(S, variant):
    """The frames of one blast `S` px half wide, and its foot (the point on the ground under it)."""
    rng = np.random.default_rng(40 + variant * 7 + S)
    W, H = int(S * 3.4) | 1, int(S * 4.2); cx, gy = W // 2, H - int(S * 0.72)
    lobes = []
    for i in range(22 if S < 16 else 34 if S < 30 else 48):
        a, el, sp = rng.uniform(0, math.tau), rng.uniform(0.05, 1.0) ** 0.8 * math.pi / 2, rng.uniform(0.55, 1.0)
        lobes.append(dict(d=np.array([math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)]) * sp,
            r=rng.uniform(0.20, 0.40) * (1.25 - 0.4 * sp) * (1.18 if S < 16 else 1.0), heat=rng.uniform(0.82, 1.12) - 0.22 * sp + 0.15 * (1 - math.sin(el)),
            lag=rng.uniform(0, 0.03), cool=rng.uniform(0.75, 1.35), up=rng.uniform(0.6, 1.25)))
    grain = [noise(np.random.default_rng(variant * 9 + k + S), H * 3, W, max(2.0, S * c)) for k, c in enumerate((0.16, 0.075))]
    ys, xs = np.mgrid[0:H, 0:W]
    out = []
    for f in range(BLAST_FRAMES):
        t = (f + 0.5) / BLAST_FPS
        zb = np.full((H, W), -1e9); sec = zb.copy(); heat, nx, ny, nz = (np.zeros((H, W)) for _ in range(4))
        for o in lobes:
            tt = max(t - o["lag"], 0.0)
            grow = 1 - math.exp(-tt * 9.0)  # thrown out hard, stopped by the air
            rise = o["up"] * (0.10 * tt + 0.62 * tt * tt / (1 + 0.8 * tt))  # then the hot gas climbs
            p = o["d"] * S * 0.86 * grow
            X, Y, Z = p[0] * (1 + 0.25 * rise), p[1], p[2] * 0.9 + rise * S * 1.05
            r = S * o["r"] * (0.35 + 0.75 * grow + 0.42 * tt)
            sx, sy, depth = cx + X, gy + Y * 0.5 - Z * 0.866, Y * 0.866 + Z * 0.5
            x0, x1, y0, y1 = int(max(sx - r - 1, 0)), int(min(sx + r + 2, W)), int(max(sy - r - 1, 0)), int(min(sy + r + 2, H))
            if x1 <= x0 or y1 <= y0:
                continue
            xx, yy = xs[y0:y1, x0:x1] - sx, ys[y0:y1, x0:x1] - sy
            d2 = r * r - xx * xx - yy * yy; h = np.sqrt(np.maximum(d2, 0)); z = np.where(d2 > 0, h + depth, -1e9)
            zs, se = zb[y0:y1, x0:x1], sec[y0:y1, x0:x1]; win = z > zs
            se[:] = np.where(win, zs, np.maximum(se, z)); zs[:] = np.where(win, z, zs)
            for A, v in ((nx, xx / r), (ny, yy / r), (nz, h / r), (heat, np.full(xx.shape, o["heat"] * math.exp(-tt * 2.15 * o["cool"]) * 1.18))):
                q = A[y0:y1, x0:x1]; q[:] = np.where(win, v, q)
        off = int(t * S * 0.55)
        turb = (grain[0][H - off:][:H] - 0.5) * 0.75 + (grain[1][H - int(off * 1.5):][:H] - 0.5) * 0.45
        crease = np.where((zb - sec < S * 0.05) & (sec > -1e8), 1.0, 0.0)
        # Heat shows at the middle of a billow; its skin cools first.
        hv = heat * (0.62 + 0.52 * nz) + turb * 0.42 * np.clip(1.25 - heat, 0.25, 1) - 0.05 * crease
        hv += 0.10 * np.clip((ys - (gy - S * 0.5)) / S, 0, 1) * math.exp(-t * 2.2)
        lam = nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]
        ball = np.clip(((xs - cx) * LIGHT[0] + (ys - (gy - S * (0.7 + 0.5 * t))) * LIGHT[1]) / (S * 1.5), -0.6, 0.6)
        lit = 0.50 + 0.42 * lam + 0.35 * ball + turb * 0.35 - 0.10 * crease
        under = np.round(np.clip(0.9 * heat - 0.16, 0, 1) * np.clip(ny + 0.25, 0, 1) * 5) / 5  # its own fire on the undersides
        col = SMOKE[np.clip((lit * 5).astype(int), 0, 4)] + under[..., None] * np.array([0.62, 0.20, 0.03])
        tone = np.clip(np.clip(hv, 0, 1.05) * 9.2 - 1.6, 0, 7.49).astype(int)
        col = np.where((hv > 0.225)[..., None], FIRE[tone], col)
        gone = np.clip((t - 0.40) / 0.66, 0, 1) * 1.05  # it tears open and thins from its edges
        keep = (zb > -1e8) & (0.62 * np.clip(nz, 0, 1) + 0.62 * (turb + 0.5) > 0.16 + gone * np.clip(1.15 - hv * 1.6, 0, 1))
        im = np.zeros((H, W, 4)); im[..., :3] = np.clip(col, 0, 1); im[..., 3] = keep
        out.append(im)
    return out, (cx, gy)


def flame(size, variant):
    """The frames of a loop of tongues `size` px high, and its foot."""
    rng = np.random.default_rng(300 + variant * 11 + size)
    W, H = int(size * 0.95) | 1, int(size * 1.35); cx, gy = W // 2, H - max(2, size // 8)
    turn = FLAME_FRAMES * max(1, round(size / 11))  # px the fire climbs in one loop: about as fast at every size
    P = max(H, turn); P = turn * math.ceil(P / turn)
    n1, n2, n3 = (noise(np.random.default_rng(rng.integers(1 << 30)), P, W + 40, max(2.0, size * c), True) for c in (0.30, 0.16, 0.085))
    ys, xs = np.mgrid[0:H, 0:W]; u = (gy - ys) / size  # 0 at the foot, 1 at the tip
    n = 2 if size < 14 else 4 if size < 30 else 5
    tongues = [((i / (n - 1) - 0.5) * 0.62 + rng.uniform(-0.05, 0.05), rng.uniform(0.45, 0.80), rng.uniform(0.13, 0.19), rng.integers(0, W)) for i in range(n)]
    k = rng.integers(0, n) if n < 3 else rng.integers(1, n - 1)
    tongues[k] = (tongues[k][0] * 0.6, 1.0, 0.20, tongues[k][3])  # one stands above the others
    out = []
    for f in range(FLAME_FRAMES):
        go = round(turn * f / FLAME_FRAMES); wrap = (ys + go) % P
        heat = np.full((H, W), -1.0)
        for x, top, w, own in tongues:
            grow = top * (0.86 + 0.28 * n1[(go + own * 3) % P, 3 + own % W])  # each leaps and falls in its own time
            v = np.clip(u / grow, 0, 1.3)
            sway = (n1[wrap, own % W] - 0.5) * 0.55 * np.clip(u, 0, 1) * size
            half = w * size * (0.75 + 0.55 * np.clip(v * 3.2, 0, 1)) * np.clip(1.04 - v, 0, 1) ** 0.62 + 1e-6
            heat = np.maximum(heat, np.where((u >= -0.10) & (v <= 1.04), 1.0 - (np.abs(xs - cx - x * size * (1 - 0.35 * v) - sway) / half) ** 1.4, -1) * (1.0 - 0.45 * v))
        foot = 1 - np.sqrt(((xs - cx) / (size * 0.42)) ** 2 + ((ys - gy + size * 0.03) / (size * 0.12)) ** 2)
        heat = np.maximum(heat, foot * 0.95)
        heat = heat + ((n1[wrap, xs] - 0.5) * 0.55 + (n2[wrap, xs + 13] - 0.5) * 0.80 + (n3[wrap, xs + 29] - 0.5) * 0.45) * (0.30 + 0.90 * np.clip(u, 0, 1)) - 0.10 * np.clip(u, 0, 1)
        im = np.zeros((H, W, 4)); im[..., :3] = FIRE[np.clip(np.digitize(heat, [0.10, 0.22, 0.38, 0.56, 0.76, 0.98]) + 1, 0, 7)]; im[..., 3] = (heat > 0.04) & (u >= 0.13 * ((xs - cx) / (size * 0.42)) ** 2 - 0.08)  # a round foot
        out.append(im)
    return out, (cx, gy)


def soot(R, variant):
    """A blast's mark, `R` px half wide on ground seen at half height: hot, glowing, embers, cold."""
    rng = np.random.default_rng(700 + variant * 5 + R)
    W, H = int(R * 2.5) | 1, int(R * 1.3) | 1; cx, cy = W // 2, H // 2
    ys, xs = np.mgrid[0:H, 0:W]; gx, gy = (xs - cx) / R, (ys - cy) * 2.0 / R; r = np.hypot(gx, gy); a = np.arctan2(gy, gx)
    n1, n2, n3 = noise(rng, H * 2, W, max(3.0, R * 0.34)), noise(rng, H * 2, W, max(2.0, R * 0.13)), noise(rng, H * 2, W, 2.0)
    pick = lambda n: n[ys * 2, xs]
    rays = np.zeros((H, W))  # thrown out in streaks
    for _ in range(9):
        b, w, L = rng.uniform(0, math.tau), rng.uniform(0.05, 0.13), rng.uniform(0.75, 1.18)
        d = np.abs((a - b + math.pi) % math.tau - math.pi)
        rays = np.maximum(rays, np.clip(1 - d / w, 0, 1) * np.clip((L - r) * 2.2, 0, 1))
    dark = np.clip((0.86 - r) * 1.35, 0, 1) + rays * 0.55 + (pick(n1) - 0.5) * 0.85 + (pick(n2) - 0.5) * 0.65
    dark *= np.clip((1.22 - r) * 4, 0, 1)
    a4 = np.array([0.0, 0.22, 0.42, 0.62, 0.78])[np.digitize(dark, [0.20, 0.40, 0.66, 0.98])]
    base = np.where((pick(n3) > 0.74)[..., None] & (dark > 0.5)[..., None], np.array([0.235, 0.215, 0.20]), np.array([0.075, 0.060, 0.055]))  # flecks of ash on it
    # Embers glow in the joints of the paving while it is hot: thin lines, most in the middle, broken by ash.
    pts = np.stack([rng.uniform(-1.1, 1.1, 90 if R > 40 else 46), rng.uniform(-1.1, 1.1, 90 if R > 40 else 46)], 1)
    d = np.sort(np.hypot(gx[..., None] - pts[:, 0], gy[..., None] - pts[:, 1]), axis=2); seam = d[..., 1] - d[..., 0]
    heat = np.clip(1.02 - r * 1.15 + (pick(n1) - 0.5) * 0.9, 0, 1) * (seam < 1.7 / R) * (pick(n2) > 0.36) + np.clip(0.30 - r, 0, 1) * 1.6 * (pick(n3) > 0.55)
    out = []
    for hot, cut in ((1.25, 0.16), (0.85, 0.22), (0.55, 0.30), (0.0, 9.0)):
        im = np.zeros((H, W, 4)); im[..., :3] = base; im[..., 3] = a4
        glow = heat * hot; m = (glow > cut) & (a4 > 0.3)
        im[m, :3] = FIRE[np.clip((glow[m] * 7.5).astype(int), 1, 6)]; im[m, 3] = 1.0
        out.append(im)
    return out, (cx, cy)


def trimmed(im, foot):
    ys, xs = np.nonzero(im[..., 3] > 0)
    if len(ys) == 0:
        return np.zeros((1, 1, 4)), (0, 0)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return im[y0:y1, x0:x1], (int(x0 - foot[0]), int(y0 - foot[1]))


def bake():
    kinds, cells = {}, []
    for name, make, sizes in (("blasts", blast, BLASTS), ("flames", flame, FLAMES), ("soots", soot, SOOTS)):
        rows = []
        for size, variants in sizes:
            shapes = []
            for v in range(variants):
                frames, foot = make(size, v); ids = []
                for im in frames:
                    cut, at = trimmed(im, foot); ids.append(len(cells)); cells.append((cut, at))
                shapes.append(ids)
            rows.append({"size": size, "shapes": shapes})
        kinds[name] = rows
    # Tall ones first, in shelves.
    order = sorted(range(len(cells)), key=lambda i: (-cells[i][0].shape[0], -cells[i][0].shape[1]))
    x = y = tall = 0; place = [None] * len(cells)
    for i in order:
        h, w = cells[i][0].shape[:2]
        if x + w > WIDE:
            x, y, tall = 0, y + tall + 1, 0
        place[i] = (x, y); x += w + 1; tall = max(tall, h)
    sheet = np.zeros((y + tall, WIDE, 4))
    for (im, _), (x, y) in zip(cells, place):
        sheet[y:y + im.shape[0], x:x + im.shape[1]] = im
    at = [[p[0], p[1], im.shape[1], im.shape[0], o[0], o[1]] for (im, o), p in zip(cells, place)]
    for rows in kinds.values():
        for row in rows:
            row["shapes"] = [[at[i] for i in ids] for ids in row["shapes"]]
    return Image.fromarray(np.uint8(np.clip(sheet, 0, 1) * 255 + 0.5), "RGBA"), kinds


if __name__ == "__main__":
    img, kinds = bake()
    out = os.path.join(ROOT, "assets", "fx")
    img.save(os.path.join(out, "fire.png"), optimize=True)
    with open(os.path.join(out, "fire.json"), "w", newline="\n") as f:
        json.dump({"blast_fps": BLAST_FPS, "flame_frames": FLAME_FRAMES, **kinds}, f, separators=(",", ":"))
        f.write("\n")
    print(img.size, os.path.getsize(os.path.join(out, "fire.png")) // 1024, "KB")
    if "--look" in sys.argv:
        back = Image.new("RGB", (1040, 620), (138, 128, 112)); x = y = 6; tall = 0
        for name, pick in (("blasts", (3,)), ("flames", (1, 3, 4)), ("soots", (1, 3))):
            for k in pick:
                for shape in kinds[name][k]["shapes"][:2]:
                    big = max(c[2] for c in shape) + 4; high = max(c[3] for c in shape) + 4
                    for c in shape:
                        if x + big > 1040:
                            x, y, tall = 6, y + tall + 4, 0
                        im = img.crop((c[0], c[1], c[0] + c[2], c[1] + c[3])); back.paste(im, (x + big // 2 + c[4], y + high - 8 + c[5] if name != "soots" else y + high // 2 + c[5]), im)
                        x += big; tall = max(tall, high)
                    x, y, tall = 6, y + tall + 2, 0
        back.resize((2080, 1240), Image.NEAREST).save(sys.argv[sys.argv.index("--look") + 1])
