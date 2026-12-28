"""The cathedral's orange brick turned to pale limestone (2026-12-28; the user chose it over grey and honey stone).

usage: python tools/dev/small_decor/stone_cathedral.py     (from the project root; needs PIL)
Rewrites the three states in assets/pixellab/buildings/cathedral. Copper roofs, glass, iron and the dark outlines keep their
colours; the walls keep their own light and shade, with a damp, mossy foot. A state that is stone already is left alone.
"""
import colorsys
from pathlib import Path

from PIL import Image

HOME = Path("assets/pixellab/buildings/cathedral")
HUE, SATURATION, SPREAD, LIFT = 0.105, 0.20, 1.10, 0.04


def brick(r, g, b):
    h, s, _v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return (h < 0.14 or h > 0.95) and s >= 0.18


def stone(im):
    out = im.copy()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = im.getpixel((x, y))
            if not a or not brick(r, g, b):
                continue
            v = max(r, g, b) / 255
            light = 0.5 + ((0.3 * r + 0.59 * g + 0.11 * b) / 255 - 0.42) * SPREAD + LIFT
            light = v * 0.9 if v < 0.24 else min(1.0, max(0.0, light))
            foot = max(0.0, min(1.0, (y - h * 0.62 + abs(x - w / 2) * 0.28) / 60))
            light *= 1 - 0.10 * foot
            c = colorsys.hsv_to_rgb(HUE, SATURATION * (1.25 - 0.5 * light), light)
            if foot > 0.45 and ((x * 73856093) ^ (y * 19349663)) % 97 < 9 and 0.25 < light < 0.75:
                c = (c[0] * 0.72, c[1] * 0.86, c[2] * 0.55)
            out.putpixel((x, y), tuple(round(k * 255) for k in c) + (a,))
    return out


def main():
    for state in ("intact", "damaged", "ruins"):
        path = HOME / f"{state}.png"
        im = Image.open(path).convert("RGBA")
        px = [p for p in im.get_flattened_data() if p[3]]
        if sum(p[0] - p[2] > 80 for p in px) < len(px) * 0.1:
            print(state, "is stone already")
            continue
        stone(im).save(path)
        print(state, "done")


if __name__ == "__main__":
    main()
