"""Mends the ruins that were cut off at the left edge of their picture (the townhouses' and the barn's, and the last frames of the townhouses'
collapse): the straight cut becomes the broken end of a wall and its rubble. Run once; running it again changes nothing.

    python tools/dev/mend_ruins.py [preview.png]      (with a preview: writes only that)
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = "assets/pixellab/buildings/%s/%s.png"
DARK = (22, 14, 14, 255)
# How far in the broken end stands, from the top of the cut down: [pixels, rows]. The shard of wall leans in, its timber sticks out, the
# plaster has fallen from under it, and the heap runs out over the ground.
BREAK = [[6, 2], [5, 2], [4, 3], [5, 2], [3, 4], [2, 3], [4, 2], [5, 3], [3, 3], [2, 4], [1, 2], [3, 3], [2, 3], [4, 2], [3, 3], [1, 4], [2, 3], [3, 4], [5, 9]]


def mend(px: np.ndarray) -> bool:
    solid = px[..., 3] > 128
    if not solid.any():
        return False
    left = int(np.where(solid.any(axis=0))[0][0])
    cut = np.where(solid[:, left])[0]
    if len(cut) < 18:
        return False
    px = px[:, left:]
    y = int(cut.min())
    prev = None
    for step, rows in BREAK:
        for _ in range(rows):
            if y >= px.shape[0] or y > cut.max():
                return True
            px[y, :step] = 0
            if px[y, step, 3] > 128:
                px[y, step] = DARK
            # The outline closes where the end steps in or out.
            if prev is not None and prev != step:
                lo, hi = min(prev, step), max(prev, step)
                row = y if step < prev else y - 1
                for x in range(lo, hi):
                    if px[row, x, 3] > 128:
                        px[row, x] = DARK
            prev = step
            y += 1
    return True


def tidy(px: np.ndarray) -> None:
    """Takes away the crumbs of one to three pixels that the mending left alone near the cut."""
    parts, n = ndimage.label(px[..., 3] > 128, structure=np.ones((3, 3)))
    for k in range(1, n + 1):
        spot = parts == k
        if spot.sum() < 4 and np.where(spot)[1].max() < 14:
            px[spot] = 0


def main() -> None:
    shown = []
    for name, pic, wide in [("townhouse_a", "ruins", 96), ("townhouse_b", "ruins", 96), ("barn", "ruins", 108), ("townhouse_a", "collapse", 96),
                            ("townhouse_b", "collapse", 96)]:
        path = ROOT % (name, pic)
        px = np.array(Image.open(path).convert("RGBA"))
        n = 0
        for x in range(0, px.shape[1], wide):
            if mend(px[:, x:x + wide]):
                tidy(px[:, x:x + wide])
                n += 1
        print(name, pic, "frames mended:", n)
        shown.append(Image.fromarray(px))
        if len(sys.argv) < 2 and n:
            shown[-1].save(path, optimize=True)
    if len(sys.argv) > 1:
        sheet = Image.new("RGB", (1300, 1080), (96, 120, 90))
        for i, im in enumerate(shown[:3]):
            z = im.resize((im.width * 4, im.height * 4), 0)
            sheet.paste(z, (4 + i * 432, 0), z)
        for i, im in enumerate(shown[3:]):
            z = im.crop((im.width - 96 * 6, 0, im.width, im.height)).resize((96 * 6 * 2, 208), 0)
            sheet.paste(z, (4, 440 + i * 220), z)
        sheet.save(sys.argv[1])


main()
