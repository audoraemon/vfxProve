from wright import *

"""The field works, in lengths of 3.3 m that stand side by side along y with the enemy at -x: a row of sharpened stakes, and a barricade of
trunks, cart wheels, a cart and barrels. We see them from our own side."""
HALF = 1.66


def bank(w, x, gen, high=0.42):
    """Earth thrown up along the foot."""
    for y in np.arange(-HALF + 0.1, HALF, 0.30):
        for side in (-0.28, 0.12, 0.42):
            r = high * (1.0 + 0.5 * gen.random()); w.ball((x + side + 0.3 * (gen.random() - 0.5), y + 0.3 * (gen.random() - 0.5), -r * (0.50 + 0.38 * gen.random() + abs(side) * 0.35)), r, EARTH)


def stakes(k, broken=False):
    w = Work(); gen = np.random.default_rng(40 + k); bank(w, 0.62, gen, 0.40)
    w.rod((-0.12, -HALF - 0.1, 0.86), (-0.12, HALF + 0.1, 0.86 - (0.5 if broken else 0)), 0.11, OAK)
    for y in (-1.15, 1.1):
        w.rod((0.30, y - 0.5, 0.0), (-0.38, y + 0.42, 1.25), 0.085, OAK); w.rod((0.30, y + 0.5, 0.0), (-0.38, y - 0.42, 1.25), 0.085, OAK)
        w.rod((-0.12, y - 0.13, 0.86), (-0.12, y + 0.13, 0.86), 0.16, ROPE)
    for i in range(5):
        y = -1.36 + 0.68 * i + 0.16 * (gen.random() - 0.5); a = np.deg2rad(40 + 9 * gen.random()); n = 2.75 + 0.35 * gen.random(); r = 0.115 + 0.02 * gen.random()
        foot = np.array([0.98, y, -0.12]); way = np.array([-np.cos(a), 0.10 * (gen.random() - 0.5), np.sin(a)]); way /= np.linalg.norm(way); cut = 1.0
        if broken:
            q = gen.random()
            if q < 0.45:
                cut = 0.42 + 0.2 * gen.random()                                                  # snapped off
            elif q < 0.8:
                way = np.array([-np.cos(a * 0.15), 0.9 * (gen.random() - 0.5), 0.06]); way /= np.linalg.norm(way); foot[2] = 0.12     # trodden flat
        end = foot + way * n * cut; w.rod(foot, end, r, OAK if i % 2 else GREY, seed=i * 3 + k)
        if cut == 1.0:                                                                          # the point, cut fresh
            w.rod(end, end + way * 0.24, r * 0.72, CUT); w.rod(end + way * 0.24, end + way * 0.46, r * 0.36, CUT)
        else:
            w.rod(end, end + way * 0.10, r * 0.6, CUT)
    return w


def trunks(w, rows, gen, x=0.0, short=0.0):
    z = 0.0
    for i in range(rows):
        r = 0.27 - 0.025 * i + 0.03 * gen.random(); z += r if i == 0 else 2 * r * 0.93 if i else 0
        a, b = -HALF - 0.12 * gen.random(), HALF + 0.12 * gen.random()
        if i == rows - 1 and short:
            a += short
        w.rod((x + 0.10 * (gen.random() - 0.5), a, z), (x + 0.10 * (gen.random() - 0.5), b, z + 0.06 * (gen.random() - 0.5)), r, OAK if i % 2 else GREY, seed=int(100 * gen.random()))
    return z


def posts(w, gen, high=2.1):
    for y in (-1.25, 1.25):
        for x in (-0.36, 0.36):
            w.rod((x, y, -0.1), (x + 0.05 * (gen.random() - 0.5), y, high + 0.25 * gen.random()), 0.105, OAK, seed=9)
        w.rod((-0.40, y, 1.62), (0.40, y, 1.62), 0.10, ROPE)


def barricade(k, state="whole"):
    """k: 0 trunks, 1 trunks and a cart wheel, 2 an overturned cart, 3 barrels and sacks. state: half (going up), whole, hurt."""
    w = Work(); gen = np.random.default_rng(70 + k); half, hurt = state == "half", state == "hurt"
    bank(w, -0.62, gen, 0.44); posts(w, gen, 1.5 if half else 2.1)
    if k in (0, 1):
        trunks(w, 2 if half else 3 if hurt else 4, gen, short=1.5 if hurt else 0.7 if k else 0.0)
    if k == 1 and not half:
        R = turn("y", -14) @ np.stack([(1, 0, 0), (0, 1, 0), (0, 0, 1)], 1); c = np.array([0.66, -0.35 if not hurt else 0.5, 0.92])
        w.add("rod", c, R, (0.09, 0.92, 0.92), WHEEL, deg=24); w.add("rod", c, R, (0.16, 0.2, 0.2), IRON)
    if k == 2:
        trunks(w, 1 if half else 2, gen, x=-0.35)
        if not half:
            tilt = 58 if not hurt else 34; T = turn("y", tilt); o = np.array([0.42, 0.0, 0.95 if not hurt else 0.62]); f = lambda p: o + T @ np.array(p, float)
            w.add("box", o, T @ np.stack([(0, 1, 0), (1, 0, 0), (0, 0, -1)], 1).astype(float), (1.42, 0.85, 0.06), OAK, plank=0.34, seed=31)
            for s in (-1, 1):
                w.add("box", f((s * 0.85, 0, 0.26)), T @ np.stack([(0, 1, 0), (0, 0, 1), (1, 0, 0)], 1).astype(float), (1.42, 0.26, 0.05), GREY, plank=0.26, seed=33)
            w.rod(f((0, -1.72, -0.22)), f((0, 1.72, -0.22)), 0.09, OAK)
            for y in (-1.6, 1.6)[1 if hurt else 0:]:
                R = T @ np.stack([(0, 1, 0), (0, 0, 1), (1, 0, 0)], 1).astype(float); w.add("rod", f((0, y, -0.22)), R, (0.07, 0.72, 0.72), WHEEL, deg=50); w.add("rod", f((0, y, -0.22)), R, (0.14, 0.17, 0.17), IRON)
    if k == 3:
        trunks(w, 1 if half else 2 if hurt else 3, gen, x=-0.40)
        for i, (x, y) in enumerate(((0.38, -1.12), (0.42, -0.22), (0.36, 1.12))[:1 if half else 2 if hurt else 3]):
            w.rod((x, y, 0.0), (x, y, 1.06), 0.41, OAK, bands=(-0.40, -0.12, 0.20, 0.44), seed=50 + i); w.rod((x, y, 1.0), (x, y, 1.09), 0.34, GREY)
        for x, y, z, r in ((0.40, 0.46, 0.26, 0.30), (0.74, 0.62, 0.22, 0.27), (0.52, 0.52, 0.66, 0.27), (0.90, -0.62, 0.22, 0.27))[:2 if half else 4]:
            w.ball((x, y, z), r, SACK)
    if not half:
        for i in range(3 if hurt else 5):                                                       # its own points towards the enemy
            y = -1.3 + 0.65 * i; a = np.deg2rad(38 + 10 * gen.random()); way = np.array([-np.cos(a), 0, np.sin(a)]); p = np.array([-0.1, y, 0.55]); q = p + way * 1.75
            w.rod(p, q, 0.10, GREY, seed=i); w.rod(q, q + way * 0.34, 0.055, CUT)
    return w


def down(k):
    """What is left of it when it has been broken."""
    return collapse(barricade(k), 1.0, seed=5 + k, fire=False, stand=0.12)
