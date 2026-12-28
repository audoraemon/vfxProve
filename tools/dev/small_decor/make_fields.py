"""Repaint the farm fields (assets/pixellab/buildings/field_*): inside the painted fence, soil in uneven furrows, crops of many sizes with
gaps and weeds, and wheat that stands and lies unevenly and moves in the wind.

    python tools/dev/small_decor/make_fields.py [--out sheet.png]

The fence and the plot's outline come from the pictures before the change (BEFORE), so a second run paints the same fields again.
"""
import io
import math
import random
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
SETS = ROOT / "assets" / "pixellab" / "buildings"
BEFORE = "0e58b74e2"
SIZE, ANCHOR, PLOT = (277, 158), (163, 147), (5.0, 3.45)
FENCE = {"a07140", "b0824e", "875a2f", "614830", "735538", "d69e5f", "c59157", "6b4f34"}
VERGE = {"5e8036", "7a9d43", "6c8f3c", "3d4725", "434e28", "49542b"}
SOIL = ["34251a", "463323", "58412b", "6b5135", "7f6442", "93774f"]
ASH = ["1f1a17", "2b2420", "382f29", "463b33"]
WEED = ["3c4a24", "55682f", "74863d"]
STRAW = ["4d3a1d", "735727", "987536", "b8954a", "cfb064", "e2cb8a"]
# Each crop: its leaves from shade to light.
CABBAGE = ["24382a", "36543c", "517450", "759468", "a3b98a"]
KALE = ["1d2e1f", "2b4429", "3f5f35", "587b42", "769654"]
LETTUCE = ["33491f", "4d6a2a", "6d8b38", "91aa4c", "b5c76c"]
CARROT = ["2c4420", "42622b", "5e8038", "7f9d4a", "9fb663"]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hexed(p):
    return "%02x%02x%02x" % p[:3]


def before(path):
    data = subprocess.run(["git", "show", "%s:%s" % (BEFORE, path)], cwd=ROOT, capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(data)).convert("RGBA")


def to_px(gx, gy):
    dx, dy = gx - PLOT[0], gy - PLOT[1]
    return ANCHOR[0] + (dx - dy) * 32.0, ANCHOR[1] + (dx + dy) * 16.0


def to_ground(x, y):
    a, b = (x + 0.5 - ANCHOR[0]) / 32.0, (y + 0.5 - ANCHOR[1]) / 16.0
    return PLOT[0] + (a + b) * 0.5, PLOT[1] + (b - a) * 0.5


class Noise:
    def __init__(self, seed):
        rng = random.Random(seed)
        self.v = [[rng.random() for _ in range(64)] for _ in range(64)]

    def at(self, x, y):
        i, j = math.floor(x), math.floor(y)
        f, g = x - i, y - j
        f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
        a = self.v[j % 64][i % 64] * (1 - f) + self.v[j % 64][(i + 1) % 64] * f
        b = self.v[(j + 1) % 64][i % 64] * (1 - f) + self.v[(j + 1) % 64][(i + 1) % 64] * f
        return a * (1 - g) + b * g


# What a damaged field has lost: a scorched patch and two trampled ones (ground units: middle, radii).
SCORCH = [((3.35, 1.00), (0.62, 0.48))]
TRAMPLED = [((1.35, 0.95), (0.62, 0.36)), ((3.55, 2.45), (0.60, 0.34))]


def inside(g, spots, n):
    for (cx, cy), (rx, ry) in spots:
        d = math.hypot((g[0] - cx) / rx, (g[1] - cy) / ry)
        if d < 0.86 + 0.32 * n.at(g[0] * 5.0, g[1] * 5.0):
            return True
    return False


class Field:
    def __init__(self, name, damaged):
        self.seed = {"field_0": 3, "field_0_2": 5, "field_1": 7, "field_1_2": 9}[name]
        self.along_x = not name.endswith("_2")
        self.damaged = damaged
        self.n = Noise(self.seed)
        self.old = before("assets/pixellab/buildings/%s/intact.png" % name)
        self.broken = before("assets/pixellab/buildings/%s/damaged.png" % name) if damaged else self.old
        self.im = Image.new("RGBA", SIZE, (0, 0, 0, 0))
        self.px = self.im.load()

    def put(self, x, y, c):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < SIZE[0] and 0 <= y < SIZE[1]:
            self.px[x, y] = rgb(c) + (255,)

    def lost(self, g):
        return self.damaged and inside(g, SCORCH + TRAMPLED, self.n)

    def ground(self, rows, first=0.0):
        rng = random.Random(self.seed + 1)
        op = self.old.load()
        for y in range(SIZE[1]):
            for x in range(SIZE[0]):
                if op[x, y][3] == 0:
                    continue
                g = to_ground(x, y)
                edge = min(g[0], g[1], PLOT[0] - g[0], PLOT[1] - g[1])
                h = hexed(op[x, y])
                if h in FENCE and edge < -0.02:
                    continue
                across, along = (g[1], g[0]) if self.along_x else (g[0], g[1])
                if edge < 0.10 + 0.16 * self.n.at(g[0] * 4.0, g[1] * 4.0 + 20.0):
                    # The verge: the meadow's grass creeps in under the fence.
                    t = self.n.at(x / 3.0, y / 2.0) * 1.6 + rng.random() * 0.9
                    self.put(x, y, WEED[max(0, min(2, int(t)))])
                    continue
                if self.damaged and inside(g, SCORCH, self.n):
                    self.put(x, y, ASH[max(0, min(3, int(self.n.at(x / 3.0, y / 2.0) * 3.0 + rng.random())))])
                    continue
                wander = (self.n.at(along * 1.7, across * 0.8) - 0.5) * 0.12
                f = math.cos((across - first + wander) * rows * math.tau)
                t = 2.35 + 1.25 * f + (self.n.at(x / 7.0, y / 4.0) - 0.5) * 1.8 + (rng.random() - 0.5) * 0.9
                if self.damaged and inside(g, TRAMPLED, self.n):
                    t = 2.3 + (rng.random() - 0.5) * 1.5
                self.put(x, y, SOIL[max(0, min(5, round(t)))])

    def fence(self, front):
        """The painted fence, weathered: greyer, each stretch of its own tone. The front one stands over the crop."""
        op, nw = self.old.load(), self.broken.load()
        for y in range(SIZE[1]):
            for x in range(SIZE[0]):
                h = hexed(op[x, y])
                if op[x, y][3] == 0 or h not in FENCE:
                    continue
                if self.damaged and hexed(nw[x, y]) not in FENCE:
                    continue
                gx, gy = to_ground(x, y + 4)
                near = min(PLOT[0] - gx, PLOT[1] - gy) < min(gx, gy)
                if near != front:
                    continue
                r, g, b = rgb(h)
                k = 0.84 + 0.22 * self.n.at(x / 15.0, 7.0)
                grey = (r + g + b) / 3.0
                self.px[x, y] = tuple(max(0, min(255, round((c * 0.62 + grey * 1.04 * 0.38) * k))) for c in (r, g, b)) + (255,)

    def weed(self, x, y, rng):
        for dx, dy, t in ((0, 0, 0), (0, -1, 1), (-1, -1, 1), (1, -2, 2), (0, -2, 2))[: rng.choice((3, 4, 5))]:
            self.put(x + dx, y + dy, WEED[t])

    def head(self, x, y, r, leaves, rng):
        """A cabbage or a lettuce: ruffled outer leaves in the shade, a pale heart, a shadow on the soil."""
        for dx in range(-math.ceil(r), math.ceil(r) + 2):
            self.put(x + dx + 1, y + r * 0.62 + 1, SOIL[0])
        for dy in range(-math.ceil(r), math.ceil(r) + 1):
            for dx in range(-math.ceil(r) - 1, math.ceil(r) + 2):
                a = math.atan2(dy, dx)
                d = math.hypot(dx, dy * 1.28) / (r * (1.0 + 0.16 * math.sin(a * 5.0 + x)))
                if d > 1.0:
                    continue
                t = 2.3 - 0.9 * dx / r - 1.1 * dy / r + (1.0 if d < 0.42 else 0.0) - (0.9 if 0.46 < d < 0.62 else 0.0) + (rng.random() - 0.5) * 0.9
                self.put(x + dx, y + dy, leaves[max(0, min(4, round(t)))])

    def tuft(self, x, y, tall, leaves, rng):
        """Carrot tops or leeks: a fan of thin leaves."""
        self.put(x + 1, y + 1, SOIL[0])
        for i in range(rng.choice((4, 5, 6))):
            lean = (rng.random() - 0.5) * 1.6
            h = tall * (0.7 + 0.5 * rng.random())
            for j in range(round(h)):
                self.put(x + lean * j * 0.6, y - j, leaves[max(0, min(4, 1 + round(3.0 * j / max(1.0, h) - (0.8 if lean > 0.2 else 0.0))))])

    def vegetables(self):
        rng = random.Random(self.seed + 2)
        rows = 6 if self.along_x else 9
        wide = PLOT[1] if self.along_x else PLOT[0]
        far = PLOT[0] if self.along_x else PLOT[1]
        first = 0.48
        per = (rows - 1) / (wide - 2.0 * first)
        self.ground(per, first)
        self.fence(False)
        kinds = [CABBAGE, CARROT, CABBAGE, LETTUCE, KALE, CABBAGE, CARROT, KALE, LETTUCE]
        plants = []
        for i in range(rows):
            crop = kinds[(i + self.seed) % len(kinds)]
            across = first + i / per
            along = 0.42
            while along < far - 0.36:
                g = (along, across) if self.along_x else (across, along)
                grow = 0.55 + 0.75 * self.n.at(g[0] * 1.3 + 11.0, g[1] * 1.3) + (rng.random() - 0.5) * 0.30
                along += (0.17 if crop is CARROT else 0.235) * (0.85 + 0.35 * rng.random())
                j = (g[0] + (rng.random() - 0.5) * 0.07, g[1] + (rng.random() - 0.5) * 0.07)
                if min(j[0], j[1], PLOT[0] - j[0], PLOT[1] - j[1]) < 0.34:
                    continue
                plants.append((j, crop, grow, rng.random()))
        for _ in range(60):
            g = (0.3 + rng.random() * (PLOT[0] - 0.6), 0.3 + rng.random() * (PLOT[1] - 0.6))
            plants.append((g, None, 0.0, 1.0))
        for g, crop, grow, luck in sorted(plants, key=lambda p: p[0][0] + p[0][1]):
            x, y = to_px(*g)
            if self.lost(g):
                if crop is not None and luck < 0.35 and not inside(g, SCORCH, self.n):
                    for d in range(-2, 3):
                        self.put(x + d, y + (d % 2), crop[1 + (d % 2)])
                continue
            if crop is None or luck < 0.07:
                self.weed(round(x), round(y), rng)
            elif crop is CARROT:
                self.tuft(round(x), round(y), 3.4 + 3.8 * grow, crop, rng)
            else:
                self.head(round(x), round(y) - 1, 2.0 + 2.5 * grow, crop, rng)
        self.fence(True)
        return self.im

    def wheat(self, frame=0):
        rng = random.Random(self.seed + 3)
        self.ground(3.1)
        self.fence(False)
        stalks = []
        step = 0.052
        gy = 0.30
        while gy < PLOT[1] - 0.26:
            gx = 0.30
            while gx < PLOT[0] - 0.26:
                g = (gx + (rng.random() - 0.5) * 0.05, gy + (rng.random() - 0.5) * 0.05)
                stalks.append((g, rng.random(), rng.random(), rng.random()))
                gx += step
            gy += step
        # The way in: two narrow wheel tracks where nothing grows.
        for g, luck, tone, tall in sorted(stalks, key=lambda p: p[0][0] + p[0][1]):
            across = g[1] if self.along_x else g[0]
            track = abs(across - (1.24 if self.along_x else 1.9) - 0.04 * math.sin((g[0] + g[1]) * 2.0))
            if track < 0.045 or 0.17 < track < 0.235 or luck < 0.05:
                continue
            x, y = to_px(*g)
            swell = self.n.at(g[0] * 1.1 + 5.0, g[1] * 1.1)
            h = 3.4 + 4.6 * swell + 1.6 * tall
            lodged = self.n.at(g[0] * 0.9 + 30.0, g[1] * 1.2 + 9.0) > 0.80
            if self.lost(g):
                if inside(g, SCORCH, self.n) or luck < 0.6:
                    if luck > 0.93:
                        self.put(x, y - 1, ASH[3])
                    continue
                lodged = True
            wind = math.sin(math.tau * (frame / 4.0 - g[0] * 0.42 - g[1] * 0.20 + 0.10 * swell))
            sway = 1 if wind > 0.25 else 0
            light = 2.7 + 1.5 * (swell - 0.5) + (tone - 0.5) * 1.5 + (0.55 if sway else 0.0)
            if lodged:
                for j in range(6):
                    self.put(x + j, y - 2 + j * 0.3, STRAW[max(0, min(5, round(light - 0.4 + (j % 3) * 0.5)))])
                continue
            top = round(h)
            for j in range(top):
                c = STRAW[0 if j < top * 0.34 else (1 if j < top * 0.62 else 2)]
                self.put(x + (sway if j > top * 0.6 else 0), y - j, c)
            self.put(x + sway, y - top, STRAW[max(1, min(5, round(light)))])
            self.put(x + sway, y - top - 1, STRAW[max(2, min(5, round(light + 0.9)))])
            if tone > 0.991:
                self.put(x + sway, y - top - 1, "b8402f")
                self.put(x + sway + 1, y - top - 1, "8c2c22")
            elif tone < 0.006:
                self.put(x + sway, y - top - 1, "5c74a8")
        self.fence(True)
        return self.im


def pictures(name):
    if name.startswith("field_0"):
        frames = [Field(name, False).wheat(i) for i in range(4)]
        idle = Image.new("RGBA", (SIZE[0] * 4, SIZE[1]), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            idle.paste(f, (i * SIZE[0], 0))
        return {"intact": frames[0], "damaged": Field(name, True).wheat(), "idle": idle}
    return {"intact": Field(name, False).vegetables(), "damaged": Field(name, True).vegetables()}


def main():
    names = ["field_0", "field_0_2", "field_1", "field_1_2"]
    made = {n: pictures(n) for n in names}
    if "--out" in sys.argv:
        sheet = Image.new("RGB", (277 * 6 + 10, 158 * 6 + 10), (122, 140, 66))
        for i, n in enumerate(("field_0", "field_1")):
            for j, s in enumerate(("intact", "damaged")):
                k = made[n][s].resize((831, 474), 0)
                sheet.paste(k, (j * 836, i * 479), k)
        sheet.save(sys.argv[sys.argv.index("--out") + 1])
        return
    for n, pics in made.items():
        for s, im in pics.items():
            im.save(SETS / n / (s + ".png"))
    print("painted %d fields" % len(made))


if __name__ == "__main__":
    main()
