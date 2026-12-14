"""Remap the host's muted greens (hue 58-170 deg) to flat saturated key green #3cff3c (3 shades) in every frame of the F units.
Originals are copied to _orig_green/ first. Run from the project root: python assets/pixellab/crusade/remap_green.py"""
import colorsys, glob, os, shutil
from PIL import Image
C = "assets/pixellab/crusade/"
for u in ["f1_spearman", "f2_archer", "f3_brawler", "f4_veteran", "f5_prophet"]:
    if not os.path.isdir(C + "_orig_green/" + u):
        shutil.copytree(C + u, C + "_orig_green/" + u)
    n = 0
    for p in glob.glob(C + u + "/**/*.png", recursive=True):
        im = Image.open(p).convert("RGBA"); px = im.load(); ch = False
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if a == 0: continue
                h, s, v = colorsys.rgb_to_hsv(r/255, g/255, b/255)
                if 58 <= h*360 <= 170 and s > 0.2 and v > 0.2 and g >= r and g >= b:
                    px[x, y] = (60, 255, 60, a) if v > 0.6 else ((40, 200, 40, a) if v > 0.4 else (25, 140, 25, a)); ch = True
        if ch: im.save(p); n += 1
    print(u, n, "files remapped")
