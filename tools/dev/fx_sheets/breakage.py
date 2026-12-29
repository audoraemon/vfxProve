"""The colour of what each building breaks into (src/environment/art/breakage.gd): its roof's, or its upper stones', read off its own
picture. Writes assets/fx/breakage.json: {set: colour}. Run after a set's art changes: python tools/dev/fx_sheets/breakage.py"""
import json, os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
SETS = os.path.join(ROOT, "assets/pixellab/buildings")
BROKEN = ("HOUSE", "TEMPLE", "KEEP", "CASTLE_WALL", "GATE", "BARRACKS")


def hexed(px):
    return "%02x%02x%02x" % tuple(int(round(v)) for v in px)


def tone(px, low, high):
    """The usual colour of the pixels between two shares of brightness."""
    lum = px @ np.array([0.3, 0.59, 0.11])
    a, b = np.quantile(lum, [low, high])
    return np.median(px[(lum >= a) & (lum <= b)], axis=0)


out = {}
for name, m in sorted(json.load(open(os.path.join(SETS, "manifest.json"), encoding="utf8")).items()):
    if m.get("kind") not in BROKEN:
        continue
    p = os.path.join(SETS, name, "intact.png")
    if not os.path.exists(p):
        continue
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    ys, xs = np.nonzero(a[..., 3] > 128)
    top, foot = ys.min(), ys.max()
    t = (ys - top) / max(1, foot - top)
    px = a[ys, xs, :3]
    out[name] = hexed(tone(px[(t > 0.08) & (t < 0.42)], 0.40, 0.85))
with open(os.path.join(ROOT, "assets/fx/breakage.json"), "w", newline="\n") as f:
    f.write("{\n" + ",\n".join('"%s": %s' % (k, json.dumps(v)) for k, v in out.items()) + "\n}\n")
print(len(out))
