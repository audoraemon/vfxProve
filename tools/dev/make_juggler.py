"""The juggler: the engineer's pictures in a player's motley, as nobody in the town may wear the engineer's own look (missions hunt engineers).

  python tools/dev/make_juggler.py      then make_people_hd.py pack, and --import

Red leather becomes violet and the brown hat mustard; skin, hair, linen and the dark outline stay. The balls of the drawn clip flew across his
face: they are wiped out of it (what was behind them comes from the nearest picture that shows it), and three balls fly on a true arc over his
head instead, from hand to hand. Works on assets/pixellab/people_hd only."""
import colorsys
import math
import shutil
from pathlib import Path

from PIL import Image

HD = Path(__file__).resolve().parents[2] / "assets/pixellab/people_hd"
DARK = (0, 0, 2, 255)
BALLS = [((206, 74, 62), (240, 150, 128), (140, 40, 40)), ((222, 176, 70), (250, 226, 150), (150, 104, 44)), ((92, 148, 168), (176, 216, 222), (52, 88, 110))]
# His hands, in pixels of the 64 px picture; the top of the arc; whether his body hides the balls (seen from behind); and the drawn pictures his
# body takes, over and over: the right hand out with a ball, then empty and drawn in (in the others the balls hid his eyes).
HANDS = {"se": ((31.0, 41.0), (41.0, 38.0), 13.0, False, (7, 8, 4, 5)), "ne": ((33.0, 39.0), (42.0, 38.0), 13.0, True, (4, 0, 1, 2))}
ROUND = 12  # pictures of one round, a throw and the throw back: with three balls every picture finds them at the same twelve places
HOLD = 1 / 6  # of a throw, the ball lies in the hand; so the first place in the air is above his hat already, and none is before his face


def dyed(px):
    r, g, b, a = px
    if a == 0:
        return px
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    h *= 360
    if (h <= 18 or h >= 352) and s > 0.7 and v > 0.3:  # the vest
        h, s, v = 277, 0.46, v * 0.82
    elif 18 < h <= 34 and s > 0.66 and v > 0.42:  # the hat and the strap
        h, s, v = 44, 0.66, min(v * 1.12, 0.84)
    else:
        return px
    return tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h / 360, s, v)) + (a,)


def is_ball(px):
    """The flat red of the drawn balls, which the vest has nowhere."""
    return px[3] > 0 and abs(px[0] - 184) < 9 and abs(px[1] - 64) < 7 and abs(px[2] - 58) < 9


def of_ball(px):
    """What may be a ball's edge, shade or shine where it touches one."""
    if px[3] == 0 or max(px[:3]) < 60:
        return True
    h, s, v = colorsys.rgb_to_hsv(px[0] / 255, px[1] / 255, px[2] / 255)
    return s > 0.25 and (h * 360 < 12 or h * 360 > 340)


def wiped(ims):
    """The pictures without their balls: what was behind one comes from the nearest picture that shows it. Loose specks go too."""
    w, h = ims[0].size
    masks = []
    for im in ims:
        p = im.load()
        ball = {(x, y) for y in range(h) for x in range(w) if is_ball(p[x, y])}
        for _ in range(2):
            ball |= {(x + dx, y + dy) for x, y in ball for dx in (-1, 0, 1) for dy in (-1, 0, 1) if max(p[x, y][:3]) >= 60 and of_ball(p[x + dx, y + dy])}
        masks.append(ball)
    out = []
    for i, im in enumerate(ims):
        new = im.copy()
        q = new.load()
        for x, y in masks[i]:
            near = [j for j in sorted(range(len(ims)), key=lambda j: min(abs(j - i), len(ims) - abs(j - i))) if (x, y) not in masks[j]]
            q[x, y] = ims[near[0]].getpixel((x, y)) if near else (0, 0, 0, 0)
        out.append(biggest(new))
    return out


def biggest(im):
    """Only the largest piece of a picture."""
    p = im.load()
    left = {(x, y) for y in range(im.height) for x in range(im.width) if p[x, y][3] > 0}
    best = set()
    while left:
        piece, edge = set(), [left.pop()]
        while edge:
            x, y = edge.pop()
            piece.add((x, y))
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if n in left:
                    left.remove(n)
                    edge.append(n)
        best = max(best, piece, key=len)
    out = Image.new("RGBA", im.size)
    for at in best:
        out.putpixel(at, p[at])
    return out


def ball_at(view, t):
    """Where a ball is at `t` of its round: a throw to the other hand, and the throw back."""
    left, right, top = HANDS[view][:3]
    a, b = (right, left) if t < 0.5 else (left, right)
    k = t % 0.5 * 2
    if k < HOLD:  # it sinks a little in the hand before it is thrown
        return a[0], a[1] + math.sin(k / HOLD * math.pi)
    k = (k - HOLD) / (1 - HOLD)
    y = a[1] + (b[1] - a[1]) * k
    return a[0] + (b[0] - a[0]) * k, y - 4 * k * (1 - k) * (y - top)


def draw_ball(im, at, look):
    x, y = round(at[0]), round(at[1])
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            if abs(dx) + abs(dy) <= 3 and max(abs(dx), abs(dy)) == 2:
                im.putpixel((x + dx, y + dy), DARK)
    main, light, dark = look
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            c = light if (dx, dy) == (-1, -1) else dark if dx + dy >= 1 and (dx == 1 or dy == 1) and (dx, dy) != (1, 0) else main
            im.putpixel((x + dx, y + dy), c + (255,))


def juggling(view, bodies):
    out = []
    for i in range(ROUND):
        body = bodies[HANDS[view][4][i % 4]]
        air = Image.new("RGBA", body.size)
        for n, look in enumerate(BALLS):
            draw_ball(air, ball_at(view, (i / ROUND + n / 3) % 1.0), look)
        out.append(Image.alpha_composite(air, body) if HANDS[view][3] else Image.alpha_composite(body, air))
    return out


def motley(im):
    out = im.copy()
    out.putdata([dyed(p) for p in im.get_flattened_data()])
    return out


def main():
    n = 0
    for f in sorted((HD / "frames/engineer").rglob("*.*")):
        to = HD / "frames/juggler" / f.relative_to(HD / "frames/engineer")
        to.parent.mkdir(parents=True, exist_ok=True)
        if f.suffix == ".png":
            motley(Image.open(f).convert("RGBA")).save(to)
            n += 1
        elif f.suffix == ".json":
            shutil.copy(f, to)
    act = HD / "acts/juggler/juggle"
    act.mkdir(parents=True, exist_ok=True)
    for view in HANDS:
        drawn = [Image.open(f).convert("RGBA") for f in sorted((HD / "acts/engineer/juggle").glob(view + "_*.png"))]
        for i, im in enumerate(juggling(view, [motley(b) for b in wiped(drawn)])):
            im.save(act / f"{view}_{i:02d}.png")
            n += 1
    print(n, "pictures")


if __name__ == "__main__":
    main()
