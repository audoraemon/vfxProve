"""The town's towers, manned: on their bare roofs a trapdoor, spears and swords in racks, arrows in a barrel, stones to throw, rope, a table (painted:
concepts/street/roof_a.png), each of the nine tower pictures its own; here and there a block of the wall was replaced and is still paler; and their
banners hang in blues that sun and rain have worn differently. The plain pictures lie in concepts/street/towers/; the things are painted into the
sprites, so a tower that is struck, cut or falls takes them along and nothing more is drawn. Their face maps learn of them too: in winter the snow lies
on the roof and on the tops of the things, not on the fire and its stand.
docs/superpowers/specs/2027-01-01-rich-objects.md. Run: python -X utf8 tools/dev/furnish_towers.py [--out=DIR]   (then Godot --import)"""
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_street_things as things  # noqa: E402

PLAIN = things.SHEETS / "towers"
# name: its cell on the sheet, height in px, strength of colour, lightness
GEAR = {
    "hatch_open": ((0, 0), 16, 0.50, 0.33), "hatch": ((1, 0), 11, 0.50, 0.36), "spears": ((2, 0), 21, 0.44, 0.37), "swords": ((3, 0), 20, 0.44, 0.35),
    "arrows": ((0, 1), 15, 0.48, 0.36), "stones": ((1, 1), 9, 0.18, 0.42), "rope": ((2, 1), 12, 0.50, 0.38), "firewood": ((3, 1), 11, 0.46, 0.38),
    "table": ((0, 2), 14, 0.50, 0.36), "cauldron": ((1, 2), 14, 0.34, 0.27), "shields": ((2, 2), 12, 0.42, 0.33), "tarp": ((3, 2), 12, 0.36, 0.35),
}
# tower: its things (which, the middle of its foot in the picture), its banner (strength of colour, lightness)
SMALL = [(49, 41), (77, 41)]
LARGE = [(88, 36), (52, 48), (95, 48)]    # back to front
TOWERS = {
    "town_tower": (["arrows", "spears"], (0.72, 0.92)), "town_tower_e": (["hatch", "stones"], (0.86, 0.80)),
    "town_tower_s": (["rope", "swords"], (0.8, 0.9)), "town_tower_e_hi": (["stones", "hatch_open"], (0.60, 0.98)),
    "town_tower_s_hi": (["table", "arrows"], (0.8, 0.9)), "town_tower_corner": (["hatch", "spears", "tarp"], (0.80, 1.0)),
    "town_tower_corner_e": (["table", "swords", "stones"], (0.62, 1.1)), "town_tower_corner_s": (["hatch_open", "shields", "firewood"], (0.76, 0.9)),
    "town_tower_corner_e_s": (["spears", "rope", "arrows"], (0.8, 0.9)),
}


def gear(name):
    cell, h, sat, lum = GEAR[name]
    raw, on = things.shrink(*things.cut(dict(sheet="roof_a", grid=(4, 3), cell=cell)), h)
    return things.few(things.tone(raw, on, sat, lum), on)


def mended(a, seed, many):
    """A few blocks of the wall, each a patch of one stone between its dark joints, laid new: paler and warmer."""
    from scipy import ndimage as nd
    L = a[..., :3] @ [0.299, 0.587, 0.114]
    stone = (a[..., 3] > 0) & (np.ptp(a[..., :3], axis=-1) < 48)
    near = nd.median_filter(L, 7)
    lab, n = nd.label(stone & (L > near - 7))
    boxes = nd.find_objects(lab)
    size = nd.sum(stone, lab, range(1, n + 1))
    fit = [k for k in range(n) if 24 <= size[k] <= 90 and boxes[k][0].start > 68 and boxes[k][0].stop < a.shape[0] - 26
           and size[k] > 0.45 * (boxes[k][0].stop - boxes[k][0].start) * (boxes[k][1].stop - boxes[k][1].start)]
    m = np.zeros(L.shape, bool)
    for k in random.Random(seed).sample(fit, min(many, len(fit))):
        m |= lab == k + 1
    return m


def bare(face, on, moving, still):
    """The face map with no snow on the things (`on`), the fire (`moving`) and its dark stand: their normals point the same way and are too short for
    the shader to call them a roof (structure_sprite.gdshader, `up`). What is three pixels wide keeps its top two, where the snow lies."""
    fy, fx = np.nonzero(moving[:75])
    ys, xs = np.mgrid[:on.shape[0], :on.shape[1]]
    near = (xs > fx.min() - 4) & (xs < fx.max() + 4) & (ys > fy.min()) & (ys < fy.max() + 17)
    dark = (still[..., :3] @ [0.299, 0.587, 0.114] < 60) & (face[..., 3] == 205)
    top = on & ~np.roll(on, 2, 0)
    top &= np.roll(top, 1, 1) & np.roll(top, -1, 1)
    m = (on & ~top) | (near & (dark | moving))
    n = face[m, :3] / 255.0 * [2, 2, 1] - [1, 1, 0]
    n *= 0.2 / np.maximum(n[:, 2:], 0.2)
    face[m, :3] = np.round((n + [1, 1, 0]) / [2, 2, 1] * 255.0)
    return face


def furnish(name, out, faces):
    what, (sat, light) = TOWERS[name]
    spots = LARGE if "corner" in name else SMALL
    n = 6
    strip = np.asarray(Image.open(PLAIN / name / "idle.png").convert("RGBA")).astype(float)
    w = strip.shape[1] // n
    frames = [strip[:, k * w:(k + 1) * w].copy() for k in range(n)]
    moving = np.ptp(np.stack(frames), axis=0).max(-1) > 0     # the fire and the cloth
    stills = {f: np.asarray(Image.open(PLAIN / name / f"{f}.png").convert("RGBA")).astype(float) for f in ("intact", "damaged")}
    fresh = mended(frames[0], sum(map(ord, name)), 7) & ~moving
    got = [(gear(g), x, y) for g, (x, y) in zip(what, spots)]
    things_at = np.zeros(moving.shape, bool)
    face = np.asarray(Image.open(PLAIN / name / "face.png").convert("RGBA")).astype(float)
    still = frames[0].copy()
    for a in frames + list(stills.values()):
        a[fresh, :3] = np.clip(a[fresh, :3] * [1.17, 1.14, 1.06], 0, 235)
        r, g, b = (a[..., k] for k in range(3))
        cloth = (a[..., 3] > 0) & (b > r + 40) & (b > g + 20)
        L = a[..., :3] @ [0.299, 0.587, 0.114]
        a[cloth, :3] = np.clip((L[..., None] + (a[..., :3] - L[..., None]) * sat) * light, 0, 255)[cloth]
        for p, x, y in got:
            h, wide = p.shape[:2]
            x0, y0 = x - wide // 2, y - h
            ys, xs = np.mgrid[:a.shape[0], :a.shape[1]]
            shade = (((xs - x - 2.5) / (wide * 0.56)) ** 2 + ((ys - y + 2) / 3.6) ** 2 < 1) & (a[..., 3] > 0) & ~moving   # the sun is on the upper left
            a[shade, :3] *= 0.70
            on = p[..., 3] > 0
            spot = a[y0:y, x0:x0 + wide]
            on = on & ~moving[y0:y, x0:x0 + wide]
            spot[on] = p[on]
            things_at[y0:y, x0:x0 + wide] |= on
    to = out / name
    to.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.concatenate(frames, 1).astype("uint8"), "RGBA").save(to / "idle.png")
    for f, a in stills.items():
        Image.fromarray(a.astype("uint8"), "RGBA").save(to / f"{f}.png")
    faces.mkdir(parents=True, exist_ok=True)
    Image.fromarray(bare(face, things_at, moving, still).astype("uint8"), "RGBA").save(faces / f"{name}.png")
    print(name, what, int(fresh.sum()), "px of new stone")


if __name__ == "__main__":
    args = dict(a.lstrip("-").split("=", 1) for a in sys.argv[1:] if "=" in a)
    for t in TOWERS:
        furnish(t, Path(args["out"]) if "out" in args else things.ART / "buildings", Path(args["out"]) / "faces" if "out" in args else things.ART / "faces")
