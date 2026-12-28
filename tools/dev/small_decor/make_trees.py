"""Paint the town's natural trees: more kinds, sizes and crowns with gaps, in the calm greens of the new ground.

    python tools/dev/small_decor/make_trees.py [--out sheet.png]

Without --out it writes the sets (assets/pixellab/buildings/<tree_n|oak_n>, assets/pixellab/decor/<forest_|town_><oak|pine>_n) and their
manifest rows; with it, one enlarged sheet to look at. A tree is grown, not sampled: a trunk with roots, boughs to each clump of the crown,
and every clump a pile of small leaf sprays, each lit from the upper left by where it sits on its clump. The same seed gives the same tree.
"""
import colorsys
import io
import json
import math
import random
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
ART = ROOT / "assets" / "pixellab"
LIGHT = (-0.52, -0.68, 0.52)

# Leaf tones from the deepest shade to the sunlit tips, then the bark's (dark edge, shade, body, lit).
OAK = ["1c2a1a", "2a3d22", "3b542a", "4f6c31", "68853b", "86a04a"]
ELM = ["1b2c20", "28402b", "385636", "4b6e3f", "64874a", "829f5a"]
LIME = ["26301a", "384720", "4f6129", "6a7d33", "889942", "a8b45a"]
APPLE = ["1f2d1b", "2e4424", "41602c", "577834", "72913f", "90aa50"]
AUTUMN = ["38211a", "553020", "784427", "9a5e30", "b87c3f", "cd9c58"]
RUSSET = ["33211a", "4c3020", "6b4527", "8c6030", "a97d3c", "c49c50"]
SPRUCE = ["15231d", "1f3328", "2c4735", "3b5c42", "4f7450", "6a8d60"]
FIR = ["1a261a", "263822", "354d2c", "476437", "5d7c44", "789656"]
BARK = ["20160f", "3a291b", "5a4229", "7c5f3c"]
BIRCH = ["2e2a26", "8a8174", "c2b9a6", "e2dac6"]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class Canvas:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.im.load()
        self.w, self.h = w, h

    def put(self, x, y, c):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = rgb(c) + (255,)


def limb(cv, a, b, wa, wb, bark, spots=None):
    """A bough from `a` to `b`, `wa` px wide at its foot and `wb` at its tip, lit along its left side."""
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) * 2 + 1
    for i in range(n + 1):
        k = i / n
        x, y, w = a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, wa + (wb - wa) * k
        left = round(x - w / 2.0)
        for j in range(max(1, round(w))):
            u = (j + 0.5) / max(1.0, w)
            tone = 3 if u < 0.3 else (2 if u < 0.62 else 1)
            if w >= 3 and j == round(w) - 1:
                tone = 0
            if spots and spots(j, int(y)):
                tone = 0
            cv.put(left + j, y, bark[tone])


def trunk(cv, base, top, w, bark, spots=None):
    limb(cv, base, top, w, max(1.0, w * 0.62), bark, spots)
    # The roots: three toes that spread over the ground, the near ones longer.
    x, y = base
    r = max(1, round(w * 0.5))
    for i in range(r + 1):
        cv.put(x - w / 2.0 - i, y - (r - i) // 2, bark[2 if i < r else 1])
        cv.put(x + w / 2.0 + i - 1, y - (r - i) // 2, bark[1 if i < r else 0])
        cv.put(x + (i % 2), y + (1 if i else 0), bark[2])


def spray(cv, x, y, tone, leaves, kind):
    """One spray of leaves: a few pixels with a lit one up and left and a dark one under it."""
    t = max(0, min(len(leaves) - 1, tone))
    shape = [(0, 0), (1, 0), (0, 1), (1, 1), (-1, 0)] if kind == 0 else ([(0, 0), (1, 0), (2, 0), (1, 1)] if kind == 1 else [(0, 0), (0, 1), (1, 1), (-1, 1)])
    for dx, dy in shape:
        cv.put(x + dx, y + dy, leaves[t])
    cv.put(x + shape[0][0], y + shape[0][1], leaves[min(len(leaves) - 1, t + 1)])
    cv.put(x + 1, y + 2, leaves[max(0, t - 1)])


def crown(cv, clumps, leaves, rng, sway, burnt=0.0):
    """The clumps, back ones first: each `(x, y, rx, ry, depth)`, depth 0 at the back (darker) to 1 in front."""
    bare = set(random.Random(len(clumps) * 7 + 3).sample(range(len(clumps)), math.ceil(burnt * len(clumps)))) if burnt > 0.0 else set()
    for ci, (cx, cy, rx, ry, depth) in enumerate(sorted(clumps, key=lambda c: c[4])):
        own = random.Random(rng.random())
        dead = ci in bare
        n = int(rx * ry * 1.15)
        pts = []
        for _ in range(n):
            a, r = own.random() * math.tau, math.sqrt(own.random())
            u, v = math.cos(a) * r, math.sin(a) * r
            pts.append((v, u, own.random(), own.randrange(3)))
        if dead:
            pts = pts[: n // 5]
        # From the foot of the clump up, so the upper sprays lie over the lower ones as leaves do.
        for v, u, j, kind in sorted(pts, key=lambda p: -p[0]):
            z = math.sqrt(max(0.0, 1.0 - u * u - v * v))
            lit = u * LIGHT[0] + v * LIGHT[1] + z * LIGHT[2]
            tone = 1.1 + 2.7 * lit + 0.9 * (depth - 0.5) + (j - 0.5) * 1.1
            dx = sway * (1 if (ci % 2 == 0) == (v < 0.1) else 0)
            if dead:
                cv.put(cx + u * rx + dx, cy + v * ry, ["17130f", "2b221a", "4a3a28"][kind])
            else:
                spray(cv, cx + u * rx + dx, cy + v * ry, round(tone), leaves, kind)


def edge(im, leaves):
    """Darken the crown's lower right rim one tone, so it stands off the ground without a line all round it."""
    px = im.load()
    out = im.copy()
    po = out.load()
    dark = rgb(leaves[0])
    known = {rgb(c) for c in leaves}
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3] == 0 or px[x, y][:3] not in known:
                continue
            right = x + 1 >= im.width or px[x + 1, y][3] == 0
            under = y + 1 >= im.height or px[x, y + 1][3] == 0
            if right or under:
                po[x, y] = dark + (255,)
    # Lone pixels are dust, not leaves.
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3] and not any(0 <= x + i < im.width and 0 <= y + j < im.height and px[x + i, y + j][3]
                    for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                po[x, y] = (0, 0, 0, 0)
    return out


def broadleaf(size, foot, spec, k, sway=0, burnt=0.0):
    """A leafy tree: `spec` in units of a tree 60 px tall, `k` its scale."""
    cv = Canvas(*size)
    rng = random.Random(spec["seed"])
    fx, fy = foot
    fork = (fx + spec.get("lean", 0) * k, fy - spec["bole"] * k)
    spots = (lambda j, y: (y * 7 + j * 3) % 11 < 2) if spec["bark"] is BIRCH else None
    clumps = [(fx + x * k, fy - y * k, rx * k, ry * k, d) for x, y, rx, ry, d in spec["crown"]]
    crown_back = [c for c in clumps if c[4] < 0.35]
    crown_front = [c for c in clumps if c[4] >= 0.35]
    crown(cv, crown_back, spec["leaves"], rng, 0, burnt)
    trunk(cv, (fx, fy), fork, spec["w"] * k, spec["bark"], spots)
    for cx, cy, rx, ry, d in clumps:
        limb(cv, fork, (cx, cy + ry * 0.2), max(1.0, spec["w"] * k * 0.5), 1.0, spec["bark"])
    crown(cv, crown_front, spec["leaves"], rng, sway, burnt)
    im = edge(cv.im, spec["leaves"])
    if "fruit" in spec and not burnt:
        px = im.load()
        own = random.Random(spec["seed"] + 5)
        greens = {rgb(c) for c in spec["leaves"][2:]}
        spots_ = [(x, y) for y in range(im.height) for x in range(im.width) if px[x, y][3] and px[x, y][:3] in greens]
        for x, y in own.sample(spots_, max(5, round(13 * k * k))):
            px[x, y] = rgb(spec["fruit"][0]) + (255,)
            if y + 1 < im.height and px[x, y + 1][3]:
                px[x, y + 1] = rgb(spec["fruit"][1]) + (255,)
    return im


def conifer(size, foot, spec, k, sway=0, burnt=0.0):
    """A spruce or a fir: a dark heart, then tiers of drooping boughs from the foot up, no two of one length, each a row of needle sprays."""
    cv = Canvas(*size)
    rng = random.Random(spec["seed"])
    fx, fy = foot
    tall, wide = spec["tall"] * k, spec["wide"] * k
    leaves = spec["leaves"]
    trunk(cv, (fx, fy), (fx, fy - tall * 0.95), spec["w"] * k, spec["bark"])
    foot_y = fy - spec["bole"] * k
    run = tall - spec["bole"] * k
    if burnt <= 0.0:
        for y in range(int(run)):
            half = wide * 0.62 * (1.0 - y / run) ** 0.9
            for x in range(-int(half), int(half) + 1):
                if rng.random() < 0.86:
                    cv.put(fx + x, foot_y - y, leaves[0 if x > 0 or rng.random() < 0.5 else 1])
    tiers = spec["whorls"]
    for i in range(tiers):
        h = i / (tiers - 1.0)
        for side in rng.sample((-1, 1, 0), 3):
            y0 = foot_y - run * h * 0.97 + (rng.random() - 0.5) * 3.0 * k
            r = wide * (1.0 - h) ** 0.85 * (0.66 + 0.46 * rng.random()) + 1.0
            if side == 0:
                r *= 0.45
            dead = rng.random() < burnt
            n = max(2, int(r * 1.15))
            for j in range(n, -1, -1):
                u = j / n
                x = fx + (side * u * r if side else (u - 0.5) * 2.0 * r) + (sway if h > 0.45 and u > 0.4 else 0)
                y = y0 + (4.6 - 2.0 * h) * k * u * u + (rng.random() - 0.5) * 1.6
                if dead:
                    if j % 4 == 0:
                        cv.put(x, y, "2b221a")
                    continue
                lit = (3.5 if side < 0 else (3.0 if side == 0 else 2.1)) - 0.9 * abs(u - 0.6) + (rng.random() - 0.5) * 1.5
                hang = 2 + int(rng.random() * 2.4 * max(0.6, k))
                for d in range(hang):
                    cv.put(x, y + d, leaves[max(0, min(5, round(lit - 0.95 * d)))])
                if rng.random() < 0.6:
                    cv.put(x + (side or 1), y + 1, leaves[max(0, min(5, round(lit - 0.6)))])
    for i in range(max(2, round(4 * k))):
        cv.put(fx + (sway if i > 1 else 0), fy - tall - i + 1, leaves[3 if i % 2 else 2])
    return edge(cv.im, leaves)


# The kinds, for a tree 60 px tall: x and y of a clump's middle from the foot, its radii, its depth.
KINDS = {
    "old_oak": {"draw": broadleaf, "seed": 11, "leaves": OAK, "bark": BARK, "w": 7.0, "bole": 17, "lean": -1, "crown": [
        (-13, 41, 9, 7, 0.1), (12, 43, 10, 8, 0.2), (0, 50, 9, 8, 0.3), (-19, 31, 8, 6, 0.6), (18, 31, 9, 6.5, 0.55), (-7, 37, 9, 7, 0.8), (8, 34, 8, 6, 0.9), (-3, 53, 7, 5, 0.75)]},
    "elm": {"draw": broadleaf, "seed": 23, "leaves": ELM, "bark": BARK, "w": 5.0, "bole": 20, "lean": 1, "crown": [
        (-6, 47, 8, 7, 0.1), (8, 45, 8, 8, 0.2), (1, 57, 7, 6, 0.4), (-10, 36, 7.5, 6, 0.65), (10, 34, 7, 5.5, 0.7), (0, 43, 7.5, 6.5, 0.85), (-3, 29, 5, 3.6, 0.9)]},
    "birch": {"draw": broadleaf, "seed": 37, "leaves": LIME, "bark": BIRCH, "w": 3.0, "bole": 24, "lean": 1.5, "crown": [
        (4, 47, 6.5, 6, 0.1), (-4, 42, 6, 6, 0.4), (3, 56, 5, 5.5, 0.6), (6, 36, 6, 5, 0.7), (-5, 52, 5, 4.6, 0.8), (-6, 31, 4.6, 4, 0.85), (2, 29, 4, 3, 0.9)]},
    "apple": {"draw": broadleaf, "seed": 41, "leaves": APPLE, "bark": BARK, "w": 4.6, "bole": 12, "lean": -2, "fruit": ["c8412f", "8c2a22"], "crown": [
        (-9, 30, 8, 6.5, 0.1), (9, 31, 8, 6.5, 0.3), (0, 37, 8.5, 6, 0.5), (-13, 23, 6, 4.6, 0.7), (12, 22, 6.5, 4.6, 0.7), (-1, 27, 8, 6, 0.9)]},
    "autumn": {"draw": broadleaf, "seed": 53, "leaves": AUTUMN, "bark": BARK, "w": 4.8, "bole": 17, "lean": 1, "crown": [
        (-8, 40, 8, 7, 0.1), (9, 41, 8, 7, 0.2), (1, 51, 7.5, 6.5, 0.5), (-13, 31, 6.5, 5, 0.65), (13, 30, 6, 5, 0.7), (0, 36, 8, 6.5, 0.9)]},
    "russet": {"draw": broadleaf, "seed": 67, "leaves": RUSSET, "bark": BARK, "w": 5.4, "bole": 16, "lean": 0, "crown": [
        (-11, 38, 8, 6.5, 0.1), (10, 40, 9, 7, 0.2), (-1, 47, 8, 6.5, 0.4), (-16, 29, 6.5, 5, 0.6), (15, 29, 7, 5, 0.6), (1, 33, 9, 6.5, 0.9)]},
    "spruce": {"draw": conifer, "seed": 71, "leaves": SPRUCE, "bark": BARK, "w": 3.6, "bole": 6, "tall": 60, "wide": 16, "whorls": 14},
    "fir": {"draw": conifer, "seed": 83, "leaves": FIR, "bark": BARK, "w": 4.0, "bole": 9, "tall": 50, "wide": 18, "whorls": 11},
}


def grow(name, size, foot, k, sway=0, burnt=0.0):
    spec = KINDS[name]
    return spec["draw"](size, foot, spec, k, sway, burnt)


# Which kind each new set is, and its scale: standing trees (a Structure: "tree" on a 0.7 plot, "oak" on 0.45), then decor.
STANDING = {"tree_6": ("old_oak", 0.92), "tree_7": ("elm", 0.92), "tree_8": ("birch", 0.94), "tree_9": ("spruce", 0.92), "tree_10": ("autumn", 0.92),
    "oak_4": ("apple", 1.05), "oak_5": ("elm", 0.76), "oak_6": ("birch", 0.82), "oak_7": ("old_oak", 0.80)}
DECOR = {"forest_oak_4": ("old_oak", 1.0), "forest_oak_5": ("elm", 0.96), "forest_oak_6": ("birch", 0.96), "forest_oak_7": ("russet", 0.98),
    "forest_pine_3": ("spruce", 0.96), "forest_pine_4": ("fir", 1.0),
    "town_oak_4": ("old_oak", 0.54), "town_oak_5": ("birch", 0.51), "town_oak_6": ("apple", 0.66), "town_oak_7": ("autumn", 0.52),
    "town_pine_3": ("spruce", 0.50), "town_pine_4": ("fir", 0.58)}
# The painted trees and bushes from before take calmer greens. Read from this commit, so a second run changes nothing.
BEFORE = "0e58b74e2"
OLD = {"buildings": ["tree_%d" % i for i in range(1, 6)] + ["oak_%d" % i for i in range(1, 4)],
    "decor": ["forest_oak_1", "forest_oak_2", "forest_oak_3", "forest_pine_1", "forest_pine_2", "town_oak_1", "town_oak_2", "town_oak_3", "town_pine_1",
        "town_pine_2", "bush_1", "bush_2", "bush_3", "bush_4", "bush_5"]}


def before(path):
    data = subprocess.run(["git", "show", "%s:%s" % (BEFORE, path)], cwd=ROOT, capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(data)).convert("RGBA")


def calmed(im, pull=0.45, sat=0.78):
    """The painted greens nearer the ground's: less blue-green, less loud. Bark, fruit and shadow stay."""
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a and g > r and g > b + 6:
                h, sa, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
                h += (92.0 / 360.0 - h) * pull
                px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h, sa * sat, v)) + (a,)
    return out


def in_leaves(im, leaves):
    """The fallen tree's bit of green, in another tree's leaves."""
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a and g > r and g > b + 6:
                px[x, y] = rgb(leaves[min(4, g // 32)]) + (255,)
    return out


def framed(kind, k, fallen, fallen_anchor, under, foot_up):
    """A set's pictures on one canvas that holds them all: `under` px below the anchor, the trunk's foot `foot_up` px above it."""
    big, at = (160, 160), (80, 120)
    foot = (at[0], at[1] - foot_up)
    pics = {"intact": grow(kind, big, foot, k), "damaged": grow(kind, big, foot, k, 0, 0.42), "sway": grow(kind, big, foot, k, 1)}
    down = Image.new("RGBA", big, (0, 0, 0, 0))
    down.paste(in_leaves(fallen, KINDS[kind]["leaves"]), (at[0] - fallen_anchor[0], at[1] - fallen_anchor[1]))
    pics["fallen"] = down
    boxes = [p.getbbox() for p in pics.values()]
    box = (min(b[0] for b in boxes) - 1, min(b[1] for b in boxes) - 1, max(b[2] for b in boxes) + 1, at[1] + under)
    assert max(b[3] for b in boxes) <= box[3], (kind, boxes)
    return {n: p.crop(box) for n, p in pics.items()}, [at[0] - box[0], at[1] - box[1]]


def put_row(path, rows):
    manifest = json.loads(path.read_text(encoding="utf-8"))
    manifest.update(rows)
    lines = ",\n".join("\t%s: %s" % (json.dumps(k), json.dumps(v)) for k, v in manifest.items())
    path.write_text("{\n%s\n}\n" % lines, encoding="utf-8", newline="\n")


def write():
    for folder, names in OLD.items():
        for name in names:
            for p in sorted((ART / folder / name).glob("*.png")):
                calmed(before(p.relative_to(ROOT).as_posix())).save(p)
    rows = {}
    for name, (kind, k) in STANDING.items():
        base = "tree" if name.startswith("tree") else "oak"
        old = json.loads((ART / "buildings" / "manifest.json").read_text(encoding="utf-8"))[base + "_1"]
        pics, anchor = framed(kind, k, before("assets/pixellab/buildings/%s_1/ruins.png" % base), old["anchor"], 10, 11 if base == "tree" else 8)
        size = pics["intact"].size
        home = ART / "buildings" / name
        home.mkdir(exist_ok=True)
        pics["intact"].save(home / "intact.png")
        pics["damaged"].save(home / "damaged.png")
        pics["fallen"].save(home / "ruins.png")
        idle = Image.new("RGBA", (size[0] * 4, size[1]), (0, 0, 0, 0))
        for i, n in enumerate(("intact", "intact", "sway", "sway")):
            idle.paste(pics[n], (i * size[0], 0))
        idle.save(home / "idle.png")
        rows[name] = dict(old, size=list(size), anchor=anchor, fps=2)
    put_row(ART / "buildings" / "manifest.json", rows)
    rows = {}
    old = json.loads((ART / "decor" / "manifest.json").read_text(encoding="utf-8"))
    for name, (kind, k) in DECOR.items():
        base = name[:-1] + "1"
        pics, anchor = framed(kind, k, before("assets/pixellab/decor/%s/stump.png" % base), old[base]["anchor"], 3, 0)
        home = ART / "decor" / name
        home.mkdir(exist_ok=True)
        pics["intact"].save(home / "intact.png")
        pics["fallen"].save(home / "stump.png")
        rows[name] = dict(old[base], size=list(pics["intact"].size), anchor=anchor)
    put_row(ART / "decor" / "manifest.json", rows)
    print("wrote %d trees, calmed %d" % (len(STANDING) + len(DECOR), sum(len(v) for v in OLD.values())))


def main():
    if "--out" in sys.argv:
        out = Path(sys.argv[sys.argv.index("--out") + 1])
        sheet = Image.new("RGB", (1960, 860), (150, 128, 88))
        for x in range(1960):
            for y in range(430, 860):
                sheet.putpixel((x, y), (116, 138, 58))
        x = 4
        for name in KINDS:
            a = grow(name, (60, 72), (30, 68), 1.0).resize((240, 288), 0)
            b = grow(name, (32, 40), (16, 37), 0.52).resize((128, 160), 0)
            d = grow(name, (60, 72), (30, 68), 1.0, 0, 0.45).resize((240, 288), 0)
            sheet.paste(a, (x, 0), a)
            sheet.paste(b, (x + 50, 270), b)
            sheet.paste(d, (x, 440), d)
            x += 243
        sheet.save(out)
        return
    write()


if __name__ == "__main__":
    main()
