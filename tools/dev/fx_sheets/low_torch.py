"""assets/pixellab/wall_torch_low.png: the wall torch as it burns at noon, a low flame and a thread of smoke. Same six 15 x 24 frames, cup and stem as
wall_torch.png, whose flame is taken off. Run from the project's folder: python tools/dev/fx_sheets/low_torch.py"""
from PIL import Image

W, H, CUP = 15, 24, 14
D, M, C = (255, 106, 26, 255), (255, 176, 64, 255), (255, 240, 176, 255)
S1, S2 = (120, 112, 108, 120), (132, 126, 122, 70)
# Rows from the cup up: each a run of (x, colour).
FRAMES = [
    [[(5, D), (6, M), (7, C), (8, M), (9, D)], [(6, D), (7, M), (8, D)], [(6, D), (7, M)], [(7, D)]],
    [[(5, D), (6, M), (7, C), (8, C), (9, D)], [(6, D), (7, M), (8, M)], [(7, M), (8, D)], [(8, D)]],
    [[(5, D), (6, M), (7, C), (8, M), (9, D)], [(6, D), (7, C), (8, D)], [(7, M), (8, D)]],
    [[(5, D), (6, C), (7, C), (8, M), (9, D)], [(6, M), (7, M), (8, D)], [(6, D), (7, D)], [(6, D)]],
    [[(5, D), (6, M), (7, C), (8, M), (9, D)], [(5, D), (6, M), (7, M)], [(6, D), (7, D)]],
    [[(5, D), (6, M), (7, C), (8, C), (9, D)], [(6, D), (7, M), (8, D)], [(7, M)], [(7, D)]],
]
SMOKE = [[(8, 8, S1), (8, 7, S1), (9, 4, S2)], [(8, 7, S1), (9, 6, S1), (9, 3, S2)], [(8, 9, S1), (9, 6, S1), (9, 5, S2)],
         [(7, 8, S1), (8, 5, S1), (9, 4, S2)], [(7, 9, S1), (8, 8, S1), (8, 4, S2)], [(8, 8, S1), (8, 6, S1), (9, 2, S2)]]

src = Image.open("assets/pixellab/wall_torch.png").convert("RGBA")
out = Image.new("RGBA", src.size)
for f in range(6):
    out.paste(src.crop((f * W, CUP, f * W + W, H)), (f * W, CUP))
    for x in range(W):  # the cup's horns, above its rim
        for y in range(CUP):
            c = src.getpixel((f * W + x, y))
            if c[3] and max(c[:3]) < 90:
                out.putpixel((f * W + x, y), c)
    for r, row in enumerate(FRAMES[f]):
        for x, c in row:
            out.putpixel((f * W + x, CUP - r), c)
    for x, y, c in SMOKE[f]:
        out.putpixel((f * W + x, y), c)
out.save("assets/pixellab/wall_torch_low.png")


# assets/pixellab/bowl_flame.png: the fire in a street torch's bowl, six 13 x 20 frames (its base is the bottom row's middle), burning high on the
# first row and low, as at noon, on the second.
import math  # noqa: E402

BW, BH = 13, 20


def tongue(px, f, x0, high, wide, phase):
    high = int(high)
    for y in range(high):
        k = y / high
        sway = math.sin(f / 6 * math.tau + phase + k * 2.6) * 1.7 * k
        half = wide * (1 - k) ** 0.75 * (1.0 if k > 0.12 else 0.86)
        for x in range(BW):
            d = abs(x - (x0 + sway)) / max(half, 0.01)
            if d < 1.0:
                heat = (1 - d) * (1.15 - k)
                px[(x, BH - 1 - y)] = max(px.get((x, BH - 1 - y), 0.0), heat)


bowl = Image.new("RGBA", (BW * 6, BH * 2))
for row, (tall, wide) in enumerate([(16, 4.4), (7, 4.0)]):
    for f in range(6):
        px = {}
        lift = [0, 1, 2, 1, 0, -1][f] * (1 if row == 0 else 0)
        tongue(px, f, 6.0, tall + lift, wide, 0.0)
        tongue(px, f, 3.4, tall * 0.55 - lift * 0.5 if row == 0 else 4, 2.2, 2.0)
        tongue(px, f, 8.8, tall * 0.62 if row == 0 else 4, 2.2, 4.1)
        for (x, y), heat in px.items():
            if 0 <= y < BH:
                bowl.putpixel((f * BW + x, row * BH + y), C if heat > 0.62 else M if heat > 0.30 else D)
        if row == 0 and f in (2, 3):  # a spark leaves the tip
            bowl.putpixel((f * BW + 7, 0 if f == 3 else 1), D)
bowl.save("assets/pixellab/bowl_flame.png")
