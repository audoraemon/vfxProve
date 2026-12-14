import glob, os
from PIL import Image, ImageDraw
R = "./"
C = R + "assets/pixellab/crusade/"
A = "C:/BURIN_NITRO/Godot/art_archive/crusade_2026-12-14/round4/"
OUT = R + ".superpowers/sdd/2026-12-14-crusade/art-round4/"
BG = (74, 92, 74, 255)
def rows_sheet(path, rows, scale=3, cell=None):
    """rows: [(label, [file...])]"""
    imgs = [[Image.open(f).convert("RGBA") for f in fl] for _, fl in rows]
    cw = cell or max(i.width for r in imgs for i in r); ch = max(i.height for r in imgs for i in r)
    lab = 150; n = max(len(r) for r in imgs)
    W = lab + n * cw * scale; H = len(rows) * (ch * scale + 4) + 4 + (ch + 8)
    sh = Image.new("RGBA", (W, H), BG); d = ImageDraw.Draw(sh)
    for y, ((label, _), r) in enumerate(zip(rows, imgs)):
        oy = y * (ch * scale + 4) + 4
        d.text((4, oy + 4), label, fill=(255, 255, 255, 255))
        for x, i in enumerate(r):
            big = i.resize((i.width * scale, i.height * scale), Image.NEAREST)
            sh.alpha_composite(big, (lab + x * cw * scale + (cw - i.width) * scale // 2, oy + (ch - i.height) * scale))
    # a 1x strip (what zoom 1 shows) of the last row's frames
    oy = len(rows) * (ch * scale + 4) + 8
    d.text((4, oy), "after at 1x", fill=(255, 255, 255, 255))
    for x, i in enumerate(imgs[-1]):
        sh.alpha_composite(i, (lab + x * cw * scale, oy))
    sh.convert("RGB").save(OUT + path)
def g(p): return sorted(f for f in glob.glob(p) if f.endswith(".png"))
# H1
rows_sheet("review_h1_swing.png", [("BEFORE SE", g(A+"h1_swing/south-east_0[1-8].png")), ("AFTER  SE", g(C+"h1_footman/swing/south-east_0[1-8].png")),
    ("BEFORE NE", g(A+"h1_swing/north-east_0[1-8].png")), ("AFTER  NE", g(C+"h1_footman/swing/north-east_0[1-8].png"))])
# H9
rows_sheet("review_h9_swing.png", [("BEFORE SE", g(A+"h9_champion_swing/south-east_0[3-6].png")), ("AFTER  SE", g(C+"h9_champion/swing/south-east_0[3-6].png"))])
# H3
rows_sheet("review_h3_shoot.png", [("BEFORE NE", g(A+"h3_shoot/north-east_0[5-8].png")), ("AFTER  NE", g(C+"h3_crossbowman/shoot/north-east_0[5-8].png"))])
# H8
rows_sheet("review_h8_ram.png", [("BEFORE hit", g(A+"h8_hit/south-west_0[0-8].png")), ("AFTER  hit", g(C+"h8_battering_ram/hit/south-west_0[0-8].png")),
    ("AFTER  roll", g(C+"h8_battering_ram/roll/south-west_0[0-8].png"))])
# H4
O = A + "h4_holy_knight/"; N = C + "h4_holy_knight/"
rows_sheet("review_h4_before.png", [("BEFORE gallop SE", g(O+"gallop/south-east_0?.png")), ("BEFORE charge SE", g(O+"charge/south-east_0?.png")),
    ("BEFORE charge NE", g(O+"charge/north-east_0?.png"))], cell=48)
rows_sheet("review_h4_after_se.png", [("AFTER idle SE", g(N+"breathing-idle/south-east_0?.png")), ("AFTER walk SE", g(N+"walking-4-frames/south-east_0?.png")),
    ("AFTER gallop SE", g(N+"gallop/south-east_0?.png")), ("AFTER charge SE", g(N+"charge/south-east_0?.png")), ("AFTER hit SE", g(N+"hit/south-east_0?.png")),
    ("AFTER death SE", g(N+"death/south-east_0?.png"))], cell=48)
rows_sheet("review_h4_after_ne.png", [("AFTER idle NE", g(N+"breathing-idle/north-east_0?.png")), ("AFTER walk NE", g(N+"walking-4-frames/north-east_0?.png")),
    ("AFTER gallop NE", g(N+"gallop/north-east_0?.png")), ("AFTER charge NE", g(N+"charge/north-east_0?.png")), ("AFTER hit NE", g(N+"hit/north-east_0?.png")),
    ("AFTER death NE", g(N+"death/north-east_0?.png"))], cell=48)
print("ok")
