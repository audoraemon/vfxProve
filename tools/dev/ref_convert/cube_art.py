"""The Cube's Starlit Cloister art (Cube Awaken §10 round B) from the Codex sheets in concepts/Cube/.

Codex paints each sheet on flat magenta (#FF00FF), nine pieces roughly in a 3 x 3 grid (big pieces spill over their cell). Every
object on the sheet is found (opaque parts within MERGE px of each other are one object) and numbered in reading order: rows by
their top band, then left to right. The magenta is keyed out,
including the pink fringe the painter leaves round leaves and edges. The piece is then fitted to game size the way convert.py does
it: premultiplied Lanczos, a light unsharp, hard alpha, a median-cut palette and a 1 px dark outline. The anchor is the piece's
ground point: the bottom-centre of its lowest opaque row.

  python tools/dev/ref_convert/cube_art.py [all | <piece> ...] [--out <dir>] [--preview <png>]

The surfaces are drawn, not cut: the painted floor and wall swatches turned to speckle at game size (as decor did, README). So
floor.png (a 128 x 64 screen-space repeat of 64 x 32 diamond tiles, gold stars and studs) and wall.png (a 128 px repeat of three
block courses under a carved cornice, WALL_ROWS high, plus one white row the wall tops sample) are drawn here in the look-pass
colours of CubeArt, with the painting's gold. clouds.png is the painted cloud swatch, halved, quantized and mirrored 2 x 2 so it
repeats without a seam (clouds carry no light direction).

Writes assets/cube/<piece>.png and assets/cube/manifest.json ({piece: {size, anchor}}). With --out, it writes there and touches
nothing in assets/. --preview also writes a 3x contact sheet with a 24 px person beside every piece for scale.
"""
import argparse
import json
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[3]
SHEETS = ROOT / "concepts" / "Cube"
OUT = ROOT / "assets" / "cube"
OUTLINE = np.array([22, 20, 38])
MIN_BLOB = 40  # opaque specks smaller than this (sheet px) are painter's dust, not the piece
MERGE = 14  # opaque parts this close (sheet px) belong to one object (leaves round a crown, a banner's rod)
_objects = {}

# piece: (sheet, object number 0..8 in reading order, scale from sheet px to game px, colours)
PIECES = {
    # The golden tree of the concept (trees_gold.png), one painting a stage, standing on its own roots.
    "tree_0": ("trees_gold", 0, 0.42, 40),
    "tree_1": ("trees_gold", 1, 0.44, 48),
    "tree_2": ("trees_gold", 2, 0.38, 56),
    "tree_3": ("trees_gold", 3, 0.36, 64),
    "tree_4": ("trees_gold", 4, 0.33, 64),
    "stone_cold": ("props_a", 5, 1 / 5.5, 32),
    "stone_lit": ("props_a", 6, 1 / 5.5, 32),
    "believer_shut_y": ("props_a", 7, 0.24, 40),
    "believer_open_y": ("props_a", 8, 0.24, 40),
    "believer_shut_x": ("props_c", 0, 0.138, 40),
    "flowers_big": ("props_d", 0, 0.12, 24),
    "flowers_small": ("props_d", 1, 0.13, 20),
    "vine": ("props_d", 2, 0.085, 20),
    "brazier": ("props_d", 3, 0.12, 28),
    "wall_lantern": ("props_d", 4, 0.095, 24),
    "banner_star": ("props_d", 5, 0.085, 16),
    "statue": ("props_d", 6, 0.15, 24),
    "seat_ring": ("props_d", 7, 0.1, 16),
    # The kit (art round C): pillars on wall ends, the court's feature wall, floor details.
    "pillar_lantern": ("pillars", 0, 0.17, 28),
    "pillar_flowers": ("pillars", 1, 0.17, 28),
    "pier_dome": ("pillars", 2, 0.17, 24),
    "detail_star": ("floor_details", 0, 0.17, 20),
    # Round D: the distant floating islands in the void (CubeArt.Void), in the sheet's reading order.
    "island_0": ("islands", 0, 0.34, 40),
    "island_1": ("islands", 1, 0.3, 32),
    "island_2": ("islands", 2, 0.3, 32),
    "island_3": ("islands", 3, 0.3, 32),
    "detail_petals": ("floor_details", 2, 0.12, 8),
    "detail_leaves": ("floor_details", 3, 0.12, 10),
    "detail_cracks": ("floor_details", 4, 0.17, 16),
    "detail_ring": ("floor_details", 6, 0.17, 16),
    "detail_rosette": ("floor_details", 7, 0.17, 16),
    "believer_open_x": ("props_c", 1, 0.138, 40),
    "arch": ("props_b", 0, 0.27, 40),
    "gate_up_y": ("props_b", 1, 0.42, 32),
    "gate_up_x": ("props_b", 2, 0.42, 32),
}


# Sheets whose pieces hold no pink of their own: the magenta that shows through gaps (a crown's leaves) is cut out too.
DEFRINGE = {"trees_gold", "islands"}


def magenta(rgb):
    """The painter's background and its pink fringe: red and blue both well above green."""
    r, g, b = (rgb[..., i].astype(int) for i in range(3))
    return (r - g > 70) & (b - g > 70) & (r > 120) & (b > 110)


def objects(sheet):
    """The sheet's RGB array and its objects as (bbox slices, own mask) in reading order."""
    if sheet in _objects:
        return _objects[sheet]
    rgb = np.array(Image.open(SHEETS / f"{sheet}.png").convert("RGB"))
    solid = ~magenta(rgb)
    lab, n = ndimage.label(solid, structure=np.ones((3, 3)))
    sizes = ndimage.sum(solid, lab, range(1, n + 1))
    solid = np.isin(lab, 1 + np.nonzero(sizes >= MIN_BLOB)[0])
    grouped, m = ndimage.label(ndimage.binary_dilation(solid, iterations=MERGE))
    found = []
    for i, sl in enumerate(ndimage.find_objects(grouped)):
        own = (grouped[sl] == i + 1) & solid[sl]
        if own.sum() >= 2000:
            found.append((sl, own))
    # reading order: a new row starts when an object's top lies below the current row's tallest bottom
    found.sort(key=lambda o: o[0][0].start)
    rows, row, bottom = [], [], -1
    for o in found:
        if row and o[0][0].start > bottom:
            rows.append(row)
            row, bottom = [], -1
        row.append(o)
        bottom = max(bottom, (o[0][0].start + o[0][0].stop) // 2)
    rows.append(row)
    ordered = [o for r in rows for o in sorted(r, key=lambda o: o[0][1].start)]
    _objects[sheet] = (rgb, ordered)
    return _objects[sheet]


def cut(sheet, index):
    """Object `index` of `sheet`, magenta keyed out, cropped to its opaque bounds (RGBA array)."""
    rgb, found = objects(sheet)
    if index >= len(found):
        sys.exit(f"cube_art: {sheet} has {len(found)} objects, no {index}")
    sl, own = found[index]
    if sheet in DEFRINGE:
        r, g, b = (rgb[sl][..., i].astype(int) for i in range(3))
        own = own & ~((r - g > 45) & (b - g > 35) & (b > 90))
    a = np.zeros(own.shape + (4,), np.uint8)
    a[..., :3] = rgb[sl]
    a[..., 3] = np.where(own, 255, 0)
    return a


def fit(a, scale, colors):
    """convert.py's fit: premultiplied Lanczos, unsharp, hard alpha, median-cut palette, 1 px dark outline."""
    h, w = a.shape[:2]
    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
    small = Image.fromarray(a, "RGBA").convert("RGBa").resize((nw, nh), Image.LANCZOS).convert("RGBA")
    alpha = np.array(small.getchannel("A")) >= 110
    rgb = small.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1, percent=60, threshold=2))
    q = rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = np.zeros((nh, nw, 4), np.uint8)
    out[..., :3] = np.array(q)
    out[..., 3] = np.where(alpha, 255, 0)
    edge = np.zeros_like(alpha)
    pad = np.pad(alpha, 1)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        edge |= alpha & ~pad[1 + dy:1 + dy + nh, 1 + dx:1 + dx + nw]
    dark = out[..., :3].astype(int).sum(axis=2) < 200
    m = edge & ~dark
    out[m, :3] = (out[m, :3] * 0.45 + OUTLINE * 0.55).astype(np.uint8)
    # one transparent pixel of padding all round, so the outline never touches the canvas edge
    c = np.zeros((nh + 2, nw + 2, 4), np.uint8)
    c[1:-1, 1:-1] = out
    return c


def anchor_of(c):
    """Bottom-centre of the lowest opaque row."""
    solid = c[..., 3] > 0
    yb = int(np.nonzero(solid.any(axis=1))[0].max())
    xs = np.nonzero(solid[yb])[0]
    return [int(round((xs.min() + xs.max()) / 2)), yb]


WALL_ROWS = 30  # CubeArt.WALL_H: the side faces map the strip 1:1
# The concept's moonlit marble (concepts/Cube/ref_concept_c.png), before the Cube's grade (CubeCity.look_grade(), about x0.87):
# warm white stone, lavender shade, navy niches, gold trim.
CAP_HI = (246, 240, 242)
STONE = (232, 224, 228)
STONE_MID = (206, 198, 206)
STONE_DARK = (162, 152, 172)
NICHE = (64, 62, 100)
NICHE_2 = (86, 82, 122)
STATUE = (214, 208, 220)
STATUE_SHADE = (150, 144, 170)
GOLD = (222, 170, 84)
GOLD_LIGHT = (250, 214, 128)
FLAG = [(124, 118, 134), (116, 112, 128), (132, 124, 136), (110, 108, 124)]
GROUT = (92, 88, 108)
ARCADE_ROWS = 150


def floor_tile():
    """128 x 64, repeating in screen space: each ground unit (a 64 x 32 diamond) laid as four flagstones (32 x 16 diamonds) in
    four warm marble tones, 1 px grout. No gold: it stays on the clearing's rings, the seats and the gate plates."""
    w, h = 128, 64
    c = np.zeros((h, w, 4), np.uint8)
    c[..., 3] = 255
    for y in range(h):
        for x in range(w):
            gx = (x / 32 + (y + 0.5) / 16)  # half-unit flagstones
            gy = ((y + 0.5) / 16 - x / 32)
            i, j = int(np.floor(gx)), int(np.floor(gy))
            fx, fy = gx - i, gy - j
            col = FLAG[(i * 3 + j * 5 + (i * j) % 3) % 4]
            if min(fx, fy) < 0.055:
                col = GROUT
            c[y, x, :3] = col
    return c


def _niche_mask(w, top, bottom, cx, half):
    """(rows, cols) of an arched niche: straight sides from bottom up to the arch's spring, a half-circle above."""
    pts = set()
    spring = top + half
    for y in range(top, bottom + 1):
        for x in range(int(cx - half), int(cx + half) + 1):
            if y >= spring or (x + 0.5 - cx) ** 2 + (y + 0.5 - spring) ** 2 <= half * half:
                pts.add((y, x % w))
    return pts


def wall_strip():
    """128 x (WALL_ROWS + 1): the cloister wall of the concept: a capping course with dentils and a gold line, then an arcade of
    arched niches (one a ground unit, 32 px) between pilasters, every other niche holding a small praying statue and the rest a
    gold star; a gold line and a plinth below. The last row is white for the wall tops' vertex colour."""
    w, h = 128, WALL_ROWS
    c = np.zeros((h + 1, w, 4), np.uint8)
    c[..., 3] = 255
    c[:h, :, :3] = STONE
    c[0, :, :3] = CAP_HI
    c[1, :, :3] = STONE
    c[2, :, :3] = STONE_DARK
    for x in range(w):
        c[3, x, :3] = STONE_MID if (x // 2) % 2 == 0 else STONE_DARK
    c[4, :, :3] = GOLD
    for n in range(w // 32):
        x0 = n * 32
        # pilaster: lit left edge, shaded right edge, gold capital
        for x in range(x0, x0 + 5):
            c[5:25, x % w, :3] = STONE_MID if x - x0 in (3, 4) else STONE
        c[5:25, (x0 + 5) % w, :3] = STONE_DARK
        c[5:25, x0 % w, :3] = CAP_HI
        c[6, x0:x0 + 5, :3] = GOLD_LIGHT
        mask = _niche_mask(w, 8, 22, x0 + 18.5, 7.5)
        frame = _niche_mask(w, 7, 23, x0 + 18.5, 8.5)
        for (y, x) in frame - mask:
            c[y, x, :3] = STONE_DARK
        for (y, x) in mask:
            c[y, x, :3] = NICHE if x - x0 < 15 else NICHE_2  # light from the upper left: the niche's left side in shadow
        c[6, (x0 + 18) % w, :3] = GOLD_LIGHT  # keystone
        c[6, (x0 + 19) % w, :3] = GOLD
        cx = x0 + 18
        if n % 2 == 0:
            # a hooded praying figure: head, shoulders, robe widening to the plinth
            fig = {11: (0, 1), 12: (-1, 2), 13: (-1, 2), 14: (-2, 3), 15: (-2, 3), 16: (-2, 3), 17: (-2, 3), 18: (-3, 4),
                   19: (-3, 4), 20: (-3, 4), 21: (-3, 4)}
            for y, (l, r) in fig.items():
                for x in range(cx + l, cx + r + 1):
                    c[y, x % w, :3] = STATUE if x <= cx else STATUE_SHADE
            c[22, (cx - 4) % w:(cx + 6) % w or w, :3] = STONE_MID
        else:
            for (dy, dx) in [(0, 0), (-1, 0), (1, 0), (0, -1), (0, 1), (-2, 0), (2, 0), (0, -2), (0, 2)]:
                c[14 + dy, (cx + dx) % w, :3] = GOLD_LIGHT if (dy, dx) == (0, 0) else GOLD
        c[23, x0 + 6:x0 + 32, :3] = STONE_MID  # sill
    c[24, :, :3] = STONE_DARK
    c[25, :, :3] = GOLD
    c[26:29, :, :3] = STONE_MID
    for x in range(0, w, 16):
        c[26:29, x, :3] = STONE_DARK
    c[26, :, :3] = STONE
    c[29, :, :3] = STONE_DARK
    c[h, :, :3] = 255
    return c


WALL_KIT_ROWS = 36  # CubeArt.WALL_H in round C
CAP_ROWS = 4
PANEL = 32  # one wall piece (a ground unit) a panel, CubeArt.PANEL_W
PANELS = 8
TOP_Y = 40  # where the wall-top tiles start in the atlas
TOPS = 4
WHITE_TEXEL = (252, 36)  # a 4 x 4 white block between the faces and the tops


def mode_down(a, w, h, colors):
    """`a` (RGBA) shrunk to w x h by taking, in each target pixel's block, the most common colour of the piece's own palette:
    painted pixel art keeps its crisp blocks and lines (Lanczos turned panels into speckle, round A)."""
    im = Image.fromarray(a, "RGBA").convert("RGB")
    q = im.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    idx = np.array(q)
    pal = np.array(q.getpalette()[:colors * 3]).reshape(-1, 3)
    H, W = idx.shape
    out = np.zeros((h, w, 3), np.uint8)
    for y in range(h):
        for x in range(w):
            blk = idx[int(y * H / h):max(int((y + 1) * H / h), int(y * H / h) + 1), int(x * W / w):max(int((x + 1) * W / w), int(x * W / w) + 1)]
            out[y, x] = pal[np.bincount(blk.ravel()).argmax()]
    return out


def _cap(c, x0, w):
    c[0, x0:x0 + w, :3] = CAP_HI
    c[1, x0:x0 + w, :3] = STONE
    for x in range(x0, x0 + w):
        c[2, x, :3] = STONE_MID if (x // 2) % 2 == 0 else STONE_DARK
    c[3, x0:x0 + w, :3] = GOLD


def _top_tile(c, x0, y0, k):
    """A 64 x 32 wall-top diamond: capstones (two along each axis) with joints; k 1 a gold seam, 2 worn, 3 with a gold stud."""
    for y in range(32):
        for x in range(64):
            gx = (x / 32 + (y + 0.5) / 16) / 2 - 0.5  # ground units from the tile's top corner
            gy = ((y + 0.5) / 16 - x / 32) / 2 + 0.5
            if not (0 <= gx < 1 and 0 <= gy < 1):
                continue
            col = STONE if (int(gx * 2) + int(gy * 2)) % 2 == 0 else STONE_MID
            if min(gx * 2 % 1, gy * 2 % 1) < 0.07:
                col = STONE_DARK
            if k == 1 and 0.47 < gx < 0.53 and 0.15 < gy < 0.85:
                col = GOLD
            if k == 2 and 0.3 < gx < 0.45 and abs(gy - 0.55 - (gx - 0.3) * 1.5) < 0.04:
                col = STONE_DARK
            if k == 3 and (gx - 0.5) ** 2 + (gy - 0.5) ** 2 < 0.006:
                col = GOLD_LIGHT
            c[y0 + y, x0 + x, :3] = col
            c[y0 + y, x0 + x, 3] = 255


def wall_kit():
    """The walls' atlas (CubeArt.textured_mesh(), round C), 256 x 72: rows 0..35 the faces, PANELS panels of PANEL px, each a cap
    (CAP_ROWS: lip, dentils, gold line) over one of the Codex wall panels (wall_panels.png in reading order: statue niche, candle
    niche, angel relief, blind arches, star medallion, jasmine, sky window, plain with a rosette) cut of its top and bottom courses
    and shrunk by mode_down(); rows TOP_Y.. the wall tops, TOPS capstone diamonds of 64 x 32."""
    w = PANEL * PANELS
    c = np.zeros((TOP_Y + 32, w, 4), np.uint8)
    for i in range(PANELS):
        a = cut("wall_panels", i)
        h, w0 = a.shape[:2]
        a = a[int(h * 0.12):int(h * 0.97), int(w0 * 0.05):int(w0 * 0.95)].copy()  # the edge columns carry magenta fringe
        r, g, b = (a[..., k].astype(int) for k in range(3))
        a[(r - g > 45) & (b - g > 30), :3] = STONE_MID
        a[..., 3] = 255
        c[CAP_ROWS:WALL_KIT_ROWS, i * PANEL:(i + 1) * PANEL, :3] = mode_down(a, PANEL, WALL_KIT_ROWS - CAP_ROWS, 20)
        c[:WALL_KIT_ROWS, i * PANEL:(i + 1) * PANEL, 3] = 255
        _cap(c, i * PANEL, PANEL)
    for k in range(TOPS):
        _top_tile(c, k * 64, TOP_Y, k)
    c[WHITE_TEXEL[1]:WHITE_TEXEL[1] + 4, WHITE_TEXEL[0]:WHITE_TEXEL[0] + 4] = 255  # the rims' plain texel (CubeArt.KIT_WHITE)
    return c


def court_floor():
    """128 x 64, the clearing's paving: larger slabs (one a ground unit) in two warm tones (its gold is the rings round the tree)."""
    w, h = 128, 64
    c = np.zeros((h, w, 4), np.uint8)
    c[..., 3] = 255
    for y in range(h):
        for x in range(w):
            gx = (x / 32 + (y + 0.5) / 16) / 2
            gy = ((y + 0.5) / 16 - x / 32) / 2
            i, j = int(np.floor(gx)), int(np.floor(gy))
            fx, fy = gx - i, gy - j
            col = (150, 138, 140) if (i + j) % 2 == 0 else (140, 130, 136)
            if min(fx, fy) < 0.03:
                col = GROUT
            c[y, x, :3] = col
    return c


def arcade():
    """64 x ARCADE_ROWS: the aqueduct the floating cloister stands on (the concept's arches over the clouds), hung under the
    floor's south and east edges: a cornice, then one tall round arch a period (two ground units) whose opening is clear (the
    clouds show through), the piers fading into the void below. Alpha carries the fade and the openings."""
    w, h = 64, ARCADE_ROWS
    c = np.zeros((h, w, 4), np.uint8)
    c[..., :3] = STONE
    c[0:2, :, :3] = CAP_HI
    c[2, :, :3] = GOLD
    c[3:7, :, :3] = STONE_MID
    for x in range(0, w, 4):
        c[5, x, :3] = STONE_DARK
    c[7, :, :3] = STONE_DARK
    c[..., 3] = 255
    opening = _niche_mask(w, 12, h - 1, 32.0, 21.0)
    frame = _niche_mask(w, 9, h - 1, 32.0, 24.0)
    for (y, x) in frame - opening:
        c[y, x, :3] = STONE_MID if x < 32 else STONE_DARK
    for (y, x) in opening:
        c[y, x, 3] = 0
    c[9, 31:33, :3] = GOLD_LIGHT
    for y in range(h):
        k = max(0.0, 1.0 - max(0, y - 40) / (h - 40))
        c[y, :, 3] = (c[y, :, 3] * k).astype(np.uint8)
    return c


def clouds():
    im = Image.open(SHEETS / "surfaces.png").convert("RGB").crop((790, 535, 1505, 995))
    im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
    im = im.quantize(colors=14, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    a = np.array(im)
    full = np.concatenate([np.concatenate([a, a[:, ::-1]], 1), np.concatenate([a[::-1], a[::-1, ::-1]], 1)], 0)
    out = np.zeros(full.shape[:2] + (4,), np.uint8)
    out[..., :3] = full
    out[..., 3] = 255
    return out


def feature_wall():
    """The court's feature wall (CubeArt, the court's north wall): the right arm of the Codex screen wall (pillars.png, piece 3),
    the face running from its back corner down to the lower right, fitted to 0.26. Its anchor is the arm's lowest right end."""
    a = cut("pillars", 3)
    a = a[:, a.shape[1] // 2 - 6:]
    return fit(a, 0.26, 48)


SURFACES = {"floor": floor_tile, "wall": wall_strip, "wall_kit": wall_kit, "court_floor": court_floor, "arcade": arcade,
            "clouds": clouds}
SPRITES = {"feature_wall": feature_wall}


def preview(made, path):
    person = None
    pp = ROOT / "assets" / "pixellab" / "people" / "frames" / "bellkeeper" / "breathing-idle" / "south-east_00.png"
    if pp.exists():
        person = Image.open(pp).convert("RGBA")
    k, pad = 3, 8
    cols = 6
    tiles = []
    for name, c in made:
        im = Image.fromarray(c, "RGBA")
        w = im.width + (person.width + 4 if person else 0)
        h = max(im.height, person.height if person else 0) + 12
        t = Image.new("RGBA", (w, h), (52, 58, 86, 255))
        t.alpha_composite(im, (0, h - 12 - im.height))
        if person:
            t.alpha_composite(person, (im.width + 4, h - 12 - person.height))
        ImageDraw.Draw(t).text((1, h - 11), name, fill=(230, 230, 240, 255))
        tiles.append(t.resize((t.width * k, t.height * k), Image.NEAREST))
    rows = [tiles[i:i + cols] for i in range(0, len(tiles), cols)]
    W = max(sum(t.width for t in r) + pad * (len(r) + 1) for r in rows)
    H = sum(max(t.height for t in r) for r in rows) + pad * (len(rows) + 1)
    sheet = Image.new("RGBA", (W, H), (30, 34, 52, 255))
    y = pad
    for r in rows:
        x = pad
        for t in r:
            sheet.alpha_composite(t, (x, y))
            x += t.width + pad
        y += max(t.height for t in r) + pad
    sheet.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("pieces", nargs="*", default=["all"])
    ap.add_argument("--out")
    ap.add_argument("--preview")
    a = ap.parse_args()
    names = list(PIECES) + list(SURFACES) + list(SPRITES) if a.pieces in ([], ["all"]) else a.pieces
    out = Path(a.out) if a.out else OUT
    out.mkdir(parents=True, exist_ok=True)
    man_path = out / "manifest.json"
    man = json.loads(man_path.read_text()) if man_path.exists() else {}
    made = []
    for n in names:
        if n in SPRITES:
            c = SPRITES[n]()
            Image.fromarray(c, "RGBA").save(out / f"{n}.png")
            man[n] = {"size": [c.shape[1], c.shape[0]], "anchor": anchor_of(c)}
            made.append((n, c))
            print(f"{n}: {c.shape[1]}x{c.shape[0]} anchor {man[n]['anchor']}")
            continue
        if n in SURFACES:
            c = SURFACES[n]()
            Image.fromarray(c, "RGBA").save(out / f"{n}.png")
            print(f"{n}: {c.shape[1]}x{c.shape[0]} (surface)")
            continue
        if n not in PIECES:
            sys.exit(f"cube_art: unknown piece {n}")
        sheet, index, scale, colors = PIECES[n]
        c = fit(cut(sheet, index), scale, colors)
        Image.fromarray(c, "RGBA").save(out / f"{n}.png")
        man[n] = {"size": [c.shape[1], c.shape[0]], "anchor": anchor_of(c)}
        made.append((n, c))
        print(f"{n}: {c.shape[1]}x{c.shape[0]} anchor {man[n]['anchor']}")
    man_path.write_text(json.dumps(dict(sorted(man.items())), indent=1) + "\n")
    if a.preview:
        preview(made, a.preview)


if __name__ == "__main__":
    main()
