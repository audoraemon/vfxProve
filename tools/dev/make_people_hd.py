"""The sharper people (2026-12-25): PixelLab downloads -> frames -> one atlas for PeopleArt (`-- --sprites=today` goes back to the old one).

Usage (from the project root):
  python tools/dev/make_people_hd.py --import resident_a=DIR     (DIR: an unzipped PixelLab character download)
  python tools/dev/make_people_hd.py --animal hound=DIR          (the same for an animal; its sheet is packed at once, make_animal_sheet.py)
  python tools/dev/make_people_hd.py                             (pack assets/pixellab/people_hd/frames)

--import copies the clips make_people_hd.json names into assets/pixellab/people_hd/frames/<design>/<state>/<direction>_NN.png, every frame moved onto a
32 px cell so that the design's standing pose stands on FOOT; nothing is scaled. A clip's first frame is dropped when it is only that pose.
Packing writes atlas.png and manifest.json in the people atlas's layout (tools/dev/make_people_atlas.py): a block of PACKED x 4 facings by 8
frames, and its white silhouettes beside it. A direction not drawn is its partner mirrored; a state not drawn shows the design's idle (a
walk shows his run, and a run his walk) and is left out of `own`, so a person keeps the fallbacks it has today.
"""
import argparse
import colorsys
import glob
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_people_atlas import is_key  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
HD = ROOT / "assets" / "pixellab" / "people_hd"
FRAMES = HD / "frames"
ANIMAL_FRAMES = HD / "frames_animals"
CELL = 32
FOOT = (16, 29)  # where every design's feet stand in the cell
COLS = 8
# PeopleArt.ANIMS, in order.
ANIMS = ["idle", "walk", "run", "stumble", "death", "scream", "lurch", "swing", "getup", "pray", "point", "lookup", "cower", "talk", "work",
         "dig", "douse", "push", "haul", "load"]
DIRS = ["south-east", "south-west", "north-east", "north-west"]
MIRROR = {"south-east": "south-west", "south-west": "south-east", "north-east": "north-west", "north-west": "north-east"}
# Atlas rows kept: push, haul and load are never drawn here (PeopleArt takes the work row for them), and they are the last three.
PACKED = ANIMS[:17]
CREW = ANIMS[17:]  # (but a design with a siege crew's moves has their rows too: the slot under its own is kept free for them)
ACROSS = 6  # designs side by side in the atlas
LOOSE = ("douse", "dig")  # moves with drops of water or earth in the air: their loose pixels stay
# design -> state -> [(clip name in the download, frames kept)], the first one that is there. None keeps all but the reference frame.
# A third item is the frames kept of the back views, where they differ.
# A design may name a cast instead ("citizen", "spearman", "child", "dog"), and "+design" adds to or replaces its states.
CLIPS = json.loads((Path(__file__).with_suffix(".json")).read_text(encoding="utf-8"))
# The war's foot soldiers: `size` against the town's own (smaller: they stand in ranks), Halcyon's `host` in pale steel, and our `militia` with
# its sash in the key green a Crusade paints in the god's colour (make_people_atlas.py's KEY_SHADES).
WAR = CLIPS["war"]
# The war's big figures (mounted, and the Champion): cells of their own size, their own atlas (big.png), and rows only for the moves they have.
BIG = WAR["big"]
BIG_FRAMES = HD / "frames_big"


def clips_of(design):
    c = CLIPS[design]
    return dict(CLIPS["_" + c], **CLIPS.get("+" + design, {})) if isinstance(c, str) else c


def place_of(design):
    """Where a design's frames are kept, its cell, and where its feet stand in it."""
    return (BIG_FRAMES, BIG["cell"], tuple(BIG["foot"])) if design in BIG["designs"] else (FRAMES, CELL, FOOT)


def bbox(im):
    return im.getchannel("A").point(lambda a: 255 if a >= 128 else 0).getbbox()


def solid(im):
    """No half-transparent pixels: the art stays on its grid."""
    im = im.convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    return im


def off_key(im):
    """No pixel of the war's key green (WarPalette.is_key), which a Crusade paints in the god's colour: such a pixel loses a little of its saturation."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and is_key(r, g, b, a):
                low = -(-g * 32 // 100)  # (saturation 0.68: just under the key's floor)
                px[x, y] = (max(r, low), g, max(b, low), a) if g > 8 else (0, 0, 0, a)
    return im


def pale(im):
    """Steel and mail brighter and a little warm: from far off the host reads white and gold, not black."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and (s < 0.22 or (s < 0.5 and 190 <= h * 360 <= 260)) and 0.2 < v < 0.85:  # (blue-grey mail too)
                v = 0.58 + (v - 0.2) * 0.6
                px[x, y] = (int(255 * v), int(250 * v), int(238 * v), a)
    return im


def in_key(im):
    """Every green of the figure as one of the key's three shades."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and 70 <= h * 360 <= 170 and s > 0.3 and v > 0.2:
                px[x, y] = ((60, 255, 60) if v > 0.6 else (40, 200, 40) if v > 0.4 else (25, 140, 25)) + (a,)
    return im


def sashed(im):
    """A key-green band round the waist of a figure drawn without one (the spearman's back): across his tunic, on the side away from his hat, so that
    it follows him to the ground."""
    px = im.load()
    tan = set()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and 22 <= h * 360 <= 46 and s > 0.3 and v > 0.4:
                tan.add((x, y))
    parts = []
    while tan:
        todo = [tan.pop()]
        part = []
        while todo:
            cx, cy = todo.pop()
            part.append((cx, cy))
            for at in [(cx + i, cy + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
                if at in tan:
                    tan.remove(at)
                    todo.append(at)
        parts.append(part)
    parts = sorted(parts, key=len, reverse=True)[:2]  # his hat and his tunic
    if len(parts) < 2:
        return im
    mid = [(sum(x for x, _ in q) / len(q), sum(y for _, y in q) / len(q)) for q in parts]
    hat = min((0, 1), key=lambda i: mid[i][1] - 0.6 * mid[i][0])  # (he stands, or falls to the right: the hat is the higher and the further right)
    tunic = parts[1 - hat]
    dx, dy = mid[1 - hat][0] - mid[hat][0], mid[1 - hat][1] - mid[hat][1]
    n = max((dx * dx + dy * dy) ** 0.5, 0.001)
    along = sorted(((x * dx + y * dy) / n, x, y) for x, y in tunic)
    near, far = along[0][0], along[-1][0]
    for d, x, y in along:
        if 0.5 <= (d - near) / max(far - near, 0.001) <= 0.8:
            r, g, b, a = px[x, y]
            px[x, y] = ((60, 255, 60) if max(r, g, b) > 170 else (40, 200, 40)) + (a,)
    return im


def gilded(im):
    """The knight's gold brighter, and an upright gold line on white cloth two pixels wide: drawn at four fifths of its size, a thin dull cross fades from far off."""
    src, px = im.copy().load(), im.load()

    def gold(x, y):
        r, g, b, a = src[x, y] if 0 <= x < im.width and 0 <= y < im.height else (0, 0, 0, 0)
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        return a > 0 and 25 <= h * 360 <= 50 and s > 0.45 and v > 0.7

    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = src[x, y]
            upright = gold(x - 1, y) and (gold(x - 1, y - 1) or gold(x - 1, y + 1)) and not gold(x - 2, y)
            if gold(x, y) or (a and min(r, g, b) > 190 and upright):
                px[x, y] = (255, 176, 24, 255)
    return im


def dressed(design, im):
    """A frame in the colours it is packed in."""
    if design in WAR["militia"]:
        im = in_key(im.copy())
        return sashed(im) if design in WAR["sash"] and sum(is_key(*c) for c in im.get_flattened_data()) < 3 else im
    how = BIG["designs"].get(design, {}).get("paint", [])
    if "gild" in how:
        im = gilded(im.copy())
    return off_key(pale(im.copy()) if design in WAR["host"] or "pale" in how else im.copy())


def whole(im, speck=3):
    """The figure without the specks PixelLab leaves in the air: islands of up to `speck` pixels that touch nothing."""
    a = im.getchannel("A").load()
    seen, islands = set(), []
    for y in range(im.height):
        for x in range(im.width):
            if a[x, y] == 0 or (x, y) in seen:
                continue
            seen.add((x, y))
            todo, island = [(x, y)], []
            while todo:
                cx, cy = todo.pop()
                island.append((cx, cy))
                for nx in range(max(cx - 1, 0), min(cx + 2, im.width)):
                    for ny in range(max(cy - 1, 0), min(cy + 2, im.height)):
                        if a[nx, ny] and (nx, ny) not in seen:
                            seen.add((nx, ny))
                            todo.append((nx, ny))
            islands.append(island)
    out = im.copy()
    for island in islands:
        if len(island) <= speck and len(islands) > 1:
            for at in island:
                out.putpixel(at, (0, 0, 0, 0))
    return out


def foot_of(im):
    bb = bbox(im)
    return ((bb[0] + bb[2]) // 2, bb[3])


def on_cell(im, rot, label, size=CELL, foot=FOOT):
    """`im` on its cell with the design's feet on `foot`: a clip's canvas is the rotation's, grown evenly on every side."""
    fx, fy = foot_of(rot)
    fx += (im.width - rot.width) // 2
    fy += (im.height - rot.height) // 2
    cell = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    cell.paste(im, (foot[0] - fx, foot[1] - fy))
    lost = sum(im.getchannel("A").histogram()[1:]) - sum(cell.getchannel("A").histogram()[1:])
    if lost > 0:
        print("  WARNING: %s loses %d px at the cell's edge" % (label, lost))
    return cell


def is_reference(frame, rot):
    """Whether a clip's first frame is only the standing pose (v3 clips start with it, template clips do not)."""
    at = ((frame.width - rot.width) // 2, (frame.height - rot.height) // 2)
    a, b = frame.crop((at[0], at[1], at[0] + rot.width, at[1] + rot.height)).getchannel("A"), rot.getchannel("A")
    return sum(1 for x, y in zip(a.tobytes(), b.tobytes()) if x != y) <= 6


def import_design(design, src, root=None):
    home, size, foot = place_of(design)
    root = root or home
    state_dir = next(iter(glob.glob(os.path.join(src, "*", "rotations"))), None)
    if state_dir is None:
        sys.exit("no rotations under " + src)
    base = Path(state_dir).parent
    out = root / design
    if out.exists():
        shutil.rmtree(out)  # (this tool's own output)
    out.mkdir(parents=True)
    rots = {d: solid(Image.open(base / "rotations" / (d + ".png"))) for d in DIRS}
    for d in ("south-west", "north-west") if BIG["designs"].get(design, {}).get("west") else ("south-east", "north-east"):  # (the side his weapon shows on)
        on_cell(rots[d], rots[d], design + " rotation", size, foot).save(out / ("rot_%s.png" % d))
    clips = clips_of(design)
    for state, choices in clips.items():
        for d in DIRS:
            # A back view drawn again by itself is called <clip>_ne: it goes before the clip's own back view.
            named = [(c + e, keeps[-1] if d.startswith("north") else keeps[0]) for c, *keeps in choices for e in (["_ne", ""] if d.startswith("north") else [""])]
            for clip, keep in named:
                files = sorted(glob.glob(str(base / "animations" / clip / d / "frame_*.png")))
                if not files:
                    continue
                frames = [solid(Image.open(f)) for f in files]
                # A frame may be another clip's: "push:3" is the push's frame 3 (the loader's empty arms, once the stone has left them).
                for n, i in enumerate(keep or []):
                    if isinstance(i, str):
                        other, at = i.split(":")
                        from_ = [str(base / "animations" / (other + e) / d / ("frame_%03d.png" % int(at))) for e in ("_ne", "")]
                        frames.append(solid(Image.open(next(f for f in from_ if os.path.exists(f)))))
                        keep = keep[:n] + [len(frames) - 1] + keep[n + 1:]
                if state not in LOOSE:
                    frames = [whole(f, 8 if design in BIG["designs"] else 3) for f in frames]
                first = 1 if is_reference(frames[0], rots[d]) else 0
                picked = [i for i in (keep if keep is not None else range(first, len(frames))) if i < len(frames)]
                (out / state).mkdir(exist_ok=True)
                for n, i in enumerate(picked[:COLS]):
                    on_cell(frames[i], rots[d], "%s/%s/%s_%d" % (design, state, d, i), size, foot).save(out / state / ("%s_%02d.png" % (d, n)))
                break
    got = {s: sorted({p.name[:-7] for p in (out / s).glob("*.png")}) for s in clips if (out / s).is_dir()}
    print("imported", design, {s: len(v) for s, v in got.items()}, "missing:", [s for s in clips if s not in got])


def import_animal(breed, src):
    """A breed's clips, then its sheet: a move it has no clip for borrows the nearest one."""
    import_design(breed, src, ANIMAL_FRAMES)
    borrowed = [("bite", "bark"), ("bark", "bite"), ("scratch", "sit"), ("sniff", "idle")]
    args = [sys.executable, "-I", str(ROOT / "tools/dev/make_animal_sheet.py"), "--src", str(ANIMAL_FRAMES / breed), "--out", str(HD / (breed + ".png"))]
    for row, other in borrowed:
        if not (ANIMAL_FRAMES / breed / row).is_dir():
            args += ["--alias", "%s=%s" % (row, other)]
    subprocess.run(args, check=True)


def breathing(rot):
    """The idle, from the standing pose itself so that it matches the drawn clips: what is above the belt sinks one pixel and rises again."""
    belt = bbox(rot)[3] - 9
    down = rot.copy()
    down.paste((0, 0, 0, 0), (0, 0, rot.width, belt + 1))
    down.paste(rot.crop((0, 0, rot.width, belt)), (0, 1))
    return [rot, rot, down, down]


def own_frames(design, state, d):
    root = place_of(design)[0]
    if state == "idle" and not (root / design / "idle").is_dir():
        return breathing(rotation(design, d))
    if state == "getup":
        return list(reversed(own_frames(design, "death", d)))
    got = [Image.open(p).convert("RGBA") for p in sorted((root / design / state).glob(d + "_*.png"))]
    if not got:
        got = [flip(Image.open(p).convert("RGBA"), design) for p in sorted((root / design / state).glob(MIRROR[d] + "_*.png"))]
    return got


def stand_in(design, state, d):
    """What a move that is not drawn shows: a walk the design's run and a run his walk, so that nobody glides on his standing pose; any other move the idle."""
    other = {"walk": "run", "run": "walk"}.get(state)
    return (own_frames(design, other, d) if other else []) or own_frames(design, "idle", d) or [rotation(design, d)]


def flip(im, design):
    """Mirrored about the foot, so both sides stand on the same point."""
    _, size, foot = place_of(design)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    m = im.transpose(Image.FLIP_LEFT_RIGHT)
    out.paste(m, (2 * foot[0] - size, 0))
    return out


def rotation(design, d):
    home = place_of(design)[0] / design
    p = home / ("rot_%s.png" % d)
    return Image.open(p).convert("RGBA") if p.exists() else flip(Image.open(home / ("rot_%s.png" % MIRROR[d])).convert("RGBA"), design)


def pack():
    designs = sorted(p.name for p in FRAMES.iterdir() if p.is_dir())
    block_w, block_h = COLS * CELL, len(PACKED) * 4 * CELL
    slots, taken, k = {}, set(), 0
    for design in sorted(designs, key=lambda d: not (FRAMES / d / "push").is_dir()) + ["white"]:  # (the white square: shadows are painted from the atlas
        while k in taken:                                                                        # itself, so a crowd stays one draw batch)
            k += 1
        slots[design] = k
        taken |= {k, k + ACROSS} if design != "white" and (FRAMES / design / "push").is_dir() else {k}
    down = -(-(max(taken) + 1) // ACROSS)
    atlas = Image.new("RGBA", (min(len(designs), ACROSS) * 2 * block_w, down * block_h), (0, 0, 0, 0))
    today = json.loads((ROOT / "assets/pixellab/people/manifest.json").read_text(encoding="utf-8"))["designs"]
    manifest = {"cell": [CELL, CELL], "designs": {}}
    for design in designs:
        k = slots[design]
        x, y = (k % ACROSS) * 2 * block_w, (k // ACROSS) * block_h
        block, sil = (x, y), (x + block_w, y)
        counts, own = {}, 0
        for si, state in enumerate(ANIMS if (FRAMES / design / "push").is_dir() else PACKED):
            drawn = [own_frames(design, state, d) for d in DIRS]
            if all(drawn):
                own |= 1 << si
            counts[state] = {}
            for dj, d in enumerate(DIRS):
                frames = (drawn[dj] if all(drawn) else stand_in(design, state, d))[:COLS]
                for fi, f in enumerate(frames):
                    f = dressed(design, f)
                    at = (fi * CELL, (si * 4 + dj) * CELL)
                    atlas.paste(f, (block[0] + at[0], block[1] + at[1]))
                    white = Image.new("RGBA", f.size, (255, 255, 255, 255))
                    white.putalpha(f.getchannel("A"))
                    atlas.paste(white, (sil[0] + at[0], sil[1] + at[1]))
                counts[state][d] = len(frames)
        bb = bbox(rotation(design, "south-east"))
        old = today.get(design)
        manifest["designs"][design] = {"block": list(block), "sil": list(sil), "foot": list(FOOT), "frames": counts, "own": own,
                                       "taller": max(0, (bb[3] - bb[1]) - 17) if old else 0}
        if design in WAR["host"] + WAR["militia"]:
            manifest["designs"][design]["size"] = WAR["size"]
        print("packed", design, "own", [a for i, a in enumerate(ANIMS) if own >> i & 1], "taller", manifest["designs"][design]["taller"])
    k = slots["white"]
    white = ((k % ACROSS) * 2 * block_w, (k // ACROSS) * block_h)
    atlas.paste(Image.new("RGBA", (8, 8), (255, 255, 255, 255)), white)
    manifest["white"] = list(white)
    atlas.save(HD / "atlas.png")
    manifest["big"] = pack_big()
    (HD / "manifest.json").write_bytes(json.dumps(manifest, indent=1).encode("utf-8"))
    print("atlas", atlas.size)


def pack_big():
    """The big figures' atlas: a design's block holds the rows of BIG["rows"] only (a move that is not there shows the idle), its silhouettes beside it."""
    size, foot, rows = BIG["cell"], tuple(BIG["foot"]), BIG["rows"]
    designs = [d for d in BIG["designs"] if (BIG_FRAMES / d).is_dir()]
    block_w, block_h = COLS * size, len(rows) * 4 * size
    atlas = Image.new("RGBA", (len(designs) * 2 * block_w, block_h + 8), (0, 0, 0, 0))
    out = {"cell": [size, size], "designs": {}, "white": [0, block_h]}
    for k, design in enumerate(designs):
        block, sil = (k * 2 * block_w, 0), ((k * 2 + 1) * block_w, 0)
        counts, own = {}, 0
        for si, state in enumerate(rows):
            drawn = [own_frames(design, state, d) for d in DIRS]
            if all(drawn):
                own |= 1 << ANIMS.index(state)
            counts[state] = {}
            for dj, d in enumerate(DIRS):
                frames = (drawn[dj] if all(drawn) else stand_in(design, state, d))[:COLS]
                for fi, f in enumerate(frames):
                    f = dressed(design, f)
                    at = (fi * size, (si * 4 + dj) * size)
                    atlas.paste(f, (block[0] + at[0], block[1] + at[1]))
                    white = Image.new("RGBA", f.size, (255, 255, 255, 255))
                    white.putalpha(f.getchannel("A"))
                    atlas.paste(white, (sil[0] + at[0], sil[1] + at[1]))
                counts[state][d] = len(frames)
        for state in ANIMS:
            counts.setdefault(state, counts["idle"])
        about = BIG["designs"][design]
        out["designs"][design] = {"block": list(block), "sil": list(sil), "foot": list(foot), "frames": counts, "own": own, "rows": rows,
                                  "taller": about["tall"] - 17, "size": about["size"]}
        print("packed", design, "own", [a for i, a in enumerate(ANIMS) if own >> i & 1])
    atlas.paste(Image.new("RGBA", (8, 8), (255, 255, 255, 255)), (0, block_h))
    atlas.save(HD / "big.png")
    print("big atlas", atlas.size)
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--import", dest="imports", action="append", default=[], metavar="DESIGN=DIR")
    ap.add_argument("--animal", dest="animals", action="append", default=[], metavar="BREED=DIR")
    args = ap.parse_args()
    for one in args.imports:
        name, folder = one.split("=", 1)
        import_design(name, folder)
    for one in args.animals:
        name, folder = one.split("=", 1)
        import_animal(name, folder)
    if not args.imports and not args.animals:
        pack()
