"""Pull every Halcyon unit onto white + gold: red/crimson/maroon hues -> the footman's gold ramp (3 shades by brightness),
blue hues -> silver grey. Whites, steel greys, browns and skin stay. Originals are copied to _orig_halcyon/ first.
Run from the project root: python assets/pixellab/crusade/remap_halcyon.py [unit ...]   (default: all H character dirs)"""
import colorsys, glob, os, shutil, sys
from PIL import Image
C = "assets/pixellab/crusade/"
UNITS = sys.argv[1:] or ["h1_footman", "h2_pikeman", "h3_crossbowman", "h5_flagellant", "h6_warpriest", "h7_standard", "h9_champion"]

def gold_ramp():
    ref = Image.open(C + "h1_footman/rot_south.png").convert("RGBA"); cs = []
    for r, g, b, a in ref.getdata():
        if a:
            h, s, v = colorsys.rgb_to_hsv(r/255, g/255, b/255)
            if 30 <= h*360 <= 55 and s > 0.55 and v > 0.5: cs.append((v, (r, g, b)))
    cs.sort(); top = cs[-1][1] if cs else (235, 175, 40)
    return [top, tuple(int(c*.72) for c in top), tuple(int(c*.5) for c in top)]
GOLD = gold_ramp()

def fix(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r/255, g/255, b/255); hd = h*360
    if (hd >= 345 or hd <= 12) and s > 0.45 and v > 0.25:
        return GOLD[0] if v > 0.7 else (GOLD[1] if v > 0.45 else GOLD[2])
    if 190 <= hd <= 260 and s > 0.3 and v > 0.2:
        k = 235 if v > 0.7 else (175 if v > 0.45 else 115)
        return (k, k, k + 8)
    return None

if __name__ == "__main__":
    for u in UNITS:
        if not os.path.isdir(C + "_orig_halcyon/" + u): shutil.copytree(C + u, C + "_orig_halcyon/" + u)
        n = 0
        for p in glob.glob(C + u + "/**/*.png", recursive=True):
            im = Image.open(p).convert("RGBA"); px = im.load(); ch = False
            for y in range(im.height):
                for x in range(im.width):
                    r, g, b, a = px[x, y]
                    if a:
                        o = fix(r, g, b)
                        if o: px[x, y] = o + (a,); ch = True
            if ch: im.save(p); n += 1
        print(u, n, "files remapped; gold ramp", GOLD)
