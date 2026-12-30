"""The War Field's town wall, seen from the town's side (2026-12-29): the wall in slices, two stairs, the gatehouse in three states, the tower.

usage: python tools/dev/landmarks/war_wall.py [--to=dir]     (from the project root; needs numpy, scipy, PIL)
Writes the pictures and wall.json (size, anchor and named points of each) to assets/pixellab/warfield/wall.
The wall runs along ground y with the field to the west, so what we see is its inner face (+x), in the shade, and the walk on its top. Ground
units from the front corner: the inner face is x 0, the wall stands at x -1.3125 to 0 and runs north, to negative y.
  run_a, run_b, run_c   96 px wide cuts of one endless wall: each next one stands 96 px to the right and 48 px up, in any order
                        (each brings one more column of the wall on either side, so that no hairline opens between two when the camera zooms)
  run_x                 the same wall along ground x, its inner face to the south (+y), in the sun: a 96 px wide cut that ends at the anchor's
                        column on the right; each next one stands 96 px to the left and 48 px up
  run_x_w               its first slice, laid after tower_corner in place of a run_x: its left end is cut along the tower's side, which stands PROUD
                        of the line where the slice would begin; anchored like a run_x
  stair_n, stair_s      a flight that rises to the north or the south, laid over a run; the anchor is the wall's face at its top end
  gate, _damaged, _ruins   3 units long, drawn after the runs beside it; anchor: its south corner on the line of the runs' face
  tower_corner          the same with a second door instead of the banner, where run_x_w meets it; it brings the last 4 px of the west wall along, which
                        ends 0.125 units short of it
  tower                 stands PROUD in front of the runs' face and is drawn after them; only what the walls beside it leave to be seen
"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mason import *
from landmarks import crown, citadel_tower
from parts import basket, lift, old, put, INK

THICK, WALK, PAR = 1.3125, 43, 5 / 32
LONG = 3.0                                      # a slice, and the gatehouse
SEED = 71
PROUD = 0.1875                                  # how far a tower stands out of the wall
GATE_OUT, GATE_TOP = 0.09, 62
ARCH, ARCH_HIGH, DEEP = 34, 26, 4
RAMP = "pale"
EDGE = nd.generate_binary_structure(2, 1)


def tone(p, ramp=RAMP):
    """A colour of the ramp at step p (0 to 7), in the maker's own fine steps."""
    c = np.array(RAMPS[ramp], float); p = np.clip(np.round(np.asarray(p, float) * 2.5) / 2.5, 0, 7)
    a = np.floor(p).astype(int); f = (p - a)[..., None]
    return c[a] * (1 - f) + c[np.minimum(a + 1, 7)] * f


# --- the wall ---

def rampart(m, y0, y1, arches=True):
    """The endless wall from y0 (north) to y1 (south): it repeats every 3 units, two blind arches to each."""
    w, k = 0.0, -THICK
    for z in range(0, 7):
        m.box(k, w + 0.07 * (1 - z / 7), y0, y1, z, z + 1)
    m.box(k, w, y0, y1, 0, 37)
    m.box(k, w + 0.03, y0, y1, 35, 37, TRIM)                        # the string course, and the walk's own stones over it
    m.box(k, w + 0.05, y0, y1, 37, 40); m.box(k, w + 0.08, y0, y1, 40, WALK, TRIM)
    m.box(k + PAR, w + 0.08, y0, y1, WALK - 1, WALK, TRIM)
    m.box(w - 0.04, w + 0.08, y0, y1, WALK, WALK + 2, TRIM)          # a low kerb is all that keeps a man from the edge
    m.box(k, k + PAR, y0, y1, WALK, WALK + 7)
    n = int(np.floor(y0 * 2)), int(np.ceil(y1 * 2))
    for i in range(n[0], n[1]):
        a = i / 2 + 3 / 32
        m.box(k, k + PAR, max(a, y0), min(a + 10 / 32, y1), WALK + 7, WALK + 14)
        m.box(k - 0.02, k + PAR + 0.02, max(a - 0.02, y0), min(a + 10 / 32 + 0.02, y1), WALK + 14, WALK + 15, TRIM)
    if arches:
        for i in range(int(np.floor(y0 / 1.5)) - 1, int(np.ceil(y1 / 1.5)) + 1):
            c = i * 1.5 + 0.75
            if y0 < c < y1:
                m.hole("R", c, w, 4, 31, 27, 6, STONE)
            b = i * 1.5
            if y0 <= b <= y1:                                       # a buttress between each two
                m.box(w, w + 0.10, b - 0.13, b + 0.13, 0, 24)
                for z in range(24, 32):
                    m.box(w, w + 0.10 * (1 - (z - 24) / 8), b - 0.13, b + 0.13, z, z + 1)
                m.box(w, w + 0.14, b - 0.17, b + 0.17, 0, 5)
    return m


def barrel(m, x, y, high=13, r=0.125):
    m.round(x, y, r - 0.015, 0, high, WOOD); m.round(x, y, r, 3, high - 3, WOOD)
    m.round(x, y, r - 0.045, high - 1, high, AIR)


def crate(m, x, y, a, z=0):
    m.box(x - a / 2, x + a / 2, y - a / 2, y + a / 2, z, z + int(a * 32), WOOD)


def runs():
    """a, b and c side by side in one model, with more of the wall at both ends; what differs keeps clear of the cuts."""
    m = Model(THICK, 11.0, 66, 1.6)
    rampart(m, -11.0 - 1.6, 1.6)
    b, c = -3.0, -6.0
    m.hole("R", b - 2.25, -6 / 32, 1, 13, 21, 3, WOOD)      # b: a small door in its north arch
    m.box(-6 / 32, 0.06, b - 2.25 - 0.26, b - 2.25 + 0.26, 0, 2, TRIM)
    barrel(m, 0.27, b - 1.36); barrel(m, 0.27, b - 1.64); barrel(m, 0.17, b - 1.90, 11, 0.11)
    y0, y1 = c - 1.22, c - 0.28                                     # c: a lean-to store in its south arch, crates beside it
    m.box(0, 0.36, y0, y1, 0, 15, AIR)
    for x, y in ((0.34, y0 + 0.03), (0.34, y1 - 0.06), (0.34, (y0 + y1) / 2)):
        m.box(x, x + 2 / 32, y, y + 2 / 32, 0, 14, WOOD)
    for i in range(16):
        x = i / 32
        z = 23 - i * 0.55
        m.box(x, x + 1 / 32, y0 - 0.06, y1 + 0.06, z - 1, z + 1, WOOD)
    crate(m, 0.15, y0 + 0.24, 0.24); crate(m, 0.15, y1 - 0.28, 0.27); crate(m, 0.14, y0 + 0.26, 0.17, 7)
    crate(m, 0.18, c - 1.95, 0.28); crate(m, 0.17, c - 2.28, 0.22); crate(m, 0.16, c - 1.98, 0.19, 9)
    return m


def arches(n0, n1, but=None):
    """The rings of the wall's blind arches, but for those between `but`."""
    return [(0.0, i * 1.5 + 0.75, 4, 31, 27) for i in range(n0, n1) if not (but and but[0] < i * 1.5 + 0.75 < but[1])]


def turned(m):
    """The model with x and y changed about: a wall along y becomes one along x, its inner face to the south."""
    m.m = m.m.transpose(1, 0, 2).copy(); m.nx, m.ny, m.ox, m.oy = m.ny, m.nx, m.oy, m.ox
    return m


def flight(north):
    """The wall with a stair against it. Its top end is y 0; the ground end lies 1.6 units south (rising north) or north of it."""
    m = Model(THICK, 3.0, 66, 2.6)
    rampart(m, -3.0 - 2.6, 2.6)
    s = 1 if north else -1
    lo = lambda a, b: (min(a * s, b * s), max(a * s, b * s))
    a, b = lo(0, 0.32)
    m.box(0, 0.60, a, b, 0, WALK)                                   # the landing
    for i in range(STEPS):
        a, b = lo(0.32 + 1.28 * i / STEPS, 0.32 + 1.28 * (i + 1) / STEPS)
        m.box(0, 0.60, a, b, 0, int(climb(0.32 + 1.28 * (i + 0.5) / STEPS)))
    m.box(-0.05, 0.12, *lo(-0.0, 0.32), WALK, WALK + 2, AIR)         # no kerb where men step onto the walk
    m.hole("R", 0.40 * s, 0.60, 1, 15, 21, 6, DARK)
    return m


STEPS = 8


def climb(d):
    """How high the flight stands `d` units from its top end."""
    i = np.floor((np.asarray(d, float) - 0.32) / 1.28 * STEPS)
    return np.where(np.asarray(d) < 0.32, WALK, np.round((WALK - 5) * (1 - np.clip(i, 0, STEPS) / STEPS)))


def gatehouse(leaves=True):
    m = Model(THICK, 3.0, 70, 1.8)
    rampart(m, -3.0 - 1.8, 1.8)
    x, k, y0, y1, c = GATE_OUT, -THICK, -2.91, -0.03, -1.5
    m.box(k, x, y0, y1, 0, WALK)
    for z in range(0, 8):
        o = 0.05 * (1 - z / 8)
        m.box(k, x + o, y0, y1, z, z + 1)
    for a, b in ((y0, y0 + 0.36), (y1 - 0.36, y1)):                 # its two flat corner piers
        m.box(x, x + 0.06, a, b, 0, WALK - 1)
    m.box(k, x + 0.05, y0, y1, WALK - 1, WALK, TRIM)
    m.box(k + PAR, x + 0.06 - PAR, y0 - 0.05, y1 + 0.05, WALK, GATE_TOP, AIR)      # open to the walks at both ends
    for x0, x1, foot, top, cap in ((x + 0.06 - PAR, x + 0.06, WALK, WALK + 6, WALK + 12), (k, k + PAR, WALK, WALK + 9, GATE_TOP - 1)):
        m.box(x0, x1, y0, y1, foot, top)
        for i in range(6):
            a = y0 + i * (y1 - y0 - 0.32) / 5
            m.box(x0, x1, a, a + 0.32, top, cap); m.box(x0 - 0.02, x1 + 0.02, a - 0.02, a + 0.34, cap, cap + 1, TRIM)
    if leaves:
        m.hole("R", c, x, 1, ARCH, ARCH_HIGH - 1, DEEP, WOOD)
    return m


def gate_hurt():
    m = gatehouse(); x = GATE_OUT
    for y, z, r, out in ((-0.32, 53, 6.5, 0.0), (-1.02, 55, 5.5, 0.0), (-2.62, 52, 8.0, 0.0), (-2.2, 56, 5, 0.0),):
        m.bite(x + out, y, z, r, SEED + int(-y * 100), 0.9)
    for y, r in ((-0.55, 7), (-1.75, 6), (-2.75, 7)):
        m.bite(-THICK + 0.06, y, GATE_TOP - 2, r, SEED + int(-y * 90))
    m.rubble([(x + 0.06 + 0.22 * rnd(SEED, i, 1), -0.1 - 0.75 * rnd(SEED, i, 2) - (2.0 if i % 2 else 0.0)) for i in range(16)], SEED + 5, (3, 6))
    return m


def gate_fallen():
    """The middle of the gatehouse is gone: a ragged gap from the ground up, wide at the top, and stumps that still meet the walls beside it."""
    m = gatehouse(False)
    cx, cy = (np.arange(m.nx) // 9), (np.arange(m.ny) // 7)         # it broke stone by stone, so whole blocks stand or are gone
    r = np.random.default_rng(SEED + 9)
    n = r.random((cx[-1] + 1, cy[-1] + 1))[cx[:, None], cy[None, :]]
    X = ((cx * 9 + 4.5) / 32 + m.X[0, 0])[:, None]; Y = ((cy * 7 + 3.5) / 32 + m.Y[0, 0])[None, :]
    s = X - Y - 0.10 - 0.22 * n                                     # the run to the south is cut along x = y: all of that side stands so far
    south = np.where(s < 0, 99, np.maximum(WALK - 6 - s / 0.62 * 40, 0))
    q = -Y - 2.12 - 0.12 * n
    north = np.where(q > 0.70, 99, np.maximum(q / 0.70 * 46 + 4, 0) * (q > 0))
    height = np.maximum(np.where(Y > -1.5 + 0.35 * X, south, 0), np.where(Y < -1.9, north, 0))
    height = np.where(height < 90, np.floor(height / 5) * 5, 99)
    edge = (m.X > -0.2) & (m.Y > -3.0) & (m.Y < 0.02) | (m.X < -1.0) & (m.Y > -2.93) & (m.Y < -1.9)
    height = np.where(edge, np.minimum(height, WALK + 2 + 3 * (n > 0.5)), height)      # no lonely piece of a parapet is left standing
    z = np.arange(m.nz)[None, None, :]
    gone = z >= height[..., None]
    top = (z >= height[..., None] - 2) & ~gone
    stone = (m.m == STONE) | (m.m == TRIM)
    m.m[top & stone & (n < 0.62)[..., None] & (height < 90)[..., None]] = CORE; m.m[gone] = AIR
    spots, big = [], []
    for i in range(80):                                             # the heap lies on both sides of the way, thin in the middle
        side = 1 if i % 2 else -1
        q = 0.50 + 0.75 * rnd(SEED, i, 21) ** 1.3
        big.append((-THICK + 0.1 + (THICK + 0.35) * rnd(SEED, i, 22), -1.5 + side * q, q, i))
    for x, y, q, i in big:
        s = 4 + 6 * rnd(SEED, i, 23)
        m.box(x - s / 64, x + s / 64, y - s / 64 * 1.2, y + s / 64 * 1.2, 0, 2 + (q - 0.45) * 16 * (0.6 + 0.6 * rnd(SEED, i, 24)), STONE if i % 3 else CORE)
    for i in range(12):
        spots.append((-THICK + 0.1 + (THICK + 0.5) * rnd(SEED, i, 31), -1.5 + 0.9 * (rnd(SEED, i, 32) - 0.5)))
    m.rubble(spots, SEED + 33, (2, 5))
    return m


def tower(corner=False):
    """The Citadel's tower with the walls on both sides of it, their inner face PROUD behind its own. The corner one has a door on each of its sides."""
    m = citadel_tower()
    big = Model(1.3, 1.3, 110, 1.4)
    k = int(round((big.ox - m.ox) * 32))
    w = Model(THICK, 1.3, 110, 1.4)
    rampart(w, -1.3 - 1.4, 1.4, False)
    # the wall's grid begins THICK + 1.4 units behind its face, the tower's 1.3 + 1.4 behind its own
    at = int(round((big.ox - PROUD - w.ox) * 32))
    a, b = max(at, 0), min(at + w.nx, big.nx)
    big.m[a:b] = w.m[a - at:b - at]
    t = m.m; t = t.copy()
    part = big.m[k:k + m.nx, k:k + m.ny]
    part[t > 0] = t[t > 0]
    face = -0.09
    big.hole("R", -0.65, face, 44, 9, 18, 3, STONE, False)          # the window goes: a banner hangs there
    big.box(face - 4 / 32, face, -0.85, -0.45, 40, 66)
    if corner:
        big.hole("R", 0.03 - THICK / 2, face, WALK, 11, 19, 7, DARK, True, 2)
    big.hole("L", -PROUD - THICK / 2 + 0.03, face, WALK, 11, 19, 7, DARK, True, 2)
    return big


# --- the picture ---

class Plate:
    """Where each pixel looks: the ground under it, and how far that ground moves for a px of height."""
    def __init__(self, size, anchor):
        w, h = size
        self.px, self.py = np.meshgrid(np.arange(w) + 0.5, np.arange(h) + 0.5)
        self.sx, self.sy = self.px - anchor[0], self.py - anchor[1]
        self.gx, self.gy = self.sx / 64 + self.sy / 32, self.sy / 32 - self.sx / 64
        self.anchor = anchor

    def at_height(self, z):
        return self.gx + z / 32, self.gy + z / 32

    def on_face(self, x):
        """(y, height) of the point seen on an upright wall that stands at x and faces us."""
        y = x - self.sx / 32
        return y, (x + y) * 16 - self.sy

    def on_south(self, y):
        """(x, height) of the point seen on an upright wall that stands at y and faces south."""
        x = y + self.sx / 32
        return x, (x + y) * 16 - self.sy

    def spot(self, x, y, z):
        return int(round(self.anchor[0] + (x - y) * 32)), int(round(self.anchor[1] + (x + y) * 16 - z))


def slabs(out, pl, info, x0, x1, z, turn=False):
    """The walk: three rows of worn flagstones, the same again every 96 px; calm, for men stand on it."""
    gx, gy = pl.at_height(info["K"] + 0.5)
    if turn:
        gx, gy = gy, gx
    on = info["hit"] & (info["face"] == 3) & (np.abs(info["K"] + 1 - z) < 1.1) & (gx > x0) & (gx < x1)
    u = np.floor(-gy * 32).astype(int) % 96; row = np.clip(np.floor((gx - x0) / (x1 - x0) * 3), 0, 2).astype(int)
    k, joint = np.ones(on.shape), np.zeros(on.shape, bool)
    for r in range(3):
        n = (5, 4, 5)[r]; ends = [int(96 * (e + 0.34 * (rnd(SEED, r, e, 5) - 0.5)) / n + 13 * r) % 96 for e in range(n)]
        ends.sort()
        i = sum((u >= e).astype(int) for e in ends) % n
        t = np.array([rnd(SEED, r, q, 6) for q in range(n)])[i]
        k = np.where(row == r, 0.71 + 0.055 * t, k)
        joint |= (row == r) & np.isin(u, ends)
    joint |= (row != np.roll(row, 1, 0)) & np.roll(on, 1, 0)
    k = np.where(joint, 0.62, k)
    out[on] *= k[on][:, None]


def course(out, pl, info, turn=False, gate=(0, 0)):
    """The stones that carry the walk's edge, by the pixel: a pale lip, the shadow under it, one plain course; and the dim floors of the arches."""
    side = info["face"] == (1 if turn else 2)
    x, y = pl.at_height(info["K"] + 0.5)
    if turn:
        x, y = y, x
    K = info["K"]
    near = info["hit"] & (x > -0.06) & (x < 0.13) & np.isin(info["mat"], (STONE, TRIM)) & ~((y > gate[0]) & (y < gate[1]))
    i = np.floor(-y * 32).astype(int) % 96
    cut = np.isin(i, (7, 25, 40, 58, 73, 90))
    lift_ = 1.3 if turn else 0.0
    for lo, hi, p in ((40, 45, 3.7), (37, 40, 1.1), (35, 37, 3.0)):
        on = near & side & (K >= lo) & (K < hi)
        out[on] = tone(p + lift_ - 0.9 * (cut & (lo != 37)))[on]
    floor = info["hit"] & (info["face"] == 3) & (K < 7) & (x < 0.12) & (x > -0.3)
    out[floor] *= 0.70


def ring(out, pl, info, wall, c, z0, wide, high, thick=3, turn=False):
    """The dressed stones round an opening: wedges over the arch, quoins down its sides, laid flat on the wall's face."""
    y, z = pl.on_face(wall)
    if turn:
        y, z = pl.on_south(wall)
    x0, y0 = pl.at_height(info["K"] + 0.5)
    face = info["hit"] & (info["face"] == (1 if turn else 2)) & (np.abs((y0 if turn else x0) - wall) < 0.05) & (info["mat"] != CORE)
    u = (y - c) * 32; half = wide / 2.0; top = z0 + high; v = z - (top - half)
    far = np.where(v > 0, np.hypot(u, v), np.abs(u))
    on = face & (far >= half - 0.6) & (far < half + thick) & (z >= 1)
    n = max(7, int(half * 0.75) | 1)
    k = np.where(v > 0, np.floor(np.arctan2(v, u) / np.pi * n), 40 + np.floor(z / 5) + 20 * (u > 0)).astype(int)
    t = np.vectorize(lambda q: rnd(SEED, 44, q))(k)
    joint = (k != np.roll(k, 1, 1)) & (v > 0) | (v <= 0) & (np.floor(z) % 5 == 0)
    p = (5.0 if turn else 3.3) + 0.8 * (t - 0.5) - 1.2 * joint + 0.5 * (k == n // 2)
    out[on] = tone(p)[on]
    rim = face & (far >= half + thick) & (far < half + thick + 1) & (z >= 1)
    out[rim] *= 0.78


def leaves(out, pl, info, broken):
    """The gate's two leaves in the arch: planks, iron bands with studs, the bar across both."""
    on = info["hit"] & (info["mat"] == WOOD) & (info["face"] == 2)
    y, z = pl.on_face(GATE_OUT - DEEP / 32)
    u = -(y + 1.5) * 32                                             # px from the seam between the leaves, to the right
    plank = np.floor((u + 60) / 4).astype(int)
    p = 2.5 + 0.9 * (np.vectorize(lambda q: rnd(SEED, 3, q))(plank) - 0.5) - 1.0 * (np.floor(u + 60) % 4 == 0)
    far = np.where(z > ARCH_HIGH - ARCH / 2, np.hypot(u, z - ARCH_HIGH + ARCH / 2), np.abs(u))
    p -= 1.1 * (far > ARCH / 2 - 5) * (z > 9)                       # the arch's own shade lies along its rim
    out[on] = tone(p, "wood")[on]
    out[on & (np.abs(u) < 0.6)] = tone(0.4, "wood")
    for at in (5, 19):
        band = on & (np.abs(z - at) < 1.0)
        out[band] = tone(1.8, "iron"); out[band & (np.floor(u + 60) % 4 == 2)] = tone(4.0, "iron")
    if not broken:
        bar = on & (np.abs(z - 12) < 2.0) & (np.abs(u) < ARCH / 2 - 1)
        out[bar] = tone(np.where(z > 12.4, 4.8, 3.4), "wood")[bar]
        under = on & (z <= 10) & (z > 9)
        out[under] = tone(1.0, "wood")
        for s in (-9, 9):
            out[on & (np.abs(u - s) < 1.1) & (np.abs(z - 12) < 3.0)] = tone(2.4, "iron")
        return
    for q, (u0, z0, long_, lean) in enumerate(((-9, 24, 13, 0.25), (-3, 17, 15, -0.2), (6, 23, 12, 0.3), (11, 13, 11, -0.3), (0, 27, 27, 0.0), (-13, 10, 8, 0.1))):
        t = z0 - z                                                  # daylight through split planks
        gap = on & (t >= 0) & (t < long_) & (np.abs(u - u0 - lean * t) < 0.6 + 0.8 * np.sin(np.pi * np.clip(t / long_, 0, 1)))
        rim = np.roll(gap, 1, 1) & on & ~gap
        out[gap] = (150, 140, 118) if q in (1, 2, 4) else INK[:3]
        out[rim] = tone(4.8, "wood")
    for s, lean in ((-1, 0.30), (1, 0.42)):                         # the bar, cracked in the middle
        bar = on & (u * s > 1.0) & (np.abs(u) < ARCH / 2 - 1) & (np.abs(z - 12 + lean * (ARCH / 2 - np.abs(u)) * 0.6) < 1.8)
        out[bar] = tone(np.where(np.floor(u) % 7 == 0, 2.8, 4.0), "wood")[bar]


def bracket(out, solid, x, y):
    """An iron torch holder on a wall, empty. (x, y) is the foot of its flame."""
    dots = {(-2, 0): 4.5, (-1, 0): 5.2, (0, 0): 5.2, (1, 0): 4.5, (-2, 1): 1.5, (-1, 1): 3.0, (0, 1): 3.0, (1, 1): 1.5, (-1, 2): 1.5, (0, 2): 2.6,
        (-1, 3): 1.0, (0, 3): 2.6, (-1, 4): 1.0, (0, 4): 2.6, (0, 5): 1.0, (-1, 5): 1.0, (-2, 4): 1.0, (-3, 5): 1.0, (-3, 6): 1.0, (-2, 6): 0.8, (-1, 6): 0.8}
    for (dx, dy), p in dots.items():
        out[y + 1 + dy, x + dx] = tone(p + 1.0, "iron"); solid[y + 1 + dy, x + dx] = True


def lying_leaf(out, solid, pl, cx, cy, turn, seed, far=0.98, wide=0.50):
    """A gate leaf on its back in the way: planks along it, two iron bands, a splintered end."""
    c, s = np.cos(turn), np.sin(turn)
    x, y = pl.at_height(3.0)
    a, b = (x - cx) * c + (y - cy) * s, -(x - cx) * s + (y - cy) * c
    rag = np.vectorize(lambda q: rnd(seed, q))(np.floor((b + 2) * 32 / 5).astype(int))
    on = (a > -far / 2) & (a < far / 2 - 0.34 * rag) & (np.abs(b) < wide / 2)
    p = 3.6 + 0.9 * (rag - 0.5) - 1.0 * (np.floor((b + 2) * 32) % 5 == 0)
    out[on] = tone(p, "wood")[on]
    for q in (-0.30, 0.12):
        out[on & (np.abs(a - q) < 0.035)] = tone(2.2, "iron")
    for d in (1, 2):
        low = np.roll(on, d, 0) & ~on
        out[low] = tone(1.0, "wood"); solid |= low
        on |= low
    solid |= on
    line = nd.binary_dilation(on, structure=EDGE) & ~on & ~solid
    out[line] = INK[:3]; solid |= line


def few(a):
    """Every colour goes to the nearest of one small set, the same for all pieces: so any two cuts of the wall match. Only what is green goes to moss."""
    global _set, _moss
    if _set is None:
        steps = np.arange(0, 7.01, 0.4)
        moss = np.array([0.84, 0.95, 0.68])
        _moss = np.unique((tone(steps[2:11]) * moss).round(), axis=0)
        _set = np.unique(np.vstack([tone(steps), tone(steps, "wood"), tone(steps, "iron")[::2], [INK[:3], (30, 24, 34), (150, 140, 118),
            (44, 40, 50), (34, 30, 40), (92, 86, 92)]]).round(), axis=0)
        for key in ((38, 66, 74), (34, 39, 41)):                    # the game reads these two as water
            _set = _set[np.abs(_set - np.array(key)).max(-1) > 3]; _moss = _moss[np.abs(_moss - np.array(key)).max(-1) > 3]
    on = a[..., 3] > 0; c = a[on][:, :3].astype(float)
    far = lambda s: (c[:, None] - s[None]) ** 2 @ np.array([0.3, 0.5, 0.2])
    d, g = far(_set), far(_moss)
    a[on, :3] = np.where((g.min(1) < 0.35 * d.min(1))[:, None], _moss[np.argmin(g, 1)], _set[np.argmin(d, 1)])
    a[~on] = 0
    return a


_set = _moss = None


def cloth():
    """The banner the corner towers hang on their right side: cut for that side, never turned round."""
    return lift(old("town_tower_corner"), (98, 58, 117, 100), "banner")


def picture(model, size, anchor, mine=None, walk=True, damp=8, turn=False, columns=None, gate=(0, 0), rings=(), **look):
    """(colours, solid, plate, info) of what belongs to `mine` (x, y, z at each pixel -> bool), outlined against the clear."""
    raw, _f, info = draw(model, size, anchor, ramp=RAMP, seed=SEED, damp=damp, period=96, **look)
    pl = Plate(size, anchor)
    out = raw[..., :3].astype(float); hit = info["hit"]
    if walk:
        slabs(out, pl, info, -THICK + PAR, -0.04, WALK, turn)
        course(out, pl, info, turn, gate)
    for q in rings:
        ring(out, pl, info, *q, turn=turn)
    solid = hit.copy()
    if mine is not None:
        f, K = info["face"], info["K"]
        x, y = pl.at_height(np.where(f == 3, K + 1.0, K + 0.5))
        keep_ = mine(np.where(f == 2, x - 0.5 / 32, x), np.where(f == 1, y - 0.5 / 32, y), K)
        if columns:                                                 # all of its own slice, whatever stands there
            keep_ |= (pl.px > anchor[0] + columns[0]) & (pl.px < anchor[0] + columns[1])
        solid &= keep_
        out[~solid] = 0
    line = nd.binary_dilation(hit, structure=EDGE) & ~hit
    line &= nd.binary_dilation(solid, structure=EDGE)
    out[line] = INK[:3]; solid |= line
    return out, solid, pl, info


def whole(out, solid):
    a = np.zeros(solid.shape + (4,), np.uint8)
    a[..., :3] = np.clip(np.round(out), 0, 255); a[..., 3] = solid * 255
    return few(a)


def planks(out, pl, info):
    """Barrels, crates, the lean-to's roof and the small door: boards and hoops by the pixel."""
    x, y = pl.at_height(info["K"] + 0.5); K, f = info["K"], info["face"]
    on = info["hit"] & (info["mat"] == WOOD); i = np.floor(-y * 32).astype(int)
    roof = on & (K >= 14) & (x > -0.02); side = on & ~roof & (f != 3); lid = on & ~roof & (f == 3)
    t = np.vectorize(lambda q: rnd(SEED, 61, q))(i // 5)
    out[roof] = tone(3.9 + 1.1 * (t - 0.5) - 1.3 * (i % 5 == 0) - 0.5 * (np.floor(x * 32) % 6 == (i // 5) % 6), "wood")[roof]
    h = np.indices(on.shape)[1]
    out[side] *= np.where(np.isin(K, (3, 9)), 0.55, np.where(h % 4 == 0, 0.80, 1.0))[side][:, None]
    out[lid] *= np.where(i % 4 == 0, 0.82, 1.0)[lid][:, None]


def soot(out, info, spots):
    """Smoke stains, three steps of dark with a ragged edge, drawn upward: (x, y) of the foot, half width, height."""
    on = info["hit"] & (info["mat"] != WOOD); h, w = on.shape
    py, px = np.mgrid[0:h, 0:w] + 0.5
    n = nd.gaussian_filter(np.random.default_rng(SEED + 5).random((h, w)), (2.2, 1.0)); n = (n - n.min()) / (n.max() - n.min())
    dark = np.zeros((h, w))
    for x, y, r, up in spots:
        v = (y - py) / up
        dark = np.maximum(dark, np.where((v > -0.15) & (v < 1), 1 - np.abs(px - x) / (r * (0.75 + 0.5 * v)) - 0.5 * np.maximum(v, 0), 0) + 0.7 * (n - 0.6))
    for lo, k in ((0.10, 0.84), (0.34, 0.80), (0.58, 0.80)):
        out[on & (dark > lo)] *= k


def main():
    to = next((a[5:] for a in sys.argv[1:] if a.startswith("--to=")), "assets/pixellab/warfield/wall")
    os.makedirs(to, exist_ok=True)
    notes, pieces = {}, {}

    def keep(name, a, anchor, crop=None, **points):
        ys, xs = np.nonzero(a[..., 3])
        x0, x1 = crop or (int(xs.min()), int(xs.max()) + 1)
        inside = (xs >= x0) & (xs < x1); y0, y1 = int(ys[inside].min()), int(ys[inside].max()) + 1
        pieces[name] = Image.fromarray(a[y0:y1, x0:x1], "RGBA")
        notes[name] = {"size": [x1 - x0, y1 - y0], "anchor": [anchor[0] - x0, anchor[1] - y0], **{k: [v[0] - x0, v[1] - y0] for k, v in points.items()}}

    only = [a for a in sys.argv[1:] if not a.startswith("--")]
    want = lambda n: not only or n in only
    if want("runs"):
        at = (100, 300)
        out, solid, pl, info = picture(runs(), (100 + 96 * 3 + 60, 330), at, rings=arches(-7, 1) + [(-6 / 32, -5.25, 1, 13, 21, 2)])
        planks(out, pl, info)
        a = whole(out, solid)
        for i, n in enumerate("abc"):
            keep("run_" + n, a, (at[0] + 96 * i, at[1] - 48 * i), (at[0] + 96 * i - 1, at[0] + 96 * (i + 1) + 1))
    if want("runs"):
        at = (260, 300); m = Model(THICK, 5.0, 66, 1.6)
        out, solid, pl, info = picture(turned(rampart(m, -6.6, 1.6)), (320, 330), at, turn=True, rings=arches(-5, 1))
        keep("run_x", whole(out.copy(), solid), at, (at[0] - 97, at[0] + 1))
        # its first slice, against the corner tower's side: laid after the tower, cut along the tower's face, and in its shadow
        x, y = pl.at_height(np.where(info["face"] == 3, info["K"] + 1.0, info["K"] + 0.5)); x = x + LONG
        shade = info["hit"] & (info["face"] == 3) & (info["K"] < WALK + 3) & (info["K"] > 30) & (y + x - PROUD < -0.10) & (x - PROUD < 0.75)
        out[shade] = 0.32 * out[shade] + 0.5 * tone(2.6); solid &= x > PROUD - 0.09
        keep("run_x_w", whole(out, solid), at)
        cut = np.asarray(pieces["run_x_w"]); n = notes["run_x_w"]; w = n["anchor"][0]
        pieces["run_x_w"] = Image.fromarray(cut[:, :w + 1].copy(), "RGBA"); n["size"][0] = w + 1
    if want("stairs"):
        for n, north in (("stair_n", True), ("stair_s", False)):
            at = (110, 170)
            s = 1 if north else -1
            mine = lambda x, y, z: (y * s > -0.01) & (y * s < 1.61) & (x < 0.62) & ((x > 0) & (z < climb(y * s - 1 / 32)) | (x > -0.11) & (z == WALK - 1) & (y * s < 0.33))
            out, solid, pl, info = picture(flight(north), (240, 240), at, mine, rings=[(0.60, 0.40 * s, 1, 15, 21, 2)])
            x, y = pl.at_height(info["K"] + 0.5)                    # a pale nose to every step, and its shadow
            side = info["hit"] & solid & (info["face"] == 2) & (x > 0.55); top = climb((np.floor(y * 32) + 0.5) / 32 * s)
            out[side & (info["K"] == top - 1)] = tone(5.0); out[side & (info["K"] == top - 2)] = tone(1.8)
            keep(n, whole(out, solid), at, **{"from": pl.spot(0.3, 1.6 if north else -1.6, 0)})
    if want("gates"):
        at = (100, 170); size = (260, 240)
        mine = lambda x, y, z: (y < 0.0) & (y > -2.95) & ((x > 0.0) | (z > WALK) | (y < -0.02))
        lamp = [(GATE_OUT + 0.02, -1.5 + s * 0.86, 22) for s in (1, -1)]
        for n, make in (("gate", gatehouse), ("gate_damaged", gate_hurt)):
            hurt_ = n != "gate"
            pl = Plate(size, at); s = lambda y, z: pl.spot(GATE_OUT, y, z)
            look = dict(cracks=[s(-0.5, 41) + (17, 3), s(-2.5, 40) + (15, 5), s(-1.95, 41) + (9, 8)]) if hurt_ else {}
            out, solid, pl, info = picture(make(), size, at, mine, columns=(0, 96), gate=(-2.95, -0.01), rings=[(GATE_OUT, -1.5, 1, ARCH, ARCH_HIGH - 1, 4)] + arches(-5, 1, (-3, 0)), **look)
            leaves(out, pl, info, hurt_)
            if hurt_:
                soot(out, info, [s(-1.20, 25) + (11, 26), s(-1.95, 24) + (9, 22), s(-0.45, 6) + (7, 22)])
            for x, y, z in lamp:
                if not (hurt_ and y > -1.5):
                    bracket(out, solid, *pl.spot(x, y, z))
            flames = {"flame_n": pl.spot(*lamp[1])} if hurt_ else {"flame_s": pl.spot(*lamp[0]), "flame_n": pl.spot(*lamp[1])}
            keep(n, whole(out, solid), at, plate=pl.spot(GATE_OUT, -1.5, 37), **flames)
        out, solid, pl, info = picture(gate_fallen(), size, at, mine, damp=3, columns=(0, 96), gate=(-2.95, -0.01), rings=arches(-5, 1, (-3, 0)))
        lying_leaf(out, solid, pl, -0.30, -1.22, 0.35, SEED + 41); lying_leaf(out, solid, pl, 0.42, -1.72, 2.75, SEED + 42, 0.86)
        keep("gate_ruins", whole(out, solid), at, plate=pl.spot(GATE_OUT, -1.5, 37))
    if want("tower"):
        at = (100, 190)
        mine = lambda x, y, z: (y < 0.06) & (y > -1.40) & (x > np.where(z >= 66, -1.45, -1.23)) & ((y < -0.08) | (z >= 58) & ((x > -1.15) | (z >= 66)) | (x > -0.095) | (z < 14) & (x > -PROUD - 0.02))
        for n, corner in (("tower", False), ("tower_corner", True)):
            out, solid, pl, info = picture(tower(corner), (200, 220), at, mine, walk=False, columns=(-10, 2) if corner else None, streaks=[(0, 400, 61, 20, 1), (0, 400, 61, 20, 2)])
            im = Image.fromarray(whole(out, solid), "RGBA")
            if not corner:
                c = cloth(); put(im, c, at[0] + 21 - c.width // 2, at[1] - 11 - 66)
            top = (at[0], at[1] - 131 + 17)
            basket(im, top[0], top[1], None, 11)
            keep(n, np.array(im), at, flame=(top[0], top[1] + 2))
    for n, im in pieces.items():
        im.save(os.path.join(to, n + ".png"))
        a = np.asarray(im).astype(int); c = a[a[..., 3] > 0][:, :3]
        near = [int((np.abs(c - k).max(-1) <= 2).sum()) for k in (np.array((38, 66, 74)), np.array((34, 39, 41)))]
        print(n, notes[n], len(np.unique(c, axis=0)), "colours, on the water keys", near, "alpha", sorted(set(a[..., 3].ravel())))
    f = os.path.join(to, "wall.json")
    if only and os.path.exists(f):
        notes = {**json.load(open(f)), **notes}
    with open(f, "w", newline="\n") as g:
        json.dump(notes, g, indent=1); g.write("\n")


if __name__ == "__main__":
    main()
