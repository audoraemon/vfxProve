"""The leafy trees in autumn and in winter, drawn from their own summer pictures (docs/superpowers/specs/2026-12-30-seasons.md).

Autumn: each leaf pixel takes the tone of the same lightness from a turning colour (WAYS): the painter's light and shade stay. Two colours a set, so a
row of one tree is not one colour. Winter: the leaves are gone and the branches show. They are grown inside the crown's own outline (space
colonisation: every branch reaches for the nearest free spots of the crown), thick at the trunk and one pixel at the tips, in the trunk's own colours,
lit from the upper left. Firs and the like keep their needles and have no picture here. No generated art.

Writes assets/pixellab/seasons/<autumn_a|autumn_b|winter>/<set>/<file>.png. Same size, same foot. --sheet=<png> also writes all of them side by side.
--autumn leaves the winter trees as they are: their branches were grown from the pictures before sharpen_leaves.py, and other pixels grow others.
"""
import glob, json, math, os, random, sys
import numpy as np
from scipy import ndimage
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ART = os.path.join(ROOT, "assets", "pixellab")
OUT = os.path.join(ART, "seasons")
WAYS = {
    "gold": [(50, 32, 16), (92, 60, 22), (140, 94, 28), (184, 132, 38), (214, 168, 62), (234, 200, 104)],
    "amber": [(48, 27, 15), (92, 48, 20), (142, 78, 26), (186, 110, 36), (214, 144, 58), (232, 180, 98)],
    "russet": [(42, 22, 16), (80, 38, 22), (122, 58, 28), (160, 82, 38), (190, 112, 58), (212, 146, 90)],
    "crimson": [(40, 15, 18), (76, 24, 26), (116, 36, 32), (152, 54, 40), (182, 84, 58), (206, 122, 88)],
    "turning": [(32, 34, 17), (62, 62, 24), (100, 94, 32), (142, 126, 44), (178, 158, 66), (206, 190, 104)],
}
# set: the two colours it turns
TURNS = {
    "oak_1": ("russet", "amber"), "oak_2": ("amber", "turning"), "oak_3": ("russet", "gold"), "oak_4": ("crimson", "russet"), "oak_5": ("turning", "gold"),
    "oak_6": ("gold", "turning"), "oak_7": ("amber", "crimson"), "tree_1": ("russet", "amber"), "tree_3": ("gold", "amber"), "tree_4": ("amber", "russet"),
    "tree_6": ("crimson", "amber"), "tree_7": ("turning", "gold"), "tree_8": ("gold", "turning"), "tree_10": ("russet", "crimson"),
    "forest_oak_1": ("russet", "amber"), "forest_oak_2": ("amber", "gold"), "forest_oak_3": ("turning", "russet"), "forest_oak_4": ("amber", "crimson"),
    "forest_oak_5": ("turning", "gold"), "forest_oak_6": ("gold", "turning"), "forest_oak_7": ("russet", "crimson"),
    "town_oak_1": ("russet", "amber"), "town_oak_2": ("amber", "gold"), "town_oak_3": ("turning", "russet"), "town_oak_4": ("amber", "crimson"),
    "town_oak_5": ("gold", "turning"), "town_oak_6": ("crimson", "russet"), "town_oak_7": ("russet", "crimson"),
}
# Bushes, shrubs, reeds and flowers: the colour they fade to in autumn, and in winter.
FADES = {"bush": ("russet", "withered"), "shrub": ("turning", "withered"), "flowerbed": ("turning", "withered"), "flowers": ("turning", "withered"),
         "reeds": ("straw", "dry")}
WAYS["withered"] = [(38, 32, 28), (62, 52, 44), (88, 76, 62), (112, 98, 80), (134, 120, 100), (156, 142, 122)]
WAYS["straw"] = [(52, 42, 24), (92, 76, 40), (134, 112, 62), (170, 146, 86), (196, 172, 110), (216, 196, 140)]
WAYS["dry"] = [(44, 34, 22), (74, 58, 36), (106, 86, 54), (136, 114, 74), (160, 138, 94), (182, 160, 116)]
# Fields, gardens, the vineyard and the orchard: (set family, what turns: "leaves" or "corn", the autumn's colour or "" (as in summer), the winter's).
WAYS["soil"] = [(40, 29, 24), (52, 38, 30), (64, 47, 37), (74, 55, 42), (84, 63, 48), (94, 71, 54)]
WAYS["stubble"] = [(48, 37, 28), (66, 51, 37), (86, 68, 48), (106, 86, 60), (126, 104, 74), (146, 124, 90)]
PLOTS = [("field_0", "corn", "", "stubble"), ("field_1", "leaves", "", "soil"), ("garden_", "leaves", "turning", "withered"),
         ("gpt_vineyard", "leaves", "russet", "withered"), ("gpt_orchard", "leaves", "amber", "withered")]
ORCHARD_FEET = [(50, 48), (74, 57), (24, 60), (50, 71)]    # its four trees, back to front
BROWN_LEAVED = ("tree_10", "forest_oak_7", "town_oak_7")   # their summer picture is brown already
BIRCH = ("oak_6", "tree_8", "forest_oak_6", "town_oak_5")


def lum(a):
    return a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114


def h_of(m):
    ys = np.nonzero(m)[0]
    return int(ys.max() - ys.min())


def foot_of(m):
    ys, xs = np.nonzero(m)
    low = ys >= ys.max() - 2
    return int(round(np.median(xs[low]))), int(ys.max())


def leaves(name, a):
    """Which pixels are leaves: the green ones, and the dark and the coloured ones (fruit) that lie among them."""
    m = a[..., 3] > 127
    r, g, b = (a[..., k].astype(int) for k in range(3))
    if name in BROWN_LEAVED:
        fx, fy = foot_of(m)
        ys, xs = np.mgrid[:a.shape[0], :a.shape[1]]
        green = m & (r > g + 14) & (ys < fy - (fy - np.nonzero(m)[0].min()) * 0.36)
    else:
        green = m & (g > r * 1.10 + 2) & (g > b)
    out = green.copy()
    near = sum(np.roll(np.roll(green, dy, 0), dx, 1).astype(int) for dy in range(-2, 3) for dx in range(-2, 3))
    bark = (r > g + 8) & (r < 200) & (near < 16)
    out |= m & (near >= 9) & ~bark
    return out


def blossomed(a):
    """A bush whose flowers have fallen: where a flower was, the leaves around it."""
    out = a.copy()
    m = a[..., 3] > 127
    r, g, b = (a[..., k].astype(int) for k in range(3))
    green = m & (g > r * 1.10 + 2) & (g > b)
    flower = m & ~green & (a[..., :3].max(-1) > 105)
    flower |= m & ~green & (sum(np.roll(np.roll(flower, dy, 0), dx, 1).astype(int) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) > 1)
    for y, x in zip(*np.nonzero(flower)):
        ys, xs = np.nonzero(green[max(y - 3, 0):y + 4, max(x - 3, 0):x + 4])
        if len(ys):
            ys, xs = ys + max(y - 3, 0), xs + max(x - 3, 0)
            k = np.argmin((ys - y) ** 2 + (xs - x) ** 2 + 2 * (ys < y))   # the nearest leaf, a lower one first: a flower hides shade
            out[y, x, :3] = a[ys[k], xs[k], :3]
    return out


def stems(name, a, dead):
    """A bush in winter: a fan of thin stems up to where its leaves ended, forked, the lit ones in front; a few dead leaves (`dead`) low between them."""
    m = a[..., 3] > 127
    h, w = m.shape
    fx, fy = foot_of(m)
    rnd = random.Random(sum(map(ord, name)))
    out = np.zeros_like(a)
    xs = np.nonzero(m)[1]
    wide = (xs.max() - xs.min()) / 2.0
    mid = (xs.max() + xs.min()) / 2.0

    def inside(x, y):
        return 0 <= int(round(x)) < w and 0 <= int(round(y)) < h and m[int(round(y)), int(round(x))]

    def grow_one(x, y, turn, long, tone, forks):
        gone, bend = 0.0, rnd.uniform(-0.03, 0.03)
        while gone < long and inside(x, y):
            out[int(round(y)), int(round(x))] = (*tone, 255)
            x, y, gone, turn = x + math.sin(turn), y - math.cos(turn), gone + 1.0, turn + bend
            if forks and gone > long * 0.35 and rnd.random() < 0.24:
                forks -= 1
                grow_one(x, y, turn + rnd.choice((-0.62, 0.62)), long * 0.45, tone, 0)
    tones = [(58, 47, 41), (88, 72, 60), (126, 106, 88)]          # behind, between, in front in the sun
    for k, many in enumerate((int(wide * 0.7), int(wide * 0.6), int(wide * 0.5))):
        for i in range(many):
            t = (i + 0.5 + rnd.uniform(-0.35, 0.35)) / many * 2 - 1
            if k == 2 and t > 0.45:                               # the sun is on the upper left
                continue
            grow_one(mid + t * wide * 0.42, fy - 1, t * 1.12, h * rnd.uniform(0.78, 1.15), tones[k], 2)
    low = m & (np.mgrid[:h, :w][0] > fy - h * 0.30)
    at = low & (np.array([[rnd.random() for _ in range(w)] for _ in range(h)]) < 0.45)
    out[at] = dead[at]
    return out


def snowed(name, a):
    """A rock or a log pile in winter: snow along its top edge and, on a rock, on the faces
    turned to the sky, which are the lightest ones (a log's lightest part is its cut end)."""
    rock = name.startswith("rock")
    m = a[..., 3] > 127
    h, w = m.shape
    rnd = random.Random(name)
    L = lum(a[..., :3].astype(float))
    soft = ndimage.gaussian_filter(np.where(m, L, 0), 1.0) / np.maximum(ndimage.gaussian_filter(m.astype(float), 1.0), 0.01)
    out = a.copy()
    top = np.where(m.any(0), m.argmax(0), h)
    waves = [rnd.uniform(0, 6.28) for _ in range(2)]
    foot = np.nonzero(m)[0].max()
    deep = np.array([3.2 + 1.3 * math.sin(x * 0.55 + waves[0]) + 0.8 * math.sin(x * 1.3 + waves[1]) for x in range(w)]) * h / 28.0 * (1.0 if rock else 0.75)
    y = np.mgrid[:h, :w][0]
    white = m & ((y < top[None] + deep[None]) | (rock & (soft > np.percentile(soft[m], 74)))) & (y < foot - h * 0.14)
    if rock:
        white = ndimage.binary_opening(ndimage.binary_closing(white, iterations=1) & m, iterations=1)
    lit = np.clip((soft - soft[m].min()) / max(np.ptp(soft[m]), 1), 0, 1)
    for k in range(3):
        snow = (176, 190, 214)[k] + ((244, 247, 252)[k] - (176, 190, 214)[k]) * (0.35 + 0.65 * lit)
        out[..., k] = np.where(white, np.clip(snow, 0, 255), out[..., k])
    return out


def ramp(way, k):
    c = np.array(WAYS[way], float)
    i = np.clip(np.round(k * (len(c) - 1)), 0, len(c) - 1).astype(int)
    return c[i]


def autumn(name, a, way):
    out = a.copy()
    lf = leaves(name, a)
    if not lf.any():
        return out
    l = lum(a[..., :3].astype(float))
    lo, hi = np.percentile(l[lf], [4, 97])
    k = np.clip((l - lo) / max(hi - lo, 1.0), 0, 1)
    out[lf, :3] = ramp(way, k)[lf]
    return out


def grow(crown, start, seed):
    """Branches from `start` through the crown: [(x, y, parent)], by space colonisation."""
    rnd = random.Random(seed)
    ys, xs = np.nonzero(crown)
    spots = [(float(x), float(y)) for x, y in zip(xs, ys)]
    rnd.shuffle(spots)
    free = spots[:max(90, len(spots) // 3)]
    tree = [(float(start[0]), float(start[1]), -1)]
    top = ys.min() + (start[1] - ys.min()) * 0.80
    while tree[-1][1] > top:   # the stem goes on a little way into the crown, a little crooked
        x, y, _ = tree[-1]
        tree.append((x + rnd.uniform(-0.45, 0.45), y - 1.6, len(tree) - 1))
    # From its head the limbs spread like a fan, each a different length; the twigs grow from them.
    head, wide, high = len(tree) - 1, (xs.max() - xs.min()) / 2.0, tree[-1][1] - ys.min()
    many = 5 if wide > 17 else 4
    for k in range(many):
        turn = math.radians(-78 + 156.0 * k / (many - 1) + rnd.uniform(-9, 9))
        long = (0.50 + 0.22 * rnd.random()) * math.hypot(math.sin(turn) * wide, math.cos(turn) * high)
        at, gone, bend = head - (0 if 0 < k < many - 1 else min(2, head)), 0.0, rnd.uniform(-0.05, 0.05)
        while gone < long:
            x, y, _ = tree[at]
            tree.append((x + math.sin(turn) * 1.6, y - math.cos(turn) * 1.6, at))
            at, gone, turn = len(tree) - 1, gone + 1.6, turn * 0.965 + bend + rnd.uniform(-0.10, 0.10)
    step, reach, kill = 1.6, 13.0, 2.5
    for _ in range(90):
        pull = {}
        for (px, py) in free:
            best, bi = reach, -1
            for i, (x, y, _p) in enumerate(tree):
                d = math.hypot(px - x, py - y)
                if d < best:
                    best, bi = d, i
            if bi >= 0:
                x, y, _p = tree[bi]
                q = pull.setdefault(bi, [0.0, 0.0])
                q[0] += (px - x) / max(best, 0.1)
                q[1] += (py - y) / max(best, 0.1)
        if not pull:
            break
        new = []
        for i, (dx, dy) in pull.items():
            dy = dy - 0.45 * math.hypot(dx, dy)          # twigs reach up
            n = math.hypot(dx, dy)
            if n < 0.05:
                continue
            x, y, _p = tree[i]
            q = (x + dx / n * step, y + dy / n * step, i)
            if all(math.hypot(q[0] - t[0], q[1] - t[1]) > 0.9 for t in tree[-320:]):
                new.append(q)
        if not new:
            break
        tree += new
        free = [f for f in free if all(math.hypot(f[0] - q[0], f[1] - q[1]) > kill for q in new)]
    return tree


def patchy(img):
    """How much of the picture is a checkerboard or a comb: twigs so near that they no longer read as twigs."""
    m = img[..., 3] > 127
    q = m[:-1, :-1].astype(int) + 2 * m[1:, :-1] + 4 * m[:-1, 1:] + 8 * m[1:, 1:]
    return int((q == 6).sum() + (q == 9).sum()) - int(m.sum()) * 0.25


def winter(name, a, seed):
    """The cleanest of eight trees."""
    return min((bare(name, a, seed + k * 101) for k in range(8)), key=patchy)


def bare(name, a, seed):
    m = a[..., 3] > 127
    lf = leaves(name, a)
    out = a.copy()
    if not lf.any():
        return out
    wood = m & ~lf
    fx, fy = foot_of(m)
    ys, xs = np.nonzero(lf)
    # The trunk that stays: the wood under the crown, joined to the foot.
    keep = np.zeros_like(m)
    todo = [(fx, y) for y in range(fy, fy - 4, -1) if wood[y, fx]]
    while todo:
        x, y = todo.pop()
        if 0 <= x < m.shape[1] and 0 <= y < m.shape[0] and wood[y, x] and not keep[y, x]:
            keep[y, x] = True
            todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    crown_low = int(np.percentile(ys, 88))
    keep &= np.mgrid[:m.shape[0], :m.shape[1]][0] >= crown_low - 1
    if not keep.any():
        keep = wood & (np.mgrid[:m.shape[0], :m.shape[1]][0] >= crown_low - 1)
    # Holes in the trunk where a dark or mossy pixel was taken for a leaf.
    rows = np.nonzero(keep.any(1))[0]
    holes = np.zeros_like(m)
    for y in rows:
        q = np.nonzero(keep[y])[0]
        holes[y, q.min():q.max() + 1] = m[y, q.min():q.max() + 1] & ~keep[y, q.min():q.max() + 1]
    if keep.any():
        inner = a[keep][:, :3].astype(float)
        out[holes, :3] = inner[np.argsort(lum(inner))[len(inner) // 4]]
    keep |= holes
    out[~keep] = 0
    tops = np.nonzero(keep)
    y0 = int(tops[0].min()) if len(tops[0]) else fy - 6
    x0 = float(np.median(tops[1][tops[0] <= y0 + 2])) if len(tops[0]) else float(fx)
    wood_px = a[keep][:, :3].astype(float)
    brown = wood_px[wood_px[:, 0] > wood_px[:, 1] + 6]     # no moss in the twigs
    wood_px = brown if len(brown) > 8 else wood_px
    wl = lum(wood_px)
    pick = lambda q: wood_px[np.argsort(wl)[int(np.clip(q, 0, 0.999) * len(wl))]] if len(wl) else np.array((80, 56, 40.0))
    dark, mid, light = pick(0.12), pick(0.50), pick(0.90)
    dull = np.array((96, 86, 78.0))                    # bare bark is greyer than a trunk among green leaves
    dark, mid, light = dark * 0.6 + dull * 0.40 * 0.55, mid * 0.55 + dull * 0.45 * 0.9, light * 0.55 + dull * 0.45 * 1.35
    if name in BIRCH:
        dark, mid, light = np.array((74, 60, 58.0)), np.array((112, 98, 94.0)), np.array((206, 200, 192.0))
    tree = grow(lf, (x0, y0), seed)
    kids = [0] * len(tree)
    for i in range(len(tree) - 1, 0, -1):              # how many tips hang on each piece
        kids[i] = max(kids[i], 1)
        kids[tree[i][2]] += kids[i]
    # As wide as the trunk is half way down, no wider than a sixth of the crown.
    mid_y = (y0 + fy) // 2
    trunk_w = float(np.median([keep[y].sum() for y in range(max(y0, mid_y - 2), min(mid_y + 3, fy))] or [2]))
    trunk_w = float(np.clip(trunk_w, 2.0 if h_of(m) > 45 else 1.4, max(2.0, (xs.max() - xs.min()) / 7.0)))
    base = max(kids[0], 1)
    h, w = m.shape
    tone = np.zeros((h, w), int)                       # 0 none, 1 dark, 2 mid, 3 light
    for i in sorted(range(1, len(tree)), key=lambda i: kids[i]):
        x, y, p = tree[i]
        px, py, _ = tree[p]
        thick = trunk_w * (kids[i] / base) ** 0.40
        n = int(max(abs(x - px), abs(y - py)) * 2) + 1
        for s in range(n + 1):
            cx, cy = px + (x - px) * s / n, py + (y - py) * s / n
            if thick < 1.5:
                q = (int(round(cy)), int(round(cx)))
                if 0 <= q[0] < h and 0 <= q[1] < w:
                    tone[q] = max(tone[q], 1 if thick < 0.55 else 2)
            else:
                r = thick / 2.0
                for yy in range(int(cy - r), int(cy + r) + 2):
                    for xx in range(int(cx - r), int(cx + r) + 2):
                        if 0 <= yy < h and 0 <= xx < w and math.hypot(xx - cx, yy - cy) <= r:
                            side = (xx - cx) + 0.4 * (yy - cy)
                            tone[yy, xx] = max(tone[yy, xx] if tone[yy, xx] != 1 else 0, 3 if side < -0.35 * r else (2 if side < 0.45 * r else 1))
    for t, c in ((1, dark * 0.95 + 6), (2, mid), (3, light)):
        q = (tone == t) & ~keep
        out[q, :3] = np.clip(c, 0, 255)
        out[q, 3] = 255
    return out


def by_frame(name, a, frames, turn):
    """`turn` for each frame of a strip."""
    w = a.shape[1] // frames
    return np.concatenate([turn(a[:, k * w:(k + 1) * w]) for k in range(frames)], 1)


def sway(img, frames):
    """A bare tree's strip: only its top third gives, one pixel, slowly."""
    out = []
    ys = np.nonzero(img[..., 3].any(1))[0]
    high = ys.min() + (ys.max() - ys.min()) // 3
    for k in range(frames):
        f = img.copy()
        if k in (1, 2):
            f[:high] = np.roll(img[:high], 1, 1)
        out.append(f)
    return np.concatenate(out, 1)


def corn(a):
    """The gold of a ripe field."""
    r, g, b = (a[..., k].astype(int) for k in range(3))
    return (a[..., 3] > 127) & (r > b + 38) & (g > b + 22) & (r > g)


def plot(name, a, what, way):
    out = a.copy()
    px = corn(a) if what == "corn" else leaves(name, a)
    if way == "" or not px.any():
        return out
    l = lum(a[..., :3].astype(float))
    lo, hi = np.percentile(l[px], [4, 97])
    out[px, :3] = ramp(way, np.clip((l - lo) / max(hi - lo, 1.0), 0, 1))[px]
    if what == "corn":     # the grass along its fence
        rim = leaves(name, a) & ~px
        out[rim, :3] = ramp("dry", np.clip(l / 170.0, 0, 1))[rim]
    if name == "gpt_vineyard" and way == "withered":     # the grapes are in
        blue = (a[..., 3] > 127) & (a[..., 2].astype(int) > a[..., 0].astype(int) + 6)
        out[blue, :3] = ramp(way, np.clip(l / 400.0, 0, 1))[blue]
    return out


def bare_orchard(shape):
    """Four bare apple trees on the feet of the ones that stood there."""
    tree = np.array(Image.open(os.path.join(OUT, "winter", "town_oak_6", "intact.png")).convert("RGBA"))
    fx, fy = foot_of(tree[..., 3] > 127)
    out = Image.new("RGBA", (shape[1], shape[0]))
    for i, (x, y) in enumerate(ORCHARD_FEET):
        t = Image.fromarray(tree)
        out.alpha_composite(t, (max(x - fx, 0), max(y - fy, 0)))
    return np.array(out)


def plots():
    for kind in ("buildings", "decor"):
        for f in sorted(glob.glob(os.path.join(ART, kind, "*", "*.png"))):
            name, b = os.path.basename(os.path.dirname(f)), os.path.basename(f)
            for family, what, fall, cold in PLOTS:
                if not name.startswith(family):
                    continue
                a = np.array(Image.open(f).convert("RGBA"))
                for s, way in (("autumn_a", fall), ("winter", cold)):
                    if way == "":
                        continue
                    os.makedirs(os.path.join(OUT, s, name), exist_ok=True)
                    img = bare_orchard(a.shape) if s == "winter" and name == "gpt_orchard" and b != "ruins.png" else plot(name, a, what, way)
                    Image.fromarray(img).save(os.path.join(OUT, s, name, b))


def main():
    frames = {n: int(m.get("frames", 1)) for n, m in json.load(open(os.path.join(ART, "buildings", "manifest.json"))).items()}
    for f in sorted(glob.glob(os.path.join(ART, "decor", "*", "intact.png"))):
        name = os.path.basename(os.path.dirname(f))
        fade = FADES.get(name.rsplit("_", 1)[0])
        if fade is None:
            continue
        a = np.array(Image.open(f).convert("RGBA"))
        if name in ("bush_1", "bush_3", "bush_5"):
            fade = ("turning", fade[1])
        fallen = blossomed(a) if name.startswith("bush") else a
        for s, way in (("autumn_a", fade[0]), ("winter", fade[1])):
            d = os.path.join(OUT, s, name)
            os.makedirs(d, exist_ok=True)
            src = a if s != "winter" and name == "bush_4" else fallen   # its berries stay until winter
            out = autumn(name, src, way)
            if s == "winter":      # no flower is left
                m = (src[..., 3] > 127) & ~leaves(name, src)
                if not name.startswith("reeds"):
                    out[m, :3] = np.clip(lum(out[m, :3].astype(float))[:, None] * 0.45 + 30, 0, 255) * np.array((1.0, 0.92, 0.82))
                if name.startswith("bush"):
                    out = stems(name, a, out)
            Image.fromarray(out).save(os.path.join(d, "intact.png"))
    for f in sorted(glob.glob(os.path.join(ART, "decor", "rock_*", "intact.png")) + glob.glob(os.path.join(ART, "decor", "logs_[12]", "intact.png"))):
        name = os.path.basename(os.path.dirname(f))
        os.makedirs(os.path.join(OUT, "winter", name), exist_ok=True)
        Image.fromarray(snowed(name, np.array(Image.open(f).convert("RGBA")))).save(os.path.join(OUT, "winter", name, "intact.png"))
    sheet = next((s.split("=", 1)[1] for s in sys.argv if s.startswith("--sheet=")), "")
    rows = []
    for name in sorted(TURNS):
        for kind in ("buildings", "decor"):
            for f in sorted(glob.glob(os.path.join(ART, kind, name, "*.png"))):
                a = np.array(Image.open(f).convert("RGBA"))
                b = os.path.basename(f)
                seed = sum(ord(c) * (i + 3) for i, c in enumerate(name))
                n = frames.get(name, 1) if b == "idle.png" else 1
                got = {"autumn_a": by_frame(name, a, n, lambda q: autumn(name, q, TURNS[name][0])),
                       "autumn_b": by_frame(name, a, n, lambda q: autumn(name, q, TURNS[name][1])),
                       "winter": sway(winter(name, np.array(Image.open(f.replace("idle.png", "intact.png")).convert("RGBA")), seed), n) if n > 1
                       else winter(name, a, seed)}
                for s, img in got.items():
                    if s == "winter" and "--autumn" in sys.argv:
                        continue
                    d = os.path.join(OUT, s, name)
                    os.makedirs(d, exist_ok=True)
                    Image.fromarray(img).save(os.path.join(d, b))
                rows.append((name + " " + b[:-4], a, got))
    plots()
    print(len(rows), "pictures")
    if sheet:
        from PIL import ImageDraw
        big = [r for r in rows if "--all" in sys.argv or r[0].split()[1] in ("intact", rows[-1][0].split()[1]) or r[0].endswith(" 1") or r[1].shape[0] > 40]
        cw, ch, per = 250, 176, 7
        W = Image.new("RGB", (cw * per, ch * ((len(big) + per - 1) // per)), (104, 122, 78))
        D = ImageDraw.Draw(W)
        for i, (n, a, got) in enumerate(big):
            x, y = (i % per) * cw, (i // per) * ch
            D.text((x + 2, y), n, fill=(255, 255, 255))
            for k, img in enumerate((a, got["autumn_a"], got["autumn_b"], got["winter"])):
                t = Image.fromarray(img)
                W.paste(t, (x + k * 62, y + ch - 6 - t.size[1]), t) if "--1x" in sys.argv else W.paste(t.resize((t.size[0], t.size[1]), 0), (x + k * 62, y + ch - 6 - t.size[1]), t)
        W.save(sheet)


main()
