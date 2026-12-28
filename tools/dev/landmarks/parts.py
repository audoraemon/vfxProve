"""What the landmarks keep from their old art: fires, flags, banners, the gate's doors, the grass at the wall's foot.

They are lifted from the art as it was at OLD_AT (git), so landmarks.py can be run again after it has written the new pictures.
"""
import io, subprocess
from functools import lru_cache

import numpy as np
from PIL import Image
from scipy import ndimage as nd

from mason import WOOD, rnd

OLD_AT = "85a74ce79"
HOME = "assets/pixellab/buildings/"
INK, IRON_, RIM = (30, 25, 35, 255), (44, 40, 50, 255), (92, 86, 92, 255)
BASKET = [(-4, 0, 9), (-4, 1, 9), (-3, 2, 7), (-2, 3, 5)]
GREENS = [(40, 58, 30), (58, 84, 36), (84, 116, 44), (118, 150, 58)]


@lru_cache(None)
def old(name, still="intact"):
    raw = subprocess.run(["git", "show", f"{OLD_AT}:{HOME}{name}/{still}.png"], capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(raw)).convert("RGBA")


def frame(name, still, col, size):
    return old(name, still).crop((col * size[0], 0, (col + 1) * size[0], size[1]))


def lift(im, box, kind):
    """The fire, the flag or a banner inside `box`: only its own colours, the rest clear."""
    a = np.asarray(im.crop(box)).astype(int); r, g, b = a[..., 0], a[..., 1], a[..., 2]; top = a[..., :3].max(-1)
    on = a[..., 3] > 0
    blue = on & (b > r + 40) & (b > 110)
    if kind == "fire":
        on &= (r > 200) & (r - b > 90) | (r > 240) & (g > 215) & (b < 205)
    elif kind == "flag":
        pole = np.zeros_like(on); pole[:, :3] = True
        on &= blue | pole & (top < 60) | pole & (r > g + 25) & (r < 180) & (g < 130)
    else:                                                           # each row from its first to its last blue, with its dark edge
        lab, n = nd.label(nd.binary_dilation(blue, iterations=1))
        if n:
            blue &= lab == 1 + np.argmax(nd.sum(blue, lab, range(1, n + 1)))
        body = np.zeros_like(on)
        rows = [y for y in range(blue.shape[0]) if blue[y].any()]
        for y in rows:                                              # a pale emblem may cut a row: it is as wide as its neighbours
            near = blue[max(y - 3, rows[0]):y + 4] if y < rows[-1] - 5 else blue[y:y + 1]
            xs = np.nonzero(near.any(0))[0]
            body[y, xs.min():xs.max() + 1] = True
        edge = nd.binary_dilation(body, iterations=1) & ~body
        rod = np.zeros_like(on); ys = np.nonzero(body.any(1))[0]
        if len(ys):
            rod[max(ys.min() - 4, 0):ys.min() + 5] = True
        on &= body | rod & (r > 110) & (r - b > 55) & (r < 225)
        a = a.copy(); a[edge & ~on] = INK; on |= edge
    out = a.copy(); out[~on] = 0
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def put(im, piece, x, y):
    """Lay `piece` on `im` with its corner at (x, y), which may lie outside."""
    x0, y0 = max(x, 0), max(y, 0)
    if x0 - x < piece.width and y0 - y < piece.height:
        im.alpha_composite(piece.crop((x0 - x, y0 - y, piece.width, piece.height)), (x0, y0))


def basket(im, sx, sy, flame, legs=0):
    """An iron fire basket with its rim at (sx, sy), on three legs, and the fire in it (None: burnt out)."""
    for q in range(legs):
        for dx in (-3, 0, 3):
            im.putpixel((sx + dx + (0 if dx == 0 else (1 if dx > 0 else -1) * (q > legs - 3)), sy + 4 + q), (34, 30, 40, 255))
    for dx, dy, n in BASKET:
        for q in range(n):
            im.putpixel((sx + dx + q, sy + dy), IRON_ if dy else RIM if 0 < q < n - 1 else INK)
    if flame is not None:
        put(im, flame, sx - flame.width // 2, sy - flame.height + 3)


def torch(im, sx, sy, flame):
    for q in range(7):
        im.putpixel((sx, sy + q), (52, 35, 28, 255)); im.putpixel((sx + 1, sy + q), (30, 21, 20, 255))
    im.putpixel((sx - 1, sy), INK); im.putpixel((sx + 2, sy), INK)
    if flame is not None:
        put(im, flame, sx - flame.width // 2 + 1, sy - flame.height + 1)


def tufts(im, anchor, left, right, seed, thick=0.55):
    """Grass at the foot, along both ground lines."""
    a = im.load(); w, h = im.size
    for side, n in ((-1, int(left * 32)), (1, int(right * 32))):
        for d in range(0, n + 3):
            if rnd(seed, side, d // 7, 1) > thick:
                continue
            x, y = int(anchor[0] + side * d - (side < 0)), int(anchor[1] - d / 2 + 1)
            for q in range(1 + int(rnd(seed, side, d, 2) * 4.5)):
                if 0 <= x < w and 0 <= y - q < h:
                    a[x, y - q] = GREENS[min(3, int(q * 0.8 + rnd(seed, side, d, 3) * 1.6))] + (255,)


def planks(im, info):
    a = im.load()
    for y, x in zip(*np.nonzero(info["hit"] & (info["mat"] == WOOD))):
        z = info["K"][y, x]
        k = 0.45 if z in (5, 6, 15) and x % 3 else 0.62 if x % 3 == 0 else 1.0
        a[int(x), int(y)] = (int(132 * k), int(88 * k), int(54 * k), 255)


def green(im):
    """The bushes and grass of the old wall."""
    a = np.asarray(im).astype(int); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    leaf = (a[..., 3] > 0) & (g > r + 4) & (g > b * 1.25)
    leaf = nd.binary_opening(leaf, iterations=1) | leaf & (nd.uniform_filter(leaf.astype(float), 5) > 0.3)
    dark = nd.binary_closing(leaf, iterations=2) & (a[..., 3] > 0) & (a[..., :3].max(-1) < 80)
    out = a.copy(); out[~(leaf | dark)] = 0
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def grate(im, x0, x1, y0, y1):
    """A portcullis over the dark of an arch."""
    a = im.load()
    for x in range(x0, x1):
        for y in range(y0, y1):
            r, g, b, al = a[x, y]
            if al and max(r, g, b) < 46 and ((x - x0) % 3 == 1 or int(y - (x - x0) * 0.5) % 5 == 0):
                a[x, y] = (74, 70, 84, 255)
