"""H1 swings: dark/grey pixels in the tabard band (helmet top +5..+11 rows) -> the footman's idle tabard whites. Originals in _orig_round3/."""
import glob
from PIL import Image
C = "assets/pixellab/crusade/h1_footman/"
for p in sorted(glob.glob(C + "swing/*.png")):
    im = Image.open(p).convert("RGBA"); px = im.load(); w, h = im.size
    top = None
    for y in range(h):
        n = sum(1 for x in range(w) if px[x, y][3] and abs(px[x, y][0]-px[x, y][2]) < 25 and 125 <= 0.3*px[x, y][0]+0.59*px[x, y][1]+0.11*px[x, y][2] <= 170)
        if n >= 3: top = y; break
    if top is None: print("no helmet", p); continue
    for y in range(top + 5, top + 12):
        for x in range(w):
            r, g, b, a = px[x, y]
            if not a or abs(r-b) > 25 or abs(g-b) > 25: continue
            l = 0.3*r + 0.59*g + 0.11*b
            if 35 <= l <= 135: px[x, y] = ((242,)*3 if l > 65 else (227,)*3) + (a,)
    im.save(p)
