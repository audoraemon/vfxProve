"""Draws the siege engines' sheets for the game: assets/pixellab/war/engines/<engine>_<se|sw>.png and engines.json.

An engine is a still base, small patches over it (the wheels at 8 steps of half a turn; the part that moves, at every angle it takes) and the 6 frames of its wreck. A frame is
[sheet x, sheet y, w, h, dx, dy]: dx, dy from the engine's foot, the point of the ground the battle knows it by. All of an engine's frames share one palette, so nothing flickers.

    python tools/dev/engines/build.py [--to=FOLDER] [--only=ram] [--check]      (numpy, scipy, Pillow; --check: the committed files are what it draws)
"""
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import catapult
import flames
import ram
import tower
import works
from wright import *

STEPS = 8
SWINGS = [-4 * i for i in range(8)]                                          # the ram's log: at rest to drawn right back
ARMS = [(4 * i, False) for i in range(16)] + [(60, True), (40, True), (20, True), (0, True)]
BACK = 1.35                                                                 # the battle winds the arm down by 60 degrees; it is drawn going further, to where a man can load it
RAMPS_ = [0, 20, 42, 62, 80, 93]
FALLS = [0.0, 0.3, 0.5, 0.7, 0.86, 1.0]
SPEC = {
    "ram": dict(size=(130, 110), at=(66, 74), foot=ram.FOOT, rest=lambda d, part: ram.ram(d, 0, part), part=[lambda a=a: ram.ram(0, a) for a in SWINGS]),
    "catapult": dict(size=(130, 110), at=(64, 78), foot=catapult.FOOT, rest=lambda d, part: catapult.catapult(d, 0, False, part), part=[lambda a=a, l=l: catapult.catapult(0, a * BACK, l) for a, l in ARMS]),
    "tower": dict(size=(130, 170), at=(65, 140), foot=tower.FOOT, rest=lambda d, part: tower.tower(d, 0, part), part=[lambda a=a: tower.tower(0, a) for a in RAMPS_]),
}
# Where the men stand, in metres on the engine's own ground: a pusher's hands are 1.1 m before his feet.
CREW = {
    "ram": {"push": [(-4.75, -0.8, 0), (-4.75, 0.8, 0), (-4.35, 1.95, 0), (-4.35, -1.95, 0)], "haul": [(-6.0, 0.55, 0), (-6.2, -0.55, 0)], "help": [(-5.55, 0.0, 0), (-1.9, 2.25, 0), (0.75, 2.25, 0), (-1.9, -2.25, 0), (0.75, -2.25, 0), (-5.35, 1.45, 0)]},
    "catapult": {"push": [(-3.9, -0.7, 0), (-3.9, 0.7, 0), (-3.4, 1.9, 0), (-3.4, -1.9, 0)], "haul": [(-6.0, -1.5, 0), (-6.0, 1.6, 0), (-6.9, -1.5, 0)], "load": [(-5.35, 0.75, 0)], "help": [(1.7, 2.4, 0), (-0.2, 2.45, 0), (-0.4, -2.35, 0), (1.7, -2.35, 0), (-2.6, -2.35, 0), (-2.1, 2.45, 0)]},
    "tower": {"push": [(-3.7, -1.5, 0), (-3.7, -0.5, 0), (-3.7, 0.5, 0), (-3.7, 1.5, 0)], "help": [(-4.6, -1.0, 0), (-4.6, 0.0, 0), (-4.6, 1.0, 0), (-3.2, 3.2, 0), (-3.2, -3.2, 0), (0.0, 3.6, 0)], "top": [(-0.35, 0.55, 9.05), (0.25, -0.95, 9.05)]},
}
POINTS = {
    "ram": lambda s: {"head": (ram.TIP, 0, 1.62), "rope": (-3.3, 0, 1.62), "roof": (0, 0, 4.2)},
    "catapult": lambda s: {"rope": (catapult.DRUM, 0, 1.3), "heap": (-6.3, 2.9, 0), "roof": (0.4, 0, 5.2)},
    "tower": lambda s: {"hinge": (2.44, 0, tower.HINGE), "bridge": (5.0, 0, tower.HINGE - 0.12), "roof": (0, 0, 10.1)},
}
FIRES = {"ram": [(-2.4, 0.3, 3.6), (-0.6, 0.2, 3.9), (1.2, 0.3, 3.7), (2.8, 0.2, 3.4), (0.2, 1.6, 1.4), (-2.6, 1.6, 1.2)],
         "catapult": [(-1.9, 0.6, 1.6), (0.7, 0.9, 3.4), (0.7, -0.9, 3.5), (1.9, 0.8, 1.7), (-0.4, 0.4, 1.9)],
         "tower": [(0.6, 0.6, 10.0), (-1.0, 1.2, 9.6), (1.9, -0.6, 7.6), (0.4, 2.2, 5.9), (2.2, 0.8, 4.0), (-1.4, 2.3, 3.2)]}


def ball():
    w = Work(); w.ball((0, 0, 0.42), 0.42, STONE); return w


def one(job):
    name, flip, kind, i = job; p = SPEC[name]
    work = {"wheels": lambda: p["rest"](180 / STEPS * i, False), "part": lambda: p["part"][i](), "wreck": lambda: collapse(p["rest"](0, True), FALLS[i])}[kind]()
    pic, who = render(work, p["size"], p["at"], flip); wheel = np.array([s["mat"] == WHEEL or s.get("hub", False) for s in work.s] + [False])[who]
    return job, pic, wheel


def cut(pic, keep):
    """The box round the pixels of `keep` in `pic`, the rest of it cleared: (picture, x, y), or None."""
    ys, xs = np.nonzero(keep & (pic[..., 3] > 0))
    if not len(ys):
        return np.zeros((1, 1, 4)), 0, 0
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; out = pic[y0:y1, x0:x1].copy(); out[~keep[y0:y1, x0:x1]] = 0
    return out, x0, y0


def whole(keep, least=12):
    """`keep` without its lone specks: a pixel that only changed its shade is no part of what moves, and the drawbridge is drawn once more over the wall."""
    lab, n = nd.label(keep, np.ones((3, 3))); size = np.bincount(lab.ravel(), minlength=n + 1); size[0] = 0
    return size[lab] >= least


def sheet(name, flip, got):
    p = SPEC[name]; w, h = p["size"]; ax, ay = p["at"]; foot = np.array([ax, ay]) + spot(p["foot"], flip); fx, fy = np.round(foot).astype(int)
    W = [got[name, flip, "wheels", i] for i in range(STEPS)]; still = np.all([np.all(q[0] == W[0][0], -1) for q in W], 0); frames = {"base": [cut(W[0][0], still)], "wheels": [cut(q[0], ~still) for q in W]}
    frames["part"] = []
    for i in range(len(p["part"])):
        q = got[name, flip, "part", i]; frames["part"].append(cut(q[0], whole(np.any(q[0] != W[0][0], -1) & ~(q[1] & W[0][1]) & (q[0][..., 3] > 0))))
    if name == "tower":                                                     # the near side of its breastwork, drawn again over the men who stand behind it
        rest = p["rest"](0, True); who = render(rest, p["size"], p["at"], flip)[1]; near = np.array([bool(s.get("rim")) and s["c"][0] + s["c"][1] > 0 for s in turned(rest, flip)] + [False])[who]
        frames["fore"] = [cut(got[name, flip, "part", 0][0], near & np.all([np.all(got[name, flip, "part", i][0] == got[name, flip, "part", 0][0], -1) for i in range(len(p["part"]))], 0))]
    if name == "catapult":
        for k, wk in (("stones", catapult.heap()), ("stone", ball())):
            frames[k] = [cut(render(wk, p["size"], p["at"], flip)[0], np.ones((h, w), bool))]
    frames["wreck"] = [cut(got[name, flip, "wreck", i][0], np.ones((h, w), bool)) for i in range(len(FALLS))]
    every = np.concatenate([f[0][f[0][..., 3] > 0][:, :3] for k in ("base", "wheels", "part", "stones") for f in frames.get(k, [])] + [frames["wreck"][-1][0][frames["wreck"][-1][0][..., 3] > 0][:, :3]] * 1)
    n = int(np.ceil(np.sqrt(len(every)))); flat = np.resize(every, (n * n, 3)).reshape(n, n, 3).round().astype(np.uint8)
    pal = Image.fromarray(flat).quantize(88, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE); table = np.array(pal.getpalette()[:88 * 3], float).reshape(-1, 3); table = np.vstack([table, [INK, (226, 92, 30), (250, 156, 52)]])
    dark = shadow(p["rest"](0, True), (w + 60, h + 60), (ax, ay), flip); low = shadow(collapse(p["rest"](0, True), 1.0), (w + 60, h + 60), (ax, ay), flip); out = []
    for d in (dark, low):
        pic = np.zeros((*d.shape, 4)); pic[..., :3] = (18, 14, 26); pic[..., 3] = np.round(d * 3) / 3 * 255; out.append(cut(pic, d > 0.15))
    frames["shadow"] = out; boxes = [(k, i, f) for k in frames for i, f in enumerate(frames[k])]; boxes.sort(key=lambda b: (-b[2][0].shape[0], -b[2][0].shape[1], b[0], b[1]))
    width = 512; x = y = row = 0; place = {}
    for k, i, (pic, _, _) in boxes:
        a, b = pic.shape[1], pic.shape[0]
        if x + a > width:
            x, y, row = 0, y + row + 1, 0
        place[k, i] = (x, y); x += a + 1; row = max(row, b)
    img = np.zeros((y + row, width, 4), np.uint8); rows = {k: [None] * len(frames[k]) for k in frames}
    for k, i, (pic, dx, dy) in boxes:
        x, y = place[k, i]; b, a = pic.shape[:2]; q = pic.copy()
        if k != "shadow":
            on = q[..., 3] > 0; c = q[on][:, :3]; q[on, :3] = table[np.concatenate([((v[:, None] - table[None]) ** 2 * (0.30, 0.59, 0.11)).sum(-1).argmin(1) for v in np.array_split(c, max(1, len(c) // 4000))])] if len(c) else c
        img[y:y + b, x:x + a] = q.round(); rows[k][i] = [x, y, a, b, int(dx - fx), int(dy - fy)]
    hull = outline(p["rest"](0, True), flip); off = foot - (ax, ay); px = lambda q: [round(float(v), 1) for v in np.array(spot(q, flip)) - off]
    xs = [a for f in rows["base"] + rows["part"] + rows["wheels"] for a in (f[4], f[4] + f[2])]; ground = [[x, round(float(near_edge(hull, x + 0.5 + off[0]) - off[1]), 1)] for x in range(min(xs), max(xs) + 1, 2)]
    full = np.where((got[name, flip, "part", 0][0][..., 3:] > 0), got[name, flip, "part", 0][0], 0); fixed = np.all([np.all(got[name, flip, "part", i][0] == got[name, flip, "part", 0][0], -1) for i in range(len(p["part"]))], 0) & still; solid = nd.binary_erosion((full[..., 3] > 0) & fixed, iterations=3); lum = full[..., :3].mean(-1); solid &= lum > 58
    gen = np.random.default_rng(11); ys, xs2 = np.nonzero(solid & (np.indices((h, w))[0] < ay - 6)); pick = []
    for apart in (8, 7, 6, 5, 4):
        for q in gen.permutation(len(ys)):
            if len(pick) < 14 and all(np.hypot(xs2[q] - a, (ys[q] - b) * 1.2) > apart for a, b in pick):
                pick.append((int(xs2[q]), int(ys[q])))
    return Image.fromarray(img, "RGBA"), {"png": "%s_%s.png" % (name, "sw" if flip else "se"), "frames": rows, "ground": ground, "outline": [[round(a - off[0], 1), round(b - off[1], 1)] for a, b in hull],
        "points": {k: px(v) for k, v in POINTS[name](0).items()}, "cups": [px(catapult.cup(a * BACK)) for a, _ in ARMS] if name == "catapult" else [], "crew": {k: [px(q) for q in v] for k, v in CREW[name].items()}, "arrows": [[a - fx, b - fy] for a, b in pick], "fires": [px(q) for q in FIRES[name]]}


WORKS = {"stakes": [lambda k=k: works.stakes(k) for k in range(3)], "stakes_broken": [lambda k=k: works.stakes(k, True) for k in range(3)],
         "bar_half": [lambda k=k: works.barricade(k, "half") for k in range(4)], "bar": [lambda k=k: works.barricade(k) for k in range(4)],
         "bar_hurt": [lambda k=k: works.barricade(k, "hurt") for k in range(4)], "bar_down": [lambda k=k: works.down(k) for k in range(4)]}


def work_one(job):
    kind, i = job; w = WORKS[kind][i](); at = (40, 50); pic = render(w, (80, 80), at)[0]; dark = shadow(w, (110, 90), at)
    shade = np.zeros((*dark.shape, 4)); shade[..., :3] = (18, 14, 26); shade[..., 3] = np.round(dark * 3) / 3 * 255
    return job, cut(pic, np.ones(pic.shape[:2], bool)), cut(shade, dark > 0.15)


def pack(rows, width=512):
    """Pictures [(name, picture, x, y)] in one sheet, and where each lies: name -> [sheet x, y, w, h, x, y]."""
    rows = sorted(rows, key=lambda r: (-r[1].shape[0], -r[1].shape[1], r[0])); x = y = row = 0; at = {}
    for name, pic, dx, dy in rows:
        b, a = pic.shape[:2]
        if x + a > width:
            x, y, row = 0, y + row + 1, 0
        at[name] = [x, y, a, b, dx, dy]; x += a + 1; row = max(row, b)
    img = np.zeros((y + row, width, 4), np.uint8)
    for name, pic, _, _ in rows:
        u, v, a, b = at[name][:4]; img[v:v + b, u:u + a] = pic.round()
    return img, at


def works_sheet(pool):
    got = list(pool.map(work_one, [(k, i) for k in WORKS for i in range(len(WORKS[k]))])); every = np.concatenate([g[1][0][g[1][0][..., 3] > 0][:, :3] for g in got])
    n = int(np.ceil(np.sqrt(len(every)))); flat = np.resize(every, (n * n, 3)).reshape(n, n, 3).round().astype(np.uint8)
    pal = Image.fromarray(flat).quantize(72, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE); table = np.vstack([np.array(pal.getpalette()[:72 * 3], float).reshape(-1, 3), [INK]]); rows = []
    for (kind, i), (pic, x, y), (shade, sx, sy) in got:
        on = pic[..., 3] > 0; pic[on, :3] = table[((pic[on][:, None, :3] - table[None]) ** 2 * (0.30, 0.59, 0.11)).sum(-1).argmin(1)]
        rows += [((kind, i), pic, x - 40, y - 50), ((kind + "_shadow", i), shade, sx - 40, sy - 50)]
    img, at = pack(rows); out = {"png": "works.png", "frames": {}}
    for kind in WORKS:
        for k in (kind, kind + "_shadow"):
            out["frames"][k] = [[int(v) for v in at[k, i]] for i in range(len(WORKS[kind]))]
    return Image.fromarray(img, "RGBA"), out


def flames_sheet():
    rows = [((k, i), *flames.flame(k, i)) for k in flames.KINDS for i in range(flames.FRAMES)] + [(("glow", 0), *flames.glow())]; img, at = pack(rows)
    return Image.fromarray(img, "RGBA"), {"png": "flames.png", "frames": {k: [[int(v) for v in at[k, i]] for i in range(flames.FRAMES if k != "glow" else 1)] for k in (*flames.KINDS, "glow")}}


def main():
    arg = {a.split("=")[0]: a.split("=")[-1] for a in sys.argv[1:]}; root = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../assets/pixellab/war/engines")); to = arg.get("--to", root); os.makedirs(to, exist_ok=True)
    names = [n for n in SPEC if arg.get("--only", n) == n]; jobs = [(n, f, k, i) for n in names for f in (False, True) for k, c in (("wheels", STEPS), ("part", len(SPEC[n]["part"])), ("wreck", len(FALLS))) for i in range(c)]
    with ProcessPoolExecutor(4) as pool:
        got = {tuple(j): (p, w) for j, p, w in pool.map(one, jobs, chunksize=4)}
        field = works_sheet(pool) if arg.get("--only", "works") == "works" else None
    sheets = ([("works", *field)] if field else []) + ([("flames", *flames_sheet())] if arg.get("--only", "flames") == "flames" else [])
    path = os.path.join(to, "engines.json"); table = json.load(open(path)) if os.path.exists(path) else {}; bad = []
    table.update({"wheel_steps": STEPS, "wheel_half_turn_px": {"ram": 0.72 * np.pi * PX * 1.118, "catapult": 0.80 * np.pi * PX * 1.118, "tower": 0.95 * np.pi * PX * 1.118}, "arms": [[a, int(l)] for a, l in ARMS], "swings": SWINGS})
    table["wheel_half_turn_px"] = {k: round(float(v), 2) for k, v in table["wheel_half_turn_px"].items()}
    for name, img, row in sheets:
        print(name, img.size)
        if "--check" in arg:
            old = np.asarray(Image.open(os.path.join(root, row["png"])).convert("RGBA")); bad += [] if old.shape == np.asarray(img).shape and (old == np.asarray(img)).all() and table.get(name) == json.loads(json.dumps(row)) else [name]
        else:
            img.save(os.path.join(to, row["png"]), optimize=True)
        table[name] = row
    for n in names:
        table.setdefault(n, {})
        for f in (False, True):
            img, row = sheet(n, f, got); side = "sw" if f else "se"
            if "--check" in arg:
                old = np.asarray(Image.open(os.path.join(root, row["png"])).convert("RGBA")); bad += [] if old.shape == np.asarray(img).shape and (old == np.asarray(img)).all() and table[n].get(side) == json.loads(json.dumps(row, default=lambda v: v.item())) else [row["png"]]
            else:
                img.save(os.path.join(to, row["png"]), optimize=True)
            table[n][side] = row; print(n, side, img.size, "%.2f MB" % (img.size[0] * img.size[1] * 4 / 1e6))
    if "--check" in arg:
        print("CHECK", "ok" if not bad else "differs: %s" % bad); sys.exit(1 if bad else 0)
    open(path, "w", newline="\n").write(json.dumps(table, separators=(",", ":"), default=lambda v: v.item()))


if __name__ == "__main__":
    main()
