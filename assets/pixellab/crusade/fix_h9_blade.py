"""H9 champion: the greatsword is a 1 px black line. Find thin dark line components (every pixel has <=2 opaque 8-neighbours, run of 5+)
and redraw them as a 2 px steel-grey blade with a 1 px white edge on the lit (upper/left) side; delete small detached specks
(the floor-line artifact). Originals in _orig_round3/."""
import glob
from PIL import Image
STEEL = (150, 156, 168, 255); EDGE = (240, 242, 248, 255)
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
for p in sorted(glob.glob("assets/pixellab/crusade/h9_champion/**/*.png", recursive=True)):
    if "/rot_" in p.replace("\\", "/") and not p.endswith("south-east.png") and not p.endswith("north-east.png"): pass
    im = Image.open(p).convert("RGBA"); px = im.load(); w, h = im.size
    op = {(x, y) for y in range(h) for x in range(w) if px[x, y][3]}
    big = max(comps(op), key=len, default=[])
    for c in comps(op):
        if c is not big and len(c) < 7:
            for x, y in c: px[x, y] = (0, 0, 0, 0)
            op -= set(c)
    thin = [(x, y) for x, y in op if sum(px[x, y][:3]) < 60 and sum(1 for dx, dy in N8 if (x+dx, y+dy) in op) <= 3]
    for c in comps(thin):
        if len(c) < 4: continue
        xs = [a for a, _ in c]; ys = [b for _, b in c]
        horiz = (max(xs) - min(xs)) > (max(ys) - min(ys))
        dx, dy = (0, 1) if horiz else (1, 0)
        for x, y in c:
            px[x, y] = STEEL
            for (sx, sy, col) in ((x+dx, y+dy, STEEL), (x-dx, y-dy, EDGE)):
                if 0 <= sx < w and 0 <= sy < h and not px[sx, sy][3]: px[sx, sy] = col
    im.save(p)
