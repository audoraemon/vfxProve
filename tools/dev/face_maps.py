"""Face maps for the building sprites: which way each pixel's surface faces, so a light can brighten the walls turned to it.

usage: python tools/dev/face_maps.py [--sheet=out.png] [set ...]     (no set: every set in the manifest)

Writes assets/pixellab/faces/<set>.png beside the sprite's own pixels:
  R, G  the normal's ground x and y (0..1 for -1..1), B its height part (0..1), relief from the art's own light and dark
  A     the kind of surface: 255 left wall (+y), 230 right wall (+x), 205 roof or top, 180 round (a tree), 0 clear
A wall is left or right of the front corner. A roof is told by its colour above the walls, and leans over the building's long
side; a tree's crown is a ball.
"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

from small_decor.sunlit_cathedral import right_faces

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
SETS = os.path.join(ROOT, "assets", "pixellab", "buildings")
OUT = os.path.join(ROOT, "assets", "pixellab", "faces")
RIGHT = np.array([0.707, -0.707, 0.0])
UP = np.array([-0.354, -0.354, 0.866])
VIEW = np.array([0.612, 0.612, 0.5])
RELIEF = 2.2
# set: (wall height in px at the front corner, roof: "flat", "L" leans over the left wall, "R" over the right wall)
TOPS = {"bridge_stone": (17, "flat"), "cottage_red": (24, "R"), "cottage_blue": (26, "R")}
# The front slope of a thatched roof, corner by corner in the sprite's own pixels: thatch has the colour of the timber and the plaster under it.
THATCH = {"gpt_hut": [(26, 5), (56, 20), (45, 44), (9, 31)], "gpt_farmhouse": [(24, 5), (84, 35), (71, 65), (6, 34)]}
# Pieces that lie on the ground behind a low front this many px high: no walls, so the sun does not split them down the middle.
GROUND = {"field_": 3, "dock": 3, "gpt_graveyard": 14, "gpt_pens": 9}
MODELLED = ("citadel_", "town_tower", "town_gate", "town_wall", "town_postern")   # tools/dev/landmarks makes theirs from the model
# Redrawn on their old outline and corners (2027-01-01) in colours roofish() does not know: the old art's map still fits, a new one loses the roof.
KEPT = ("barn", "watermill", "windmill")
SIDES = {"cathedral": right_faces}            # no one front corner: which pixels face right
ROUND = ("tree_", "oak_", "gpt_oak", "gpt_tree", "stall_", "fountain", "well", "torch_post", "lamp_post", "street_lamp_", "gpt_orchard", "gpt_vineyard",
         "gpt_icehouse", "gpt_charcoal")


def load(name):
    return np.asarray(Image.open(os.path.join(SETS, name, "intact.png")).convert("RGBA")).astype(float) / 255.0


def base_line(m, x, ax, ay):
    """The ground line's y under each column: up from the front corner along both sides."""
    d = x - ax
    fx, fy = m["footprint"]
    left = np.clip(-d, 0, 32 * fx) * 0.5
    right = np.clip(d, 0, 32 * fy) * 0.5
    return ay - np.where(d < 0, left, right)


def anchor_of(m, w, h):
    if "anchor" in m:
        return float(m["anchor"][0]), float(m["anchor"][1])
    fx, fy = m["footprint"]
    return round(w * 0.5 + (fx - fy) * 16.0), h - 10.0


def roofish(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    red = (r >= g) & (g < r * 0.47) & (sat > 0.5) & (mx > 0.25)
    slate = (b > r * 1.12) & (b >= g) & (mx > 0.2)
    return red | slate


def face_map(name, m):
    im = load(name)
    h, w = im.shape[:2]
    a = im[..., 3] > 0.5
    ax, ay = anchor_of(m, w, h)
    yy, xx = np.mgrid[0:h, 0:w].astype(float) + 0.5
    lum = im[..., :3] @ np.array([0.299, 0.587, 0.114])
    n = np.zeros((h, w, 3))
    kind = np.zeros((h, w), np.uint8)
    if name.startswith(ROUND):
        ys, xs = np.nonzero(a)
        body = ys < ys.max() - (ys.max() - ys.min()) * 0.18
        cx, cy = xs[body].mean(), ys[body].mean()
        rx, ry = max(np.ptp(xs[body]) / 2, 1), max(np.ptp(ys[body]) / 2, 1)
        sx, sy = np.clip((xx - cx) / rx, -1, 1), np.clip((cy - yy) / ry, -1, 1)
        sz = np.sqrt(np.maximum(1 - sx ** 2 - sy ** 2, 0.05))
        n = sx[..., None] * RIGHT + sy[..., None] * UP + sz[..., None] * VIEW
        kind[a] = 180
    else:
        rise = base_line(m, xx, ax, ay) - yy
        fx, fy = m["footprint"]
        wall, roof = TOPS.get(name, (float(m.get("height", 24)), "L" if fx >= fy else "R"))
        left = xx < ax
        if name in SIDES:
            left = ~SIDES[name](h, w)
        n[left] = (0, 1, 0)
        n[~left] = (1, 0, 0)
        kind[a & left], kind[a & ~left] = 255, 230
        if roof == "flat":
            top = a & (rise > wall)
            # A crenel's own front stays a wall: only what is lighter than round it is a top.
            soft = nd.gaussian_filter(np.where(a, lum, 0), 3) / np.maximum(nd.gaussian_filter(a.astype(float), 3), 1e-3)
            if name != "bridge_stone":
                top &= (lum > soft - 0.02) | (rise > wall + 14)
            lean = (0, 0, 1)
        else:
            hue = roofish(im[..., :3])
            if name in SIDES:   # copper
                hue |= (im[..., 1] > im[..., 0] + 0.03) & (im[..., 2] > im[..., 0] + 0.02)
            top = nd.binary_closing(a & hue & (rise > wall * 0.45), iterations=1 if name in SIDES else 3) & a
            lab, k = nd.label(top)
            if k:
                sizes = nd.sum(top, lab, range(1, k + 1))
                top = np.isin(lab, 1 + np.nonzero(sizes >= max(sizes.max() * 0.12, 30))[0])
            if name in THATCH:
                sheet = Image.new("L", (w, h))
                ImageDraw.Draw(sheet).polygon(THATCH[name], fill=255)
                rgb = im[..., :3]
                straw = rgb.max(-1) - rgb.min(-1) > 0.16 * rgb.max(-1) + 0.02     # (not the chimney's stone)
                top |= a & (np.asarray(sheet) > 0) & nd.binary_closing(straw, iterations=2)
            lean = (0, 0.66, 0.75) if roof == "L" else (0.66, 0, 0.75)
        low = next((v for k, v in GROUND.items() if name.startswith(k)), 0)
        if low:
            lies = a & (rise > low) & ~top
            n[lies] = (0, 0, 1)
            kind[lies] = 205
        n[top] = lean
        kind[top] = 205
    fill = np.where(a, lum, nd.gaussian_filter(np.where(a, lum, 0), 2) / np.maximum(nd.gaussian_filter(a.astype(float), 2), 1e-3))
    soft = nd.gaussian_filter(fill, 0.5)
    dx, dy = nd.sobel(soft, 1) / 8, -nd.sobel(soft, 0) / 8
    n = n - RELIEF * (dx[..., None] * RIGHT + dy[..., None] * UP)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    out = np.dstack([n[..., 0] * 0.5 + 0.5, n[..., 1] * 0.5 + 0.5, np.clip(n[..., 2], 0, 1)])
    return np.dstack([(np.clip(out, 0, 1) * 255).round().astype(np.uint8), np.where(a, kind, 0).astype(np.uint8)])


def main():
    args = [s for s in sys.argv[1:] if not s.startswith("--")]
    sheet = next((s[8:] for s in sys.argv[1:] if s.startswith("--sheet=")), "")
    man = json.load(open(os.path.join(SETS, "manifest.json"), encoding="utf8"))
    os.makedirs(OUT, exist_ok=True)
    done = []
    for name in args or sorted(man):
        if name.startswith(MODELLED) or (name in KEPT and not args) or not os.path.exists(os.path.join(SETS, name, "intact.png")):
            continue
        Image.fromarray(face_map(name, man[name]), "RGBA").save(os.path.join(OUT, name + ".png"))
        done.append(name)
    print(len(done), "face maps")
    if sheet:
        s = Image.new("RGB", (1900, 1500), (40, 40, 44)); x = y = 8; rh = 0
        for name in done:
            f = Image.open(os.path.join(OUT, name + ".png")); f.putalpha(f.getchannel("A").point(lambda v: 255 if v else 0))
            for im in (Image.open(os.path.join(SETS, name, "intact.png")).convert("RGBA"), f):
                im = im.resize((im.width * 2, im.height * 2), 0)
                if x + im.width > 1890:
                    x = 8; y += rh + 6; rh = 0
                s.paste(im, (x, y), im); x += im.width + 4; rh = max(rh, im.height)
        s.save(sheet)


main()
