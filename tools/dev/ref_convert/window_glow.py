"""Window glow masks: a set's lit windows, as white pixels in <set>/glow_mask.png (one frame in size, transparent
elsewhere). The sprite shader (structure_sprite.gdshader, window_flicker) flickers those pixels on the intact still and
its idle strip.

A lit pane is found in two steps (panes()):
  1. Cores (windows()): warm, bright lamp light with the window's dark bars and frame (luminance < DARK) in its 5x5
     neighbourhood. Warm and bright is the plan's rule (R >= 180, R > G > B, luminance >= 150) with three guards found
     on these sets: saturated ((R - B) / R >= SAT: no cream plaster), lamp-bright (R >= LAMP: no sandstone, sunlit
     wood or hay) and yellow-orange (G >= HUE * R: no red-orange roof-eave highlight).
  2. Panes: each core grows 4-connected over its pane's own tones (PANE_*, WHITE_*), which must be rare in the frame
     (RARE: plaster, beams, roof and stone are painted over hundreds of px). The grown region must fit a window
     (PANE_W x PANE_H, MAX_CLUSTER px) and be framed (_enclosed: dark on both sides of every row, above and below),
     else only its cores are kept. A pane with no core is seeded by a bright tone (SEED_*), and kept only if it fits.
Then:
  - flames are dropped: bonfire_flicker.flames() finds the baskets, the forge and the torches, and its whole flame box
    (grown by 1 px) is left out. That finder also matches warm stall awnings, so it is used only to exclude;
  - a cluster (8-connected) over MAX_CLUSTER px is a flame or a lit floor, not a window, and is dropped;
  - a set with an idle strip is read from the strip's frame 0 (that is what its intact state shows; the keep's
    PixelLab strip differs from its still), and a pixel must pass in every frame of the strip, so a banner swaying
    over a window in one frame is never lit. Frames share the layout, so one mask fits all.
A HAND_PANES set (the tavern) is not found but placed: its lit panes are hand-listed rectangles of glass (sprite px of
the intact still, inside each window's frame), and every pixel in them that is warm and at least GLASS_L bright is lit,
the cross bars and mullions (darker) left out. Its windows are columns of 1 px glass between bars, many of them framed
by mid-brown bars or tinted a dim orange, so the finder lit only their lamp-bright cores. Panes painted dark or unlit
are not listed; nor are the pale gable infill and the sunlit plaster corner.
Strip sets (manifest "strip": the town wall and postern) are refused: a piece draws a region wider than one frame, so
their mask lookup would stretch.

Window slots (House Life, docs/superpowers/specs/2026-12-01-kak-house-life-design.md section 6; --slots): each window of
a written mask is a numbered slot, so the DAY and NIGHT looks can light as many windows as there are people inside
(structure_sprite.gdshader's lit_slots). slot_mask() reads the mask's opaque pixels (alpha > 127: the shader reads
alpha > 0.5), groups them 8-connected, merges groups whose nearest pixels are at most MERGE_GAP px apart (one clear
pixel between: panes split by a mullion are one window), and numbers the groups bottom-up (the lowest bottom row
first), then left to right, so the ground floor lights first and the order never changes. At most MAX_SLOTS: a group
past the last joins the nearest slot. Slot k is written as red (k + 1) * 16; alpha, green, blue and every clear pixel
stay byte for byte as they were, so CURRENT (which reads only alpha) sees no change.

Usage (from the project root):
  python tools/dev/ref_convert/window_glow.py <set> [<set> ...]          writes the masks, prints pixels and clusters
  python tools/dev/ref_convert/window_glow.py <set> [<set> ...] --dry    prints only
  python tools/dev/ref_convert/window_glow.py <set> [<set> ...] --look   writes glow_mask_look.png: a mask SpriteArt
                                                                         uses only when TownLook.active is DAY or NIGHT
  python tools/dev/ref_convert/window_glow.py <set> [<set> ...] --slots  numbers the windows of the set's existing
                                                                         glow_mask.png and glow_mask_look.png (after
                                                                         writing them, with --look or neither); with
                                                                         --dry, prints the slot counts only
"""
import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from bonfire_flicker import _components, _dilate, flames, lum  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]
B = ROOT / "assets" / "pixellab" / "buildings"
DARK = 80           # a window's bars and frame (the keep's slits sit in L 63-75 stone)
MAX_CLUSTER = 60    # bigger warm clusters are flames or lit floors
LAMP = 240          # lamp-bright red: sandstone, pale wood and the barracks' hay stop near 235
HUE = 0.55          # G / R: lamp light is yellow-orange; the roofs' red-orange eave highlight (247,129,60) is not
SAT = 0.5           # (R - B) / R: lamp glow is saturated; cream plaster, pale wood and stone highlights are not
# A pane's tones besides its core: saturated ones (the tavern's (223,162,79), (247,129,60)) or a pale heart:
PANE_SAT = 0.5      # (R - B) / R: plaster and timber highlights (222,187,150), (189,158,125) are near 0.33
PANE_HUE = 0.5      # G / R: the red roofs (173,68,41), (240,106,69) stay out
PANE_L = 90         # the frame's bars sit below
PANE_W, PANE_H = 6, 8   # a pane's largest bounds
WHITE_L, WHITE_SAT = 200, 0.15   # a lamp's pale heart ((249,228,181), the keep slits' (249,239,203)) is a pane tone
SEED_R, SEED_L = 220, 160   # a coreless pane's seed: this red and this bright (the tavern's (223,162,79))
RARE = 40           # a pane tone is on this many px or fewer; plaster, beams, roof and stone are on hundreds
MERGE_GAP = 2       # --slots: groups whose nearest pixels are this many px apart or closer are one window
MAX_SLOTS = 15      # --slots: red (k + 1) * 16 stays under 256
GLASS_L = 100       # a HAND_PANES pane's glass: its bars and mullions ((134,67,39) 84, (148,86,29) 98 and darker) sit below
# Hand-placed lit panes, (x0, y0, x1, y1) inclusive, sprite px of the intact still: each window's glass inside its frame.
HAND_PANES = {
    "tavern": [
        (44, 45, 46, 50),   # west dormer: two lights
        (60, 54, 62, 58),   # east dormer: two lights
        (42, 65, 46, 73),   # upper floor, west window: three lights (the outer one a dim orange)
        (61, 75, 63, 81),   # upper floor, middle window: two lights (its west half painted dark: left out)
        (43, 83, 45, 86),   # ground floor, west window
        (87, 70, 88, 73),   # front gable window
        (84, 82, 86, 85),   # front, west window: a yellow light and an orange one
        (93, 86, 95, 90),   # front, middle window: an orange light and a yellow one
        (109, 86, 111, 90),  # east face, the amber window under the roof
        (117, 82, 119, 85),  # east face, upper middle window
        (122, 79, 124, 85),  # east face, upper east window: a pale light and a yellow one
        (122, 95, 123, 97),  # east face, ground-floor window
    ],
    # The thatched homes: small lattice panes of a few warm px between dark leads; the finder took one px or none.
    "gpt_farmhouse": [(20, 44, 22, 48), (45, 56, 47, 60), (58, 63, 61, 68)],
    "gpt_hut": [(34, 43, 36, 46)],
}


# Hand-placed stained glass (the cathedral): its lancets are 2 px lights of blue glass with a few painted yellow sparks,
# and the finder found only the sparks, so the lit windows read as floating specks. Here every glass pixel inside a
# window's rect is lit: the blue panes (blue well over red and green: the roof's teal (120,178,166) and its dark
# (23,58,61) have green as high as blue, so a rect reaching the roofline never lights it) and the warm sparks. The stone
# frame, the mullion between the two lights and the gold leading are not glass and stay unlit. Rects (x0, y0, x1, y1)
# inclusive, sprite px of the intact still. Each entry is one window slot (House Life, at most MAX_SLOTS): one window, or
# windows grouped to keep under the cap (the tower's slit with the west window; the two lancets flanking the portal; the
# eastmost clerestory pairs). The slots are numbered by slot_groups()'s rule (bottom-up, then left to right).
HAND_GLASS = {
    "cathedral": [
        [(125, 185, 132, 209), (69, 156, 75, 178)],     # aisle window east of the portal + the west front's lancet
        [(147, 185, 154, 210)],                         # aisle windows, front to back
        [(166, 175, 173, 200)],
        [(185, 165, 192, 191)],
        [(204, 155, 211, 180)],
        [(223, 146, 230, 171)],
        [(242, 136, 249, 161)],
        [(261, 126, 268, 152)],
        [(280, 117, 287, 141)],
        [(92, 125, 107, 159), (98, 103, 100, 110)],     # the great west window + the tower's slit above it
        [(144, 119, 151, 140)],                         # clerestory, front to back
        [(163, 109, 170, 131)],
        [(182, 99, 189, 121)],
        [(201, 90, 208, 111), (220, 79, 227, 101)],
        [(239, 70, 246, 91), (258, 60, 265, 82)],
    ],
}


def glass(a):
    """Bool mask of one frame's stained-glass pixels (HAND_GLASS): blue panes and warm sparks."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    op = a[..., 3] > 0
    blue = (b >= r + 40) & (b >= g + 40)
    spark = (r >= 240) & (g >= 190) & (b <= 80)
    return op & (blue | spark)


def hand_glass(a, s):
    """The slots of set `s`'s hand-placed glass on frame `a`: a list of bool masks, in slot order."""
    gl = glass(a)
    out = []
    for rects in HAND_GLASS[s]:
        box = np.zeros(gl.shape, bool)
        for x0, y0, x1, y1 in rects:
            box[y0:y1 + 1, x0:x1 + 1] = True
        out.append(gl & box)
    out.sort(key=lambda m: (-int(np.nonzero(m.any(axis=1))[0].max()), int(np.nonzero(m.any(axis=0))[0].min())))
    return out


# The lit glass's look in the mask's green and blue (structure_sprite.gdshader GLASS_*): green is its strength, GLASS_LOW
# at the top of each window to GLASS_HIGH at its foot (candlelight from below), lifted or lowered by the painted tone (the
# sparks and the pale blue brightest, the deep blue dimmest); blue (under 128 marks stained glass) its rose tint, given
# to the painted violet and, a little, to the deep blue, so the glass varies as stained glass does.
GLASS_TONES = {   # painted colour: (strength lift, rose tint 0-1)
    (251, 215, 22): (0.30, 0.0),
    (1, 33, 242): (0.10, 0.0),
    (7, 33, 207): (0.0, 0.0),
    (16, 33, 170): (-0.05, 0.15),
    (16, 37, 121): (-0.15, 0.45),
    (73, 53, 147): (0.0, 1.0),
}
GLASS_TOP, GLASS_FOOT = 0.25, 0.85     # strength at a window's top and foot, before the tone's lift


def glass_look(a, s):
    """(strength, tint) float arrays (0-1) of set `s`'s hand-placed glass on frame `a`."""
    gl = glass(a)
    st = np.zeros(gl.shape)
    ti = np.zeros(gl.shape)
    for rects in HAND_GLASS[s]:
        for x0, y0, x1, y1 in rects:
            box = np.zeros(gl.shape, bool)
            box[y0:y1 + 1, x0:x1 + 1] = True
            ys = np.nonzero((gl & box).any(axis=1))[0]
            top, foot = ys.min(), ys.max()
            for y, x in zip(*np.nonzero(gl & box)):
                t = (y - top) / max(1, foot - top)
                lift, rose = GLASS_TONES.get(tuple(int(v) for v in a[y, x, :3]), (0.0, 0.0))
                st[y, x] = min(1.0, max(0.0, GLASS_TOP + (GLASS_FOOT - GLASS_TOP) * t + lift))
                ti[y, x] = rose
    return st, ti


def write_hand_glass(s, man, path, dry=False):
    """Writes set `s`'s slotted glass mask (HAND_GLASS) to `path`: red its slot ((k + 1) * 16, as --slots writes it),
    green and blue its look (glass_look()), alpha 255; returns (lit px, slot count)."""
    a = frames_of(s, man)[0]
    slots = hand_glass(a, s)
    assert len(slots) <= MAX_SLOTS, s
    st, ti = glass_look(a, s)
    h, w = a.shape[:2]
    o = np.zeros((h, w, 4), np.uint8)
    for k, m in enumerate(slots):
        assert not (o[m, 3] > 0).any(), "%s: slot %d overlaps another" % (s, k)
        assert m.any(), "%s: slot %d is empty" % (s, k)
        o[m, 0] = (k + 1) * 16
        o[m, 3] = 255
    lit = o[..., 3] > 0
    o[lit, 1] = np.round(st[lit] * 255).astype(np.uint8)
    o[lit, 2] = np.round(ti[lit] * 127).astype(np.uint8)
    if not dry:
        Image.fromarray(o, "RGBA").save(path)
    return int(lit.sum()), len(slots)


def frames_of(s, man):
    """The frames the intact state shows: the idle strip's, else the intact still alone (RGBA int arrays)."""
    w = int(man[s]["size"][0])
    idle = B / s / "idle.png"
    if idle.exists():
        st = np.array(Image.open(idle).convert("RGBA")).astype(int)
        return [st[:, k * w:(k + 1) * w] for k in range(st.shape[1] // w)]
    return [np.array(Image.open(B / s / "intact.png").convert("RGBA")).astype(int)]


def windows(a):
    """Bool mask of the lit-window candidates of one RGBA frame (flames not yet excluded)."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    op = a[..., 3] > 0
    L = lum(a)
    warm = op & (r >= LAMP) & (r > g) & (g > b) & (L >= 150) & (r - b >= SAT * r) & (g >= HUE * r)
    dark = op & (L < DARK)
    near = dark.copy()
    for _ in range(2):          # 5x5 neighbourhood
        near = _dilate(near)
    return warm & near


def rare_tones(a):
    """Bool mask of the frame's rare colours (on RARE px or fewer). A lit pane's tones are rare; plaster, beams, roof
    and stone are each painted over hundreds of px."""
    op = a[..., 3] > 0
    key = (a[..., 0] << 16) | (a[..., 1] << 8) | a[..., 2]
    _, inv, cnt = np.unique(key[op], return_inverse=True, return_counts=True)
    out = np.zeros(op.shape, bool)
    out[op] = cnt[inv] <= RARE
    return out


def _enclosed(dark, pts):
    """Framed: each row of the region has a dark pixel within 2 px left and right of its span, and the region has one
    within 2 px above and below it. A pane between bars passes; a roof eave or a door edge (dark on one side only)
    does not."""
    h, w = dark.shape
    rows, cols = {}, {}
    for y, x in pts:
        rows.setdefault(y, []).append(x)
        cols.setdefault(x, []).append(y)
    for y, xs in rows.items():
        x0, x1 = min(xs), max(xs)
        if not (dark[y, max(0, x0 - 2):x0].any() and dark[y, x1 + 1:min(w, x1 + 3)].any()):
            return False
    y0, y1, x0, x1 = min(rows), max(rows), min(cols), max(cols)
    return bool(dark[max(0, y0 - 2):y0, x0:x1 + 1].any() and dark[y1 + 1:min(h, y1 + 3), x0:x1 + 1].any())


def panes(a):
    """Bool mask of one frame's lit panes. The lamp-bright cores (windows()) are the seeds; a pane is a 4-connected
    region of cores and rare warm tones (PANE_*, RARE) that fits a window (PANE_W x PANE_H, MAX_CLUSTER px) and has a
    dark bar within 2 px on both sides of every row and column (_enclosed). A region that fails keeps only its cores.
    Every region needs a seed: a core, or a bright tone (R >= SEED_R, luminance >= SEED_L: the tavern's pale
    (252,226,146) panes have no core), and a region seeded only by such a tone counts only if it fits. So a pane grows
    from its core over its own darker or paler tones; chimney brick, flowers and timber (never lamp-bright) do not."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    op = a[..., 3] > 0
    dark = op & (lum(a) < DARK)
    core = windows(a)
    L = lum(a)
    warm = op & rare_tones(a) & (r > g) & (g > b)
    tone = warm & (((r - b >= PANE_SAT * r) & (g >= PANE_HUE * r) & (L >= PANE_L))
                   | ((r >= LAMP) & (L >= WHITE_L) & (r - b >= WHITE_SAT * r)))
    seed = core | (tone & (r >= SEED_R) & (L >= SEED_L))
    out = np.zeros_like(core)
    for pts in _components(tone | core, conn8=False):
        if not any(seed[p] for p in pts):
            continue                    # no lamp-bright pixel: brick, flowers, timber
        ys = [p[0] for p in pts]; xs = [p[1] for p in pts]
        fits = (max(xs) - min(xs) < PANE_W and max(ys) - min(ys) < PANE_H and len(pts) <= MAX_CLUSTER
                and _enclosed(dark, pts))
        for p in pts:
            if fits or core[p]:
                out[p] = True
    return out


def hand_mask(a, rects):
    """Bool mask of one frame's hand-placed panes (HAND_PANES): the warm pixels at least GLASS_L bright in `rects`."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    glass = (a[..., 3] > 0) & (r > g) & (g > b) & (lum(a) >= GLASS_L)
    box = np.zeros(glass.shape, bool)
    for x0, y0, x1, y1 in rects:
        box[y0:y1 + 1, x0:x1 + 1] = True
    return glass & box


def mask_of(s, man):
    fr = frames_of(s, man)
    if s in HAND_PANES:
        keep = np.ones(fr[0].shape[:2], bool)
        for a in fr:
            keep &= hand_mask(a, HAND_PANES[s])
        return keep, len(HAND_PANES[s]), len(fr)
    m, n = lit(fr)
    return m, n, len(fr)


def lit(fr):
    """(bool mask, window count) of the lit panes over frames `fr` (RGBA int arrays of one layout): a pixel must be a
    pane in every frame, flames are left out, and clusters over MAX_CLUSTER px are dropped. style_match.py also runs
    this on a converted sprite's full-colour image, before its palette lock."""
    keep = np.ones(fr[0].shape[:2], bool)
    flame = np.zeros_like(keep)
    for a in fr:
        keep &= panes(a)
        for f in flames(a):
            x0, y0, x1, y1 = f["box"]
            box = np.zeros_like(keep)
            box[max(0, y0):y1 + 1, max(0, x0):x1 + 1] = True
            flame |= _dilate(box)
    keep &= ~flame
    out = np.zeros_like(keep)
    n = 0
    for pts in _components(keep):
        if len(pts) > MAX_CLUSTER:
            continue
        n += 1
        for p in pts:
            out[p] = True
    return out, n


def _gap(a, b):
    """The Chebyshev distance between the nearest pixels of two groups (lists of (y, x))."""
    pa = np.array(a)
    pb = np.array(b)
    d = np.abs(pa[:, None, :] - pb[None, :, :]).max(axis=2)
    return int(d.min())


def slot_groups(lit_px):
    """The windows of a bool mask, as lists of (y, x), in slot order (see the module notes): 8-connected groups merged
    when at most MERGE_GAP px apart, ordered bottom-up, then left to right, and capped at MAX_SLOTS (a group past the
    last joins the nearest slot, the lower slot on a tie)."""
    groups = [list(map(tuple, g)) for g in _components(lit_px)]
    # Merge by union-find over the groups' gaps.
    parent = list(range(len(groups)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for i in range(len(groups)):
        for j in range(i + 1, len(groups)):
            if root(i) != root(j) and _gap(groups[i], groups[j]) <= MERGE_GAP:
                parent[root(j)] = root(i)
    merged = {}
    for i, g in enumerate(groups):
        merged.setdefault(root(i), []).extend(g)
    out = sorted(merged.values(), key=lambda g: (-max(p[0] for p in g), min(p[1] for p in g)))
    for g in out[MAX_SLOTS:]:
        k = min(range(MAX_SLOTS), key=lambda i: (_gap(out[i], g), i))
        out[k] = out[k] + g
    return out[:MAX_SLOTS]


def slot_mask(a):
    """(RGBA uint8 array with each opaque pixel's red set to its slot's (k + 1) * 16, slot count) of mask `a`; alpha,
    green, blue and the clear pixels unchanged."""
    out = a.copy()
    groups = slot_groups(a[..., 3] > 127)
    for k, g in enumerate(groups):
        ys, xs = zip(*g)
        out[list(ys), list(xs), 0] = (k + 1) * 16
    return out, len(groups)


def slot_file(path, dry=False):
    """Numbers the windows of the mask at `path` in place (unless `dry`); returns its slot count."""
    a = np.array(Image.open(path).convert("RGBA"))
    out, n = slot_mask(a)
    if not dry:
        Image.fromarray(out, "RGBA").save(path)
    return n


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("sets", nargs="+")
    ap.add_argument("--dry", action="store_true")
    ap.add_argument("--look", action="store_true",
                    help="write glow_mask_look.png (used only in the DAY and NIGHT looks) instead of glow_mask.png")
    ap.add_argument("--slots", action="store_true",
                    help="number the windows of the set's glow_mask.png and glow_mask_look.png (House Life)")
    args = ap.parse_args()
    man = json.loads((B / "manifest.json").read_text())
    for s in args.sets:             # every name is checked before any file is written
        if s not in man or not (B / s / "intact.png").exists():
            sys.exit("%s is not a building set" % s)
        if man[s].get("strip"):
            sys.exit("%s is a strip set: its pieces draw regions wider than one frame, so a mask would stretch" % s)
    for s in [s for s in args.sets if s in HAND_GLASS]:
        # Hand-placed glass is written slotted in one step (with or without --slots): its slots are its listed windows.
        name = "glow_mask_look.png" if args.look else "glow_mask.png"
        n, k = write_hand_glass(s, man, B / s / name, args.dry)
        print("%-16s %4d px %3d windows, %-18s %2d slots (hand-placed glass)" % (s, n, k, name, k))
    args.sets = [s for s in args.sets if s not in HAND_GLASS]
    if args.slots and not args.look:
        # Slots alone: number the windows of the masks already written; nothing is found again.
        for s in args.sets:
            _slot_set(s, args.dry)
        return
    for s in args.sets:
        m, n, nf = mask_of(s, man)
        h, w = m.shape
        assert [w, h] == [int(v) for v in man[s]["size"]], s
        print("%-16s %4d px %3d windows (from %s)" % (s, int(m.sum()), n, "idle strip, %d frames" % nf if nf > 1
                                                       else "intact"))
        if args.dry:
            continue
        o = np.zeros((h, w, 4), np.uint8)
        o[m] = (255, 255, 255, 255)
        Image.fromarray(o, "RGBA").save(B / s / ("glow_mask_look.png" if args.look else "glow_mask.png"))
        if args.slots:
            _slot_set(s, False)


def _slot_set(s, dry):
    for name in ("glow_mask.png", "glow_mask_look.png"):
        p = B / s / name
        if p.exists():
            print("%-16s %-18s %2d slots" % (s, name, slot_file(p, dry)))


if __name__ == "__main__":
    main()
