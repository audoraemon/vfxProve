from wright import *

FOOT = (0, 0, 0)
HINGE = 6.85                 # metres up: a little over the battlements it falls on


def tower(deg=0.0, ramp=0.0, part=True):
    """A siege tower: a frame of beams 4.6 m square on four great wheels, planked, hung with wet hides against fire, three floors, a fighting top."""
    w = Work(); B, T, H = 2.3, 1.95, 9.0
    at = lambda z: B + (T - B) * (z - 1.3) / (H - 1.3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            w.beam((sx * at(1.0), sy * at(1.0), 0.95), (sx * at(H), sy * at(H), H), 0.36, bands=(-3.4, -0.7, 2.1))
            w.wheel(sx * 1.55, sy * 2.72, 0.95, 0.95, 0.34, deg + sx * 47 + sy * 20)
    for y in (-1, 1):
        w.beam((-2.75, y * 2.32, 1.15), (2.75, y * 2.32, 1.15), 0.46, bands=(-2.4, 2.4))
    for x in (-1.55, 1.55, 2.35, -2.35):
        w.beam((x, -2.5, 1.15), (x, 2.5, 1.15), 0.36)
    for z in (3.6, 6.62, 8.85):                                                                  # the floors' beams stand out of the planks
        r = at(z) + 0.10
        for s in (-1, 1):
            w.beam((-r - 0.12, s * r, z), (r + 0.12, s * r, z), 0.28); w.beam((s * r, -r - 0.12, z), (s * r, r + 0.12, z), 0.28)
    lean = np.rad2deg(np.arctan2(B - T, H - 1.3)); mid = (1.5 + H) / 2; hh = (H - 1.5) / 2; r = at(mid)
    R = turn("x", 90 + lean) @ turn("z", 0)
    S = np.stack([(0, 0, 1), (1, 0, 0), (0, 1, 0)], 1).astype(float)                           # planks stand upright: along z
    for s in (-1, 1):
        w.add("box", (0, s * r, mid), turn("x", s * lean) @ np.stack([(0, 0, 1), (0, 1, 0), (1, 0, 0)], 1), (hh, 0.07, r), OAK, plank=0.40, seed=17 + s)
        w.add("box", (s * r, 0, mid), turn("y", -s * lean) @ np.stack([(0, 0, 1), (1, 0, 0), (0, 1, 0)], 1), (hh, 0.07, r), OAK, plank=0.40, seed=27 + s)
    for s, z0, z1 in ((1, 3.9, 6.4), (1, 1.65, 3.4), (-1, 3.9, 6.4), (-1, 1.65, 3.4)):    # hides on the side
        q = at((z0 + z1) / 2) + 0.12; w.add("box", (0.15, s * q, (z0 + z1) / 2), turn("x", s * lean), (1.62, 0.05, (z1 - z0) / 2), HIDE, seed=int(z0 * 10) + s, down=-1.0, cell=(1.5, 1.05))
    q = at(7.72) + 0.13
    for s in (-1, 1):
        w.add("box", (0.0, s * q, 7.72), turn("x", s * lean), (0.80, 0.05, 0.98), CLOTH, cross=(0.0, 0.05, 0.66, 0.17), hem=0.13, fold=0.1)
        for x in (-1.38, 1.38):                                                                 # arrow slits
            w.add("box", (x, s * (q - 0.02), 7.75), turn("x", s * lean), (0.13, 0.05, 0.50), DARK)
    for y in (-1, 1):                                                                           # the front: hides below the ramp, and beside it
        w.add("box", (at(5.1) + 0.12, y * 0.95, 5.1), turn("y", -lean) @ np.stack([(0, 1, 0), (1, 0, 0), (0, 0, 1)], 1), (0.92, 0.05, 1.25), HIDE, seed=44 + y, down=-1.0, cell=(1.4, 1.0))
        w.add("box", (at(2.5) + 0.12, y * 0.95, 2.5), turn("y", -lean) @ np.stack([(0, 1, 0), (1, 0, 0), (0, 0, 1)], 1), (0.92, 0.05, 0.85), HIDE, seed=54 + y, down=-1.0, cell=(1.4, 1.0))
    z = HINGE; f = np.array([at(z) + 0.42, 0, z]); a = np.deg2rad(90 - ramp); way = np.array([np.cos(a), 0, np.sin(a)]); n = np.array([-np.sin(a), 0, np.cos(a)])
    w.box(at(7.7) + 0.02, at(7.7) + 0.12, -1.15, 1.15, 6.8, 8.7, DARK)                          # the way out behind the ramp
    q = T + 0.16
    top(w, q, T, H)
    if not part:
        return w
    w.add("box", f + way * 1.3, np.stack([(0, 1, 0), n, way], 1), (1.12, 0.09, 1.3), GREY, plank=0.40, seed=5, soft=True, lift=1.35)
    for q in (0.25, 1.3, 2.4):
        w.beam(f + way * q + (0, -1.2, 0) - n * 0.12, f + way * q + (0, 1.2, 0) - n * 0.12, 0.24, 0.12, mat=OAK, soft=True, lift=1.3)
    for y in (-1, 1):
        w.rod(f + way * 2.45 + (0, y * 1.1, 0), (at(H) + 0.1, y * 1.25, H + 0.7), 0.07, IRON, soft=True)
    return w


def top(w, q, T, H):
    """The fighting top: a planked breastwork with gaps, and Halcyon's flag."""
    for s in (-1, 1):
        for c in (-1.45, 0.0, 1.45):
            w.add("box", (c, s * q, H + 0.55), np.stack([(0, 0, 1), (0, 1, 0), (1, 0, 0)], 1), (0.72 if c else 0.62, 0.07, 0.48), OAK, plank=0.36, seed=61 + int(c) + s, rim=True)
            w.add("box", (s * q, c, H + 0.55), np.stack([(0, 0, 1), (1, 0, 0), (0, 1, 0)], 1), (0.72 if c else 0.62, 0.07, 0.48), OAK, plank=0.36, seed=71 + int(c) + s, rim=True)
    w.box(-T, T, -T, T, H - 0.05, H + 0.05, GREY, plank=0.4, seed=3)
    w.rod((-1.7, -1.7, H), (-1.7, -1.7, H + 4.0), 0.07, OAK); w.ball((-1.7, -1.7, H + 4.05), 0.14, GOLD)
    w.add("box", (-0.75, -1.7, H + 3.25), np.eye(3), (0.90, 0.03, 0.62), CLOTH, cross=(-0.05, 0.0, 0.42, 0.11), fold=6.0)
