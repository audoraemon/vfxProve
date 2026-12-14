"""F3 brawler chop: delete pale smear specks. (1) opaque components detached from the figure (<12 px); (2) pale pixels
(lum>150, low saturation) that touch no dark pixel (the hatchet blade keeps its dark edge). Originals in _orig_round3/."""
import glob
from PIL import Image
N8 = [(-1,-1),(0,-1),(1,-1),(-1,0),(1,0),(-1,1),(0,1),(1,1)]
def comps(cells):
    cells = set(cells); out = []
    while cells:
        s = cells.pop(); st = [s]; c = [s]
        while st:
            x, y = st.pop()
            for dx, dy in N8:
                q = (x+dx, y+dy)
                if q in cells: cells.remove(q); st.append(q); c.append(q)
        out.append(c)
    return out
pale = lambda p: p[3] and 0.3*p[0]+0.59*p[1]+0.11*p[2] > 150 and max(p[:3]) - min(p[:3]) < 40
for p in sorted(glob.glob("assets/pixellab/crusade/f3_brawler/swing/*.png")):
    im = Image.open(p).convert("RGBA"); px = im.load(); w, h = im.size
    op = {(x, y) for y in range(h) for x in range(w) if px[x, y][3]}
    cs = comps(op); big = max(cs, key=len)
    for c in cs:
        if c is not big and len(c) < 12:
            for x, y in c: px[x, y] = (0, 0, 0, 0)
    for y in range(h):
        for x in range(w):
            if pale(px[x, y]):
                dark = any(0 <= x+dx < w and 0 <= y+dy < h and px[x+dx, y+dy][3] and sum(px[x+dx, y+dy][:3]) < 150 for dx, dy in N8)
                if not dark: px[x, y] = (0, 0, 0, 0)
    im.save(p)
