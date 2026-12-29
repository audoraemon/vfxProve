"""Packs the farm animals (PixelLab character downloads, unzipped) into one sheet each for Herds, and dyes their other coats.

Usage (from the project root):
  python tools/dev/make_farm_sheet.py --src DIR      (DIR/sheep and DIR/cow: the unzipped downloads)

Rows of square cells: 0 the still poses (south-east, north-east), 1 walk south-east, 2 walk north-east, 3 graze south-east,
4 graze north-east, 5 idle south-east, 6 lie south-east. The west-facing views are these mirrored in the game: at this size the
light on a round fleece does not give it away, as with the town's pets. Every frame stands on the ground line of the still pose.
A clip begins with the still pose it was made from; the walks leave it out, so that they go round without a hitch.
Writes assets/pixellab/farm/<name>.png and .png.json (cell, foot, frames) for each coat.
"""
import argparse
import colorsys
import glob
import json
import os

from PIL import Image

OUT = "assets/pixellab/farm"
ROWS = [("walk", "south-east", 1, 9), ("walk", "north-east", 1, 9), ("graze", "south-east", 0, 8), ("graze", "north-east", 0, 8),
        ("idle", "south-east", 0, 9), ("lie", "south-east", 0, 8)]
CLIP = {("cow", "idle"): "idle2"}
# Wool is not paper: the painted white is brought down to this much, so that the noon sun does not burn it out.
WOOL = 0.93


def foot_of(im):
    bb = im.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox()
    return (bb[0] + bb[2]) // 2, bb[3]


def clean(im, name):
    """Hard edges, and none of the odd pixels a clip slips in: a blue one on the muzzle, a white glint for an eye."""
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            px[x, y] = (r, g, b, 255)
    src = im.copy().load()
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = src[x, y]
            if not a:
                continue
            near = [src[x + i, y + j] for i, j in ((-1, 0), (1, 0), (0, -1), (0, 1))]
            dark = [n for n in near if n[3] and sum(n[:3]) < 330]
            if b > r + 18 or (name == "sheep" and sum(r_ for r_ in (r, g, b)) > 560 and len(dark) >= 3):
                pick = min(dark or near, key=lambda n: sum(n[:3]) if n[3] else 999)
                px[x, y] = pick if pick[3] else (r, g, b, a)
            elif r > 150 and g < 60:
                px[x, y] = (110, 70, 62, 255)
    return im


def dye(im, coat):
    """`coat`: (r, g, b, a) of one pixel -> its new colour."""
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            p = px[x, y]
            if p[3]:
                px[x, y] = tuple(max(0, min(255, int(round(c)))) for c in coat(*p[:3])) + (255,)
    return im


def _mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def _lum(r, g, b):
    return (r * 0.3 + g * 0.59 + b * 0.11) / 255.0


def wool(r, g, b):
    return (r * WOOL, g * WOOL * 0.985, b * WOOL * 0.95) if _lum(r, g, b) > 0.5 else (r, g, b)


def black_sheep(r, g, b):
    l = _lum(r, g, b)
    if l < 0.5:
        return (r * 0.92, g * 0.86, b * 0.82)
    return _mix((58, 46, 42), (112, 92, 80), min(1.0, max(0.0, (l - 0.5) / 0.44)))


def cream_sheep(r, g, b):
    l = _lum(r, g, b)
    if l > 0.5:
        return (r * 0.93, g * 0.88, b * 0.76)
    if l > 0.2:  # the face and the legs, pale
        return _mix((150, 116, 92), (214, 182, 152), min(1.0, (l - 0.2) / 0.22))
    return (r, g, b)


def _coat(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
    return s > 0.38 and v > 0.22, v


def black_cow(r, g, b):
    is_coat, v = _coat(r, g, b)
    return _mix((26, 22, 26), (84, 74, 78), min(1.0, v / 0.72)) if is_coat else (r * 0.97, g * 0.96, b * 0.94)


def tan_cow(r, g, b):
    is_coat, v = _coat(r, g, b)
    return _mix((86, 58, 38), (206, 162, 108), min(1.0, max(0.0, (v - 0.22) / 0.46))) if is_coat else (r * 0.96, g * 0.93, b * 0.86)


COATS = {"sheep": {"sheep_white": wool, "sheep_cream": cream_sheep, "sheep_black": black_sheep},
         "cow": {"cow_red": lambda r, g, b: (r * 0.95, g * 0.95, b * 0.93), "cow_black": black_cow, "cow_tan": tan_cow}}


def frames(src, name):
    root = glob.glob(os.path.join(src, name, "*", "rotations"))[0]
    out = [[Image.open(os.path.join(root, d + ".png")) for d in ("south-east", "north-east")]]
    for anim, d, a, b in ROWS:
        clip = CLIP.get((name, anim), anim)
        paths = sorted(glob.glob(os.path.join(src, name, "*", "animations", clip, d, "*.png")))
        out.append([Image.open(p) for p in paths[a:b]])
    return [[clean(im, name) for im in row] for row in out]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True)
    args = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    for name, coats in COATS.items():
        rows = frames(args.src, name)
        cell = rows[0][0].width
        foot = foot_of(rows[0][0])
        sheet = Image.new("RGBA", (max(len(r) for r in rows) * cell, len(rows) * cell))
        for y, row in enumerate(rows):
            for x, im in enumerate(row):
                f = foot_of(im)
                at = Image.new("RGBA", (cell, cell))
                at.paste(im, (foot[0] - f[0] if y == 0 else 0, foot[1] - f[1]))
                sheet.paste(at, (x * cell, y * cell))
        for coat, by in coats.items():
            path = os.path.join(OUT, coat + ".png")
            dye(sheet, by).save(path)
            with open(path + ".json", "w", encoding="utf-8", newline="\n") as f:
                json.dump({"cell": cell, "foot": list(foot), "frames": [len(r) for r in rows]}, f, indent=1)
            print("packed", path, sheet.size, foot, [len(r) for r in rows])


if __name__ == "__main__":
    main()
