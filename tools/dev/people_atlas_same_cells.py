"""Print whether two builds of the people atlas hold the same cells (Crusade War 4 C3: adding the footman's crew rows must not touch any other design).

    people_atlas_same_cells.py OLD_ATLAS OLD_MANIFEST NEW_ATLAS NEW_MANIFEST

For every design it compares the block and silhouette pixels of the 68 rows every design has (the footman's silhouette block moved down below its three new rows, so it is
compared by its own position in each manifest) and the manifest entry (the footman's entry is expected to differ: sil, own and the new frame rows). Exit 1 on any difference.
"""
import json
import sys

from PIL import Image, ImageChops

OLD_ATLAS, OLD_MAN, NEW_ATLAS, NEW_MAN = sys.argv[1:5]
old = Image.open(OLD_ATLAS).convert("RGBA")
new = Image.open(NEW_ATLAS).convert("RGBA")
om = json.load(open(OLD_MAN, encoding="utf-8"))
nm = json.load(open(NEW_MAN, encoding="utf-8"))
cell = om["cell"][0]
w, h = 8 * cell, 68 * cell
bad = 0
for name, e in sorted(om["designs"].items()):
    ne = nm["designs"][name]
    for key in ("block", "sil"):
        a = old.crop((e[key][0], e[key][1], e[key][0] + w, e[key][1] + h))
        b = new.crop((ne[key][0], ne[key][1], ne[key][0] + w, ne[key][1] + h))
        if ImageChops.difference(a, b).getbbox() is not None:
            print("DIFF cells", name, key)
            bad += 1
    if name != "crusader_footman" and e != ne:
        print("DIFF manifest entry", name)
        bad += 1
print("designs compared: %d, differences: %d" % (len(om["designs"]), bad))
print("footman: sil %s -> %s, own %d -> %d, new rows %s" % (om["designs"]["crusader_footman"]["sil"], nm["designs"]["crusader_footman"]["sil"],
      om["designs"]["crusader_footman"]["own"], nm["designs"]["crusader_footman"]["own"],
      sorted(set(nm["designs"]["crusader_footman"]["frames"]) - set(om["designs"]["crusader_footman"]["frames"]))))
sys.exit(1 if bad else 0)
