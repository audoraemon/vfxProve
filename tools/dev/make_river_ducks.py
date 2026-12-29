"""Draws the river's ducks (RiverLife) by hand, pixel by pixel: a mallard drake, a hen and a duckling, seen from the side, bill to the right.

Usage (from the project root):  python tools/dev/make_river_ducks.py [--out DIR]
Writes ducks.png: a row a kind (drake, hen, duckling), 18 x 16 px cells, the waterline 11 px down; the columns are COLUMNS.
"""
import os
import sys

from PIL import Image

OUT = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else "assets/pixellab/river/"
CELL, WATER = (18, 16), 11
LINE = (30, 26, 28, 255)
COLUMNS = ["swim", "look", "dip", "tail", "preen", "sleep", "up", "down"]
# g head, w neck ring, y bill, c breast, b flank, l light flank, d back, t tail, k eye, s wing patch
PAL = {
    "drake": {"g": (34, 104, 72), "h": (58, 146, 92), "w": (232, 230, 220), "y": (226, 184, 66), "c": (116, 66, 44), "b": (168, 164, 156),
              "l": (202, 198, 188), "d": (104, 92, 84), "t": (52, 46, 48), "k": (20, 18, 20), "s": (62, 92, 168)},
    "hen": {"g": (126, 92, 58), "h": (156, 118, 76), "w": (150, 112, 72), "y": (206, 138, 62), "c": (138, 100, 64), "b": (148, 110, 72),
            "l": (178, 138, 94), "d": (106, 78, 52), "t": (88, 64, 46), "k": (24, 20, 20), "s": (62, 92, 168)},
    "duckling": {"g": (222, 188, 84), "h": (238, 208, 112), "w": (222, 188, 84), "y": (190, 120, 60), "c": (232, 200, 100), "b": (222, 188, 84),
                 "l": (242, 218, 130), "d": (156, 122, 62), "t": (140, 108, 58), "k": (24, 20, 20), "s": (156, 122, 62)},
}
# Each drawing's last line lies at the water.
BIG = {
    "swim": ["......gh..", "......gkyy", "......ww..", "t.dddddcc.", "ttdssdbbcc", ".lllllbbc."],
    "look": [".......gh.", ".......gky", ".......g..", "t.....ww..", "t.dddddcc.", "ttdssdbbcc", ".lllllbbc."],
    "dip": ["t.ddddd...", "ttdssdbbc.", ".lllllbccw", ".........g"],
    "tail": ["...t....", "..tt....", "..llt...", ".lbbd...", ".bbbdd..", ".cbbd..."],
    "preen": ["....gh....", "...yggww..", "t.dyddccc.", "ttdssdbbcc", ".lllllbbc."],
    "sleep": ["....gh....", "t.dgggdcc.", "ttdyddbbcc", ".lllllbbc."],
    "up": ["..d.d....", "..ddd....", "..ddds.gh", "...dds.gk", "t..dddwwy", "ttdddbcc.", "..lllbc.."],
    "down": [".......gh", ".......gk", "t..dddwwy", "ttdddbcc.", "..dddsc..", "..dds....", "..d......"],
}
SMALL = {
    "swim": ["...hky", "tddcc.", ".lbbc."],
    "look": ["...h..", "...hky", "tddcc.", ".lbbc."],
    "dip": ["tddc..", ".lbbch"],
    "tail": [".t..", ".ld.", ".bbd"],
    "preen": ["..hk..", "tdygc.", ".lbbc."],
    "sleep": ["tdhgc.", ".lbbc."],
    "up": [".d.hky", ".ddcc.", "tlbbc."],
    "down": ["...hky", "tddcc.", ".dbbc."],
}


def cell(rows, pal):
    im = Image.new("RGBA", CELL)
    px = im.load()
    w = max(len(r) for r in rows)
    x0, y0 = (CELL[0] - w) // 2, WATER - len(rows)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                px[x0 + x, y0 + y] = pal[c] + (255,)
    src = im.copy().load()
    for y in range(CELL[1]):
        for x in range(CELL[0]):
            if src[x, y][3] or y > WATER - 1:
                continue  # (no line under it: there the water is)
            for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= x + i < CELL[0] and 0 <= y + j < CELL[1] and src[x + i, y + j][3]:
                    px[x, y] = LINE
                    break
    return im


os.makedirs(OUT, exist_ok=True)
sheet = Image.new("RGBA", (CELL[0] * len(COLUMNS), CELL[1] * 3))
for j, kind in enumerate(("drake", "hen", "duckling")):
    for i, name in enumerate(COLUMNS):
        sheet.paste(cell((SMALL if kind == "duckling" else BIG)[name], PAL[kind]), (i * CELL[0], j * CELL[1]))
sheet.save(os.path.join(OUT, "ducks.png"))
