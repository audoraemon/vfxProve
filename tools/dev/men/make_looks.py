"""The Crusade War's foot soldiers, not all alike (docs/superpowers/specs/2026-12-31-kak-war-men-look-design.md): each kind's own frames in several looks (head, shield, cloth, height), with the
poses of standing men and of men under arrows, packed into assets/pixellab/people_hd/looks.png + looks.json for PeopleArt.

Usage (from the project root): python tools/dev/men/make_looks.py [--check] [--sheet=DIR]
  --check      only says whether the sheet is the one these files make
  --sheet=DIR  also writes one picture a kind with every frame of every look, enlarged
"""
import copy
import json
import math
import sys
from multiprocessing import Pool
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from figure import *  # noqa: E402,F403
from gear import BOARDS, GEAR, rgba  # noqa: E402

CELL, COLS = hd.CELL, hd.COLS
DIRS = hd.DIRS
CREW = ["push", "haul", "load"]
# The rows of a look's block, each in the four facings. `idle` holds the breath's four frames and then LOOK, SHIFT, LIFT, COVER (PeopleArt.Alive); `under` is the walk under arrows.
ROWS = ["idle", "walk", "under", "swing", "death", "getup", "limp"]
# head, shield, cloth, taller (1) or shorter (-1). The first is the soldier as he always was.
LOOKS = {
    "crusader_footman": [("", "", "", 0), ("kettle", "gold", "cream", 0), ("nasal", "", "grey", 1), ("great", "half", "", 1), ("coif", "steel", "mud", -1), ("kettle", "worn", "mud", 0),
                         ("nasal", "half", "cream", -1), ("", "steel", "cream", 1), ("great", "", "grey", 0), ("coif", "gold", "", 0)],
    "militia_spear": [("", "", "", 0), ("cap", "", "brown", 0), ("hood", "", "grey", 1), ("iron", "", "pale", 0), ("bare", "", "dark", -1), ("", "", "pale", 1), ("cap", "", "", -1),
                      ("hood", "", "pale", 0), ("iron", "", "brown", 1), ("bare", "", "", 0)],
    "pikeman": [("", "", "", 0), ("steel", "", "cream", 1), ("felt", "", "grey", 0), ("steel", "", "mud", -1), ("", "", "cream", 0)],
    "crossbowman": [("", "", "", 0), ("kettle", "", "cream", 1), ("leather", "", "grey", 0), ("round", "", "mud", 0), ("mail", "", "", -1)],
    "flagellant": [("", "", "", 0), ("", "", "sack", 1), ("", "", "grey", -1), ("", "", "cream", 0)],
    "militia_archer": [("", "", "", 0), ("brownhood", "", "grey", 1), ("iron", "", "pale", 0), ("straw", "", "", 0), ("greyhood", "", "pale", -1)],
    "zealot_brawler": [("", "", "", 0), ("black", "", "brown", 1), ("ginger", "", "grey", 0), ("band", "", "dark", 0), ("cap", "", "", -1)],
    "shield_veteran": [("", "", "", 0), ("iron", "god", "", 1), ("hood", "dark", "", 0), ("band", "pale", "", 0), ("iron", "cross", "", -1)],
}
FEARLESS = {"flagellant"}  # (they do not cover themselves)
NO_SHIELD = {("crusader_footman", "swing", 5), ("crusader_footman", "swing", 6), ("crusader_footman", "swing", 7)}  # (the blade lies before it)


def paint(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def lay(im, x0, y0, rows, keep=()):
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != "." and (x0 + i, y0 + j) not in keep:
                paint(im, x0 + i, y0 + j, rgba(c))


# --- What stands before the head: a blade, a shaft, a bow ---------------------------------------------------------------------------------------------------------------------------

def blade(p):
    return p[3] and min(p[:3]) > 196 and p[2] >= p[0]


def shaft(p):
    h, s, v = hsv(p)
    return p[3] and ((s > 0.55 and 0.02 < h < 0.075 and 0.2 < v < 0.75) or (s > 0.2 and 0.55 < h < 0.68 and v > 0.6))


def before(im, kind, box):
    """The pixels of a weapon held up before (or beside) the head: they are drawn over any headgear."""
    x0, y0, x1, y1 = box
    of = {"crusader_footman": blade, "militia_spear": shaft, "pikeman": shaft, "militia_archer": shaft}.get(kind)
    out = set()
    if of is None:
        return out
    for part in islands(im, of):
        ys, xs = [y for _, y in part], [x for x, _ in part]
        if max(ys) - min(ys) >= 7 and (max(ys) > y1 + 3 or min(ys) < y0 - 2) and max(xs) - min(xs) < 9:
            out |= set(part)
    if kind == "militia_spear":  # (its shaft has a darker side, which is not of the hat)
        for x, y in list(out):
            for n in (x - 1, x + 1):
                p = at(im, n, y)
                if p[3] and hsv(p)[1] < 0.35 and hsv(p)[2] < 0.5:
                    out.add((n, y))
    edge = set()
    for x, y in out:
        for n in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if n not in out and dark(at(im, *n)):
                edge.add(n)
    return out | edge


class Man:
    """One frame of a soldier as he always was, and where the parts of him are that a look changes: found once, before he is dressed."""

    def __init__(self, im, kind, view, state, i, look):
        self.raw, self.kind, self.view, self.state, self.i, self.look = im, kind, view, state, i, look
        ref, box, chin = reference(kind, view)
        self.dx, self.dy, self.sure = find_head(im, kind, view)
        self.box = (box[0] + self.dx, box[1] + self.dy, box[2] + self.dx, box[3] + self.dy)
        self.chin = chin + self.dy
        self.front = before(im, kind, self.box)
        self.board = set() if (kind, state, i) in NO_SHIELD else face_of_shield(im, kind, view)
        x0, y0, x1, y1 = self.box
        if look[0] in GEAR.get(kind, {}):  # (a brim is wider than the hat it replaces)
            ax, ay, rows = GEAR[kind][look[0]][view]
            x0, y0 = min(x0, self.box[0] + ax), min(y0, self.box[1] + ay)
            x1 = max(x1, self.box[0] + ax + max(len(r) for r in rows) - 1)
        self.head = (x0, y0, x1, self.chin - 1)
        self.im = shield(self, coat(self, wear(self)))


# --- Heads ------------------------------------------------------------------------------------------------------------------------------------------------------------------------

def head_pixels(m):
    """The headgear's own pixels in this frame."""
    ref, (x0, y0, x1, y1), _ = reference(m.kind, m.view)
    out = set()
    for y in range(y0 - 1, y1 + 1):
        for x in range(x0 - 1, x1 + 2):
            q = (x + m.dx, y + m.dy)
            if q not in m.front and at(m.raw, *q)[3] and any(at(ref, x + i, y + j)[3] for i in (-1, 0, 1) for j in (-1, 0, 1) if y + j <= y1):
                out.add(q)
    return out


def recolour(im, where, f):
    for x, y in where:
        p = at(im, x, y)
        if p[3] and not dark(p):
            q = f(p)
            if q:
                paint(im, x, y, tuple(max(0, min(255, round(v))) for v in q[:3]) + (255,))


def tones(*hexes):
    """From the light of a pixel to one of these shades, the darkest first."""
    cs = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in hexes]

    def f(p, lo=70, hi=246):
        k = (hd.light(p) - lo) / (hi - lo)
        return cs[max(0, min(len(cs) - 1, int(k * len(cs))))]
    return f


CLOTH_HEADS = {  # headgear in other colours: which pixels, and their new shades
    "steel": (lambda p: hsv(p)[2] > 0.6 and hsv(p)[1] < 0.3, tones("7c7a74", "a4a099", "b6b2a9", "d1cdc3", "e8e3d9")),
    "felt": (lambda p: hsv(p)[2] > 0.6 and hsv(p)[1] < 0.3, tones("7d4a2a", "8a5a34", "a06a3a", "b58248", "c89a5c")),
    "mail": (lambda p: hsv(p)[2] > 0.5 and hsv(p)[1] < 0.2, tones("6a6862", "7c7a74", "8e8b84", "a4a099", "b6b2a9")),
    "brownhood": (lambda p: 0.06 < hsv(p)[0] < 0.12 and 0.33 < hsv(p)[1] < 0.62 and hsv(p)[2] > 0.4, lambda p: (p[0] * 0.74, p[1] * 0.67, p[2] * 0.63)),
    "greyhood": (lambda p: 0.06 < hsv(p)[0] < 0.12 and 0.33 < hsv(p)[1] < 0.62 and hsv(p)[2] > 0.4, lambda p: (p[0] * 0.80, p[1] * 0.93, p[2] * 1.15)),
    "black": (lambda p: hsv(p)[2] < 0.52 and hsv(p)[0] < 0.1, lambda p: (p[0] * 0.5, p[1] * 0.62, p[2] * 0.86)),
    "ginger": (lambda p: hsv(p)[2] < 0.52 and hsv(p)[0] < 0.1, lambda p: (p[0] * 1.5, p[1] * 1.36, p[2] * 1.0)),
}


def skin(p):
    h, s, v = hsv(p)
    return p[3] and v > 0.8 and 0.02 < h < 0.1 and 0.2 < s < 0.6


def wear(m):
    """His frame with his look's headgear."""
    name, im = m.look[0], m.raw.copy()
    if not name:
        return im
    x0, y0, x1, y1 = m.box
    if name in CLOTH_HEADS:
        which, f = CLOTH_HEADS[name]
        zone = [(x, y) for y in range(y0 - 3, m.chin + (2 if m.kind == "militia_archer" else 0)) for x in range(x0 - 2, x1 + 3)]
        if m.kind == "pikeman":  # (his hat turns on its side as he falls: by its own colour, wherever it is)
            zone = [(x, y) for y in range(im.height) for x in range(im.width) if 0.1 < hsv(im.getpixel((x, y)))[0] < 0.18 and hsv(im.getpixel((x, y)))[1] > 0.045]
        recolour(im, [q for q in zone if which(at(im, *q)) and q not in m.front], f)
        return im
    if m.kind == "shield_veteran" and m.view == NE and m.state == "death" and m.sure < 0.6 or m.sure < 0.4:
        if name == "iron":  # (his head lies half under him: only its crown shows)
            recolour(im, [(x, y) for y in range(24) for x in range(19, im.width) if skin(at(im, x, y))], tones("343c4e", "566279", "7f8da2", "a9b6c6"))
        return im
    ax, ay, rows = GEAR[m.kind][name][m.view]
    over = {"militia_archer", "crossbowman", "zealot_brawler"}
    if name != "band":
        low = y0 + ay + len(rows)
        for q in head_pixels(m):
            if (m.kind not in over and q[1] < low) or q[1] < y0 + ay + 3:
                paint(im, q[0], q[1], CLEAR)
    lay(im, x0 + ax, y0 + ay, rows, m.front)
    return hd.whole(im)


# --- Shields and cloth ------------------------------------------------------------------------------------------------------------------------------------------------------------

def gold(p):
    h, s, v = hsv(p)
    return p[3] and s > 0.5 and 0.07 < h < 0.14 and v > 0.6


def white(p):
    h, s, v = hsv(p)
    return p[3] and s < 0.16 and v > 0.62


def face_of_shield(im, kind, view, cut=False):
    """The painted side of his shield (seen from the front only)."""
    best, most = set(), 0
    if view == NE or kind not in BOARDS:
        return best
    if kind == "shield_veteran":
        for part in islands(im, lambda p: p[3] and hsv(p)[1] > 0.45 and 0.03 < hsv(p)[0] < 0.11 and hsv(p)[2] > 0.42):
            if sum(x for x, _ in part) / len(part) > 17 and len(part) > max(most, 9):
                best, most = set(part), len(part)
        return best
    right = max(x for y in range(im.height) for x in range(im.width) if at(im, x, y)[3])
    for part in islands(im, lambda p: gold(p) or (white(p) and not dark(p))):
        xs = [x for x, _ in part]
        if max(xs) >= right - 3 and any(gold(at(im, *q)) for q in part) and len(part) > most and min(xs) > 14:
            best, most = set(part), len(part)
    if not best and not cut:  # (his white coat runs into it: only what is right of him)
        im = im.copy()
        im.paste(CLEAR, (0, 0, 19, im.height))
        return face_of_shield(im, kind, view, True)
    return best


def shield(m, im):
    how, part = m.look[1], m.board
    if not how or not part:
        return im
    ys, xs = [y for _, y in part], [x for x, _ in part]
    left, wide, mid = min(xs), max(xs) - min(xs) + 1, (min(ys) + max(ys)) / 2
    for x, y in part:
        p = at(m.raw, x, y)
        lit = hd.light(p) > 170
        if m.kind == "shield_veteran":
            k = hd.light(p)
            edge = any((x + i, y + j) not in part for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            c = {"god": None if edge else ("K" if k > 130 else "h"), "dark": "b" if k > 130 else "B", "pale": "T" if k > 130 else "t",
                 "cross": ("K" if k > 110 else "h") if abs(y - mid) < 1.2 or (wide > 5 and abs(x - left - wide / 2 + 0.5) < 1) else None}[how]
        else:
            cross = gold(p)
            c = {"gold": "W" if cross else ("G" if lit else "g"), "steel": "S" if cross else ("M" if lit else "D"),
                 "half": (("G" if y < mid else "W") if x - left >= wide / 2 else ("W" if y < mid else "g")),
                 "worn": "c" if (x * 5 + y * 3) % 7 == 0 else None}[how]
        if c:
            paint(im, x, y, rgba(c))
    return im


COATS = {"cream": (0.98, 0.92, 0.78), "grey": (0.90, 0.91, 0.94), "sack": (0.93, 0.86, 0.72), "brown": (0.88, 0.79, 0.76), "dark": (0.80, 0.76, 0.72), "pale": (1.12, 1.16, 1.35)}


def tan(p):
    h, s, v = hsv(p)
    return p[3] and 0.06 < h < 0.13 and 0.3 < s < 0.75 and v > 0.4


def steel_of(m):
    """The blade, wherever he holds it: a long thin part of white that touches the leather and gold of its hilt."""
    out = set()
    if m.kind != "crusader_footman":
        return out
    for part in islands(m.raw, lambda p: p[3] and white(p)):
        xs, ys = [x for x, _ in part], [y for _, y in part]
        long, area = max(max(xs) - min(xs), max(ys) - min(ys)) + 1, (max(xs) - min(xs) + 1) * (max(ys) - min(ys) + 1)
        if long >= 6 and len(part) <= long * 2.6 and not part[0] in m.board and (min(max(xs) - min(xs), max(ys) - min(ys)) <= 3 or len(part) < area * 0.5):
            out |= set(part)
    return out


def coat(m, im):
    how = m.look[2]
    if not how:
        return im
    ours = m.kind in hd.WAR["militia"]
    x0, y0, x1, y1 = m.box
    skip = m.board | m.front | steel_of(m)
    if m.kind != "flagellant":
        skip |= {(x, y) for y in range(m.head[1] - 2, m.chin) for x in range(m.head[0], m.head[2] + 1)}
    if (m.kind, m.state, m.i) in NO_SHIELD:  # (his blade is down before him)
        skip |= {(x, y) for y in range(m.chin + 8, im.height) for x in range(m.box[2] + 1, im.width)} | {(x, y) for y in range(im.height) for x in range(m.box[2] + 5, im.width)}
    if m.kind == "crusader_footman" and m.state == "swing" and m.view == NE:  # (and so it is from behind)
        skip |= {(x, y) for y in range(im.height) for x in range(m.box[2] + 4, im.width)}
    of = lambda x, y: hsv(m.raw.getpixel((x, y)))
    up = m.chin - 1 if m.state != "death" and m.kind == "crusader_footman" else 0  # (what he holds up is his blade)
    boots = [(x, y) for y in range(hd.FOOT[1] - 6 if m.state != "death" else 0, im.height) for x in range(im.width) if m.raw.getpixel((x, y))[3] and of(x, y)[0] < 0.1 and of(x, y)[1] > 0.5 and of(x, y)[2] < 0.36]
    for y in range(im.height):
        for x in range(im.width):
            p = m.raw.getpixel((x, y))
            if not p[3] or y < up or (x, y) in skip or not (tan(p) if ours else (white(p) or (hsv(p)[1] < 0.3 and 0.5 < hsv(p)[0] < 0.66 and hsv(p)[2] > 0.5))):
                continue
            if how == "mud":
                near = min((abs(x - a) + abs(y - b) for a, b in boots), default=99)
                if near <= 3 and (x * 7 + y * 3) % 5 < 3 or near <= 1:
                    paint(im, x, y, (round(p[0] * 0.70), round(p[1] * 0.58), round(p[2] * 0.44), 255))
                continue
            paint(im, x, y, tuple(min(255, round(v * f)) for v, f in zip(p[:3], COATS[how])) + (255,))
    return im


# --- Height -----------------------------------------------------------------------------------------------------------------------------------------------------------------------

def tall(im, by, foot=hd.FOOT[1]):
    """One pixel taller or shorter in the skirt, where all of them have some rows alike."""
    wide = lambda y: sum(1 for x in range(im.width) if im.getpixel((x, y))[3])
    row = next((y for y in (foot - 9, foot - 6, foot - 5, foot - 10) if wide(y) < 17), foot - 5)
    if by == 0 or by > 0 and any(im.getpixel((x, 0))[3] for x in range(im.width)):
        return im
    out = Image.new("RGBA", im.size, CLEAR)
    if by > 0:
        out.paste(im.crop((0, 1, im.width, row + 1)), (0, 0))
        out.paste(im.crop((0, row, im.width, im.height)), (0, row))
    else:
        out.paste(im.crop((0, 0, im.width, row)), (0, 1))
        out.paste(im.crop((0, row + 1, im.width, im.height)), (0, row + 1))
    return out


# --- The living stand, and under arrows --------------------------------------------------------------------------------------------------------------------------------------------

def sunk(im, by=1, belt=9):
    """The breath's lower half (make_people_hd.breathing), by as much as asked."""
    y = hd.FOOT[1] - belt
    out = im.copy()
    out.paste(CLEAR, (0, 0, im.width, y + 1))
    out.paste(im.crop((0, 0, im.width, y + 1 - by)), (0, by))
    return out


def bare_head(m):
    """The pixels of his head with what he wears on it, without the weapon before it: {(x, y): colour}."""
    x0, y0, x1, y1 = m.head
    return {(x, y): at(m.im, x, y) for y in range(max(0, y0), y1 + 1) for x in range(x0 - 1, x1 + 2) if (x, y) not in m.front and at(m.im, x, y)[3]}


def turned(m, front, own):
    """He looks round, his head a quarter turn from where he faces: from the side to the other side, and from behind to the side. `front`: he, seen from the side, in a frame where
    nothing stands before his head; `own`: the same from where he is seen now (himself, when his weapon is nowhere near it)."""
    out = m.im.copy()
    dx, dy = m.box[0] - own.box[0], m.box[1] - own.box[1]
    was = {(x + dx, y + dy): c for (x, y), c in bare_head(own).items()}
    gone = {q for q, c in was.items() if q not in m.front and at(m.im, *q) == c}
    head = bare_head(front)
    if m.view == SE:
        head = {(-x, y): c for (x, y), c in head.items()}
    mid = lambda px: (min(x for x, _ in px) + max(x for x, _ in px)) / 2
    dx, dy = round(mid(was) - mid(head) + 0.01), m.chin - front.chin
    for q in gone:
        paint(out, *q, CLEAR)
    for (x, y), c in head.items():
        q = (x + dx, y + dy)
        if q[1] >= 0 and not at(out, *q)[3]:
            paint(out, *q, c)
    return out


# Where his head stands free, if it does not when he stands.
FREE = {"crusader_footman": ("swing", 6), "militia_spear": ("swing", 1), "pikeman": ("swing", 1)}


def pike_up(m, by=3):
    """The pike behind his shoulder a little higher."""
    out = m.im.copy()
    for x in range(m.box[0] - 2, m.box[0] + 1):
        for y in range(m.chin - by):
            paint(out, x, y, at(m.im, x, y + by))
    return out


# The frame of his walk that is a step on the spot, and the one of his strike in which he takes his weapon up, seen from the front and from behind.
STEP = {"crossbowman": (1, 1), "crusader_footman": (3, 1), "flagellant": (1, 1), "militia_archer": (1, 3), "militia_spear": (4, 3), "pikeman": (2, 3), "shield_veteran": (1, 1),
        "zealot_brawler": (2, 2)}
TAKES = {"crossbowman": (0, 0), "crusader_footman": (1, 1), "flagellant": (3, 3), "militia_archer": (1, 0), "militia_spear": (0, 1), "pikeman": (0, 1), "shield_veteran": (1, 1),
         "zealot_brawler": (1, 1)}


def ducked(m, by=2):
    """Without a shield: he bends his knees and draws his head in between his shoulders."""
    im, (x0, y0, x1, y1) = m.im, m.head
    out = sunk(im, 1)
    for y in range(max(0, y0), y1 + 2):
        for x in range(x0 - 1, x1 + 2):
            if at(im, x, y - 1)[3] and (x, y - 1) not in m.front and y - 1 <= y1:
                paint(out, x, y, CLEAR)
    lean = 1 if m.view == SE else 0
    for y in range(y1, max(0, y0) - 1, -1):
        for x in range(x0 - 1, x1 + 2):
            if at(im, x, y)[3] and (x, y) not in m.front and (x + lean, y + by - 1) not in m.front:
                paint(out, x + lean, y + by + 1, at(im, x, y))
    return out


def covered(m):
    """His shield held flat over his head."""
    if m.kind in FEARLESS:
        return m.im
    if m.kind not in BOARDS:
        return ducked(m)
    out = m.im.copy()
    if m.view == SE and m.board:  # (it is no longer at his side)
        xs, ys = [x for x, _ in m.board], [y for _, y in m.board]
        x0 = min(min(xs) - 1, m.box[2] + 1)
        for y in range(min(ys) - 4, max(ys) + 4):
            for x in range(x0 + 1 if y >= m.chin else max(x0, m.box[2]) + 1, m.im.width):
                paint(out, x, y, CLEAR)
            if at(out, x0, y)[3] and y >= m.chin:  # (the edge he had there closes again)
                paint(out, x0, y, rgba("#"))
    elif m.view == NE:
        x0 = m.box[0] - 1
        for y in range(m.chin, hd.FOOT[1] - 3):
            for x in range(x0):
                paint(out, x, y, CLEAR)
            if at(out, x0, y)[3]:
                paint(out, x0, y, rgba("#"))
    bent = copy.copy(m)
    bent.im = out
    out = ducked(bent)
    board_up(out, m, (m.box[0] + m.box[2]) / 2 + (1 if m.view == SE else 0), m.box[1] + 2.0)
    return out


SLEEVES = {"crusader_footman": "WN", "shield_veteran": "NS"}


def board_up(out, m, cx, cy):
    """A broad board held over him, its front edge the lower one, on his raised arm."""
    b = BOARDS[m.kind]
    ink = b["paint"][m.look[1]]
    wide, deep, tilt = 8.6, 3.1, math.radians(13 if m.view == SE else 8)
    on = {}
    for y in range(CELL):
        for x in range(CELL):
            u, v = x - cx, y - cy
            u, v = u * math.cos(tilt) + v * math.sin(tilt), v * math.cos(tilt) - u * math.sin(tilt)
            far = math.hypot(u / wide, v / deep)
            if far <= 1:
                on[x, y] = "4" if b["rim"] and far > 0.72 else "3" if abs(u + 0.3) < 0.75 or abs(v) < 0.5 else "2" if v > 1.0 or u > 5.5 else "1"
    edge = {(x + i, y + j) for x, y in on for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1), (0, 2))} - set(on)
    side = 1 if m.view == SE else -1  # (his arm, from the shoulder up to it)
    x0, y0, y1 = m.box[2] - 1 if m.view == SE else m.box[0], m.chin + 4, round(cy) + 2
    arm = {}
    for y in range(y1, y0 + 1):
        x = x0 + side * round(3 * (y0 - y) / max(1, y0 - y1))
        arm[x, y], arm[x + 1, y] = SLEEVES[m.kind]
    for q in {(x + i, y + j) for x, y in arm for i, j in ((1, 0), (-1, 0), (0, 1))} - set(arm):
        paint(out, *q, rgba("#"))
    for q, c in arm.items():
        paint(out, *q, rgba(c))
    for q in edge:
        if 0 <= q[0] < CELL and 0 <= q[1] < CELL:
            paint(out, *q, rgba("#"))
    for q, c in on.items():
        paint(out, *q, rgba(ink[c]))


# --- The wounded (docs/superpowers/specs/2027-01-01-kak-war-fight-look-design.md) -------------------------------------------------------------------------------------------------------

def limped(ms):
    """His own walk on one bad leg: on that one he goes down in the knee and bends forward over it, and he is off it again at once."""
    out = []
    for i, m in enumerate(ms):
        down = (1, 2, 2, 1, 0, 0, 0, 0)[i * 8 // len(ms)]
        f = sunk(m.im, down) if down else m.im
        if down:
            y = m.chin + 3 + down
            lean = Image.new("RGBA", f.size, CLEAR)
            lean.paste(f.crop((0, y, f.width, f.height)), (0, y))
            lean.paste(f.crop((0, 0, f.width, y)), (1, 0))
            f = lean
        out.append(f)
    return out


# The spots on the cloth of a hurt man, one of them a man: drawn over him by PeopleArt.draw_blood() where spot() says.
STAIN = {"1": "6e1a17", "2": "4a1010", ".": None}
STAINS = [("1..", "12.", ".2."), (".1.", ".2.", "..."), ("...", "211", ".1.")]


def spot(f, near, stain):
    """Where that spot lies on him nearest to `near`: every pixel of it on his cloth, none on the dark lines. None: nowhere."""
    at_ = [(i, j) for j, row in enumerate(stain) for i, c in enumerate(row) if c != "."]
    best = None
    for y in range(max(0, near[1] - 5), min(f.height - 2, near[1] + 7)):
        for x in range(max(0, near[0] - 6), min(f.width - 2, near[0] + 7)):
            far_ = (x + 1 - near[0]) ** 2 + (y + 1 - near[1]) ** 2
            if (best is None or far_ < best[0]) and all(cloth(at(f, x + i, y + j)) for i, j in at_):
                best = (far_, x, y)
    return best and best[1:]


def cloth(p):
    h, s, v = hsv(p)
    return p[3] > 200 and v > 0.3 and not (p[1] > 200 and p[0] < 120)  # (the god's own green is a sash, which the game paints over)


def breast(f, m, lying):
    """Where his breast is: under his chin, or, lying, between his head and the middle of him."""
    x, y = (m.box[0] + m.box[2]) // 2, m.chin + 4
    if not lying:
        return x, y
    on = [(i, j) for j in range(f.height) for i in range(f.width) if at(f, i, j)[3]]
    return (x + sum(i for i, _ in on) // len(on)) // 2, (m.chin + sum(j for _, j in on) // len(on)) // 2


# --- A look's block --------------------------------------------------------------------------------------------------------------------------------------------------------------

def block(job):
    """All frames of one look seen from the front and from behind: {(row, view): [frames]}."""
    kind, k = job
    look = LOOKS[kind][k]
    high = look[3]
    out = {}
    for view in (SE, NE):
        step = "walk" if (hd.FRAMES / kind / "walk").is_dir() else "run"
        of = {s: [Man(f, kind, view, s, i, look) for i, f in enumerate(frames(kind, step if s == "walk" else s, view)[:COLS])]
              for s in ["walk", "swing", "death"] + (CREW if kind == "crusader_footman" else [])}
        got = {s: [m.im for m in ms] for s, ms in of.items()}
        m = Man(hd.dressed(kind, hd.rotation(kind, view)), kind, view, "idle", 0, look)
        own = of[FREE[kind][0]][FREE[kind][1]] if kind in FREE and view == SE else m
        front = own if view == SE else front
        v = (SE, NE).index(view)
        got["idle"] = [m.im, m.im, sunk(m.im), sunk(m.im), turned(m, front, own), got["walk"][STEP[kind][v]],
                       pike_up(m) if kind == "pikeman" and view == NE else got["swing"][TAKES[kind][v]], covered(m)]
        got["under"] = [covered(f) for f in of["walk"]]
        got["limp"] = limped(of["walk"])
        for s in got:
            if s != "death":
                got[s] = [tall(f, high) for f in got[s]]
        got["getup"] = list(reversed(got["death"]))
        men = {"idle": [m] * 8, "under": of["walk"], "limp": of["walk"], "getup": list(reversed(of["death"]))}
        for s, fs in got.items():
            out[("spots", s, view)] = [spot(f, breast(f, w, s in ("death", "getup")), STAINS[k % len(STAINS)]) for f, w in zip(fs, of.get(s) or men[s])]
        for s, fs in got.items():
            out[(s, view)] = fs
    return kind, k, out


def cheers(job):
    """The look's cheer clip (war_cheer_art.py: made from the standing pose, on a cell that is taller at the top), or {}: {view: [frames]}."""
    kind, k = job
    look, out = LOOKS[kind][k], {}
    for view in (SE, NE) if (hd.FRAMES / kind / "cheer").is_dir() else ():
        for path in sorted((hd.FRAMES / kind / "cheer").glob(view + "_*.png")):
            whole = Image.open(path).convert("RGBA")
            up = whole.height - CELL
            low = Man(whole.crop((0, up, CELL, whole.height)), kind, view, "cheer", 0, look).im
            over = whole.crop((0, 0, CELL, up + 3))
            whole.paste(low, (0, up))
            for y in range(up):  # (a hat that rises over the cell is not cut)
                for x in range(CELL):
                    if over.getpixel((x, y))[3]:
                        whole.putpixel((x, y), over.getpixel((x, y)))
            out.setdefault(view, []).append(tall(whole, look[3], hd.FOOT[1] + up))
    return kind, k, out


HATS = {"militia_spear": {"": [(14, 4, 9, 7), (9, 3, 12, 8)], "cap": None, "iron": None}}  # (what a cheering man can throw, in his standing frame; None: as gear.py has it)


def hat(kind, k):
    """The hat of a look in its standing frame, a box a facing (PeopleArt's order), or None."""
    head, high = LOOKS[kind][k][0], LOOKS[kind][k][3]
    if head not in HATS.get(kind, {}):
        return None
    boxes = []
    for d in DIRS:
        view = d.replace("west", "east")
        mask = Image.new("RGBA", (CELL, CELL), CLEAR)
        if HATS[kind][head]:
            x, y, w, h = HATS[kind][head][0 if view == SE else 1]
            mask.paste((0, 0, 0, 255), (x, y, x + w, y + h))
        else:
            m = Man(hd.dressed(kind, hd.rotation(kind, view)), kind, view, "idle", 0, LOOKS[kind][k])
            ax, ay, rows = GEAR[kind][head][view]
            lay(mask, m.box[0] + ax, m.box[1] + ay, rows[:-1] if head == "cap" else rows, {q for x, y in m.front for q in [(x + i, y) for i in ((-1, 0, 1, 2) if view == SE else (-1, 0, 1))]})
        mask = hd.flip(mask, kind) if d.endswith("west") else mask
        x0, y0, x1, y1 = hd.bbox(mask)
        boxes.append([x0, y0 - high, x1 - x0, y1 - y0])
    return boxes


def rows_of(kind):
    return [r for r in ROWS if r != "under" or kind not in FEARLESS] + (CREW if kind == "crusader_footman" else [])


def sheet(kind, blocks, folder):
    z = 4
    rows = [(s, v) for s in rows_of(kind) if s != "getup" for v in (SE, NE)]
    im = Image.new("RGBA", (8 * CELL * z * 2, len(rows) // 2 * len(blocks) * CELL * z), (116, 122, 76, 255))
    for k, got in enumerate(blocks):
        for j, key in enumerate(rows):
            for i, f in enumerate(got[key]):
                im.alpha_composite(f.resize((CELL * z, CELL * z), 0), ((i + 8 * (j % 2)) * CELL * z, (k * len(rows) // 2 + j // 2) * CELL * z))
    im.save(Path(folder) / ("looks_%s.png" % kind))


def as_ever(sheet_, table):
    """The first look of each kind is the soldier of the people's atlas (but for a few pixels of a sash, which the packer paints after it has mirrored and sunk a frame)."""
    atlas, known = Image.open(hd.HD / "atlas.png").convert("RGBA"), json.loads((hd.HD / "manifest.json").read_text(encoding="utf-8"))["designs"]
    moves = {"idle": ["idle"], "walk": ["walk", "run"], "swing": ["swing"], "death": ["death"], "getup": ["getup"], "push": ["push"], "haul": ["haul"], "load": ["load"]}
    for kind, about in table.items():
        bx, by = about["looks"][0]["block"]
        ox, oy = known[kind]["block"]
        for j, s in enumerate(about["rows"]):
            for move in moves.get(s, []):
                for d in range(4):
                    n = known[kind]["frames"][move][DIRS[d]] * CELL
                    a = sheet_.crop((bx, by + (j * 4 + d) * CELL, bx + n, by + (j * 4 + d + 1) * CELL))
                    y = oy + (hd.ANIMS.index(move) * 4 + d) * CELL
                    b = atlas.crop((ox, y, ox + n, y + CELL))
                    if sum(a.getpixel((px, py)) != b.getpixel((px, py)) for py in range(CELL) for px in range(n)) > 4:
                        print("NOT as in the atlas:", kind, move, DIRS[d])


def spots_of(kind, got):
    """Where a hurt man's spot lies in every frame of his block, row by row and COLS a row: two letters each, x and y from "0" on; "~~" where he shows none."""
    text = ""
    for s in rows_of(kind):
        for view in DIRS:
            at_ = got[("spots", s, view.replace("west", "east"))]
            for i in range(COLS):
                q = at_[i] if i < len(at_) else None
                if q and view.endswith("west"):
                    q = (2 * hd.FOOT[0] - 1 - q[0] - 2, q[1])
                text += chr(48 + q[0]) + chr(48 + q[1]) if q else "~~"
    return text


def main():
    jobs = [(kind, k) for kind in LOOKS for k in range(len(LOOKS[kind]))]
    with Pool(8) as p:
        got = {(kind, k): out for kind, k, out in p.imap_unordered(block, jobs)}
        glad = {(kind, k): out for kind, k, out in p.imap_unordered(cheers, jobs) if out}
    folder = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--sheet=")), "")
    if folder:
        for kind in LOOKS:
            sheet(kind, [got[(kind, k)] for k in range(len(LOOKS[kind]))], folder)
    # Packed in columns of a block and its silhouettes, the tallest first.
    wide, across = COLS * CELL * 2, 8
    height = [0] * across
    place, table = {}, {}
    for kind, k in sorted(jobs, key=lambda j: (-len(rows_of(j[0])), j)):
        c = height.index(min(height))
        place[(kind, k)] = (c * wide, height[c])
        height[c] += len(rows_of(kind)) * 4 * CELL
    top = max(height)
    high = max((fs[0].height for c in glad.values() for fs in c.values()), default=0) * 4
    out = Image.new("RGBA", (wide * across, top + high + 8), CLEAR)
    for (kind, k), (x, y) in sorted(place.items()):
        for j, s in enumerate(rows_of(kind)):
            for d, view in enumerate(DIRS):
                for i, f in enumerate(got[(kind, k)][(s, view.replace("west", "east"))]):
                    f = hd.flip(f, kind) if view.endswith("west") else f
                    cell = (x + i * CELL, y + (j * 4 + d) * CELL)
                    out.paste(f, cell)
                    pale = Image.new("RGBA", f.size, (255, 255, 255, 255))
                    pale.putalpha(f.getchannel("A"))
                    out.paste(pale, (cell[0] + wide // 2, cell[1]))
        about = table.setdefault(kind, {"rows": rows_of(kind), "looks": [None] * len(LOOKS[kind])})
        about["looks"][k] = {"block": [x, y], "sil": [x + wide // 2, y], "stain": k % len(STAINS), "spots": spots_of(kind, got[(kind, k)])}
        if hat(kind, k):
            about["looks"][k]["hat"] = hat(kind, k)
    for n, ((kind, k), clip) in enumerate(sorted(glad.items())):  # (a row a facing and a column a frame, as in the people's atlas)
        for d, view in enumerate(DIRS):
            fs = clip[view.replace("west", "east")]
            for i, f in enumerate(fs):
                out.paste(hd.flip(f, kind) if view.endswith("west") else f, ((n * len(fs) + i) * CELL, top + d * f.height))
        table[kind]["looks"][k]["cheer"] = {"at": [n * len(fs) * CELL, top], "cell": [CELL, fs[0].height], "foot": [hd.FOOT[0], hd.FOOT[1] + fs[0].height - CELL], "frames": len(fs)}
    out.paste(Image.new("RGBA", (8, 8), (255, 255, 255, 255)), (0, top + high))
    for n, stain in enumerate(STAINS):  # (each as it is, and mirrored for a man who faces west)
        for west in (0, 1):
            for j, row in enumerate(stain):
                for i, c in enumerate(row[::-1] if west else row):
                    if STAIN[c]:
                        out.putpixel((12 + (n * 2 + west) * 4 + i, top + high + j), tuple(bytes.fromhex(STAIN[c])) + (255,))
    as_ever(out, table)
    text = json.dumps({"cell": [CELL, CELL], "white": [0, top + high], "stains": [12, top + high], "designs": table}, indent=1)
    if "--check" in sys.argv:
        same = (hd.HD / "looks.png").exists() and Image.open(hd.HD / "looks.png").convert("RGBA").tobytes() == out.tobytes() and (hd.HD / "looks.json").read_text(encoding="utf-8") == text
        print("looks: the sheet is the one these files make" if same else "looks: the sheet is NOT the one these files make")
        sys.exit(0 if same else 1)
    out.save(hd.HD / "looks.png")
    (hd.HD / "looks.json").write_bytes(text.encode("utf-8"))
    print("looks", out.size, "%.0f MB" % (out.width * out.height * 4 / 2 ** 20), len(jobs), "looks")


if __name__ == "__main__":
    main()
