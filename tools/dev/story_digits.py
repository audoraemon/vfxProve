"""Build assets/fonts/KakDigits-*.ttf: the digits 0-9 of Caudex (SIL Open Font License, assets/fonts/Caudex-OFL.txt), scaled to stand as
high as Almendra's capitals. Almendra has only old-style digits: its 0 reads as "o" and its 1 as "I". The licence reserves the name
Caudex, so the cut-down font has its own name. It also holds a space (Almendra's, SPACE_K as wide): a FontVariation's extra word space only
reaches the space of the font it wraps, and this one stands in front.

    python -I tools/dev/story_digits.py <folder with Caudex-Regular.ttf and Caudex-Bold.ttf>
"""
import pathlib
import struct
import sys

SCALE = 0.87  # Caudex's size beside Almendra's
SPACE_K = 1.3  # Almendra's own space is narrow: at 11-13 u the words run together
ASCENT, DESCENT = 0.951, 0.345  # Almendra's own, so a line is no taller with a digit in it
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "fonts"


def tables(data):
    out = {}
    for i in range(struct.unpack(">H", data[4:6])[0]):
        tag, _sum, at, size = struct.unpack(">4sLLL", data[12 + 16 * i:28 + 16 * i])
        out[tag] = data[at:at + size]
    return out


def glyph_ids(cmap, chars):
    """The glyph of each of `chars`, from the Windows BMP subtable (format 4)."""
    for i in range(struct.unpack(">H", cmap[2:4])[0]):
        plat, enc, at = struct.unpack(">HHL", cmap[4 + 8 * i:12 + 8 * i])
        if (plat, enc) == (3, 1) and struct.unpack(">H", cmap[at:at + 2])[0] == 4:
            t = cmap[at:]
            n = struct.unpack(">H", t[6:8])[0] // 2
            col = lambda k: struct.unpack(">%dH" % n, t[k:k + 2 * n])
            end, start, delta, ro = col(14), col(16 + 2 * n), col(16 + 4 * n), col(16 + 6 * n)
            ids = []
            for c in chars:
                s = next(k for k in range(n) if end[k] >= c)
                assert start[s] <= c
                if ro[s] == 0:
                    ids.append((c + delta[s]) & 0xFFFF)
                else:
                    p = 16 + 6 * n + 2 * s + ro[s] + 2 * (c - start[s])
                    ids.append((struct.unpack(">H", t[p:p + 2])[0] + delta[s]) & 0xFFFF)
            return ids
    raise SystemExit("no Windows cmap")


def space_of(path):
    """The advance of a font's space, in ems."""
    t = tables(path.read_bytes())
    g = min(glyph_ids(t[b"cmap"], [0x20])[0], struct.unpack(">H", t[b"hhea"][34:36])[0] - 1)
    return struct.unpack(">H", t[b"hmtx"][4 * g:4 * g + 2])[0] / struct.unpack(">H", t[b"head"][18:20])[0]


def build(src, style):
    t = tables(src.read_bytes())
    head, hhea = bytearray(t[b"head"]), bytearray(t[b"hhea"])
    loca = struct.unpack(">%dL" % (len(t[b"loca"]) // 4), t[b"loca"])  # Caudex has the long format
    assert struct.unpack(">h", head[50:52])[0] == 1
    n_metrics = struct.unpack(">H", hhea[34:36])[0]
    glyphs, metrics = [b""], [(0, 0)]
    for g in glyph_ids(t[b"cmap"], range(0x30, 0x3A)):
        body = t[b"glyf"][loca[g]:loca[g + 1]]
        assert struct.unpack(">h", body[:2])[0] > 0, "composite digit"
        glyphs.append(body + b"\0" * (-len(body) % 4))
        assert g < n_metrics
        metrics.append(struct.unpack(">Hh", t[b"hmtx"][4 * g:4 * g + 4]))
    upm = round(struct.unpack(">H", head[18:20])[0] / SCALE)
    head[18:20] = struct.pack(">H", upm)
    glyphs.append(b"")  # the space: glyph 11
    metrics.append((round(space_of(OUT / ("Almendra-%s.ttf" % style)) * SPACE_K * upm), 0))
    head[8:12] = b"\0\0\0\0"
    up, down = round(ASCENT * upm), round(DESCENT * upm)
    hhea[4:10] = struct.pack(">hhh", up, -down, 0)
    hhea[34:36] = struct.pack(">H", len(glyphs))
    os2 = bytearray(t[b"OS/2"])  # its Latin range stays: Godot asks for a font of the text's script first
    os2[64:68] = struct.pack(">HH", 0x20, 0x39)
    os2[68:78] = struct.pack(">hhhHH", up, -down, 0, up, down)
    at, offs = 0, []
    for g in glyphs + [b""]:
        offs.append(at)
        at += len(g)
    maxp = bytearray(t[b"maxp"])
    maxp[4:6] = struct.pack(">H", len(glyphs))
    seg = struct.pack(">HHHHHHH", 4, 40, 0, 6, 4, 1, 2) + struct.pack(">HHH", 0x20, 0x39, 0xFFFF) + b"\0\0" \
        + struct.pack(">HHH", 0x20, 0x30, 0xFFFF) + struct.pack(">HHH", (11 - 0x20) & 0xFFFF, (1 - 0x30) & 0xFFFF, 1) + b"\0" * 6
    cmap = struct.pack(">HHHHL", 0, 1, 3, 1, 12) + seg
    fam = "KAK Digits"
    names = [(0, "Copyright (c) 2011, Hjort Nidudsson. Digits only, renamed and scaled."), (1, fam), (2, style), (3, fam + " " + style),
        (4, fam + " " + style), (5, "Version 1.0"), (6, "KAKDigits-" + style), (13, "SIL Open Font License, Version 1.1"), (14, "http://scripts.sil.org/OFL")]
    recs, text = b"", b""
    for i, s in names:
        b = s.encode("utf-16-be")
        recs += struct.pack(">HHHHHH", 3, 1, 0x409, i, len(b), len(text))
        text += b
    out = {b"OS/2": bytes(os2), b"cmap": cmap, b"glyf": b"".join(glyphs), b"head": bytes(head), b"hhea": bytes(hhea),
        b"hmtx": b"".join(struct.pack(">Hh", *m) for m in metrics), b"loca": struct.pack(">%dL" % len(offs), *offs), b"maxp": bytes(maxp),
        b"name": struct.pack(">HHH", 0, len(names), 6 + len(recs)) + recs + text,
        b"post": struct.pack(">LLhhLLLLL", 0x30000, 0, -200, 100, 0, 0, 0, 0, 0)}
    pad = lambda b: b + b"\0" * (-len(b) % 4)
    total = lambda b: sum(struct.unpack(">%dL" % (len(pad(b)) // 4), pad(b))) & 0xFFFFFFFF
    n = len(out)
    font, body, at = struct.pack(">LHHHH", 0x10000, n, 128, 3, n * 16 - 128), b"", 12 + 16 * n
    for tag in sorted(out):
        if tag == b"head":
            head_at = at + len(body)
        font += struct.pack(">4sLLL", tag, total(out[tag]), at + len(body), len(out[tag]))
        body += pad(out[tag])
    font = bytearray(font + body)
    font[head_at + 8:head_at + 12] = struct.pack(">L", (0xB1B0AFBA - total(bytes(font))) & 0xFFFFFFFF)
    path = OUT / ("KakDigits-%s.ttf" % style)
    path.write_bytes(font)
    print(path.name, len(font), "bytes, units per em", upm)


for cut in ("Regular", "Bold"):
    build(pathlib.Path(sys.argv[1]) / ("Caudex-%s.ttf" % cut), cut)
