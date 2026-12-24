"""The sharper people (pilot, 2026-12-25): PixelLab downloads -> frames -> one atlas for PeopleArt's `-- --sprites=hd`.

Usage (from the project root):
  python tools/dev/make_people_hd.py --import resident_a=DIR     (DIR: an unzipped PixelLab character download)
  python tools/dev/make_people_hd.py --animal hound=DIR          (the same for an animal; its sheet is packed at once, make_animal_sheet.py)
  python tools/dev/make_people_hd.py                             (pack assets/pixellab/people_hd/frames)

--import copies the clips CLIPS names into assets/pixellab/people_hd/frames/<design>/<state>/<direction>_NN.png, every frame moved onto a
32 px cell so that the design's standing pose stands on FOOT; nothing is scaled. A clip's first frame is dropped when it is only that pose.
Packing writes atlas.png and manifest.json in the people atlas's layout (tools/dev/make_people_atlas.py): a block of ANIMS x 4 facings by 8
frames, and its white silhouettes beside it. A direction not drawn is its partner mirrored; a state not drawn shows the design's idle and is
left out of `own`, so a person keeps the fallbacks it has today.
"""
import argparse
import glob
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image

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
# state -> [(clip name in the download, frames kept)], the first one that is there. None keeps all but the reference frame.
CLIPS = json.loads((Path(__file__).with_suffix(".json")).read_text(encoding="utf-8"))


def bbox(im):
    return im.getchannel("A").point(lambda a: 255 if a >= 128 else 0).getbbox()


def solid(im):
    """No half-transparent pixels: the art stays on its grid."""
    im = im.convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    return im


def foot_of(im):
    bb = bbox(im)
    return ((bb[0] + bb[2]) // 2, bb[3])


def on_cell(im, rot, label):
    """`im` on the 32 cell with the design's feet on FOOT: a clip's canvas is the rotation's, grown evenly on every side."""
    fx, fy = foot_of(rot)
    fx += (im.width - rot.width) // 2
    fy += (im.height - rot.height) // 2
    cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    cell.paste(im, (FOOT[0] - fx, FOOT[1] - fy))
    lost = sum(im.getchannel("A").histogram()[1:]) - sum(cell.getchannel("A").histogram()[1:])
    if lost > 0:
        print("  WARNING: %s loses %d px at the cell's edge" % (label, lost))
    return cell


def is_reference(frame, rot):
    """Whether a clip's first frame is only the standing pose (v3 clips start with it, template clips do not)."""
    at = ((frame.width - rot.width) // 2, (frame.height - rot.height) // 2)
    a, b = frame.crop((at[0], at[1], at[0] + rot.width, at[1] + rot.height)).getchannel("A"), rot.getchannel("A")
    return sum(1 for x, y in zip(a.tobytes(), b.tobytes()) if x != y) <= 6


def import_design(design, src, root=FRAMES):
    state_dir = next(iter(glob.glob(os.path.join(src, "*", "rotations"))), None)
    if state_dir is None:
        sys.exit("no rotations under " + src)
    base = Path(state_dir).parent
    out = root / design
    if out.exists():
        shutil.rmtree(out)  # (this tool's own output)
    out.mkdir(parents=True)
    rots = {d: solid(Image.open(base / "rotations" / (d + ".png"))) for d in DIRS}
    for d in ("south-east", "north-east"):
        on_cell(rots[d], rots[d], design + " rotation").save(out / ("rot_%s.png" % d))
    for state, choices in CLIPS[design].items():
        for d in DIRS:
            for clip, keep in choices:
                files = sorted(glob.glob(str(base / "animations" / clip / d / "frame_*.png")))
                if not files:
                    continue
                frames = [solid(Image.open(f)) for f in files]
                first = 1 if is_reference(frames[0], rots[d]) else 0
                picked = [i for i in (keep if keep is not None else range(first, len(frames))) if i < len(frames)]
                (out / state).mkdir(exist_ok=True)
                for n, i in enumerate(picked[:COLS]):
                    on_cell(frames[i], rots[d], "%s/%s/%s_%d" % (design, state, d, i)).save(out / state / ("%s_%02d.png" % (d, n)))
                break
    got = {s: sorted({p.name[:-7] for p in (out / s).glob("*.png")}) for s in CLIPS[design] if (out / s).is_dir()}
    print("imported", design, {s: len(v) for s, v in got.items()}, "missing:", [s for s in CLIPS[design] if s not in got])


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
    belt = FOOT[1] - 9
    down = rot.copy()
    down.paste((0, 0, 0, 0), (0, 0, CELL, belt + 1))
    down.paste(rot.crop((0, 0, CELL, belt)), (0, 1))
    return [rot, rot, down, down]


def own_frames(design, state, d):
    if state == "idle":
        return breathing(rotation(design, d))
    if state == "getup":
        return list(reversed(own_frames(design, "death", d)))
    got = [Image.open(p).convert("RGBA") for p in sorted((FRAMES / design / state).glob(d + "_*.png"))]
    if not got:
        got = [flip(Image.open(p).convert("RGBA")) for p in sorted((FRAMES / design / state).glob(MIRROR[d] + "_*.png"))]
    return got


def flip(im):
    """Mirrored about the foot, so both sides stand on the same point."""
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    m = im.transpose(Image.FLIP_LEFT_RIGHT)
    out.paste(m, (2 * FOOT[0] - CELL, 0))
    return out


def rotation(design, d):
    p = FRAMES / design / ("rot_%s.png" % d)
    return Image.open(p).convert("RGBA") if p.exists() else flip(Image.open(FRAMES / design / ("rot_%s.png" % MIRROR[d])).convert("RGBA"))


def pack():
    designs = sorted(p.name for p in FRAMES.iterdir() if p.is_dir())
    block_w, block_h = COLS * CELL, len(ANIMS) * 4 * CELL
    atlas = Image.new("RGBA", (len(designs) * 2 * block_w, block_h), (0, 0, 0, 0))
    today = json.loads((ROOT / "assets/pixellab/people/manifest.json").read_text(encoding="utf-8"))["designs"]
    manifest = {"cell": [CELL, CELL], "designs": {}}
    for k, design in enumerate(designs):
        block, sil = (k * 2 * block_w, 0), ((k * 2 + 1) * block_w, 0)
        counts, own = {}, 0
        for si, state in enumerate(ANIMS):
            drawn = [own_frames(design, state, d) for d in DIRS]
            if all(drawn):
                own |= 1 << si
            elif state in ("push", "haul", "load"):
                continue  # (PeopleArt.frame_count() and has_anim() take the work row for these)
            counts[state] = {}
            for dj, d in enumerate(DIRS):
                frames = (drawn[dj] if all(drawn) else own_frames(design, "idle", d) or [rotation(design, d)])[:COLS]
                for fi, f in enumerate(frames):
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
        print("packed", design, "own", [a for i, a in enumerate(ANIMS) if own >> i & 1], "taller", manifest["designs"][design]["taller"])
    atlas.save(HD / "atlas.png")
    (HD / "manifest.json").write_bytes(json.dumps(manifest, indent=1).encode("utf-8"))
    print("atlas", atlas.size)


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
