"""The street's things (lamps, barrels, crates, sacks, logs) from painted sheets (concepts/street/, on flat magenta), made as small as the game draws
them: in the people's finer pixels, four of them to three of the world's ("scale" in the manifests; PeopleArt.HD_SCALE). Cut, shrink, tone, few colours,
hard edge; nothing is drawn by hand and no noise is added.
docs/superpowers/specs/2027-01-01-rich-objects.md. Run: python -X utf8 tools/dev/make_street_things.py [--only=lamp,barrel_1] [--out=DIR]   (then Godot --import)
A lamp of another size needs its face map again: python -X utf8 tools/dev/face_maps.py street_lamp_wood street_lamp_iron"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
SHEETS = ROOT / "concepts/street"
ART = ROOT / "assets/pixellab"
SCALE = 0.75
# name: sheet, its columns and rows, the cell, the height (fine px), and what else: "sat" and "lum" the tone aimed at (the town's own wood is 0.56 and
# 0.34), "slim" the lamp's post made this much thinner, "foot" the ground point's height over the lowest pixel.
THINGS = {
    "street_lamp_wood": dict(sheet="street_a", grid=(4, 3), cell=(0, 0), h=41, sat=0.43, lum=0.33, slim=0.66, lamp=True),
    "street_lamp_iron": dict(sheet="street_a", grid=(4, 3), cell=(1, 0), h=42, sat=0.30, lum=0.31, lamp=True),
    "barrel_1": dict(sheet="street_a", grid=(4, 3), cell=(2, 0), h=19, sat=0.62),
    "barrel_2": dict(sheet="street_a", grid=(4, 3), cell=(3, 0), h=21, sat=0.66),
    "barrel_3": dict(sheet="street_a", grid=(4, 3), cell=(0, 1), h=22, sat=0.64),
    "barrel_4": dict(sheet="street_a", grid=(4, 3), cell=(1, 1), h=19, sat=0.56),
    "crates_1": dict(sheet="street_a", grid=(4, 3), cell=(2, 1), h=22, sat=0.64, lum=0.36),
    "crates_2": dict(sheet="street_a", grid=(4, 3), cell=(3, 1), h=32, sat=0.64, lum=0.36),
    "crates_3": dict(sheet="street_a", grid=(4, 3), cell=(0, 2), h=24, sat=0.66, lum=0.36),
    "crates_4": dict(sheet="street_a", grid=(4, 3), cell=(1, 2), h=24, sat=0.50, lum=0.43),
    "crates_5": dict(sheet="street_a", grid=(4, 3), cell=(2, 2), h=22, sat=0.52, lum=0.43),
    "logs_2": dict(sheet="street_a", grid=(4, 3), cell=(3, 2), h=23, sat=0.60, lum=0.36, anchor=[7, 20]),
    "cart_1": dict(sheet="street_b", grid=(4, 3), cell=(0, 0), h=68, sat=0.56, anchor=(0.36, 0.66)),
    "cart_2": dict(sheet="street_b", grid=(4, 3), cell=(1, 0), h=69, sat=0.66, lum=0.33, anchor=(0.36, 0.66)),
    "cart_3": dict(sheet="street_b", grid=(4, 3), cell=(2, 0), h=74, sat=0.60, lum=0.37, anchor=(0.36, 0.68)),
    "logs_1": dict(sheet="street_b", grid=(4, 3), cell=(3, 0), h=27, sat=0.60, anchor=[7, 24]),
    "table_1": dict(sheet="street_b", grid=(4, 3), cell=(0, 1), h=38, sat=0.60, lum=0.36, anchor=(0.5, 0.70)),
    "table_2": dict(sheet="street_b", grid=(4, 3), cell=(1, 1), h=38, sat=0.62, lum=0.36, anchor=(0.5, 0.70)),
    "bench_x": dict(sheet="street_b", grid=(4, 3), cell=(2, 1), h=28, sat=0.60, lum=0.36, anchor=(0.11, 0.42), segment=0.7),
    "bench_y": dict(sheet="street_b", grid=(4, 3), cell=(3, 1), h=28, sat=0.60, lum=0.36, anchor=(0.89, 0.42), segment=0.7),
    "signpost": dict(sheet="street_b", grid=(4, 3), cell=(0, 2), h=42, sat=0.50, lum=0.35, anchor=(0.62, 0.95)),
    "dummy": dict(sheet="street_b", grid=(4, 3), cell=(1, 2), h=36, sat=0.52, lum=0.37),
    "scarecrow": dict(sheet="street_b", grid=(4, 3), cell=(2, 2), h=55, sat=0.60, lum=0.36, sway=4),
    "crates_6": dict(sheet="street_b", grid=(4, 3), cell=(3, 2), h=26, sat=0.60, lum=0.38),
    "barrel_5": dict(sheet="street_c", grid=(4, 3), cell=(0, 0), h=22, sat=0.62),
    "barrel_6": dict(sheet="street_c", grid=(4, 3), cell=(1, 0), h=22, sat=0.42, lum=0.36),
    "crates_7": dict(sheet="street_c", grid=(4, 3), cell=(2, 0), h=27, sat=0.60),
    "crates_8": dict(sheet="street_c", grid=(4, 3), cell=(3, 0), h=30, sat=0.62),
    "crates_9": dict(sheet="street_c", grid=(4, 3), cell=(0, 1), h=25, sat=0.68, lum=0.36),
    "crates_10": dict(sheet="street_c", grid=(4, 3), cell=(1, 1), h=25, sat=0.54, lum=0.38),
    "crates_11": dict(sheet="street_c", grid=(4, 3), cell=(2, 1), h=26, sat=0.66, lum=0.36),
    "crates_12": dict(sheet="street_c", grid=(4, 3), cell=(3, 1), h=28, sat=0.62, lum=0.36),
    "logs_3": dict(sheet="street_c", grid=(4, 3), cell=(0, 2), h=26, sat=0.54, lum=0.35, anchor=[9, 23]),
    "cart_4": dict(sheet="street_c", grid=(4, 3), cell=(1, 2), h=38, sat=0.56, anchor=(0.45, 0.72)),
    "crates_13": dict(sheet="street_c", grid=(4, 3), cell=(3, 2), h=28, sat=0.62, lum=0.38),
    "rock_1": dict(sheet="wild_a", grid=(4, 3), cell=(0, 0), h=29, sat=0.22, lum=0.40, wild=True),
    "rock_2": dict(sheet="wild_a", grid=(4, 3), cell=(1, 0), h=25, sat=0.24, lum=0.38, wild=True),
    "rock_3": dict(sheet="wild_a", grid=(4, 3), cell=(2, 0), h=34, sat=0.22, lum=0.40, wild=True),
    "rock_4": dict(sheet="wild_a", grid=(4, 3), cell=(3, 0), h=20, sat=0.24, lum=0.40, wild=True),
    "bush_1": dict(sheet="wild_c", grid=(4, 2), cell=(0, 0), h=22, wild=True),
    "bush_2": dict(sheet="wild_c", grid=(4, 2), cell=(1, 0), h=19, wild=True),
    "bush_3": dict(sheet="wild_c", grid=(4, 2), cell=(2, 0), h=16, wild=True),
    "bush_4": dict(sheet="wild_c", grid=(4, 2), cell=(3, 0), h=22, wild=True),
    "bush_5": dict(sheet="wild_c", grid=(4, 2), cell=(0, 1), h=21, wild=True, petals=(255, 250, 238)),
    "shrub_1": dict(sheet="wild_c", grid=(4, 2), cell=(1, 1), h=11, wild=True),
    "shrub_2": dict(sheet="wild_c", grid=(4, 2), cell=(2, 1), h=13, wild=True),
    "shrub_3": dict(sheet="wild_c", grid=(4, 2), cell=(3, 1), h=15, wild=True),
    "flowerbed_1": dict(sheet="wild_b", grid=(3, 2), cell=(0, 0), h=10, wild=True),
    "flowerbed_2": dict(sheet="wild_b", grid=(3, 2), cell=(1, 0), h=10, wild=True),
    "flowerbed_3": dict(sheet="wild_b", grid=(3, 2), cell=(2, 0), h=10, wild=True),
    "flowers_1": dict(sheet="wild_b", grid=(3, 2), cell=(0, 1), h=13, wild=True),
    "flowers_2": dict(sheet="wild_b", grid=(3, 2), cell=(1, 1), h=13, wild=True),
    "flowers_3": dict(sheet="wild_b", grid=(3, 2), cell=(2, 1), h=13, wild=True),
}
COLOURS = 32
GLOW = (1.0, 0.96, 0.88)  # CleanAir.POST: how a lamp's own light tints its post
SKY = [(0x5F, 0x7F, 0x93), (0x86, 0xAC, 0xC2), (0xA8, 0xCC, 0xE2), (0xEA, 0xF5, 0xFF)]
_open = {}


def sheet(name):
    """The sheet's colour with the magenta taken out of its edges, and its coverage 0..1."""
    if name not in _open:
        a = np.asarray(Image.open(SHEETS / f"{name}.png").convert("RGB")).astype(float)
        over = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
        cover = 1.0 - np.clip(over / 160.0, 0, 1)
        cover[cover < 0.45] = 0
        cover[cover > 0.75] = 1
        near = nd.binary_dilation(over > 170, iterations=5)  # purple grapes far from the background are purple, not magenta shining through
        cover[~near] = 1
        dark = a.sum(-1) < 270  # the gaps between leaves
        spill = np.clip(over, 0, None) * ((over > 12) & (near | dark & name.startswith("wild")))
        a[..., 0] -= spill
        a[..., 2] -= spill
        _open[name] = a, cover
    return _open[name]


def cut(t):
    """The thing in its cell: every piece of paint whose middle lies there (a hat may reach over the line)."""
    a, cover, lab, mids, sizes = pieces(t["sheet"])
    cols, rows = t["grid"]
    H, W = cover.shape
    mine = [k + 1 for k, (y, x) in enumerate(mids)
            if sizes[k] > 200 and (int(x * cols // W), int(y * rows // H)) == t["cell"]]
    m = cover * nd.binary_dilation(np.isin(lab, mine), iterations=2)
    ys, xs = np.where(m > 0.5)
    box = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return a[box], m[box]


def pieces(name):
    if name + "#" not in _open:
        a, cover = sheet(name)
        lab, n = nd.label(cover > 0.5)
        _open[name + "#"] = a, cover, lab, nd.center_of_mass(cover > 0.5, lab, range(1, n + 1)), nd.sum(cover > 0.5, lab, range(1, n + 1))
    return _open[name + "#"]


def slimmer(rgb, m, k):
    """The post and its foot `k` times as wide about the post's middle, the bracket and lantern as they are (they start where the post ends)."""
    low = np.where(m[int(m.shape[0] * 0.6)] > 0.5)[0]  # the post alone, under the lantern
    mid, right = (low.min() + low.max()) / 2.0, float(low.max())
    foot = np.where(m[int(m.shape[0] * 0.95)] > 0.5)[0]
    left = float(min(foot.min(), low.min()))
    W = m.shape[1]
    keep_from = mid + (right - mid) * k  # where the bracket starts now
    top = m.shape[0]
    new_w = int(W - (right - keep_from) - (mid - (mid - left) * k)) + 1
    off = mid - (mid - left) * k
    xs = np.arange(new_w) + off
    out, cov = np.zeros((top, new_w, 3)), np.zeros((top, new_w))
    for y in range(top):
        # under the lantern's level the foot is wider than the post: the whole row shrinks about the middle there
        wide = np.where(m[y] > 0.5)[0]
        edge = float(wide.max()) if y > top * 0.72 and len(wide) else right
        new_edge = mid + (edge - mid) * k
        src = np.where(xs <= new_edge, mid + (xs - mid) / k, xs + (edge - new_edge))
        src = np.clip(src, 0, W - 1)
        a = np.floor(src).astype(int)
        b = np.minimum(a + 1, W - 1)
        f = src - a
        cov[y] = m[y, a] * (1 - f) + m[y, b] * f
        out[y] = rgb[y, a] * (1 - f)[:, None] + rgb[y, b] * f[:, None]
    return out, cov


def shrink(rgb, m, h):
    H, W = m.shape
    w = max(1, round(W * h / H))

    def rs(ch):
        return np.asarray(Image.fromarray(ch.astype("float32"), "F").resize((w, h), Image.LANCZOS))
    A = rs(m)
    P = np.stack([rs(rgb[..., k] * m) for k in range(3)], -1) / np.maximum(A, 0.05)[..., None]
    return np.clip(P, 0, 255), A >= 0.5


def tone(P, on, sat, lum):
    """The town's own strength of colour and light; the grain, bands and nails kept readable by a little local contrast."""
    L = P @ [0.299, 0.587, 0.114]
    near = nd.gaussian_filter(np.where(on, L, 0), 1.2) / np.maximum(nd.gaussian_filter(on.astype(float), 1.2), 0.05)
    P = P + (L - near)[..., None] * 0.55
    for _ in range(3):
        c = np.clip(P, 0, 255)
        L = c @ [0.299, 0.587, 0.114]
        hi = c.max(-1)
        s = np.where(hi > 0, (hi - c.min(-1)) / np.maximum(hi, 1e-6), 0)[on].mean()
        P = L[..., None] + (c - L[..., None]) * min(sat / max(s, 0.01), 1.3)
        P = P * np.clip(lum * 255 / L[on].mean(), 0.6, 1.4)
    return np.clip(P, 0, 255)


def as_trees(rgb, m):
    """Leaves, grass and moss in the greens of the town's trees: the darkest leaf gets their darkest green, the lightest their lightest."""
    if "trees" not in _open:
        got = []
        for n in ("oak_1", "oak_3", "forest_oak_2"):
            f = next(p for p in (ART / k / n / "intact.png" for k in ("buildings", "decor")) if p.exists())
            a = np.asarray(Image.open(f).convert("RGBA")).astype(float)
            a = a[a[..., 3] > 127][:, :3]
            got.append(a[(a[:, 1] > a[:, 0] * 1.10 + 2) & (a[:, 1] > a[:, 2])])
        a = np.concatenate(got)
        a = a[np.argsort(a @ [0.299, 0.587, 0.114])]
        _open["trees"] = np.array([part.mean(0) for part in np.array_split(a, 24)])
    greens = _open["trees"]
    hi, lo = rgb.max(-1), rgb.min(-1)
    turn = np.where((rgb[..., 1] >= rgb[..., 0]), 120 - 60 * (rgb[..., 0] - lo) / np.maximum(hi - lo, 1), 60 * (rgb[..., 1] - lo) / np.maximum(hi - lo, 1))
    leaf = np.clip((turn - 53) / 5, 0, 1) * np.clip(((hi - lo) / np.maximum(hi, 1) - 0.22) / 0.14, 0, 1) * (rgb[..., 2] <= rgb[..., 1])
    sure = (leaf > 0.5) & (m > 0.5)
    if sure.sum() < 50:
        return rgb
    L = nd.gaussian_filter(rgb, (1.5, 1.5, 0)) @ [0.299, 0.587, 0.114]
    rank = np.searchsorted(np.sort(L[sure]), L) / float(sure.sum()) * (len(greens) - 1)
    new = np.stack([np.interp(rank, range(len(greens)), greens[:, k]) for k in range(3)], -1)
    return rgb + (new - rgb) * leaf[..., None]


def few(P, on):
    """COLOURS colours: each next one is where the picture is worst served so far, so a few red apples keep their red; then settled (k-means)."""
    px = P[on]
    v = px * [1.0, 1.2, 0.8]
    mids = [v[np.argmin(np.abs(v.sum(1) - np.median(v.sum(1))))]]
    far = ((v - mids[0]) ** 2).sum(1)
    for _ in range(COLOURS - 1):
        mids.append(v[int(np.argmax(far))])
        far = np.minimum(far, ((v - mids[-1]) ** 2).sum(1))
    mids = np.array(mids)
    for _ in range(12):
        who = ((v[:, None] - mids[None]) ** 2).sum(-1).argmin(1)
        for k in range(len(mids)):
            if (who == k).any():
                mids[k] = v[who == k].mean(0)
    who = ((v[:, None] - mids[None]) ** 2).sum(-1).argmin(1)
    out = np.zeros(on.shape + (4,), "uint8")
    out[on] = np.column_stack([np.clip(np.rint(mids[who] / [1.0, 1.2, 0.8]), 0, 255), np.full(len(who), 255)]).astype("uint8")
    return out


def sway(rgb, m, turn):
    """A scarecrow in the wind: the ends of his sleeves lift and fall, the hem and rags swing; pole, head and hat stand."""
    H, W = m.shape
    pad = 14
    rgb = np.pad(rgb, ((0, 0), (pad, pad), (0, 0)))
    m = np.pad(m, ((0, 0), (pad, pad)))
    ys, xs = np.mgrid[0:H, 0:W + pad * 2].astype(float)
    mid = pad + W / 2.0
    out = np.clip(np.abs(xs - mid) / (W / 2.0), 0, 1)
    arms = np.where(ys < H * 0.56, np.clip((out - 0.3) / 0.7, 0, 1) ** 1.5, 0)
    hem = np.clip((ys / H - 0.52) / 0.34, 0, 1) * np.clip((np.abs(xs - mid) / W - 0.07) / 0.08, 0, 1)
    s = np.sin(turn * 2 * np.pi)
    c = np.sin(turn * 2 * np.pi + 0.9)
    at = [np.clip(ys + arms * 13.0 * c, 0, H - 1), np.clip(xs - hem * 11.0 * s, 0, W + pad * 2 - 1)]
    return np.stack([nd.map_coordinates(rgb[..., k], at, order=1) for k in range(3)], -1), nd.map_coordinates(m, at, order=1)


def make(name):
    t = THINGS[name]
    rgb, m = cut(t)
    if "sway" in t:
        n = t["sway"]
        parts = [shrink(*sway(rgb, m, k / n), t["h"]) for k in range(n)]
        raw, on = np.concatenate([p[0] for p in parts], 1), np.concatenate([p[1] for p in parts], 1)
        w = on.shape[1] // n
        entry = {"size": [w, on.shape[0]], "scale": SCALE, "anchor": [w // 2, on.shape[0] - 1], "frames": n, "fps": 4.0}
        return Image.fromarray(few(tone(raw, on, t["sat"], t["lum"]), on), "RGBA"), entry
    if "slim" in t:
        rgb, m = slimmer(rgb, m, t["slim"])
    if t.get("wild"):
        rgb = as_trees(rgb, m)
    raw, on = shrink(rgb, m, t["h"])
    if "petals" in t:  # white roses: brighter than the painter made them, or in a house's shadow they are grey spots
        hi = raw.max(-1, keepdims=True)
        white = np.clip((hi - 150) / 50, 0, 1) * np.clip((0.42 - (hi - raw.min(-1, keepdims=True)) / np.maximum(hi, 1)) / 0.12, 0, 1)
        raw = raw + (np.array(t["petals"], float) - raw) * white * 0.6
    h, w = on.shape
    P = raw
    if t.get("lamp"):
        # the pane: the painter lit it, but by day the lit glass is not drawn and it shows the sky; so its amber is no colour of the lamp's
        amber = on & (raw[..., 0] - raw[..., 2] > 95) & (raw[..., 0] > 150)
        amber[:, :w // 2] = False
        lab, n = nd.label(nd.binary_dilation(amber))
        big = 1 + int(np.argmax(nd.sum(amber, lab, range(1, n + 1))))
        amber &= lab == big
        P = np.where(amber[..., None], raw.mean(-1, keepdims=True) * 0.5, raw)
    out = few(P if t.get("wild") and "sat" not in t else tone(P, on, t.get("sat", 0.56), t.get("lum", 0.34)), on)
    entry = {"size": [w, h], "scale": SCALE}
    if t.get("lamp"):
        ys, xs = np.where(amber)
        L = raw @ [0.299, 0.587, 0.114]
        cuts = np.percentile(L[amber], [25, 60, 88])
        # TownGrade keeps a flame's pixels as they are (tests/test_clean_air.gd): no wood lit by its own lamp may be as red and bright as one
        c = out[..., :3].astype(float)
        c[..., 0] = np.minimum(c[..., 0], np.maximum(255 * 0.74 / GLOW[0], (255 * 0.39 + c[..., 2] * GLOW[2]) / GLOW[0]))
        out[..., :3] = c.astype(np.uint8)
        for y, x in zip(ys, xs):
            out[y, x, :3] = SKY[int(np.searchsorted(cuts, L[y, x]))]
        foot = np.where(on[h - 3])[0]
        foot = foot[foot < w // 2 + 2]
        entry["anchor"] = [float(foot.min() + foot.max() + 1) / 2, h - 2]
        g = [int(xs.min()), int(ys.min()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1)]
        entry["glass"] = g
        entry["glow"] = [g[0] + g[2] / 2 - entry["anchor"][0], 0]
    else:
        a = t.get("anchor", [w // 2, h - 2])  # a pair of shares of the picture, or px
        entry["anchor"] = [round(a[0] * w), round(a[1] * h)] if isinstance(a, tuple) else a
        if "segment" in t:
            entry["segment"] = t["segment"]
    return Image.fromarray(out, "RGBA"), entry


FENCE = dict(o="2f2016", d="4e3420", m="6e4a2c", l="8f6840", h="b08a5c", n="3c3a40")
POST = """
.hhl.
hllmd
hllmd
llmmd
hlmmd
llmdd
hllmd
nllmd
hlmmd
hllmd
llmmd
hllmd
hlmdd
llmmd
nllmd
hllmd
llmmd
hlmmd
llmdd
omddo
""".strip("\n").split("\n")


def fence(along_x):
    """One post and its two rails to the next (0.75 units: 32 px across, 16 down). Along x the rails' lit side shows, along y their shaded one."""
    a = np.zeros((38, 34, 4), "uint8")

    def dot(x, y, c):
        if 0 <= x < 34 and 0 <= y < 38:
            a[y, x] = [int(FENCE[c][k:k + 2], 16) for k in (0, 2, 4)] + [255]
    for rail, top in ((0, 5), (1, 12)):
        for x in range(32):
            y = top + (x + 1) // 2 + (1 if rail and 9 < x < 22 else 0)  # the lower one sags a little
            for k, c in enumerate("hlmo" if along_x else "lmdo"):
                if c == "h" and (x * 7 + rail * 5) % 11 in (3, 4):
                    c = "l"
                if c == "m" and (x * 5 + rail * 3) % 13 in (6, 7, 8):
                    c = "d"
                dot(x + 2, y + k, c)
    for y, row in enumerate(POST):
        for x, c in enumerate(row):
            if c != ".":
                dot(x, y, c)
    if not along_x:
        a = a[:, ::-1].copy()  # the shape turns; the post's light does not
        a[:20, 29:34] = 0
        for y, row in enumerate(POST):
            for x, c in enumerate(row):
                if c != ".":
                    dot(29 + x, y, c)
    entry = {"size": [34, 38], "scale": SCALE, "anchor": [2, 18] if along_x else [31, 18], "segment": 0.75,
             "end_post": [0, 0, 5, 20] if along_x else [29, 0, 5, 20]}
    return Image.fromarray(a, "RGBA"), entry


def leaning(im):
    """A lamp that was struck: over its middle it leans a pixel or two away."""
    a = np.asarray(im)
    out = np.zeros((a.shape[0], a.shape[1] + 2, 4), "uint8")
    for y in range(a.shape[0]):
        s = 2 if y < a.shape[0] * 0.3 else 1 if y < a.shape[0] * 0.6 else 0
        out[y, s:s + a.shape[1]] = a[y]
    return Image.fromarray(out, "RGBA")


def snapped(im, entry):
    """A lamp that fell: its post broken off over the foot, the lantern on the ground beside it, its pane dark."""
    a = np.asarray(im)
    h, w = a.shape[:2]
    gx, gy, gw, gh = entry["glass"]
    out = np.zeros((h, w + 2, 4), "uint8")
    foot = int(entry["anchor"][0])
    broken = h - 14
    for x in range(0, min(w, gx - 1)):
        out[broken + [0, 2, 1, 3, 1][x % 5]:, x] = a[broken + [0, 2, 1, 3, 1][x % 5]:, x]
    lantern = a[gy - 4:gy + gh + 2, max(gx - 1, 0):gx + gw + 1].copy()
    pane = lantern[4:4 + gh, 1:1 + gw]
    lit = pane[..., 2] > pane[..., 0].astype(int) + 8
    pane[lit] = (0x3A, 0x44, 0x4C, 255)
    lh, lw = lantern.shape[:2]
    x0 = min(foot + 6, w + 2 - lw)
    spot = out[h - lh:h, x0:x0 + lw]
    on = lantern[..., 3] > 0
    spot[on] = lantern[on]
    return Image.fromarray(out, "RGBA")


def save_book(book, text):
    lines = ["\t%s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in text.items()]
    book.write_text("{\n" + ",\n".join(lines) + "\n}\n", encoding="utf-8", newline="\n")


def main():
    args = dict(a.lstrip("-").split("=", 1) for a in sys.argv[1:] if "=" in a)
    only = args.get("only", "").split(",") if args.get("only") else list(THINGS) + ["fence_x", "fence_y"]
    out = Path(args["out"]) if "out" in args else ART / "decor"
    book = ART / "decor/manifest.json"
    text = json.loads(book.read_text(encoding="utf-8"))
    town = ART / "buildings/manifest.json"
    lamps = json.loads(town.read_text(encoding="utf-8"))
    for n in only:
        im, entry = fence(n == "fence_x") if n.startswith("fence_") else make(n)
        (out / n).mkdir(parents=True, exist_ok=True)
        im.save(out / n / "intact.png")
        text[n] = entry
        if "lamp" in THINGS.get(n, {}):  # the lamps that stand as structures: struck and fallen too
            wide = Image.new("RGBA", (im.width + 2, im.height))
            wide.paste(im)
            to = (out if "out" in args else ART / "buildings") / n
            to.mkdir(parents=True, exist_ok=True)
            for state, still in (("intact", wide), ("damaged", leaning(im)), ("ruins", snapped(im, entry))):
                still.save(to / f"{state}.png")
            lamps[n].update(size=[im.width + 2, im.height], anchor=entry["anchor"], glass=entry["glass"], scale=SCALE,
                            damaged_shift=[1 if entry["glass"][1] >= im.height * 0.3 else 2, 0])
        print(n, entry)
    if "out" not in args:
        save_book(book, text)
        save_book(town, lamps)


if __name__ == "__main__":
    main()
