#!/usr/bin/env python3
"""Cut the siege engines' parts from the war atlas (Crusade War 4, spec 7).

    cut_engine_parts.py --spec parts_spec.json --atlas assets/pixellab/war/atlas.png \
        --manifest assets/pixellab/war/manifest.json --out assets/pixellab/war/parts/ \
        [--check] [--holes DIR]

Per engine and facing (se, sw) it writes <out>/<engine>_<facing>.png and one <out>/parts.json:
  * row 0 of the png: the body (one cell), with the wheels and every part cleared to alpha;
  * the next rows: each wheel's frames (cut from the engine's roll row; the catapult has none, so its wheel is cut once from
    `loaded` and stepped in code, parts.json "wheel_steps"), then the other parts (log, arm, ramp), packed left to right.
parts.json gives every rect, pivot (inside the part) and attach (in the cell) and marks "filled": false on a body that has holes
for the art lane.

Painted fills (Codex): when <out>/src/<engine>_<facing>_body.png exists (a full cell, the body with the holes painted) it replaces
the cleared body and the body reads "filled": true. A later task only drops the files in and re-runs the tool.

Part overrides (CW4 C3): <out>/src/<engine>_<facing>_<part>.png replaces the pixels cut for that part (body, wheel, ramp, stone, and the arm's
variants as <part>_<variant>.png). A part with "frames" N in the spec is a strip of N frames in a row of "frame" [w, h] (else the rect's size); a wheel
with "turn" shows that share of a turn over one loop of its strip; a "loose" part (the stone) is never cut from the body and only exists as an override.
A part with more than one frame must have its override: there is nothing to cut it from.

--check writes nothing: it refuses key green (#3cff3c family, ruling CW29) in the cut or in a fill, checks that the files on disk
are what the tool cuts now, cuts twice to prove the bytes are the same, and lists the holes. Exit 1 on any failure.
--holes DIR writes engine_holes.md and the hole masks for the art lane.

The tool is deterministic: no timestamps, no randomness, sorted names, fixed png settings.
"""
import argparse
import io
import json
import os
import sys

from PIL import Image, ImageDraw

HOLE_RGB = (255, 0, 255)


def png_bytes(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=False, compress_level=9)
    return b.getvalue()


def is_key_green(px):
    r, g, b, a = px
    return a > 0 and g >= 200 and r <= 120 and b <= 120 and g - max(r, b) >= 100


def key_green_count(im):
    return sum(1 for p in zip(*[iter(im.convert("RGBA").tobytes())] * 4) if is_key_green(p))


def mask_for(rect, shape):
    x, y, w, h = rect
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    if shape == "ellipse":
        d.ellipse((0, 0, w - 1, h - 1), fill=255)
    else:
        d.rectangle((0, 0, w - 1, h - 1), fill=255)
    return m


def frame_size(p):
    f = p.get("frame") or [p["rect"][2], p["rect"][3]]
    return int(f[0]), int(f[1])


def override_for(out_dir, engine, facing, name, p):
    """The strip painted for a part in <out>/src/, or None. A part with variants is its variants side by side (<name>_<variant>.png each)."""
    fw, fh = frame_size(p)
    n = int(p.get("frames", 1))
    base = os.path.join(out_dir, "src", "%s_%s_" % (engine, facing))
    if p.get("variants"):
        paths = [base + "%s_%s.png" % (name, v) for v in p["variants"]]
        if not all(os.path.isfile(q) for q in paths):
            return None
        strip = Image.new("RGBA", (fw * len(paths), fh), (0, 0, 0, 0))
        for i, q in enumerate(paths):
            im = Image.open(q).convert("RGBA")
            if im.size != (fw, fh):
                raise SystemExit("%s: %s, the frame is %s" % (q, im.size, (fw, fh)))
            strip.paste(im, (i * fw, 0))
        return strip
    path = base + name + ".png"
    if not os.path.isfile(path):
        return None
    im = Image.open(path).convert("RGBA")
    if im.size != (fw * n, fh):
        raise SystemExit("%s: %s, %d frames of %s make %s" % (path, im.size, n, (fw, fh), (fw * n, fh)))
    return im


def cell_of(manifest, engine, cell):
    c = manifest[engine].get("cell", manifest["cell"])
    return int(c[0]), int(c[1])


def cut_frame(atlas, manifest, engine, row, facing, frame):
    man = manifest[engine]
    cw, ch = cell_of(manifest, engine, None)
    r = man["rows"][row]
    ox, oy = man["origin"]
    x = ox + frame * cw
    y = oy + r[facing] * ch
    return atlas.crop((x, y, x + cw, y + ch)).convert("RGBA")


def clear(img, rect, shape):
    """Return a copy of img with the shape inside rect cleared, and the mask of the cleared pixels that held art."""
    x, y, w, h = rect
    m = mask_for(rect, shape)
    out = img.copy()
    px = out.load()
    held = Image.new("L", img.size, 0)
    hp = held.load()
    for j in range(h):
        for i in range(w):
            if m.getpixel((i, j)) and px[x + i, y + j][3] > 0:
                hp[x + i, y + j] = 255
                px[x + i, y + j] = (0, 0, 0, 0)
    return out, held


def inside_body(body, cleared):
    """Cleared pixels that sit inside the body: opaque body pixels on both sides in their row or in their column.
    Those are the holes the art lane paints; cleared pixels out in the open stay clear."""
    w, h = body.size
    bp = body.load()
    cp = cleared.load()
    rows = []
    for j in range(h):
        xs = [i for i in range(w) if bp[i, j][3] > 0]
        rows.append((min(xs), max(xs)) if xs else None)
    cols = []
    for i in range(w):
        ys = [j for j in range(h) if bp[i, j][3] > 0]
        cols.append((min(ys), max(ys)) if ys else None)
    out = Image.new("L", (w, h), 0)
    op = out.load()
    for j in range(h):
        for i in range(w):
            if not cp[i, j]:
                continue
            r, c = rows[j], cols[i]
            if (r and r[0] < i < r[1]) or (c and c[0] < j < c[1]):
                op[i, j] = 255
    return out


def within(mask, rect):
    """The mask limited to a rect: the art lane's hole where the spec says exactly where the body must show."""
    x, y, w, h = rect
    out = Image.new("L", mask.size, 0)
    out.paste(mask.crop((x, y, x + w, y + h)), (x, y))
    return out


def union(a, b):
    out = a.copy()
    op = out.load()
    bp = b.load()
    for j in range(a.size[1]):
        for i in range(a.size[0]):
            if bp[i, j]:
                op[i, j] = 255
    return out


def cut(spec, atlas, manifest, out_dir):
    """Return ({relative filename: bytes}, parts dict, holes list)."""
    files = {}
    meta = {"version": 1, "engines": {}}
    holes = []
    for engine in sorted(spec["engines"]):
        meta["engines"][engine] = {}
        for facing in ("se", "sw"):
            s = spec["engines"][engine][facing]
            cw, ch = int(s["cell"][0]), int(s["cell"][1])
            mcw, mch = cell_of(manifest, engine, None)
            if (cw, ch) != (mcw, mch):
                raise SystemExit("%s %s: spec cell %s differs from the manifest cell %s" % (engine, facing, (cw, ch), (mcw, mch)))
            rows = manifest[engine]["rows"]
            body = cut_frame(atlas, manifest, engine, s["body_row"], facing, s["body_frame"])
            wheel_frames = rows[s["wheel_row"]]["frames"] if s["wheel_row"] == "roll" else 1
            wheel_steps = wheel_frames if s["wheel_row"] == "roll" else 8
            strips = []  # (name, frames, w, h, rect)
            part_imgs = []  # (name, image, spec)
            cleared_all = Image.new("L", (cw, ch), 0)
            for wi, wspec in enumerate(s["wheels"]):
                rect = wspec["rect"]
                frames = []
                ov = override_for(out_dir, engine, facing, "wheel", dict(wspec, frame=[rect[2], rect[3]])) if wspec.get("frames") else None
                if wspec.get("frames") and ov is None:
                    raise SystemExit("%s %s: the wheel strip (%d frames) needs src/%s_%s_wheel.png" % (engine, facing, wspec["frames"], engine, facing))
                if ov is not None:
                    frames = [ov.crop((f * rect[2], 0, (f + 1) * rect[2], rect[3])) for f in range(int(wspec["frames"]))]
                    wheel_frames = wheel_steps = len(frames)
                for f in range(wheel_frames if ov is None else 0):
                    fr = cut_frame(atlas, manifest, engine, s["wheel_row"], facing, f)
                    piece = fr.crop((rect[0], rect[1], rect[0] + rect[2], rect[1] + rect[3]))
                    m = mask_for(rect, wspec["shape"])
                    pp = piece.load()
                    for j in range(rect[3]):
                        for i in range(rect[2]):
                            if not m.getpixel((i, j)):
                                pp[i, j] = (0, 0, 0, 0)
                    frames.append(piece)
                strips.append(("wheel%d" % wi, frames, wspec))
                body, held = clear(body, rect, wspec["shape"])
            part_hole_masks = {}
            for name in sorted(s["parts"]):
                p = s["parts"][name]
                rect = p["rect"]
                ov = override_for(out_dir, engine, facing, name, p) if (p.get("frames") or p.get("loose") or p.get("variants")) else None
                if p.get("loose"):
                    if ov is None:
                        raise SystemExit("%s %s: the loose part %s needs src/%s_%s_%s.png" % (engine, facing, name, engine, facing, name))
                    part_imgs.append((name, ov, p))
                    part_hole_masks[name] = Image.new("L", (cw, ch), 0)
                    continue
                piece = body.crop((rect[0], rect[1], rect[0] + rect[2], rect[1] + rect[3]))  # the wheels (and earlier parts) are already cleared from body
                body, held = clear(body, rect, "rect")
                if int(p.get("frames", 1)) > 1 and ov is None:
                    raise SystemExit("%s %s: the part %s (%d frames) needs its strip in src/" % (engine, facing, name, p["frames"]))
                if ov is not None:
                    piece = ov
                part_imgs.append((name, piece, p))
                part_hole_masks[name] = held
            # the holes: cleared part pixels inside the (remaining) body
            hole_total = 0
            hole_info = {}
            for name in sorted(s["parts"]):
                p = s["parts"][name]
                if not p.get("hole"):
                    continue
                if p.get("hole_rect"):
                    m = within(part_hole_masks[name], p["hole_rect"])
                else:
                    m = inside_body(body, part_hole_masks[name])
                n = sum(1 for v in m.tobytes() if v)
                hole_info[name] = (m, n)
                hole_total += n
            # a painted fill replaces the cleared body
            src = os.path.join(out_dir, "src", "%s_%s_body.png" % (engine, facing))
            filled = False
            if os.path.isfile(src):
                fill = Image.open(src).convert("RGBA")
                if fill.size != (cw, ch):
                    raise SystemExit("%s: fill is %s, the cell is %s" % (src, fill.size, (cw, ch)))
                body = fill
                filled = True
            elif hole_total == 0:
                filled = True
            # pack
            wheel_h = max([f[1][0].size[1] for f in strips] or [0])
            strip_w = max([len(f[1]) * f[1][0].size[0] for f in strips] or [0])
            parts_w = sum(p[1].size[0] for p in part_imgs)
            parts_h = max([p[1].size[1] for p in part_imgs] or [0])
            wheel_rows_h = sum(f[1][0].size[1] for f in strips)
            width = max(cw, strip_w, parts_w)
            height = ch + wheel_rows_h + parts_h
            sheet = Image.new("RGBA", (width, height), (0, 0, 0, 0))
            sheet.paste(body, (0, 0))
            entry = {
                "png": "%s_%s.png" % (engine, facing),
                "size": [width, height],
                "cell": [cw, ch],
                "foot": manifest[engine]["foot"],
                "body": {"rect": [0, 0, cw, ch], "filled": filled,
                         "holes": sorted(k for k, v in hole_info.items() if v[1] > 0) if not filled else []},
                "wheel_frames": wheel_frames,
                "wheel_steps": wheel_steps,
                "wheels": [],
                "parts": {},
            }
            if s.get("crew"):
                entry["crew"] = s["crew"]  # CW4 C3: where the crews stand, in screen px from the engine's foot (see parts_spec.json)
            y = ch
            for name, frames, wspec in strips:
                fw, fh = frames[0].size
                for f, fr in enumerate(frames):
                    sheet.paste(fr, (f * fw, y))
                entry["wheels"].append({"rect": [0, y, fw, fh], "frames": len(frames), "pivot": wspec["pivot"],
                                        "attach": wspec["attach"], "radius": wspec["radius"], "turn": wspec.get("turn", 1.0)})
                y += fh
            x = 0
            for name, piece, p in part_imgs:
                sheet.paste(piece, (x, y))
                n = int(p.get("frames", 1))
                pe = {"rect": [x, y, piece.size[0] // n, piece.size[1]], "pivot": p["pivot"], "attach": p["attach"],
                      "hole": bool(p.get("hole")), "frames": n}
                if p.get("variants"):
                    pe["variants"] = p["variants"]
                if p.get("loose"):
                    pe["loose"] = True
                entry["parts"][name] = pe
                x += piece.size[0]
            files[entry["png"]] = png_bytes(sheet)
            meta["engines"][engine][facing] = entry
            if not filled:
                for name, (m, n) in sorted(hole_info.items()):
                    if n:
                        holes.append({"engine": engine, "facing": facing, "part": name, "pixels": n, "mask": m, "body": body,
                                      "what": s["parts"][name].get("what", ""), "rect": s["parts"][name]["rect"],
                                      "cell": (cw, ch)})
    files["parts.json"] = (json.dumps(meta, indent=1, sort_keys=True) + "\n").encode("utf-8")
    return files, meta, holes


def bbox_of(mask):
    b = mask.getbbox()
    return b


def write_holes(holes, hole_dir):
    os.makedirs(hole_dir, exist_ok=True)
    lines = ["# Engine body holes (Crusade War 4, C1)", "",
             "Generated by `tools/dev/cut_engine_parts.py --holes`. One entry per engine and facing: the body piece with its parts cut away "
             "has holes where a part used to hide the body. Paint the body whole behind them.", "",
             "Deliver one PNG per engine and facing, the **whole cell** (same size as the cell), the cleared body with each hole painted in "
             "the sheet's palette and outline, no key green, as `<engine>_<facing>_body.png`. Drop them into "
             "`assets/pixellab/war/parts/src/` and re-run the tool: `parts.json` then reads `\"filled\": true`.", "",
             "Files per entry: `<engine>_<facing>_body_in.png` is the input (the body at 8x is too small to prompt with: it is the cell, "
             "holes magenta `#ff00ff`); `<engine>_<facing>_<part>_hole.png` is the mask of that part's hole (white, same cell).", "",
             "Facing sw is the exact mirror of se: paint se, mirror it for sw (or paint both if the light differs).", ""]
    groups = {}
    for h in holes:
        groups.setdefault((h["engine"], h["facing"]), []).append(h)
    for (engine, facing), hs in sorted(groups.items()):
        cw, ch = hs[0]["cell"]
        comb = Image.new("L", (cw, ch), 0)
        for h in hs:
            comb = union(comb, h["mask"])
        inp = hs[0]["body"].copy()
        ip = inp.load()
        cp = comb.load()
        for j in range(ch):
            for i in range(cw):
                if cp[i, j]:
                    ip[i, j] = HOLE_RGB + (255,)
        inp.save(os.path.join(hole_dir, "%s_%s_body_in.png" % (engine, facing)))
        lines.append("## %s %s (cell %dx%d)" % (engine, facing, cw, ch))
        lines.append("")
        for h in hs:
            m = h["mask"]
            m.point(lambda v: 255 if v else 0).save(os.path.join(hole_dir, "%s_%s_%s_hole.png" % (engine, facing, h["part"])))
            bb = m.getbbox()
            lines.append("- **%s hole**: %d px, bbox x %d..%d, y %d..%d (cell px). Paint: %s" % (
                h["part"], h["pixels"], bb[0], bb[2] - 1, bb[1], bb[3] - 1, h["what"]))
        lines.append("- input: `%s_%s_body_in.png`; deliver: `%s_%s_body.png` (whole cell, transparent outside the machine)" % (
            engine, facing, engine, facing))
        lines.append("")
    with open(os.path.join(hole_dir, "engine_holes.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--spec", required=True)
    ap.add_argument("--atlas", required=True)
    ap.add_argument("--manifest", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--holes", default="")
    a = ap.parse_args()
    spec = json.load(open(a.spec, encoding="utf-8"))
    manifest = json.load(open(a.manifest, encoding="utf-8"))
    atlas = Image.open(a.atlas).convert("RGBA")
    out_dir = a.out
    files, meta, holes = cut(spec, atlas, manifest, out_dir)
    if a.holes:
        write_holes(holes, a.holes)
    if not a.check:
        os.makedirs(out_dir, exist_ok=True)
        for name, data in sorted(files.items()):
            with open(os.path.join(out_dir, name), "wb") as f:
                f.write(data)
        print("wrote %d files to %s; %d holes" % (len(files), out_dir, len(holes)))
        return 0
    bad = 0
    files2, _, _ = cut(spec, atlas, manifest, out_dir)
    if files != files2:
        print("FAIL: two cuts differ")
        bad += 1
    for name, data in sorted(files.items()):
        path = os.path.join(out_dir, name)
        if not os.path.isfile(path) or open(path, "rb").read() != data:
            print("FAIL: %s on disk is not what the tool cuts now (re-run without --check)" % name)
            bad += 1
        if name.endswith(".png"):
            n = key_green_count(Image.open(io.BytesIO(data)))
            if n:
                print("FAIL: %s has %d key-green pixels (CW29)" % (name, n))
                bad += 1
    src_dir = os.path.join(out_dir, "src")
    if os.path.isdir(src_dir):
        for name in sorted(os.listdir(src_dir)):
            if name.endswith(".png"):
                n = key_green_count(Image.open(os.path.join(src_dir, name)))
                if n:
                    print("FAIL: src/%s has %d key-green pixels (CW29)" % (name, n))
                    bad += 1
    for h in holes:
        print("hole: %s %s %s: %d px, rect %s" % (h["engine"], h["facing"], h["part"], h["pixels"], h["rect"]))
    print("check: %d failures, %d holes" % (bad, len(holes)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
