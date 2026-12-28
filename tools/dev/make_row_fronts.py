"""Draws the other fronts of the Capital's row houses from the approved sprite of each: the same house a storey higher or lower, in another
plaster, under another roof, with another awning. Every state of a set and its light map go through the same steps, so damage, ruins, lit windows
and lamplight on the walls still fit.

  python tools/dev/make_row_fronts.py [--out <folder>]      writes <set>_<n>/ for every row of FRONTS and their manifest entries
"""
import argparse, colorsys, json
from pathlib import Path

import numpy as np
from PIL import Image

OUTLINE = (33, 17, 12)
STATES = ("intact", "damaged", "ruins", "glow_mask")
PLASTER = {"ochre": (1.00, 0.89, 0.68), "rose": (1.01, 0.84, 0.76), "sage": (0.86, 0.93, 0.76), "white": (1.06, 1.08, 1.12), "clay": (0.93, 0.72, 0.55)}
SLATE = ["232a3b", "313c52", "43526d", "546786", "667b9c"]
MOSS = ["26331f", "35472a", "475d36", "5c7646", "728f58"]
TILE = ["55211a", "76281f", "97352a", "b54a32", "c9603f"]
UMBER = ["3e2a1c", "573b27", "755236", "906a48", "a9835c"]


def ramp(names):
    return np.array([[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in names], float)


def storey(a, corner, rise, wall, hang=None, line=True):
    """Repeats (rise > 0) or takes out (rise < 0) the storey whose sill runs through `corner` = (x, y) at the front edge, up both walls at 1 in 2.
    `wall`: the columns the walls stand in; beside them only the eaves move. `hang` = (x, y): left of x something hangs from y down, and stays."""
    h, w = a.shape[:2]
    n = abs(rise)
    out = np.zeros((h + max(rise, 0), w, 4), a.dtype)
    for x in range(w):
        sill = int(round(corner[1] - abs(x - corner[0]) / 2.0))
        if hang and x < hang[0]:
            sill = hang[1]
        col = a[:, x]
        if rise > 0:
            out[:sill, x] = col[:sill]
            if wall[0] <= x < wall[1]:
                out[sill:sill + n, x] = col[sill - n:sill]
            out[sill + n:, x] = col[sill:]
        else:
            out[n:sill, x] = col[:sill - n]
            out[sill:, x] = col[sill:]
    if rise > 0 and line:  # the new storey's outer edges get the dark line every sprite has
        clear = np.pad(out[..., 3] == 0, 1, constant_values=True)
        rim = (out[..., 3] > 0) & (clear[1:-1, :-2] | clear[1:-1, 2:])
        ys, xs = np.mgrid[0:h + n, 0:w]
        sill = corner[1] - np.abs(xs - corner[0]) / 2.0
        out[rim & (ys >= sill - n - 2) & (ys <= sill + n + 1), :3] = OUTLINE
    return out


def recolour(a, keep, new, by=None):
    """Colours the pixels `keep` with the ramp `new`, darkest to lightest as they were."""
    if not keep.any():
        return
    lum = a[..., :3].astype(float) @ (0.30, 0.59, 0.11)
    lo, hi = np.percentile(lum[keep], (2, 98)) if by is None else by
    t = np.clip((lum - lo) / max(hi - lo, 1.0), 0, 1) * (len(new) - 1)
    a[keep, :3] = new[np.round(t[keep]).astype(int)].astype(np.uint8)


def hsv(a):
    f = a[..., :3].astype(float) / 255.0
    mx, mn = f.max(-1), f.min(-1)
    d = np.where(mx > mn, mx - mn, 1)
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    hue = np.where(mx == r, (g - b) / d % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return np.where(mx > mn, hue, 0), np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0), mx


def paint(a, front, line, chimneys):
    """The colours of one front: `maps` = [which colour, its new ramp, above or below the line of the eaves or the sill]. The stone of the ground
    floor, the chimney, the timber and the lit windows stay."""
    hue, sat, val = hsv(a)
    ys, xs = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    solid = a[..., 3] > 0
    above = ys < line[1] - np.abs(xs - line[0]) / 2.0
    stack = np.zeros(solid.shape, bool)
    for at in chimneys:
        stack |= (np.abs(xs - at[0]) < 9) & (ys < at[1] + 17)
    of = {"red": solid & ((hue < 17) | (hue > 350)) & (sat > 0.52) & (val > 0.22),
          "blue": solid & (hue > 200) & (hue < 250) & (sat > np.where(above, 0.22, 0.10)) & (val > 0.16)}
    for colour, new, up in front.get("maps", []):
        recolour(a, of[colour] & (above if up else ~above), ramp(new))
    if "plaster" in front:
        wall = solid & ~stack & (hue > 22) & (hue < 52) & (sat > 0.10) & (sat < 0.42) & (val > 0.52) & (ys < line[1] + front.get("down", 0) - np.abs(xs - line[0]) / 2.0)
        f = a[..., :3].astype(float)
        f[wall] = np.clip(f[wall] * PLASTER[front["plaster"]], 0, 255)
        a[..., :3] = f.astype(np.uint8)


# Which sprite; where its front corner stands at the sill of its top storey (or under its eaves, where no storey changes); how high a storey is;
# the columns of its walls; and what each front changes.
FRONTS = {
    "gpt_patrician": dict(corner=(40, 76), storey=14, wall=(13, 71), fronts=[
        dict(rise=1, plaster="ochre", maps=[("red", SLATE, True), ("blue", TILE, False)]),
        dict(rise=-1, plaster="rose", maps=[("blue", MOSS, False)]),
        dict(rise=0, plaster="white", maps=[("red", UMBER, True), ("blue", TILE, False)])]),
    "gpt_shophouse": dict(corner=(49, 73), storey=13, wall=(21, 92), hang=(21, 52), fronts=[
        dict(rise=1, plaster="rose", maps=[("blue", TILE, True), ("red", MOSS, False)]),
        dict(rise=0, plaster="ochre", maps=[("blue", UMBER, True), ("red", SLATE, False)])]),
    "gpt_rowhouses": dict(corner=(98, 79), storey=0, wall=(0, 135), chimneys=[(80, 21)], fronts=[
        dict(rise=0, plaster="rose", down=23, maps=[("red", SLATE, True), ("blue", TILE, True)]),
        dict(rise=0, plaster="ochre", down=23, maps=[("red", UMBER, True), ("blue", TILE, True)])]),
    "gpt_tenement": dict(corner=(50, 50), storey=0, wall=(0, 99), fronts=[
        dict(rise=0, plaster="clay", down=36, maps=[("red", UMBER, False)])]),
}


def build(out, folder):
    manifest = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    made = {}
    for name, row in FRONTS.items():
        for n, front in enumerate(row["fronts"], 2):
            rise = front["rise"] * row["storey"]
            base = manifest[name]
            for state in STATES:
                a = np.array(Image.open(folder / name / f"{state}.png").convert("RGBA"))
                if state == "ruins":
                    if rise > 0:
                        a = np.vstack([np.zeros((rise, a.shape[1], 4), a.dtype), a])
                elif rise:
                    a = storey(a, row["corner"], rise, row["wall"], row.get("hang"))
                if state in ("intact", "damaged"):
                    line = (row["corner"][0], row["corner"][1] + max(rise, 0))
                    stacks = [base["chimney"]] + row.get("chimneys", [])
                    paint(a, front, line, [(x, y - min(rise, 0)) for x, y in stacks])
                (out / f"{name}_{n}").mkdir(parents=True, exist_ok=True)
                Image.fromarray(a).save(out / f"{name}_{n}" / f"{state}.png")
            # Which way its walls and roof face (tools/dev/face_maps.py finds a roof by its colour, so a front's map is cut from its house's).
            a = np.array(Image.open(folder.parent / "faces" / f"{name}.png").convert("RGBA"))
            faces = out.parent / "faces" if out == folder else out
            Image.fromarray(storey(a, row["corner"], rise, row["wall"], row.get("hang"), False) if rise else a).save(faces / f"{name}_{n}.png")
            e = json.loads(json.dumps(base))
            up = max(rise, 0)
            e["size"][1] += up
            e["anchor"][1] += up
            e["height"] = base["height"] + rise
            if "chimney" in e:
                e["chimney"][1] += up - rise
            made[f"{name}_{n}"] = e
    return made


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", help="write the pictures here and leave the manifest alone")
    args = ap.parse_args()
    home = Path(__file__).resolve().parents[2] / "assets/pixellab/buildings"
    out = Path(args.out) if args.out else home
    entries = build(out, home)
    if not args.out:
        file = home / "manifest.json"
        lines = [k for k in file.read_text(encoding="utf-8").split("\n") if not any(k.startswith(f'\t"{n}":') for n in entries)]
        for name, row in FRONTS.items():  # one line a set, each front after its house
            at = next(i for i, k in enumerate(lines) if k.startswith(f'\t"{name}":'))
            lines[at + 1:at + 1] = [f'\t"{n}": {json.dumps(e)},' for n, e in entries.items() if n.rsplit("_", 1)[0] == name]
        file.write_text("\n".join(lines), encoding="utf-8", newline="\n")
        json.loads(file.read_text(encoding="utf-8"))
    print(len(entries), "fronts:", ", ".join(entries))
