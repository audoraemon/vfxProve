"""Round 4: H1 SE swing: the left torso and legs go solid black. A black pixel is an outline only if one of its 4 neighbours is empty;
interior blacks are recoloured: the torso band (helmet top +5..+12) to chainmail grey, below it (legs) to a dark breeches tone,
so the body keeps its shape. Originals in the round4 archive."""
import glob
from PIL import Image
C = "assets/pixellab/crusade/h1_footman/"
MAIL = (150, 152, 162, 255); LEGS = (62, 58, 66, 255)
for p in sorted(glob.glob(C + "swing/south-east_0[1-8].png")):
    im = Image.open(p).convert("RGBA"); px = im.load(); w, h = im.size
    top = next(y for y in range(h) if any(px[x, y][3] and 100 <= sum(px[x, y][:3]) / 3 <= 190 and abs(px[x, y][0]-px[x, y][2]) < 25 for x in range(w)))
    src = im.copy(); sp = src.load()
    blk = lambda x, y: 0 <= x < w and 0 <= y < h and sp[x, y][3] and sum(sp[x, y][:3]) < 120
    for y in range(top + 5, h):
        for x in range(w):
            if not blk(x, y): continue
            if all(0 <= x+dx < w and 0 <= y+dy < h and sp[x+dx, y+dy][3] for dx, dy in ((-1,0),(1,0),(0,-1),(0,1))):
                px[x, y] = MAIL if y <= top + 12 else LEGS
    im.save(p)

# the sword: a 1 px white line reads poorly at zoom 1; give every thin white blade pixel a steel-grey pixel beneath it (2 px blade).
N8 = [(-1,-1),(0,-1),(1,-1),(-1,0),(1,0),(-1,1),(0,1),(1,1)]
STEEL = (150, 156, 168, 255)
for p in sorted(glob.glob(C + "swing/*_0[1-8].png")):
    im = Image.open(p).convert("RGBA"); px = im.load(); w, h = im.size
    thin = [(x, y) for y in range(h) for x in range(w) if px[x, y][3] and min(px[x, y][:3]) >= 225
            and sum(1 for dx, dy in N8 if 0 <= x+dx < w and 0 <= y+dy < h and px[x+dx, y+dy][3]) <= 3]
    for x, y in thin:
        if y + 1 < h and not px[x, y + 1][3]: px[x, y + 1] = STEEL
    im.save(p)
