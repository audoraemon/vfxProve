"""More versions of the town's small props, drawn by hand rules from the approved ones (2026-12-28).

usage: python tools/dev/small_decor/make_props.py [--out=DIR]     (from the project root; needs PIL)
Without --out it writes assets/pixellab/decor/<set>/intact.png and their manifest rows; with it, one enlarged sheet to look at.
Everything keeps the approved props' palette, outline and light from the upper left. The same run gives the same pixels.
A new "<base>_<n>" set is picked up by DecorSprites.variants() on its own: no piece moves, only its picture is picked from more.
"""
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

DECOR = Path("assets/pixellab/decor")
BARK = "2f2017"


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def load(name):
    return Image.open(DECOR / name / "intact.png").convert("RGBA")


def recolour(im, f):
    out = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            p = im.getpixel((x, y))
            if p[3]:
                out.putpixel((x, y), tuple(max(0, min(255, round(v))) for v in f(*p[:3])) + (p[3],))
    return out


def weathered(k):
    """Wood gone grey in the rain: `k` of the way to its own grey, a little warm."""
    def f(r, g, b):
        m = 0.3 * r + 0.59 * g + 0.11 * b
        return (r + (m * 1.06 - r) * k, g + (m * 1.0 - g) * k, b + (m * 0.9 - b) * k)
    return f


def rows(lines, colours):
    im = Image.new("RGBA", (max(map(len, lines)), len(lines)))
    for y, line in enumerate(lines):
        for x, c in enumerate(line):
            if c in colours:
                im.putpixel((x, y), rgb(colours[c]))
    return im


APPLE = ({"o": "4a1a14", "r": "a8322a", "l": "d8604a"}, ["orro", "rlrr", "rrro"])
PEAR = ({"o": "3a4418", "r": "8a9a34", "l": "c0c85a"}, ["orro", "rlrr", "rrro"])
CABBAGE = ({"o": "1e3414", "g": "4a7a2c", "l": "86b04a", "w": "b8d07c"}, [".oggo.", "oglwgo", "gglwgg", "oggggo", ".oooo."])


def barrel_of(kind, base, seed):
    """An open barrel heaped with fruit."""
    r = random.Random(seed)
    src = load(base)
    im = Image.new("RGBA", (12, 17))
    im.alpha_composite(src, (0, 17 - src.height))
    top = 17 - src.height
    ImageDraw.Draw(im).ellipse((1, top, 10, top + 4), fill=rgb("29211e"))
    for x, y in ((1, 1), (4, 0), (7, 1), (2, 3), (6, 3), (4, 2)):
        im.alpha_composite(rows(kind[1], kind[0]), (min(8, x + r.randint(0, 1)), max(0, top - 2 + y)))
    return im


def barrel_of_water():
    im = recolour(load("barrel_2"), weathered(0.55))
    d = ImageDraw.Draw(im)
    d.ellipse((1, 0, 10, 4), fill=rgb("29211e"))
    d.ellipse((2, 1, 9, 3), fill=rgb("3c6484"))
    d.line((3, 1, 6, 1), fill=rgb("a8cce2"))
    return im


def crate_of(kind, spots, k):
    src = recolour(load("crates_1"), weathered(k))
    im = Image.new("RGBA", (src.width, src.height + 4))
    im.alpha_composite(src, (0, 4))
    for x, y in spots:
        im.alpha_composite(rows(kind[1], kind[0]), (x, y))
    return im


SACK = ["...oo....", "..otto...", "..olso...", ".ollsso..", "olllssso.", "olllssso.", "ollllsso.", "olllssso.", ".oosssoo.", "...ooo..."]
SACK_COLOURS = {"o": "3f2a1c", "t": "754923", "l": "d8c090", "s": "a88a5c"}


def sacks(spots):
    im = Image.new("RGBA", (22, 20))
    for x, y in spots:
        im.alpha_composite(rows(SACK, SACK_COLOURS), (x, y))
    return im


def dotted(name, colours, count, seed):
    """A bush with berries or blossom: two-pixel dots on its lit leaves."""
    r = random.Random(seed)
    im = load(name)
    lit = [(x, y) for y in range(1, im.height - 2) for x in range(1, im.width - 2)
           if im.getpixel((x, y))[3] and im.getpixel((x, y))[1] >= 100]
    taken = []
    r.shuffle(lit)
    for x, y in lit:
        if len(taken) == count:
            break
        if all(abs(x - a) + abs(y - b) > 3 for a, b in taken):
            taken.append((x, y))
            im.putpixel((x, y), rgb(colours[0]))
            if im.getpixel((x, y + 1))[3]:
                im.putpixel((x, y + 1), rgb(colours[1]))
    return im


def shrub(source, box, seed):
    """A low round shrub cut from an approved bush, its cut edges rounded and outlined again."""
    r = random.Random(seed)
    part = load(source).crop(box)
    w, h = part.size
    out = Image.new("RGBA", (w, h))
    for y in range(h):
        for x in range(w):
            u, v = (x + 0.5) / w * 2 - 1, (y + 0.5) / h * 2 - 1
            if u * u + v * v <= 1.0 + r.uniform(-0.12, 0.1):
                p = part.getpixel((x, y))
                out.putpixel((x, y), p if p[3] else rgb("284a16"))
    edge = [(x, y) for y in range(h) for x in range(w) if out.getpixel((x, y))[3] and
            any(not (0 <= x + a < w and 0 <= y + b < h) or not out.getpixel((x + a, y + b))[3]
                for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1)))]
    for x, y in edge:
        out.putpixel((x, y), rgb("0e200c" if y > h * 0.4 or x > w * 0.6 else "1a3412"))
    return out


REED = ["405e20", "5a7a28", "7a9832", "9cb044"]
HEAD = ["4a2e1c", "644024", "845832"]


def reeds(seed, wide, tall, blades, heads):
    """A loose clump: blades from an uneven foot, bending with the wind, cattails on the tallest."""
    r = random.Random(seed)
    w, h = 26, 32
    im = Image.new("RGBA", (w, h))
    mid = w / 2
    stems = []
    for i in range(blades):
        off = r.gauss(0, wide / 4)
        off = max(-wide / 2, min(wide / 2, off))
        foot = h - 2 - abs(off) * 0.28 - r.uniform(0, 3.0)
        length = tall * r.uniform(0.45, 1.0) * (1 - abs(off) / wide * 0.6)
        stems.append((foot, off, length, r.uniform(-0.1, 0.24) + off * 0.02, r.random()))
    stems.sort()
    for foot, off, length, lean, tone in stems:
        base = REED[min(3, int(tone * 3))]
        for s in range(int(length)):
            k = s / max(length, 1)
            x = round(mid + off + lean * length * k * k)
            y = round(foot - s)
            if 0 <= x < w and 0 <= y < h:
                im.putpixel((x, y), rgb("405e20" if s < 2 else (REED[3] if k > 0.8 and tone > 0.5 else base)))
    for foot, off, length, lean, _tone in sorted(stems, key=lambda s: -s[2])[:heads]:
        x, y = round(mid + off + lean * length), round(foot - length)
        for j in range(5):
            for i in range(2):
                if 0 <= x + i < w and 0 <= y + j < h:
                    im.putpixel((x + i, y + j), rgb(HEAD[2 if i == 0 and j < 2 else 1 - i]))
        if 0 <= y - 1:
            im.putpixel((min(w - 1, x), y - 1), rgb(REED[3]))
    return im


# A training dummy: an oak post and crossbar, a straw-stuffed sack for a body with a painted ring, an old iron helmet.
DUMMY = [
    ".........oooo.........",
    "........ohhiio........",
    ".......ohhiiiio.......",
    ".......ohiiiixo.......",
    ".......oiiiixxo.......",
    ".......oooooooo.......",
    ".......osttttko.......",
    ".......ostttkko.......",
    "........osttko........",
    ".........oooo.........",
    ".oo....oosttkoo....oo.",
    "oLLooooLsttttkkooooLDo",
    "oLLLLLLosttttkkoLLLDDo",
    "oDDDDDDosttttkkoDDDDDo",
    ".oooooooswwwwkkoooooo.",
    ".y.y...owwrrwwko..y.y.",
    ".......owrwwrwko......",
    ".......owrrrrwko......",
    ".......owrwwrwko......",
    ".......owwrrwwko......",
    ".......oswwwwkko......",
    ".......osttttkko......",
    ".......obbbbbbbo......",
    ".......osttttkko......",
    "........osttkko.......",
    "........yooooy........",
    "........y.oLDo........",
    "..........oLDo........",
    "..........oLDo........",
    "..........oLDo........",
    "..........oLDo........",
    "........oooLDooo......",
    ".......oLLLLDDDDo.....",
    "........oooooooo......",
]
DUMMY_COLOURS = {"o": BARK, "h": "c8ccd0", "i": "8a9098", "x": "5a606a", "s": "d8c090", "t": "c0a470", "k": "8f7448",
                 "L": "975e2c", "D": "5f371a", "r": "a8322a", "w": "e8dcc0", "b": "5a412b", "y": "d6b45a"}


def sets():
    crate = lambda im: {"size": list(im.size), "anchor": [11, im.height - 1]}
    foot = lambda im: {"size": list(im.size), "anchor": [im.width // 2, im.height - 1]}
    out = {}

    def add(name, im, row):
        out[name] = (im, row)
    add("barrel_3", barrel_of(APPLE, "barrel_1", 3), {"size": [12, 17], "anchor": [6, 16]})
    add("barrel_4", barrel_of_water(), {"size": [12, 16], "anchor": [6, 15]})
    add("barrel_5", barrel_of(PEAR, "barrel_2", 9), {"size": [12, 17], "anchor": [6, 16]})
    im = crate_of(CABBAGE, ((8, 0), (3, 3), (13, 3), (8, 5)), 0.3)
    add("crates_3", im, crate(im))
    im = sacks(((7, 0), (1, 7), (12, 7), (6, 10)))
    add("crates_4", im, crate(im))
    im = sacks(((3, 6), (11, 9)))
    add("crates_5", im, crate(im))
    for n, src, cols, count, seed in (("bush_4", "bush_1", ("d8604a", "a8322a"), 9, 4), ("bush_5", "bush_2", ("f0ead8", "d0a8a0"), 11, 5)):
        im = dotted(src, cols, count, seed)
        add(n, im, foot(im))
    im = shrub("bush_1", (2, 1, 14, 10), 2)
    add("shrub_2", im, foot(im))
    im = shrub("bush_2", (1, 1, 15, 11), 3)
    add("shrub_3", im, foot(im))
    # The bench in the same weathered oak as the crates: it was the brightest orange in the street.
    for n in ("bench_x", "bench_y"):
        im = load(n)
        if rgb("d69756") in im.get_flattened_data():  # still the old wood: a second run changes nothing
            add(n, recolour(im, weathered(0.45)), None)
    for i, (seed, wide, tall, blades, heads, down) in enumerate((
            (11, 18, 27, 26, 4, 0), (12, 13, 24, 17, 2, 3), (13, 22, 20, 24, 2, -2), (14, 9, 28, 11, 3, 2), (15, 20, 11, 16, 0, 1),
            (16, 24, 25, 30, 5, -1))):
        im = reeds(seed, wide, tall, blades, heads)
        add(f"reeds_{i + 1}", im, {"size": list(im.size), "anchor": [13, min(31, 30 - down)]})
    im = rows(DUMMY, DUMMY_COLOURS)
    add("dummy", im, {"size": list(im.size), "anchor": [11, im.height - 2]})
    return out


def main():
    made = sets()
    out = next((a[6:] for a in sys.argv[1:] if a.startswith("--out=")), "")
    if out:
        sheet = Image.new("RGB", (330, 100), rgb("b8975f")[:3])
        x = y = 4
        tall = 0
        for name, (im, _row) in made.items():
            if x + im.width > 326:
                x, y, tall = 4, y + tall + 5, 0
            sheet.paste(im, (x, y), im)
            x += im.width + 5
            tall = max(tall, im.height)
        sheet.resize((1650, 500), Image.NEAREST).save(Path(out) / "props_new.png")
        return
    path = DECOR / "manifest.json"
    text = path.read_text(encoding="utf-8")
    manifest = json.loads(text)
    for name, (im, row) in made.items():
        (DECOR / name).mkdir(exist_ok=True)
        im.save(DECOR / name / "intact.png")
        if row:
            manifest[name] = row
    lines = ",\n".join("\t%s: %s" % (json.dumps(k), json.dumps(v)) for k, v in manifest.items())
    path.write_text("{\n%s\n}\n" % lines, encoding="utf-8", newline="\n")
    print("wrote %d sets" % len(made))


if __name__ == "__main__":
    main()
