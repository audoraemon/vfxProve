"""The new townspeople of 2027-01-01 (docs/superpowers/specs/2027-01-01-town-folk.md): concepts/folk's clips -> the people atlas's frames.

  python tools/dev/import_folk.py elder_a maiden ...      (none named: all of them)

concepts/folk/draw.py writes a clip as <who>/<clip>_<se|ne>/NN.png, its first picture the standing one. They are laid out as a PixelLab download in a
folder of their own and go through make_people_hd.py --import, so that they are cut, seated on the cell and cleaned like everybody's. A clip drawn
again (<clip>_se_b, _c) takes the place of the first when PICK says so.
"""
import shutil
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_people_hd as hd  # noqa: E402

CLIPS = hd.ROOT / "concepts" / "folk" / "clips"
WHO = ["elder_a", "elder_b", "maiden", "youth", "innkeeper", "pedlar", "farmwife", "watchman"]
SIDES = {"se": "south-east", "ne": "north-east"}
# (who, clip, side) -> the drawing taken, where it is not the first.
PICK = {("elder_b", "lurch", "ne"): "_b"}


def laid_out(who, into):
    base = into / who / "download"
    (base / "rotations").mkdir(parents=True)
    for p in (CLIPS / who).glob("rot_*.png"):
        shutil.copy(p, base / "rotations" / (p.stem[4:] + ".png"))
    for side in SIDES:
        d = base / "rotations" / (SIDES[side] + ".png")
        west = base / "rotations" / (SIDES[side].replace("east", "west") + ".png")
        if not west.exists():
            hd.solid(hd.Image.open(d)).transpose(hd.Image.Transpose.FLIP_LEFT_RIGHT).save(west)
    for clip in sorted({p.name.rsplit("_", 1)[0] for p in (CLIPS / who).iterdir() if p.is_dir() and p.name.rsplit("_", 1)[-1] in SIDES}):
        for side, full in SIDES.items():
            src = CLIPS / who / ("%s_%s%s" % (clip, side, PICK.get((who, clip, side), "")))
            if src.is_dir():
                to = base / "animations" / clip / full
                to.mkdir(parents=True)
                for p in sorted(src.glob("*.png")):
                    shutil.copy(p, to / ("frame_%03d.png" % int(p.stem)))
    return into / who


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as t:
        for who in sys.argv[1:] or WHO:
            hd.import_design(who, str(laid_out(who, Path(t))))
