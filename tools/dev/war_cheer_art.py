"""The cheer of our hatted and armed foot (Crusade War, the ending of a won battle): a 4-frame clip cut from the standing frame, no new art drawn by a model.

For each design the weapon is cut out of the standing pose, moved up, and the weapon arm drawn again from the shoulder to the hand on it. Frame 0 is
the standing pose, frames 1 and 3 have the weapon 4 px up, frame 2 has it 8 px up (the veteran's sword turns point up and goes 6 and 12). Only the two
drawn facings are made (south-east and north-east); the game's other two are their mirror image (make_people_hd.py). The canvas is 32 x 40: the
standing pose 8 px down, the feet on the same pixel.

Usage (from the project root; make_people_hd.py then packs the frames):
  python -I tools/dev/war_cheer_art.py [--sheet <png>]
"""
import argparse
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_people_hd as hd  # noqa: E402

WIDE, HIGH, UP = 32, 40, 8
DARK = (0, 0, 5, 255)
FACINGS = ["south-east", "north-east"]


def dark(p):
    return p[0] + p[1] + p[2] < 45


def metal(p):
    return p[2] >= p[0]


# design -> facing -> how it is cut. erase: the standing pixels taken away; weapon: those of them that are the weapon (dark outline pixels never are:
# it is outlined again); patch: weapon pixels hidden under the hand, (x, y): the pixel whose colour they take; hand: the top left of the 2 x 2 hand
# on the weapon; shoulder: where the arm starts; sleeve, skin: the pixels their colours are read from; free: the other arm in frame 2.
CUTS = {
    "militia_spear": {
        "south-east": dict(erase=lambda x, y: x <= 13, weapon=lambda x, y, p: (x == 12 or (x == 13 and y in (5, 6))) and 4 <= y <= 27,
            patch={(12, y): (12, 16) for y in range(17, 20)}, hand=(11, 18), shoulder=(15, 15), sleeve=(15, 16), skin=(17, 12),
            free=dict(erase=lambda x, y: x >= 21 and 18 <= y <= 20, shoulder=(19, 15), hand=(23, 9))),
        "north-east": dict(erase=lambda x, y: x >= 20 or (x >= 19 and 16 <= y <= 19), weapon=lambda x, y, p: (x == 22 or (x == 23 and y in (5, 6))) and 4 <= y <= 27,
            patch={(22, y): (22, 15) for y in range(16, 20)}, hand=(21, 17), shoulder=(17, 15), sleeve=(16, 16), skin=(17, 11),
            free=dict(erase=lambda x, y: x <= 10 and 19 <= y <= 21, shoulder=(12, 15), hand=(7, 9))),
    },
    "militia_archer": {
        # (his bow lies against the hood here and cannot be cut: the raised frames take the north-east bow, mirrored)
        "south-east": dict(erase=lambda x, y: x <= 12, weapon=None, borrow=("north-east", 3),
            patch={}, hand=(9, 15), shoulder=(15, 15), sleeve=(15, 15), skin=(16, 10)),
        "north-east": dict(erase=lambda x, y: x >= 23 or (x >= 21 and 14 <= y <= 19), weapon=lambda x, y, p: x >= 23 and not 15 <= y <= 17,
            patch={(24, y): (24, 18) for y in range(14, 18)}, hand=(23, 15), shoulder=(18, 15), sleeve=(21, 16), skin=(24, 15)),
    },
    "shield_veteran": {
        "south-east": dict(erase=lambda x, y: x <= 10 and y >= 16, weapon=lambda x, y, p: 7 <= x <= 10 and y >= 21,
            patch={}, hand=(8, 20), shoulder=(11, 15), sleeve=(9, 15), skin=(8, 20), flip=21, lift=(6, 12)),
        "north-east": dict(erase=lambda x, y: x >= 19 and y >= 19, weapon=lambda x, y, p: x >= 20 and y >= 21 and metal(p),
            patch={}, hand=(20, 19), shoulder=(17, 15), sleeve=(17, 15), skin=(20, 20), flip=21, lift=(7, 14)),
    },
}


def outline(cells, keep):
    """The pixels beside `cells` (up, down, left, right) that are not in `keep`."""
    out = set()
    for x, y in cells:
        for at in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if at not in cells and at not in keep and 0 <= at[0] < WIDE and 0 <= at[1] < HIGH:
                out.add(at)
    return out


def line(a, b):
    n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1)
    return [(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)) for i in range(n + 1)]


def arm(px, shoulder, hand, sleeve, skin):
    """A sleeve 2 px wide from the shoulder to a 2 x 2 hand, outlined."""
    end = (hand[0], hand[1] + 1)
    steep = abs(end[1] - shoulder[1]) > abs(end[0] - shoulder[0])
    cloth = set()
    for x, y in line(shoulder, end):
        cloth |= {(x, y), (x + 1, y) if steep else (x, y + 1)}
    fist = {(hand[0] + i, hand[1] + j) for i in (0, 1) for j in (0, 1)}
    for at in outline(cloth | fist, set()):
        # (the outline stops short of the shoulder, so the sleeve grows out of the coat)
        if abs(at[0] - shoulder[0]) + abs(at[1] - shoulder[1]) > 2:
            px[at] = DARK
    for at in cloth:
        px[at] = sleeve
    for at in fist:
        px[at] = skin


def weapon_of(design, facing):
    """The weapon's pixels in the standing frame's own cells."""
    cut = CUTS[design][facing]
    stand = hd.dressed(design, hd.rotation(design, facing))
    src = stand.load()
    if "borrow" in cut:
        other, shift = cut["borrow"]
        return {(stand.width - 1 - x + shift, y): p for (x, y), p in weapon_of(design, other).items()}
    weapon = {}
    for y in range(stand.height):
        for x in range(stand.width):
            p = src[x, y]
            if p[3] and cut["erase"](x, y) and cut["weapon"](x, y, p) and not dark(p):
                weapon[(x, y)] = p
    for at, of in cut["patch"].items():
        weapon[at] = src[of]
    return weapon


def frame(design, facing, level):
    """Level 0: as he stands; 1: the weapon half way up; 2: up."""
    cut = CUTS[design][facing]
    stand = hd.dressed(design, hd.rotation(design, facing))
    canvas = Image.new("RGBA", (WIDE, HIGH), (0, 0, 0, 0))
    canvas.paste(stand, (0, UP))
    if level == 0:
        return canvas
    src = stand.load()
    px = canvas.load()
    lift = cut.get("lift", (4, 8))[level - 1]
    free = cut.get("free") if level == 2 else None
    weapon = weapon_of(design, facing)
    gone = {(x, y + UP) for y in range(stand.height) for x in range(stand.width)
            if src[x, y][3] and (cut["erase"](x, y) or (free and free["erase"](x, y)))}
    for at in gone:
        px[at] = (0, 0, 0, 0)
    # What is left is outlined again where something was taken from beside it.
    for x, y in gone:
        if any(0 <= i < WIDE and 0 <= j < HIGH and px[i, j][3] and not dark(px[i, j]) for i, j in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
            px[x, y] = DARK
    hx, hy = cut["hand"]
    to = hy - lift  # the hand's row now, in the standing frame's rows
    moved = {}
    for (x, y), p in weapon.items():
        if "flip" in cut:
            y = 2 * cut["flip"] - 1 - y - cut["flip"] + 1 + hy - 1  # turned about the hand: the point is up
        moved[(x, y - lift + UP)] = p
    body = {(x, y) for y in range(HIGH) for x in range(WIDE) if px[x, y][3]}
    for at in outline(set(moved), body):
        px[at] = DARK
    for at, p in moved.items():
        px[at] = p
    sleeve, skin = src[cut["sleeve"]], src[cut["skin"]]
    sx, sy = cut["shoulder"]
    arm(px, (sx, sy + UP), (hx, to + UP), sleeve, skin)
    if free:
        fx, fy = free["shoulder"]
        arm(px, (fx, fy + UP), (free["hand"][0], free["hand"][1] + UP), sleeve, skin)
    loose = [(x, y) for y in range(HIGH) for x in range(WIDE) if px[x, y][3] and dark(px[x, y]) and not any(
        0 <= i < WIDE and 0 <= j < HIGH and px[i, j][3] and not dark(px[i, j]) for i in (x - 1, x, x + 1) for j in (y - 1, y, y + 1))]
    for at in loose:
        px[at] = (0, 0, 0, 0)
    return canvas


def clip(design, facing):
    frames = [frame(design, facing, level) for level in (0, 1, 2)]
    return frames + [frames[1]]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sheet")
    args = ap.parse_args()
    clips = {}
    for design in CUTS:
        out = hd.FRAMES / design / "cheer"
        out.mkdir(exist_ok=True)
        for facing in FACINGS:
            clips[(design, facing)] = clip(design, facing)
            for n, f in enumerate(clips[(design, facing)]):
                f.save(out / ("%s_%02d.png" % (facing, n)))
    if args.sheet:
        sheet = Image.new("RGBA", (8 * WIDE, len(CUTS) * 2 * HIGH), (90, 130, 60, 255))
        for row, design in enumerate(CUTS):
            for half, facing in enumerate(("south-east", "south-west", "north-east", "north-west")):
                drawn = clips[(design, facing.replace("west", "east"))]
                for n, f in enumerate(drawn):
                    f = f.transpose(Image.FLIP_LEFT_RIGHT) if facing.endswith("west") else f
                    sheet.alpha_composite(f, ((half % 2 * 4 + n) * WIDE, (row * 2 + half // 2) * HIGH))
        sheet.resize((sheet.width * 6, sheet.height * 6), Image.NEAREST).convert("RGB").save(args.sheet)


if __name__ == "__main__":
    main()
