"""The mills, the barn and the landing stage with painted plaster, tiles, slates and planks (concepts/street/, on flat magenta). Each sheet was painted over
a plan of the building the game had (plan_<name>.png, plans.json: where each state stands on the sheet and how many sheet pixels make one of the game's).
Here the paint is laid back on that plan pixel for pixel: the outline, the corners, the lit windows and the size stay the old ones, so shadows, light,
collapse and the ground plan hold. The mills' sails and wheel turn over it as before (ref_convert/mills.py draws them).
docs/superpowers/specs/2027-01-01-rich-objects.md. Run: python -X utf8 tools/dev/make_painted_buildings.py [--only=barn] [--out=DIR]   (then Godot --import)"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parent / "ref_convert"))
import bridges  # noqa: E402
import make_street_things as things  # noqa: E402
import decor_water  # noqa: E402
import mills  # noqa: E402

STATES = ("intact", "damaged", "ruins")
PLANS = json.loads((things.SHEETS / "plans.json").read_text(encoding="utf-8"))
# name: the painted sheet, the strength of colour and light aimed at (whole, struck, fallen)
SETS = {
    "windmill": dict(sheet="mill_a", sat=0.42, lum=(0.50, 0.48, 0.40)),
    "watermill": dict(sheet="mill_b", sat=0.50, lum=(0.37, 0.35, 0.30), warm=(1.14, 1.05, 0.90)),
    "barn": dict(sheet="barn_a", sat=0.46, lum=(0.36, 0.34, 0.24)),
    "dock": dict(sheet="dock_a", sat=0.44, lum=(0.38, 0.38, 0.36)),
    "boat_1": dict(sheet="boats_a", sat=0.50, lum=(0.30,), vessel=lambda k: decor_water.boat(True)[0]),
    "boat_2": dict(sheet="boats_a", sat=0.50, lum=(0.30,), vessel=lambda k: decor_water.boat(False)[0]),
    "ship": dict(sheet="boats_a", sat=0.42, lum=(0.43,), vessel=lambda k: decor_water.ship(k)[0], frames=4),
}


def plan(name, k):
    """The old picture of state `k` as the plan shows it: its colours and which pixels are its own."""
    p = PLANS[name]
    z, (x, y), (x0, y0, x1, y1) = p["zoom"], p["at"][k], p["box"]
    a = np.asarray(Image.open(things.SHEETS / f"plan_{p.get('plan', name)}.png").convert("RGB")).astype(int)
    a = a[y + z // 2:y + z * (y1 - y0):z, x + z // 2:x + z * (x1 - x0):z]
    return a, ~((a[..., 0] == 255) & (a[..., 1] == 0) & (a[..., 2] == 255))


def fitted(name, k):
    """The paint of state `k` on the plan's own pixels: stretched the few pixels it strayed until the two outlines lie on each other best."""
    p = PLANS[name]
    z, (x, y) = p["zoom"], p["at"][k]
    _, on = plan(name, k)
    a, cover = things.sheet(SETS[name]["sheet"])
    H, W = cover.shape
    ys, xs = np.where(on)
    want = np.array([x + xs.min() * z, y + ys.min() * z, x + (xs.max() + 1) * z, y + (ys.max() + 1) * z], float)
    pad = 24
    near = np.zeros_like(cover, bool)
    near[int(max(want[1] - pad, 0)):int(want[3] + pad), int(max(want[0] - pad, 0)):int(want[2] + pad)] = True
    m = np.where(near, cover, 0)
    my, mx = np.where(m > 0.5)
    have = np.array([np.percentile(mx, 0.05), np.percentile(my, 0.05), np.percentile(mx, 99.95) + 1, np.percentile(my, 99.95) + 1], float)

    def look(box, src, step):
        """`src` read at each of the plan's pixels (step x step times), the paint's box laid on the plan's."""
        gy, gx = np.mgrid[0:on.shape[0] * step, 0:on.shape[1] * step]
        px = (x + (gx + 0.5) * z / step - want[0]) / (want[2] - want[0]) * (box[2] - box[0]) + box[0] - 0.5
        py = (y + (gy + 0.5) * z / step - want[1]) / (want[3] - want[1]) * (box[3] - box[1]) + box[1] - 0.5
        return nd.map_coordinates(src, [py, px], order=1, mode="constant")

    def off(box):
        return np.abs(look(box, m, 1) - on).sum()
    best, box = off(have), have
    for step in (6, 3, 1.5):
        moved = True
        while moved:
            moved = False
            for i in range(4):
                for d in (-step, step):
                    b = box.copy()
                    b[i] += d
                    o = off(b)
                    if o < best - 1e-6:
                        best, box, moved = o, b, True
    n = min(z, 6)
    w = look(box, m, n)
    P = np.stack([look(box, a[..., c] * m, n) for c in range(3)], -1)
    h_, w_ = on.shape
    pool = lambda q: q.reshape(h_, n, w_, n, *q.shape[2:]).mean((1, 3))
    w, P = pool(w), pool(P)
    P = P / np.maximum(w, 1e-3)[..., None]
    if (on & (w < 0.4)).any():  # the paint falls short of the outline: the nearest paint
        at = nd.distance_transform_edt(w < 0.4, return_distances=False, return_indices=True)
        P = P[at[0], at[1]]
    print("  %s %s: %.1f %% of the outline off, box moved %s" % (name, STATES[k], best / on.sum() * 100, np.round((box - want) / z, 1)))
    return P, on


def painted(name):
    """The three states in one set of colours, the lit windows as they were."""
    s = SETS[name]
    parts = []
    for k in range(len(PLANS[name]['at'])):
        P, on = fitted(name, k)
        P = things.tone(P, on, s["sat"], s["lum"][k])
        if "warm" in s:  # plaster painted too grey: its light, colourless pixels turn toward cream
            hi = P.max(-1)
            grey = np.clip((0.34 - (hi - P.min(-1)) / np.maximum(hi, 1)) / 0.10, 0, 1) * np.clip((hi - 90) / 40, 0, 1)
            P = np.clip(P * (1 + (np.array(s["warm"]) - 1) * grey[..., None]), 0, 255)
        parts.append((P, on))
    h, w = parts[0][1].shape
    strip = things.few(np.concatenate([p[0] for p in parts], 1), np.concatenate([p[1] for p in parts], 1))
    out = []
    for k in range(len(PLANS[name]['at'])):
        im = strip[:, k * w:(k + 1) * w].astype(float)
        old, _ = plan(name, k)
        lit = (old[..., 0] > 225) & (old[..., 1] > 150) & (old[..., 1] < 200) & (old[..., 2] < 90)
        im[lit, :3] = old[lit]
        out.append(im)
    return out


def weathered():
    """The sails, the wheel and its water in the colours of old wood, worn cloth and the river, not of the drawn mills."""
    mills.WOOD, mills.WOOD_LT, mills.WOOD_DK = (np.array(v, float) for v in ((116, 82, 52), (146, 108, 70), (78, 54, 36)))
    mills.STOCK, mills.WHEEL_IN = np.array([74, 52, 36.0]), np.array([42, 33, 27.0])
    mills.CLOTH, mills.CLOTH_SH = np.array([222, 207, 176.0]), np.array([198, 180, 148.0])
    mills.WATER, mills.WATER_LT, mills.FOAM = np.array([52, 92, 116.0]), np.array([84, 128, 150.0]), np.array([200, 218, 224.0])


def main():
    weathered()
    args = dict(a.lstrip("-").split("=", 1) for a in sys.argv[1:] if "=" in a)
    out = Path(args["out"]) if "out" in args else things.ART / "buildings"
    things.COLOURS = 56
    for name in args.get("only", ",".join(SETS)).split(","):
        body = painted(name)
        x0, y0, x1, y1 = PLANS[name]["box"]
        if "vessel" in SETS[name]:  # the ropes, the pennant in the wind and the line on the water lie over the paint as they were drawn
            old, _ = plan(name, 0)
            strip = []
            for k in range(SETS[name].get("frames", 1)):
                drawn = np.asarray(SETS[name]["vessel"](k).convert("RGBA")).astype(float)
                c = np.zeros_like(drawn)
                c[y0:y1, x0:x1] = body[0]
                bare = np.zeros_like(drawn)
                bare[y0:y1, x0:x1, :3] = old
                bare[y0:y1, x0:x1, 3] = np.where(body[0][..., 3] > 0, 255, 0)
                c = bridges.outline(c)
                over = (drawn[..., 3] > 0) & ((np.abs(drawn[..., :3] - bare[..., :3]).max(-1) > 6) | (bare[..., 3] == 0))
                c[over] = drawn[over]
                strip.append(c)
            to = (out if "out" in args else things.ART / "decor") / name
            to.mkdir(parents=True, exist_ok=True)
            Image.fromarray(np.concatenate(strip, 1).astype("uint8"), "RGBA").save(to / "intact.png")
            print(name, "written")
            continue
        if name in mills.SETS:
            def whole(state, frame=0, bare=False, name=name, body=body):
                c = np.zeros((mills.CH, mills.CW, 4))
                c[y0:y1, x0:x1] = body[STATES.index(state)]
                A = mills.A0
                if name == "windmill":
                    mills.over(c, mills.fallen_sail(A) if state == "ruins" else mills.sails(A, frame if state == "intact" else 0, broken=state == "damaged"))
                elif not bare:
                    fallen = state == "ruins"
                    f = frame if state == "intact" else 0
                    mills.race(c, A, f, mills.wheel(A, f, broken=state != "intact", stub=fallen), with_foam=not fallen)
                return c, A
            mills.DRAW[name] = whole
            if name == "watermill":
                mills.watermill = whole
            mills.make(name, out)
            continue
        (out / name).mkdir(parents=True, exist_ok=True)
        for k, state in enumerate(STATES):
            w, h = json.loads((things.ART / "buildings/manifest.json").read_text(encoding="utf-8"))[name]["size"]
            c = np.zeros((h, w, 4))
            c[y0:y1, x0:x1] = body[k]
            Image.fromarray(bridges.outline(c).astype("uint8"), "RGBA").save(out / name / f"{state}.png")
        print(name, "written")


if __name__ == "__main__":
    main()
