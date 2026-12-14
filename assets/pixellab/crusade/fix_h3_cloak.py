"""Round 4: H3 crouch-shoot (NE files 06-08) read as a white blob. Give the white hood/cloak mass a dark cloak edge (1 px, where it meets
air or outline on any 4-side) and a grey lower fold, so the crouch has a silhouette at zoom 1. Originals in the round4 archive."""
from PIL import Image
D = "assets/pixellab/crusade/h3_crossbowman/shoot/north-east_%s.png"
EDGE = (84, 72, 82, 255); FOLD = (186, 180, 190, 255)
for n in ("06", "07", "08"):
    im = Image.open(D % n).convert("RGBA"); px = im.load(); w, h = im.size
    lum = lambda p: (p[0] + p[1] + p[2]) / 3
    W = {(x, y) for y in range(h) for x in range(w) if px[x, y][3] and lum(px[x, y]) >= 200 and abs(px[x, y][0]-px[x, y][2]) < 20}
    ys = sorted({y for _, y in W}); bot = ys[-1]
    edge = [(x, y) for x, y in W if any(not (0 <= x+dx < w and 0 <= y+dy < h) or not px[x+dx, y+dy][3] or lum(px[x+dx, y+dy]) < 110 for dx, dy in ((-1,0),(1,0),(0,1)))]
    top = ys[0]
    for x, y in W:
        if y >= bot - 2 and (x, y) not in edge and y >= top + 6: px[x, y] = FOLD
    for x, y in edge:
        if y >= top + 6: px[x, y] = EDGE
    im.save(D % n)
