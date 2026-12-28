"""Draws the house yards: other lives for the fenced garden plot (garden_1 to garden_4), on the same plot and in the same timber.

  python tools/dev/make_yards.py [--out <folder>]      writes <garden>_<n>/intact.png and its manifest entry

Yards: 2 vegetable beds, 3 hens with their coop (4 frames), 4 washing day, 5 firewood. Light from the upper left.
"""
import argparse, json
from pathlib import Path

import numpy as np
from PIL import Image

PLOTS = {"garden_1": (1.0, 0.45), "garden_2": (0.95, 0.45), "garden_3": (0.45, 1.0), "garden_4": (0.45, 0.95)}
UP = 13          # room over the plot for a coop's roof and a washing line
C = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) for k, v in dict(
    post="b0824e", rail="a07140", low="875a2f", dark="563e25", line="2d1e16", cap="d69e5f",
    soil="6a4a2f", soil2="7a5737", furrow="4f3622", earth="8f7048", earth2="9d7d52", earth3="7d613e", straw="c9a95c", grass="5e852c", grass2="4a7029",
    leaf0="1b4122", leaf1="28511f", leaf2="3f6a23", leaf3="5e852c", leaf4="7baa3e", leaf5="a5c765", carrot="d07a35", red="a83a2c",
    log="754923", logd="5f371a", cut="daba88", cut2="c4a06c", linen="e4dac2", linen2="c9bda3", blue="6f8fb4", blue2="54729a", rose="bf7467", rose2="9d5850",
    wall="a98a5c", wall2="86693f", thatch="c2a052", thatch2="9c7d3c", thatch3="dcbf72", hole="241812", steel="9aa3ad").items()}
HEN = {  # W body, w shade, t tail, r comb, y beak and legs
    0: [".t...r.", "ttW.WWy", ".WWWWW.", ".wWWw..", "..y.y.."],
    1: [".t.....", "ttWW.r.", ".WWWWWy", ".wWWw..", "..y.y.."],
    2: [".t.....", "ttWW...", ".WWWWr.", ".wWWwWy", "..y.y.."]}
COATS = [dict(W=(238, 230, 210), w=(196, 184, 160), t=(214, 204, 182)), dict(W=(168, 96, 48), w=(124, 66, 34), t=(60, 44, 40)),
         dict(W=(92, 74, 66), w=(66, 52, 48), t=(44, 38, 40))]


def rnd(*k):
    h = 2166136261
    for v in k:
        h = ((h ^ (int(v) & 0xffff)) * 16777619) & 0xffffffff
    return ((h ^ (h >> 13)) & 0xffff) / 65535.0


class Yard:
    """A picture of one plot: `p(x, y, z)` is the pixel over ground point (x, y) in the plot's own units, z px up."""

    def __init__(self, fp, seed):
        self.fp, self.seed = fp, seed
        w, h = int(round((fp[0] + fp[1]) * 32)) + 2, int(round((fp[0] + fp[1]) * 16)) + 9 + UP
        self.at = (int(round(fp[1] * 32)), 7 + UP)
        self.a = np.zeros((h, w, 4), np.uint8)
        self.long = fp[0] > fp[1]

    def p(self, x, y, z=0.0):
        return int(round(self.at[0] + (x - y) * 32)), int(round(self.at[1] + (x + y) * 16 - z))

    def uv(self, u, v, z=0.0):
        """u along the plot's length, v across it from the back, both 0..1."""
        return self.p(u * self.fp[0], v * self.fp[1], z) if self.long else self.p(v * self.fp[0], u * self.fp[1], z)

    def put(self, x, y, c):
        if 0 <= x < self.a.shape[1] and 0 <= y < self.a.shape[0]:
            self.a[y, x] = (*(C[c] if isinstance(c, str) else c), 255)

    def draw(self, q, rows, key):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch in key:
                    self.put(q[0] + i, q[1] + j, key[ch])

    def ground(self, pick):
        for y in range(self.a.shape[0]):
            for x in range(self.a.shape[1]):
                sx, sy = (x + 0.5 - self.at[0]) / 32.0, (y + 0.5 - self.at[1]) / 16.0
                gx, gy = (sx + sy) / 2.0, (sy - sx) / 2.0
                if 0 <= gx <= self.fp[0] and 0 <= gy <= self.fp[1]:
                    u, v = (gx / self.fp[0], gy / self.fp[1]) if self.long else (gy / self.fp[1], gx / self.fp[0])
                    self.put(x, y, pick(u, v, x, y))

    def rail(self, a, b, front):
        n = max(abs(b[0] - a[0]), 1)
        for i in range(n + 1):
            x = a[0] + (i if b[0] > a[0] else -i)
            y = int(round(a[1] + (b[1] - a[1]) * i / n))
            for z, c in ((5, "post" if front else "low"), (4, "low" if front else "dark"), (2, "rail" if front else "low"), (1, "dark")):
                self.put(x, y - z, c)

    def post(self, q, front=True):
        for z in range(0, 8):
            self.put(q[0], q[1] - z, "line" if z == 0 else ("post" if front else "rail") if z < 7 else "cap")
            self.put(q[0] + 1, q[1] - z, "line" if z == 0 else "low" if z < 7 else "post")

    def fence(self, front):
        c = [self.p(0, 0), self.p(self.fp[0], 0), self.p(self.fp[0], self.fp[1]), self.p(0, self.fp[1])]
        c = [(q[0] - (1 if q[0] > self.at[0] else 0), q[1]) for q in c]
        runs = ((3, 2), (1, 2)) if front else ((0, 1), (0, 3))
        for i, j in runs:
            self.rail(c[i], c[j], front)
            m = ((c[i][0] + c[j][0]) // 2, (c[i][1] + c[j][1]) // 2)
            if abs(c[i][0] - c[j][0]) > 20:
                self.post(m, front)
        for i in ((1, 3, 2) if front else (0,)):
            self.post(c[i], front)


def trodden(y):
    def pick(u, v, px, py):
        r = rnd(px // 2, py, y.seed)
        return "earth3" if r < 0.14 else "earth2" if r > 0.80 else "earth"
    return pick


def beds(y, frame):
    """Two furrowed beds along the plot, cabbages in one and leeks or carrots in the other; the end of a row lately dug."""
    y.ground(lambda u, v, px, py: "furrow" if (v * 4.0) % 1.0 < 0.26 else "soil2" if (v * 4.0) % 1.0 < 0.55 else "soil")
    for row in range(2):
        kind = 0 if row == y.seed % 2 else 1 + (y.seed // 2) % 2
        n = 6 if kind == 0 else 9
        for i in range(n):
            if i == n - 1 and row == 1:
                continue
            x, py = y.uv((i + 0.75) / (n + 0.4), 0.34 if row == 0 else 0.76)
            if kind == 0:
                y.draw((x - 2, py - 4), [".144.", "14554", "13443", "12321", ".111."], {"1": "leaf0", "2": "leaf1", "3": "leaf2", "4": "leaf4", "5": "leaf5"})
            elif kind == 1:
                y.draw((x - 1, py - 6), ["4.2", "431", "231", ".3.", ".5.", ".6."], {"1": "leaf0", "2": "leaf1", "3": "leaf2", "4": "leaf4", "5": "leaf5", "6": "linen"})
            else:
                y.draw((x - 1, py - 4), ["4.4", "243", "132", ".c.", ".c."], {"1": "leaf0", "2": "leaf1", "3": "leaf2", "4": "leaf4", "c": "carrot"})


def hens(y, frame):
    """Bare scratched earth, straw, a thatched coop at the far end and three hens."""
    y.ground(trodden(y))
    for i in range(9):
        x, py = y.uv(0.3 + 0.62 * rnd(i, 3, y.seed), 0.2 + 0.7 * rnd(i, 4, y.seed))
        y.put(x, py, "straw")
        y.put(x + 1, py, "straw")
    u0 = 0.17
    x, py = y.uv(u0, 0.42)
    y.draw((x - 6, py - 9), [
        "...####.....", ".##3344##...", "#334444445#.", "#3444444455#", "#4444444555#", ".#2222222#..", ".#wwwwwvv#..", ".#whhwwvv#..", ".#whhwwvv#..",
        ".#whhwvvv#..", "..#######..."],
        {"#": "line", "3": "thatch3", "4": "thatch", "5": "thatch2", "2": "logd", "w": "wall", "v": "wall2", "h": "hole"})
    for i, (u, v) in enumerate(((0.45, 0.30), (0.64, 0.72), (0.84, 0.36))):
        pose = [[0, 0, 1, 2], [2, 1, 2, 1], [0, 1, 0, 0]][i][frame]
        x, py = y.uv(u, v)
        coat = COATS[(i + y.seed) % 3]
        rows = HEN[pose] if (i + y.seed) % 2 else [r[::-1] for r in HEN[pose]]
        y.put(x - 1, py + 1, "earth3"), y.put(x, py + 1, "earth3"), y.put(x + 1, py + 1, "earth3")
        y.draw((x - 3, py - 4), rows, dict(coat, r=C["red"], y=C["thatch"]))


def wash(y, frame):
    """Two posts, a line and the week's linen over short grass, the basket beside it."""
    y.ground(lambda u, v, px, py: "grass2" if rnd(px // 2, py, y.seed) < 0.3 else "grass" if rnd(px, py, 9) < 0.9 else "leaf4")
    a, b = y.uv(0.12, 0.45), y.uv(0.90, 0.45)
    top = 14
    n = abs(b[0] - a[0])
    sx = 1 if b[0] > a[0] else -1
    cloth = [("linen", "linen2", 8, 7), ("blue", "blue2", 5, 8), ("linen", "linen2", 4, 5), ("rose", "rose2", 5, 7)]
    if y.seed % 2:
        cloth = [("rose", "rose2", 5, 7), ("linen", "linen2", 6, 9), ("blue", "blue2", 5, 6), ("linen", "linen2", 5, 7)]
    ends = [a, b]
    def line_y(i):
        return int(round(a[1] + (b[1] - a[1]) * i / n - top + 2.0 * np.sin(np.pi * i / n)))
    for i in range(n + 1):
        y.put(a[0] + sx * i, line_y(i), "line")
    i = 2
    for light, shade, w, h in cloth:
        for k in range(w):
            if i + k >= n - 1:
                break
            for z in range(h - (1 if k in (0, w - 1) else 0)):
                y.put(a[0] + sx * (i + k), line_y(i + k) + 1 + z, shade if k % 3 == 2 or z == h - 2 else light)
        i += w + 1
    for q in ends:
        for z in range(top + 1):
            y.put(q[0], q[1] - z, "post"), y.put(q[0] + 1, q[1] - z, "low")
    x, py = y.uv(0.52, 0.86)
    y.draw((x - 3, py - 4), [".lwll.", "cllwlc", "bcbcbc", ".bbbb."], {"l": "linen", "w": "linen2", "c": "straw", "b": "thatch2"})


def wood(y, frame):
    """A stack of split logs along the back, the block with its axe, chips on the trodden ground."""
    y.ground(trodden(y))
    for i in range(16):
        x, py = y.uv(0.35 + 0.55 * rnd(i, 6, y.seed), 0.45 + 0.5 * rnd(i, 7, y.seed))
        y.put(x, py, "cut2" if i % 2 else "cut")
    for z in range(3):
        for i in range(8 - z):
            u = 0.10 + (i + 0.5 * z) * 0.082
            x, py = y.uv(u, 0.24, z * 3)
            y.draw((x - 1, py - 3), ["ggo", "ccg", "cdg"], {"c": "cut", "d": "cut2", "g": "log", "o": "logd"})
            y.put(x - 2, py - 1, "line")
            y.put(x - 1, py, "logd"), y.put(x, py, "line")
    x, py = y.uv(0.80, 0.55)
    y.draw((x - 3, py - 8), ["......p", ".....p.", "...ss..", "..sspc.", ".cccccc", ".lccccd", ".lllddd", "..lldd."],
           {"p": "post", "s": "steel", "c": "cut", "l": "log", "d": "logd"})


KINDS = {2: (beds, 1), 3: (hens, 4), 4: (wash, 1), 5: (wood, 1)}


def build(out):
    made = {}
    for g, fp in PLOTS.items():
        for n, (kind, frames) in KINDS.items():
            strip = []
            for f in range(frames):
                y = Yard(fp, int(g[-1]))
                kind(y, f)
                back = Yard(fp, 0)
                back.fence(False)
                a = back.a.copy()  # the far fence stands behind the yard, but over its ground
                base = Yard(fp, int(g[-1]))
                m = y.a[..., 3] > 0
                ground = Yard(fp, int(g[-1]))
                kind_ground(ground, kind)
                over = m & ((ground.a[..., 3] == 0) | (y.a != ground.a).any(-1))
                pic = ground.a.copy()
                pic[a[..., 3] > 0] = a[a[..., 3] > 0]
                pic[over] = y.a[over]
                front = Yard(fp, 0)
                front.fence(True)
                pic[front.a[..., 3] > 0] = front.a[front.a[..., 3] > 0]
                strip.append(pic)
            name = f"{g}_{n}"
            (out / name).mkdir(parents=True, exist_ok=True)
            Image.fromarray(np.hstack(strip)).save(out / name / "intact.png")
            h, w = strip[0].shape[:2]
            made[name] = {"size": [w, h], "anchor": [y.at[0], y.at[1]], "footprint": list(fp)}
            if frames > 1:
                made[name].update(frames=frames, fps=1.6)
    return made


def kind_ground(y, kind):
    """Only the ground of a yard, so that the far fence can go between it and what stands on it."""
    first = []
    real = Yard.ground
    def once(self, pick):
        real(self, pick)
        first.append(self.a.copy())
    Yard.ground = once
    try:
        kind(y, 0)
    finally:
        Yard.ground = real
    y.a = first[0]


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", help="write the pictures here and leave the manifest alone")
    args = ap.parse_args()
    home = Path(__file__).resolve().parents[2] / "assets/pixellab/decor"
    entries = build(Path(args.out) if args.out else home)
    if not args.out:
        file = home / "manifest.json"
        lines = [k for k in file.read_text(encoding="utf-8").split("\n") if not any(k.startswith(f'\t"{n}":') for n in entries)]
        for name in PLOTS:  # one line a set, each yard after its garden
            at = next(i for i, k in enumerate(lines) if k.startswith(f'\t"{name}":'))
            lines[at + 1:at + 1] = [f'\t"{n}": {json.dumps(e)},' for n, e in entries.items() if n.rsplit("_", 1)[0] == name]
        file.write_text("\n".join(lines), encoding="utf-8", newline="\n")
        json.loads(file.read_text(encoding="utf-8"))
    print(len(entries), "yards")
