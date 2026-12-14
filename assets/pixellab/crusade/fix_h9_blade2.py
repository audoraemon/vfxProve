"""Round 4: H9 greatsword blade thick enough at zoom 1. In the SE swing frames where the blade trails down-left as a 1-2 px white line
(files 04, 05), widen it: each white blade pixel left of the body (x<=13, y>=22) gets a steel-grey pixel under it and a black outline under that.
Originals in the round4 archive."""
from PIL import Image
D = "assets/pixellab/crusade/h9_champion/swing/south-east_%s.png"
STEEL = (150, 156, 168, 255); BLACK = (20, 20, 28, 255)
for n in ("04", "05"):
    im = Image.open(D % n).convert("RGBA"); px = im.load(); w, h = im.size
    blade = [(x, y) for y in range(22, h) for x in range(0, 14) if px[x, y][3] and min(px[x, y][:3]) >= 225]
    for x, y in blade:
        for dy, col in ((1, STEEL), (2, BLACK)):
            if not px[x, y + dy][3] if y + dy < h else False: px[x, y + dy] = col
    # a black outline on the free left of the first blade pixel of each row
    for x, y in blade:
        if x > 0 and not px[x - 1, y][3]: px[x - 1, y] = BLACK
    im.save(D % n)
