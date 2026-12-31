"""Clear leaves on the older leafy trees and firs, whose greens ran softly into each other (docs/superpowers/specs/2026-12-31-sharp-objects.md).

Only leaf pixels change: each is moved away from the mean of what is round it (lighter leaves lighter, the gaps between them darker, the gaps less),
then the set's greens are gathered into TONES, one palette for all its pictures, so the frames of an idle strip do not flicker. Outline, trunk and
foot stay as painted. Works from the pictures as they were before (git show BEFORE:<file>), so it can be run again. After it: make_season_trees.py --autumn.

--sheet=<png>: before and after side by side, four times as large, and nothing is written.
"""
import io, os, subprocess, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BEFORE = "292c55da0"
SETS = ["buildings/oak_1", "buildings/oak_2", "buildings/oak_3", "buildings/tree_1", "buildings/tree_2", "buildings/tree_3", "buildings/tree_4",
        "buildings/tree_5", "decor/forest_oak_1", "decor/forest_oak_2", "decor/forest_oak_3", "decor/forest_pine_1", "decor/forest_pine_2",
        "decor/town_oak_1", "decor/town_oak_2", "decor/town_oak_3", "decor/town_pine_1", "decor/town_pine_2"]
FILES = ("intact.png", "idle.png", "damaged.png")
LIGHTER, DARKER, REACH, TONES = 0.55, 0.50, 1.2, 9


def was(path):
    out = subprocess.run(["git", "show", "%s:assets/pixellab/%s" % (BEFORE, path)], cwd=ROOT, capture_output=True)
    return np.asarray(Image.open(io.BytesIO(out.stdout)).convert("RGBA")).copy() if out.returncode == 0 else None


def leaves(a):
    r, g, b = (a[..., i].astype(int) for i in range(3))
    return (a[..., 3] > 0) & (g > r * 1.06) & (g >= b - 14)


def lum(c):
    return c[..., 0] * 0.299 + c[..., 1] * 0.587 + c[..., 2] * 0.114


def apart(a):
    """The leaves moved away from the mean round them."""
    m, whole = leaves(a), (a[..., 3] > 0).astype(float)
    grey = lum(a.astype(float))
    mean = gaussian_filter(grey * whole, REACH) / np.maximum(gaussian_filter(whole, REACH), 1e-3)
    d = grey - mean
    to = np.maximum(grey + np.where(d > 0, LIGHTER, DARKER) * d, 6.0)
    c = a[..., :3].astype(float) * (to / np.maximum(grey, 1.0))[..., None]
    out = a.copy()
    out[m, :3] = np.clip(c[m], 0, 255).round()
    return out, m


def tones(px):
    """TONES colours, by lightness: the mean colour of each band, the bands closer together where most leaves are."""
    g = lum(px.astype(float))
    cut = np.quantile(g, np.linspace(0, 1, TONES + 1))
    even = np.linspace(g.min(), g.max(), TONES + 1)
    cut = (cut + even) / 2.0
    return cut, np.array([px[(g >= lo) & (g <= hi)].mean(0) if ((g >= lo) & (g <= hi)).any() else px.mean(0) for lo, hi in zip(cut, cut[1:])])


def run():
    sheet = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--sheet=")), "")
    shown = []
    for name in SETS:
        pics = {f: was("%s/%s" % (name, f)) for f in FILES}
        done = {f: apart(a) for f, a in pics.items() if a is not None}
        cut, cols = tones(np.concatenate([a[m][:, :3] for a, m in done.values()]))
        for f, (a, m) in done.items():
            k = np.clip(np.searchsorted(cut, lum(a[m].astype(float)[:, :3]), side="right") - 1, 0, TONES - 1)
            a[m, :3] = cols[k].round()
            if sheet == "":
                Image.fromarray(a).save(os.path.join(ROOT, "assets", "pixellab", name, f))
        shown.append((pics["intact.png"], done["intact.png"][0]))
        print("%-22s %s, %d leaf pixels in %d greens" % (name, ", ".join(done), sum(int(m.sum()) for _, m in done.values()), TONES))
    if sheet:
        z, gap = 4, 6
        rows = [shown[:9], shown[9:]]
        w = max(sum(p[0].shape[1] * z + gap for p in r) for r in rows)
        high = [max(p[0].shape[0] for p in r) * z + gap for r in rows]
        s = Image.new("RGB", (w, 2 * sum(high)), (104, 132, 72))
        y = 0
        for r, h in zip(rows, high):
            for i in range(2):
                x = 0
                for p in r:
                    im = Image.fromarray(p[i]).resize((p[i].shape[1] * z, p[i].shape[0] * z), 0)
                    s.paste(im, (x, y), im)
                    x += p[0].shape[1] * z + gap
                y += h
        s.save(sheet)


run()
