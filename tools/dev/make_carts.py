"""The hand cart, the donkey cart and the donkey of the town's traffic (src/game/town/cart_traffic.gd).

  python -X utf8 tools/dev/make_carts.py --plan=DIR     the tracing sheets the carts were painted over
  python -X utf8 tools/dev/make_carts.py [--out=DIR]    the game's sheets from concepts/street/cart_hand.png, cart_donkey.png, cart_wreck.png and donkey/

A cart is painted turned four ways, loaded and empty. It is taken apart along the plan, for the donkey goes between the shafts and the man behind the handles:
the body in four pictures of a quarter of a spoke each (the spokes turn in the plane of the wheel, the tyre with its light stands still), and the far and the
near shaft for themselves. All in the people's finer pixels, four to three. Writes assets/pixellab/town_life/carts.png, the "carts" of its manifest.json, and
assets/pixellab/farm/donkey.png in the farm animals' own form (FarmStock): rows still, walk SE, walk NE, idle SE, idle NE.
docs/superpowers/specs/2027-01-01-lively-town.md. Then Godot --import."""
import glob
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "concepts" / "GPT")]
import blockout_kit as K  # noqa: E402
import make_farm_sheet as farm  # noqa: E402
import make_market as market  # noqa: E402
import make_street_things as things  # noqa: E402

# Ground units: the box's length and breadth, the wheel's radius, the shafts' length; its sides' height in pixels; the plan's enlargement on the sheet.
CARTS = {"hand": dict(L=0.40, B=0.25, R=0.125, H=4.5, P=0.24, front=-1, zoom=3, sheet="cart_hand"),
         "donkey": dict(L=0.52, B=0.32, R=0.16, H=5.5, P=0.34, front=1, zoom=2, sheet="cart_donkey")}
# As PeopleArt.Facing: the way it rolls.
WAYS = [("SE", "x", 1), ("SW", "y", 1), ("NE", "y", -1), ("NW", "x", -1)]
COLUMN = {"SE": 0, "SW": 1, "NE": 2, "NW": 3}     # on the painted sheet
SPOKES, TURNS = 8, 4
CELL, FOOT = (68, 48), (34, 35)
SAT, LUM = 0.54, 0.35
SHEETS = HERE.parents[1] / "concepts/street"
WRECKS = {"hand": ((0, 0), (1, 0), 9), "donkey": ((0, 1), (1, 1), 6)}  # quarters of cart_wreck.png, and sheet pixels to one drawn


def build(name, way, full, parts=("far", "body", "near")):
    """The block plan of one cart, or of some of its parts."""
    q = CARTS[name]
    L, B, R, H, P = q["L"], q["B"], q["R"], q["H"], q["P"]
    ax, sg = way
    c = K.Canvas(700, 700)

    def rect(u0, u1, v0, v1, z0, h, mat):
        u0, u1 = sorted((u0 * sg, u1 * sg))
        if ax == "x":
            c.box(u0, v0, u1 - u0, v1 - v0, z0, h, mat)
        else:
            c.box(v0, u0, v1 - v0, u1 - u0, z0, h, mat)

    def wheel(v):
        if ax == "x":
            c.hcyl("y", 0.0, v, hub, R, 0.035, "wood")
        else:
            c.hcyl("x", v, 0.0, hub, R, 0.035, "wood")

    hub = R * 32
    if "body" in parts:
        wheel(-B / 2 - 0.045)
        rect(-L / 2, L / 2, -B / 2, B / 2, hub - 0.5, 1.5, "wood")
        for v in (-B / 2, B / 2 - 0.03):
            rect(-L / 2, L / 2, v, v + 0.03, hub + 1, H, "wood")
        for u in (-L / 2, L / 2 - 0.03):
            rect(u, u + 0.03, -B / 2, B / 2, hub + 1, H, "wood")
    s = q["front"]
    for part, v in (("far", -B / 2 + 0.03), ("near", B / 2 - 0.06)):
        if part in parts:
            rect(s * L / 2, s * (L / 2 + P), v, v + 0.03, hub + 0.5, 1.5, "wood")
    if "body" in parts:
        if full:
            n = 3 if name == "donkey" else 2
            for i in range(n):
                u = (-L / 2 + L * (i + 0.5) / n) * sg
                for v in (-B / 4, B / 4):
                    x, y = (u, v) if ax == "x" else (v, u)
                    c.ellipsoid(x, y, hub + H - 1, L / n / 2, B / 4, 5, ("green", "red", "cloth")[(i + (v > 0)) % 3])
        wheel(B / 2 + 0.01)
    return c, hub


def outline(c):
    ys, xs = np.nonzero(c.ids > 0)
    return xs.min() - 1, ys.min() - 1, xs.max() + 2, ys.max() + 2


def place(c, zoom, col, row):
    x0, y0, x1, y1 = outline(c)
    return col * 384 + (384 - (x1 - x0) * zoom) // 2, row * 512 + (512 - (y1 - y0) * zoom) // 2


def plan(to):
    for name, q in CARTS.items():
        out = Image.new("RGB", (1536, 1024), (255, 0, 255))
        for way, ax, sg in WAYS:
            for row, full in enumerate((True, False)):
                c, _ = build(name, (ax, sg), full)
                b = np.asarray(c.image())
                im = Image.fromarray(np.where(b[..., 3:] > 0, b[..., :3], (255, 0, 255)).astype("uint8"))
                out.paste(im.resize((im.width * q["zoom"], im.height * q["zoom"]), 0), place(c, q["zoom"], COLUMN[way], row))
        out.save(Path(to) / ("block_%scart.png" % name))


def paint(name, way, full):
    """One painted cart about its ground point (under the middle of the axle), still in sheet pixels: colour, cover, whose part each pixel is, the wheel."""
    q = CARTS[name]
    _, ax, sg = next(w for w in WAYS if w[0] == way)
    c, hub = build(name, (ax, sg), full)
    x0, y0, x1, y1 = outline(c)
    z = q["zoom"]
    px, py = place(c, z, COLUMN[way], 0 if full else 1)
    a, cover = things.sheet(q["sheet"])
    cx, cy = COLUMN[way] * 384, 0 if full else 512
    m = cover[cy:cy + 512, cx:cx + 384]
    lab, n = nd.label(m > 0.5)
    size = nd.sum(m > 0.5, lab, range(1, n + 1))
    m = m * nd.binary_dilation(np.isin(lab, [k + 1 for k in range(n) if size[k] > 200]), iterations=2)
    ys, xs = np.nonzero(m > 0.5)
    w, h = (x1 - x0) * z, (y1 - y0) * z
    # The paint keeps the plan's size to the pixel; it is laid by its left side and its foot, for a load may stand higher than the plan's.
    left, foot = xs.min(), ys.max() + 1 - h
    print("  %s %s %s: strayed %d %d, %d wider" % (name, way, "full" if full else "empty", left + cx - px, foot + cy - py, xs.max() + 1 - xs.min() - w))
    step = z * 3  # four plan pixels to one of the world's, three quarters of which is one drawn
    g = c._scr((0.0, 0.0, 0.0))
    gx, gy = (g[0] - x0) * z, (g[1] - y0) * z
    W, HH = CELL[0] * step, CELL[1] * step
    my, mx = np.mgrid[0:HH, 0:W].astype(float)
    tx, ty = mx - FOOT[0] * step + gx, my - FOOT[1] * step + gy   # on the plan's picture
    sx, sy = tx + left, ty + foot
    part = a[cy:cy + 512, cx:cx + 384]
    cov = nd.map_coordinates(m, [sy, sx], order=1, mode="constant")
    rgb = np.stack([nd.map_coordinates(part[..., k] * m, [sy, sx], order=1, mode="constant") for k in range(3)], -1) / np.maximum(cov, 1e-3)[..., None]
    # Whose pixel it is: the plan with and without each shaft.
    kind = np.where(c.ids > 0, 1, 0)
    for k, other in ((2, ("body", "near")), (3, ("far", "body"))):
        less, _ = build(name, (ax, sg), full, other)
        kind[(c.ids > 0) & ((less.ids > 0) != (c.ids > 0))] = k
    idx = nd.distance_transform_edt(kind == 0, return_distances=False, return_indices=True)
    kind = kind[idx[0], idx[1]]
    pick = kind[np.clip((ty / z + y0).astype(int), 0, 699), np.clip((tx / z + x0).astype(int), 0, 699)]
    near = q["B"] / 2 + 0.045
    hubs = c._scr((0.0, near, hub) if ax == "x" else (near, 0.0, hub))
    along = c._scr((q["R"], near, hub) if ax == "x" else (near, q["R"], hub))
    wheel = dict(at=((hubs[0] - x0) * z - gx + FOOT[0] * step, (hubs[1] - y0) * z - gy + FOOT[1] * step),
                 a=((along[0] - hubs[0]) * z, (along[1] - hubs[1]) * z), b=q["R"] * K.G * K.H * z)
    # What shines through between the spokes is no paint, and tints the wood beside it.
    lit = np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]
    u = (mx - wheel["at"][0]) / wheel["a"][0]
    v = (my - wheel["at"][1] - u * wheel["a"][1]) / wheel["b"]
    rim = (np.hypot(u, v) < 1.1) & (lit > 4)
    rgb[rim] = np.stack([rgb[rim][:, 0] - lit[rim], rgb[rim][:, 1], rgb[rim][:, 2] - lit[rim]], -1) * 0.8
    return np.clip(rgb, 0, 255), cov, pick, wheel, step, sg if ax == "x" else -sg


def turned(rgb, m, wheel, t):
    """The spokes `t` of a spoke's gap farther round; the tyre stays."""
    h, w = m.shape
    my, mx = np.mgrid[0:h, 0:w].astype(float)
    dx, dy = mx - wheel["at"][0], my - wheel["at"][1]
    u = dx / wheel["a"][0]
    v = (dy - u * wheel["a"][1]) / -wheel["b"]
    r = np.hypot(u, v)
    a = 2 * np.pi / SPOKES * t
    u2, v2 = u * np.cos(a) - v * np.sin(a), u * np.sin(a) + v * np.cos(a)
    sx = wheel["at"][0] + u2 * wheel["a"][0]
    sy = wheel["at"][1] + u2 * wheel["a"][1] - v2 * wheel["b"]
    c = nd.map_coordinates(m, [sy, sx], order=1)
    P = np.stack([nd.map_coordinates(rgb[..., k] * m, [sy, sx], order=1) for k in range(3)], -1) / np.maximum(c, 1e-3)[..., None]
    inner = (r < 0.76)[..., None]
    return np.where(inner, P, rgb), np.where(inner[..., 0], c, m)


def small(P, m, step):
    h, w = m.shape[0] // step, m.shape[1] // step
    c = m.reshape(h, step, w, step).mean((1, 3))
    q = (P * m[..., None]).reshape(h, step, w, step, 3).mean((1, 3)) / np.maximum(c, 1e-3)[..., None]
    return np.clip(q, 0, 255), c >= 0.42


def wreck(at, step):
    """One of the smashed carts, its heap about the middle of the cell."""
    a, cover = things.sheet("cart_wreck")
    x, y = at[0] * 768, at[1] * 512
    part, m = a[y:y + 512, x:x + 768], cover[y:y + 512, x:x + 768]
    lab, n = nd.label(m > 0.5)
    size = nd.sum(m > 0.5, lab, range(1, n + 1))
    m = m * nd.binary_dilation(np.isin(lab, [k + 1 for k in range(n) if size[k] > 120]), iterations=2)
    ys, xs = np.nonzero(m > 0.5)
    W, H = CELL[0] * step, CELL[1] * step
    out, on = np.zeros((H, W, 3)), np.zeros((H, W))
    ox, oy = FOOT[0] * step - (xs.min() + xs.max()) // 2, FOOT[1] * step - ys.max() + int((ys.max() - ys.min()) * 0.34)
    x0, y0, x1, y1 = max(0, -ox), max(0, -oy), min(768, W - ox), min(512, H - oy)
    out[y0 + oy:y1 + oy, x0 + ox:x1 + ox] = part[y0:y1, x0:x1]
    on[y0 + oy:y1 + oy, x0 + ox:x1 + ox] = m[y0:y1, x0:x1]
    print("  wreck", at, "%d x %d" % ((xs.max() - xs.min()) / step, (ys.max() - ys.min()) / step), "lost", int(m.sum() - on.sum()))
    return small(out, on, step)


def donkey(out):
    src = SHEETS / "donkey"
    rows = [[src / "still_se.png", src / "still_ne.png"]] + [sorted(src.glob(p + "_*.png"))[k:] for p, k in (("walk_se", 1), ("walk_ne", 1), ("idle_se", 0), ("idle_ne", 0))]
    rows = [[farm.clean(Image.open(p), "donkey") for p in r] for r in rows]
    cell, foot = rows[0][0].width, farm.foot_of(rows[0][0])
    sheet = Image.new("RGBA", (max(len(r) for r in rows) * cell, len(rows) * cell))
    for y, row in enumerate(rows):
        # Every step stands on the still pose's ground, its body where the still pose has it: it goes between two shafts.
        still = rows[0][(y - 1) % 2 if y else 0]
        for x, im in enumerate(row):
            base = still if y else im
            f, g = farm.foot_of(im), farm.foot_of(base)
            at = Image.new("RGBA", (cell, cell))
            at.paste(im, (foot[0] - g[0] + (middle(base) - middle(im) if y else 0), foot[1] - f[1]))
            sheet.paste(at, (x * cell, y * cell))
    sheet.save(out / "donkey.png")
    (out / "donkey.png.json").write_text(json.dumps({"cell": cell, "foot": list(foot), "frames": [len(r) for r in rows]}, indent=1), encoding="utf-8", newline="\n")
    print("donkey", sheet.size, foot, [len(r) for r in rows])


def middle(im):
    """The column of the harness's middle: the one part of the donkey that neither steps nor turns."""
    a = np.asarray(im.convert("RGBA")).astype(int)
    leather = (a[..., 3] > 0) & (a[..., 0] - a[..., 2] > 45) & (a[..., 0] < 180)
    xs = np.nonzero(leather)[1]
    return int(round(xs.mean())) if len(xs) else im.width // 2


def main():
    args = dict(a.lstrip("-").split("=", 1) for a in sys.argv[1:] if "=" in a)
    if "plan" in args:
        plan(args["plan"])
        return
    root = Path(args["out"]) if "out" in args else things.ART
    for d in ("town_life", "farm"):
        (root / d).mkdir(parents=True, exist_ok=True)
    cells, table = [], {}
    for name, q in CARTS.items():
        table[name] = {"row": len(cells) // (2 * TURNS + 2)}
        for way in ("SE", "SW", "NE", "NW"):
            pictures = {}
            for full in (True, False):
                rgb, m, part, wheel, step, sense = paint(name, way, full)
                body = m * (part == 1)
                pictures[full] = [small(*turned(rgb, body, wheel, sense * k / TURNS), step) for k in range(TURNS)]
                shafts = [small(rgb, m * (part == k), step) for k in (2, 3)]
            cells += pictures[True] + pictures[False] + shafts
    if (SHEETS / "cart_wreck.png").exists():
        table["wreck"] = {"row": len(cells) // (2 * TURNS + 2), "hand": [0, 1], "donkey": [2, 3]}
        for name, (a, b, step) in WRECKS.items():
            cells += [wreck(a, step), wreck(b, step)]
    P = things.tone(np.concatenate([c[0] for c in cells], 1), np.concatenate([c[1] for c in cells], 1), SAT, LUM)
    im = market.cool(things.few(P, np.concatenate([c[1] for c in cells], 1)))
    across = 2 * TURNS + 2
    sheet = np.zeros((CELL[1] * -(-len(cells) // across), CELL[0] * across, 4), "uint8")
    for i in range(len(cells)):
        x, y = i % across * CELL[0], i // across * CELL[1]
        sheet[y:y + CELL[1], x:x + CELL[0]] = im[:, i * CELL[0]:(i + 1) * CELL[0]]
    Image.fromarray(sheet, "RGBA").save(root / "town_life/carts.png")
    table.update(cell=list(CELL), foot=list(FOOT), turns=TURNS, scale=things.SCALE)
    path = root / "town_life/manifest.json"
    t = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    t["carts"] = table
    path.write_text(json.dumps(t, indent=1) + "\n", encoding="utf-8", newline="\n")
    donkey(root / "farm")
    print("carts", sheet.shape, table)


if __name__ == "__main__":
    main()
