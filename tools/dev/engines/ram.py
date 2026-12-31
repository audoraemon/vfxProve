from wright import *

FOOT = (2.1, 0, 0)          # the point of the ground the battle knows it by: its head then meets the gate where the old one did
TIP = 5.14


def ram(deg=0.0, swing=0.0, part=True):
    """A ram under a hide roof: 7 m long, 3 m wide, on six wheels; its log hangs from the ridge on ropes."""
    w = Work(); LX, HY, EAVE, RIDGE = 3.5, 1.35, 2.50, 4.10; OUT = 0.30
    for y in (-HY, HY):                                                      # the sills, the plates, the posts
        w.beam((-LX, y, 0.95), (LX, y, 0.95), 0.34, bands=(-2.9, -0.9, 0.9, 2.9)); w.beam((-LX - 0.2, y, EAVE), (LX + 0.25, y, EAVE), 0.26)
        for x in (-3.2, -1.1, 1.1, 3.2):
            w.beam((x, y, 1.0), (x, y, EAVE), 0.26)
        for x, d in ((-3.2, 0.9), (1.1, 0.9)):
            w.beam((x, y, 1.15), (x + d * 1.9, y, EAVE - 0.1), 0.15)
        for x in (-2.55, 0.0, 2.55):
            w.wheel(x, y * 1.22, 0.72, 0.72, 0.26, deg + x * 31 + y * 20)
    for x in (-3.2, -1.1, 1.1, 3.2):
        w.beam((x, -HY, 0.95), (x, HY, 0.95), 0.26)
    for x in (-3.4, 0.0, 3.58):                                              # the rafters' ends show at the gable
        for y in (-1, 1):
            w.beam((x, y * (HY + OUT), EAVE - 0.13), (x, 0, RIDGE), 0.20)
    w.beam((3.45, -HY, EAVE + 0.02), (3.45, HY, EAVE + 0.02), 0.22, bands=(-1.0, 1.0))
    for y in (-1.02, -0.68, -0.34, 0.0, 0.34, 0.68, 1.02):                    # the gable's boards, up to the slope
        w.box(3.40, 3.48, y - 0.165, y + 0.165, EAVE + 0.1, EAVE + 0.02 + (RIDGE - EAVE) * (1 - abs(y) / (HY + OUT)) - 0.10, OAK if int(y * 3 + 9) % 2 else GREY)
    a = np.rad2deg(np.arctan2(RIDGE - EAVE + 0.13, HY + OUT)); n = np.hypot(RIDGE - EAVE + 0.13, HY + OUT)
    for y in (-1, 1):                                                        # planks, and the wet hides over them
        R = turn("x", -y * a); mid = np.array([0, y * (HY + OUT) / 2, (EAVE - 0.13 + RIDGE) / 2])
        w.add("box", mid + R @ [0, 0, 0.12], R, (LX + 0.35, n / 2 + 0.08, 0.05), OAK, plank=0.36, seed=8, over=True)
        w.add("box", mid + R @ [-0.05, -y * 0.10, 0.22], R, (LX + 0.05, n / 2 - 0.06, 0.06), HIDE, seed=33 + y, down=y, cell=(1.75, 1.02))
        w.add("box", mid + R @ [-0.2, -y * 0.14, 0.31], R, (0.85, n / 2 - 0.20, 0.03), CLOTH, seed=3, cross=(0.0, -y * 0.05, 0.62, 0.15), hem=0.13, fold=0.1)
    w.beam((-LX - 0.45, 0, RIDGE + 0.24), (LX + 0.55, 0, RIDGE + 0.24), 0.24, bands=(-3.6, 3.7))
    if not part:
        return w
    z = 1.62 + 1.9 * (1 - np.cos(np.deg2rad(swing))); dx = 1.9 * np.sin(np.deg2rad(swing))    # the log, its iron head and bands
    w.rod((-3.3 + dx, 0, z), (4.1 + dx, 0, z), 0.30, OAK, bands=(-2.6, -1.2, 0.4, 1.9, 2.9), soft=True, piece="log")
    w.rod((4.0 + dx, 0, z), (4.55 + dx, 0, z), 0.40, IRON, soft=True, piece="log"); w.rod((4.5 + dx, 0, z), (4.85 + dx, 0, z), 0.27, IRON, soft=True, piece="log"); w.ball((4.88 + dx, 0, z), 0.26, IRON, soft=True, piece="log")
    for x in (-2.2, 2.4):
        for y in (-0.3, 0.3):
            w.rod((x + dx, y, z + 0.1), (x, y * 0.6, RIDGE - 0.35), 0.07, ROPE, soft=True)
    return w
