"""Bakes the signs and letters the Decree cuts into the paving (shaders/law_cut.gdshader): assets/fx/law.png.

Every cell holds one sign as a distance field: red is how far a point lies inside a stroke (0.5 at its edge, SPREAD px from black to white),
green is when the chisel gets there (0 first, 1 last). The shader makes the cut, its walls and its light from that, at any size.
Rows of CELL: ten signs (one per power, in the order of SIGNS), then the letters, SMALL px each.
Run: python tools/dev/fx_sheets/law.py [--look out.png]"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
CELL, SMALL, UP, SPREAD = 128, 32, 4, 12.0
SIGNS = ["bars", "breath", "bell", "hourglass", "fence", "cage", "fold", "crown", "quill", "rings"]
W = 9.0  # a stroke's breadth


def arc(cx, cy, r, a0, a1, n=40, ry=None):
    ry = r if ry is None else ry
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def signs():
    """Each sign as strokes on a square of 128: (points, breadth). They are cut in this order."""
    c = 64
    out = {}
    out["bars"] = [([(28, 30), (100, 30)], W + 1), ([(28, 98), (100, 98)], W + 1)] + [([(x, 30), (x, 98)], W) for x in (34, 54, 74, 94)] + [([(28, 64), (100, 64)], W - 2)]
    # Three breaths of wind, struck through.
    out["breath"] = [([(22, y), (70, y)] + arc(70, y - s * 11, 11, 90 * s, -150 * s, 20), W - 1) for y, s in ((48, 1), (80, -1))] + [([(22, 64), (98, 64)], W - 1), ([(98, 24), (30, 104)], W + 2)]
    # A bell hung askew, its clapper out of line.
    bell = [(64, 24), (48, 34), (42, 54), (40, 74), (28, 90), (100, 90), (88, 74), (86, 54), (80, 34), (64, 24)]
    a = math.radians(24)
    turn = lambda p: (c + (p[0] - c) * math.cos(a) - (p[1] - c) * math.sin(a), c + (p[0] - c) * math.sin(a) + (p[1] - c) * math.cos(a))
    out["bell"] = [([turn(p) for p in bell], W - 1), ([turn((64, 14)), turn((64, 24))], W), ([turn((74, 96)), turn((78, 106))], W + 3)]
    out["hourglass"] = [([(34, 26), (94, 26)], W + 2), ([(34, 102), (94, 102)], W + 2), ([(42, 26), (44, 44), (64, 64), (84, 44), (86, 26)], W - 1),
        ([(42, 102), (44, 84), (64, 64), (84, 84), (86, 102)], W - 1), ([(56, 92), (72, 92)], W + 1)]
    out["fence"] = [([(x, 100), (x, 34), (x - 6, 42), (x, 28), (x + 6, 42), (x, 34)], W - 1) for x in (30, 53, 76, 99)] + [([(20, 58), (108, 58)], W - 2), ([(20, 84), (108, 84)], W - 2)]
    out["cage"] = [(arc(64, 60, 34, 180, 360), W), ([(30, 60), (30, 98), (98, 98), (98, 60)], W), ([(64, 26), (64, 98)], W - 2), (arc(64, 98, 17, 180, 360, ry=68), W - 2), (arc(64, 18, 6, 0, 360), W - 3)]
    # Two ends of a road drawn to one point.
    out["fold"] = [([(16, 64), (48, 64)], W), ([(112, 64), (80, 64)], W), ([(36, 48), (53, 64), (36, 80)], W), ([(92, 48), (75, 64), (92, 80)], W), ([(64, 24), (64, 104)], W)]
    # The crown's claim on the land.
    out["crown"] = [([(26, 84), (22, 36), (44, 60), (64, 26), (84, 60), (106, 36), (102, 84), (26, 84)], W), ([(26, 102), (102, 102)], W)]
    out["quill"] = [([(30, 104), (56, 72), (100, 22)], W - 1), ([(56, 72), (50, 50), (70, 28), (100, 22), (96, 52), (76, 74), (56, 72)], W - 1), ([(26, 108), (70, 108)], W - 1)]
    out["rings"] = [(arc(46, 64, 25, 40, 400), W), (arc(82, 64, 25, 220, 580), W)]
    return out


def letters():
    """Letters of law on a square of 32: straight strokes, as a chisel cuts them."""
    s = 4.6
    L = [[[(9, 5), (9, 27)], [(9, 6), (23, 14)], [(9, 15), (23, 23)]],
        [[(16, 5), (16, 27)], [(7, 12), (16, 5), (25, 12)]],
        [[(8, 5), (8, 27)], [(24, 5), (24, 27)], [(8, 11), (24, 21)]],
        [[(8, 5), (24, 27)], [(24, 5), (8, 27)]],
        [[(10, 5), (10, 27)], [(10, 5), (23, 12), (10, 18), (23, 27)]],
        [[(16, 5), (16, 27)], [(8, 9), (24, 18)]],
        [[(9, 27), (9, 5), (23, 13), (23, 27)]],
        [[(16, 5), (25, 16), (16, 27), (7, 16), (16, 5)]],
        [[(16, 27), (16, 5)], [(6, 6), (16, 15), (26, 6)]],
        [[(9, 5), (9, 27)], [(23, 5), (23, 27)], [(9, 16), (23, 16)]],
        [[(22, 5), (9, 16), (22, 27)]],
        [[(11, 5), (11, 27)], [(11, 8), (22, 14), (11, 20)]],
        [[(20, 5), (10, 14), (22, 18), (12, 27)]],
        [[(8, 27), (16, 5), (24, 27)], [(11, 19), (21, 19)]],
        [[(16, 13), (19, 16), (16, 19), (13, 16), (16, 13)]],
        [[(9, 5), (23, 5)], [(16, 5), (16, 27)], [(9, 27), (23, 27)]]]
    return [[(st, s) for st in l] for l in L]


def bake(strokes, n):
    """The distance field of `strokes` on an n x n cell, and when each place is cut."""
    N = n * UP
    total = sum(max(sum(math.dist(p, q) for p, q in zip(pts, pts[1:])), 1.0) for pts, _ in strokes)
    whole = np.zeros((N, N), bool); order = np.ones((N, N)); near = np.full((N, N), 1e9); done = 0.0
    ys, xs = np.mgrid[0:N, 0:N]; X, Y = (xs + 0.5) / UP, (ys + 0.5) / UP
    for pts, w in strokes:
        img = Image.new("1", (N, N)); d = ImageDraw.Draw(img)
        for p, q in zip(pts, pts[1:]):
            L = max(math.dist(p, q), 1e-6); ux, uy = (q[0] - p[0]) / L, (q[1] - p[1]) / L
            t = np.clip((X - p[0]) * ux + (Y - p[1]) * uy, 0, L)
            dist = np.hypot(X - p[0] - ux * t, Y - p[1] - uy * t)
            win = dist < near
            order = np.where(win, (done + t) / total, order); near = np.where(win, dist, near); done += L
            # Square ends, a little broader than the stroke, as a chisel leaves them.
            nx, ny = -uy * w / 2, ux * w / 2
            d.polygon([((a + e * ux * w * 0.3) * UP, (b + e * uy * w * 0.3) * UP) for a, b, e in ((p[0] + nx, p[1] + ny, -1), (q[0] + nx, q[1] + ny, 1), (q[0] - nx, q[1] - ny, 1), (p[0] - nx, p[1] - ny, -1))], fill=1)
        whole |= np.array(img)
    sd = (distance_transform_edt(whole) - distance_transform_edt(~whole)) / UP
    pick = slice(UP // 2, None, UP)
    return sd[pick, pick], order[pick, pick]


def main():
    sheet = np.zeros((CELL * 2 + SMALL, CELL * 5, 4))
    sheet[..., 3] = 1.0
    S = signs()
    for i, name in enumerate(SIGNS):
        sd, order = bake(S[name], CELL)
        y, x = (i // 5) * CELL, (i % 5) * CELL
        sheet[y:y + CELL, x:x + CELL, 0] = np.clip(0.5 + sd / (2 * SPREAD), 0, 1); sheet[y:y + CELL, x:x + CELL, 1] = np.clip(order, 0, 1)
    for i, l in enumerate(letters()):
        sd, order = bake(l, SMALL)
        x = i * SMALL
        sheet[CELL * 2:CELL * 2 + SMALL, x:x + SMALL, 0] = np.clip(0.5 + sd / (2 * SPREAD), 0, 1); sheet[CELL * 2:CELL * 2 + SMALL, x:x + SMALL, 1] = np.clip(order, 0, 1)
    img = Image.fromarray((sheet * 255 + 0.5).astype(np.uint8), "RGBA")
    img.save(os.path.join(ROOT, "assets", "fx", "law.png"))
    if "--look" in sys.argv:
        r = sheet[..., 0]
        Image.fromarray(((r > 0.5) * 200 + 30).astype(np.uint8)).resize((r.shape[1] * 2, r.shape[0] * 2), 0).save(sys.argv[sys.argv.index("--look") + 1])
    print("law.png", img.size)


main()
