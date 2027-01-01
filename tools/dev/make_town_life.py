"""The small things of a livelier town from painted sheets (concepts/street/life_*.png, on flat magenta): the lanterns at the doors and stalls, the
washing, the strings of pennants, and what a frightened person drops. Cut, shrunk, toned and given few colours as make_street_things.py does it, in the
people's finer pixels (four of them to three of the world's). docs/superpowers/specs/2027-01-01-lively-town.md.
Run: python -X utf8 tools/dev/make_town_life.py [--out=DIR]   (then Godot --import)"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import make_street_things as street

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "assets/pixellab"
OUT = ART / "town_life"
GRID = (4, 3)
# The lanterns: their cell, how tall (fine px), and where they are held (a share of the picture): the wall plate's middle, or the hook's top.
LANTERNS = {
    "door_right": dict(cell=(0, 0), h=22, hold=(0.09, 0.38)),
    "door_left": dict(cell=(1, 0), h=22, hold=(0.91, 0.38)),
    "stall": dict(cell=(2, 0), h=19, hold=(0.5, 0.0)),
}
# The washing in greys, for a colour to be laid over it (SmallProps.WASH_COLOURS): cell, height.
WASHING = {"shirt": ((0, 1), 13), "sheet": ((1, 1), 13), "hose": ((2, 1), 14), "dress": ((3, 1), 15), "towels": ((0, 2), 12)}
FLAGS = [((1, 2), 0.50, 0.40), ((2, 2), 0.24, 0.68), ((3, 2), 0.56, 0.36), ((2, 2), 0.24, 0.68)]  # blue, cream, red, cream: the cell, its colour and light
SPILLS = {"bread": ((0, 0), 13), "greens": ((1, 0), 13), "bucket": ((2, 0), 13), "sack": ((3, 0), 13),
          "jug": ((0, 1), 13), "cloth": ((1, 1), 12), "apples": ((2, 1), 14), "fish": ((3, 1), 13)}

# What people carry (PeopleArt.LOADS, in this order): cell, height, colour, light. make_people_hd.py packs them into the people's own atlas.
LOADS = {"bread": ((0, 0), 8, 0.66, 0.44), "greens": ((1, 0), 8, 0.62, 0.42), "covered": ((2, 0), 8, 0.34, 0.58), "water": ((3, 0), 9, 0.55, 0.40),
         "apples": ((0, 1), 8, 0.70, 0.40), "fish": ((1, 1), 8, 0.40, 0.50), "cloth": ((2, 1), 7, 0.55, 0.44), "jug": ((3, 1), 9, 0.62, 0.40),
         "sack": ((0, 2), 7, 0.36, 0.56), "wood": ((1, 2), 7, 0.58, 0.44), "pots": ((2, 2), 7, 0.56, 0.35), "meat": ((3, 2), 8, 0.62, 0.44)}
EDGE = (0x1C, 0x12, 0x10, 255)  # the people's own dark edge


def small(sheet, cell, h, sat=None, lum=None, grid=GRID):
    rgb, m = street.cut(dict(sheet=sheet, grid=grid, cell=cell))
    raw, on = street.shrink(rgb, m, h)
    return raw, on, (street.tone(raw, on, sat, lum) if sat else raw)


def lantern(name):
    """The lantern by day (its panes show the sky), the same with its panes dark, and its lit panes alone in four frames of a small flame."""
    t = LANTERNS[name]
    raw, on, P = small("life_a", t["cell"], t["h"], 0.30, 0.34)
    amber = on & (raw[..., 0] - raw[..., 2] > 80) & (raw[..., 0] > 140)
    amber[:int(on.shape[0] * 0.57)] = False  # the roof's lit edge is not glass
    body = street.few(np.where(amber[..., None], P.mean(-1, keepdims=True) * 0.5, P), on)
    # no iron lit by its own lamp may be as red and bright as a flame (TownGrade; tests/test_clean_air.gd)
    c = body[..., :3].astype(float)
    c[..., 0] = np.minimum(c[..., 0], np.maximum(255 * 0.74, (255 * 0.39 + c[..., 2] * 0.88)))
    body[..., :3] = c.astype(np.uint8)
    L = raw @ [0.299, 0.587, 0.114]
    cuts = np.percentile(L[amber], [30, 70, 92])
    day, night = body.copy(), body.copy()
    for y, x in zip(*np.where(amber)):
        day[y, x, :3] = street.SKY[int(np.searchsorted(cuts, L[y, x]))]
        night[y, x, :3] = (0x4A, 0x3A, 0x2A)
    glow = []
    for k in (1.0, 0.93, 1.06, 0.97):
        g = np.zeros_like(body)
        warm = np.clip(raw * [1.10, 1.06, 0.95] * k + [30, 18, 0], 0, 255)
        g[amber] = np.column_stack([warm[amber], np.full(amber.sum(), 255)]).astype("uint8")
        glow.append(g)
    ys, xs = np.where(amber)
    h, w = on.shape
    entry = {"size": [w, h], "hold": [round(t["hold"][0] * (w - 1)), round(t["hold"][1] * (h - 1))],
             "glass": [int(xs.min()), int(ys.min()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1)]}
    return Image.fromarray(np.concatenate([day, night] + glow, 1), "RGBA"), entry


def washing():
    """One strip, a cell a piece: greys whose lightest cloth is white, the pegs kept as they are too dark to matter."""
    got = {}
    for n, (cell, h) in WASHING.items():
        raw, on, _ = small("life_a", cell, h)
        L = raw @ [0.299, 0.587, 0.114]
        lo, hi = np.percentile(L[on], [4, 96])
        g = 95 + np.clip((L - lo) / max(hi - lo, 1), 0, 1) * 160
        g = np.rint(g / 20) * 20
        out = np.zeros(on.shape + (4,), "uint8")
        out[on] = np.column_stack([np.repeat(np.clip(g[on], 0, 255)[:, None], 3, 1), np.full(on.sum(), 255)]).astype("uint8")
        got[n] = out
    cell = max(max(a.shape[:2]) for a in got.values())
    strip = Image.new("RGBA", (cell * len(got), cell))
    for i, a in enumerate(got.values()):
        strip.paste(Image.fromarray(a, "RGBA"), (i * cell, 0))
    return strip, {"cell": cell, "pieces": {n: [a.shape[1], a.shape[0]] for n, a in got.items()}}


SPAN = (32, 16)  # a string's run on screen, world px: one unit of ground
FRAMES = 4


def pennants(along_x):
    """A string of pennants between two posts, hanging in the plane of its street: each sheared along the way, its point swinging in the wind."""
    flags = []
    for cell, sat, lum in FLAGS:
        raw, on, P = small("life_a", cell, 10, sat, lum)
        c = street.few(P, on)
        w = c.shape[1]
        c = np.asarray(Image.fromarray(c, "RGBA").resize((max(7, round(w * 0.72)), 10), Image.NEAREST)).copy()
        c[:1, [0, -1]] = 0  # the knots at the ends: the string is drawn
        flags.append(c)
    W, H = round(SPAN[0] / 0.75), round((SPAN[1] + 5) / 0.75) + 12
    frames = []
    for f in range(FRAMES):
        a = np.zeros((H, W, 4), "uint8")

        def rope(x):
            k = x / (W - 1)
            return (k if along_x else 1 - k) * SPAN[1] / 0.75 + 4 * k * (1 - k) * 5 / 0.75
        n, step = 6, W / 6
        for i in range(n):
            flag = flags[(i + (0 if along_x else 1)) % len(flags)]
            x0 = int(round((i + 0.5) * step - flag.shape[1] / 2))
            for y in range(flag.shape[0]):
                swing = int(round(np.sin(2 * np.pi * (f / FRAMES + i * 0.31)) * 1.4 * (y / flag.shape[0]) ** 1.5))
                for x in range(flag.shape[1]):
                    if flag[y, x, 3]:
                        X = x0 + x + swing
                        Y = int(round(rope(min(max(x0 + x, 0), W - 1)))) + y + 1
                        if 0 <= X < W and 0 <= Y < H:
                            a[Y, X] = flag[y, x]
        for x in range(W):
            y = int(round(rope(x)))
            a[y, x] = (0xB0, 0x8C, 0x5A, 255) if (x // 2) % 2 else (0x86, 0x64, 0x3C, 255)
            if a[y + 1, x, 3] == 0:
                a[y + 1, x] = (0x4A, 0x34, 0x22, 255)
        frames.append(a)
    top = min(np.where(f[..., 3].any(1))[0].min() for f in frames)
    low = max(np.where(f[..., 3].any(1))[0].max() for f in frames)
    frames = [f[top:low + 1] for f in frames]
    h = frames[0].shape[0]
    start = 0 if along_x else W
    entry = {"size": [W, h], "scale": 0.75, "anchor": [start, 24 - int(top)], "frames": FRAMES, "fps": 3.0, "segment": 1.0}
    return Image.fromarray(np.concatenate(frames, 1), "RGBA"), entry


def spills():
    got = {}
    for n, (cell, h) in SPILLS.items():
        raw, on, P = small("life_b", cell, h, 0.62, 0.38, (4, 2))
        got[n] = street.few(P, on)
    cell = max(max(a.shape[:2]) for a in got.values())
    strip = Image.new("RGBA", (cell * len(got), cell))
    for i, a in enumerate(got.values()):
        strip.paste(Image.fromarray(a, "RGBA"), (i * cell + (cell - a.shape[1]) // 2, cell - a.shape[0]))
    return strip, {"cell": cell, "kinds": list(got)}


def loads():
    """A strip of cells, each load standing on its cell's floor, in its middle."""
    strip = Image.new("RGBA", (16 * len(LOADS), 16))
    for i, (cell, h, sat, lum) in enumerate(LOADS.values()):
        raw, on, P = small("life_c", cell, h, sat, lum)
        a = np.pad(street.few(P, on), ((1, 1), (1, 1), (0, 0)))
        a[nd.binary_dilation(a[..., 3] > 0) & (a[..., 3] == 0)] = EDGE
        strip.paste(Image.fromarray(a, "RGBA"), (i * 16 + (16 - a.shape[1]) // 2, 16 - a.shape[0]))
    return strip


def main():
    args = dict(a.lstrip("-").split("=", 1) for a in sys.argv[1:] if "=" in a)
    out = Path(args["out"]) if "out" in args else OUT
    out.mkdir(parents=True, exist_ok=True)
    book = {"scale": 0.75, "lanterns": {}}
    for n in LANTERNS:
        im, book["lanterns"][n] = lantern(n)
        im.save(out / f"lantern_{n}.png")
    im, book["washing"] = washing()
    im.save(out / "washing.png")
    im, book["spills"] = spills()
    im.save(out / "spills.png")
    loads().save(out / "loads.png")
    book["loads"] = list(LOADS)
    decor = ART / "decor/manifest.json"
    text = json.loads(decor.read_text(encoding="utf-8"))
    for n in ("bunting_x", "bunting_y"):
        im, text[n] = pennants(n == "bunting_x")
        to = out if "out" in args else ART / "decor"
        (to / n).mkdir(parents=True, exist_ok=True)
        im.save(to / n / "intact.png")
        print(n, text[n])
    (out / "manifest.json").write_text(json.dumps(book, indent=1) + "\n", encoding="utf-8", newline="\n")
    if "out" not in args:
        street.save_book(decor, text)
    print(json.dumps(book))


if __name__ == "__main__":
    main()
