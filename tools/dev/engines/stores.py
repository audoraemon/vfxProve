"""What the people of the siege work at (src/game/war/war_folk.gd): the small things of the town's square and of Halcyon's camp, built and drawn as the engines are (wright.py),
half as large again as in life, as the men are. Writes assets/pixellab/warfield/folk.png and folk.json: name -> [x, y, w, h in the sheet, left and top edge from its foot],
each with its own shadow under it.  python tools/dev/engines/stores.py [--show=file]"""
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor
from build import cut, pack
from wright import *

K = 1.45


def sized(w, k):
    for s in w.s:
        s["c"] *= k; s["h"] *= k
    return w


def anvil():
    w = Work(); w.rod((0, 0, 0), (0, 0, 0.52), 0.27, OAK, bands=(0.14,)); w.box(-0.30, 0.26, -0.10, 0.10, 0.66, 0.82, IRON); w.box(-0.12, 0.12, -0.07, 0.07, 0.52, 0.66, IRON)
    w.rod((0.24, 0, 0.75), (0.50, 0, 0.78), 0.055, IRON); return w


def cauldron():
    w = Work(); top = np.array([0, 0, 1.75])
    for a in (20, 140, 260):
        f = np.array([0.72 * np.cos(np.deg2rad(a)), 0.72 * np.sin(np.deg2rad(a)), 0]); w.rod(f, top + (top - f) * 0.10, 0.05, GREY, seed=a)
    w.rod((0, 0, 1.0), (0, 0, 1.72), 0.025, IRON); w.ball((0, 0, 0.66), 0.36, IRON); w.rod((0, 0, 0.70), (0, 0, 0.96), 0.34, IRON); w.rod((0, 0, 0.955), (0, 0, 0.975), 0.28, EARTH)
    for a in (0, 60, 120):
        d = np.array([np.cos(np.deg2rad(a)), np.sin(np.deg2rad(a)), 0]) * 0.42; w.rod(-d + (0, 0, 0.08), d + (0, 0, 0.10), 0.07, OAK, seed=a)
    return w


def altar():
    w = Work(); w.box(-0.34, 0.34, -0.72, 0.72, 0, 0.84, CLOTH, fold=9.0)
    w.box(-0.36, 0.36, -0.74, 0.74, 0.62, 0.70, GOLD)
    w.box(-0.04, 0.04, -0.04, 0.04, 0.84, 1.52, GOLD); w.box(-0.04, 0.04, -0.20, 0.20, 1.24, 1.33, GOLD)
    for y in (-0.52, 0.52):
        w.rod((0.05, y, 0.84), (0.05, y, 1.14), 0.05, CLOTH); w.rod((0.05, y, 1.14), (0.05, y, 1.20), 0.03, GOLD)
    return w


def blanket(k):
    w = Work(); R = turn("z", -45); q = lambda x, y, z: R @ np.array([x, y, z], float)
    w.add("box", q(0, 0, 0.01), R, (0.98, 0.52, 0.015), (SACK, EARTH, CLOTH)[k], seed=7 + k)
    w.add("box", q(-0.76, 0, 0.03), R, (0.14, 0.34, 0.03), CLOTH if k != 2 else SACK); return w


def sheaf():
    w = Work(); gen = np.random.default_rng(5); w.rod((0, 0, 0), (0, 0, 0.62), 0.28, OAK, bands=(-0.18, 0.18))
    for i in range(15):
        a, r = 2.4 * i, 0.06 + 0.014 * i; x, y = r * np.cos(a), r * np.sin(a); t = np.array([x * 1.5, y * 1.5, 1.15 + 0.16 * gen.random()])
        w.rod((x, y, 0.5), t, 0.022, CUT); w.rod(t, t + (x * 0.15, y * 0.15, 0.15), 0.045, CLOTH if i % 3 else HIDE)
    return w


def stones():
    w = Work(); gen = np.random.default_rng(9)
    for i, (x, y) in enumerate(((-.36, -.34), (0, -.38), (.36, -.30), (-.38, .04), (.02, 0), (.38, .06), (-.30, .38), (.06, .36), (.38, .40))):
        w.ball((x, y, 0.17), 0.20 + 0.03 * gen.random(), STONE, seed=i)
    for i, (x, y) in enumerate(((-.17, -.16), (.18, -.14), (-.14, .20), (.2, .2))):
        w.ball((x, y, 0.44), 0.19 + 0.03 * gen.random(), STONE, seed=20 + i)
    w.ball((0, 0, 0.70), 0.18, STONE, seed=31); return w


def forge():
    w = Work(); w.box(-0.42, 0.42, -0.62, 0.62, 0, 0.66, STONE); w.box(-0.42, -0.20, -0.62, 0.62, 0.66, 1.35, STONE, seed=4); w.box(-0.18, 0.36, -0.48, 0.48, 0.64, 0.70, "char")
    for i in range(7):
        w.ball((0.10 + 0.14 * ((i * 5) % 3 - 1), -0.33 + 0.11 * i, 0.70), 0.09, "char", seed=i)
    return w


def line():
    """A length of the horses' line: a post and the rope to the next, along x."""
    w = Work(); w.rod((0, 0, -0.1), (0, 0, 1.15), 0.07, OAK); far = 1.15 * UNIT / K
    p = [np.array([far * i / 6, 0, 0.98 - 0.26 * (1 - (2 * i / 6 - 1) ** 2)]) for i in range(7)]
    for a, b in zip(p, p[1:]):
        w.rod(a, b, 0.035, ROPE)
    return w


def table():
    w = Work(); w.box(-0.38, 0.38, -0.95, 0.95, 0.62, 0.69, OAK, plank=0.25)
    for y in (-0.7, 0.7):
        for s in (-1, 1):
            w.rod((0.34 * s, y, 0), (-0.20 * s, y, 0.62), 0.045, GREY)
    for i, (x, y) in enumerate(((-.1, -.6), (.12, -.38), (-.12, -.16))):
        w.ball((x, y, 0.77), 0.12, "sack", seed=i)
    w.rod((0.1, 0.25, 0.69), (0.1, 0.25, 0.92), 0.10, HIDE); w.rod((-0.1, 0.55, 0.69), (-0.1, 0.55, 0.82), 0.07, GREY); w.rod((0.15, 0.68, 0.69), (0.15, 0.68, 0.82), 0.07, GREY); return w


def bench():
    w = Work(); w.rod((0, -0.75, 0.17), (0, 0.75, 0.17), 0.19, GREY); w.rod((0, 0.75, 0.17), (0, 0.78, 0.17), 0.17, CUT); return w


def sacks():
    w = Work()
    for i, (x, y, z, r) in enumerate(((-.3, -.3, .2, .28), (.15, -.42, .2, .27), (.1, .1, .2, .29), (-.38, .25, .2, .26), (-.08, -.15, .55, .26))):
        w.ball((x, y, z), r, SACK, seed=i)
    return w


def trough():
    w = Work(); w.box(-0.85, 0.85, -0.26, 0.26, 0, 0.42, GREY, plank=0.2); w.box(-0.77, 0.77, -0.18, 0.18, 0.40, 0.44, IRON); return w


def chunk(k):
    """A block out of the wall, on its way down."""
    w = Work(); gen = np.random.default_rng(60 + k); R = turn("z", 90 * gen.random()) @ turn("x", 50 * gen.random()); h = np.array([0.17, 0.13, 0.11]) * (1.0 + 0.35 * (k % 3))
    w.add("box", (0, 0, 0.3), R, h, STONE, seed=k); w.add("box", R @ (h * (0.5, -0.4, 0.5)) + (0, 0, 0.3), R @ turn("z", 30), h * 0.75, STONE, seed=k + 9); return w


THINGS = {**{"chunk_%d" % k: (lambda k=k: chunk(k)) for k in range(6)}, "anvil": anvil, "cauldron": cauldron, "altar": altar, "blanket_a": lambda: blanket(0), "blanket_b": lambda: blanket(1), "blanket_c": lambda: blanket(2), "sheaf": sheaf, "stones": stones,
          "forge": forge, "line": line, "table": table, "bench": bench, "sacks": sacks, "trough": trough}


def made(name):
    w = sized(THINGS[name](), 1.05 if name == "sheaf" else K); at = (50, 50); pic = render(w, (110, 90), at)[0]; dark = shadow(w, (110, 90), at)
    out = np.zeros(pic.shape); out[..., :3] = (18, 14, 26); out[..., 3] = np.round(dark * 3) / 3 * 255 * 0.45
    if name.startswith("chunk"):
        out[..., 3] = 0
    on = pic[..., 3] > 0; out[on] = pic[on]
    if name == "blanket_a":                                                     # (dyed red: undyed cloth is the colour of the town's paving)
        dyed = on & (pic[..., 0] - pic[..., 2] > 34); pic[dyed, :3] *= (0.64, 0.43, 0.42); out[on] = pic[on]
    if name.startswith("blanket"):                                              # (cloth on the ground has no hard line round it)
        ink = on & (np.abs(pic[..., :3] - INK).sum(-1) < 24); out[ink, :3] = np.median(pic[on & ~ink][:, :3], 0) * 0.62
        gen = np.random.default_rng(ord(name[-1])); ys, xs = np.nonzero(on); wave = np.round(np.cumsum(gen.normal(0, 0.45, 90))) % 3  # (its edge lies as cloth lies)
        for yy, xx in zip(ys, xs):
            col = ys[xs == xx]; row = xs[ys == yy]
            if yy < col.min() + wave[xx % 90] - 1 or yy > col.max() - wave[(xx + 31) % 90] + 1 or min(xx - row.min(), row.max() - xx) < wave[(yy * 3) % 90] - 1:
                out[yy, xx, 3] = 0
    p, x, y = cut(out, out[..., 3] > 12); return name, p, x - at[0], y - at[1]


def main():
    with ProcessPoolExecutor(4) as pool:
        rows = list(pool.map(made, THINGS))
    img, at = pack(rows, 256); root = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../assets/pixellab/warfield"))
    sheet = Image.fromarray(img, "RGBA"); sheet.save(os.path.join(root, "folk.png"), optimize=True)
    open(os.path.join(root, "folk.json"), "w", newline="\n").write(json.dumps({k: [int(v) for v in at[k]] for k in sorted(at)}, indent=1))
    print(sheet.size, {k: at[k][2:4] for k in at})
    for a in sys.argv[1:]:
        if a.startswith("--show="):
            big = Image.new("RGB", sheet.size, (126, 124, 122)); big.paste(sheet, (0, 0), sheet); big.resize((sheet.width * 5, sheet.height * 5), 0).save(a[7:])


if __name__ == "__main__":
    main()
