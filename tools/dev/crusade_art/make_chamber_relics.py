"""Crusade War 2 (Task 9): the six Champion relics at the Chamber painting's own pixel density.

The art lane paints each relic 32 x 32 (assets/pixellab/crusade/cw2/relics/). The Chamber room is drawn 2 screen pixels per room unit, so a
32-unit relic would be twice as fine as the painting round it and 64 units wide; the niche holds 16-unit pieces. This reduces each relic (cropped to what is painted) to
16 x 16 (box average, alpha cut at one half so the edge stays crisp, a one-pixel dark outline restored where the reduction softened it)
and writes assets/chamber/life/relic_<id>.png, which ChamberLife.RELIC_SHELF places. Run from the repo root: python tools/dev/crusade_art/make_chamber_relics.py
"""
from PIL import Image

IDS = ["aurelian", "benedict", "cassian", "eudora", "florian", "gratia"]
OUTLINE = (28, 17, 34, 255)  # the painting's darkest stone, as the relics' own black outline reads against the niche


def reduce_one(src):
    im = Image.open(src).convert("RGBA")
    # The relic fills its cell: crop to what is painted, then fit the longer side to 16 and centre it (bottom-aligned, so a relic stands on its shelf).
    im = im.crop(im.getbbox())
    k = 16.0 / max(im.size)
    w, h = max(1, round(im.width * k)), max(1, round(im.height * k))
    im = im.resize((w, h), Image.BOX)
    small = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    small.alpha_composite(im, ((16 - w) // 2, 16 - h))
    px = small.load()
    for y in range(16):
        for x in range(16):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
            else:
                px[x, y] = (r, g, b, 255)
    # An edge pixel (opaque, touching a clear one) that came out light is darkened to the outline, so the silhouette keeps its line.
    edge = []
    for y in range(16):
        for x in range(16):
            if px[x, y][3] == 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or ny < 0 or nx > 15 or ny > 15 or px[nx, ny][3] == 0:
                    edge.append((x, y))
                    break
    for x, y in edge:
        r, g, b, a = px[x, y]
        lum = 0.3 * r + 0.59 * g + 0.11 * b
        if lum > 90:
            px[x, y] = tuple(int(c * 0.45) for c in (r, g, b)) + (255,)
    return small


if __name__ == "__main__":
    for i in IDS:
        reduce_one("assets/pixellab/crusade/cw2/relics/relic_%s.png" % i).save("assets/chamber/life/relic_%s.png" % i)
        print("relic_%s" % i)
