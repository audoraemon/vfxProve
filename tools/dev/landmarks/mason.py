"""Stone buildings modelled in small blocks and drawn in the game's angle: 32 blocks to a ground unit, one to a pixel of height.

A Model is a block of air with its front corner (the sprite's anchor) at ground (0, 0); the building stands at negative x and y, the left
wall faces +y, the right wall +x. draw() looks along the game's iso line, lights it from the sun's side (up and to the left) with cast
shadows and dark corners, lays the stones, and gives the picture and its face map.
"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

SUN = np.array([-0.45, 0.45, 0.77])
AIR, STONE, DARK, WOOD, IRON, SLATE, GLASS, TRIM, GOLD, CORE = range(10)
RAMPS = {   # dark to light
    "pale": [(34, 29, 40), (60, 53, 64), (90, 81, 86), (121, 110, 107), (152, 140, 128), (182, 169, 149), (208, 196, 170), (232, 222, 196)],
    "town": [(42, 37, 46), (66, 58, 66), (92, 82, 86), (120, 107, 105), (147, 132, 123), (172, 156, 141), (194, 179, 160), (214, 202, 182)],
    "wood": [(30, 21, 20), (52, 35, 28), (78, 52, 36), (104, 72, 47), (132, 95, 62), (158, 120, 82), (180, 144, 104), (200, 168, 128)],
    "slate": [(26, 28, 44), (38, 44, 68), (52, 62, 92), (68, 82, 116), (88, 104, 138), (110, 128, 160), (136, 152, 180), (164, 178, 200)],
    "iron": [(16, 15, 20), (26, 25, 32), (38, 37, 46), (52, 51, 62), (70, 69, 82), (92, 91, 104), (118, 117, 130), (150, 148, 160)],
    "gold": [(60, 36, 18), (96, 60, 24), (136, 90, 32), (176, 124, 44), (208, 158, 64), (232, 190, 96), (246, 216, 136), (252, 236, 180)],
}


def rnd(*k):
    v = 2166136261
    for a in k:
        v = ((v ^ (int(a) & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    v ^= v >> 13; v = (v * 1274126177) & 0xFFFFFFFF; v ^= v >> 16
    return (v & 0xFFFF) / 65535.0


class Model:
    def __init__(self, w, d, h, out=0.25):
        self.o = out
        self.nx, self.ny, self.nz = int((w + 2 * out) * 32), int((d + 2 * out) * 32), h
        self.ox, self.oy = w + out, d + out        # ground (0, 0) in the grid
        self.m = np.zeros((self.nx, self.ny, self.nz), np.uint8)
        self.X, self.Y = np.meshgrid((np.arange(self.nx) + 0.5) / 32 - self.ox, (np.arange(self.ny) + 0.5) / 32 - self.oy, indexing="ij")

    def shape(self, inside, z0, z1, mat=STONE):
        z0, z1 = max(int(z0), 0), min(int(z1), self.nz)
        self.m[..., z0:z1][inside] = mat

    def box(self, x0, x1, y0, y1, z0, z1, mat=STONE):
        self.shape((self.X >= x0) & (self.X < x1) & (self.Y >= y0) & (self.Y < y1), z0, z1, mat)

    def round(self, cx, cy, r, z0, z1, mat=STONE):
        self.shape((self.X - cx) ** 2 + (self.Y - cy) ** 2 <= r * r, z0, z1, mat)

    def cone(self, cx, cy, r, z0, z1, mat=SLATE):
        for z in range(int(z0), int(z1)):
            self.round(cx, cy, r * (1 - (z - z0) / (z1 - z0)), z, z + 1, mat)

    def batter(self, x0, x1, y0, y1, z0, z1, out, mat=STONE):
        """A foot that leans out by `out` at z0 and meets the wall at z1."""
        for z in range(int(z0), int(z1)):
            k = out * (1 - (z - z0) / (z1 - z0))
            self.box(x0 - k, x1 + k, y0 - k, y1 + k, z, z + 1, mat)

    def hole(self, side, at, wall, z0, wide, high, deep, back=DARK, arch=True, frame=0):
        """An opening `wide` x `high` px in the wall at `wall` facing "L" (+y) or "R" (+x), its middle `at` along the wall, `deep` px in."""
        along, into = (self.X, self.Y) if side == "L" else (self.Y, self.X)
        for z in range(int(z0) - frame, int(z0 + high) + frame):
            for grow, d, mat in ((frame, 0, TRIM), (0, deep, back)) if frame else ((0, deep, back),):
                half, top = wide / 2.0 + grow, z0 + high + grow
                if z < max(z0 - grow, 0) or z >= top:
                    continue
                if arch and z > top - half:
                    r = half ** 2 - (z + 0.5 - (top - half)) ** 2
                    half = np.sqrt(max(r, 0.0))
                on = np.abs(along - at) * 32 <= half
                if mat == TRIM and d == 0:
                    self.m[..., z][on & (into < wall + 1.5 / 32) & (into > wall - 2 / 32)] = TRIM
                else:
                    self.m[..., z][on & (into > wall - d / 32) & (into < wall + 3 / 32)] = AIR
                    self.m[..., z][on & (into <= wall - d / 32) & (into > wall - (d + 2) / 32)] = mat


    def spot(self, x, y, z):
        return np.round([(x + self.ox) * 32, (y + self.oy) * 32, z], 3)

    def bite(self, x, y, z, r, seed, flat=1.0):
        """Break a jagged lump of `r` px out of the stone round (x, y, z); what it lays bare is the wall's rough core."""
        c = self.spot(x, y, z)
        lo = np.maximum(np.floor(c - r - 3), 0).astype(int); hi = np.minimum(np.ceil(c + r + 3), self.m.shape).astype(int)
        if (hi <= lo).any():
            return
        g = np.meshgrid(*[np.arange(a, b) + 0.5 for a, b in zip(lo, hi)], indexing="ij")
        d = np.sqrt((g[0] - c[0]) ** 2 + (g[1] - c[1]) ** 2 + ((g[2] - c[2]) * flat) ** 2)
        rough = np.random.default_rng(seed).random([int(n) // 3 + 2 for n in d.shape])
        rough = rough[tuple(np.meshgrid(*[np.arange(n) // 3 for n in d.shape], indexing="ij"))]
        gone = d < r * (0.72 + 0.5 * rough)
        part = self.m[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]]
        bare = nd.binary_dilation(gone, iterations=2) & (part == STONE)
        part[bare] = CORE; part[gone] = AIR

    def rubble(self, spots, seed, size=(2, 6), z=0):
        """Fallen blocks: at each (x, y) a stone of its own size, `z` px up."""
        for i, (x, y) in enumerate(spots):
            a, b, c = (size[0] + rnd(seed, i, k) * (size[1] - size[0]) for k in (1, 2, 3))
            zz = z(x, y) if callable(z) else z
            self.box(x - a / 64, x + a / 64, y - b / 64, y + b / 64, zz, zz + max(c * 0.8, 2))


def stones(u, v, seed, course=(5, 7), wide=(8, 15), period=0):
    """(tone, joint, top edge) of the stone at each (u, v): courses of uneven height, stones of uneven width."""
    tone, joint, edge = np.zeros(u.shape), np.zeros(u.shape, bool), np.zeros(u.shape, bool)
    ui, vi = u.astype(int) + 512, v.astype(int) + 8
    rows, z, r = {}, 0, 0
    while z <= vi.max():
        h = course[0] + int(rnd(seed, r, 1) * (course[1] - course[0] + 0.99))
        for k in range(h):
            rows[z + k] = (r, k, h)
        z += h; r += 1
    cuts = {}
    for q in range(r):
        x, i, line = -int(rnd(seed, q, 2) * 12), 0, np.zeros(1100, int)
        at = np.zeros(1100, bool)
        if period:                                                  # a strip: the same stones every `period` px
            n = max(round(period / (sum(wide) / 2)), 2); shift = int(rnd(seed, q, 2) * period)
            ends = [round(period * (e + 0.35 * (rnd(seed, q, e, 5) - 0.5)) / n) for e in range(n)]
            for p in range(1100):
                w = (p + shift) % period
                line[p] = sum(w >= e for e in ends) % n; at[p] = w in [e % period for e in ends]
            cuts[q] = (line, at)
            continue
        while x < 1100:
            w = wide[0] + int(rnd(seed, q, i, 3) * (wide[1] - wide[0] + 0.99))
            line[max(x, 0):max(x + w, 0)] = i
            if 0 <= x < 1100:
                at[x] = True
            x += w; i += 1
        cuts[q] = (line, at)
    lut = {}
    for y in np.ndindex(u.shape):
        r, k, h = rows[vi[y]]
        line, at = cuts[r]
        i = line[ui[y]]
        if (r, i) not in lut:
            lut[(r, i)] = rnd(seed, r, i, 4)
        tone[y], joint[y], edge[y] = lut[(r, i)], k == 0 or at[ui[y]], k == h - 1
    return tone, joint, edge


def draw(model, size, anchor, ramp="pale", seed=1, damp=12, streaks=(), period=0, soot=(), cracks=(), lit=False):
    w, h = size
    m, (nx, ny, nz) = model.m, model.m.shape
    px, py = np.meshgrid(np.arange(w) + 0.5, np.arange(h) + 0.5)
    sx, sy = (px - anchor[0]) / 32.0, (py - anchor[1]) / 16.0
    gx0, gy0 = (sx + sy) / 2, (sy - sx) / 2
    hit = np.zeros((h, w), bool)
    I, J, K = (np.zeros((h, w), int) for _ in range(3))
    PI, PJ, PK = (np.full((h, w), -1) for _ in range(3))
    li, lj, lk = (np.full((h, w), 9999) for _ in range(3))
    top = (nz + 2) / 32.0
    for s in np.arange(top, -(model.ox + model.oy), -1 / 128.0):
        z = 32 * s
        i, j, k = np.floor((gx0 + s + model.ox) * 32).astype(int), np.floor((gy0 + s + model.oy) * 32).astype(int), int(np.floor(z))
        if k < 0:
            break
        ok = (i >= 0) & (i < nx) & (j >= 0) & (j < ny) & (k < nz) & ~hit
        new = np.zeros_like(hit)
        if k < nz:
            new[ok] = m[i[ok], j[ok], k] > 0
        I[new], J[new], K[new] = i[new], j[new], k
        PI[new], PJ[new], PK[new] = li[new], lj[new], lk[new]
        hit |= new
        li, lj, lk = i, j, np.full((h, w), k)
    solid = np.pad(m > 0, 1)
    air = lambda a, b, c: ~solid[a + 1, b + 1, c + 1]
    face = np.zeros((h, w), int)                                    # 1 left (+y), 2 right (+x), 3 top
    t, l, r = air(I, J, np.minimum(K + 1, nz)), air(I, J + 1, K), air(I + 1, J, K)
    face[hit] = np.where((PK != K) & t, 3, np.where((PJ != J) & l, 1, np.where((PI != I) & r, 2, np.where(l, 1, np.where(r, 2, 3)))))[hit]
    soft = nd.gaussian_filter((m > 0).astype(np.float32), 1.6)
    grad = [-g for g in np.gradient(soft)]
    n = np.stack([g[I, J, K] for g in grad], -1)
    flat = np.array([[0, 0, 0], [0, 1, 0], [1, 0, 0], [0, 0, 1]], float)[face]
    n = n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-5) * 0.45 + flat * 0.55
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-5)
    # the sun's own way: is there stone between the texel and the sun?
    step = np.array([SUN[0] * 32, SUN[1] * 32, SUN[2] * 32 * 1.0]); step = step / np.abs(step).max()
    P = np.stack([I, J, K], -1) + 0.5 + flat * 1.2
    shade = np.zeros((h, w))
    for q in range(1, 60):
        c = np.floor(P + step * q).astype(int)
        ok = hit & (c >= 0).all(-1) & (c[..., 0] < nx) & (c[..., 1] < ny) & (c[..., 2] < nz)
        full = np.zeros((h, w), bool); full[ok] = m[c[ok][:, 0], c[ok][:, 1], c[ok][:, 2]] > 0
        shade = np.maximum(shade, full * (1.0 if q < 26 else 0.7))
    wide_ = nd.gaussian_filter((m > 0).astype(np.float32), 4.0)
    q = np.clip(np.floor(P + flat * 2).astype(int), 0, np.array(m.shape) - 1)
    corner = np.clip((wide_[q[..., 0], q[..., 1], q[..., 2]] - 0.24) / 0.4, 0, 1)
    lam = np.clip(n @ SUN, 0, 1)
    light = 0.42 + 0.74 * lam * (1 - 0.78 * shade) + 0.05 * n[..., 2] - 0.36 * corner
    light = np.where(face == 2, light + 0.02, light)
    mat = m[I, J, K]
    u = np.where(face == 1, I, np.where(face == 2, J, I))
    v = np.where(face == 3, J, K)
    tone, joint, edge = stones(u + np.where(face == 2, 200, np.where(face == 3, 90, 0)) * (period == 0), v, seed, period=period)
    wall = (mat == STONE) & (face != 3)
    paved = (mat == STONE) & (face == 3)
    k = np.ones((h, w))
    k[wall] = (0.90 + 0.18 * tone)[wall]
    odd = tone > 0.80
    k[wall & odd] *= 1.05
    k[wall & (tone < 0.14)] *= 0.88
    k[wall & edge] *= 1.07
    k[wall & joint] *= np.where(face == 1, 0.70, 0.74)[wall & joint]
    k[paved] = (0.95 + 0.07 * tone)[paved]
    k[paved & joint] *= 0.84
    k[(mat == TRIM)] = 1.10
    core = mat == CORE                                              # broken stone: lumps, no courses
    yy, xx = np.indices((h, w))
    if period:                                                      # one period on, the wall lies half as many px lower
        yy, xx = (yy - xx // period * (period // 2)) % h, xx % period
    lump = np.random.default_rng(seed + 5).random((h // 3 + 2, w // 3 + 2))[yy // 3, xx // 3]
    k[core] = (0.52 + 0.36 * lump)[core]
    for (a0, a1, zt, ln, side) in streaks:                          # rain runs down from a sill or a corbel
        on = wall & (face == side) & (u >= a0) & (u < a1) & (K < zt) & (K >= zt - ln)
        for y, x in zip(*np.nonzero(on)):
            g = rnd(seed, side, u[y, x], 7)
            if zt - K[y, x] < ln * (0.35 + 0.65 * g) and g > 0.35:
                k[y, x] *= 0.90
    foot = wall & (K < damp)
    k[foot] *= (0.86 + 0.14 * K / max(damp, 1))[foot]
    for (cx, cy, r, up) in soot:                                    # smoke licks up the wall: three plain steps, no speckle
        d = np.sqrt((px - cx) ** 2 + (np.where(py < cy, (py - cy) / up, (py - cy) * 1.3)) ** 2) / r + (tone - 0.5) * 0.35
        k[hit] *= np.where(d < 0.45, 0.42, np.where(d < 0.75, 0.62, np.where(d < 1.0, 0.82, 1.0)))[hit]
    for (cx, cy, long_, s) in cracks:
        x, y = float(cx), float(cy)
        for q in range(long_):
            yy, xx = int(y), int(x)
            if 0 <= yy < h and 0 <= xx < w - 1 and hit[yy, xx] and face[yy, xx] != 3 and mat[yy, xx] in (STONE, TRIM):
                k[yy, xx] *= 0.30; k[yy, xx + 1] *= 1.12
            y += 1; x += [-1, 0, 0, 1, 1][int(rnd(s, q, 1) * 5)] * (rnd(s, q, 2) < 0.7)
    lum = light * k
    out = np.zeros((h, w, 4))
    ramps = {STONE: ramp, TRIM: ramp, CORE: ramp, WOOD: "wood", IRON: "iron", SLATE: "slate", GOLD: "gold"}
    for mm, name in ramps.items():
        on = hit & (mat == mm)
        c = np.array(RAMPS[name], float) / 255
        p = np.clip(np.round(np.clip(lum - 0.16, 0, 0.9) / 0.9 * 7 * 2.5) / 2.5, 0, 7)
        a = np.floor(p).astype(int); b = np.minimum(a + 1, 7); f = (p - a)[..., None]
        out[on, :3] = (c[a] * (1 - f) + c[b] * f)[on]
    out[hit & (mat == DARK), :3] = np.array([30, 24, 34]) / 255
    out[hit & (mat == GLASS), :3] = np.array([248, 190, 84]) / 255 if lit else np.array([52, 60, 88]) / 255
    moss = foot & (K < damp * (0.45 + 0.75 * tone)) & (tone > 0.42) & ~joint
    out[moss, :3] = out[moss, :3] * [0.84, 0.95, 0.68]
    near = (I + J)
    far = np.zeros((h, w), bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        o = np.roll(near, (dy, dx), (0, 1)); oh = np.roll(hit, (dy, dx), (0, 1))
        far |= hit & oh & (o - near > 9)
    out[far, :3] *= 0.50
    seam = np.zeros((h, w), bool)
    for dx in (1, -1):                                              # a standing corner: one dark line beside the nearer stone
        o, oh = np.roll(near, dx, 1), np.roll(hit, dx, 1)
        seam |= hit & oh & (o - near > 2) & (np.roll(face, dx, 1) != 3) & (face != 3)
    out[seam & ~far, :3] *= 0.62
    up = np.roll(face, 1, 0); uh = np.roll(hit, 1, 0)
    lip = hit & uh & (up == 3) & (face != 3) & ~far
    out[lip, :3] = np.clip(out[lip, :3] * 1.16, 0, 1)
    # the front edge, where the left wall meets the right one
    le = np.roll(face, 1, 1)
    arris = hit & (face == 2) & (le == 1) & ~far
    out[arris, :3] = np.clip(out[arris, :3] * 1.18, 0, 1)
    out[hit, 3] = 1
    line = nd.binary_dilation(hit, structure=[[0, 1, 0], [1, 1, 1], [0, 1, 0]]) & ~hit
    out[line] = [30 / 255, 25 / 255, 35 / 255, 1]
    rgb = Image.fromarray((out[..., :3] * 255).round().astype(np.uint8)).quantize(56, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out[..., :3] = np.where(((mat == GLASS) & hit)[..., None], out[..., :3], np.asarray(rgb) / 255.0)
    kind = np.where(face == 1, 255, np.where(face == 2, 230, np.where(face == 3, 205, 0)))
    fm = np.dstack([n[..., 0] * 0.5 + 0.5, n[..., 1] * 0.5 + 0.5, np.clip(n[..., 2], 0, 1), kind / 255.0])
    near_i = nd.distance_transform_edt(~hit, return_distances=False, return_indices=True)
    fm = np.where((hit | line)[..., None], fm[near_i[0], near_i[1]], 0)
    return (out * 255).round().astype(np.uint8), (fm * 255).round().astype(np.uint8), {"face": face, "hit": hit, "K": K, "mat": mat}
