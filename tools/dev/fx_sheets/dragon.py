"""Makes the dragon of Dragonfire Parade fit the game's pixels (src/fx/set2/dragon_sprite.gd): assets/fx/dragon_idle.png and dragon_roar.png.

The clips (assets/pixellab/dragon_video) were drawn 1.5 times too small and shown enlarged, so each of their pixels was a pixel and a half of the
town's. Here they are redrawn at their true size (each step tripled along its edges, then halved, then put back on the clip's own tones), and lit:
the hide is dark, scorched scales with the fire showing through where the clip is brightest, the light comes from the upper left, and the side
turned away from it lies in shade. Run: python tools/dev/fx_sheets/dragon.py [--look out.png]"""
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
FRAME, BIG, ACROSS = 256, 384, 6
# Dark hide to white-hot: the clip's brightness is read as how much fire shows.
TONES = np.array([[0.075, 0.045, 0.050], [0.135, 0.060, 0.055], [0.215, 0.075, 0.055], [0.330, 0.095, 0.050], [0.480, 0.135, 0.045], [0.660, 0.205, 0.045],
    [0.830, 0.330, 0.060], [0.950, 0.500, 0.110], [1.0, 0.690, 0.240], [1.0, 0.860, 0.480], [1.0, 0.970, 0.820]])


def tripled(a):
    """Scale3x: edges stay edges."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge"); eq = lambda x, y: (x == y).all(-1)[..., None]
    A, B, C, D, E, F, G, H, I = (p[i:i + a.shape[0], j:j + a.shape[1]] for i in range(3) for j in range(3))
    db, bf, dh, hf = eq(D, B) & ~eq(D, H) & ~eq(B, F), eq(B, F) & ~eq(B, D) & ~eq(F, H), eq(D, H) & ~eq(D, B) & ~eq(H, F), eq(H, F) & ~eq(D, H) & ~eq(B, F)
    out = np.empty((a.shape[0] * 3, a.shape[1] * 3, a.shape[2]), a.dtype)
    cells = [np.where(db, D, E), np.where((db & ~eq(E, C)) | (bf & ~eq(E, A)), B, E), np.where(bf, F, E), np.where((db & ~eq(E, G)) | (dh & ~eq(E, A)), D, E), E,
        np.where((bf & ~eq(E, I)) | (hf & ~eq(E, C)), F, E), np.where(dh, D, E), np.where((dh & ~eq(E, I)) | (hf & ~eq(E, G)), H, E), np.where(hf, F, E)]
    for k, c in enumerate(cells):
        out[k // 3::3, k % 3::3] = c
    return out


def blur(v, r):
    for ax in (0, 1):
        q = np.cumsum(np.pad(v, [(r + 1, r) if i == ax else (0, 0) for i in (0, 1)], mode="edge"), ax)
        v = (np.take(q, range(2 * r + 1, q.shape[ax]), ax) - np.take(q, range(0, q.shape[ax] - 2 * r - 1), ax)) / (2 * r + 1)
    return v


def redraw(frame):
    a = np.asarray(frame.convert("RGBA")).astype(np.float32) / 255
    big = tripled(a); big = big.reshape(BIG, 2, BIG, 2, 4).mean((1, 3)); solid = big[..., 3] > 0.5
    rgb = big[..., :3] / np.maximum(big[..., 3:], 1e-3); lum = rgb @ np.array([0.42, 0.50, 0.08])
    # What is bright only beside its neighbours is a scale's lit edge; what is bright all over is fire under the hide.
    w = np.maximum(blur(solid.astype(np.float32), 9), 1e-3); wide = blur(np.where(solid, lum, 0), 9) / w
    v = 0.64 * lum ** 1.5 + 0.85 * np.clip(lum - wide, -1, 0.16) + 0.14
    # Round: its left and upper sides face the light.
    s = blur(solid.astype(np.float32), 16); gy, gx = np.gradient(s); v += np.clip((gx * 0.7 + gy * 0.6) * 11, -0.17, 0.15)
    # The melt at its feet keeps its heat.
    ys = np.arange(BIG)[:, None] / BIG; v = np.where(ys > 0.855, np.maximum(v, lum ** 1.2 * 0.95), v)
    col = TONES[np.clip((np.clip(v, 0, 0.999) * len(TONES)).astype(int), 0, len(TONES) - 1)]
    own = np.round(rgb * 10) / 10 * (0.55 + 0.45 * np.clip(v * 1.6, 0, 1))[..., None]  # some of the clip's own red stays in the hide and the wings
    out = np.zeros((BIG, BIG, 4)); out[..., :3] = 0.60 * col + 0.40 * own; out[..., 3] = solid
    return Image.fromarray(np.uint8(out * 255 + 0.5), "RGBA")


if __name__ == "__main__":
    src, dst = os.path.join(ROOT, "assets", "pixellab", "dragon_video"), os.path.join(ROOT, "assets", "fx"); looks = []
    for name in ("dragon_idle", "dragon_roar"):
        strip = Image.open(os.path.join(src, name + ".png")); n = strip.width // FRAME
        sheet = Image.new("RGBA", (BIG * ACROSS, BIG * -(-n // ACROSS)))
        for i in range(n):
            f = redraw(strip.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME))); sheet.paste(f, (i % ACROSS * BIG, i // ACROSS * BIG))
            if i == 5:
                looks += [strip.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME)).resize((BIG, BIG), Image.NEAREST), f]
        sheet.save(os.path.join(dst, name + ".png"), optimize=True); print(name, n, sheet.size, os.path.getsize(os.path.join(dst, name + ".png")) // 1024, "KB")
    if "--look" in sys.argv:
        back = Image.new("RGB", (BIG * 4, BIG), (128, 120, 104))
        for k, f in enumerate(looks):
            back.paste(f, (k * BIG, 0), f)
        back.save(sys.argv[sys.argv.index("--look") + 1])
