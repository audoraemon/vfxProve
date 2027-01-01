"""The sharper people (2026-12-25): PixelLab downloads -> frames -> one atlas for PeopleArt (`-- --sprites=today` goes back to the old one).

Usage (from the project root):
  python tools/dev/make_people_hd.py --import resident_a=DIR     (DIR: an unzipped PixelLab character download)
  python tools/dev/make_people_hd.py --import farmer=DIR --states work,trade     (only these moves, and of them only the views DIR holds)
  python tools/dev/make_people_hd.py --animal hound=DIR          (the same for an animal; its sheet is packed at once, make_animal_sheet.py)
  python tools/dev/make_people_hd.py                             (pack assets/pixellab/people_hd/frames)

--import copies the clips make_people_hd.json names into assets/pixellab/people_hd/frames/<design>/<state>/<direction>_NN.png, every frame moved onto a
32 px cell so that the design's standing pose stands on FOOT; nothing is scaled. A clip's first frame is dropped when it is only that pose.
Packing writes atlas.png and manifest.json in the people atlas's layout (tools/dev/make_people_atlas.py): a block of PACKED x 4 facings by 8
frames, and its white silhouettes beside it. A direction not drawn is its partner mirrored; a state not drawn shows the design's idle (a
walk shows his run, and a run his walk) and is left out of `own`, so a person keeps the fallbacks it has today.
The townspeople's clothes are packed once more by themselves, in greys, for PeopleArt's dyes (make_people_hd.json's "cloth": which colours they are).
"""
import argparse
import collections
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
         "dig", "douse", "push", "haul", "load", "trade", "chop", "sweep", "crook", "lean", "sit", "cart"]
DIRS = ["south-east", "south-west", "north-east", "north-west"]
MIRROR = {"south-east": "south-west", "south-west": "south-east", "north-east": "north-west", "north-west": "north-east"}
# Atlas rows kept: push, haul and load are never drawn here (PeopleArt takes the work row for them), and they are the last three.
PACKED = ANIMS[:17]
CREW = ANIMS[17:20]  # (but a design with a siege crew's moves has their rows too: the slot under its own is kept free for them)
# A townsman's own trade (the farmer's hoe, the smith's hammer ...). It is packed in the row of a move that only soldiers have, so the atlas stays as it
# is: the manifest's "moved" says so (PeopleArt.rows_of), and that move shows his idle.
TRADE, TRADE_ROW = "trade", "dig"
# Moves of a few designs, packed under the atlas in the design's own columns (pack_annex()): splitting wood and sweeping, which are drawn from the front only
# (whoever works at home faces us: HouseChores), a shepherd walking with his crook and standing with it, sitting down to rest and to eat (HouseChores), and
# walking behind a hand cart (CartTraffic).
ANNEX = ["chop", "sweep", "crook", "lean", "sit", "cart"]
# A reaper with his scythe: moves on cells of their own, as the scythe reaches further than a cell (pack_reap()).
REAP = {"cell": 48, "foot": (24, 37), "moves": [["reap", "south-east"], ["carry", "south-east"], ["carry", "north-east"]]}
LOAD = 16
ACROSS = 8  # designs side by side in the atlas (its height is near the 16384 pixels a texture may have)
SEATED = ("look", "scratch", "wash", "sleep")  # an animal's clips that were begun from the last frame of its `sit`: laid exactly over it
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
    all_of = sum(im.getchannel("A").histogram()[1:])
    tries = []
    for aside in (0, -1, 1, -2, 2):  # (a hand that would be cut off at the edge: he leans a pixel or two the other way)
        cell = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        cell.paste(im, (foot[0] - fx + aside, foot[1] - fy))
        tries.append((all_of - sum(cell.getchannel("A").histogram()[1:]), len(tries), cell))
        if tries[-1][0] == 0:
            break
    lost, _, cell = min(tries, key=lambda t: t[:2])
    if lost > 0:
        print("  WARNING: %s loses %d px at the cell's edge" % (label, lost))
    return cell


def over(im, first, seated, label):
    """`im` on a cell where `first`, its clip's first frame, lies exactly over `seated`."""
    a, b = bbox(first), bbox(seated)
    cell = Image.new("RGBA", seated.size, (0, 0, 0, 0))
    cell.paste(im, (b[0] - a[0], b[3] - a[3]))
    lost = sum(im.getchannel("A").histogram()[1:]) - sum(cell.getchannel("A").histogram()[1:])
    if lost > 0:
        print("  WARNING: %s loses %d px at the cell's edge" % (label, lost))
    return cell


def is_reference(frame, rot):
    """Whether a clip's first frame is only the standing pose (v3 clips start with it, template clips do not)."""
    at = ((frame.width - rot.width) // 2, (frame.height - rot.height) // 2)
    a, b = frame.crop((at[0], at[1], at[0] + rot.width, at[1] + rot.height)).getchannel("A"), rot.getchannel("A")
    return sum(1 for x, y in zip(a.tobytes(), b.tobytes()) if x != y) <= 6


def import_design(design, src, root=None, only=None):
    """`only`: just these moves are read, and what `src` does not hold of them stays as it is."""
    home, size, foot = place_of(design)
    root = root or home
    state_dir = next(iter(glob.glob(os.path.join(src, "*", "rotations"))), None)
    if state_dir is None:
        sys.exit("no rotations under " + src)
    base = Path(state_dir).parent
    out = root / design
    if out.exists() and not only:
        shutil.rmtree(out)  # (this tool's own output)
    out.mkdir(parents=True, exist_ok=True)
    dirs = [d for d in DIRS if not only or (base / "rotations" / (d + ".png")).exists()]
    rots = {d: solid(Image.open(base / "rotations" / (d + ".png"))) for d in dirs}
    for d in () if only else ("south-west", "north-west") if BIG["designs"].get(design, {}).get("west") else ("south-east", "north-east"):  # (the side his weapon shows on)
        on_cell(rots[d], rots[d], design + " rotation", size, foot).save(out / ("rot_%s.png" % d))
    clips = {s: c for s, c in clips_of(design).items() if not only or s in only}
    for state, choices in clips.items():
        for d in dirs:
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
                for old in (out / state).glob(d + "_*.png"):
                    old.unlink()
                sat = sorted((out / "sit").glob(d + "_*.png")) if root == ANIMAL_FRAMES and state in SEATED else []
                for n, i in enumerate(picked[:COLS]):
                    label = "%s/%s/%s_%d" % (design, state, d, i)
                    cell = over(frames[i], frames[0], Image.open(sat[-1]), label) if sat else on_cell(frames[i], rots[d], label, size, foot)
                    cell.save(out / state / ("%s_%02d.png" % (d, n)))
                break
    got = {s: sorted({p.name[:-7] for p in (out / s).glob("*.png")}) for s in clips if (out / s).is_dir()}
    print("imported", design, {s: len(v) for s, v in got.items()}, "missing:", [s for s in clips if s not in got])


def import_animal(breed, src):
    """A breed's clips, then its sheet: a move it has no clip for borrows the nearest one."""
    import_design(breed, src, ANIMAL_FRAMES)
    curled = sorted((ANIMAL_FRAMES / breed / "sleep").glob("south-east_*.png"))
    if curled:
        (ANIMAL_FRAMES / breed / "breath").mkdir(exist_ok=True)
        for n, im in enumerate(asleep(Image.open(curled[-1]).convert("RGBA"))):
            im.save(ANIMAL_FRAMES / breed / "breath" / ("south-east_%02d.png" % n))
    borrowed = [("bite", "bark"), ("bark", "bite"), ("scratch", "look"), ("sniff", "idle")]
    args = [sys.executable, "-I", str(ROOT / "tools/dev/make_animal_sheet.py"), "--src", str(ANIMAL_FRAMES / breed), "--out", str(HD / (breed + ".png"))]
    for row, other in borrowed:
        if not (ANIMAL_FRAMES / breed / row).is_dir():
            args += ["--alias", "%s=%s" % (row, other)]
    subprocess.run(args, check=True)


def asleep(curled):
    """The breath of a sleeper, from its curled-up frame: its back (left of the head, which lies on the paws) rises one pixel and sinks again."""
    x0, y0, x1, _ = bbox(curled)
    px = curled.load()
    top = {x: next(y for y in range(curled.height) if px[x, y][3]) for x in range(x0, x1)}
    high = [x for x in top if top[x] == y0]
    risen = curled.copy()
    out = risen.load()
    for x in range(max(x0 + 2, high[0] - 2), high[-1] + 1):
        for y in range(top[x] - 1, top[x] + 3):  # (the outline and the coat under it go up; the row below them is drawn twice)
            out[x, y] = px[x, y + 1]
    return [curled, risen]


def breathing(rot):
    """The idle, from the standing pose itself so that it matches the drawn clips: what is above the belt sinks one pixel and rises again."""
    belt = bbox(rot)[3] - 9
    down = rot.copy()
    down.paste((0, 0, 0, 0), (0, 0, rot.width, belt + 1))
    down.paste(rot.crop((0, 0, rot.width, belt)), (0, 1))
    return [rot, rot, down, down]


# The moves in which a foot is always on the ground: each picture stands on it. The others may leave it for a moment (a run, a jump of fright), but
# not from their first picture to their last.
GROUNDED = {"walk", "lurch", "talk", "work", "trade", "chop", "sweep", "crook", "lean", "pray", "point", "lookup", "cower", "stumble"}


def grounded(design, state, frames):
    """The frames with the feet on the ground: the clips are drawn on canvases of their own, and some came out a pixel or two high, so that the figure
    floated over its shadow (child_a's whole walk: the user saw it, 2026-12-26). A big figure's clip is left as it is: a horse leaves the ground."""
    if design in BIG["designs"] or not frames:
        return frames
    gaps = [max(FOOT[1] - bbox(f)[3], 0) if bbox(f) else 0 for f in frames]
    if max(gaps) > 3 or state in ("death", "getup"):
        return frames
    out = []
    for f, gap in zip(frames, gaps):
        down = gap if state in GROUNDED else min(gaps)
        moved = Image.new("RGBA", f.size, (0, 0, 0, 0))
        moved.paste(f, (0, down))
        out.append(moved if down else f)
    return out


def feet_of(frame, foot):
    """The middle of the feet (what is drawn of the lowest four rows, or ten of a horse) against the foot point, in pixels to the right of it."""
    box = bbox(frame)
    low = bbox(frame.crop((0, box[3] - (4 if frame.width == CELL else 10), frame.width, box[3])))
    return (low[0] + low[2]) / 2 - foot[0]


def stands(design, frames, foot):
    """What a design's shadow is laid by (PeopleArt.under): where the feet are in each move and facing (ANIMS index * 4 + facing), and how wide the
    shadow is. A figure lying down, and a move it has not, take its idle's."""
    feet = []
    for state in ANIMS:
        for d in DIRS:
            of = frames.get((state, d)) if state not in ("death", "getup") else None
            each = sorted(feet_of(f, foot) for f in of or frames[("idle", d)])
            middle = (each[len(each) // 2] + each[(len(each) - 1) // 2]) / 2
            feet.append(round(max(-4.0, min(4.0, middle)), 2))
    return {"feet": feet, "under": 22 if design in BIG["designs"] else 9 if design.startswith("child") else 12}


def own_frames(design, state, d):
    return grounded(design, state, drawn_frames(design, state, d))


def drawn_frames(design, state, d):
    root = place_of(design)[0]
    if state == "idle" and not (root / design / "idle").is_dir():
        return breathing(rotation(design, d))
    if state == "getup":
        return list(reversed(own_frames(design, "death", d)))
    got = [Image.open(p).convert("RGBA") for p in sorted((root / design / state).glob(d + "_*.png"))]
    if not got:
        got = [flip(Image.open(p).convert("RGBA"), design) for p in sorted((root / design / state).glob(MIRROR[d] + "_*.png"))]
    return breathing(got[0]) if state == "lean" and got else got  # (standing with the crook is one picture)


def stand_in(design, state, d):
    """What a move that is not drawn shows: a walk the design's run and a run his walk, so that nobody glides on his standing pose; any other move the idle."""
    other = {"walk": "run", "run": "walk"}.get(state)
    return (own_frames(design, other, d) if other else []) or own_frames(design, "idle", d) or [rotation(design, d)]


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def light(c):
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


# How unlike every colour of the standing poses a pixel may be and still be sorted, and a patch of how many pixels at most is hair or skin when how much of
# its ring is.
FAR_COLOUR, NEAR_COLOUR, HAIR_PATCH, HAIR_RING = 60, 12, 9, 0.5


def clothes_of(design):
    """What clothes() needs of a design: every colour of its standing poses, its clothes' own colours, those they may share with hair or skin, and the
    light of the brightest cloth."""
    about = CLIPS["cloth"][design]
    sure, shade = {rgb(c) for c in about["sure"].split()}, {rgb(c) for c in about["shade"].split()}
    known = set(sure | shade)
    high, all_of = collections.Counter(), collections.Counter()
    for d in ("south-east", "north-east"):
        im = rotation(design, d)
        top = im.getbbox()[1]
        all_of.update(q[:3] for q in im.get_flattened_data() if q[3])
        high.update(q[:3] for q in im.crop((0, top, im.width, top + 11)).get_flattened_data() if q[3])
    known |= set(all_of)
    # Hair, skin and a hood: what is mostly up at the head, but for the outline.
    head = {c for c, n in high.items() if n >= all_of[c] * 0.6 and light(c) > 30} - sure - shade
    return {"known": sorted(known), "sure": sure, "shade": shade, "head": head, "top": light(rgb(about["bright"])), "warm": about.get("warm", False),
            "tool": {rgb(c) for c in about.get("tool", "").split()}, "seen": {}}


def clothes(im, about, strict=False):
    """The clothes of a frame alone, in greys that a dye is laid over: the pixels nearest to one of the clothes' colours. A patch without a colour that
    is the clothes' alone, or a small one with mostly hair and skin round it, is hair or skin in the same brown, and is left out; so is what is like no
    colour of the standing poses (tears, sweat, sparks). `strict`: the colours shared with hair must match (a wooden bucket is close to them)."""
    px, part, near_to = im.load(), {}, {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                c = (r, g, b)
                # What he holds is not dyed: a tool's own colours, and by a shirt of undyed linen whatever is as grey as steel.
                if c in about["tool"] or (about["warm"] and b > r - 14):
                    continue
                if c not in about["seen"]:
                    about["seen"][c] = min(about["known"], key=lambda k: sum((i - j) ** 2 for i, j in zip(k, c)))
                near = about["seen"][c]
                if sum((i - j) ** 2 for i, j in zip(near, c)) > (NEAR_COLOUR if strict and near in about["shade"] else FAR_COLOUR) ** 2:
                    continue
                near_to[(x, y)] = near
                if near in about["sure"] or near in about["shade"]:
                    part[(x, y)] = near in about["sure"]
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    patches = []
    while part:
        at, sure = part.popitem()
        todo, patch, own = [at], [], sure
        while todo:
            cx, cy = todo.pop()
            patch.append((cx, cy))
            for to in [(cx + i, cy + j) for i in (-1, 0, 1) for j in (-1, 0, 1)]:
                if to in part:
                    own = part.pop(to) or own
                    todo.append(to)
        if own:
            patches.append(patch)
    patches.sort(key=len, reverse=True)
    for i, patch in enumerate(patches):
        inside = set(patch)
        ring = {(cx + i, cy + j) for cx, cy in patch for i in (-1, 0, 1) for j in (-1, 0, 1)} - inside
        # (the largest is always clothes, or a fall would lose its colour for a frame)
        if i > 0 and len(patch) <= HAIR_PATCH and sum(near_to.get(p) in about["head"] for p in ring) >= HAIR_RING * len(ring):
            continue
        for at in patch:
            v = min(255, round(255 * (light(px[at][:3]) / about["top"]) ** 0.85))
            out.putpixel(at, (v, v, v, 255))
    return out


def pack_clothes(atlas, manifest, room):
    """The clothes of the townspeople, for PeopleArt's dyes: the moves a design has, front and back view (the other two are their mirror image), put in
    the columns the atlas has left (`room`: [x, y, height], a block wide), so that they cost no memory."""
    moves = PACKED + [TRADE]
    for design in sorted(CLIPS["cloth"], key=lambda d: -sum(bool(own_frames(d, s, "south-east")) for s in moves)):
        about = clothes_of(design)
        held = [s for s in moves if all(own_frames(design, s, d) for d in DIRS)]
        if "idle" not in held:
            held.insert(0, "idle")
        high = len(held) * 2 * CELL
        column = next((c for c in room if c[2] >= high), None)
        if column is None:
            sys.exit("no room for the clothes of " + design)
        x, y = column[0], column[1]
        column[1] += high
        column[2] -= high
        for si, state in enumerate(held):
            for dj, d in enumerate(("south-east", "north-east")):
                for fi, f in enumerate(own_frames(design, state, d)[:COLS]):
                    atlas.paste(clothes(f, about, state == PACKED[-1]), (x + fi * CELL, y + (si * 2 + dj) * CELL))
        # The row of each move: one it has not shows what its body shows (stand_in()).
        other = {"walk": "run", "run": "walk"}
        rows = [held.index(s if s in held else other[s] if other.get(s) in held else "idle") for s in PACKED]
        work = rows[PACKED.index("work")]
        manifest["designs"][design]["cloth"] = {"at": [x, y], "rows": rows + [work] * len(CREW) + [held.index(TRADE) if TRADE in held else work] + [work] * len(ANNEX)}
        print("clothes", design, [x, y], len(held), "moves")


def pack_cheer(atlas, manifest):
    """The cheer clips (war_cheer_art.py: frames/<design>/cheer/, taller than a cell and made from the dressed standing pose, so not dressed again), in a
    strip under the atlas: a design's rows are the four facings, its columns the frames. The two facings not drawn are mirrored about the foot."""
    designs = [d for d in sorted(manifest["designs"]) if (FRAMES / d / "cheer").is_dir()]
    if not designs:
        return atlas
    got = {(d, f): [Image.open(p).convert("RGBA") for p in sorted((FRAMES / d / "cheer").glob(f + "_*.png"))]
           for d in designs for f in ("south-east", "north-east")}
    wide, high = got[(designs[0], "south-east")][0].size
    out = Image.new("RGBA", (atlas.width, atlas.height + high * 4), (0, 0, 0, 0))
    out.paste(atlas, (0, 0))
    for k, design in enumerate(designs):
        count = len(got[(design, "south-east")])
        x = k * count * wide
        for j, d in enumerate(DIRS):
            for i, f in enumerate(got[(design, d.replace("west", "east"))]):
                out.paste(f.transpose(Image.FLIP_LEFT_RIGHT) if d.endswith("west") else f, (x + i * wide, atlas.height + j * high))
        manifest["designs"][design]["cheer"] = {"at": [x, atlas.height], "cell": [wide, high], "foot": [FOOT[0], FOOT[1] + high - CELL], "frames": count}
        print("cheer", design, [x, atlas.height])
    return out


def pack_annex(atlas, manifest, free):
    """The moves of ANNEX, under the atlas: each in the columns of its design's own block and silhouettes, and its clothes in the columns of its other
    clothes, so that a row number is all a figure needs to find it ("annex": the move's first row, counted from the block's; two rows if it is drawn
    from the front only, else four). The clothes' rows go by twos, as theirs do. Right of `free` the strip under the atlas is still empty."""
    high, taken, parts = 2 * CELL, {x: free[1] if x >= free[0] else atlas.height for x in range(0, atlas.width, COLS * CELL)}, []
    for design, about in sorted(manifest["designs"].items()):
        for state in ANNEX:
            got = [own_frames(design, state, d) for d in DIRS]
            if not got[0]:
                continue
            seen = 4 if got[2] else 2
            y = max(taken[x] for x in (about["block"][0], about["sil"][0]))  # (both on the same rows)
            for x in (about["block"][0], about["sil"][0]):
                taken[x] = y + seen * CELL
            about.setdefault("annex", {})[state] = [(y - about["block"][1]) // CELL, seen]
            about["own"] |= 1 << ANIMS.index(state)
            about["frames"][state] = {d: len(got[j % seen]) for j, d in enumerate(DIRS)}
            for j in range(seen):
                parts += [(f, about["block"][0] + i * CELL, y + j * CELL, None) for i, f in enumerate(got[j])]
                parts += [(f, about["sil"][0] + i * CELL, y + j * CELL, "white") for i, f in enumerate(got[j])]
            if "cloth" in about:
                x, y0 = about["cloth"]["at"]
                y = taken[x]
                y += (y0 - y) % high
                taken[x] = y + high
                about["cloth"]["rows"][ANIMS.index(state)] = (y - y0) // high
                of = clothes_of(design)
                parts += [(clothes(f, of), x + i * CELL, y + j * CELL, None) for j in range(seen // 2) for i, f in enumerate(got[j * 2])]
    if not parts:
        return atlas
    out = Image.new("RGBA", (atlas.width, max(atlas.height, *taken.values())), (0, 0, 0, 0))
    out.paste(atlas, (0, 0))
    for f, x, y, how in parts:
        if how:
            white = Image.new("RGBA", f.size, (255, 255, 255, 255))
            white.putalpha(f.getchannel("A"))
            f = white
        out.paste(f, (x, y))
    print("annex", {d: a["annex"] for d, a in manifest["designs"].items() if "annex" in a}, out.size)
    return out


def pack_reap(atlas, manifest):
    """The reapers' own moves (REAP: mowing, and walking with the scythe on the shoulder), beside the cheers under the atlas: a row a move, the frames in its
    columns, and the clothes in greys for the dyes in as many columns more."""
    size = REAP["cell"]
    x = max([d["cheer"]["at"][0] + d["cheer"]["cell"][0] * d["cheer"]["frames"] for d in manifest["designs"].values() if "cheer" in d], default=0)
    y = max([d["cheer"]["at"][1] for d in manifest["designs"].values() if "cheer" in d], default=atlas.height)
    for design in sorted(manifest["designs"]):
        if not (FRAMES / design / "reap").is_dir():
            continue
        got = [[Image.open(p).convert("RGBA") for p in sorted((FRAMES / design / s).glob(d + "_*.png"))] for s, d in REAP["moves"]]
        wide = max(map(len, got)) * size
        if x + wide * 2 > atlas.width or y + size * len(got) > atlas.height:
            sys.exit("no room for the reaping of " + design)
        about = clothes_of(design)
        for j, frames in enumerate(got):
            for i, f in enumerate(frames):
                atlas.paste(f, (x + i * size, y + j * size))
                atlas.paste(clothes(f, about), (x + wide + i * size, y + j * size))
        manifest["designs"][design]["reap"] = {"at": [x, y], "cloth": [x + wide, y], "cell": [size, size], "foot": list(REAP["foot"]), "frames": [len(f) for f in got]}
        print("reap", design, [x, y])
        x += wide * 2
    return x, y


def flip(im, design):
    """Mirrored about the foot, so both sides stand on the same point."""
    _, size, foot = place_of(design)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    m = im.transpose(Image.FLIP_LEFT_RIGHT)
    out.paste(m, (2 * foot[0] - size, 0))
    return out


def bob(frames):
    """How far his head is under its highest place in each frame of a walk: what he carries rises and falls with it."""
    tops = [bbox(f)[1] for f in frames]
    return [y - min(tops) for y in tops]


def rotation(design, d):
    home = place_of(design)[0] / design
    p = home / ("rot_%s.png" % d)
    return Image.open(p).convert("RGBA") if p.exists() else flip(Image.open(home / ("rot_%s.png" % MIRROR[d])).convert("RGBA"), design)


def pack():
    designs = sorted(p.name for p in FRAMES.iterdir() if p.is_dir())
    block_w, block_h = COLS * CELL, len(PACKED) * 4 * CELL
    slots, taken, k = {}, set(), 0
    under = {d: sum(4 if own_frames(d, s, "north-east") else 2 for s in ANNEX if own_frames(d, s, "south-east")) for d in designs}  # (pack_annex()'s: spread evenly)
    for design in sorted(designs, key=lambda d: (not (FRAMES / d / "push").is_dir(), -under[d])) + ["white"]:  # (the white square: shadows are painted from the atlas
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
        counts, own, all_frames = {}, 0, {}
        crew, trade = (FRAMES / design / "push").is_dir(), (FRAMES / design / TRADE).is_dir()
        for si, state in enumerate(PACKED + CREW if crew else PACKED):
            if trade and state == TRADE_ROW:
                state = TRADE
            drawn = [own_frames(design, state, d) for d in DIRS]
            if all(drawn):
                own |= 1 << ANIMS.index(state)
            counts[state] = {}
            for dj, d in enumerate(DIRS):
                frames = (drawn[dj] if all(drawn) else stand_in(design, state, d))[:COLS]
                all_frames[(state, d)] = frames
                for fi, f in enumerate(frames):
                    f = dressed(design, f)
                    at = (fi * CELL, (si * 4 + dj) * CELL)
                    atlas.paste(f, (block[0] + at[0], block[1] + at[1]))
                    white = Image.new("RGBA", f.size, (255, 255, 255, 255))
                    white.putalpha(f.getchannel("A"))
                    atlas.paste(white, (sil[0] + at[0], sil[1] + at[1]))
                counts[state][d] = len(frames)
        for state in ANNEX:
            for j, d in enumerate(DIRS):
                all_frames[(state, d)] = own_frames(design, state, d) or own_frames(design, state, DIRS[j % 2])
        bb = bbox(rotation(design, "south-east"))
        old = today.get(design)
        manifest["designs"][design] = {"block": list(block), "sil": list(sil), "foot": list(FOOT), "frames": counts, "own": own,
                                       "taller": max(0, (bb[3] - bb[1]) - 17) if old else 0, **stands(design, all_frames, FOOT)}
        if design in CLIPS["cloth"] or design in ("clergy", "bellkeeper", "engineer", "juggler"):
            manifest["designs"][design]["bob"] = [bob(all_frames[("walk", d)]) for d in ("south-east", "north-east")]
        if trade:
            counts[TRADE_ROW] = counts["idle"]
            manifest["designs"][design]["moved"] = {TRADE: PACKED.index(TRADE_ROW), TRADE_ROW: 0}
        if design in WAR["host"] + WAR["militia"]:
            manifest["designs"][design]["size"] = WAR["size"]
        print("packed", design, "own", [a for i, a in enumerate(ANIMS) if own >> i & 1], "taller", manifest["designs"][design]["taller"])
    k = slots["white"]
    white = ((k % ACROSS) * 2 * block_w, (k // ACROSS) * block_h)
    atlas.paste(Image.new("RGBA", (8, 8), (255, 255, 255, 255)), white)
    manifest["white"] = list(white)
    # What people carry, beside the white square (make_town_life.py): each load on the floor of its own cell of LOAD px.
    loads = Image.open(ROOT / "assets/pixellab/town_life/loads.png").convert("RGBA")
    atlas.paste(loads, (white[0] + 16, white[1]))
    manifest["loads"] = {"at": [white[0] + 16, white[1]], "cell": LOAD, "count": loads.width // LOAD}
    # The columns left: beside and under the white square, and what follows it in its row.
    room = [[x, white[1], block_h] for x in range(white[0] + block_w, atlas.width, block_w)] + [[white[0], white[1] + CELL, block_h - CELL]]
    pack_clothes(atlas, manifest, room)
    atlas = pack_cheer(atlas, manifest)
    atlas = pack_annex(atlas, manifest, pack_reap(atlas, manifest))
    from make_folk_acts import pack_acts  # (it reads this module itself)
    atlas = pack_acts(atlas, manifest)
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
        counts, own, all_frames = {}, 0, {}
        for si, state in enumerate(rows):
            drawn = [own_frames(design, state, d) for d in DIRS]
            if all(drawn):
                own |= 1 << ANIMS.index(state)
            counts[state] = {}
            for dj, d in enumerate(DIRS):
                frames = (drawn[dj] if all(drawn) else stand_in(design, state, d))[:COLS]
                all_frames[(state, d)] = frames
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
                                  "taller": about["tall"] - 17, "size": about["size"], **stands(design, all_frames, foot)}
        print("packed", design, "own", [a for i, a in enumerate(ANIMS) if own >> i & 1])
    atlas.paste(Image.new("RGBA", (8, 8), (255, 255, 255, 255)), (0, block_h))
    atlas.save(HD / "big.png")
    print("big atlas", atlas.size)
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--import", dest="imports", action="append", default=[], metavar="DESIGN=DIR")
    ap.add_argument("--states", default="", metavar="MOVE,MOVE")
    ap.add_argument("--animal", dest="animals", action="append", default=[], metavar="BREED=DIR")
    args = ap.parse_args()
    for one in args.imports:
        name, folder = one.split("=", 1)
        import_design(name, folder, only=[s for s in args.states.split(",") if s])
    for one in args.animals:
        name, folder = one.split("=", 1)
        import_animal(name, folder)
    if not args.imports and not args.animals:
        pack()
