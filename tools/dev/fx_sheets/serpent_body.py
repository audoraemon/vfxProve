"""Bakes the Pale Serpent's body (src/fx/death/pale_serpent.gd, Piece): assets/pixellab/fx/pale_serpent/body.png, and
the ring of broad scales over the joint of neck and body, ruff.png.

One cell is a short round length of body lying one of WAYS ways across the screen (columns: which way the tail lies,
from right, turning clockwise) at one of SIZES half-widths (rows, art pixels). Lit from the upper left; green scales on
the flank, paler plates on the belly, a dark edge along both sides, and a mane of white feathers along the back, which
lies toward the top of the screen. Feather rows and scales repeat at the distance the pieces stand apart on screen, so
pieces laid along the path join into one body.

Run: python -X utf8 tools/dev/fx_sheets/serpent_body.py [preview.png]
"""
import math
import sys

import numpy as np
from PIL import Image

WAYS = 16
SIZES = [14, 13, 12, 11, 10, 9, 8]
CELL = 56
RUFF = (32, 20)    # the ruff's picture; its middle, 6 down, lies on the neck's cut
GAP = 0.45      # PaleSerpentFx.GAP, ground units
SCALE = 2.0     # PaleSerpentFx.SCALE, world pixels an art pixel
OUT = "assets/pixellab/fx/pale_serpent/body.png"

SKIN = [(0x05, 0x14, 0x12), (0x09, 0x2d, 0x22), (0x0f, 0x3e, 0x2a), (0x21, 0x55, 0x33), (0x31, 0x6a, 0x41), (0x47, 0x82, 0x50), (0x68, 0x9d, 0x66)]
BELLY = [(0x0d, 0x2c, 0x25), (0x1c, 0x47, 0x33), (0x2f, 0x5f, 0x40), (0x44, 0x78, 0x4e), (0x5d, 0x92, 0x5e)]
PLUME = [(0x3f, 0x46, 0x58), (0x6d, 0x74, 0x87), (0x9d, 0xa0, 0xb2), (0xae, 0xba, 0xc3), (0xd5, 0xe0, 0xe2), (0xee, 0xf5, 0xf3)]
LINE = (0x02, 0x05, 0x05)
LIGHT = np.array([-0.50, -0.70, 0.51])
UP = np.array([0.0, -0.87, 0.50])


def spacing(d):
	"""Art pixels between two pieces along the screen way d."""
	g = np.array([(d[0] / 32 + d[1] / 16) / 2, (d[1] / 16 - d[0] / 32) / 2])
	return GAP / np.linalg.norm(g) / SCALE


def cell(way, r):
	ang = math.tau * way / WAYS
	d = np.array([math.cos(ang), math.sin(ang)])
	n = np.array([-d[1], d[0]])
	if n[1] < 0:
		n = -n                       # across the body, toward the bottom of the screen
	img = np.zeros((CELL, CELL, 4), np.uint8)
	c = (CELL - 1) / 2
	ys, xs = np.mgrid[0:CELL, 0:CELL]
	qx, qy = xs - c, ys - c
	a = qx * d[0] + qy * d[1]
	b = qx * n[0] + qy * n[1]
	s = np.clip(b / r, -0.999, 0.999)
	z = np.sqrt(1 - s * s)
	inside = (np.abs(b) <= r) & (a * a + b * b <= (r + 0.4) ** 2)
	light = (n[0] * s) * LIGHT[0] + (n[1] * s) * LIGHT[1] + z * LIGHT[2]
	up = (n[0] * s) * UP[0] + (n[1] * s) * UP[1] + z * UP[2]
	gap = spacing(d)
	per = gap / max(1, round(gap / 5.0))
	phi = np.arcsin(s) * r
	# Scales: rows of rounded shields pointing back, each lying over the next.
	row = np.floor(a / per)
	rim = np.zeros_like(a)
	face = np.zeros_like(a)
	wide = 5.2
	for k in (0, -1, -2):
		rr = row + k
		off = np.where(np.mod(rr, 2) == 0, 0.0, wide / 2)
		pc = np.mod(phi + off + wide / 2, wide) - wide / 2
		along = (a - rr * per) / (per * 1.9)
		dist = np.sqrt(np.clip(along, 0, None) ** 2 + (pc / (wide * 0.56)) ** 2)
		hit = (dist <= 1.0) & (face == 0)
		face[hit] = 1
		rim[hit & (dist > 0.76)] = 1
		rim[hit & (dist < 0.34)] = -1
	v = 0.27 + light * 0.60 - rim * 0.16
	skin = np.clip((v * len(SKIN)).astype(int), 0, len(SKIN) - 1)
	plate = np.mod(a, gap / max(1, round(gap / 4.0))) < 1.0
	bv = np.clip(((0.30 + light * 0.75 - plate * 0.28) * len(BELLY)).astype(int), 0, len(BELLY) - 1)
	belly = up < -0.40
	for y in range(CELL):
		for x in range(CELL):
			if not inside[y, x]:
				continue
			col = BELLY[bv[y, x]] if belly[y, x] else SKIN[skin[y, x]]
			if abs(b[y, x]) > r - 1.0 and abs(a[y, x]) < r * 0.62:
				col = LINE
			img[y, x] = (*col, 255)

	# The mane: rows of feathers rooted along the back, leaning back and out; the row nearer the head lies over the next.
	sr = float(np.clip(UP[0] * n[0] + UP[1] * n[1], -0.95, 0.95))
	mid = math.asin(sr)
	rng = np.random.default_rng(1000 * way + r)
	plume = np.full((CELL, CELL), -1, int)
	step = gap / max(1, round(gap / 6.0))
	rows = int(math.ceil(r * 0.8 / step))
	for k in range(rows, -rows - 1, -1):
		a0 = k * step - r * 0.25
		if abs(a0) > r * 0.8:
			continue
		spread = [-0.62, 0.62, -0.32, 0.32, 0.0]
		for j, da in enumerate(spread):
			th = mid + da + (0.10 if k % 2 else -0.10)
			if math.cos(th) < -0.25:
				continue
			out = np.array([n[0], n[1]]) * math.sin(th)
			root = d * a0 + out * r * 0.92
			lay = (0.95 - abs(da) * 0.35)
			tip = root + d * r * 0.98 * lay + out * r * (0.34 + 0.10 * ((k + j) % 2)) + np.array([0, 0.9 * abs(da)])
			ax = tip - root
			ln = np.linalg.norm(ax)
			ax = ax / ln
			sd = np.array([-ax[1], ax[0]])
			u = ((qx - root[0]) * ax[0] + (qy - root[1]) * ax[1]) / ln
			w = (qx - root[0]) * sd[0] + (qy - root[1]) * sd[1]
			half = max(1.5, r * 0.19) * np.where(u < 0.35, 0.55 + u / 0.35 * 0.45, np.sqrt(np.clip((1 - u) / 0.65, 0, 1)))
			on = (u >= 0) & (u <= 1) & (np.abs(w) <= half)
			# The side of the blade turned to the light, its quill, its shaded edge.
			lit = np.sign(sd[0] * LIGHT[0] + sd[1] * LIGHT[1]) * w
			nl = out[0] * LIGHT[0] + out[1] * LIGHT[1] + math.cos(th) * LIGHT[2]
			tone = 2.6 + nl * 1.9 + np.where(lit > 0.3, 0.7, -0.2) - (u < 0.22) * 1.0
			tone = np.where(half - np.abs(w) < 0.8, np.where(lit < 0, 0.6 + nl, tone), tone)
			tone = np.clip(np.round(tone), 0, len(PLUME) - 1).astype(int)
			plume[on] = tone[on]
	for y in range(CELL):
		for x in range(CELL):
			if plume[y, x] >= 0:
				img[y, x] = (*PLUME[plume[y, x]], 255)
	# A dark line round the feathers where they stand out past the body.
	solid = img[..., 3] > 0
	for y in range(1, CELL - 1):
		for x in range(1, CELL - 1):
			if solid[y, x] or inside[y, x]:
				continue
			if any(plume[y + j, x + i] >= 0 for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
				img[y, x] = (*LINE, 255)
	return Image.fromarray(img, "RGBA")


def ruff():
	"""The ring of broad scales where the neck widens into the body, seen from the front: it hides the straight cut of the
	head's sheet. No outline of its own: it lies on the body and must read as part of it."""
	w, h = RUFF
	cx, cy = (w - 1) / 2, 6.0
	img = np.zeros((h, w, 4), np.uint8)
	ys, xs = np.mgrid[0:h, 0:w]
	# Lowest row first: each row lies over the one under it, as on the neck.
	for ring, (rx, ry, drop, n) in enumerate([(13.0, 4.5, 6.0, 7), (13.5, 4.0, 2.5, 8), (13.5, 3.0, -1.5, 7)]):
		for j in range(n):
			th = math.pi * (j + 0.5) / n
			px, py = cx - rx * 0.90 * math.cos(th), cy + drop + ry * math.sin(th)
			half = 0.9 + 2.9 * math.sin(th) ** 0.6
			u = (ys - py + 2.0) / 6.0
			v = (xs - px) / half
			on = (u >= 0) & (np.abs(v) <= 1) & (u <= np.sqrt(np.clip(1 - v * v * 0.9, 0, 1)))
			nx = -math.cos(th)
			lit = nx * LIGHT[0] + 0.25 * LIGHT[1] * -1 * 0.3 + math.sin(th) * LIGHT[2]
			tone = 1.8 + lit * 2.4 - np.clip(v * 0.7, -0.5, 0.6) + (u < 0.45) * 0.5
			tone = np.where(u > np.sqrt(np.clip(1 - v * v * 0.9, 0, 1)) - 0.24, 0.6 + lit, tone)
			t = np.clip(np.round(tone), 0, len(SKIN) - 1).astype(int)
			for y, x in zip(*np.nonzero(on)):
				img[y, x] = (*SKIN[t[y, x]], 255)
	return Image.fromarray(img, "RGBA")


def main():
	collar = ruff()
	collar.save(OUT.replace("body.png", "ruff.png"), optimize=True)
	if len(sys.argv) > 2:
		head = Image.open(OUT.replace("body.png", "head_east.png")).convert("RGBA")
		pre = Image.new("RGBA", (110, 110), (90, 80, 70, 255))
		pre.alpha_composite(cell(6, 14), (32 + 3 + 20 - 28, 36 + 27 + 5 - 28))
		pre.alpha_composite(head, (20, 5))
		pre.alpha_composite(collar, (int(20 + 32 + 3.5 - RUFF[0] / 2), 5 + 36 + 27 - 6))
		pre.convert("RGB").resize((770, 770), 0).save(sys.argv[2])
	sheet = Image.new("RGBA", (WAYS * CELL, len(SIZES) * CELL))
	cells = {}
	for j, r in enumerate(SIZES):
		for w in range(WAYS):
			cells[w, j] = cell(w, r)
			sheet.paste(cells[w, j], (w * CELL, j * CELL))
	sheet.save(OUT, optimize=True)
	print("body.png", sheet.size)
	if len(sys.argv) > 1:
		pre = Image.new("RGBA", (520, 330), (90, 80, 70, 255))
		pts = []
		x, y = 60.0, 60.0
		for i in range(64):
			th = 0.5 + 1.2 * math.sin(i * 0.17) + i * 0.10
			dd = np.array([math.cos(th), math.sin(th)])
			pts.append((x, y, th))
			x += dd[0] * spacing(dd)
			y += dd[1] * spacing(dd)
		mx, my = min(p[0] for p in pts) - 40, min(p[1] for p in pts) - 40
		for i, (x, y, th) in sorted(enumerate(pts), key=lambda q: q[1][1]):
			j = min(len(SIZES) - 1, int(i / 64 * len(SIZES)))
			im = cells[int(round(th / (math.tau / WAYS))) % WAYS, j]
			pre.alpha_composite(im, (max(0, int(x - mx - CELL / 2)), max(0, int(y - my - CELL / 2))))
		pre = pre.crop(pre.convert("RGB").getbbox())
		both = Image.new("RGBA", (max(sheet.width, 1040), 660 + 112), (90, 80, 70, 255))
		both.alpha_composite(sheet.crop((0, 0, sheet.width, 112)), (0, 0))
		both.alpha_composite(pre.resize((pre.width * 2, pre.height * 2), 0), (0, 112))
		both.convert("RGB").resize((both.width * 3 // 2, both.height * 3 // 2), 0).save(sys.argv[1])


main()
