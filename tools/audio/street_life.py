"""The sounds of the street and of the small animals (docs/superpowers/specs/2027-01-01-town-folk.md).

    python tools/audio/street_life.py            # writes the three tunes' scores and the recipes of the rest;
    python tools/audio/music_render.py street_lute street_fiddle street_drum      # then build both
    python tools/audio/foley.py street

The tunes are made for this game: a slow dance in the dorian mode for the lute, a jig for the fiddle, and a drum with its jingles. The animals and the
people are CC0 or public domain recordings of the sound library; the recipes' layers are real_powers.py's.
"""
from __future__ import annotations

import json
from pathlib import Path

import living_town as lt
import real_powers as rp
from living_town import DUCKS, GOATS, pd, shot
from real_powers import OGA, WM, L

MUSIC = Path(__file__).resolve().parent / "music"
GEESE, DOVE = pd("Breeze_birds_and_geese"), pd("Dove_cooing")
RAVEN = WM + "Common_Raven.ogg"
KIDS, GIRL = WM + "Douzen_kids_on_playground.wav", WM + "Short_clip_of_girl_laughing.wav"
GIGGLE, CHEER = OGA + "group-giggling/group_giggling.ogg", OGA + "cheers-0/cheers_1.ogg"


def line(bars: list, start: float = 0.0, vel: int = 78, hold: float = 0.95) -> list:
    """Notes one after another from a list of (pitch or None, beats)."""
    out, t = [], start
    for bar in bars:
        for i, (p, d) in enumerate(bar):
            if p:
                out.append({"t": round(t, 4), "p": p, "hold": round(d * hold, 3), "vel": vel + (6 if i == 0 else 0)})
            t += d
    return out


def write(cue: str, bpm: float, beats: float, parts: list, **more) -> None:
    score = {"out": "assets/audio/street/%s.wav" % cue, "length": beats * 60.0 / bpm, "bpm": bpm, "loop": True, "mono": True, "rms_db": -22.0,
             "reverb": {"rt60": 1.1, "mix": 0.10}, "parts": parts, **more}
    (MUSIC / (cue + ".score.json")).write_text(json.dumps(score, indent=1), encoding="utf-8", newline="\n")


def lute() -> None:
    a = [[("D4", 1), ("F4", .5), ("E4", .5), ("D4", 1)], [("C4", 1), ("D4", .5), ("C4", .5), ("A3", 1)], [("D4", 1), ("E4", .5), ("F4", .5), ("G4", 1)], [("A4", 2), ("G4", .5), ("F4", .5)]]
    b = [[("E4", 1), ("F4", .5), ("E4", .5), ("D4", 1)], [("C4", 1), ("E4", .5), ("D4", .5), ("C4", 1)], [("D4", 1), ("A3", .5), ("C4", .5), ("B3", 1)], [("D4", 3)]]
    c = [[("A4", 1), ("G4", .5), ("A4", .5), ("C5", 1)], [("A4", 1), ("G4", .5), ("F4", .5), ("E4", 1)], [("F4", 1), ("E4", .5), ("D4", .5), ("C4", 1)], [("E4", 2), ("D4", .5), ("C4", .5)]]
    d = [[("D4", 1), ("E4", .5), ("F4", .5), ("G4", 1)], [("A4", 1), ("G4", .5), ("F4", .5), ("E4", 1)], [("D4", 1), ("C4", .5), ("E4", .5), ("D4", .5), ("C4", .5)], [("D4", 3)]]
    roots = ["D3 A3 F3", "A2 E3 C3", "G2 D3 B2", "A2 E3 A3", "C3 G3 E3", "C3 G3 E3", "G2 D3 G3", "D3 A3 D3", "A2 E3 A3", "F2 C3 A3", "F2 C3 F3", "A2 E3 C3", "G2 D3 B2", "F2 C3 A3", "C3 G3 E3", "D3 A3 D3"]
    low = []
    for i, r in enumerate(roots):
        for k, p in enumerate(r.split()):
            low.append({"t": 3 * i + k, "p": p, "hold": 1.4, "vel": 66 if k == 0 else 50})
    write("street_lute", 104, 48, [{"instrument": "lute", "level_db": -18, "pan": 0.0, "notes": line(a + b + c + d)}, {"instrument": "lute", "level_db": -23, "pan": 0.0, "notes": low}])


def six(s: str) -> list:
    """A bar of six quick notes; a dot holds the one before it."""
    out = []
    for p in s.split():
        if p == ".":
            out[-1] = (out[-1][0], out[-1][1] + .5)
        else:
            out.append((p, .5))
    return out


def fiddle() -> None:
    a = ["G4 B4 D5 G5 D5 B4", "A4 B4 C5 D5 B4 G4", "F4 A4 C5 F5 C5 A4", "G4 B4 D5 G4 . .", "G4 B4 D5 G5 D5 B4", "A4 B4 C5 D5 . B4", "C5 B4 A4 F4 A4 F4", "G4 . . G4 . ."]
    b = ["D5 . E5 D5 B4 G4", "C5 . D5 C5 A4 F4", "B4 C5 D5 E5 D5 C5", "B4 . G4 A4 . D4", "D5 . E5 D5 B4 G4", "C5 . D5 C5 A4 F4", "B4 A4 G4 A4 F4 D4", "G4 . . G4 . ."]
    tune = line([six(x) for x in a + b], hold=0.8, vel=82)
    drone = [{"t": 3 * i + k, "p": p, "hold": 1.2, "vel": 50} for i, p in enumerate(["G3", "D4", "F3", "G3", "G3", "D4", "F3", "G3"] * 2) for k in (0, 1.5)]
    write("street_fiddle", 174, 48, [{"instrument": "fiddle", "level_db": -18, "pan": 0.0, "notes": tune}, {"instrument": "fiddle", "level_db": -27, "pan": 0.0, "notes": drone}])


def drum() -> None:
    low, high, ring = [], [], []
    for i in range(16):
        full = i % 4 == 3
        for k, v in ((0, 96), (1.5, 74)) + (((2.5, 62),) if i % 2 else ()):
            low.append({"t": 3 * i + k, "hold": 0.4, "vel": v})
        for k in (1.0, 2.0, 2.5) if not full else (0.5, 1.0, 1.5, 2.0, 2.25, 2.5, 2.75):
            high.append({"t": 3 * i + k, "hold": 0.2, "vel": 58 + (14 if full and k > 1.9 else 0)})
        for k in (0.5, 1.0, 2.0, 2.5):
            ring.append({"t": 3 * i + k, "hold": 0.2, "vel": 54 if k != 1.0 else 70})
    write("street_drum", 168, 48, [{"instrument": "frame_drum", "level_db": -18, "notes": low}, {"instrument": "drum_rim", "level_db": -25, "notes": high},
                                   {"instrument": "jingles", "level_db": -27, "notes": ring}])


def people_and_animals() -> None:
    honks = [(8.85, 10.6), (16.25, 16.95), (25.95, 26.6), (39.55, 40.3)]
    for i, (a, b) in enumerate(honks):
        shot(f"street/goose_honk_{i + 1}", b - a + 0.3, [L(GEESE, 0.0, (a, b), p=(0, -1, 1, 0)[i], hp=320, lp=5600, fi=15, fo=160)], (0.8, 0.10))
    bleats = [(0.25, 0.75), (1.45, 2.05), (2.85, 3.5), (4.1, 5.5), (38.6, 40.0)]
    for i, (a, b) in enumerate(bleats):
        shot(f"street/goat_bleat_{i + 1}", b - a + 0.3, [L(GOATS, 0.0, (a, b), p=(0, 1, -1, 0, -2)[i], hp=260, lp=5200, fi=15, fo=150)], (0.8, 0.10))
    for i, (a, b) in enumerate(((5.35, 6.5), (8.05, 9.65), (10.35, 11.55), (14.45, 15.45))):
        shot(f"street/raven_caw_{i + 1}", b - a + 0.4, [L(RAVEN, 0.0, (a, b), p=(0, -1, 0, 1)[i], hp=350, lp=5200, fi=20, fo=200)], (1.3, 0.16))
    for i, (a, b) in enumerate(((1.7, 2.75), (3.9, 4.95), (6.3, 7.15))):
        shot(f"street/dove_coo_{i + 1}", b - a + 0.3, [L(DOVE, 0.0, (a, b), p=(0, -0.7, 0.6)[i], hp=220, lp=2600, fi=60, fo=200)], (0.7, 0.08))
    for i, n in enumerate(("80-cc0-creature-sfx/80-CC0-creature-SFX_0/grunt_03.ogg", "80-cc0-creature-sfx/80-CC0-creature-SFX_0/grunt_05.ogg", "80-cc0-creature-sfx/80-CC0-creature-SFX_0/snore.ogg",
                           "80-cc0-creture-sfx-2/80-CC0-creature-sfx-2/snore_02.ogg")):
        shot(f"street/pig_grunt_{i + 1}", 0.9, [L(OGA + n, 0.0, p=(3, 4, 2, 3)[i], hp=140, lp=3200, fi=5, fo=120), L(OGA + n, 0.32, p=(5, 2, 4, 1)[i], g=-5, hp=160, lp=2800, fi=5, fo=150)], (0.4, 0.05))
    for i, a in enumerate((2.9, 5.6)):
        # Wings alone: the ducks' rise without the water under it.
        shot(f"street/pigeon_flush_{i + 1}", 1.5, [L(DUCKS, 0.0, (a, a + 1.3), p=(3, 5)[i], hp=900, lp=7500, fi=10, fo=600), L(DUCKS, 0.07, (a + 0.1, a + 1.2), p=(6, 3)[i], g=-5, hp=1200, lp=8000, fi=10, fo=500)], (0.7, 0.08))
    for i, layers in enumerate(([L(GIGGLE, 0.0, (0.45, 1.6), hp=300, lp=6500, fi=15, fo=350)], [L(KIDS, 0.0, (18.55, 20.0), hp=300, lp=6000, fi=40, fo=300)],
                                [L(KIDS, 0.0, (22.85, 24.3), hp=300, lp=6000, fi=40, fo=350)], [L(GIRL, 0.0, (0.3, 1.2), p=1.5, hp=300, lp=6500, fi=15, fo=250)])):
        shot(f"street/kids_play_{i + 1}", 1.7, layers, (0.7, 0.10))
    for i in range(2):
        shot(f"street/street_cheer_{i + 1}", 2.3, [L(CHEER, 0.0, p=(0, -1.5)[i], hp=220, lp=5200, fi=60, fo=500), L(CHEER, 0.12, p=(2, 1)[i], g=-7, hp=260, lp=5000, fi=80, fo=500)], (0.8, 0.10))


def main() -> None:
    for make in (lute, fiddle, drum):
        make()
    rp.RECIPES.clear()
    people_and_animals()
    for path, recipe in rp.RECIPES.items():
        dest = lt.OUT / (path + ".json")
        dest.parent.mkdir(parents=True, exist_ok=True)
        layers = recipe.pop("layers")
        dest.write_text(json.dumps(recipe)[:-1] + ', "layers": [\n' + ",\n".join("  " + json.dumps(x) for x in layers) + "\n]}\n", encoding="utf-8", newline="\n")
    print("wrote", len(rp.RECIPES), "recipes")


if __name__ == "__main__":
    main()
