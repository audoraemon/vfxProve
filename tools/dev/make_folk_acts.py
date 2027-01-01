"""The townspeople's acts (docs/superpowers/specs/2027-01-01-town-folk.md): moves outside the pose code's 32, on the people atlas.

  python tools/dev/make_folk_acts.py --import      cut concepts/folk's clips to assets/pixellab/people_hd/acts/<design>/<act>/<se|ne>_NN.png
  python tools/dev/make_folk_acts.py               put them (again) on atlas.png and in manifest.json; make_people_hd.py does the same at its end

make_folk_acts.json names every act: its pace ("fps"), the picture it goes back to after its last ("from", 0 when left out; -1: it holds the last) and
for each design the clip's pictures, seen from the front and from behind (null: all but the standing one; an empty list: not drawn from there).
On the atlas an act's pictures are one tight cell each, from the front and then from behind, in rows of "cols", in columns nothing else has taken; the
clothes of a design that can be dyed lie the same way in greys. Facing west they are drawn mirrored (Person).
"""
import concurrent.futures
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_people_hd as hd  # noqa: E402
from PIL import Image  # noqa: E402

ACTS = json.loads(Path(__file__).with_suffix(".json").read_text(encoding="utf-8"))
CLIPS = hd.ROOT / "concepts" / "folk" / "clips"
OUT = hd.HD / "acts"
SIDES = {"se": "south-east", "ne": "north-east"}
CANVAS, FOOT = 64, (32, 48)  # the cell an imported picture lies in; packed, it is cut to what is drawn of the whole act
COLUMN = hd.COLS * hd.CELL
LEAST = 64  # a run of empty rows lower than this is left alone
MARGIN = 48


def calm(im, about):
    """A colour too loud for the town, in a thing held: {"rrggbb": "rrggbb"} by nearness, or a pull of all strong colours toward grey."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            for was, to in about.items():
                w, t = hd.rgb(was), hd.rgb(to)
                if sum((i - j) ** 2 for i, j in zip((r, g, b), w)) < 70 ** 2 and max(r, g, b) - min(r, g, b) > 90:
                    k = hd.light((r, g, b)) / max(hd.light(w), 1.0)
                    px[x, y] = tuple(min(255, int(c * k)) for c in t) + (a,)
                    break
    return im


def without_ball(im):
    """The child alone: the red ball at the feet, and the outline that was the ball's, are cut away."""
    px = im.load()
    low = im.getbbox()[1] + (im.getbbox()[3] - im.getbbox()[1]) * 0.55
    red = {(x, y) for x in range(im.width) for y in range(int(low), im.height) if px[x, y][3] and px[x, y][0] > 150 and max(px[x, y][1:3]) < 110 and px[x, y][0] - px[x, y][1] > 110}
    if len(red) < 6:
        return im
    for x, y in red:
        px[x, y] = (0, 0, 0, 0)
    x0, x1, y0, y1 = min(x for x, _ in red), max(x for x, _ in red), min(y for _, y in red), max(y for _, y in red)
    for x in range(max(x0 - 1, 0), min(x1 + 3, im.width)):
        for y in range(max(y0 - 1, 0), min(y1 + 3, im.height)):
            r, g, b, a = px[x, y]
            by = sum((i, j) in red for i in (x - 1, x, x + 1) for j in (y - 1, y, y + 1))
            if a and max(r, g, b) < 90 and by and x >= x0 + 1:
                px[x, y] = (0, 0, 0, 0)
    return im


def import_all(only):
    with concurrent.futures.ProcessPoolExecutor(6) as at_once:
        for done in at_once.map(import_act, [a for a in ACTS if not only or a in only]):
            print("\n".join(done))


def import_act(act):
    about, done = ACTS[act], []
    for who, views in about["who"].items():
        clip = about.get("clip", {}).get(who, act)
        to = OUT / who / act
        if not any((CLIPS / who).glob(clip + "_*/*.png")):  # (made otherwise, as the juggler's: nothing to import, and nothing to lose)
            done.append("no clips for %s %s: its pictures stay" % (who, act))
            continue
        to.mkdir(parents=True, exist_ok=True)
        for old in to.glob("*.png"):
            old.unlink()
        for side, keep in zip(SIDES, views):
            src = CLIPS / who / ("%s_%s%s" % (clip, side, about.get("pick", {}).get(who + "_" + side, "")))
            files = sorted(src.glob("*.png"))
            if keep == [] or not files:
                continue
            rot = hd.solid(Image.open(files[0]))  # (a clip's first picture is the standing one)
            aside = about.get("aside", {}).get(who + "_" + side, {})
            for n, i in enumerate(keep if keep is not None else range(1, len(files))):
                f = hd.solid(Image.open(files[i]))
                if about.get("calm"):
                    f = calm(f, about["calm"])
                if about.get("ball"):
                    f = without_ball(f)
                if not about.get("loose"):
                    f = hd.whole(f, about.get("speck", 3))
                at = (FOOT[0] + aside.get(str(i), 0), FOOT[1])
                hd.on_cell(f, rot, "%s/%s/%s_%d" % (who, act, side, i), CANVAS, at).save(to / ("%s_%02d.png" % (side, n)))
        done.append("imported %s %s %s" % (who, act, {s: len(list(to.glob(s + "_*.png"))) for s in SIDES}))
    return done


def frames_of(who, act, side):
    got = [Image.open(p).convert("RGBA") for p in sorted((OUT / who / act).glob(side + "_*.png"))]
    if ACTS[act].get("leaps"):
        return got
    out = []
    for f in got:  # (the feet on the ground, as grounded() has them in the other moves)
        box = f.getbbox()
        down = FOOT[1] - box[3]
        moved = Image.new("RGBA", f.size, (0, 0, 0, 0))
        moved.paste(f, (0, down if 0 < down <= 3 else 0))
        out.append(moved)
    return out


def rooms(atlas):
    """The free columns of the atlas: [x, y, height], a column wide, tallest first."""
    alpha, out = atlas.getchannel("A"), []
    for x in range(0, atlas.width, COLUMN):
        part = alpha.crop((x, 0, x + COLUMN, atlas.height)).tobytes()
        y = 0
        while y < atlas.height:
            if any(part[y * COLUMN:(y + 1) * COLUMN]):
                y += 1
                continue
            end = y
            while end < atlas.height and not any(part[end * COLUMN:(end + 1) * COLUMN]):
                end += 1
            if end - y >= LEAST + 2 * MARGIN:  # (the last rows of a cell may be empty too, and the first of the next: they are still that picture's)
                out.append([x, y + MARGIN, end - y - 2 * MARGIN])
            y = end
    return sorted(out, key=lambda r: -r[2])


def pack_acts(atlas, manifest):
    for d in manifest["designs"].values():
        for a in d.pop("acts", {}).values():  # (packed before: taken off again)
            for at in [a["at"]] + ([a["cloth"]] if "cloth" in a else []):
                w, h = a["cell"][0] * a["cols"], a["cell"][1] * -(-sum(a["frames"]) // a["cols"])
                atlas.paste((0, 0, 0, 0), (at[0], at[1], at[0] + w, at[1] + h))
    free, todo = rooms(atlas), []
    for act, about in ACTS.items():
        for who in about["who"]:
            views = [frames_of(who, act, s) for s in SIDES]
            if not views[0] and not views[1]:
                sys.exit("no pictures of %s/%s" % (who, act))
            boxes = [f.getbbox() for v in views for f in v]
            box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
            todo.append((who, act, views, box))
    todo.sort(key=lambda t: (-(t[3][3] - t[3][1]), t[0], t[1]))
    used = 0
    for who, act, views, box in todo:
        w, h, n = box[2] - box[0] + 1, box[3] - box[1] + 1, len(views[0]) + len(views[1])  # (an empty pixel between two)
        cols = min(COLUMN // w, n)
        high = -(-n // cols) * h
        entry = {"cell": [w, h], "foot": [FOOT[0] - box[0], FOOT[1] - box[1]], "cols": cols, "frames": [len(v) for v in views],
                 "fps": ACTS[act].get("fps", 8), "from": ACTS[act].get("from", 0)}
        wears = hd.clothes_of(who) if who in hd.CLIPS["cloth"] else None
        for key in ["at"] + (["cloth"] if wears else []):
            room = next((r for r in reversed(free) if r[2] >= high), None)  # (the tightest that holds it)
            if room is None:
                sys.exit("no room on the atlas for %s/%s" % (who, act))
            entry[key] = [room[0], room[1]]
            for i, f in enumerate(views[0] + views[1]):
                f = f.crop(box)
                atlas.paste(f if key == "at" else hd.clothes(f, wears), (room[0] + i % cols * w, room[1] + i // cols * h))
            room[1] += high
            room[2] -= high
            used += cols * w * high
            free.sort(key=lambda r: -r[2])
        manifest["designs"][who].setdefault("acts", {})[act] = entry
    print("acts", len(todo), "pictures", sum(len(v[0]) + len(v[1]) for _, _, v, _ in todo), "px", used, "left", sum(r[2] for r in free) * COLUMN)
    return atlas


if __name__ == "__main__":
    if "--import" in sys.argv:
        import_all([a for a in sys.argv[1:] if not a.startswith("--")])
    else:
        sheet, m = Image.open(hd.HD / "atlas.png").convert("RGBA"), json.loads((hd.HD / "manifest.json").read_text(encoding="utf-8"))
        pack_acts(sheet, m).save(hd.HD / "atlas.png")
        (hd.HD / "manifest.json").write_bytes(json.dumps(m, indent=1).encode("utf-8"))
