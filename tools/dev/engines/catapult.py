from wright import *

FOOT = (0, 0, 0)
ROOT, ARM = (-0.25, 0, 1.15), 4.62     # the skein the arm turns in, and how far from it the middle of the stone lies


def catapult(deg=0.0, arm=0.0, loaded=True, part=True):
    """A stone thrower: a frame of heavy beams 5.4 m long on four wheels, a skein of twisted rope that drives the arm, and the bar it slams against.
    `arm`: degrees back from upright (60: winched down)."""
    w = Work(); LX, HY, Z = 2.7, 1.05, 1.15
    for y in (-HY, HY):
        w.beam((-LX, y, Z), (LX, y, Z), 0.42, 0.50, bands=(-2.4, -1.0, 0.45, 2.45))
        for x in (-1.85, 1.85):
            w.wheel(x, y * 1.36, 0.80, 0.80, 0.26, deg + x * 41 + y * 25)
        w.beam((0.75, y, Z + 0.2), (0.75, y, 3.45), 0.36, bands=(-0.85, 0.8))                 # the uprights and their stays
        w.beam((2.45, y, Z + 0.2), (0.95, y, 3.05), 0.24); w.beam((-0.9, y, Z + 0.2), (0.55, y, 2.7), 0.20)
        w.rod((-0.25, y * 1.24, Z), (-0.25, y * 1.42, Z), 0.46, IRON); w.rod((-0.25, y * 1.40, Z), (-0.25, y * 1.52, Z), 0.22, OAK)
    for x in (-2.55, -1.3, 1.55, 2.6):
        w.beam((x, -HY, Z - 0.02), (x, HY, Z - 0.02), 0.32)
    w.beam((0.75, -HY - 0.28, 3.55), (0.75, HY + 0.28, 3.55), 0.36, bands=(-1.15, 1.15))
    w.rod((0.55, -0.62, 3.50), (0.55, 0.62, 3.50), 0.30, HIDE, seed=9, cell=(0.5, 0.4))         # the padded sack the arm strikes
    w.rod((0.55, -0.40, 3.50), (0.55, -0.28, 3.50), 0.34, ROPE); w.rod((0.55, 0.28, 3.50), (0.55, 0.40, 3.50), 0.34, ROPE)
    w.rod((-0.25, -HY, Z), (-0.25, HY, Z), 0.36, ROPE)                                          # the skein
    w.rod((-2.2, -HY - 0.5, Z + 0.42), (-2.2, HY + 0.5, Z + 0.42), 0.17, OAK)                  # the windlass and its bars
    for y in (-HY - 0.42, HY + 0.42):
        for q in (25, 115):
            c, s = np.cos(np.deg2rad(q)) * 0.62, np.sin(np.deg2rad(q)) * 0.62; w.rod((-2.2 - c, y, Z + 0.42 - s), (-2.2 + c, y, Z + 0.42 + s), 0.055, GREY)
    if not part:
        return shields(w, HY)
    t = np.deg2rad(arm); up = np.array([-np.sin(t), 0, np.cos(t)]); root = np.array([-0.25, 0, Z]); tip = root + up * 4.0
    w.beam(root - up * 0.35, tip, 0.24, 0.30, up=(1, 0, 0), bands=(-0.2, 0.9), soft=True, piece="arm")
    fwd = np.array([np.cos(t), 0, np.sin(t)]); cup = tip + up * 0.2
    w.rod(cup - fwd * 0.18, cup + fwd * 0.12, 0.50, OAK, soft=True, piece="arm"); w.rod(cup + fwd * 0.10, cup + fwd * 0.17, 0.53, IRON, soft=True, piece="arm")
    if loaded:
        w.ball(cup + fwd * 0.42, 0.42, STONE, soft=True)
    w.rod((-2.2, 0, Z + 0.5), root + up * 2.9 - fwd * 0.1, 0.055, ROPE, soft=True)
    return shields(w, HY)


def shields(w, HY):
    for s in (-1, 1):                                                                            # Halcyon's shields hang on its sides
        w.add("box", (1.0, s * (HY + 0.27), 1.95), np.eye(3), (0.50, 0.05, 0.66), CLOTH, cross=(0.0, 0.05, 0.44, 0.11), fold=0.1, hem=0.09)
    return w
