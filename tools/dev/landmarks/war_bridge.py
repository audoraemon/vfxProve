"""The War Field's stone bridge, modelled in blocks and drawn in the game's angle (2026-12-29): whole and broken, each in two pieces.

usage: python tools/dev/landmarks/war_bridge.py [--to=dir]     (from the project root; needs numpy, scipy, PIL)
Writes deck, rail, deck_broken, rail_broken and basket.png and bridge.json (size and anchor of each) to assets/pixellab/warfield/bridge.
Ground units from the anchor, the outer face of the near parapet at the bridge's east end: the bridge runs from x -4.2 to 0, its deck covers
y -4.2 to -0.2, the river lies under x -3.6 to -0.6. The deck is level with the meadow; the model's foot stands in the water SINK px below.
`rail` is the near parapet and its two posts, drawn in front of men on the deck; `deck` is everything else. `basket`
is the iron fire basket on each end post (its anchor the middle of the post's cap); its flame is drawn in play.
The blocks give the shape, the light and the stones; the arches, copings and slabs are laid over them by the pixel, as a line a pixel
wide comes out of the blocks as dots.
"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mason import *

LONG, WIDE, PAR, SINK = 4.2, 4.4, 0.2, 15
WEST, EAST = -3.6, -0.6                         # the river's banks under it
MID, PIER, FOOT = -2.1, 0.25, 0.10              # the pier's middle and half width, the abutments' feet in the river
SPRING, RISE, RING = 1.0, 10.0, 3.0             # an arch springs from here, rises so high, and its stones are so thick (px)
NOSE, NOSE_TOP = 0.19, 8.0                      # how far the pier's cutwater stands out, and how high
POST = 0.32                                     # an end post's part of the parapet
HOLE = (-3.02, -1.16)                           # what a god's blow takes out of the middle
SIZE, AT = (292, 172), (142, 158)
SEED = 61
RAIL, FAR, WALL, DECK, DEBRIS = IRON, SLATE, STONE, GOLD, WOOD     # what the label model calls its parts
INK, WET, GLOOM = np.array([30, 25, 35]), np.array([24, 32, 46]), (18, 22, 38)
EARTH = np.array([(125, 98, 70), (138, 109, 77), (150, 120, 85), (160, 130, 94)], float)
SHADE = np.array([(17, 18, 30), (20, 26, 42), (26, 37, 56), (38, 56, 80)], float)     # water that no sun reaches, from the vault down
DECK_TINT = np.array([1.0, 0.985, 0.945])
GREENS = np.array([(40, 58, 30), (58, 84, 36), (84, 116, 44), (118, 150, 58)], float)
SPANS = [((WEST + FOOT + MID - PIER) / 2, (MID - PIER - WEST - FOOT) * 16), ((EAST - FOOT + MID + PIER) / 2, (EAST - FOOT - MID - PIER) * 16)]


def tone(p, ramp="town"):
    """A colour of the ramp at step p (0 to 7), in the maker's own fine steps."""
    c = np.array(RAMPS[ramp], float); p = np.clip(np.round(np.asarray(p, float) * 2.5) / 2.5, 0, 7)
    a = np.floor(p).astype(int); f = (p - a)[..., None]
    return c[a] * (1 - f) + c[np.minimum(a + 1, 7)] * f


def lumps(seed, across=2.6, down=1.3):
    """Soft blots, 0 to 1 evenly spread, wider than high as the ground is seen."""
    g = nd.gaussian_filter(np.random.default_rng(seed).random(SIZE[::-1]), (down, across))
    return np.argsort(np.argsort(g.ravel())).reshape(g.shape) / g.size


def each(f, k):
    """f of every whole number in k."""
    v = {q: f(int(q)) for q in np.unique(k)}
    return np.vectorize(v.get, otypes=[float])(k)


# --- the model ---

def copes(seed):
    """The flat stones on a parapet: where each begins, and whether it lies a little high."""
    out, x, i = [], -LONG + POST - 0.02, 0
    while x < -POST:
        out.append((x, 1 if rnd(seed, i, 2) > 0.78 else 0)); x += 0.30 + 0.16 * rnd(seed, i, 1); i += 1
    if out[-1][0] > -POST - 0.14:
        out.pop()
    return out


def parapet(m, y0, y1, seed, mat, cope):
    m.box(-LONG, 0, y0, y1, SINK, SINK + 6, mat)
    row = copes(seed)
    for (x, up), (end, _u) in zip(row, row[1:] + [(-POST + 0.02, 0)]):
        m.box(x, end, y0 - 0.032, y1 + 0.032, SINK + 6, SINK + 8 + up, cope)
    c = (y0 + y1) / 2
    for x in (-LONG + 0.13, -0.13):
        m.box(x - 0.15, x + 0.15, c - 0.15, c + 0.15, SINK, SINK + 10, mat)
        m.box(x - 0.18, x + 0.18, c - 0.18, c + 0.18, SINK + 10, SINK + 12, cope)


def split(m, wide=0.0):
    """The middle gone, its two edges ragged in every direction, the rough core laid bare."""
    k = np.random.default_rng(SEED + 20).random((2, m.ny // 7 + 2, m.nz // 4 + 2))
    z = np.arange(m.nz); z = np.where((z >= 8) & (z < SINK), 2, z // 4)     # the slabs break in one clean edge
    k = k[:, (np.arange(m.ny) // 7)[:, None], z[None, :]]
    slow = np.interp(np.arange(m.ny), np.linspace(0, m.ny, 9), np.random.default_rng(SEED + 21).random(9) - 0.5)[:, None]
    up = (np.arange(m.nz) / SINK)[None, :]                          # the top broke off further back than the foot
    lo = HOLE[0] - wide + 0.22 * (k[0] - 0.5) + 0.30 * slow + 0.10 * (1 - up)
    hi = HOLE[1] + wide + 0.22 * (k[1] - 0.5) - 0.34 * slow - 0.10 * (1 - up)
    x = m.X[:, :1, None]
    gone = (x > lo[None]) & (x < hi[None])
    bare = nd.binary_dilation(gone, iterations=1) & (m.m > 0) & ~gone
    m.m[gone] = AIR
    return bare


def bridge(labels=False, rail=True, broken=False):
    """The stone, or with `labels` the same shape with each part in a material of its own."""
    m = Model(LONG, WIDE, SINK + 16, 0.55)
    part = (lambda p, s: p) if labels else (lambda p, s: s)
    m.box(WEST, EAST, -WIDE, 0, 0, SINK, part(WALL, STONE))
    if broken and not labels:                                       # the vaults, seen from the side where they broke
        for c, half in SPANS:
            for z in range(0, int(SPRING + RISE)):
                a = half * np.sqrt(max(1 - (max(z + 0.5 - SPRING, 0) / RISE) ** 2, 0)) / 32
                m.box(c - a, c + a, -WIDE, 1, z, z + 1, AIR)
    m.box(-LONG, 0, -WIDE + PAR, -PAR, SINK - 1, SINK, part(DECK, STONE))
    m.box(-LONG, 0, -WIDE, -WIDE + PAR, SINK - 1, SINK); m.box(-LONG, 0, -PAR, 0, SINK - 1, SINK)
    parapet(m, -WIDE, -WIDE + PAR, SEED, part(FAR, STONE), part(FAR, TRIM))
    if rail:
        parapet(m, -PAR, 0, SEED + 1, part(RAIL, STONE), part(RAIL, TRIM))
    for i, (x, y, r) in enumerate(((-3.31, 0.04, 2.6), (-0.86, 0.04, 2.4), (-2.55, -4.17, 2.6), (-1.32, -4.17, 2.2))):
        if rail or y < -1:
            m.bite(x, y, SINK + 8, r, SEED + 2 + i)
    if broken:
        fall(m, labels, part)
    return m


def fall(m, labels, part):
    bare = split(m)
    if not labels:
        m.m[bare] = CORE
    r = lambda *k: rnd(SEED + 31, *k)
    m.ids = np.zeros(m.m.shape, np.int16)

    def block(x, y, a, b, c, z=0):
        m.box(x - a / 64, x + a / 64, y - b / 64, y + b / 64, z, z + c, part(DEBRIS, TRIM))
        on = (np.abs(m.X - x) < a / 64) & (np.abs(m.Y - y) < b / 64)
        m.ids[..., int(z):int(z + c)][on] = m.ids.max() + 1

    for i in range(22):                                             # the pier's stump, course on course, gone in the middle
        y = -WIDE + 0.15 + (WIDE - 0.3) * i / 21
        c = np.interp(i, (0, 3, 6, 9, 13, 17, 21), (7, 9, 3, 0, 1, 7, 8)) + 3 * r(i, 1) - 1
        if c > 2.5:
            block(MID + 0.10 * (r(i, 2) - 0.5), y, 13 + 4 * r(i, 3), 7, c)
            if c > 6:
                block(MID + 0.16 * (r(i, 4) - 0.5), y, 6 + 4 * r(i, 5), 7, c + 2 + 2 * r(i, 6))
    for i in range(30):                                             # what fell, at the two broken ends and against the pier
        x = (HOLE[0] + 0.16, MID - 0.42, MID + 0.40, HOLE[1] - 0.10)[i % 4] + 0.30 * (r(i, 11) - 0.5)
        block(x, -WIDE + 0.15 + (WIDE - 0.25) * r(i, 12), 5 + 7 * r(i, 13), 5 + 7 * r(i, 14), 3 + 4 * r(i, 15))
    for i, (x, y, a, b, c) in enumerate(((-2.86, 0.22, 9, 7, 5), (-2.62, 0.40, 6, 6, 3), (-2.46, 0.14, 6, 8, 4), (-1.74, 0.24, 10, 7, 5), (-1.52, 0.10, 6, 6, 6))):
        block(x, y, a, b, c)
    for i, (x, y, a) in enumerate(((-3.30, -1.1, 5), (-3.42, -2.9, 4), (-3.22, -3.6, 6), (-0.84, -0.9, 5), (-0.92, -2.5, 6), (-0.72, -3.3, 4), (-3.55, -2.0, 3))):
        block(x, y, a, a, a * 0.7, SINK)


# --- the picture ---

class Plate:
    """Where each pixel looks."""
    def __init__(self):
        w, h = SIZE
        self.px, self.py = np.meshgrid(np.arange(w) + 0.5, np.arange(h) + 0.5)
        self.sx, self.sy = self.px - AT[0], self.py - AT[1]
        self.gx, self.gy = self.sx / 64 + self.sy / 32, self.sy / 32 - self.sx / 64     # the ground at the meadow's height

    def on_wall(self, y):
        """(x along, px over the water) of the point seen on an upright wall that stands at y and faces us."""
        return self.sx / 32 + y, SINK + self.sx / 2 + 32 * y - self.sy

    def at_height(self, z):
        return self.gx + (z - SINK) / 32, self.gy + (z - SINK) / 32


def polygon(pl, pts):
    """The pixels inside a convex shape given in ground units and px of height over the water."""
    q = [((x - y) * 32, (x + y) * 16 + SINK - z) for x, y, z in pts]
    side = [(b[0] - a[0]) * (pl.sy - a[1]) - (b[1] - a[1]) * (pl.sx - a[0]) for a, b in zip(q, q[1:] + q[:1])]
    return np.all([s >= 0 for s in side], 0) | np.all([s <= 0 for s in side], 0)


def near_wall(out, pl, wall):
    """The string course under the parapet, and the two arches: a ring of cut stones, the vault's flank on the left, and dark water."""
    x, z = pl.on_wall(0)
    t, joint, _e = stones(np.where(wall, (x + LONG) * 32, 0), np.where(wall, z, 0), SEED + 3, course=(4, 5), wide=(9, 14))
    out[wall] = tone(3.2 + 1.0 * (t - 0.5) - 0.9 * joint - 0.6 * (lumps(SEED + 14, 0.8, 3) > 0.88))[wall]
    for n, (c, half) in enumerate(SPANS):
        u, v = (x - c) * 32, z - SPRING
        inside = lambda a, h: ((u / a) ** 2 + (np.maximum(v, 0) / h) ** 2 < 1) & (np.abs(u) < a)
        hole = wall & inside(half, RISE)
        ring = wall & inside(half + RING, RISE + RING - 0.4) & ~hole
        k = np.floor(np.arctan2(np.maximum(v, 0) / (RISE + 1.5), u / (half + 1.5)) / np.pi * 11).astype(int)
        light = 5.6 + 1.2 * (each(lambda q: rnd(SEED, n, q, 9), k) - 0.5) - 0.7 * (k < 3) + 0.4 * (k == 5)
        joint = ring & (k != np.roll(k, 1, 1))
        out[ring] = tone(light - 1.9 * joint)[ring]
        deep = np.clip((RISE - v) / RISE * 3.4, 0, 3).astype(int)
        out[hole] = SHADE[deep][hole]
        glint = hole & (v < 4.5) & (v > 0.5) & (lumps(SEED + 13, 3.2, 0.6) > 0.86)
        out[glint] = SHADE[3]
        flank = hole & (u + half < z - 0.5)                         # here the eye meets the vault before the water
        out[flank] = tone(np.where(v > 5, 0.8, 1.6))[flank]
    out[wall & (z >= 14)] = tone(5.4)


def cutwater(pl, out, top, hood=True):
    """The pier's pointed nose, and the sloping stones that lead from it back to the wall."""
    a, t, b, p = (MID - PIER - 0.03, 0), (MID, NOSE), (MID + PIER + 0.03, 0), (MID, 0, 13)
    quad = lambda l, r: polygon(pl, [l + (0,), r + (0,), r + (top,), l + (top,)])
    left, right = quad(a, t), quad(t, b)
    base = SINK + (t[0] + t[1]) * 16 - pl.sy          # px over the nose's own foot
    course = np.floor(base) == 3
    along = np.floor(pl.sx - (t[0] - t[1]) * 32)
    joint = course | (along == np.where(base > 3, 8, 4))
    out[right] = tone(3.8 - 1.2 * joint)[right]; out[left] = tone(5.6 - 0.8 * course)[left]
    if hood:
        hl, hr = polygon(pl, [a + (top,), t + (top,), p]), polygon(pl, [t + (top,), b + (top,), p])
    else:
        hl, hr = polygon(pl, [a + (top,), t + (top,), b + (top,)]), np.zeros_like(left)
    hl, hr = hl & ~left & ~right, hr & ~left & ~right & ~hl
    out[hr] = tone(5.2); out[hl] = tone(6.4)
    for on in (hr, hl):
        eave = on & np.roll(right | left, -1, 0)
        out[eave] = tone(6.8)
    return left | right | hl | hr


def coping(out, pl, mask, face, y, seed):
    """The parapet at y (its side that we see): its flat stones with a joint between them, a lit edge and a line of shadow below."""
    x, z = pl.on_wall(y); row = copes(seed); starts = np.array([s for s, _u in row]); high = np.array([u for _s, u in row])
    way = (x > -LONG + POST) & (x < -POST)
    fx, fz = pl.on_wall(y + 1 / 32)
    k = np.clip(np.searchsorted(starts, fx, "right") - 1, 0, len(row) - 1); up = high[k]
    wall = mask & way & (face == 1) & (z >= SINK) & (fz < SINK + 6)
    i = np.floor((x + LONG) * 32 / 13 + 0.3).astype(int)
    p = 3.9 + 1.3 * (each(lambda q: rnd(seed, q, 6), i) - 0.5) - 1.3 * (i != np.roll(i, 1, 1))
    out[wall] = tone(np.where(fz >= SINK + 5, 2.4, p))[wall]
    front = mask & way & (fz >= SINK + 6) & (fz < SINK + 8 + up)
    tx, _y = pl.at_height(SINK + 8)
    q = np.clip(np.searchsorted(starts, tx, "right") - 1, 0, len(row) - 1)
    top = mask & (tx > -LONG + POST) & (tx < -POST + 0.05) & ~front & (fz >= SINK + 8 + up) & (face != 2)
    worn = lumps(seed + 40, 2.0, 1.0)
    t = 5.5 + 1.3 * (each(lambda i: rnd(seed, i, 5), q) - 0.5) - 0.4 * (worn > 0.80) - 0.8 * (worn < 0.06) + 0.4 * ((worn > 0.44) & (worn < 0.52))
    out[top] = tone(t - 1.8 * (q != np.roll(q, 1, 1)))[top]
    out[front] = tone(4.9 + 0.6 * (each(lambda i: rnd(seed, i, 5), k) - 0.5) - 1.6 * (k != np.roll(k, 1, 1)))[front]
    lip = front & (fz >= SINK + 7 + up)
    out[lip] = tone(6.6 - 1.8 * (k != np.roll(k, 1, 1)))[lip]


def posts(out, pl, mask, face, y):
    """The end posts: two courses of stone under a flat cap, with a lit edge and a line of shadow under it."""
    spot = lumps(SEED + 16, 1.6, 0.8)

    def laid(u, v, p):
        low = v < 4
        t = each(lambda q: rnd(SEED + 6, q), np.floor((u + 5 * low) / 6).astype(int) + 9 * low)
        return p + 0.9 * (t - 0.5) - 1.0 * (np.floor(v) == 3) - 0.9 * (np.floor(u + 5 * low) % 6 == 5)

    for cx in (-LONG + 0.13, -0.13):
        x, z = pl.on_wall(y + 0.15); near = mask & (np.abs(pl.on_wall(y)[0] - cx) < 0.40)
        yy, zz = cx + 0.15 - pl.sx / 32, SINK + 32 * (cx + 0.15) - pl.sx / 2 - pl.sy          # the same for its side to the right
        on = near & (face == 1) & (np.abs(x - cx) < 0.16) & (z > SINK) & (z < SINK + 9)
        out[on] = tone(np.where(z >= SINK + 8, 2.0, laid((x - cx + 0.16) * 32, z - SINK, 4.3)))[on]
        on = near & (face == 2) & (np.abs(yy - y) < 0.16) & (zz > SINK) & (zz < SINK + 9)
        out[on] = tone(np.where(zz >= SINK + 8, 1.2, laid((y - yy + 0.16) * 32 + 3, zz - SINK, 2.7)))[on]
        tx, ty = pl.at_height(SINK + 12)
        top = near & (np.abs(tx - cx) < 0.19) & (np.abs(ty - y) < 0.19)
        edge = (ty > y + 0.19 - 1.5 / 32)
        out[top] = tone(5.7 + 0.9 * edge - 0.4 * (spot > 0.74) - 0.8 * (spot < 0.06))[top]


def deck_floor(out, pl, on, hurt=None):
    """Worn slabs in the way men go, two faint ruts, and the road's earth trodden onto both ends. Gives back where the ground shows through."""
    i, j = ((pl.gx + LONG) * 32).astype(int), ((pl.gy + WIDE) * 32).astype(int)
    t, joint, _e = stones(np.where(on, i, 0), np.where(on, j, 0), SEED + 9, course=(12, 15), wide=(20, 32))
    wear = lumps(SEED + 10, 5, 2.4)
    p = 4.5 + 0.7 * (t - 0.5) - 0.5 * joint + 0.4 * (wear > 0.80) - 0.4 * (wear < 0.12)
    for y in (-2.75, -1.65):                                        # the wheels' way
        p -= 0.4 * (np.abs(pl.gy - y) < 0.05 + 0.03 * wear)
    p -= 1.0 * (np.abs(pl.gy + WIDE - PAR) < 0.035)
    if hurt is not None:
        p -= hurt
    out[on] = (tone(p) * DECK_TINT)[on]
    end = np.minimum(pl.gx + LONG, -pl.gx)                          # units from the nearer end
    rag, fine = lumps(SEED + 11, 3.4, 1.5), lumps(SEED + 12, 1.6, 0.8)
    earth = on & (end < 0.12 + 0.75 * rag ** 1.3)
    step = 2 + (fine > 0.82).astype(int) - (fine < 0.22) - (np.minimum(np.abs(pl.gy + 2.75), np.abs(pl.gy + 1.65)) < 0.07)
    out[earth] = EARTH[np.clip(step, 0, 3)][earth]
    return on & (end < 0.22 * fine)


def broken_faces(out, pl, core, face, K):
    """Where the masonry tore: courses of rough blocks, darker the further down, under a pale edge of snapped slabs."""
    x = pl.at_height(K + 0.5)[1] * 32 + 200
    t, joint, _e = stones(np.where(core, x, 0), np.where(core, K, 0), SEED + 4, course=(3, 4), wide=(5, 9))
    high = np.clip(K / SINK, 0, 1)
    p = np.where(face == 3, 3.0 + 2.2 * (K >= SINK - 1), np.where(face == 1, 2.4 + 1.6 * high, 0.8 + 1.8 * high))
    p += 1.1 * (t - 0.5) - 0.8 * joint * (face != 3)
    on = core & (K < SINK)
    out[on] = tone(p)[on]
    lip = on & (face != 3) & ~np.roll(on & (face != 3), 1, 0)
    out[lip] = tone(p + 1.4)[lip]


def fallen_stones(out, pl, model, debris, face, K):
    """Every fallen block in a tone of its own with a dark edge against the next one, wet at the water."""
    x, y = pl.at_height(np.where(face == 3, K + 1.0, K + 0.5))
    i = np.clip((x - (face == 2) / 64 + model.ox) * 32, 0, model.nx - 1).astype(int)
    j = np.clip((y - (face == 1) / 64 + model.oy) * 32, 0, model.ny - 1).astype(int)
    k = np.clip(K, 0, model.nz - 1)
    n = np.where(model.ids[i, j, k] > 0, model.ids[i, j, k], nd.grey_dilation(model.ids, size=3)[i, j, k]) * debris
    steps = np.arange(0, 7.01, 0.4); c = tone(steps)
    p = steps[np.argmin(((out[..., None, :] - c) ** 2).sum(-1), -1)]
    p = np.minimum(p, 5.8) - 0.5 + 1.2 * (each(lambda q: rnd(SEED + 34, q, 1), n) - 0.5)
    for d, axis in ((1, 0), (1, 1), (-1, 1)):                       # the block behind darkens where the next one stands before it
        o = np.roll(n, -d, axis)
        p -= 1.5 * (debris & (o != n) & (o > 0) & (np.roll(pl.gx + pl.gy + K / 16, -d, axis) > pl.gx + pl.gy + K / 16 + 0.1))
    p = np.where((K < 1) & (face != 3), np.minimum(p, 2.2), p) - 0.8 * ((K < 3) & (face == 3))
    out[debris] = tone(p)[debris]
    wet = debris & (K < 3) & (K >= 1) & (face != 3)
    out[wet] *= [0.74, 0.81, 0.68]


def cracks(out, on, starts):
    """Thin breaks that run from the hole into the slabs."""
    for n, (x, y, way, long_) in enumerate(starts):
        px, py = (x - y) * 32 + AT[0], (x + y) * 16 + AT[1]
        for q in range(long_):
            i, j = int(px), int(py)
            if on[j, i]:
                out[j, i] = tone(2.0)
            px += way; py += way * 0.5 + 1.1 * (rnd(SEED + 33, n, q // 3) - 0.5)


def tufts(out, solid, pl, x0, x1, y, seed):
    """Grass at the parapet's foot on the banks."""
    h, w = solid.shape
    for q in range(int(x0 * 32), int(x1 * 32)):
        if rnd(seed, q // 5, 1) > 0.6:
            continue
        x, y_ = int(AT[0] + q - y * 32), int(AT[1] + (q / 32 + y) * 16)
        for k in range(1 + int(rnd(seed, q, 2) * 4)):
            if 0 <= x < w and 0 <= y_ - k < h:
                out[y_ - k, x] = GREENS[min(3, int(k * 0.9 + rnd(seed, q, 3) * 1.6))]; solid[y_ - k, x] = True


def picture(broken):
    """(deck, rail), both on the same canvas."""
    pl = Plate()
    look = dict(size=SIZE, anchor=(AT[0], AT[1] + SINK), ramp="town", seed=SEED, damp=5)
    model = bridge(False, False, broken)
    bare, _f, shape = draw(model, **look)
    full = draw(bridge(False, True, broken), **look)[0]
    part, below = draw(bridge(True, True, broken), **look)[2], draw(bridge(True, False, broken), **look)[2]
    out, hit, mat, face, K = bare[..., :3].astype(float), below["hit"], below["mat"], below["face"], below["K"]
    x, z = pl.on_wall(0)
    wall = hit & (mat == WALL) & (face == 1) & (K < SINK) & (np.abs(z - K - 0.5) < 1.6)
    core = shape["hit"] & (shape["mat"] == CORE)
    debris = below["hit"] & (below["mat"] == DEBRIS) & (shape["mat"] == TRIM)
    if broken:
        broken_faces(out, pl, core, shape["face"], shape["K"]); fallen_stones(out, pl, model, debris, shape["face"], shape["K"])
    near_wall(out, pl, wall)
    far = hit & (mat == FAR) & ~core
    coping(out, pl, far, face, -WIDE + PAR, SEED); posts(out, pl, far, face, -WIDE + PAR / 2)
    solid = shape["hit"] | wall
    lost = hit & ~solid                                             # under what is left of a vault
    lost &= (mat == WALL) & (pl.at_height(K)[0] < EAST)
    out[lost] = SHADE[0]; solid |= lost
    nose = cutwater(pl, out, 4 if broken else NOSE_TOP, not broken)
    solid |= nose
    stone = out.sum(-1) > 200
    wall_ = wall & ~nose
    damp = ((wall_ & (z < 3)) | (nose & ~np.roll(nose, -2, 0))) & stone
    out[damp] *= [0.72, 0.80, 0.64]
    out[((wall_ & (z < 1)) | (nose & ~np.roll(nose, -1, 0))) & stone] = [58, 62, 50]
    floor = hit & (mat == DECK) & (face == 3) & ~core
    hurt = None
    if broken:                                                      # the slabs round the hole are scorched
        d = np.minimum(np.abs(pl.gx - HOLE[0]), np.abs(pl.gx - HOLE[1])); rag = lumps(SEED + 18, 4, 2)
        hurt = 0.4 * (d < 0.12 + 0.30 * rag) + 0.8 * (d < 0.20 + 0.50 * rag)
    holes = deck_floor(out, pl, floor, hurt)
    if broken:
        cracks(out, floor, ((HOLE[0], -1.5, -1, 15), (HOLE[0], -3.0, -1, 19), (HOLE[1], -1.3, 1, 16), (HOLE[1], -2.9, 1, 13)))
    under = (K < SINK) & (mat == WALL) & hit | nose | wall
    if broken:
        under |= shape["hit"] & (shape["K"] < SINK - 1)
    solid &= ~(under & ((pl.gx > EAST - 0.02 - 0.03 * lumps(SEED + 15, 1.5, 1.5)) | (x < WEST)) & (pl.gy > -PAR))
    solid &= ~holes & ~(hit & (K < SINK) & (mat == DECK) & (face != 3) & (pl.gx > -0.2))
    side = wall & ~np.roll(wall, 1, 1) & (x < WEST + 0.1)
    out[side] = tone(2.0)
    rail = part["hit"] & (part["mat"] == RAIL)
    railc = full[..., :3].astype(float)
    coping(railc, pl, rail, part["face"], 0.0, SEED + 1); posts(railc, pl, rail, part["face"], -PAR / 2)
    foot = nd.binary_dilation(rail, structure=nd.generate_binary_structure(2, 1)) & ~rail & ((x < WEST) | (x > EAST)) & np.maximum.accumulate(rail, 0)
    out[foot] = INK; solid |= foot
    tufts(out, solid, pl, -LONG - 0.02, WEST - 0.04, 0.05, SEED + 50); tufts(out, solid, pl, EAST + 0.06, 0.02, 0.05, SEED + 51)
    a = finish(out, solid, solid & (mat == FAR))
    if broken:
        water(a, pl, debris & solid, floor)
    return a, finish(railc, rail, rail)


def water(a, pl, debris, floor):
    """The river seen through the hole, darkened by what stands over it, and the wet line round the fallen stones."""
    x, y = pl.at_height(0)
    rag = lumps(SEED + 19, 3, 1.5)
    clear = (a[..., 3] == 0) & ~floor
    ring = clear & np.roll(debris, 1, 0)
    a[ring] = tuple(WET) + (255,)
    inside = clear & ~ring & (x > WEST) & (x < EAST) & (y > -WIDE + 0.25 * rag) & (y < 0.08 - 0.45 * rag) & ((pl.gx < EAST - 0.05) | (pl.gy < -PAR))
    a[inside] = GLOOM + (150,)
    near = inside & (x < HOLE[0] + 0.30 + 0.25 * rag)
    a[near] = GLOOM + (205,)


def finish(rgb, solid, edged):
    """The picture with its dark outline over and beside the parts in `edged`, never under them."""
    line = nd.binary_dilation(edged, structure=nd.generate_binary_structure(2, 1)) & ~solid & ~np.maximum.accumulate(edged, 0)
    a = np.zeros(solid.shape + (4,), np.uint8)
    a[..., :3] = np.clip(np.round(rgb), 0, 255); a[line, :3] = INK
    a[..., 3] = np.where(solid | line, 255, 0); a[a[..., 3] == 0] = 0
    return a


def few(pieces):
    """Every colour goes to the nearest of one small set: the stone's ramp, the deck's, moss, grass, earth and dark water."""
    steps = np.arange(0, 7.01, 0.4)
    moss = [np.array([0.72, 0.80, 0.64]) * tone(p) for p in (3.2, 4.4, 5.6)]
    colours = np.vstack([tone(steps), tone(steps[4:15]) * DECK_TINT, moss, [(58, 62, 50)], EARTH, SHADE, GREENS, [INK, WET, GLOOM]]).round()
    for p in pieces.values():
        on = p[..., 3] > 0; c = p[on][:, :3].astype(float)
        p[on, :3] = colours[np.argmin(((c[:, None] - colours[None]) ** 2 @ np.array([0.3, 0.5, 0.2])), 1)]


BASKET = '''\
#..#..#..#
#ro#Oo#oO#
##########
#ihidd#dd#
.#ihd#ddd#
.##ihddd##
...####...
...#hd#...
..#ihdd#..
..######..'''


def basket():
    inks = {"#": INK, "i": (142, 138, 146), "h": (108, 104, 114), "d": (70, 66, 78), "r": (112, 52, 36), "o": (170, 74, 34), "O": (226, 128, 48)}
    rows = BASKET.split(); a = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                a[y, x] = (*[int(v) for v in inks[c]], 255)
    return a


def main():
    to = next((a[5:] for a in sys.argv[1:] if a.startswith("--to=")), "assets/pixellab/warfield/bridge")
    os.makedirs(to, exist_ok=True)
    pieces = {}
    for tail in ("", "_broken"):
        pieces["deck" + tail], pieces["rail" + tail] = picture(tail != "")
    few(pieces)
    notes = {}
    for name, a in pieces.items():
        im = Image.fromarray(a, "RGBA"); x0, y0, x1, y1 = im.getbbox()
        im.crop((x0, y0, x1, y1)).save(os.path.join(to, name + ".png"))
        notes[name] = {"size": [x1 - x0, y1 - y0], "anchor": [AT[0] - x0, AT[1] - y0]}
        print(name, notes[name], len(np.unique(a[a[..., 3] > 0][:, :3], axis=0)), "colours")
    a = basket(); Image.fromarray(a, "RGBA").save(os.path.join(to, "basket.png"))
    notes["basket"] = {"size": [a.shape[1], a.shape[0]], "anchor": [a.shape[1] // 2, a.shape[0] - 2]}
    with open(os.path.join(to, "bridge.json"), "w", newline="\n") as f:
        json.dump(notes, f, indent=1); f.write("\n")


if __name__ == "__main__":
    main()
