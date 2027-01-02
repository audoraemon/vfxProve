"""What catapult stones do to the War Field's town wall (2027-01-02, battle visuals, round 5): patches laid over the whole wall's pictures.

usage: python tools/dev/landmarks/war_wall_hurt.py [--sheet=file.png]     (from the project root; needs numpy, scipy, PIL)
Writes assets/pixellab/warfield/siege.png and siege.json. One patch for each of the six merlons in a slice of the wall (war_wall.py: it repeats every 3 units), for each of
LEVELS and in two ways: the struck wall's picture against the whole one's. A patch has the changed pixels alone: in the sheet's left half their new colours (clear where the wall
is gone and the field is seen through it), in its right half, at the same place, white wherever a pixel changes (main()). The heap at the wall's foot is in them too: what stands
there (barrels, a lean-to) is covered by it and not cut away. With them: the three whole runs as the atlas has them, and the catapult's stone, broken.
"""
import json, os, sys
from multiprocessing import Pool

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from war_wall import *

LEVELS, WAYS, MERLONS = 2, 2, 6
SIZE, AT = (300, 300), (110, 262)


def at_merlon(j):
    """The middle of merlon j, counted from the slice's south end to the north."""
    return -1.25 - 0.5 * j


def struck(level, j, way):
    """level 1: a merlon is off and its neighbour chipped; level 2: the parapet is down to the walk, the walk's inner edge broken, the face cracked, a heap at the foot."""
    m = Model(THICK, 5.0, 66, 1.6)
    rampart(m, -6.6, 1.6)
    if level == 0:
        return m
    k, c, s = -THICK, at_merlon(j), (1 if way else -1)
    seed = 100 * j + 7 * way + level
    r = lambda i, n: rnd(seed, i, n)
    m.bite(k + .07, c, WALK + 15, 7.5, seed, 0.8); m.bite(k + .07, c + .12 * s, WALK + 10, 5.5, seed + 1, 0.8); m.bite(k + .07, c - .44 * s, WALK + 16, 5.0, seed + 2)
    m.rubble([(k + .30 + .42 * r(i, 1), c - .05 * s + 1.0 * (r(i, 2) - .5)) for i in range(11)], seed, (2, 6), WALK)
    if level >= 2:
        for dy, z, big in ((0, 9, 11), (.34 * s, 8, 9.5), (-.36 * s, 11, 9), (.10 * s, 1, 8), (.40 * s, 15, 9), (.26 * s, 13, 8)):
            m.bite(k + .05, c + dy, WALK + z, big, seed + 11 + int(90 * abs(dy)), 0.9)
        m.rubble([(k + .22 + .70 * r(i, 3) ** 1.3, c + 1.7 * (r(i, 4) - .5)) for i in range(24)], seed + 3, (2, 7), WALK)
        m.bite(.06, c + .12 * s, WALK, 6.5, seed + 21); m.bite(.06, c - .18 * s, WALK + 1, 4.5, seed + 22)
        m.rubble([(.12 + .42 * r(i, 5) ** 1.2, c + 1.5 * (r(i, 6) - .5)) for i in range(22)], seed + 4, (2, 6))
    return m


def view(level, j, way):
    c, s = at_merlon(j), (1 if way else -1)
    pl = Plate(SIZE, AT); q = lambda y, z: pl.spot(0, y, z)
    look = dict(cracks=[q(c + .05 * s, 36) + (25, 6), q(c - .34 * s, 38) + (15, 5)]) if level == 2 else {}
    out, solid, pl, info = picture(struck(level, j, way), SIZE, AT, rings=arches(-5, 1), **look)
    return whole(out, solid), pl.spot(0, c, 0)


_plain = None


def patch(of):
    global _plain
    level, j, way = of
    if _plain is None:
        _plain = view(0, 0, 0)[0]
    a = _plain
    b, foot = view(level, j, way)
    row, col = np.indices(b.shape[:2]); row, col = row - foot[1], col - foot[0]
    lab, n = nd.label(b[..., 3] > 0, structure=np.ones((3, 3)))         # no crumb hangs in the air over the parapet
    for i in range(1, n + 1):
        on = lab == i
        if on.sum() < 60 and (row + col / 2)[on].max() < -2 * 32 * THICK / 2 - WALK + 3:
            b[on] = 0
    d = (np.abs(a.astype(int) - b.astype(int)).max(-1) > 0)
    d &= (col > -98) & (col < 52)                                       # (the parapet stands 42 px to the left of the face under it)
    if level == 1:
        d &= row + col / 2 < -WALK                                      # (nothing but the parapet and the walk)
    lab, n = nd.label(d, structure=np.ones((3, 3)))                     # lonely specks are noise too
    big = np.bincount(lab.ravel()); d &= big[lab] >= 4
    ys, xs = np.nonzero(d); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    new = b.copy(); new[~d] = 0
    return new[y0:y1, x0:x1], d[y0:y1, x0:x1], (foot[0] - x0, foot[1] - y0)


def shards(way):
    """The stone itself where it came down among the men: broken in two or three, and its crumbs."""
    m = Model(2.0, 2.0, 24, 0.6)
    r = lambda i, n: rnd(500 + way, i, n)
    dx, dy = ((.27, .07), (.06, .25), (.20, -.14))[way]                         # (how its pieces lie to each other: never three pictures in one row)
    for i in range(2 + way % 2):
        x, y, a = -0.9 + dx * (i - .5) + .1 * r(i, 1), -0.9 + dy * (i - .5) + .1 * r(i, 2), (.115, .095, .07)[i]
        m.round(x, y, a, 0, int(26 * a) + 2, STONE)
        m.bite(x + a, y - a * (1 if i else -1), int(26 * a), 2.2, 510 + 7 * way + i, 0.9); m.bite(x - a, y + a * .5, int(26 * a), 1.8, 530 + 7 * way + i, 0.9)
    m.rubble([(-0.9 + (.25 + .45 * r(i, 3)) * np.cos(2.4 * i + way), -0.9 + (.25 + .45 * r(i, 3)) * np.sin(2.4 * i + way)) for i in range(9)], 540 + way, (1, 3))
    out, solid, pl, info = picture(m, (160, 120), (80, 100), walk=False)
    a = whole(out, solid); ys, xs = np.nonzero(a[..., 3]); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    f = pl.spot(-0.9, -0.9, 0)
    return a[y0:y1, x0:x1], (f[0] - x0, f[1] - y0)


def main():
    """Left half of the sheet: the new colours, the whole runs and the broken stones. Right half: the patches' masks, each as far to the right of its colours."""
    half = 512
    sheet, notes, x, y, tall = np.zeros((1400, 2 * half, 4), np.uint8), {}, 0, 0, 0

    def lay(name, new, foot, mask=None):
        nonlocal x, y, tall
        h, w = new.shape[:2]
        if x + w > half:
            x, y, tall = 0, y + tall + 1, 0
        sheet[y:y + h, x:x + w] = new
        if mask is not None:
            sheet[y:y + h, half + x:half + x + w][mask] = 255
        notes[name] = {"rect": [x, y, w, h], "foot": [int(foot[0]), int(foot[1])]}
        x += w + 1; tall = max(tall, h)

    atlas = np.asarray(Image.open("assets/pixellab/warfield/atlas.png").convert("RGBA")); places = json.load(open("assets/pixellab/warfield/atlas.json"))
    for n in ("curtain_run_a", "curtain_run_b", "curtain_run_c"):
        (ax, ay, w, h), foot = places[n]["rect"], places[n]["anchor"]
        lay(n, atlas[ay:ay + h, ax:ax + w], foot)
    for way in range(3):
        lay("stone_" + "abc"[way], *shards(way))
    all_ = [(level, j, way) for level in range(1, LEVELS + 1) for j in range(MERLONS) for way in range(WAYS)]
    with Pool(4) as pool:
        made = pool.map(patch, all_, 1)
    for (level, j, way), (new, d, foot) in zip(all_, made):
        lay("hurt%d_%d%s" % (level, j, "ab"[way]), new, foot, d)
        print("hurt%d_%d%s" % (level, j, "ab"[way]), d.shape[1], d.shape[0], int(d.sum()), "gone", int((d & (new[..., 3] == 0)).sum()))
    sheet = sheet[:y + tall]
    Image.fromarray(sheet, "RGBA").save("assets/pixellab/warfield/siege.png", optimize=True)
    json.dump(notes, open("assets/pixellab/warfield/siege.json", "w", newline="\n"), indent=1)
    print("sheet", sheet.shape)
    to = next((a[8:] for a in sys.argv[1:] if a.startswith("--sheet=")), None)
    if to:
        show(to)


def show(to):
    """Every patch laid on a whole stretch, side by side, three times as large."""
    a = view(0, 0, 0)[0]; notes = json.load(open("assets/pixellab/warfield/siege.json")); s = np.asarray(Image.open("assets/pixellab/warfield/siege.png"))
    pl = Plate(SIZE, AT); cells = []
    for name, n in notes.items():
        if not name.startswith("hurt"):
            continue
        b = a.copy(); j = int(name[6]); f = pl.spot(0, at_merlon(j), 0); x, y, w, h = n["rect"]; mx, my = x + 512, y
        x0, y0 = f[0] - n["foot"][0], f[1] - n["foot"][1]
        on = s[my:my + h, mx:mx + w, 3] > 0; b[y0:y0 + h, x0:x0 + w][on] = s[y:y + h, x:x + w][on]
        cells.append(b[f[1] - 105:f[1] + 35, f[0] - 84:f[0] + 40])
    out = Image.new("RGB", (6 * 124 * 2, 4 * 140 * 2), (92, 108, 62))
    for i, c in enumerate(cells):
        im = Image.fromarray(c, "RGBA").resize((248, 280), 0); out.paste(im, ((i // 2 % 6) * 248, (i // 12 * 2 + i % 2) * 280), im)
    out.save(to)


if __name__ == "__main__":
    main()
