"""Draws what destruction leaves behind: every house yard burnt and trampled, soot on the street and the pieces of a fallen house.

  python tools/dev/small_decor/spoilt_yards.py [--out <folder>]     writes assets/pixellab/decor/spoilt.png and spoilt.json

One sheet for all, so that every mark in town is one draw. A burnt or trampled yard is laid over the yard as the floor was painted with it, so it
covers every pixel of that (`cover`); the hens and the washing are no part of the floor and are taken away. Light from the upper left.
"""
import argparse, json, sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import make_yards as my
from make_yards import PLOTS, UP, Yard, rnd

ROOT = Path(__file__).resolve().parents[3]
C = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) for k, v in dict(
    ch0="191513", ch1="26201d", ch2="332b27", ch3="443a34", ch4="5a4e46", ash0="3d352f", ash1="4a413a", ash2="574d45", ash3="7b7168", ash4="948a80",
    mud0="4c3826", mud1="5e4730", mud2="6d5439", mud3="7d6345", rag="8d8272", rag2="6c6257",
    st0="4b4740", st1="6b665c", st2="8b8577", st3="aaa392", tile0="5a2f25", tile1="7d4334", tile2="9a5a45", pl0="a08f70", pl1="c3b28e",
    bm0="3d2a1b", bm1="5c4029", bm2="7f5c3b").items()}
my.C.update(C)
LIVE = (3, 4)  # hens and washing: drawn by nodes, not painted into the floor
CHAR = dict(post="ch4", rail="ch3", low="ch2", dark="ch1", line="ch0", cap="ch4")


class Spoilt(Yard):
    """A yard with a broken front fence: `gap` is the run (0 or 1) and the shares of it that are gone, `burnt` its colours."""

    def __init__(self, fp, seed, burnt):
        super().__init__(fp, seed)
        self.burnt = burnt

    def put(self, x, y, c):
        super().put(x, y, CHAR.get(c, c) if self.burnt and isinstance(c, str) else c)

    def fence(self, front):
        if not front:
            return super().fence(False)
        c = [self.p(0, 0), self.p(self.fp[0], 0), self.p(self.fp[0], self.fp[1]), self.p(0, self.fp[1])]
        c = [(q[0] - (1 if q[0] > self.at[0] else 0), q[1]) for q in c]
        long_run, short_run = ((3, 2), (1, 2)) if self.long else ((1, 2), (3, 2))
        self.broken(c[long_run[0]], c[long_run[1]], 0.30 + 0.06 * (self.seed % 3), 0.72)
        self.rail(c[short_run[0]], c[short_run[1]], True)
        for k, i in enumerate((1, 3, 2)):
            self.stump(c[i], 8 if k != self.seed % 2 else 5)

    def broken(self, a, b, lo, hi):
        n = max(abs(b[0] - a[0]), 1)
        for i in range(n + 1):
            t = i / n
            x, y = a[0] + (i if b[0] > a[0] else -i), int(round(a[1] + (b[1] - a[1]) * t))
            if t < lo or t > hi:
                for z, c in ((5, "post"), (4, "low"), (2, "rail"), (1, "dark")):
                    if not (z >= 4 and (lo - 0.10 < t < lo or hi < t < hi + 0.07)):
                        self.put(x, y - z, c)
            elif lo + 0.06 < t < hi - 0.10:  # the rail that came off lies before its place
                self.put(x, y + 1 - (1 if t < 0.5 else 0), "rail" if t < 0.56 else "low")

    def stump(self, q, h):
        for z in range(h):
            self.put(q[0], q[1] - z, "line" if z == 0 else "post"), self.put(q[0] + 1, q[1] - z, "line" if z == 0 else "low")


def ash(y):
    def pick(u, v, px, py):
        m = min(u, 1 - u) * 2.0 + min(v, 1 - v)
        return "ash0" if m > 0.62 else "ash1" if m > 0.30 else "ash2"
    return pick


def mud(y):
    def pick(u, v, px, py):
        k = (u * 5.0 + v * 1.3) % 1.0
        return "mud0" if k < 0.2 else "mud1" if k < 0.62 else "mud2"
    return pick


def burnt(y, kind):
    if kind in (1, 2):  # rows of stubs
        for row in range(2):
            n = 6 if kind == 1 else 8
            for i in range(n):
                x, py = y.uv((i + 0.75) / (n + 0.4), 0.34 if row == 0 else 0.74)
                h = 2 + int(rnd(i, row, y.seed) * (4 if kind == 1 else 2))
                for z in range(h):
                    y.put(x, py - z, "ch1" if z < h - 1 else "ch3")
                y.put(x + 1, py, "ch0"), y.put(x - 1, py, "ash3")
                if kind == 1 and h > 3:
                    y.put(x + 1, py - h + 1, "ch2"), y.put(x - 1, py - h + 2, "ch2")
    elif kind == 3:  # the coop's shell, its thatch gone
        x, py = y.uv(0.17, 0.42)
        y.draw((x - 6, py - 7), ["..#......#..", ".#2......1#.", ".#2.#..#.1#.", ".#33#22#11#.", ".#3221122##.", ".#2211111##.", "..#######..."],
               {"#": "ch0", "1": "ch1", "2": "ch2", "3": "ch3"})
        for i in range(5):
            x, py = y.uv(0.36 + 0.11 * i, 0.35 + 0.3 * (i % 2))
            y.put(x, py, "ash4"), y.put(x + 1, py, "ash3")
    elif kind == 4:  # two burnt posts, what is left of the washing
        for u, h in ((0.12, 11), (0.90, 6)):
            x, py = y.uv(u, 0.45)
            for z in range(h):
                y.put(x, py - z, "ch3"), y.put(x + 1, py - z, "ch1")
        for u, v, w in ((0.32, 0.5, 5), (0.55, 0.42, 4), (0.70, 0.62, 5)):
            x, py = y.uv(u, v)
            y.draw((x - 2, py - 1), ["." + "r" * (w - 2) + ".", "r" * (w - 1) + "k"], {"r": "rag2" if u > 0.5 else "ash3", "k": "ch1"})
    else:  # the stack burnt down, the block black
        for z in range(2):
            for i in range(8 - 2 * z):
                x, py = y.uv(0.10 + (i + z) * 0.082, 0.24, z * 3)
                y.draw((x - 1, py - 3), ["ggo", "ccg", "cdg"], {"c": "ch4" if (i + z) % 3 else "ash3", "d": "ch3", "g": "ch2", "o": "ch1"})
                y.put(x - 2, py - 1, "ch0"), y.put(x - 1, py, "ch1"), y.put(x, py, "ch0")
        x, py = y.uv(0.80, 0.55)
        y.draw((x - 3, py - 4), [".44444.", "1444443", "1112223", "..112.."], {"4": "ch4", "1": "ch1", "2": "ch2", "3": "ch3"})


def trampled(y, kind):
    if kind in (1, 2):  # laid flat along the way they were trodden
        n = 9 if kind == 2 else 7
        for row in range(2):
            for i in range(n):
                x, py = y.uv((i + 0.6 + 0.5 * rnd(i, row, y.seed)) / (n + 0.6), 0.34 if row == 0 else 0.74)
                a = ("leaf1", "leaf2", "leaf3") if (i + row) % 3 else ("leaf0", "leaf1", "leaf2")
                y.draw((x - 2, py - 1), [".cb..", "bbaab"] if i % 2 else ["..bc.", "abba."], {"a": a[0], "b": a[1], "c": a[2]})
                if i % 4 == 1:
                    y.put(x + 1, py - 1, ("rose", "linen", "thatch3")[(i // 4 + row) % 3] if kind == 1 else "carrot")
    elif kind == 3:  # the coop on its side, its thatch beside it, feathers
        x, py = y.uv(0.17, 0.42)
        y.draw((x - 6, py - 6), ["...######...", "..#wwwvvv##.", ".#wwhhhvvv#.", ".#wwhhhvv##.", ".#vvvvvv##..", "..######...."],
               {"#": "line", "w": "wall", "v": "wall2", "h": "hole"})
        x, py = y.uv(0.42, 0.46)
        y.draw((x - 4, py - 3), ["...444...", ".4435555.", "442455552", ".2222222."], {"3": "thatch3", "4": "thatch", "5": "thatch2", "2": "logd"})
        for i in range(8):
            x, py = y.uv(0.55 + 0.05 * i, 0.22 + 0.6 * rnd(i, 5, y.seed))
            y.put(x, py, "linen" if i % 3 else "linen2")
    elif kind == 4:  # a post down, the linen in the mud
        a, b = y.uv(0.12, 0.45), y.uv(0.90, 0.45)
        for z in range(15):
            y.put(a[0], a[1] - z, "post"), y.put(a[0] + 1, a[1] - z, "low")
        for i in range(11):
            x, py = y.uv(0.88 - 0.035 * i, 0.62)
            y.put(x, py, "post"), y.put(x, py + 1, "low")
        for u, v, c in ((0.24, 0.52, ("linen", "linen2")), (0.42, 0.66, ("blue", "blue2")), (0.58, 0.40, ("linen", "linen2")), (0.72, 0.52, ("rose", "rose2"))):
            x, py = y.uv(u, v)
            y.draw((x - 4, py - 2), ["..11112.", ".111121m", "m112122.", "..m22..."], {"1": c[0], "2": c[1], "m": "mud1"})
    else:  # the logs all over the yard, the block tipped
        for i in range(17):
            x, py = y.uv(0.08 + 0.86 * rnd(i, 2, y.seed), 0.2 + 0.62 * rnd(i, 3, y.seed))
            y.draw((x - 2, py - 2), [".ggg.", "ccggo", "cdooo"] if i % 2 else ["cggg.", "cdggo", ".ooo."], {"c": "cut", "d": "cut2", "g": "log", "o": "logd"})
        x, py = y.uv(0.80, 0.55)
        y.draw((x - 3, py - 4), ["..lll..", ".cclll.", "cccdlld", ".cddddd"], {"c": "cut", "l": "log", "d": "logd"})


def yard(g, kind, how, intact, anchor):
    fp = PLOTS[g]
    mk = lambda: Spoilt(fp, int(g[-1]), how == "burnt")
    y = mk()
    grass = how == "trampled" and kind == 4
    y.ground(ash(y) if how == "burnt" else (lambda u, v, px, py: "mud1" if (u * 5.0 + v * 1.3) % 1.0 < 0.3 else "grass2") if grass else mud(y))
    for part in ("back", kind, "front"):
        if part == "back":
            y.fence(False)
        elif part == "front":
            y.fence(True)
        else:
            (burnt if how == "burnt" else trampled)(y, kind)
    a = y.a
    if kind not in LIVE:  # covers all of what the floor was painted with
        off = (y.at[0] - anchor[0], y.at[1] - anchor[1])
        for j in range(intact.shape[0]):
            for i in range(intact.shape[1]):
                if intact[j, i, 3] == 0:
                    continue
                x, py = i + off[0], j + off[1]
                assert 0 <= x < a.shape[1] and 0 <= py < a.shape[0], (g, kind, x, py)
                if a[py, x, 3] == 0:
                    lum = intact[j, i, :3].astype(float) @ (0.3, 0.59, 0.11)
                    a[py, x] = (*(C["ch1" if lum < 70 else "ch2" if lum < 120 else "ch3"] if how == "burnt" else C["mud0"] if lum < 70 else C["mud1"]), 255)
    return a, y.at


def soot(seed, w=74, h=38):
    """A blot of soot on the ground, darkest in the middle: three even tones with a slowly wandering edge."""
    a = np.zeros((h, w, 4), np.uint8)
    ph = [rnd(seed, k) * 6.283 for k in range(3)]
    for y in range(h):
        for x in range(w):
            dx, dy = (x + 0.5 - w / 2) / (w / 2 - 1), (y + 0.5 - h / 2) / (h / 2 - 1)
            t = np.arctan2(dy, dx)
            r = np.hypot(dx, dy) / (0.84 + 0.10 * np.sin(2 * t + ph[0]) + 0.06 * np.sin(3 * t + ph[1]))
            k = 150 if r < 0.45 else 104 if r < 0.74 else 52 if r < 1.0 else 0
            if k:
                a[y, x] = (24, 20, 18, k)
    return a


LINE = (26, 21, 20)


def _box(w, h):
    return np.zeros((h, w, 4), np.uint8)


def _dot(a, x, y, c):
    if 0 <= y < a.shape[0] and 0 <= x < a.shape[1]:
        a[y, x] = (*c, 255)


def plank(long, down, tones, thick=2, broken=0):
    """A beam lying along one of the ground's two lines, lit from above, with the outline all standing things have; `broken` ends ragged."""
    a = _box(long + 2, long // 2 + thick + 4)
    for i in range(long):
        x, y = i + 1, 1 + (i // 2 if down else (long - 1 - i) // 2)
        for k in range(thick + 1):
            _dot(a, x, y + 1 + k, C[tones[min(k, 2)]])
        ragged = (i < broken and (i % 2)) or (i >= long - broken and not i % 2)
        if ragged:
            _dot(a, x, y + 1, C[tones[2]])
        for yy in (y, y + thick + 2):
            if a[min(yy, a.shape[0] - 1), x, 3] == 0:
                _dot(a, x, yy, LINE)
    for i, e in ((0, -1), (long - 1, 1)):  # its two ends
        y = 1 + (i // 2 if down else (long - 1 - i) // 2)
        for k in range(thick + 1):
            _dot(a, i + 1 + e, y + 1 + k, LINE)
    return a


def lumps(at, tones, w, h):
    """Blocks of stone, tiles or ash at [x, y, wide, high], the far ones first: a lit top, a dark right side, the outline."""
    a = _box(w, h)
    for x, y, ww, hh in at:
        for j in range(-1, hh + 1):
            for i in range(-1, ww + 1):
                corner = i in (-1, ww) and j in (-1, hh)
                edge = i in (-1, ww) or j in (-1, hh)
                if corner:
                    continue
                _dot(a, x + i, y + j, LINE if edge else C[tones[0]] if j == 0 and i < ww - 1 else C[tones[2]] if i >= ww - 1 - (ww > 5) or j == hh - 1 else C[tones[1]])
    return a


ST, BM, TL, CH, PL = ("st3", "st2", "st1"), ("bm2", "bm1", "bm0"), ("tile2", "tile1", "tile0"), ("ch4", "ch2", "ch1"), ("pl1", "pl1", "pl0")
BITS = {  # pieces of a fallen house, as big beside a person as they would be
    "stone": lumps([(2, 1, 6, 4)], ST, 10, 7),
    "stones": lumps([(8, 1, 5, 3), (2, 3, 6, 4), (10, 6, 4, 3)], ST, 17, 11),
    "beam": plank(22, True, BM, broken=3),
    "beam_b": plank(18, False, BM, broken=3),
    "tiles": lumps([(6, 1, 5, 2), (13, 2, 4, 2), (2, 4, 5, 2), (9, 5, 5, 2), (5, 7, 4, 2)], TL, 19, 11),
    "plaster": lumps([(2, 1, 8, 4), (9, 4, 5, 3)], PL, 16, 9),
    "char": plank(20, True, CH, broken=4),
    "char_b": plank(24, False, CH, broken=4),
    "ash": lumps([(7, 1, 4, 2), (2, 2, 6, 3), (11, 3, 4, 2)], ("ash4", "ash3", "ash2"), 17, 8),
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out")
    args = ap.parse_args()
    decor = ROOT / "assets/pixellab/decor"
    man = json.loads((decor / "manifest.json").read_text(encoding="utf-8"))
    pics = []
    for g in PLOTS:
        for kind in (1, 2, 3, 4, 5):
            n = g if kind == 1 else f"{g}_{kind}"
            m = man[n]
            intact = np.asarray(Image.open(decor / n / "intact.png").convert("RGBA"))[:, :m["size"][0]]
            for how in ("burnt", "trampled"):
                a, at = yard(g, kind, how, intact, m["anchor"])
                pics.append((f"{n}/{how}", a, at))
    for i in range(3):
        a = soot(i + 1)
        pics.append((f"soot_{i}", a, (a.shape[1] // 2, a.shape[0] // 2)))
    for name, a in BITS.items():
        pics.append((name, a, (a.shape[1] // 2, a.shape[0] - 2)))
    wide, x, y, row, out = 512, 1, 1, 0, {}
    place = []
    for name, a, at in pics:
        h, w = a.shape[:2]
        if x + w + 1 > wide:
            x, y, row = 1, y + row + 1, 0
        place.append((x, y, a))
        out[name] = [x, y, w, h, int(at[0]), int(at[1])]
        x, row = x + w + 1, max(row, h)
    sheet = np.zeros((y + row + 1, wide, 4), np.uint8)
    for x, y, a in place:
        sheet[y:y + a.shape[0], x:x + a.shape[1]] = a
    to = Path(args.out) if args.out else decor
    Image.fromarray(sheet).save(to / "spoilt.png")
    (to / "spoilt.json").write_text("{\n" + ",\n".join(f'\t"{k}": {json.dumps(v)}' for k, v in out.items()) + "\n}\n", encoding="utf-8", newline="\n")
    print(len(out), "pictures", sheet.shape)


if __name__ == "__main__":
    main()
