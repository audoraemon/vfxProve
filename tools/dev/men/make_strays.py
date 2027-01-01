"""What is left on the Crusade's field without its man (docs/superpowers/specs/2027-01-01-kak-war-fight-look-design.md): the light rider's and the knight's horse at the gallop with nobody on it,
made of their own frames, and the stretcher, empty and with one of ours or of Halcyon's on it. Packed into assets/pixellab/people_hd/strays.png for WarStrays.

Usage (from the project root): python tools/dev/men/make_strays.py [--check]
Rows: the light horse from the front and from behind, the knight's from the front and from behind (8 frames of 78 px each, facing east), the stretchers (3 of 60 x 56 px, borne down to the
right).
"""
import json
import sys
from pathlib import Path

from PIL import Image

HD = Path(__file__).resolve().parents[3] / "assets" / "pixellab" / "people_hd"
RUN = HD / "frames_big" / "halcyon_rider" / "run"
KNIGHT = HD / "frames_big" / "holy_knight" / "run"
CELL = 78
K, W, G, D = (0, 0, 0, 255), (255, 255, 255, 255), (214, 214, 214, 255), (160, 160, 160, 255)
SEAT, STRAP, LIT = (93, 49, 28, 255), (56, 28, 16, 255), (139, 80, 50, 255)
GOLD, GOLD_DARK = (255, 180, 45, 255), (184, 109, 17, 255)
CLEAR = (0, 0, 0, 0)
BEARS = (60, 56)


def brown(p):
    return p[3] and p[0] > p[2] + 18 and p[0] < 170


def gold(p):
    return p[3] and p[0] > 170 and p[2] < 100


def ink(p):
    return p[3] and max(p[:3]) < 60


def light(p):
    return p[3] and min(p[:3]) > 90


def front(i):
    """The horse seen from the front: the lance and the man off it, its own white again where he sat before it."""
    im = Image.open(RUN / ("south-east_%02d.png" % i)).convert("RGBA")
    px = im.load()
    b = min(y for y in range(CELL) for x in range(33, 42) if px[x, y][3]) - 28
    for y in range(CELL):  # the lance's flag and its point
        for x in range(49, CELL):
            r, g, bl, a = px[x, y]
            if a and y >= 49 + b and r > 150 and g < 215 and bl < 90:
                px[x, y] = CLEAR
    for _ in range(2):
        for y in range(47 + b, 64):
            for x in range(48, 62):
                p = px[x, y]
                near = any(light(px[x + i_, y + j]) for i_ in (-1, 0, 1) for j in (-1, 0, 1))
                if p[3] and (p[0] < 80 or p[0] > p[2] + 40) and not near and (y < 57 + b or x > 54 and y < 60 + b and i not in (2, 3)):
                    px[x, y] = CLEAR
    back = lambda x: 42 + b + (1 if 33 <= x <= 40 else 0)
    for x in range(31, 46):
        for y in range(back(x)):
            if not (x >= 42 and y >= 40 + b and x - 42 >= 43 + b - y):
                px[x, y] = CLEAR
    for y in range(42 + b, 54 + b):
        for x in range(30, 52):
            if x >= 45 and y < 47 + b:
                continue
            inside = all(px[x + i_, y + j][3] for i_, j in ((1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2)))
            if inside and (brown(px[x, y]) or gold(px[x, y]) or max(px[x, y][:3]) < 40):
                px[x, y] = W if (x + y) % 7 else G
    for x in range(30, 44):
        y = back(x)
        px[x, y] = K
        if not px[x, y + 1][3] or max(px[x, y + 1][:3]) < 40:
            px[x, y + 1] = W
    top = back(36)
    for x in range(32, 42):
        for y in range(top + 1, top + 10 - (1 if x in (32, 41) else 0)):
            if px[x, y][3]:
                px[x, y] = GOLD if x not in (32, 41) else GOLD_DARK
    for x in range(34, 41):
        h = 2 if x in (34, 40) else 1
        for j in range(-h, 3):
            px[x, top + j] = SEAT if j > -h else LIT
        px[x, top - h - 1] = K
    for y in (top - 1, top):
        px[33, y] = px[41, y] = K
    for y in range(top + 3, top + 8):
        px[37, y] = STRAP
    for x in (36, 37, 38):
        px[x, top + 8] = D
    return im


# Where his helmet is in each frame seen from behind: its left and its top.
HELM = [(33, 28), (33, 27), (34, 26), (35, 26), (36, 26), (36, 27), (35, 28), (34, 28)]


def behind(i):
    """The same from behind: he sits between its rump and its neck, and his lance goes on past its head."""
    im = Image.open(RUN / ("north-east_%02d.png" % i)).convert("RGBA")
    px = im.load()
    ax, ay = HELM[i]
    back = lambda x: ay + 18 if x <= ax + 6 else round(ay + 18 - (x - ax - 6) * 1.5)
    for x in range(ax + 18, CELL):  # the lance before its head
        for y in range(ay + 15):
            if brown(px[x, y]) or gold(px[x, y]) or px[x, y][3] and not light(px[x, y]) and y < ay + 11:
                px[x, y] = CLEAR
    for _ in range(3):
        for x in range(ax + 17, CELL - 1):
            for y in range(1, ay + 20):
                if ink(px[x, y]) and not any(light(px[x + i_, y + j]) for i_ in (-1, 0, 1) for j in (-1, 0, 1)):
                    px[x, y] = CLEAR
    for x in range(ax - 3, ax + 12):
        for y in range(back(x)):
            px[x, y] = CLEAR
    for x in range(ax + 6, ax + 15):  # its neck and its side, where his arms, his leg and the lance were
        for y in range(back(x) if x < ax + 12 else ay + 14, ay + 27):
            p = px[x, y]
            if p[3] and y > ay + 14 and (brown(p) or not light(p) and y < ay + 24 and all(px[x + i_, y + j][3] for i_, j in ((1, 0), (-1, 0), (0, 1)))):
                px[x, y] = W if x > ax + 11 or y < ay + 20 else GOLD
    for x in range(ax - 1, ax + 12):
        y = back(x)
        px[x, y] = K
        for j in (1, 2):
            if not light(px[x, y + j]) and not gold(px[x, y + j]):
                px[x, y + j] = G if j == 1 else W
    for x in range(ax + 1, ax + 7):  # the saddle
        for j in (-1, 0, 1):
            px[x, ay + 17 + j] = LIT if j == -1 else SEAT
        px[x, ay + 15] = K
    px[ax, ay + 16] = px[ax, ay + 17] = px[ax + 7, ay + 16] = px[ax + 7, ay + 17] = K
    for j in range(5):
        px[ax + 7, ay + 20 + j] = STRAP
    return im


def whole(im):
    """Only the horse itself: the largest piece, with a dark line round it."""
    px, seen, best = im.load(), set(), []
    for y in range(CELL):
        for x in range(CELL):
            if px[x, y][3] and (x, y) not in seen:
                stack, part = [(x, y)], []
                seen.add((x, y))
                while stack:
                    a, b = stack.pop()
                    part.append((a, b))
                    for q in ((a + i, b + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                        if 0 <= q[0] < CELL and 0 <= q[1] < CELL and px[q][3] and q not in seen:
                            seen.add(q)
                            stack.append(q)
                best = max(best, part, key=len)
    on = set(best)
    out = Image.new("RGBA", im.size, CLEAR)
    to = out.load()
    for q in on:
        to[q] = px[q]
    for x, y in on:
        if max(px[x, y][:3]) > 60:
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q not in on and 0 <= q[0] < CELL and 0 <= q[1] < CELL:
                    to[q] = K
    return out


# Where the knight's helmet is in each of his frames (facing west): its left and its top.
KNIGHT_FRONT = [(35, 23), (35, 23), (35, 22), (34, 22), (33, 23), (32, 23), (32, 24), (34, 24)]
KNIGHT_BEHIND = [(37, 25), (40, 25), (40, 24), (38, 23), (36, 22), (35, 22), (34, 23), (35, 24)]


def saddled(px, x0, y, wide):
    """A knight's saddle on the line of its back at `y`: high before and behind."""
    for x in range(x0, x0 + wide):
        for j in range(-1, 3):
            px[x, y + j] = LIT if j == -1 else SEAT
        px[x, y - 2] = K
    for x in (x0 - 1, x0 + wide):
        for j in range(-4, 2):
            px[x, y + j] = STRAP if j > -4 else K
        px[x + (-1 if x < x0 else 1), y - 3] = px[x + (-1 if x < x0 else 1), y - 2] = px[x + (-1 if x < x0 else 1), y - 1] = K


def cloth_again(px, xs, ys, inside):
    """Where he and his leg were before its cloth: white, in two folds."""
    for x in xs:
        for y in ys:
            if inside(x, y) and px[x, y][3] and not (min(px[x, y][:3]) > 225 or gold(px[x, y])):
                px[x, y] = G if (x * 2 + y) % 13 in (0, 1) else W


def knights_front(i):
    im = Image.open(KNIGHT / ("south-west_%02d.png" % i)).convert("RGBA")
    px = im.load()
    hx, hy = KNIGHT_FRONT[i]
    top = hy + 15
    for x in range(CELL):  # the mace, his arms, his body
        for y in range(top if hx - 1 <= x <= hx + 10 else hy + 13):
            if x <= hx + 10:
                px[x, y] = CLEAR
    for y in range(hy + 13, hy + 16):  # his hand before its mane
        for x in range(hx - 7, hx - 1):
            if px[x, y][3] and brown(px[x, y]):
                px[x, y] = W
    cloth_again(px, range(hx - 1, hx + 13), range(top, hy + 28), lambda x, y: y > top)
    for x in range(hx - 2, hx + 12):
        px[x, top] = K
        if not light(px[x, top + 1]):
            px[x, top + 1] = W
    for y in range(hy + 12, top + 1):  # the steps down from its mane and from its rump
        for x in (hx - 2, hx + 11):
            if px[x, y][3] or y == top:
                px[x, y] = K
    saddled(px, hx + 1, top, 8)
    for j in range(3, 9):
        px[hx + 5, top + j] = STRAP
    px[hx + 5, top + 9] = px[hx + 4, top + 9] = px[hx + 6, top + 9] = D
    return im.transpose(Image.FLIP_LEFT_RIGHT)


def knights_behind(i):
    im = Image.open(KNIGHT / ("north-west_%02d.png" % i)).convert("RGBA")
    px = im.load()
    hx, hy = KNIGHT_BEHIND[i]
    back = lambda x: hy + 14 + min(3, max(0, (x - hx + 3) // 2))
    for x in range(hx - 2, CELL):
        for y in range(back(x) if x <= hx + 6 else hy + 16):
            px[x, y] = CLEAR
    cloth_again(px, range(hx - 7, hx + 9), range(hy + 14, hy + 28), lambda x, y: x < hx - 2 and y > hy + 15 or x >= hx - 2 and y > back(x))
    for x in range(hx - 2, hx + 8):
        y = back(x)
        px[x, y] = K
        for j in (1, 2):
            if not light(px[x, y + j]):
                px[x, y + j] = W
    for y in range(hy + 4, back(hx - 2)):  # the line of its mane
        if px[hx - 3, y][3]:
            px[hx - 3, y] = K
    saddled(px, hx, back(hx + 4), 6)
    for j in range(3, 9):
        px[hx + 2, back(hx + 4) + j] = STRAP
    px[hx + 2, back(hx + 4) + 9] = px[hx + 1, back(hx + 4) + 9] = px[hx + 3, back(hx + 4) + 9] = D
    return im.transpose(Image.FLIP_LEFT_RIGHT)


def stretcher(kind):
    """Borne down to the right (two across to one down): two poles, linen between them, and who lies on it."""
    im = Image.new("RGBA", BEARS, CLEAR)
    cx, cy = BEARS[0] // 2, BEARS[1] // 2 + 2
    down = lambda x: cy + (x - cx) // 2
    for x in range(cx - 17, cx + 18):
        for j in range(-5, 6):
            im.putpixel((x, down(x) + j), (214, 202, 172, 255) if abs(x - cx) < 16 and j < 4 else (176, 162, 130, 255))
    for side in (-7, 6):
        for x in range(cx - 27, cx + 28):
            for j, c in enumerate((K, (150, 100, 60, 255), (104, 68, 42, 255), K)):
                im.putpixel((x, down(x) + side + j - 1), c)
    if kind:
        about = json.loads((HD / "manifest.json").read_text(encoding="utf-8"))["designs"][kind]
        x0, y0 = about["block"][0] + 7 * 32, about["block"][1] + 4 * 4 * 32
        man = Image.open(HD / "atlas.png").convert("RGBA").crop((x0, y0, x0 + 32, y0 + 32))
        man = man.crop(man.getbbox())
        for x in range(man.width):
            to = cx - man.width // 2 + x
            im.alpha_composite(man.crop((x, 0, x + 1, man.height)), (to, max(0, down(to) - man.height + 5)))
    return im


def make():
    out = Image.new("RGBA", (CELL * 8, CELL * 4 + BEARS[1]), CLEAR)
    for i in range(8):
        for row, made in enumerate((front, behind, knights_front, knights_behind)):
            out.paste(whole(made(i)), (i * CELL, row * CELL))
    for n, kind in enumerate(["", "militia_spear", "crusader_footman"]):
        out.paste(stretcher(kind), (n * BEARS[0], CELL * 4))
    return out


if __name__ == "__main__":
    made, path = make(), HD / "strays.png"
    if "--check" in sys.argv:
        same = path.exists() and Image.open(path).convert("RGBA").tobytes() == made.tobytes()
        print("strays: the sheet is the one this file makes" if same else "strays: the sheet is NOT the one this file makes")
        sys.exit(0 if same else 1)
    made.save(path)
    print("strays", made.size)
