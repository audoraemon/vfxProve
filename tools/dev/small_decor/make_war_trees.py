"""Grow the War Field's trees (assets/pixellab/warfield/trees/<name>.png and trees.json): the towns' kinds (make_trees.py), each grown again with its boughs
elsewhere, from young trees for a wood's edge to giants for its heart. Also the ridge's rock (ridge.png), the towns' cliff (make_cliff.py) grown taller.

    python -P tools/dev/small_decor/make_war_trees.py [--out sheet.png]

Pure: the same names give the same trees.
"""
import json
import random
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.append(str(HERE))
import make_cliff  # noqa: E402
import make_trees as mt  # noqa: E402

HOME = HERE.parents[2] / "assets" / "pixellab" / "warfield"
# Two kinds the towns do not have: the full round crowns of a wood that has never been cut.
FULL = [(-8, 24, 8, 6, 0.1), (9, 25, 8, 6, 0.15), (0, 30, 9, 7, 0.2), (-14, 34, 8, 7, 0.3), (14, 35, 8, 7, 0.32), (-6, 43, 10, 8, 0.4), (8, 45, 10, 8, 0.45),
    (0, 54, 9, 7, 0.5), (-12, 27, 6, 5, 0.7), (12, 28, 6.5, 5, 0.72), (-9, 39, 8, 6.5, 0.8), (7, 38, 8.5, 6.5, 0.85), (-1, 48, 8, 6, 0.9), (0, 31, 8, 6, 0.95)]
KINDS = dict(mt.KINDS,
    beech={"draw": mt.broadleaf, "seed": 1, "leaves": mt.OAK, "bark": mt.BARK, "w": 6.0, "bole": 14, "lean": 0, "crown": FULL},
    lime={"draw": mt.broadleaf, "seed": 1, "leaves": mt.APPLE, "bark": mt.BARK, "w": 5.4, "bole": 13, "lean": 0,
        "crown": [(x * 0.86, y * 1.04, rx, ry, d) for x, y, rx, ry, d in FULL]})
# name: kind, scale, seed.
TREES = {
    "beech_1": ("beech", 1.30, 91), "beech_2": ("beech", 1.14, 92), "beech_3": ("beech", 1.0, 93), "lime_1": ("lime", 1.24, 94), "lime_2": ("lime", 1.05, 95),
    "lime_3": ("lime", 0.90, 96), "young_beech_1": ("beech", 0.56, 97), "young_lime_1": ("lime", 0.50, 98),
    "giant_oak_1": ("old_oak", 1.42, 101), "giant_oak_2": ("old_oak", 1.30, 102), "giant_elm_1": ("elm", 1.32, 103), "giant_spruce_1": ("spruce", 1.42, 104),
    "giant_spruce_2": ("spruce", 1.24, 105), "giant_fir_1": ("fir", 1.36, 106),
    "oak_1": ("old_oak", 1.06, 111), "oak_2": ("old_oak", 0.94, 112), "oak_3": ("old_oak", 1.0, 113), "elm_1": ("elm", 1.04, 114), "elm_2": ("elm", 0.92, 115),
    "birch_1": ("birch", 1.0, 116), "birch_2": ("birch", 0.90, 117), "russet_1": ("russet", 0.98, 118), "autumn_1": ("autumn", 0.96, 119),
    "spruce_1": ("spruce", 1.04, 120), "spruce_2": ("spruce", 0.92, 121), "fir_1": ("fir", 1.06, 122), "fir_2": ("fir", 0.94, 123),
    "young_oak_1": ("old_oak", 0.56, 131), "young_oak_2": ("old_oak", 0.48, 132), "young_elm_1": ("elm", 0.52, 133), "young_birch_1": ("birch", 0.54, 134),
    "young_spruce_1": ("spruce", 0.56, 135), "young_spruce_2": ("spruce", 0.44, 136), "young_fir_1": ("fir", 0.52, 137),
    "apple_1": ("apple", 0.92, 141), "apple_2": ("apple", 0.86, 142), "apple_3": ("apple", 0.98, 143),
}


def varied(kind, seed):
    """The kind with its boughs moved a little, now and then mirrored."""
    spec = dict(KINDS[kind], seed=seed)
    rng = random.Random(seed * 7)
    if "crown" in spec:
        side = rng.choice((-1, 1))
        spec["crown"] = [(side * x + rng.uniform(-2.4, 2.4), y + rng.uniform(-2.2, 2.2), rx * rng.uniform(0.88, 1.14), ry * rng.uniform(0.88, 1.14), d)
            for x, y, rx, ry, d in spec["crown"]]
        spec["lean"] = side * spec.get("lean", 0) + rng.uniform(-0.8, 0.8)
    else:
        spec["wide"] *= rng.uniform(0.92, 1.12)
        spec["whorls"] += rng.choice((-1, 0, 1))
    return spec


def grow(kind, k, seed):
    spec = varied(kind, seed)
    size, foot = (220, 200), (110, 180)
    im = spec["draw"](size, foot, spec, k)
    box = im.getbbox()
    return im.crop(box), [foot[0] - box[0], foot[1] - box[1]]


def ridge():
    """The towns' cliff, tall enough for the ridge's highest face, with no boulders of a pool at its foot."""
    make_cliff.FACE, make_cliff.H = 104, 112
    return make_cliff.paint().crop((0, 0, make_cliff.W, 96))


def main():
    pics = {n: grow(*t) for n, t in TREES.items()}
    rock = ridge()
    if "--out" in sys.argv:
        sheet = Image.new("RGB", (1536, 700), (98, 132, 62))
        x = y = row = 0
        for im, _ in pics.values():
            if x + im.width > sheet.width // 2:
                x, y, row = 0, y + row + 3, 0
            sheet.paste(im, (x, y), im)
            x, row = x + im.width + 3, max(row, im.height)
        sheet.paste(rock, (0, y + row + 6), rock)
        sheet.crop((0, 0, 768, 350)).resize((1536, 700), 0).save(sys.argv[sys.argv.index("--out") + 1])
        print("used", y + row + 6 + rock.height)
        return
    (HOME / "trees").mkdir(exist_ok=True)
    for n, (im, _) in pics.items():
        im.save(HOME / "trees" / ("%s.png" % n))
    rows = ",\n".join(' "%s": %s' % (n, json.dumps({"anchor": a})) for n, (_, a) in pics.items())
    (HOME / "trees" / "trees.json").write_text("{\n%s\n}\n" % rows, encoding="utf-8", newline="\n")
    rock.save(HOME / "ridge.png")
    print("%d trees and the ridge" % len(pics))


if __name__ == "__main__":
    main()
