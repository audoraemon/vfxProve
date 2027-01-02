"""The sounds of Veil's powers (docs/superpowers/specs/2027-01-02-veil-power-sounds.md): writes their foley recipes.

    python tools/audio/veil_powers.py            # write every recipe, then build with tools/audio/foley.py <cue> ...
    python tools/audio/veil_powers.py --list     # the cue files it writes, one per line
    python tools/audio/veil_powers.py --check    # measure the built files against the design's bar, exit 1 if one is under it

The dark eats sound. Where a shadow falls nothing rings: what is left is what is close, heavy cloth, a slow breath, cold air along the stones, and under the two
great powers deep earth. Breath goes in and does not come out, so most things here swell and are cut off. The voices (tools/audio/veil_scores.py) hum with closed
mouths. Every other source is a CC0 or public domain recording. A cue keeps the loudness it had ("lufs").
"""
from __future__ import annotations

import json
import sys

import passage_powers as pp
import real_powers as rp
from holy_powers import DROP, STICK, TIMBER, WINDY
from passage_powers import LINEN, shake
from real_powers import BREAKS, BREATH, CANNON, CAVE, CHUNKY, CLOTH, DOOR, DYNAMITE, FALLS, L, OGA, OUT, RENDER, SAND, STAFF, WALL, WM, cue, rubble

USC = "lib:usc/"
F2, F3, F5, GT = USC + "Red_Library_Foley_Props_2/", USC + "Red_Library_Foley_Props_3/", USC + "Red_Library_Foley_Props_5/", USC + "GOLD_TAPE_"
# ------------------------------------------------------------------------------------------------ the palette
# Heavy cloth: moved about in a room, shaken (single flaps: start, seconds), rustled without a stop from 7 to 17 s, and held in a wind.
MOVED, MOVED2, RUSTLE = F2 + "R18-13-Heavy Clothing Movement in Room.flac", F2 + "R18-14-Heavy Clothing Movement in Room.flac", F2 + "R21-42-Heavy Fabric Rustling.flac"
SHAKEN, FLUTTER = F3 + "R26-10-Shaking Heavy Cloth.flac", F5 + "R27-32-Heavy Cloth Fluttering or Torch.flac"
FLAPS = [(6.02, 0.30), (86.82, 0.32), (4.88, 0.32), (0.54, 0.34), (68.62, 0.32), (87.78, 0.30), (13.54, 0.36), (25.72, 0.54)]
SWEEPS = [(29.58, 2.32), (80.36, 2.14), (35.48, 2.02), (43.12, 3.78), (82.76, 2.78)]
# Breath: a man's, close by (start, seconds); a woman's; a monster's with its heart. (The diver of GOLD TAPE 39 whistles at 1.6 kHz: not used.)
MAN, OUTS = WM + "Breathing_man/Breathing_man.wav", [(8.00, 0.94), (14.42, 0.64), (20.20, 0.74), (5.04, 0.78), (11.32, 0.70), (17.26, 0.62)]
WOMAN, MONSTER = USC + "Red_Library_Voices_Women/R15-55-Woman Breathing.flac", USC + "SSE_Library_CREATURES/CREAMnstr_Monster breathing and heartbeat; mystery_CS_USC.flac"
# Wood that gives: great creaks, splinters, a tree's groan. Stone: a slide, a low muffled rumble, dirt that falls bit by bit.
CREAKS, SPLINTER, QUIETLY = F3 + "R22-45-Big Wood Creaks.flac", USC + "Red_Library_Creaks/R27-16-Wood Splinters and Creaks.flac", GT + "27_Creaks/G27-12-Quiet Wooden Creak.flac"
TREE = USC + "SSE_Library_CREATURES/CREAMisc-TREE_Giant tree groans_CS_USC.flac"
SLIDE, MUFFLED = GT + "43_Seismic_Effects/G43-03-Light Rockslide.flac", GT + "43_Seismic_Effects/G43-09-Low Muffled Rumble.flac"
DIRT, CRUMBS = USC + "SSE_Library_DIRT_SAND/DIRTMvmt_Falling rock & dirt debris_CS_USC.flac", [(5.92, 1.04), (20.0, 0.44), (2.18, 1.32), (19.18, 0.58), (24.76, 0.36), (10.78, 0.38), (20.66, 0.68), (0.76, 0.82)]
# The deep: a slow bubbling, an elephant slowed down until it is no animal any more, great wings, the two dark drones, two winds.
LAVA, BEAST = USC + "SSE_Library_GEOTHERMAL/GEOLava_Scifi lava bubbling_CS_USC.flac", USC + "SSE_Library_CREATURES/CREAMnstr_Elephant grunt and squeal slowed down to_CS_USC.flac"
WINGS = USC + "SSE_Library_CREATURES/CREAAvian_Giant fantasy bird wings flapping_CS_USC.flac"
DRONE, GATHER = USC + "SSE_Library_DESIGNED/DSGNRmbl_Background ominous rumble; loopable_CS_USC.flac", USC + "SSE_Library_DESIGNED/DSGNRmbl_Low and ominous sound; gathering storm; Paramount_CS_USC.flac"
MOANING, LOWWIND = GT + "55_56_Weather-Wind/G55-12-Moaning Whistle Wind.flac", GT + "55_56_Weather-Wind/G56-25-Low Wind.flac"
SNORE = OGA + "80-cc0-creture-sfx-2/80-CC0-creature-sfx-2/snore_02.ogg"
VEIL, QUIET = "ability/veil/", "ability/quiet/"

rp.HITS.update({"v_swallow_take": (0.16, 0.8, -5)})
rp.AIR.update({"v_swallow_take": 3})
## The cues whose blow comes later than their start, where the picture strikes: seconds.
AT = {"q_doom": 0.40, "q_blight": 0.74, "v_slumber": 0.6, "v_cloak": 0.5, "q_unseen": 0.7, "v_dreamless": 0.8, "v_dread": 0.8, "v_shadowplay": 1.0, "v_swallow": 0.5, "v_swallow_heave": 1.36}
## Those of them that lead up to another cue's blow: they come to full there and get out of its way.
YIELDS = {"q_doom", "q_blight", "v_swallow_heave"}


def stand(path: str, recipe: dict) -> None:
    name = path.rsplit("/", 1)[1].rstrip("0123456789").rstrip("_")
    at = AT.get(name)
    if name in YIELDS:
        recipe["env"] = [[0, -20], [at * 0.5, -10], [at - 0.06, 0], [at, 0], [at + 0.1, -14], [at + 0.7, -20]]
    elif at is not None:
        recipe["env"] = [[0, -12], [at * 0.6, -8], [at - 0.03, -6], [at, 0], [at + 0.08, 0], [at + 0.4, -5], [at + 2.5, -8]]


def S(src: str, at: float, a: float, secs: float, p: float = 0.0, g: float = 0.0, **more) -> dict:
    """`secs` seconds as heard of `src`, from `a` on, pitched `p`."""
    return L(src, at, (a, a + secs * 2 ** (p / 12.0)), p=p, g=g, **more)


def drawn_in(at: float, secs: float, take: int, p: float = 0.0, g: float = 0.0, lp: float = 3200) -> list:
    """A breath that goes in over `secs` and is cut off: a breath out, turned round."""
    a, most = OUTS[take % 6]
    long = min(secs, most * 2 ** (-p / 12.0))
    return [S(MAN, at + secs - long, a, long, p, g, hp=130, lp=lp, fi=long * 450, fo=12, reverse=True), S(BREATH, at, 0.2, secs, p - 2, g - 4, hp=120, lp=lp, fi=secs * 600, fo=15, reverse=True)]


def let_out(at: float, secs: float, take: int, p: float = -3.0, g: float = 0.0, lp: float = 2200) -> list:
    """A long breath out, close by."""
    a, most = OUTS[take % 6]
    return [S(MAN, at, a, min(secs, most * 2 ** (-p / 12.0)), p, g, hp=100, lp=lp, fi=60, fo=400), S(BREATH, at + 0.1, 0.3, secs, p - 1, g - 4, hp=120, lp=lp, fi=secs * 200, fo=secs * 550),
            S(WINDY, at, [0.2, 5.2, 12.2][take % 3], secs, p - 1, g - 7, hp=120, lp=lp, fi=secs * 200, fo=secs * 500)]


def flap(at: float, take: int, p: float = -5.0, g: float = 0.0, lp: float = 3500, **more) -> dict:
    """One fall of a heavy cloth."""
    a, secs = FLAPS[take % 8]
    return L(SHAKEN, at, (a, a + secs), p=p, g=g, hp=more.pop("hp", 45), lp=lp, fi=2, fo=140, **more)


def sweep(at: float, secs: float, take: int, p: float = -3.0, g: float = 0.0, lp: float = 4000, **more) -> dict:
    """Heavy cloth in movement for `secs`."""
    a, most = SWEEPS[take % 5]
    return S(SHAKEN, at, a, min(secs, most * 2 ** (-p / 12.0)), p, g, hp=more.pop("hp", 70), lp=lp, fi=more.pop("fi", 60), fo=more.pop("fo", 250), **more)


def cold(at: float, secs: float, take: int, g: float = 0.0, p: float = -3.0, lp: float = 1400, env: list | None = None, fi: float = 400, fo: float = 800) -> list:
    """Cold air along the stones."""
    more = {"env": env} if env else {}
    return [S(MOANING, at, 2.5 + (take * 7.3) % 12, secs, p, g, hp=70, lp=lp * 0.6, fi=fi, fo=fo, **more), S(LOWWIND, at, 11 + (take * 5.1) % 9, secs, p, g - 4, hp=160, lp=lp, fi=fi, fo=fo, **more)]


def air(at: float, secs: float, a: float, g: float = 0.0, p: float = -3.0, lp: float = 4200, fi: float = 1000, fo: float = 1000, gust: float = 0.11) -> dict:
    """The upper part of cold air alone, close by, in gusts: what keeps a dark sound clear."""
    return S(LOWWIND, at, a, secs, p, g, hp=750, lp=lp, fi=fi, fo=fo, wobble=[gust, 7])


def earth(at: float, secs: float, take: int, g: float = 0.0, p: float = 2.0, lp: float = 300, **more) -> dict:
    """The deep ground, far under."""
    return S(MUFFLED, at, 28 + (take * 23) % 70, secs, p, g, hp=more.pop("hp", 52), lp=lp, fi=more.pop("fi", 300), fo=more.pop("fo", 800), **more)


def crumbs(at: float, count: int, spread: float, take: int, g: float = -12.0, p: float = -2.0, lp: float = 6000) -> list:
    """Bits of plaster, earth or mortar that run down a wall."""
    return [L(DIRT, at + spread * (k / max(1, count)) ** 0.8, (CRUMBS[(take * 3 + k) % 8][0], sum(CRUMBS[(take * 3 + k) % 8])), p=p - (k * 2 + take) % 4, g=g - k, hp=220, lp=lp, fi=2, fo=160) for k in range(count)]


# ------------------------------------------------------------------------------------------------ the powers
def doom() -> None:
    for i in range(3):
        # A thread of smoke is drawn down into someone: the breath goes in, and is not let out.
        cue(QUIET + f"q_doom_{i + 1}", 1.2, -17.5, [*drawn_in(0.0, 0.41, i * 2, p=1 - i, g=0), S(RUSTLE, 0.0, 8.0 + i * 2, 0.42, -2, -9, hp=300, lp=5000, fi=200, fo=15),
            earth(0.0, 0.5, i, -7, fi=250, fo=40), S(WOMAN, 0.06, [2.76, 5.80, 10.18][i], 0.34, -1, -7, hp=300, lp=5000, fi=90, fo=12, reverse=True)], room=(0.9, 0.08))
    for i in range(4):
        # Nothing but the fall: a body in its clothes, soft, and a last cold in the street.
        cue(QUIET + f"q_doom_hit_{i + 1}", 0.9, -17.6, [flap(0.0, i, p=-6 - i % 2, g=0), L(MOVED2, 0.0, [(0.72, 0.94), (5.42, 5.64), (16.72, 16.92), (0.72, 0.94)][i], p=[-4, -5, -3, -7][i], g=-1, hp=50, lp=2600, fi=2, fo=90),
            S(CANNON, 0.0, 0.0, 0.5, -2, -5, lp=260, hp=45, fi=2, fo=350), L(MOVED2, 0.13, (10.80, 11.5), p=-3 + i % 3, g=-9, hp=200, lp=3500, fi=20, fo=250), *cold(0.05, 0.8, i, g=-11, fi=100, fo=500)], room=(0.9, 0.08))


def blight() -> None:
    groan = [(47.58, 1.0), (85.2, 1.0), (54.58, 1.0)]
    for i in range(3):
        # Damp climbs the wall: the timber in it groans, slower than it should, and grains run off.
        cue(QUIET + f"q_blight_{i + 1}", 1.6, -17.5, [S(CREAKS, 0.0, groan[i][0], 0.82, -4 - i, 0, hp=70, lp=3000, fi=120, fo=40), S(LAVA, 0.05, [2.0, 7.0, 21.0][i], 0.7, 2, -9, hp=90, lp=1400, fi=250, fo=40),
            S(STICK, 0.1, 5 + i * 5, 0.66, -3, -16, hp=900, lp=6500, fi=300, fo=40), *crumbs(0.3, 3, 0.5, i, g=-12), earth(0.0, 0.85, i, -7, fi=350, fo=60)], room=(1.1, 0.1))
    beam = [(21.18, 0.8), (24.04, 0.9), (15.74, 0.8), (49.0, 0.7)]
    for i in range(4):
        # A beam gives inside the wall: one dull crack with the wall round it, and plaster that comes away.
        cue(QUIET + f"q_blight_hit_{i + 1}", 1.5, -18.3, [S(SPLINTER, 0.0, beam[i][0], beam[i][1], -5 - i % 2, 0, hp=60, lp=2600, fi=3, fo=300), L(TIMBER[i % 2], 0.0, p=-7 - i, g=-5, hp=50, lp=1800, fo=350),
            S(CANNON, 0.0, 0.0, 0.5, -1, -8, hp=45, lp=300, fi=2, fo=350), *crumbs(0.12, 5, 0.8, i, g=-9), S(CREAKS, 0.25, [41.6, 48.4, 86.0, 55.2][i], 1.0, -6, -9, hp=70, lp=1600, fi=150, fo=500)], room=(1.2, 0.12))
    for i in range(3):
        # A person: a shiver in the clothes, a breath that catches, and catches again.
        cue(VEIL + f"q_blight_ill_{i + 1}", 1.8, -20.2, [L(MOVED2, 0.0, [(10.80, 11.58), (15.72, 16.4), (8.52, 8.94)][i], p=-1, g=-3, hp=200, lp=5000, fi=10, fo=160), *drawn_in(0.1, 0.32, i + 1, p=2, g=-1, lp=4200),
            *drawn_in(0.52, 0.24, i + 3, p=3, g=-4, lp=4200), *let_out(0.84, 0.9, i, p=-1, g=-4), L(OGA + f"80-cc0-creature-sfx/80-CC0-creature-SFX_0/cough_0{i + 1}.ogg", 0.8, p=-3, g=-10, hp=150, lp=1800, fo=150)], room=(0.9, 0.08))


def fizzle() -> None:
    for i in range(3):
        # Nobody there: cloth that comes down on empty ground, and grit that settles.
        cue(VEIL + f"veil_fizzle_{i + 1}", 0.9, -17.9, [flap(0.0, i + 3, p=-2, g=-1, lp=4500), S(SAND, 0.02, 0.1, 0.5, -4, -11, hp=500, lp=5000, fi=30, fo=300), L(MOVED, 0.05, [(25.5, 26.0), (16.0, 16.5), (12.0, 12.5)][i], p=-4, g=-8, hp=120, lp=3000, fi=10, fo=250)], room=(0.9, 0.08))


def slumber() -> None:
    for i in range(3):
        # Two lids of heavy cloth come down from either side and meet; then somebody breathes out, for a long time.
        cue(VEIL + f"v_slumber_{i + 1}", 2.8, -19.5, [sweep(0.0, 0.62, i, p=-4, g=-5, fi=200, fo=60), S(RUSTLE, 0.0, 12.0 + i, 0.6, -5, -7, hp=90, lp=2200, fi=250, fo=40),
            flap(0.6, i + 1, p=-8, g=-2, lp=1800), S(WINGS, 0.57, [0.3, 1.3, 0.3][i], 0.5, -2 - i, -3, hp=55, lp=900, fi=8, fo=250), *let_out(0.9, 1.8, i, p=-4, g=-5, lp=1700), *cold(0.5, 2.2, i, g=-13)], room=(1.6, 0.14))
    # Those who sleep, near and far off: two breaths that do not keep time, cloth that is turned in, somebody who snores a street away.
    near = [(OUTS[(k * 2) % 6], 0.6 + 3.3 * k + 0.25 * (k % 2)) for k in range(6)]
    cue(VEIL + "v_slumber_hold", 20.0, -28.0, [
        *[S(MAN, at, a, most * 1.3, -4.5 - k % 2, -1 - k % 3, hp=80, lp=1100, fi=150, fo=600) for k, ((a, most), at) in enumerate(near)], *[S(MAN, at - 1.3, OUTS[(k * 2 + 3) % 6][0], 0.8, -3, -9, hp=140, lp=1500, fi=450, fo=150, reverse=True) for k, (_, at) in enumerate(near[1:])],
        *[S(BREATH, 2.1 + 4.1 * k, 0.2, 2.0, -7, -7, hp=90, lp=1100, fi=700, fo=900) for k in range(4)], *[L(SNORE, 4.9 + 6.7 * k, p=-4 - k, g=-13, hp=90, lp=900, fi=120, fo=250) for k in range(3)],
        S(MOVED, 6.9, 12.0, 1.2, -4, -15, hp=150, lp=2200, fi=200, fo=500), S(MOVED, 15.8, 28.0, 1.0, -5, -16, hp=150, lp=2000, fi=200, fo=500), *cold(3.0, 21.7, 0, g=-11, p=-4, lp=800, fi=1000, fo=1000)], room=(1.4, 0.14), loop=True)


def cloak() -> None:
    for i in range(3):
        # Strips of cloth whip up, go round, and are pulled shut.
        cue(VEIL + f"v_cloak_{i + 1}", 2.0, -21.1, [flap(0.02, i + 2, p=-1, g=-7), flap(0.18, i + 5, p=0, g=-6), flap(0.33, i, p=-2, g=-5), S(RUSTLE, 0.0, 10.0 + i, 0.52, 0, -6, hp=150, lp=5500, fi=150, fo=30),
            flap(0.49, i + 4, p=-6, g=0, lp=2600), L(CLOTH, 0.49, p=-3, g=-4, hp=90, lp=3500, fo=250), S(MOVED, 0.7, [12.0, 16.0, 25.4][i], 1.0, -4, -10, hp=120, lp=2400, fi=60, fo=600), *cold(0.45, 1.5, i, g=-12)], room=(1.0, 0.1))
        # Its time is up: it lets go at the shoulder and drops in folds.
        cue(VEIL + f"v_cloak_off_{i + 1}", 1.5, -24.0, [sweep(0.0, 0.8, i + 1, p=-4, g=-3, fi=40, fo=250), flap(0.42, i + 6, p=-7, g=0, lp=2200), flap(0.66, i + 3, p=-8, g=-5, lp=1500), S(MOVED, 0.75, [28.0, 30.0, 20.0][i], 0.6, -3, -11, hp=150, lp=2600, fi=40, fo=350)], room=(1.0, 0.1))


def unseen() -> None:
    for i in range(3):
        # A gauze as wide as the square is thrown out over the roofs, billows, and lies down on them.
        cue(QUIET + f"q_unseen_{i + 1}", 2.6, -18.0, [S(LINEN, 0.0, 1.0 + i * 3, 0.9, -4, -7, hp=90, lp=3500, fi=120, fo=200), sweep(0.0, 0.75, i + 3, p=-5, g=-2, fi=90, fo=120), S(WINGS, 0.1, [0.3, 1.6, 2.6][i], 0.8, -5, -10, hp=50, lp=700, fi=300, fo=250),
            S(RUSTLE, 0.66, 8.0 + i * 1.6, 1.3, -6, -4, hp=70, lp=2000, fi=30, fo=900), flap(0.69, i + 1, p=-9, g=2, lp=1500), *cold(0.5, 2.0, i, g=-9), *drawn_in(0.15, 0.55, i, p=-4, g=-9, lp=1800)], room=(1.8, 0.16))
        # It is drawn off again, and there is air.
        cue(QUIET + f"q_unseen_off_{i + 1}", 2.4, -21.5, [S(RUSTLE, 0.0, 12.5 - i, 1.1, -4, -1, hp=90, lp=3000, fi=350, fo=300), sweep(0.3, 1.0, i, p=-3, g=-4, fi=250, fo=300), *let_out(0.9, 1.4, i, p=1, g=-3, lp=5000), S(LOWWIND, 0.8, 14 + i * 4, 1.6, 4, -8, hp=300, lp=6000, fi=500, fo=800)], room=(1.8, 0.16))
    # Under it: air that does not move, and now and then the cloth, which does.
    cue(QUIET + "q_unseen_hold", 20.0, -27.5, [
        *cold(0.0, 21.7, 2, g=0, p=-7, lp=2400, fi=1000, fo=1000), *cold(9.0, 21.7, 0, g=-3, p=-8, lp=2000, fi=1000, fo=1000), *[S(FLUTTER, 1.4 + 4.6 * k, 1.5 + 5 * k, 2.6, -8, -6 - k % 2 * 2, hp=60, lp=2600, fi=1100, fo=1200) for k in range(4)],
        *[S(MOVED, 3.3 + 5.9 * k, [0.5, 14.0, 29.0][k], 1.3, -6, -9, hp=150, lp=3200, fi=300, fo=600) for k in range(3)], air(6.0, 21.7, 13.0, g=-6, p=-5), earth(5.0, 21.7, 1, -10, p=0, fi=1000, fo=1000)], room=(2.2, 0.2), loop=True)


def dreamless() -> None:
    for i in range(3):
        # Someone sits down against the wall and a thread is drawn out of their breath, finer and finer.
        cue(VEIL + f"v_dreamless_{i + 1}", 2.8, -20.5, [*let_out(0.0, 0.8, i + 2, p=-1, g=-4, lp=2600), S(RUSTLE, 0.2, 9.0 + i, 0.7, 3, -12, hp=700, lp=7000, fi=300, fo=60), flap(0.79, i + 5, p=-5, g=-2, lp=2400),
            L(MOVED2, 0.77, [(5.42, 5.64), (0.72, 0.94), (16.72, 16.92)][i], p=-3, g=-2, hp=55, lp=2000, fi=2, fo=120), *drawn_in(1.05, 1.0, i, p=-1, g=-5, lp=2600), *cold(0.6, 2.1, i + 1, g=-12)], room=(1.3, 0.12))
        # The breath that fails: in, and a little way out, and the cloth settles.
        cue(VEIL + f"v_dreamless_end_{i + 1}", 2.4, -23.5, [*drawn_in(0.0, 0.7, i + 4, p=-2, g=-2, lp=2400), *let_out(0.86, 1.1, i + 1, p=-5, g=0, lp=1500), S(MOVED, 1.1, [20.2, 33.4, 22.0][i], 0.9, -6, -8, hp=90, lp=1500, fi=150, fo=500)], room=(1.3, 0.12))


def dread() -> None:
    for i in range(3):
        # A wall of it stands up out of the joints of the paving: earth, and a great weight of cloth.
        cue(VEIL + f"v_dread_{i + 1}", 2.8, -20.4, [earth(0.0, 2.2, i, 0, p=3, lp=420, fi=450), S(FLUTTER, 0.0, 4.0 + i * 5, 1.6, -7, -4, hp=60, lp=1100, fi=600, fo=700), sweep(0.1, 0.8, i + 2, p=-7, g=-7, fi=500, fo=150),
            S(WINGS, 0.72, [1.1, 2.2, 0.3][i], 0.9, -6, 0, hp=50, lp=700, fi=12, fo=500), flap(0.79, i, p=-10, g=-2, lp=1500), S(MONSTER, 0.9, [6.3, 10.4, 15.6][i], 1.8, -1, -4, hp=55, lp=600, fi=200, fo=900), *crumbs(0.15, 3, 0.6, i, g=-17)], room=(1.6, 0.14))
        # It sinks back where it came from.
        cue(VEIL + f"v_dread_sink_{i + 1}", 1.9, -23.5, [sweep(0.0, 1.0, i, p=-8, g=-1, fi=60, fo=500), earth(0.0, 1.5, i + 1, -2, p=1, fi=60, fo=1100), *let_out(0.2, 1.3, i, p=-7, g=-4, lp=1200), *crumbs(0.5, 3, 0.6, i + 2, g=-16)], room=(1.6, 0.14))
    # As long as it stands it breathes, and something in it has a heart.
    cue(VEIL + "v_dread_hold", 21.0, -27.5, [
        S(MONSTER, 0.0, 0.5, 22.7, 0, 0, hp=55, lp=2200, fi=1000, fo=1000), air(3.0, 22.7, 12.0, g=-18, p=-6, lp=3200, gust=0.19), S(FLUTTER, 7.0, 1.0, 22.7, -8, -6, hp=60, lp=2000, fi=1000, fo=1000, wobble=[0.19, 5]), *[S(QUIETLY, t, a, 1.6, -5, -7, hp=80, lp=3200, fi=200, fo=600) for t, a in ((4.3, 23.6), (12.1, 32.4), (17.9, 58.4))]], room=(1.8, 0.16), loop=True)


def shadowplay() -> None:
    for i in range(3):
        # Shadows come off the stones one after another, wet and heavy, and stand.
        peel = [S(RUSTLE, 0.08 + 0.17 * k, 7.5 + (i * 3 + k * 1.9) % 8, 0.3, -3 - k % 3, -8 + k, hp=130, lp=3600, fi=110, fo=25) for k in range(5)]
        cue(VEIL + f"v_shadowplay_{i + 1}", 2.9, -19.2, [*peel, S(LAVA, 0.0, [44.0, 2.0, 21.0][i], 1.0, 1, -10, hp=80, lp=900, fi=500, fo=60), *drawn_in(0.15, 0.84, i + 1, p=-3, g=-5, lp=2200), flap(0.99, i + 3, p=-7, g=-1, lp=2400), flap(1.1, i, p=-9, g=-9, lp=1800),
            S(WINGS, 0.96, [0.3, 1.3, 0.3][i], 0.6, -4 - i, -4, hp=50, lp=800, fi=10, fo=400), S(OGA + f"dialog-vocal-samples/whisper_{i + 1}.ogg", 1.25, 0.0, 1.3, -6, -15, hp=250, lp=1700, fi=250, fo=500, reverse=True), *cold(0.8, 2.0, i, g=-11)], room=(1.6, 0.16))
        # They lie down again, each in its own place.
        cue(VEIL + f"v_shadow_down_{i + 1}", 2.3, -23.0, [*[flap(0.1 + 0.27 * k, i + k * 2, p=-7 - k, g=-1 - 1.5 * k, lp=1900) for k in range(4)], S(RUSTLE, 0.0, 9.0 + i * 2, 1.5, -7, -4, hp=80, lp=1600, fi=150, fo=900), *let_out(0.7, 1.4, i + 1, p=-5, g=-8, lp=1300)], room=(1.6, 0.16))


def pale_eye() -> None:
    for i in range(3):
        # A lid that opens: something wet, and a ring so thin that one doubts it.
        cue(VEIL + f"v_pale_eye_{i + 1}", 1.0, -23.0, [S(OGA + f"40-cc0-water-splash-slime-sfx/water-splash-slime-sfx/bubble_0{i + 1}.ogg", 0.0, 0.0, 0.25, -5, -3, hp=150, lp=2600, fi=3, fo=120), *drawn_in(0.03, 0.26, i, p=3, g=-3, lp=4200),
            pp.bowl(0.12, ["D5", "E5", "A4"][i], 0, g=-11, secs=0.8, fi=120, hp=300, fo=500), flap(0.0, i + 6, p=-3, g=-7, lp=2200)], room=(1.2, 0.12))


def swallow() -> None:
    cue(VEIL + "v_swallow", 5.5, -15.9, [
        # The ground sighs: the paving sinks in the middle, the joints open, the air goes down.
        L(DOOR, 0.0, (0.13, 1.42), p=-6, g=-3, hp=45, lp=2200, fi=30, fo=300), shake(0.0, 2.8, 1, -2, lp=260, fi=200, fo=1100), S(BEAST, 0.35, 18.98, 3.8, -3, 0, hp=50, lp=1400, fi=120, fo=1700), S(CANNON, 0.49, 0.0, 1.2, -4, -1, hp=42, lp=500, fi=3, fo=700),
        L(BREAKS[0], 0.48, p=-6, g=-3, hp=50, lp=4500, fo=400), L(BREAKS[1], 0.3, p=-4, g=-7, hp=60, lp=5000, fo=300), *rubble(0.7, 7, 2.6, 0, g=-9, p=-5), *drawn_in(0.1, 0.9, 0, p=-7, g=-4, lp=1500), S(SLIDE, 0.6, 13.0, 3.2, -5, -9, hp=120, lp=4000, fi=300, fo=1700),
        earth(0.3, 5.0, 0, -3, fi=500, fo=2200), *cold(0.8, 4.5, 0, g=-9, p=-6, fi=900, fo=2000)], room=(3.0, 0.2), drive=1.5)
    # It pulls, slowly, for as long as it grows; stones go over the edge and are not heard to land.
    over = [L(FALLS[(k * 4) % 9], 0.8 + 1.42 * k + [0.0, 0.5, 0.2][k % 3], p=-5 - (k * 3) % 5, g=-13 - (k * 5) % 6, hp=70, lp=3500 - 180 * (k % 4), fi=2, fo=350) for k in range(13)]
    cue(VEIL + "v_swallow_loop", 20.0, -18.9, [
        earth(0.0, 21.7, 0, 0, p=3, lp=420, fi=1000, fo=1000), *[S(DRONE, 2.0 + 6.67 * k, 0.1, 8.4, -6, -5, hp=50, lp=500, fi=1000, fo=1000) for k in range(3)], S(SLIDE, 9.0, 8.5, 21.7, -4, -9, hp=130, lp=2800, fi=1000, fo=1000), *over, S(BEAST, 3.2, 24.72, 4.4, -6, -7, hp=50, lp=700, fi=1400, fo=1700, reverse=True), S(BEAST, 12.6, 30.82, 4.2, -7, -7, hp=50, lp=700, fi=1400, fo=1700, reverse=True),
        *cold(13.0, 21.7, 1, g=-6, p=-5, lp=1600, fi=1000, fo=1000)], room=(2.4, 0.16), loop=True)
    # The rim heaves up: everything goes in, quicker and quicker, and stops.
    cue(VEIL + "v_swallow_heave", 2.0, -17.3, [
        S(CAVE, 0.0, 0.2, 1.38, -4, 0, hp=55, lp=4500, fi=600, fo=15, reverse=True), *drawn_in(0.2, 1.16, 2, p=-5, g=0, lp=2600), S(BEAST, 0.0, 18.98, 1.36, 2, -2, hp=60, lp=2200, fi=500, fo=15, reverse=True), S(SLIDE, 0.0, 17.0, 1.38, 0, -6, hp=150, lp=6500, fi=700, fo=15), shake(0.0, 1.38, 2, -3, lp=300, fi=500, fo=20)], room=(1.0, 0.06))
    # It shuts, once. The blow is under the ground; then the ground comes down on it, and then there is nothing.
    cue(VEIL + "v_swallow_take", 5.0, -17.4, [
        L(DYNAMITE, 0.0, (1.626, 4.2), p=-3, g=2, lp=900, fi=1, fo=1400), L(CHUNKY, 0.0, p=-5, g=0, hp=45, lp=4200, fo=1500), L(WALL, 0.0, (1.71, 2.6), p=-3, g=0, hp=45, lp=7000, fi=1, fo=400), L(CANNON, 0.0, (0.0, 1.8), p=-6, g=0, hp=40, lp=700, fi=1, fo=900), L(BREAKS[2], 0.0, p=-2, g=-2, hp=60, fi=1, fo=350),
        L(DROP, 0.18, p=-4, g=-5, hp=45, lp=2600, fo=500), S(CAVE, 0.15, 0.3, 4.2, -5, -5, hp=60, lp=4200, fi=120, fo=2200), *rubble(0.5, 8, 2.8, 2, g=-12, p=-5), S(BEAST, 0.3, 30.82, 3.6, -5, -8, hp=45, lp=700, fi=400, fo=2000), earth(0.1, 4.8, 1, -5, fi=300, fo=2600)], room=(3.4, 0.2), drive=2)


def evernight() -> None:
    for i in range(3):
        # Night runs out over the town from where it was called; lamp after lamp is pinched out as it passes.
        lamps = [S(STAFF % (1 + (i * 3 + k) % 4), 0.35 + 0.36 * k + 0.07 * (k % 2), 0.05, 0.22, -2 - k % 3, -15 - 0.8 * k, hp=500, lp=6000, fi=4, fo=150) for k in range(7)]
        cue(VEIL + f"v_evernight_{i + 1}", 4.6, -21.1, [S(GATHER, 0.0, 2.5 + i * 2.5, 4.4, -4, 0, hp=50, lp=900, fi=700, fo=1700), S(RUSTLE, 0.0, 7.5 + i, 3.2, -8, -4, hp=60, lp=1500, fi=700, fo=1300), *cold(0.0, 4.4, i, g=-4, p=-4, env=[[0, -8], [1.4, 0], [3.0, 0], [4.4, -9]], lp=1700),
            *drawn_in(0.0, 1.1, i + 2, p=-6, g=-6, lp=1500), S(WINGS, 0.9, 0.2, 2.4, -9, -5, hp=48, lp=500, fi=500, fo=1000), *lamps, L(RENDER + f"voice_veil_{i + 1}.wav", 0.6, (0.0, 3.8), g=-9, hp=90, lp=1500, fi=500, fo=1200)], room=(3.0, 0.22))
        # The far torches that were lit against it go under.
        cue(VEIL + f"v_night_flare_{i + 1}", 2.2, -24.0, [*[S(STAFF % (1 + (i + k) % 4), 0.02 + 0.13 * k, 0.05, 0.4, -4 - k, -3 - k, hp=150, lp=3500, fi=4, fo=250) for k in range(3)], *drawn_in(0.1, 0.7, i, p=-4, g=-3, lp=2000), flap(0.8, i + 2, p=-9, g=-2, lp=1500), *cold(0.5, 1.6, i, g=-9)], room=(2.4, 0.2))
        # The night is drawn off, and the town has its air back.
        cue(VEIL + f"v_dawn_{i + 1}", 4.2, -23.2, [S(RUSTLE, 0.0, 8.0 + i, 2.4, -5, -3, hp=80, lp=2200, fi=900, fo=900), *let_out(0.5, 2.4, i, p=-2, g=-2, lp=4200), S(LOWWIND, 0.6, 20 + i * 5, 3.5, 3, -3, hp=220, lp=6000, fi=1500, fo=1400), *cold(0.0, 2.6, i, g=-5, p=-4, fi=500, fo=1500)], room=(2.6, 0.2))
    for i in range(5):
        # Someone is gone: a breath drawn into the dark, and the hum stops with it.
        cue(VEIL + f"v_night_take_{i + 1}", 1.5, -25.5, [*drawn_in(0.0, 0.5 + 0.05 * (i % 3), i, p=-2 - i % 3, g=0, lp=2600), flap(0.5, i + 1, p=-8, g=-5, lp=1500), L(RENDER + f"veil_gone_{1 + i % 4}.wav", 0.0, (0.0, 1.3), p=[0, 0, 0, 0, -2][i], g=-9, hp=100, lp=1300, fi=60, fo=300), S(MOVED, 0.1, [12.0, 16.2, 25.4, 20.2, 33.4][i], 0.5, -4, -8, hp=130, lp=2600, fi=100, fo=120)], room=(2.4, 0.22))
    # The held night, heard wherever one looks: they hum, the cold goes by, and far down something turns over.
    cue(VEIL + "v_evernight_loop", 27.0, -26.5, [
        L(RENDER + "veil_hum.wav", 0.0, (0.0, 27.0), g=-2, hp=70, lp=1100, fi=900, fo=900), *cold(21.0, 28.8, 0, g=-1, p=-5, lp=2800, fi=1100, fo=1100), *cold(10.0, 28.8, 1, g=-4, p=-6, lp=2400, fi=1100, fo=1100), air(14.0, 28.8, 11.0, g=-3, p=-4, fi=1100, fo=1100, gust=0.09), earth(5.0, 28.8, 1, -6, p=1, fi=1100, fo=1100),
        S(TREE, 5.5, 0.6, 5.0, -8, -15, hp=55, lp=600, fi=1400, fo=1800), S(BEAST, 18.0, 24.72, 4.5, -9, -15, hp=50, lp=450, fi=1500, fo=1800), *[S(FLUTTER, t, a, 2.4, -8, -8, hp=60, lp=2600, fi=900, fo=1100) for t, a in ((2.0, 3.0), (11.2, 12.0), (22.4, 20.0))]], room=(3.0, 0.24), loop=True)


def far() -> None:
    for i in range(3):
        cue(f"ability/echo/voice_veil_{i + 1}", 6.5, -20.0, [L(RENDER + f"voice_veil_{i + 1}.wav", 0.0, (0.0, 6.4), g=0, hp=50, lp=1500, fi=120, fo=1900)], room=(5.0, 0.35), stereo=True)


def main() -> None:
    rp.RECIPES.clear()
    for make in (doom, blight, fizzle, slumber, cloak, unseen, dreamless, dread, shadowplay, pale_eye, swallow, evernight, far):
        make()
    for path, recipe in rp.RECIPES.items():
        stand(path, recipe)
    if "--list" in sys.argv:
        print("\n".join(sorted(p.rsplit("/", 1)[1] for p in rp.RECIPES)))
        return
    if "--check" in sys.argv:
        pp.AT, pp.YIELDS = AT, YIELDS
        sys.exit(0 if pp.check() else 1)
    for path, recipe in rp.RECIPES.items():
        dest = OUT / (path + ".json")
        dest.parent.mkdir(parents=True, exist_ok=True)
        layers = recipe.pop("layers")
        dest.write_text(json.dumps(recipe)[:-1] + ', "layers": [\n' + ",\n".join("  " + json.dumps(x) for x in layers) + "\n]}\n", encoding="utf-8", newline="\n")
    print("wrote", len(rp.RECIPES), "recipes")


if __name__ == "__main__":
    main()
