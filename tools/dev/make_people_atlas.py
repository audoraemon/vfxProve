"""Pack the PixelLab people into one atlas (PixelLab people; docs/superpowers/plans/2026-10-03-pixellab-people.md).

Reads assets/pixellab/people/frames/<design>/<template>/<direction>_<i>.png (and rot_<direction>.png), writes
assets/pixellab/people/atlas.png and manifest.json. Each design is a block of 8 x 36 cells of 24 x 24 px: row =
state * 4 + direction, column = frame. After the design blocks come their silhouettes (white where the frame is
opaque), which the engine draws over a sprite to tint it. A direction a state lacks is its partner flipped; "getup" is
"death" played backwards; a state a design lacks takes its idle, and a missing idle
takes the rotation image, so the engine always finds a frame.

Crusade War (docs/superpowers/plans/2026-12-14-kak-crusade-war.md, Task 12): the 13 war designs come out of
assets/pixellab/crusade/<folder>/ (WAR_DESIGNS below) with --war. Eleven of them fit the 24 cell and are packed into the
people atlas BESIDE the town's blocks (x >= EXT_X; the town's blocks, silhouettes, white square and manifest entries stay byte
for byte as they were). The mounted knight and the Champion (and the ram's object sheet) are bigger: they go in
assets/pixellab/war/atlas.png with 48 px cells (--war), manifest.json beside it.
--key-check refuses a Halcyon or town frame that holds a key-green pixel and a militia frame whose key pixels are not exactly
one of the three key shades (spec 10.1, CW29), in the sources and in the packed atlases.

Usage (from the project root):
  python tools/dev/make_people_atlas.py [--import <design>=<downloaded character dir> ...] [--war] [--crew --crew-src=<dir>] [--key-check]
(--crew fits the footman's push, haul and load clips from the art archive into frames/ first; the pack always runs.)
"""
import colorsys
import glob
import json
import os
import shutil
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PEOPLE = ROOT / "assets" / "pixellab" / "people"
FRAMES = PEOPLE / "frames"
# Engine state, PixelLab template (the folder the frames come in).
STATES = [("idle", "breathing-idle"), ("walk", "walking-4-frames"), ("run", "running-4-frames"),
          ("stumble", "crouching"), ("death", "falling-back-death"), ("scream", "scream"), ("lurch", "scary-walk"),
          ("swing", "swing"), ("getup", None), ("pray", "pray"), ("point", "point"), ("lookup", "lookup"),
          ("cower", "cower"), ("talk", "talk"), ("work", "work"), ("dig", "dig"), ("douse", "douse")]
# Crusade War 4 (C3): the footman's crew clips. Only the designs in CREW_DESIGNS get these three rows after the 17 above (indices 17-19 of
# PeopleArt.ANIMS); every other design's block, silhouettes and manifest entry stay exactly as they were. The folders are frames/<design>/<push|haul|load>.
CREW_STATES = [("push", "push"), ("haul", "haul"), ("load", "load")]
CREW_DESIGNS = ["crusader_footman"]
CREW_SRC = None  # the art session's crew clips (push_t, haul_t, load_t folders): given with --crew-src=<dir>, never a machine path in the repo
CREW_FOLDERS = {"push": "push_t", "haul": "haul_t", "load": "load_t"}
# A direction PixelLab was not asked for is its partner flipped left-right: SE <-> SW, NE <-> NW.
MIRROR = {"south-east": "south-west", "south-west": "south-east", "north-east": "north-west", "north-west": "north-east"}
DIRS = ["south-east", "south-west", "north-east", "north-west"]
# Clips rejected on review (design, state, direction): their frames stay on disk for comparison but are not packed, so the
# cell shows the design's idle (a still stand) until the clip is re-rolled (docs/people_anim_reroll.md). A mirrored
# direction follows its partner, so each entry also rejects the partner.
_REJECTED_SOURCE = [(d, "scream", "north-east") for d in ("caregiver_b",)]
REJECTED = set(_REJECTED_SOURCE) | {(d, s, MIRROR[x]) for d, s, x in _REJECTED_SOURCE}
CELL = 24
WAR_CELL = 48
CRUSADE = ROOT / "assets" / "pixellab" / "crusade"
WAR = ROOT / "assets" / "pixellab" / "war"
WAR_FRAMES = WAR / "frames"
# design -> PixelLab folder in assets/pixellab/crusade (the names WarUnits gives, WarUnits.TABLE "design").
WAR_DESIGNS = {"crusader_footman": "h1_footman", "pikeman": "h2_pikeman", "crossbowman": "h3_crossbowman",
               "holy_knight": "h4_holy_knight", "flagellant": "h5_flagellant", "war_priest": "h6_warpriest",
               "standard_bearer": "h7_standard", "champion": "h9_champion", "militia_spear": "f1_spearman",
               "militia_archer": "f2_archer", "zealot_brawler": "f3_brawler", "shield_veteran": "f4_veteran",
               "prophet": "f5_prophet",
               # Crusade War 2 (art lane, assets/pixellab/crusade/cw2): the riders, 40 px canvas, 9 frames a clip, south-east and north-east drawn.
               "halcyon_rider": "cw2/halcyon_rider", "halcyon_rider_captain": "cw2/halcyon_rider_captain"}
RIDERS = ["halcyon_rider", "halcyon_rider_captain"]
BIG = ["holy_knight", "champion"] + RIDERS  # the 48 cell; the rest are the people atlas's (in this order beside the town's blocks)
SMALL = [d for d in WAR_DESIGNS if d not in BIG]
RAM_FOLDER = "h8_battering_ram"
# The art session's clip folders -> the engine templates they fill (spec 10: attack, strike, thrust, chop, shoot, flail, cleave and
# charge -> swing; gallop and run -> run; chant -> pray). The priest's chant also stands for his swing, so he shows it whatever asks;
# the knight's gallop is his walk too (state_frames below: a design with a run and no walk walks with the run, and the reverse).
CLIP_TEMPLATES = {"idle": ["breathing-idle"], "breathing-idle": ["breathing-idle"], "walking-4-frames": ["walking-4-frames"],
                  "running-4-frames": ["running-4-frames"], "falling-back-death": ["falling-back-death"], "death": ["falling-back-death"],
                  "swing": ["swing"], "shoot": ["swing"], "charge": ["swing"], "chant": ["pray", "swing"],
                  "gallop": ["running-4-frames"]}
# The key green (#3cff3c) and its two shades (remap_green.py), and the window Task 14's shader swaps (WarPalette.is_key).
KEY_SHADES = {(60, 255, 60), (40, 200, 40), (25, 140, 25)}
KEY_HUE_DEG, KEY_HUE_WINDOW, KEY_SAT_MIN = 120.0, 12.0, 0.7
EXT_X = 6 * 8 * CELL  # where the war designs start beside the people atlas's town blocks
BLOCK_COLS = 8
BLOCK_ROWS = len(STATES) * len(DIRS)
BLOCKS_ACROSS = 6


def import_character(design, src):
    dst = FRAMES / design
    dst.mkdir(parents=True, exist_ok=True)
    for p in glob.glob(os.path.join(src, "rot_*.png")):
        shutil.copy(p, dst / os.path.basename(p))
    for _, template in STATES:
        if template is None:
            continue
        s = os.path.join(src, template)
        if os.path.isdir(s):
            shutil.copytree(s, dst / template, dirs_exist_ok=True)
            fit_v3(design, template)
    print("imported", design, "from", src)


def _foot(im):
    bb = im.getchannel("A").getbbox()
    return ((bb[0] + bb[2]) // 2, bb[3])


def fit_v3(design, template):
    """PixelLab v3 clips come on a 28 x 28 canvas whose frame 0 is the reference (the idle pose). Move every frame so
    that reference's feet land on the design's idle feet in the 24 x 24 cell, never scaling, then drop the reference."""
    folder = FRAMES / design / template
    for d in DIRS:
        files = sorted(glob.glob(str(folder / (d + "_*.png"))))
        if not files or Image.open(files[0]).size == (CELL, CELL):
            continue
        idle = _read(design, "breathing-idle", d)
        frames = [Image.open(f).convert("RGBA") for f in files]
        fx, fy = _foot(frames[0])
        ix, iy = _foot(idle[0]) if idle else (fx - 2, fy - 2)
        dx, dy = ix - fx, iy - fy
        for f in files:
            os.remove(f)
        for i, fr in enumerate(frames[1:]):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            cell.paste(fr, (dx, dy))
            if cell.getchannel("A").histogram()[1:] != fr.getchannel("A").histogram()[1:]:
                print("  WARNING: %s/%s/%s_%d is clipped by the 24 cell" % (design, template, d, i))
            cell.save(folder / ("%s_%02d.png" % (d, i)))
        print("  fitted %s/%s/%s: shift (%d, %d), %d frames" % (design, template, d, dx, dy, len(frames) - 1))


def _root(design):
    return WAR_FRAMES if design in BIG else FRAMES


def _cell_of(design):
    return WAR_CELL if design in BIG else CELL


def _read(design, template, d):
    return [Image.open(p).convert("RGBA") for p in sorted(glob.glob(str(_root(design) / design / template / (d + "_*.png"))))]


def frames_of(design, template, d):
    """The frames of a template facing d; a direction not generated is its partner's, flipped left-right."""
    got = _read(design, template, d)
    if not got:
        got = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in _read(design, template, MIRROR[d])]
    return got


def state_frames(design, state, template, d):
    """The frames for an engine state: "getup" is the fall reversed; a state with none takes the idle, then the rotation."""
    if state == "getup":
        frames = list(reversed(state_frames(design, "death", "falling-back-death", d)))
    elif (design, state, d) in REJECTED:
        frames = []
    else:
        frames = frames_of(design, template, d)
    if not frames and state == "walk":
        frames = frames_of(design, "running-4-frames", d)  # a design drawn only running (flagellant, brawler, the knight) walks with it
    if not frames and state == "run":
        frames = frames_of(design, "walking-4-frames", d)  # a design with no run runs with its walk, not standing still
    if not frames:
        frames = frames_of(design, "breathing-idle", d)
    if not frames:
        rot = _root(design) / design / ("rot_%s.png" % d)
        frames = [Image.open(rot).convert("RGBA")] if rot.exists() else []
    return frames


def states_of(design):
    """The engine states a design packs: the 17 every design has, then the crew clips for the designs that carry them."""
    return STATES + (CREW_STATES if design in CREW_DESIGNS else [])


def pack_design(design, atlas, block, sil):
    """Paste one design's frames at `block` and their silhouettes at `sil` (cells of _cell_of(design)); its manifest entry."""
    cell = _cell_of(design)
    counts = {}
    own = 0  # bit si: the design's own art for that row, generated or mirrored, not the idle fallback
    for si, (state, template) in enumerate(states_of(design)):
        counts[state] = {}
        src_template = "falling-back-death" if state == "getup" else template
        if all(frames_of(design, src_template, d) for d in DIRS) and not any((design, state, d) in REJECTED for d in DIRS):
            own |= 1 << si
        for dj, d in enumerate(DIRS):
            frames = state_frames(design, state, template, d)
            if not frames:
                sys.exit("%s has no %s frame for %s" % (design, state, d))
            frames = frames[:BLOCK_COLS]
            for fi, f in enumerate(frames):
                if f.size != (cell, cell):
                    sys.exit("%s/%s/%s_%d is %s, not %dx%d" % (design, template, d, fi, f.size, cell, cell))
                x = fi * cell
                y = (si * len(DIRS) + dj) * cell
                atlas.paste(f, (block[0] + x, block[1] + y))
                white = Image.new("RGBA", f.size, (255, 255, 255, 255))
                white.putalpha(f.getchannel("A"))
                atlas.paste(white, (sil[0] + x, sil[1] + y))
            counts[state][d] = len(frames)
    idle = frames_of(design, "breathing-idle", "south-east") or [Image.open(_root(design) / design / "rot_south-east.png").convert("RGBA")]
    bb = idle[0].getchannel("A").getbbox()
    entry = {"block": list(block), "sil": list(sil), "foot": [(bb[0] + bb[2]) // 2, bb[3]], "frames": counts, "own": own}
    print("packed", design, "foot", entry["foot"])
    return entry


def write_manifest(path, manifest):
    path.write_bytes(json.dumps(manifest, indent=1).encode("utf-8"))  # LF, as the repo keeps it


def pack_people():
    """The town's blocks exactly as before (their order, silhouettes and white square), then the 11 war designs beside them."""
    towns = sorted(p.name for p in FRAMES.iterdir() if p.is_dir() and p.name not in SMALL)
    new = [d for d in SMALL if (FRAMES / d).is_dir()]
    # The design blocks, their silhouettes, and one more for a white square (shadows drawn from the atlas itself, so a
    # person's every draw shares one texture and the crowd batches).
    blocks = len(towns) * 2 + 1
    rows_of_blocks = (blocks + BLOCKS_ACROSS - 1) // BLOCKS_ACROSS
    block_w = BLOCK_COLS * CELL
    block_h = BLOCK_ROWS * CELL
    atlas = Image.new("RGBA", (BLOCKS_ACROSS * block_w + len(new) * block_w, rows_of_blocks * block_h), (0, 0, 0, 0))
    manifest = {"cell": [CELL, CELL], "designs": {}}

    def origin(k):
        return ((k % BLOCKS_ACROSS) * block_w, (k // BLOCKS_ACROSS) * block_h)

    for di, design in enumerate(towns):
        manifest["designs"][design] = pack_design(design, atlas, origin(di), origin(len(towns) + di))
    white = origin(len(towns) * 2)
    atlas.paste(Image.new("RGBA", (8, 8), (255, 255, 255, 255)), white)
    manifest["white"] = list(white)
    for j, design in enumerate(new):
        # a crew design's block is taller (its three crew rows), so its silhouettes start below them; nobody else's move
        sil_y = len(states_of(design)) * len(DIRS) * CELL
        manifest["designs"][design] = pack_design(design, atlas, (EXT_X + j * block_w, 0), (EXT_X + j * block_w, max(block_h, sil_y)))
    if not new:
        atlas = atlas.crop((0, 0, BLOCKS_ACROSS * block_w, atlas.height))
    atlas.save(PEOPLE / "atlas.png")
    write_manifest(PEOPLE / "manifest.json", manifest)
    print("atlas", atlas.size, "with", len(towns), "town designs and", len(new), "war designs")


RAM_ROWS = [("roll", 8, "se"), ("roll", 8, "sw"), ("hit", 8, "se"), ("hit", 8, "sw"), ("wrecked", 8, "se"), ("wrecked", 8, "sw")]


def ram_frames(clip, side):
    """The ram's frames: "roll", "hit" and "wrecked" (drawn south-west) minus their reference frame 0 (pack_war drops it), flipped for the
    south-east side (the road runs east, which is south-east on the screen). Round 4: roll is an 8-frame wheel cycle, not the rotation image."""
    base = WAR_FRAMES / RAM_FOLDER
    frames = [Image.open(p).convert("RGBA") for p in sorted(glob.glob(str(base / clip / "south-west_*.png")))]
    if side == "se":
        frames = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in frames]
    return frames


CW2 = CRUSADE / "cw2"
# The CW2 object sheets (art lane, drawn south-west; the south-east rows are their mirror, as the ram's): (folder, cell, rows) where a row is
# (clip, frame count, source). A source is a clip folder (frames south-west_NN.png) or a single still (a path ending .png).
OBJECTS = {
    "tower": ("siege_tower", 64, [("roll", 9, "roll"), ("wrecked", 9, "wrecked"), ("docked", 1, "docked_south-west.png")]),
    "catapult": ("catapult", 48, [("loaded", 1, "loaded_south-west.png"), ("throw", 9, "throw"), ("wrecked", 9, "wrecked")]),
}


def object_frames(folder, src):
    base = CW2 / folder
    if src.endswith(".png"):
        return [Image.open(base / src).convert("RGBA")]
    return [Image.open(p).convert("RGBA") for p in sorted(glob.glob(str(base / src / "south-west_*.png")))]


def pack_object(atlas, name, x0):
    """One CW2 object sheet at x0: rows (clip, side) se then sw, 64 or 48 px cells, silhouettes below. Returns (manifest entry, width)."""
    folder, cell, clips = OBJECTS[name]
    n_rows = len(clips) * 2
    cols = max(n for _, n, _ in clips)
    rows = {}
    for ci, (clip, n, src) in enumerate(clips):
        frames = object_frames(folder, src)
        if len(frames) != n:
            sys.exit("%s %s has %d frames, wants %d" % (name, clip, len(frames), n))
        for side_i, side in enumerate(("se", "sw")):
            r = ci * 2 + side_i
            for fi, f in enumerate(frames):
                if f.size != (cell, cell):
                    sys.exit("%s %s frame %d is %s, not %dx%d" % (name, clip, fi, f.size, cell, cell))
                if side == "se":
                    f = f.transpose(Image.FLIP_LEFT_RIGHT)
                atlas.paste(f, (x0 + fi * cell, r * cell))
                white = Image.new("RGBA", f.size, (255, 255, 255, 255))
                white.putalpha(f.getchannel("A"))
                atlas.paste(white, (x0 + fi * cell, (n_rows + r) * cell))
            rows.setdefault(clip, {"frames": n})[side] = r
    still = object_frames(folder, clips[-1][2] if name == "tower" else clips[0][2])[0]
    bb = still.getchannel("A").getbbox()
    # the cell's middle: both sides share one foot (a mirrored sheet is mirrored about the cell)
    foot = [cell // 2, 56 if name == "tower" else bb[3]]  # the tower's wheels end at 55 (its bridge lies lower, at 58): the foot is on the wheels
    return {"origin": [x0, 0], "sil": [x0, n_rows * cell], "cell": [cell, cell], "foot": foot, "rows": rows}, cols * cell


def pack_war():
    """assets/pixellab/war/atlas.png: the big designs on 48 cells (blocks side by side, their silhouettes under them), then the ram's sheet."""
    designs = [d for d in BIG if (WAR_FRAMES / d).is_dir()]
    block_w = BLOCK_COLS * WAR_CELL
    block_h = BLOCK_ROWS * WAR_CELL
    ram_x = len(designs) * block_w
    ram_rows = len(RAM_ROWS) * 2
    tower_x = ram_x + block_w
    catapult_x = tower_x + 9 * 64
    atlas = Image.new("RGBA", (catapult_x + 9 * WAR_CELL, max(block_h * 2, ram_rows * WAR_CELL)), (0, 0, 0, 0))
    manifest = {"cell": [WAR_CELL, WAR_CELL], "designs": {}}
    for j, design in enumerate(designs):
        manifest["designs"][design] = pack_design(design, atlas, (j * block_w, 0), (j * block_w, block_h))
    if (WAR_FRAMES / RAM_FOLDER).is_dir():
        rot = Image.open(WAR_FRAMES / RAM_FOLDER / "rot_south-west.png").convert("RGBA")
        bb = rot.getchannel("A").getbbox()
        rows = {}
        for r, (clip, n, side) in enumerate(RAM_ROWS):
            frames = ram_frames(clip, side)[1:][:n]
            if len(frames) != n:
                sys.exit("ram %s %s has %d frames, wants %d" % (clip, side, len(frames), n))
            for fi, f in enumerate(frames):
                atlas.paste(f, (ram_x + fi * WAR_CELL, r * WAR_CELL))
                white = Image.new("RGBA", f.size, (255, 255, 255, 255))
                white.putalpha(f.getchannel("A"))
                atlas.paste(white, (ram_x + fi * WAR_CELL, (len(RAM_ROWS) + r) * WAR_CELL))
            rows.setdefault(clip, {"frames": n})[side] = r
        manifest["ram"] = {"origin": [ram_x, 0], "sil": [ram_x, len(RAM_ROWS) * WAR_CELL], "foot": [(bb[0] + bb[2]) // 2, bb[3]],
                           "rows": rows}
    if CW2.is_dir():
        manifest["tower"], _ = pack_object(atlas, "tower", tower_x)
        manifest["catapult"], _ = pack_object(atlas, "catapult", catapult_x)
    WAR.mkdir(parents=True, exist_ok=True)
    atlas.save(WAR / "atlas.png")
    write_manifest(WAR / "manifest.json", manifest)
    print("war atlas", atlas.size, "with", len(designs), "big designs and the ram")


def is_key(r, g, b, a):
    """The palette-key shader's test (WarPalette.is_key): hue within the window of green and saturation above the floor."""
    if a == 0:
        return False
    h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
    dh = abs(h * 360.0 - KEY_HUE_DEG)
    dh = min(dh, 360.0 - dh)
    return dh <= KEY_HUE_WINDOW and s > KEY_SAT_MIN


def key_pixels(im):
    """[(r, g, b, a)] of every key pixel of an image."""
    return [px for px in im.convert("RGBA").getdata() if is_key(*px)]


def key_check():
    """Spec 10.1 / CW29: the key green is the militia's and nobody else's. Returns the number of faults."""
    faults = 0
    sources = {}
    for d, folder in WAR_DESIGNS.items():
        sources[d] = folder
    for d, folder in sorted(sources.items()):
        militia = folder.startswith("f")
        total = 0
        for f in glob.glob(str(CRUSADE / folder / "**" / "*.png"), recursive=True):
            kp = key_pixels(Image.open(f))
            total += len(kp)
            bad = [px for px in kp if px[:3] not in KEY_SHADES or px[3] != 255]
            if bad or (kp and not militia):
                faults += 1
                print("FAULT %s: %d key pixels%s" % (os.path.relpath(f, ROOT), len(kp), "" if militia else " in a non-militia frame"))
        if militia and total == 0:
            faults += 1
            print("FAULT %s has no key pixel at all" % d)
        print("%-18s %s key pixels %d" % (d, "militia" if militia else "halcyon", total))
    # CW2 art that is not a figure (tower, catapult, works, banners, relics): no key pixel at all (spec 10).
    for f in sorted(glob.glob(str(CW2 / "**" / "*.png"), recursive=True)):
        if "halcyon_rider" in f:
            continue  # checked above as designs
        kp = key_pixels(Image.open(f))
        if kp:
            faults += 1
            print("FAULT %s: %d key pixels" % (os.path.relpath(f, ROOT), len(kp)))
    ram = sum(len(key_pixels(Image.open(f))) for f in glob.glob(str(CRUSADE / RAM_FOLDER / "**" / "*.png"), recursive=True))
    print("ram key pixels", ram)
    faults += 1 if ram else 0
    # The town's own designs and the packed atlases: the militia's blocks hold the key shades exactly, everything else none.
    for atlas_path, man_path in ((PEOPLE / "atlas.png", PEOPLE / "manifest.json"), (WAR / "atlas.png", WAR / "manifest.json")):
        if not atlas_path.exists():
            continue
        atlas = Image.open(atlas_path).convert("RGBA")
        manifest = json.loads(man_path.read_text(encoding="utf-8"))
        cell = manifest["cell"][0]
        for name, e in manifest["designs"].items():
            rows = len(states_of(name)) * len(DIRS) if cell == CELL else BLOCK_ROWS
            block = atlas.crop((e["block"][0], e["block"][1], e["block"][0] + BLOCK_COLS * cell, e["block"][1] + rows * cell))
            kp = key_pixels(block)
            militia = name in ("militia_spear", "militia_archer", "zealot_brawler", "shield_veteran", "prophet")
            bad = [px for px in kp if px[:3] not in KEY_SHADES or px[3] != 255]
            if bad or (kp and not militia) or (militia and not kp):
                faults += 1
                print("FAULT atlas %s block of %s: %d key pixels, %d off-shade" % (atlas_path.name, name, len(kp), len(bad)))
        if "ram" in manifest:
            kp = key_pixels(atlas.crop((manifest["ram"]["origin"][0], 0, atlas.width, atlas.height)))
            if kp:
                faults += 1
                print("FAULT the object sheets (ram, tower, catapult) hold %d key pixels" % len(kp))
    print("key check:", "OK" if faults == 0 else "%d faults" % faults)
    return faults


def _pad_ref(im, canvas, cell):
    off = (cell - canvas) // 2
    out = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
    out.paste(im, (off, off))
    return out


def import_war(design):
    """Copy the art session's folder for `design` into frames/<design>/<engine template>/, fitted to the cell on its rotation's feet.
    A clip whose canvas is not the design's (or whose frame 0 is the rotation image) came with a reference frame 0: that frame is
    dropped and the rest shifted so the reference's feet land on the idle's (the rotation's for a design with no idle)."""
    src = CRUSADE / WAR_DESIGNS[design]
    dst = _root(design) / design
    cell = _cell_of(design)
    rot0 = Image.open(src / "rot_south-east.png")
    canvas = rot0.width
    pad = (cell - canvas) // 2
    if dst.exists():
        shutil.rmtree(dst)
    dst.mkdir(parents=True)
    rots = {}
    for p in sorted(glob.glob(str(src / "rot_*.png"))):
        name = os.path.basename(p)
        rots[name] = Image.open(p).convert("RGBA")
        _pad_ref(rots[name], canvas, cell).save(dst / name)
    for clip in sorted(os.listdir(src)):
        folder = src / clip
        if not folder.is_dir() or clip not in CLIP_TEMPLATES:
            continue
        for d in ("south-east", "north-east"):
            files = sorted(glob.glob(str(folder / (d + "_*.png"))))
            frames = [Image.open(f).convert("RGBA") for f in files]
            idle_files = sorted(glob.glob(str(src / "breathing-idle" / (d + "_00.png"))))
            idle = Image.open(idle_files[0]).convert("RGBA") if idle_files else rots["rot_%s.png" % d]
            ref = frames[0].size != (canvas, canvas) or list(frames[0].getdata()) == list(rots["rot_%s.png" % d].getdata())
            shift = (0, 0)
            if design in RIDERS:
                frames = frames[1:]  # 9 frames a clip, the atlas holds 8: frame 0 (the standing reference) is dropped; the canvas is shared, no shift
            elif ref:
                fx, fy = _foot(frames[0])
                ix, iy = _foot(idle)
                shift = (ix - fx, iy - fy)
                frames = frames[1:]
            for tpl in CLIP_TEMPLATES[clip]:
                out = dst / tpl
                out.mkdir(exist_ok=True)
                for i, fr in enumerate(frames):
                    c = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
                    c.paste(fr, (shift[0] + pad, shift[1] + pad))
                    if c.getchannel("A").histogram()[1:] != fr.getchannel("A").histogram()[1:]:
                        print("  WARNING: %s/%s/%s_%d is clipped by the %d cell" % (design, tpl, d, i, cell))
                    c.save(out / ("%s_%02d.png" % (d, i)))
        print("  fitted %s/%s" % (design, clip))
    print("imported", design, "from", src)


def import_crew(design):
    """Crusade War 4 (C3): fit the art session's crew clips (32 px canvas, south-east and north-east; the west facings are their mirrors)
    into frames/<design>/<push|haul|load>/ on the design's 24 cell. The canvas is cropped by its 4 px margin; each clip is moved up or down as one
    so the median bottom of its frames lands on the idle's feet (clips never wander from frame to frame: push and haul slide by code)."""
    if CREW_SRC is None or not Path(CREW_SRC).is_dir():
        sys.exit("--crew needs --crew-src=<dir> holding the push_t, haul_t and load_t clip folders (got %s)" % CREW_SRC)
    idle_bottom = {}
    for d in ("south-east", "north-east"):
        idle_bottom[d] = Image.open(FRAMES / design / "breathing-idle" / (d + "_00.png")).convert("RGBA").getchannel("A").getbbox()[3]
    for state, folder in CREW_FOLDERS.items():
        out = FRAMES / design / state
        if out.exists():
            shutil.rmtree(out)
        out.mkdir(parents=True)
        for d in ("south-east", "north-east"):
            files = sorted(glob.glob(str(CREW_SRC / folder / (d + "_*.png"))))
            if not files:
                sys.exit("no %s frames in %s" % (d, CREW_SRC / folder))
            frames = [Image.open(f).convert("RGBA") for f in files]
            pad = (frames[0].width - CELL) // 2
            bottoms = sorted(f.getchannel("A").getbbox()[3] for f in frames)
            dy = idle_bottom[d] - (bottoms[len(bottoms) // 2] - pad)  # the shift beyond the margin crop
            for i, fr in enumerate(frames):
                c = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
                c.paste(fr, (-pad, dy - pad))
                if c.getchannel("A").histogram()[1:] != fr.getchannel("A").histogram()[1:]:
                    print("  WARNING: %s/%s/%s_%d is clipped by the %d cell" % (design, state, d, i, CELL))
                c.save(out / ("%s_%02d.png" % (d, i)))
            print("  fitted %s/%s/%s: %d frames, dy %d" % (design, state, d, len(frames), dy))


def import_ram():
    src = CRUSADE / RAM_FOLDER
    dst = WAR_FRAMES / RAM_FOLDER
    if dst.exists():
        shutil.rmtree(dst)
    shutil.copytree(src, dst, ignore=shutil.ignore_patterns("*.import"))
    print("imported the ram from", src)


def main():
    args = sys.argv[1:]
    for i, a in enumerate(args):
        if a == "--import":
            design, _, src = args[i + 1].partition("=")
            import_character(design, src)
    if "--riders" in args:
        for design in RIDERS:
            import_war(design)
    for a in args:
        if a.startswith("--crew-src="):
            global CREW_SRC
            CREW_SRC = Path(a.split("=", 1)[1])
    if "--crew" in args:
        for design in CREW_DESIGNS:
            import_crew(design)
    if "--war" in args:
        for design in WAR_DESIGNS:
            import_war(design)
        import_ram()
    if "--key-check" in args and "--war" not in args and "--pack" not in args:
        sys.exit(1 if key_check() else 0)
    pack_people()
    pack_war()
    if "--key-check" in args:
        sys.exit(1 if key_check() else 0)


if __name__ == "__main__":
    main()
