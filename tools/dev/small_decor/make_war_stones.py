"""Cut the War Field's loose stones (assets/pixellab/warfield/stones/*.png + stones.json) from the same rock as its ridge (make_cliff.py): solid
blocks with flat sides, seen from the field's own angle and lit from the upper left, bedded and cracked like the faces they fell from.

    python tools/dev/small_decor/make_war_stones.py [--out sheet.png]     (from the project root; needs PIL and numpy)

make_warfield_atlas.py packs them as wild_<name>. The same run gives the same pixels.
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_cliff import GRASS, MOSS, ROCK, rgb

HOME = Path("assets/pixellab/warfield/stones")
# x right, y toward the viewer, z up; the field is seen from 30 degrees above the ground.
VIEW = np.array([0.0, math.cos(math.radians(30)), math.sin(math.radians(30))])
UP = np.array([0.0, -math.sin(math.radians(30)), math.cos(math.radians(30))])
LIGHT = np.array([-0.62, 0.30, 0.72])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

# name: (seed, blocks as (x, y, half width, half depth, height))
STONES = {
    "stone_1": (3, [(-2.5, 0.0, 10.0, 8.0, 15.0), (8.5, 5.5, 5.6, 5.0, 7.0)]),
    "stone_2": (11, [(-5.6, -3.0, 7.6, 6.8, 12.5), (6.6, -2.0, 7.6, 6.2, 14.5), (0.5, 5.8, 6.2, 4.6, 7.5)]),
    "stone_3": (17, [(1.0, 0.0, 7.4, 6.4, 19.0), (-7.0, 4.4, 4.2, 3.6, 5.5)]),
    "stone_4": (29, [(0.0, 0.0, 12.5, 9.0, 11.0)]),
    "stone_5": (37, [(-3.0, 0.0, 7.5, 6.5, 9.0), (6.5, 2.0, 4.5, 4.0, 7.0), (2.0, 6.5, 2.6, 2.4, 3.0)]),
    "stone_6": (43, [(0.0, 0.0, 5.6, 5.0, 6.5), (6.0, 2.5, 2.8, 2.6, 3.0)]),
}
W, H, FOOT = 48, 44, (24, 34)


def block(rng, x, y, w, d, h):
    """A block's sides as planes (normal, how far out from its middle on the ground): a broken box, its edges knocked off."""
    planes = []
    turn = rng.uniform(-0.35, 0.35) + math.pi / 4
    for k in range(4):
        a = turn + k * math.pi / 2 + rng.uniform(-0.18, 0.18)
        planes.append((np.array([math.cos(a), math.sin(a), rng.uniform(0.04, 0.12 if h > 1.8 * w else 0.42)]), 0.86))
    for k in range(5):
        a = rng.uniform(0, math.tau)
        planes.append((np.array([math.cos(a), math.sin(a), rng.uniform(0.3, 1.1)]), rng.uniform(0.96, 1.18)))
    planes.append((np.array([rng.uniform(-0.3, 0.3), rng.uniform(-0.25, 0.25), 1.0]), 1.0))
    out = []
    for n, far in planes:
        n = n / np.linalg.norm(n)
        # Out in the stretched body's own measure: `far` times where the plane would touch an ellipsoid of these sizes.
        reach = math.sqrt((n[0] * w) ** 2 + (n[1] * d) ** 2 + (n[2] * h) ** 2)
        out.append((n, far * reach * 0.94 + n[0] * x + n[1] * y))
    out.append((np.array([0.0, 0.0, -1.0]), 0.0))
    return out


def paint(seed, blocks):
    rng = random.Random(seed)
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    bodies = [block(rng, *b) for b in blocks]
    tone = np.full((H, W), np.nan)
    face = np.full((H, W), -1)
    high = np.zeros((H, W))
    level = np.zeros((H, W))
    for y in range(H):
        for x in range(W):
            p0 = np.array([x + 0.5 - FOOT[0], 0.0, 0.0]) + (FOOT[1] - y - 0.5) * UP
            best = -1e9
            for bi, planes in enumerate(bodies):
                near, far, hit = 1e9, -1e9, -1
                for i, (n, d) in enumerate(planes):
                    s, room = float(n @ VIEW), d - float(n @ p0)
                    if s > 1e-6:
                        if room / s < near:
                            near, hit = room / s, i
                    elif s < -1e-6:
                        far = max(far, room / s)
                    elif room < 0:
                        near = -1e9
                if near >= far and near > best and hit >= 0:
                    best = near
                    n = planes[hit][0]
                    p = p0 + near * VIEW
                    face[y, x], high[y, x], level[y, x] = bi * 100 + hit, p[2], n[2]
                    tone[y, x] = 1.5 + 4.1 * max(0.0, float(n @ LIGHT))
    lines = [rng.uniform(0, 9) for _ in range(3)]
    for y in range(H):
        for x in range(W):
            if face[y, x] < 0:
                continue
            t = tone[y, x] + (rng.random() - 0.5) * 0.7
            z = high[y, x] + 0.7 * math.sin(x * 0.33 + lines[0])
            # Beds: a dark line and the lit edge under it, on the sides only.
            if level[y, x] < 0.72:
                at = (z + lines[1]) % 4.6
                t += -1.2 if at < 0.8 else (0.5 if at > 3.8 else 0.0)
            # An edge between two sides: lit where the upper one ends, dark where another block stands before it.
            up = face[y - 1, x] if y else -1
            if up >= 0 and up != face[y, x]:
                t += 0.7 if up // 100 == face[y, x] // 100 else 0.0
            down = face[y + 1, x] if y + 1 < H else -1
            if down >= 0 and down // 100 != face[y, x] // 100:
                t -= 1.4
            t -= 1.2 * max(0.0, 1.0 - high[y, x] / 2.6)
            rim = down < 0 or (x + 1 < W and face[y, x + 1] < 0)
            left = up < 0 or (x and face[y, x - 1] < 0)
            c = rgb(ROCK[max(1, min(6, round(t)))])
            if level[y, x] > 0.55 and high[y, x] > 3 and math.sin(x * 0.9 + lines[2]) + math.sin(y * 1.3 + x * 0.4) + rng.random() > 1.35:
                c = rgb(MOSS[max(0, min(2, round(t - 3.0)))])
            if rim:
                c = rgb(ROCK[0])
            elif left:
                c = rgb(ROCK[1 if up < 0 and level[y, x] < 0.6 else 2])
            px[x, y] = c + (255,)
    # Grass grown up around the foot.
    for x in range(W):
        ys = [y for y in range(H) if face[y, x] >= 0]
        if ys and rng.random() < 0.62:
            for k in range(rng.choice((1, 1, 2, 3))):
                px[x, ys[-1] - k] = rgb(GRASS[min(2, k)]) + (255,)
    box = im.getbbox()
    return im.crop(box), [FOOT[0] - box[0], box[3] - box[1] - 3]


def main():
    pics = {n: paint(*s) for n, s in STONES.items()}
    if "--out" in sys.argv:
        sheet = Image.new("RGB", (6 * 50, 48), (98, 140, 62))
        for i, (im, _) in enumerate(pics.values()):
            sheet.paste(im, (i * 50 + 4, 44 - im.height), im)
        sheet.resize((sheet.width * 4, sheet.height * 4), 0).save(sys.argv[sys.argv.index("--out") + 1])
        print({n: im.size for n, (im, _) in pics.items()})
        return
    HOME.mkdir(exist_ok=True)
    for n, (im, _) in pics.items():
        im.save(HOME / ("%s.png" % n))
    (HOME / "stones.json").write_text("{\n%s\n}\n" % ",\n".join(' "%s": %s' % (n, json.dumps({"anchor": a})) for n, (_, a) in pics.items()), encoding="utf-8", newline="\n")
    print("%d stones" % len(pics))


if __name__ == "__main__":
    main()
