"""H3 crossbowman: paint a 3x3 gold sun-cross (plus shape, footman gold) on the chest of every south-east frame where white chest shows.
Chest centre = hood top row +7, hood left +2 (measured on the SE rotation). Originals in _orig_round3/."""
import glob
from PIL import Image
GOLD = (229, 171, 55, 255)
C = "assets/pixellab/crusade/h3_crossbowman/"
lum = lambda p: 0.3*p[0] + 0.59*p[1] + 0.11*p[2]
done = skipped = 0
for p in sorted(glob.glob(C + "rot_south-east.png") + glob.glob(C + "*/south-east_*.png")):
    im = Image.open(p).convert("RGBA"); px = im.load(); w, h = im.size
    top = next((y for y in range(h) if any(px[x, y][3] for x in range(w))), None)
    left = next(x for x in range(w) if px[x, top][3])
    cx, cy = left + 2, top + 7
    pts = [(cx, cy), (cx-1, cy), (cx+1, cy), (cx, cy-1), (cx, cy+1)]
    ok = sum(1 for x, y in pts if 0 <= x < w and 0 <= y < h and px[x, y][3] and lum(px[x, y]) > 165)
    if ok >= 4:
        for x, y in pts: px[x, y] = GOLD
        im.save(p); done += 1
    else: skipped += 1
print("painted", done, "skipped", skipped)
