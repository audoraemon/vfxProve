"""Bakes the church windows Dominion's light falls through (src/fx/dominion/window_light.gd): assets/fx/windows.png.

Not a picture but a measure, so the light keeps whole art pixels at any size. For each place of a window:
  red    how far inside its pane it lies (0.5 = on the lead, RANGE of the window's half width each way),
  green  which of the palette's six glasses the pane is of (index * 40),
  blue   the pane's own number, 0 to 1: when it lights up and how thick its glass is.
Eight windows, COLS in a row, CELL px each. Run: python tools/dev/fx_sheets/windows.py [--look out.png]"""
import math, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
CELL, COLS, RANGE = 384, 4, 0.10
STRAW, HONEY, AMBER, ROSE, CLEAR, BLUE = range(6)
LOOK = np.array([[1.0, .88, .60], [1.0, .76, .38], [1.0, .58, .22], [.95, .42, .30], [1.0, .96, .84], [.50, .66, .95]])


def grid(aspect=1.0):
    v = (np.arange(CELL) + 0.5) / CELL * 2 - 1
    x, y = np.meshgrid(v * aspect, v)
    return x, y


class Window:
    """Panes laid one beside the other; the deepest one at a place owns it."""
    def __init__(self, seed, aspect=1.0):
        self.x, self.y = grid(aspect)
        self.r, self.a = np.hypot(self.x, self.y), np.arctan2(self.y, self.x)
        self.d = np.full(self.x.shape, -9.0)
        self.glass = np.zeros(self.x.shape, np.uint8)
        self.no = np.zeros(self.x.shape)
        self.rng = np.random.default_rng(seed)

    def pane(self, d, glass, when=None):
        """`d`: how far inside; `glass`: an index, or a list to choose from; `when`: 0 to 1, how late it lights."""
        g = glass if isinstance(glass, int) else int(self.rng.choice(glass))
        w = float(np.clip((self.rng.random() if when is None else when + self.rng.uniform(-0.10, 0.10)), 0.02, 0.98))
        m = d > self.d
        self.d = np.where(m, d, self.d); self.glass[m] = g; self.no[m] = w

    def circle(self, cx, cy, r):
        return r - np.hypot(self.x - cx, self.y - cy)

    def foil(self, cx, cy, r, n, turn=0.0):
        """`n` round lobes round a middle: a trefoil, a quatrefoil."""
        d = self.circle(cx, cy, r * 0.62)
        for k in range(n):
            a = turn + math.tau * k / n
            d = np.maximum(d, self.circle(cx + math.cos(a) * r * 0.50, cy + math.sin(a) * r * 0.50, r * 0.50))
        return d

    def petal(self, a, r0, r1, half, lead):
        """One light of a rose between two spokes, from r0 to a round head at r1; `half` its half angle."""
        da = np.angle(np.exp(1j * (self.a - a)))
        side = self.r * np.sin(half - np.abs(da)) - lead
        side = np.where(np.abs(da) > math.pi / 2, -9.0, side)
        head = r1 * math.sin(half) / (1 + math.sin(half)) - lead
        c = r1 - head
        body = np.minimum(np.minimum(side, c - self.r), self.r - r0)
        return np.maximum(body, np.minimum(self.circle(math.cos(a) * c, math.sin(a) * c, head), self.r - r0))

    def sector(self, a, r0, r1, half, lead):
        da = np.angle(np.exp(1j * (self.a - a)))
        side = np.where(np.abs(da) > math.pi / 2, -9.0, self.r * np.sin(half - np.abs(da)) - lead)
        return np.minimum(np.minimum(side, r1 - self.r), self.r - r0)

    def box(self, x0, y0, x1, y1):
        return np.minimum(np.minimum(self.x - x0, x1 - self.x), np.minimum(self.y - y0, y1 - self.y))

    def lancet(self, cx, y0, y1, half):
        """A tall light with a pointed arch; its point at y0, its foot at y1."""
        spring = y0 + half * 1.75
        arch = np.minimum(self.circle(cx + half, spring, half * 2.0), self.circle(cx - half, spring, half * 2.0))
        return np.where(self.y < spring, arch, np.minimum(half - np.abs(self.x - cx), y1 - self.y))

    def rim(self, n, r0, r1, glass, when=0.9):
        for k in range(n):
            self.pane(self.sector(math.tau * (k + 0.5) / n, r0, r1, math.pi / n, 0.006), glass, when)


def rose(w):
    """The great rose of the Voice: an eye, twelve petals, twenty-four longer ones, a ring of quatrefoils."""
    w.pane(w.circle(0, 0, 0.105), CLEAR, 0.0)
    for k in range(12):
        a = math.tau * k / 12
        w.pane(w.petal(a, 0.135, 0.37, math.pi / 12, 0.011), [STRAW, HONEY, CLEAR], 0.18)
        w.pane(w.circle(math.cos(a + math.pi / 12) * 0.385, math.sin(a + math.pi / 12) * 0.385, 0.030), [ROSE, BLUE], 0.30)
    for k in range(24):
        a = math.tau * (k + 0.5) / 24
        w.pane(w.petal(a, 0.425, 0.725, math.pi / 24, 0.010), [STRAW, STRAW, HONEY, CLEAR, AMBER] if k % 6 else [ROSE, BLUE], 0.48)
        b = math.tau * k / 24
        w.pane(w.foil(math.cos(b) * 0.840, math.sin(b) * 0.840, 0.098, 4, b), [HONEY, AMBER, STRAW] if k % 3 else [ROSE, BLUE], 0.72)
        w.pane(w.circle(math.cos(a) * 0.765, math.sin(a) * 0.765, 0.022), STRAW, 0.62)
        w.pane(w.circle(math.cos(a) * 0.905, math.sin(a) * 0.905, 0.024), STRAW, 0.80)
    w.rim(48, 0.952, 0.998, [STRAW, HONEY, CLEAR])


def wheel(w):
    """The wheel of the Schism: eight broad lights, each with its own small tracery."""
    w.pane(w.foil(0, 0, 0.17, 8), CLEAR, 0.0)
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        for s in (-1, 1):
            w.pane(w.petal(a + s * math.pi / 16, 0.21, 0.56, math.pi / 16, 0.011), [STRAW, HONEY], 0.30)
            w.pane(w.sector(a + s * math.pi / 16, 0.60, 0.735, math.pi / 16, 0.011), [STRAW, HONEY, AMBER, CLEAR], 0.55)
        b = math.tau * k / 8
        w.pane(w.circle(math.cos(b) * 0.595, math.sin(b) * 0.595, 0.034), [ROSE, BLUE], 0.40)
    for k in range(16):
        a = math.tau * (k + 0.5) / 16
        w.pane(w.circle(math.cos(a) * 0.840, math.sin(a) * 0.840, 0.088), [HONEY, STRAW, AMBER] if k % 4 else [ROSE, BLUE], 0.74)
        b = math.tau * k / 16
        w.pane(w.circle(math.cos(b) * 0.905, math.sin(b) * 0.905, 0.030), STRAW, 0.82)
        w.pane(w.circle(math.cos(b) * 0.775, math.sin(b) * 0.775, 0.022), STRAW, 0.66)
    w.rim(40, 0.950, 0.998, [STRAW, HONEY, CLEAR])


def medallion(w):
    """The Saint's: one clear round light, eight quatrefoils about it."""
    w.pane(w.circle(0, 0, 0.30), CLEAR, 0.95)
    for k in range(16):
        w.pane(w.sector(math.tau * (k + 0.5) / 16, 0.325, 0.395, math.pi / 16, 0.009), [HONEY, AMBER], 0.80)
    for k in range(8):
        a, b = math.tau * k / 8, math.tau * (k + 0.5) / 8
        w.pane(w.foil(math.cos(a) * 0.635, math.sin(a) * 0.635, 0.215, 4, a), [STRAW, HONEY] if k % 2 else [HONEY, AMBER], 0.45)
        w.pane(w.circle(math.cos(b) * 0.490, math.sin(b) * 0.490, 0.055), [ROSE, BLUE], 0.55)
        w.pane(w.foil(math.cos(b) * 0.815, math.sin(b) * 0.815, 0.115, 3, b), [STRAW, CLEAR], 0.25)
    w.rim(40, 0.950, 0.998, [STRAW, HONEY], 0.08)


def roundels(w):
    """The Clear Mind's: bull's-eye glass, round panes packed close, small quarries between them."""
    step = 0.232
    for j in range(-6, 7):
        for i in range(-6, 7):
            x, y = (i + 0.5 * (j % 2)) * step, j * step * math.sqrt(3) / 2
            if math.hypot(x, y) < 0.86:
                w.pane(w.circle(x, y, step * 0.5 - 0.009), [CLEAR, STRAW, STRAW, HONEY], math.hypot(x, y))
            for s in (-1, 1):  # the three-cornered pieces between three rounds
                tx, ty = x + step * 0.5, y + s * step * math.sqrt(3) / 6
                if math.hypot(tx, ty) < 0.90:
                    w.pane(w.circle(tx, ty, 0.017), [BLUE, ROSE, AMBER], math.hypot(tx, ty))
    w.d = np.minimum(w.d, 0.925 - w.r)
    w.rim(56, 0.945, 0.998, [CLEAR, STRAW])


def lattice(w, s, reach, glasses, when):
    """Square quarries along the ground's own axes: on the screen they lie as diamonds."""
    n = int(reach / s) + 1
    for j in range(-n, n + 1):
        for i in range(-n, n + 1):
            x, y = (i + 0.5) * s, (j + 0.5) * s
            if math.hypot(x, y) < reach + s * 0.7:
                w.pane(s * 0.5 - np.maximum(np.abs(w.x - x), np.abs(w.y - y)) - 0.008, glasses, when(x, y))


def cloister(w):
    """The round Sanctuary: a ring of standing lights as its wall, plain diamond quarries within."""
    lattice(w, 0.1310, 0.655, [STRAW, STRAW, HONEY, CLEAR, STRAW, HONEY, AMBER], lambda x, y: math.hypot(x, y) * 0.9)
    w.d = np.minimum(w.d, 0.655 - w.r)
    for k in range(32):
        a = math.tau * (k + 0.5) / 32
        w.pane(w.petal(a, 0.690, 0.905, math.pi / 32, 0.010), [HONEY, STRAW, AMBER, STRAW] if k % 8 else [ROSE, BLUE], 0.70)
        b = math.tau * k / 32
        w.pane(w.circle(math.cos(b) * 0.912, math.sin(b) * 0.912, 0.020), STRAW, 0.80)
    w.rim(64, 0.945, 0.998, [STRAW, CLEAR, HONEY])


def hall(w):
    """The square Sanctuary, 8 by 5: six tall lights under their tracery, small lights all along the rim. y is -1 to 1, x -1.6 to 1.6."""
    for k in range(6):
        cx = (k - 2.5) * 0.468
        w.pane(w.lancet(cx, -0.52, 0.80, 0.205), [STRAW, HONEY, STRAW, CLEAR], 0.25 + 0.05 * k)
    # Bars of lead across the tall lights.
    for y in (-0.02, 0.26, 0.54):
        w.d = np.minimum(w.d, np.abs(w.y - y) - 0.008)
    for k in range(5):
        w.pane(w.foil((k - 2) * 0.468, -0.655, 0.120, 4), [AMBER, HONEY] if k % 2 else [ROSE, BLUE], 0.60)
    for k in (-1, 1):
        w.pane(w.foil(k * 1.355, -0.670, 0.100, 3, math.pi / 2), STRAW, 0.60)
    w.d = np.minimum(w.d, np.minimum(1.44 - np.abs(w.x), 0.84 - np.abs(w.y)))
    n, m = 28, 18
    for k in range(n):
        x0, x1 = -1.598 + 3.196 * k / n + 0.007, -1.598 + 3.196 * (k + 1) / n - 0.007
        w.pane(w.box(x0, -0.998, x1, -0.888), [STRAW, HONEY, CLEAR], 0.85)
        w.pane(w.box(x0, 0.888, x1, 0.998), [STRAW, HONEY, CLEAR], 0.85)
    for k in range(m):
        y0, y1 = -0.875 + 1.75 * k / m + 0.007, -0.875 + 1.75 * (k + 1) / m - 0.007
        w.pane(w.box(-1.598, y0, -1.488, y1), [STRAW, HONEY, CLEAR], 0.85)
        w.pane(w.box(1.488, y0, 1.598, y1), [STRAW, HONEY, CLEAR], 0.85)


def small(w):
    """A small light for one person or one house: a clear middle in six petals. Coarse, for it is a few px wide."""
    w.pane(w.circle(0, 0, 0.34), CLEAR, 0.05)
    for k in range(6):
        w.pane(w.petal(math.tau * k / 6, 0.40, 0.985, math.pi / 6, 0.030), [STRAW, HONEY], 0.40)


def quarries(w):
    """Anathema's: plain diamond glass in a round window, parted by a broad cross of stone."""
    lattice(w, 0.1700, 0.850, [STRAW, STRAW, HONEY, CLEAR, AMBER, STRAW], lambda x, y: w.rng.random() * 0.8)
    w.d = np.minimum(w.d, 0.850 - w.r)
    w.d = np.minimum(w.d, np.minimum(np.abs(w.x - w.y), np.abs(w.x + w.y)) * 0.7071 - 0.024)
    w.rim(44, 0.880, 0.998, [STRAW, HONEY, CLEAR, AMBER], 0.85)


WINDOWS = [(rose, 1.0), (wheel, 1.0), (medallion, 1.0), (roundels, 1.0), (cloister, 1.0), (hall, 1.6), (small, 1.0), (quarries, 1.0)]


def one(n):
    make, aspect = WINDOWS[n]
    w = Window(100 + n, aspect)
    make(w)
    return np.clip(0.5 + w.d / (2 * RANGE), 0, 1), w.d, w.glass, w.no


def main():
    rows = -(-len(WINDOWS) // COLS)
    sheet = np.zeros((rows * CELL, COLS * CELL, 3), np.uint8)
    look = np.zeros((rows * CELL, COLS * CELL, 3), np.uint8)
    with ProcessPoolExecutor(4) as pool:
        made = list(pool.map(one, range(len(WINDOWS))))
    for n, (d, deep, glass, no) in enumerate(made):
        y, x = n // COLS * CELL, n % COLS * CELL
        sheet[y:y + CELL, x:x + CELL] = np.dstack([np.round(d * 255), glass * 40, np.round(no * 255)]).astype(np.uint8)
        lit = np.clip(deep / 0.012, 0, 1)[..., None] * LOOK[glass]
        look[y:y + CELL, x:x + CELL] = (lit * 255).astype(np.uint8)
    Image.fromarray(sheet).save(os.path.join(ROOT, "assets", "fx", "windows.png"), optimize=True)
    if "--look" in sys.argv:
        Image.fromarray(look).save(sys.argv[sys.argv.index("--look") + 1])
    print("windows", len(WINDOWS), sheet.shape)


if __name__ == "__main__":
    main()
