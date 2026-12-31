from wright import *

FOOT = (0, 0, 0)
ROOT, DRUM = (-0.25, 0, 1.15), -2.5    # the skein the arm turns in, and where the windlass lies


def cup(arm):
    """The middle of the stone in the cup with the arm `arm` degrees back."""
    t = np.deg2rad(arm); return (ROOT[0] - np.sin(t) * 4.2 + np.cos(t) * 0.42, 0, ROOT[2] + np.cos(t) * 4.2 + np.sin(t) * 0.42)


def heap():
    """The stones laid ready for it."""
    w = Work()
    for x, y, z, r in ((-0.42, -0.35, 0.36, 0.38), (0.42, -0.38, 0.38, 0.40), (-0.05, 0.40, 0.36, 0.38), (0.80, 0.30, 0.30, 0.32), (-0.85, 0.28, 0.28, 0.30), (0.02, -0.02, 0.92, 0.36)):
        w.ball((x, y, z), r, STONE)
    return w


def catapult(deg=0.0, arm=0.0, loaded=True, part=True):
    """A stone thrower: a frame of heavy beams 5.4 m long on four wheels, a skein of twisted rope that drives the arm, and the bar it slams against.
    `arm`: degrees back from upright (81: winched down)."""
    w = Work(); LX, HY, Z = 2.7, 1.05, 1.15
    for y in (-HY, HY):
        w.beam((-LX, y, Z), (LX, y, Z), 0.42, 0.50, bands=(-2.4, -1.0, 0.45, 2.45))
        for x in (-1.85, 1.85):
            w.wheel(x, y * 1.36, 0.80, 0.80, 0.26, deg + x * 41 + y * 25)
        w.beam((0.75, y, Z + 0.2), (0.75, y, 3.45), 0.36, bands=(-0.85, 0.8))                 # the uprights and their stays
        w.beam((2.45, y, Z + 0.2), (0.95, y, 3.05), 0.24); w.beam((-0.9, y, Z + 0.2), (0.55, y, 2.7), 0.20)
        w.rod((-0.25, y * 1.24, Z), (-0.25, y * 1.42, Z), 0.46, IRON); w.rod((-0.25, y * 1.40, Z), (-0.25, y * 1.52, Z), 0.22, OAK)
    for x in (-2.05, -1.3, 1.55, 2.6):
        w.beam((x, -HY, Z - 0.02), (x, HY, Z - 0.02), 0.32)
    w.beam((0.75, -HY - 0.28, 3.55), (0.75, HY + 0.28, 3.55), 0.36, bands=(-1.15, 1.15))
    w.rod((0.55, -0.62, 3.50), (0.55, 0.62, 3.50), 0.30, HIDE, seed=9, cell=(0.5, 0.4))         # the padded sack the arm strikes
    w.rod((0.55, -0.40, 3.50), (0.55, -0.28, 3.50), 0.34, ROPE); w.rod((0.55, 0.28, 3.50), (0.55, 0.40, 3.50), 0.34, ROPE)
    w.rod((-0.25, -HY, Z), (-0.25, HY, Z), 0.36, ROPE)                                          # the skein
    w.rod((DRUM, -HY - 0.5, Z + 0.02), (DRUM, HY + 0.5, Z + 0.02), 0.17, OAK); w.rod((DRUM, -0.45, Z + 0.02), (DRUM, 0.45, Z + 0.02), 0.21, ROPE)    # the windlass and its bars
    for y in (-HY - 0.42, HY + 0.42):
        for q in (25, 115):
            c, s = np.cos(np.deg2rad(q)) * 0.62, np.sin(np.deg2rad(q)) * 0.62; w.rod((DRUM - c, y, Z + 0.02 - s), (DRUM + c, y, Z + 0.02 + s), 0.06, GREY)
    if not part:
        return shields(w, HY)
    t = np.deg2rad(arm); up = np.array([-np.sin(t), 0, np.cos(t)]); root = np.array([-0.25, 0, Z]); tip = root + up * 4.0
    w.beam(root - up * 0.35, tip, 0.24, 0.30, up=(1, 0, 0), bands=(-0.2, 0.9), soft=True, piece="arm")
    fwd = np.array([np.cos(t), 0, np.sin(t)]); cup = tip + up * 0.2
    w.rod(cup - fwd * 0.18, cup + fwd * 0.12, 0.50, OAK, soft=True, piece="arm"); w.rod(cup + fwd * 0.10, cup + fwd * 0.17, 0.53, IRON, soft=True, piece="arm"); w.rod(cup + fwd * 0.17, cup + fwd * 0.18, 0.41, DARK, soft=True, piece="arm")
    if loaded:
        w.ball(cup + fwd * 0.42, 0.42, STONE, soft=True)
    w.rod((DRUM, 0, Z + 0.2), root + up * 2.6 - fwd * 0.1, 0.055, ROPE, soft=True)
    return shields(w, HY)


def shields(w, HY):
    for s in (-1, 1):                                                                            # Halcyon's shields hang on its sides
        w.add("box", (1.0, s * (HY + 0.27), 1.95), np.eye(3), (0.50, 0.05, 0.66), CLOTH, cross=(0.0, 0.05, 0.44, 0.11), fold=0.1, hem=0.09)
    return w
