"""The stone bridge's paving, whose slabs were blotched with orange, in one stone: each orange pixel keeps its light and takes the colour of the plain
slabs. Works on the committed art, once. Run from the project's folder: python tools/dev/fx_sheets/calm_bridge.py"""
import glob
import colorsys
from PIL import Image

STONE_HUE, STONE_SAT = 0.085, 0.20

for path in sorted(glob.glob("assets/pixellab/buildings/bridge_stone/*.png")):
    im = Image.open(path).convert("RGBA")
    px = im.load()
    n = 0
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 128:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if 0.03 < h < 0.15 and s > 0.30 and v > 0.28:
                light = 0.299 * r + 0.587 * g + 0.114 * b
                sat = STONE_SAT + (s - 0.30) * 0.18  # a little of the old warmth stays
                q = colorsys.hsv_to_rgb(STONE_HUE, sat, 1.0)
                k = light / (0.299 * q[0] + 0.587 * q[1] + 0.114 * q[2])
                px[x, y] = tuple(min(255, round(c * k)) for c in q) + (a,)
                n += 1
    im.save(path)
    print(path, n)
