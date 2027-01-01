"""The market's twelve trades from painted sheets (concepts/street/market_a.png and market_b.png, six stalls each, and market_c.png, the six ruins, one
for each canopy), on flat magenta, painted over a block plan of one stall: 0.9 x 0.7 ground units, the canopy over the seller's half, the counter before
it in the open. Eight sheet pixels are one of the world's on that plan; the stalls are drawn in the people's finer pixels, four to three ("scale" in the
manifest), and a seventh smaller than the plan: at its full size the next row's canopies hid whoever shops before a stall (tools/dev/stall_spots.gd).
Writes assets/pixellab/buildings/stall_1 to stall_12 (intact, damaged, ruins, idle: the canopy in the wind) with their manifest rows, and into
assets/pixellab/town_life/manifest.json what each stall leaves open between canopy and wares, where the seller is seen (src/game/town/trades.gd).
docs/superpowers/specs/2027-01-01-lively-town.md. Run: python -X utf8 tools/dev/make_market.py [--out=DIR]
Then the face maps (python -X utf8 tools/dev/face_maps.py stall_1 ... stall_12) and Godot --import."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_street_things as things  # noqa: E402

FINE = 7                      # sheet pixels to one of the drawn ones (six would be the plan's own size: eight to one of the world's, times 0.75)
WORLD = 8
SEEN = FINE / things.SCALE    # sheet pixels to one of the world's, as the stall stands in the game
LEFT, RIGHT, UP, DOWN = 238, 217, 518, 21  # the canvas about the near corner, in sheet pixels (whole fine ones)
FRAMES, FPS = 4, 4
FOOTPRINT = (0.9, 0.7)
# The plan's outline in its cell of the sheet: where its box begins, its size, and the near corner of the ground plan in it. By the canopy's slope:
# down toward the buyers (y), down along the counter (x), a ridge (g).
BOX = {"y": ((41, 11), (430, 490), (221.2, 492.8)), "g": ((41, 30), (430, 452), (221.2, 454.8)), "x": ((41, 7), (430, 498), (221.2, 500.8))}
FALLEN = {0: ((71, 111), (370, 290), (213.2, 298.8)), 1: ((71, 131), (370, 250), (213.2, 258.8))}
# stall: sheet, cell, canopy's slope, ruin (the cell on market_c with the same cloth), and the strength of colour and light aimed at.
STALLS = {
    1: ("market_a", (0, 0), "y", 0), 2: ("market_a", (1, 0), "g", 1), 3: ("market_a", (2, 0), "x", 2),
    4: ("market_a", (0, 1), "y", 3), 5: ("market_a", (1, 1), "g", 4), 6: ("market_a", (2, 1), "x", 5),
    7: ("market_b", (0, 0), "g", 5), 8: ("market_b", (1, 0), "y", 1), 9: ("market_b", (2, 0), "x", 0),
    10: ("market_b", (0, 1), "g", 3), 11: ("market_b", (1, 1), "y", 4), 12: ("market_b", (2, 1), "g", 2)}
SAT, LUM, FALLEN_LUM = 0.58, 0.43, 0.34  # as light as the market before it
HOLE = np.array([44, 32, 26.0])
CHAR = np.array([58, 40, 30.0])


def cell(name, at, box):
    """One stall's paint on the canvas, still in sheet pixels: moved and stretched the few pixels it strayed from the plan."""
    a, cover = things.sheet(name)
    cx, cy = at[0] * 512, at[1] * 512
    part, m = a[cy:cy + 512, cx:cx + 512], cover[cy:cy + 512, cx:cx + 512]
    lab, n = nd.label(m > 0.5)
    size = nd.sum(m > 0.5, lab, range(1, n + 1))
    m = m * nd.binary_dilation(np.isin(lab, [k + 1 for k in range(n) if size[k] > 300]), iterations=2)
    ys, xs = np.nonzero(m > 0.5)
    (x, y), (w, h), near = box
    kx, ky = (xs.max() + 1 - xs.min()) / w, (ys.max() + 1 - ys.min()) / h
    gy, gx = np.mgrid[0:UP + DOWN, 0:LEFT + RIGHT].astype(float)
    sx = (gx - LEFT + near[0] + 0.5) * kx + xs.min() - 0.5
    sy = (gy - UP + near[1] + 0.5) * ky + ys.min() - 0.5
    out = nd.map_coordinates(m, [sy, sx], order=1, mode="constant")
    rgb = np.stack([nd.map_coordinates(part[..., c] * m, [sy, sx], order=1, mode="constant") for c in range(3)], -1) / np.maximum(out, 1e-3)[..., None]
    print("  %s %s: strayed %.1f %.1f, %.3f %.3f" % (name, at, xs.min() - x, ys.min() - y, kx, ky))
    return np.clip(rgb, 0, 255), out


def light(rgb):
    return rgb @ [0.299, 0.587, 0.114]


def hem_of(rgb, m, slope):
    """The canopy's lower edge in each column: from its top down as long as it is cloth (light or strong in colour), not the dark under it."""
    H, W = m.shape
    L = nd.uniform_filter(light(rgb), (5, 5))
    hi, lo = rgb.max(-1), rgb.min(-1)
    cloth = (m > 0.5) & (L > 62)
    hem = np.full(W, -1)
    for x in range(W):
        on = np.nonzero(m[:, x] > 0.5)[0]
        if len(on) == 0:
            continue
        y = on[0]
        while y + 1 < H and (cloth[y + 1:y + 5, x]).any():
            y += 1
        hem[x] = y
    return hem


def plan_hem(slope):
    """Where the plan's canopy ends in each column of the canvas, in rows; -1 past its two ends."""
    o, r = 0.05, 0.50
    H0, H1 = 27.0, {"y": 34.0, "x": 35.0, "g": 34.0}[slope]
    out = np.full(LEFT + RIGHT, -1.0)
    def scr(x, y, z):
        return LEFT + ((x - 0.9) - (y - 0.7)) * 32 * WORLD, UP + ((x - 0.9) + (y - 0.7)) * 16 * WORLD - z * WORLD
    left_z, right_z = (H1, H0) if slope == "x" else (H0, H0)
    a, b = scr(-o, r + o, left_z), scr(0.9 + o, r + o, right_z)
    c = scr(0.9 + o, -o, H1 if slope == "y" else right_z)
    for i in range(int(a[0]), int(c[0])):
        if i < 0 or i >= len(out):
            continue
        out[i] = np.interp(i, [a[0], b[0], c[0]], [a[1], b[1], c[1]])
    return out


def warp(rgb, m, hem, down):
    """The canopy's front edge `down` (per column) sheet pixels lower; its back stays, and what is under it is pressed together."""
    H, W = m.shape
    gy, gx = np.mgrid[0:H, 0:W].astype(float)
    top = np.array([np.nonzero(m[:, x] > 0.5)[0][0] if (m[:, x] > 0.5).any() else 0 for x in range(W)], float)
    h = np.where(hem > 0, hem + 26.0, H + 1.0)
    w = np.where(gy < h, np.clip((gy - top) / np.maximum(h - top, 1), 0, 1) ** 1.6, np.clip(1 - (gy - h) / 46.0, 0, 1))
    w = np.where(hem[None, :] > 0, w, 0)
    sy = gy - down[None, :] * w
    c = nd.map_coordinates(m, [sy, gx], order=1)
    P = np.stack([nd.map_coordinates(rgb[..., k] * m, [sy, gx], order=1) for k in range(3)], -1) / np.maximum(c, 1e-3)[..., None]
    return np.clip(P, 0, 255), c


def struck(rgb, m, hem, seed):
    """The stall hit: the canopy's near corner hangs down, and two or three holes are burnt through the cloth."""
    r = np.random.default_rng(seed)
    W = m.shape[1]
    xs = np.nonzero(hem > 0)[0]
    x0, x1 = xs.min(), xs.max()
    corner = x0 + (x1 - x0) * 0.62
    down = 44.0 * np.exp(-((np.arange(W) - corner) / 62.0) ** 2) * (hem > 0)
    P, c = warp(rgb, m, hem, down)
    gy, gx = np.mgrid[0:m.shape[0], 0:W].astype(float)
    # (left share of the canopy, how far down it, size): one bite out of the edge, one or two holes in the cloth
    for u, v, size in ((0.22 + r.random() * 0.1, 0.96, 30), (0.52 + r.random() * 0.12, 0.42, 26), (0.80, 0.55, 17))[: 2 + seed % 2]:
        x = x0 + (x1 - x0) * u
        k = int(x)
        top = np.nonzero(m[:, k] > 0.5)[0][0]
        y = top + (hem[k] + down[k] + 18 - top) * v
        a = np.arctan2(gy - y, gx - x)
        ph = r.random(3) * 6.28
        R = size * (1 + 0.10 * np.sin(2 * a + ph[0]) + 0.10 * np.sin(5 * a + ph[1]) + 0.07 * np.sin(11 * a + ph[2]))
        d = np.hypot((gx - x), (gy - y) * 1.35) / R
        rim = (d < 1.45) & (c > 0.5)
        P[rim] = P[rim] * np.clip((d[rim] - 1.0) / 0.45, 0, 1)[..., None] + CHAR * (1 - np.clip((d[rim] - 1.0) / 0.45, 0, 1))[..., None]
        P[(d < 1.0) & (c > 0.5)] = HOLE
    return P, c


def small(P, m):
    """Down to the drawn pixels, each the mean of its FINE x FINE."""
    h, w = m.shape[0] // FINE, m.shape[1] // FINE
    c = m.reshape(h, FINE, w, FINE).mean((1, 3))
    q = (P * m[..., None]).reshape(h, FINE, w, FINE, 3).mean((1, 3)) / np.maximum(c, 1e-3)[..., None]
    return np.clip(q, 0, 255), c >= 0.5


def cool(a):
    """No lit thing as bright and warm as a flame: the shader would let it glow (stalls.py's deglow())."""
    rgb = a[..., :3].astype(float) / 255
    hi, lo = rgb.max(-1), rgb.min(-1)
    hot = (a[..., 3] > 0) & (rgb[..., 0] >= hi) & (hi > 0.90) & ((hi - lo) / np.maximum(hi, 1e-6) > 0.5) & (rgb[..., 1] > 0.4)
    a[..., :3][hot] = (rgb[hot] * (0.89 / hi[hot])[:, None] * 255).round().astype("uint8")
    return a


def gap(rgb, m, slope):
    """What is open behind the counter, column by column of the world's pixels from the near corner: [top, bottom], and the first column."""
    hem = plan_hem(slope)
    H, W = m.shape
    L = nd.uniform_filter(light(rgb), (9, 9))
    lean = nd.uniform_filter(rgb.max(-1) - rgb.min(-1), (9, 9))
    open_ = (m < 0.5) | ((L < 66) & (lean < 60))
    rows, x0 = [], None
    first = -int(LEFT // SEEN)
    for i in range(int(RIGHT // SEEN) - first):
        xs = np.s_[round(LEFT + (first + i) * SEEN):round(LEFT + (first + i + 1) * SEEN)]
        h = hem[xs]
        row = [0, 0]
        if len(h) and (h > 0).all():
            start = int(h.mean())
            col = open_[:, xs].mean(1) > 0.5
            y, best = start - 10, (0, 0)
            while y < min(start + 130, H - 1):  # (the tallest one: herbs hang before the first)
                if not col[y:y + 6].all():
                    y += 1
                    continue
                e, shut = y, 0
                while e < H - 1 and shut < 14:  # (a shelf's lit edge is no counter)
                    e += 1
                    shut = 0 if col[e] else shut + 1
                end = e - shut
                if end >= UP + 2:  # open down to the ground: beside the stall
                    if best == (0, 0) and y < start + 50:
                        best = (y, end)
                    break
                if end - y > best[1] - best[0]:
                    best = (y, end)
                y = end + 1
            if best != (0, 0):
                row = [best[0] - UP, best[1] - UP]
        rows.append([round(row[0] / SEEN, 1), round(row[1] / SEEN, 1)] if row[1] - row[0] > 2 * SEEN else [0, 0])
    while rows and rows[0] == [0, 0]:
        rows.pop(0)
        first += 1
    while rows and rows[-1] == [0, 0]:
        rows.pop()
    return {"x": first, "rows": rows}


def main():
    args = dict(a.lstrip("-").split("=", 1) for a in sys.argv[1:] if "=" in a)
    out = Path(args["out"]) if "out" in args else things.ART
    things.COLOURS = 48
    path = things.ART / "buildings/manifest.json"
    table = json.loads(path.read_text(encoding="utf-8"))
    gaps, stalls = {}, {}
    for n, (sheet, at, slope, ruin) in STALLS.items():
        print("stall_%d" % n)
        rgb, m = cell(sheet, at, BOX[slope])
        fallen, fm = cell("market_c", (ruin % 3, ruin // 3), FALLEN[{0: 0, 1: 1, 2: 0, 3: 1, 4: 0, 5: 1}[ruin]])
        hem = plan_hem(slope)
        gaps[str(n)] = gap(rgb, m, slope)
        x = np.arange(m.shape[1])
        views = [(rgb, m)] + [warp(rgb, m, hem, 9.0 * np.sin(2 * np.pi * (k / FRAMES - x / 150.0))) for k in range(FRAMES)] + [struck(rgb, m, hem, n), (fallen, fm)]
        stalls[n] = [small(*v) for v in views]
    # One tone for the whole market, so its wood is one wood whatever the cloth over it, and another for the ruins.
    toned = {}
    for part, sat, lum in ((slice(0, -1), SAT, LUM), (slice(-1, None), SAT - 0.04, FALLEN_LUM)):
        all_ = [p for n in stalls for p in stalls[n][part]]
        P = things.tone(np.concatenate([p[0] for p in all_], 1), np.concatenate([p[1] for p in all_], 1), sat, lum)
        w = (LEFT + RIGHT) // FINE
        for i, n in enumerate(stalls):
            k = len(all_) // len(stalls)
            toned.setdefault(n, []).append(P[:, i * k * w:(i + 1) * k * w])
    for n in stalls:
        on = np.concatenate([p[1] for p in stalls[n]], 1)
        im = cool(things.few(np.concatenate(toned[n], 1), on))
        w = (LEFT + RIGHT) // FINE
        to = out / "buildings" / ("stall_%d" % n)
        to.mkdir(parents=True, exist_ok=True)
        for name, a, b in (("intact", 0, 1), ("idle", 1, 1 + FRAMES), ("damaged", 1 + FRAMES, 2 + FRAMES), ("ruins", 2 + FRAMES, 3 + FRAMES)):
            Image.fromarray(im[:, a * w:b * w], "RGBA").save(to / (name + ".png"))
        table["stall_%d" % n] = {"size": [w, (UP + DOWN) // FINE], "footprint": list(FOOTPRINT), "anchor": [LEFT // FINE, UP // FINE], "height": 10, "seed": n,
                                 "kind": "MARKET_STALL", "role": "market", "tag": "", "frames": FRAMES, "fps": FPS, "scale": things.SCALE}
    if "out" not in args:
        lines = ["\t%s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in table.items()]
        path.write_text("{\n" + ",\n".join(lines) + "\n}\n", encoding="utf-8", newline="\n")
        life = things.ART / "town_life/manifest.json"
        t = json.loads(life.read_text(encoding="utf-8"))
        t["stalls"] = gaps
        life.write_text(json.dumps(t, indent=1) + "\n", encoding="utf-8", newline="\n")
    else:
        (out / "gaps.json").write_text(json.dumps(gaps), encoding="utf-8")


if __name__ == "__main__":
    main()
