"""Writes the outline of every town tree's picture, for HomeView: which tree would stand before a door or a yard; and of every building's, for
HouseChores: who is hidden behind it.

  python tools/dev/small_decor/tree_shapes.py      writes assets/pixellab/decor/tree_shapes.json and house_shapes.json

{set: [[top, left, right] ...]}: bands of STEP px from the picture's anchor, the crown's own pixels from left to right.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3] / "assets/pixellab"
STEP = 4
LOW = ("BRIDGE", "FIELD", "DOCK")
trees, houses = {}, {}
for folder, starts in (("buildings", ("tree_", "oak_")), ("decor", ("town_oak_", "town_pine_"))):
    man = json.loads((ROOT / folder / "manifest.json").read_text(encoding="utf-8"))
    for name, m in man.items():
        out = trees if name.startswith(starts) and name.rsplit("_", 1)[1].isdigit() else houses
        if out is houses and (folder != "buildings" or m.get("kind") in LOW or m.get("height", 0) < 10):
            continue
        w, h = m["size"]
        a = np.asarray(Image.open(ROOT / folder / name / "intact.png").convert("RGBA"))[:h, :w, 3] > 0
        ax, ay = (int(round(v)) for v in m["anchor"])
        rows = []
        for top in range(-(ay // STEP) * STEP - STEP, h - ay, STEP):
            band = a[max(top + ay, 0):max(top + ay + STEP, 0)]
            cols = np.flatnonzero(band.sum(0) >= 2) if len(band) else []
            if len(cols):
                rows.append([top, int(cols[0]) - ax, int(cols[-1]) + 1 - ax])
        out[name] = rows
for name, out in (("tree", trees), ("house", houses)):
    (ROOT / f"decor/{name}_shapes.json").write_text("{\n" + ",\n".join(f'\t"{k}": {json.dumps(v)}' for k, v in out.items()) + "\n}\n", encoding="utf-8", newline="\n")
    print(len(out), name)
