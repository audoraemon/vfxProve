"""The town's small and large animals (docs/superpowers/specs/2027-01-01-town-folk.md): PixelLab clips to one sheet each, for Critters.

  python tools/dev/make_critters.py        reads concepts/folk/clips/<animal>/<clip>_<se|ne|e>/NN.png, writes assets/pixellab/critters/<name>.png and .json

A sheet is rows of square cells, one clip a row. The json: {"cell", "foot": [x, y], "rows": {"walk_se": [row, pictures], ...}}. A clip begins with the
still picture it was made from; what goes round and round (LOOPS) leaves it out. Facing west they are drawn mirrored, as the pets and the herds are.
"""
import colorsys
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CLIPS = ROOT / "concepts" / "folk" / "clips"
OUT = ROOT / "assets" / "pixellab" / "critters"
LOOPS = ("walk", "run", "fly", "wing", "hop", "flap", "flutter")
# How strong and how light the colours stay: nothing in the town is as loud as PixelLab's yellow and orange.
TONE = {"hen": (0.80, 0.90), "cock": (0.80, 0.94), "chick": (0.62, 0.90), "goose": (1.0, 0.90), "pigeon": (0.75, 0.92), "raven": (0.9, 1.15), "rat": (1.0, 1.0),
        "pig": (0.95, 0.88), "goat": (1.0, 0.90), "horse": (0.92, 0.96)}
LEFT_OUT = {("pigeon", "fly_se"), ("pigeon", "fly_ne")}  # it leaves its picture: "wing" took their place
# Pigs are drawn from the side: for the south-east their far end sinks, one pixel in so many.
SLOPE = {"pig": 4}


def plain(r, g, b):
    return r, g, b


def white_hen(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if s > 0.5 and 0.03 < h < 0.11 and v > 0.3:  # the feathers, not the comb
        k = 0.45 + 0.55 * min(v / 0.85, 1.0)
        return 226 * k, 216 * k, 198 * k
    return r, g, b


def black_hen(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if s > 0.5 and 0.03 < h < 0.11 and v > 0.3:
        k = 0.4 + 0.6 * min(v / 0.85, 1.0)
        return 82 * k, 72 * k, 70 * k
    return r, g, b


def brown_goat(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return (r * 0.66, g * 0.52, b * 0.42) if v > 0.6 and s < 0.4 else (r, g, b)


def grey_horse(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if s > 0.45 and v > 0.2 and h < 0.09:
        k = v * 235
        return k * 0.96, k * 0.95, k * 0.98
    return r, g, b


COATS = {"hen": {"hen": plain, "hen_white": white_hen, "hen_black": black_hen}, "goat": {"goat": plain, "goat_brown": brown_goat}, "horse": {"horse": plain, "horse_grey": grey_horse}}


def solid(im):
    im = im.convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            px[x, y] = px[x, y][:3] + (255,) if px[x, y][3] >= 128 else (0, 0, 0, 0)
    return im


def mouth(im):
    """No beast shows a mouth as red as PixelLab painted it in a picture or two: the dull red of a tongue."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and r > 150 and r > g * 2.2 and r > b * 2.2:
                px[x, y] = (122, 74, 62, 255)
            elif a and r > 170 and g > 140 and b < 100:  # (the hay it chews: no lamp by night)
                px[x, y] = (150, 126, 70, 255)
    return im


def toned(im, sat, val, coat):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                r, g, b = coat(r, g, b)
                h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                c = colorsys.hsv_to_rgb(h, s * sat, min(v * val, 1.0))
                px[x, y] = tuple(min(255, round(i * 255)) for i in c) + (255,)
    return im


def sloped(im, one_in):
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    for x in range(im.width):
        out.paste(im.crop((x, 0, x + 1, im.height)), (x, (x - im.width // 2) // one_in))
    return out


def sheet(animal, name, coat):
    clips = {}
    for d in sorted((CLIPS / animal).iterdir()):
        if not d.is_dir() or (animal, d.name) in LEFT_OUT:
            continue
        files = sorted(d.glob("*.png"))
        move, side = d.name.rsplit("_", 1)
        got = [solid(Image.open(f)) for f in files[1 if move in LOOPS else 0:]]
        if animal in ("horse", "goat"):
            got = [mouth(f) for f in got]
        if side == "e":
            got = [sloped(f, SLOPE[animal]) for f in got]
        clips[move + "_" + ("se" if side == "e" else side)] = [toned(f, *TONE[animal], coat) for f in got]
    side = max(f.width for c in clips.values() for f in c)
    still = next(clips[k][0] for k in ("idle_se", "peck_se", "eat_se", "sniff_se", "walk_se") if k in clips)
    box = still.getbbox()
    dx = {c: (side - f[0].width) // 2 for c, f in clips.items()}
    foot = ((box[0] + box[2]) // 2 + (side - still.width) // 2, box[3] + (side - still.height) // 2)
    many = max(len(c) for c in clips.values())
    out = Image.new("RGBA", (side * many, side * len(clips)), (0, 0, 0, 0))
    rows = {}
    for row, (c, got) in enumerate(clips.items()):
        rows[c] = [row, len(got)]
        for i, f in enumerate(got):
            out.paste(f, (i * side + dx[c], row * side + (side - f.height) // 2))
    OUT.mkdir(parents=True, exist_ok=True)
    out.save(OUT / (name + ".png"), optimize=True)
    (OUT / (name + ".json")).write_text(json.dumps({"cell": side, "foot": list(foot), "rows": rows}), encoding="utf-8", newline="\n")
    print(name, out.size, "foot", foot, rows)


if __name__ == "__main__":
    for animal in TONE:
        for name, coat in COATS.get(animal, {animal: plain}).items():
            sheet(animal, name, coat)
