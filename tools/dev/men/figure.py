"""What a soldier's frame is made of: where his head is, which pixels are his headgear, his shield, his cloth, his weapon (tools/dev/men/make_looks.py)."""
import colorsys
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import make_people_hd as hd  # noqa: E402

SE, NE = "south-east", "north-east"
CLEAR = (0, 0, 0, 0)
# Where the headgear is in one clean frame of each kind and view: (move, frame, box x0, y0, x1, y1 with the outline, the first row under the chin).
HEADS = {
    "crusader_footman": {SE: ("walk", 5, (10, 4, 19, 9), 14), NE: ("walk", 0, (10, 3, 19, 12), 14)},
    "pikeman": {SE: ("walk", 0, (8, 3, 21, 9), 14), NE: ("walk", 0, (11, 3, 24, 9), 14)},
    "crossbowman": {SE: ("walk", 0, (11, 5, 19, 13), 14), NE: ("walk", 0, (11, 5, 19, 13), 14)},
    "flagellant": {SE: ("run", 0, (8, 3, 19, 13), 14), NE: ("run", 0, (10, 3, 20, 13), 14)},
    "militia_spear": {SE: ("walk", 0, (13, 3, 22, 9), 14), NE: ("walk", 0, (9, 3, 20, 9), 14)},
    "militia_archer": {SE: ("walk", 0, (11, 2, 20, 12), 13), NE: ("walk", 0, (11, 2, 20, 12), 13)},
    "zealot_brawler": {SE: ("run", 0, (11, 2, 22, 9), 12), NE: ("run", 0, (10, 2, 20, 10), 11)},
    "shield_veteran": {SE: ("walk", 0, (10, 4, 19, 7), 12), NE: ("walk", 0, (10, 3, 18, 10), 11)},
}


def hsv(p):
    return colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)


def far(a, b):
    """How unlike two pixels are (0: the same)."""
    if (a[3] == 0) != (b[3] == 0):
        return 999
    return 0 if a[3] == 0 else abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])


def dark(p):
    return p[3] > 0 and max(p[:3]) < 34


def at(im, x, y):
    return im.getpixel((x, y)) if 0 <= x < im.width and 0 <= y < im.height else CLEAR


def frames(kind, state, view):
    return [hd.dressed(kind, f) for f in hd.own_frames(kind, state, view)]


_refs = {}


def reference(kind, view):
    if (kind, view) not in _refs:
        state, i, box, chin = HEADS[kind][view]
        _refs[(kind, view)] = (frames(kind, state, view)[i], box, chin)
    return _refs[(kind, view)]


def find_head(im, kind, view):
    """How far the head of `im` is from where it is in the clean frame: (dx, dy, the share of it that was found again)."""
    ref, (x0, y0, x1, y1), chin = reference(kind, view)
    want = [(x, y, ref.getpixel((x, y))) for y in range(y0, chin) for x in range(x0, x1 + 1) if ref.getpixel((x, y))[3]]
    best = (-1e9, 0, 0)
    for dy in range(-4, 20):
        for dx in range(-12, 13):
            s = 0.0
            for x, y, p in want:
                q = at(im, x + dx, y + dy)
                d = far(p, q)
                s += 1.0 if d < 60 else 0.4 if d < 140 else -0.6 if q[3] == 0 else 0.0
            s -= 0.02 * (abs(dx) + abs(dy))
            if s > best[0]:
                best = (s, dx, dy)
    return best[1], best[2], best[0] / len(want)


def islands(im, ok):
    """The parts of the picture whose pixels are `ok`, joined by their sides."""
    left = {(x, y) for y in range(im.height) for x in range(im.width) if im.getpixel((x, y))[3] and ok(im.getpixel((x, y)))}
    out = []
    while left:
        todo, part = [left.pop()], []
        while todo:
            x, y = todo.pop()
            part.append((x, y))
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if n in left:
                    left.remove(n)
                    todo.append(n)
        out.append(part)
    return out
