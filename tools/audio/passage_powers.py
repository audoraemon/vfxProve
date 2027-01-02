"""The sounds of Passage's powers (docs/superpowers/specs/2027-01-02-passage-power-sounds.md): writes their foley recipes.

    python tools/audio/passage_powers.py            # write every recipe, then build with tools/audio/foley.py <cue> ...
    python tools/audio/passage_powers.py --list     # the cue files it writes, one per line
    python tools/audio/passage_powers.py --check    # measure the built files against the design's bar, exit 1 if one is under it

Passage opens the ground onto another place. So every power is heard in the same order: the paving gives way, the other side breathes through the hole, and
then what lives there comes: sky, water, fire, cold. Runes and glass ring as a singing bowl does, on D and A. The choir (tools/audio/passage_scores.py) sings
open fifths only. Every other source is a CC0 or public domain recording that the library already had. A cue keeps the loudness it had ("lufs").
"""
from __future__ import annotations

import json
import sys

import real_powers as rp
from holy_powers import BFH, BRONZE, CHAIN, CREAK, DROP, GRAVEL, GUST, ICE, IRONDOOR, METALS, RUMBLE, SHEETS, SPLINTERS, STEAM, STICK, TAP, TAPS, TIMBER, WINDY, WINCH, bronze, quake
from real_powers import (ARWEN, BLAST10, BLASTM, BOLT, BREAKS, BREATH, CANNON, CAVE, CHUNKY, CLOTH, CRACKLE, DOOR, DYNAMITE, FALLS, GALE, GLASS, HOWL, L, MOAN, OGA, OUT, RENDER, ROCK,
                         SAND, SHAKE, SHIP, SPLASH, STAFF, STONES, TH1, VOLCANO, WALL, WATER, WAVES, WIND1, WIND3, WM, WOODS, cue, rubble)

# ------------------------------------------------------------------------------------------------ the palette
# A singing bowl, D4 and a hair over it: one long ring, and ten strokes one by one.
BOWL, STRUCK = WM + "SingingBowl1.ogg", WM + "SingingBowl2.ogg"
STROKES = [2.49, 2.91, 3.41, 4.13, 4.70, 5.30, 5.85, 6.41, 7.04, 2.11]
TUNE = {"D2": -24.22, "D3": -12.22, "A3": -5.22, "D4": -0.22, "E4": 1.78, "G4": 4.78, "A4": 6.78, "B4": 8.78, "D5": 11.78, "E5": 13.78, "A5": 18.78}
ICES = [OGA + f"ice-breakingshattering/IceShatters_0/IceShatters/LedasLuzta{n}.ogg" for n in ("33", "4", "5", "")]
FROST = OGA + "ice-spells/icespells/coldsnap.wav"
SWOOP = [OGA + f"wind-hit-time-morph/qubodup-timehitwind/qubodup-{n}.wav" for n in ("megaswosh1", "megaswosh2", "slomo1")]
FLAME = OGA + "catching-fire/flame_0.ogg"
HISSES = [OGA + f"steam-release-sounds/steam hisses - Marker #{i}.wav" for i in (1, 2, 3, 4)]
GURGLE = [OGA + f"40-cc0-water-splash-slime-sfx/water-splash-slime-sfx/bubble_0{i}.ogg" for i in (1, 2, 3)]
DROPS = [OGA + f"40-cc0-water-splash-slime-sfx/water-splash-slime-sfx/splash_0{i}.ogg" for i in (2, 4, 9)]
POOL = OGA + "6-short-water-splashes/ezwa-water_splash/water_splash-0%d.flac"
WEIR, RIVER = WM + "Wasser_Marsch/Wasser_Marsch.ogg", OGA + "australwaves-nature/australwaves_cc0_ambience_pack/AustralWaves_CC0_Ambience_Pack/02_River_High_Flow.mp3"
QUERN, LINEN = WM + "Stone_age_mill/Stone_age_mill.wav", WM + "Hanging_laundry/Hanging_laundry.wav"
HINGE, HANDLE = WM + "Metal_cabinet_door_jarring/Metal_cabinet_door_jarring.wav", WM + "Door_handle_creaking.wav"
CRACK = [OGA + f"35-wooden-crackshitsdestructions/wood_impact/crack{i:02d}.mp3.flac" for i in range(1, 11)]
PLANK = [OGA + f"35-wooden-crackshitsdestructions/wood_impact/impactwood{i:02d}.mp3.flac" for i in range(1, 26)]
POTS = [BFH + f"glass_breaking_0{i}.ogg" for i in range(1, 7)]
HEAVEN = RENDER + "heaven_choir_%s.wav"
PAS, QUIET = "ability/passage/", "ability/quiet/"

rp.HITS.update({
    "lift_take": (0.07, 0.35, -8), "wf_land": (0.12, 0.45, -7), "wf_burst": (0.10, 0.5, -7), "wf_erupt": (0.14, 0.6, -6), "wf_impact": (0.12, 0.5, -7), "hg_settle": (0.06, 0.3, -8),
    "hg_shut": (0.08, 0.45, -7), "hm_open": (0.12, 0.5, -7), "hm_erupt": (0.14, 0.6, -6), "hm_ignite": (0.10, 0.45, -7), "hm_shut": (0.08, 0.4, -8), "deep_burst": (0.14, 0.6, -6),
    "hd_land": (0.20, 0.9, -6), "hd_shut": (0.14, 0.8, -7), "dead_door": (0.10, 0.5, -6),
})
rp.AIR.update({"wf_portal": 4, "wf_fall": 5, "wf_impact": 3, "hm_open": 7, "hm_shut": 5, "hg_settle": 4, "lift_take": 6, "hm_roar": 6, "hm_breath": 6, "hm_ignite": 3, "deep_burst": 3, "deep_swirl": 3, "hd_draw": 5, "q_skylift": 3, "wf_erupt": 3, "hd_land": 3})
## The cues whose blow comes later than their start, where the picture strikes: seconds.
AT = {"q_skylift": 1.4, "wf_portal": 0.1, "wf_fall": 1.05, "hg_doors": 1.2, "q_foldward": 0.8, "deep_open": 0.8, "hm_tear": 0.6}
## Those of them that lead up to another cue's blow: they come to full there and get out of its way.
YIELDS = {"q_skylift", "wf_portal", "wf_fall", "deep_open", "hm_tear"}


def stand(path: str, recipe: dict) -> None:
    name = path.rsplit("/", 1)[1].rstrip("0123456789").rstrip("_")
    at = AT.get(name)
    if name == "wf_portal":
        recipe["env"] = [[0, 0], [0.12, 0], [0.35, -5], [0.72, -4], [0.85, -16], [1.3, -24]]
    elif name in YIELDS:
        recipe["env"] = [[0, -16], [at * 0.55, -10], [at - 0.1, 0], [at, 0], [at + 0.16, -13], [at + 0.8, -18]]
    elif at is not None:
        recipe["env"] = [[0, -3], [at - 0.03, -3], [at, 0], [at + 0.15, 0], [at + 0.7, -4], [at + 2.5, -6]]


def bowl(at: float, note: str, take: int, g: float = 0.0, secs: float = 0.0, fo: float = 900.0, **more) -> dict:
    """One stroke on the bowl, on `note`; with `secs`, its long ring."""
    p = TUNE[note]
    if secs:
        return L(BOWL, at, (0.18, 0.18 + secs * 2 ** (p / 12.0)), p=p, g=g, hp=more.pop("hp", 90), fi=more.pop("fi", 1), fo=fo, **more)
    t = STROKES[take % 10]
    return L(STRUCK, at, (t, t + 0.40 * 2 ** (p / 12.0) + 0.1), p=p, g=g, hp=more.pop("hp", 150), fi=1, fo=min(fo, 320), **more)


def shake(at: float, secs: float, take: int, g: float = 0.0, p: float = 3.0, **more) -> dict:
    """The ground itself, `secs` of it (the recording has 5.2 s)."""
    a = 0.2 + (take * 1.37) % max(0.1, 4.9 - secs * 2 ** (p / 12.0))
    return L(SHAKE, at, (a, a + secs * 2 ** (p / 12.0)), p=p, g=g, hp=more.pop("hp", 72), **more)


def gives_way(at: float, span: float, take: int, g: float = 0.0, slabs: int = 3) -> list:
    """The paving gives way, a stone at a time: joints tick open, slabs crack and grind, the loose ones fall away."""
    out = []
    for k in range(5):
        a = TAPS[(take * 3 + k * 2) % 12]
        out.append(L(TAP, at + span * (k / 5.0) ** 0.8, (a, a + 0.15), p=-3.0 - (k + take) % 4, g=g - 8 + k, hp=90, fi=1, fo=70))
    for k in range(slabs):
        out.append(L(BREAKS[(take + k) % 3], at + span * (k + 0.6) / slabs, p=-4.0 - (take + k) % 3, g=g - 5 + 2.0 * k / slabs, hp=55, lp=6500, fo=300))
    out.append(L(DOOR, at, (0.13, 1.42), p=-4 - take, g=g - 3, hp=50, lp=2600, fi=60, fo=300))
    return out + rubble(at + span * 0.7, 4, 0.9, take, g=g - 12, p=-2)


def draught(at: float, secs: float, take: int, g: float = 0.0, p: float = 0.0, env: list | None = None, lp: float = 4500, fo: float = 0.0) -> list:
    """The wind of the other side: a hollow howl through the hole, and the storm's own air over it."""
    h, s = (40 + take * 16) % 110, (2 + take * 2) % 9
    more = {"env": env} if env else {}
    k, fo = 2 ** (p / 12.0), fo or min(1200, secs * 450)
    return [L(HOWL, at, (h, h + secs * k), p=p, g=g, hp=110, lp=lp, fi=180, fo=fo, **more),
            L(GALE, at, (s + 4, s + 4 + secs * k), p=p + 1, g=g - 6, hp=300, lp=9000, fi=200, fo=fo, **more)]


# ------------------------------------------------------------------------------------------------ the powers
def skylift() -> None:
    for i in range(3):
        up = [[0, -16], [0.7, -8], [1.35, 0], [1.6, -12], [3, -24]]
        # A beam as wide as its circle. Runes are written one after another (each a stroke on a bowl and a tap in the stone), dust and grit go up, the wind climbs, and at
        # 1.4 s it is at full: there `lift_take` strikes.
        notes = [["D4", "A4", "D5", "E4", "A4", "D5", "E5", "A5"], ["D4", "G4", "D5", "A4", "D5", "E5", "G4", "A5"], ["A3", "D4", "A4", "E4", "D5", "A4", "E5", "D5"]][i]
        runes = [x for k, n in enumerate(notes) for x in (bowl(0.16 + 0.105 * k, n, i * 3 + k, g=-13 + 0.9 * k, hp=200),
                                                         L(TAP, 0.16 + 0.105 * k, (TAPS[(i + k) % 12], TAPS[(i + k) % 12] + 0.1), p=2, g=-13, hp=400, fi=1, fo=60))]
        cue(QUIET + f"q_skylift_{i + 1}", 3.0, -14.6, [
            *runes, *draught(0.0, 1.9, i, g=-1, p=-3, env=up, fo=400), *draught(0.45, 1.3, i + 1, g=0, p=5, env=[[0, -14], [0.93, 0], [1.1, -12]], lp=7000, fo=250), bowl(0.0, "D3", 0, g=-6, secs=2.2, fi=500, env=up),
            bowl(0.3, "A3", 0, g=-9, secs=1.9, fi=500, env=[[0, -12], [1.05, 0], [1.9, -12]]), L(RENDER + f"pass_rise_{i + 1}.wav", 0.0, (0.0, 3.2), g=-1, hp=140, fi=30, fo=900), L(SAND, 0.2, p=2, g=-15, hp=900, fi=200, fo=500),
            L(STICK, 0.35, (4 + i * 5, 5.3 + i * 5), p=3, g=-19, hp=1500, fi=400, fo=200), shake(0.2, 1.25, i, -9, lp=200, fi=500, fo=300)], room=(2.6, 0.2))
        # Under it, the weight of the light itself.
        cue(PAS + f"lift_beam_{i + 1}", 2.0, -17.2, [
            bowl(0.0, "D2", 0, g=0, secs=1.8, fi=250, hp=55, fo=500), L(WIND1, 0.0, (5 + i * 9, 6.8 + i * 9), p=-7, g=-3, hp=70, lp=900, fi=500, fo=350, wobble=[7 + i, 5]),
            L(RUMBLE, 0.0, (2 + i, 3.7 + i), p=3, g=-5, hp=50, lp=300, fi=500, fo=300)], room=(1.8, 0.14))
        # The jump: the air shuts behind them with a clap, and a ring bursts open where they stand now.
        cue(PAS + f"lift_take_{i + 1}", 2.4, -16.0, [
            L(BLAST10, 0.0, (0.092, 1.2), p=3 - i, g=0, hp=70, lp=5000, fi=1, fo=500), L(DYNAMITE, 0.0, (1.626, 2.6), p=-1, g=2, lp=420, fi=1, fo=400), L(SWOOP[i % 2], 0.0, p=3, g=-8, hp=150, fo=200), L(WALL, 0.0, (1.71, 2.3), p=2, g=-5, hp=60, fi=1, fo=250),
            bowl(0.0, "D5", i, g=-7), bowl(0.0, ["A4", "D4", "E4"][i], 0, g=-7, secs=1.8, fo=1500), L(SPLINTERS[i], 0.0, p=5, g=-8, hp=2500, fo=500), L(GUST, 0.05, (0.3, 1.6), p=3, g=-13, hp=250, fi=20, fo=900),
            *rubble(0.35, 3, 0.7, i, g=-17, p=2)], room=(2.8, 0.22))


def windfall() -> None:
    for i in range(3):
        b = [6.2, 67.96, 91.9][i]
        # The sky rips, and what it drops howls down until the street stops it at 0.72 s.
        cue(PAS + f"wf_portal_{i + 1}", 1.5, -17.4, [
            L(BOLT, 0.0, (b, b + 0.5), p=-1, g=0, hp=160, fi=1, fo=350), L(CLOTH, 0.0, p=-4, g=-5, hp=200, fi=1, fo=250), *draught(0.05, 1.0, i, g=-3, p=4), L(SWOOP[2], 0.02, p=-5, g=-4, hp=90, fo=200),
            *[L(METALS[(i + k) % 5], 0.25 + 0.14 * k, p=6 + k, g=-20 + 2 * k, hp=900, fo=150) for k in range(3)]], room=(2.0, 0.18))
        cue(PAS + f"wf_fall_{i + 1}", 1.5, -17.6, [
            L(STAFF % 25, 0.0, (1.0 + i * 3, 2.2 + i * 3), p=-2, g=0, hp=45, fi=250, fo=80, env=[[0, -12], [1.05, 0]]), L(TH1, 0.0, (40 + i * 30, 41.2 + i * 30), p=4, g=-4, hp=60, lp=2500, fi=300, fo=120),
            *draught(0.0, 1.25, i + 2, g=-1, p=7, env=[[0, -12], [1.05, 0]], fo=120), L(HISSES[i], 0.3, p=-7, g=-10, hp=500, fi=300, fo=100), L(CRACKLE, 0.35, (24.0 + i * 20, 24.8 + i * 20), g=-12, hp=400, fi=150, fo=80)], room=(1.2, 0.1))
        # Crates, beams, pots and iron, all at once over the length of a street; the last of it rolls out.
        cue(PAS + f"wf_land_{i + 1}", 2.6, -15.0, [
            L(WALL, 0.0, (1.71, 2.9), p=-4 - i, g=0, hp=45, fi=1, fo=500), L(DYNAMITE, 0.0, (1.626, 2.6), p=-2, g=-4, lp=300, fi=1, fo=450), L(CRACK[i * 2], 0.0, p=-5, g=-1, fo=260), L(PLANK[i * 4], 0.0, p=-4, g=-2, fo=300),
            *[L(PLANK[(i * 7 + k * 3) % 25], 0.05 + 0.075 * k, p=-3.0 - (k * 2 + i) % 5, g=-9 - 0.8 * k, hp=70, fo=260) for k in range(8)], L(TIMBER[i % 2], 0.06, p=-3, g=-9, fo=400),
            L(METALS[i], 0.16, p=-3, g=-9, hp=200, fo=450), L(POTS[i * 2], 0.12, p=-2, g=-11, hp=400, fo=350), L(DROP, 0.0, (0.01, 0.55), p=-3, g=-1, hp=45, fi=1, fo=200), L(ROCK, 0.0, p=-4, g=-2, fi=1, fo=200),
            *[L(PLANK[(i * 5 + k * 4 + 2) % 25], 0.8 + 0.3 * k ** 1.1, p=-1.0 + (k + i) % 4, g=-15 - 2 * k, hp=130, fo=180) for k in range(4)], *rubble(0.35, 4, 1.4, i, g=-14)], room=(1.8, 0.12), drive=1)
        # Oil: the jars burst, and then it catches.
        cue(PAS + f"wf_burst_{i + 1}", 2.8, -15.9, [
            L(WALL, 0.0, (1.71, 2.5), p=-3, g=0, hp=50, fi=1, fo=350), *[L(POTS[(i * 2 + k) % 6], 0.01 + 0.05 * k, p=-5 - k, g=-2 - 1.5 * k, hp=110, fo=350) for k in range(4)], L(DYNAMITE, 0.02, (1.626, 2.5), p=0, g=-3, lp=350, fi=1, fo=450),
            L(STAFF % [1, 19, 3][i], 0.05, (0.0, 2.1), p=-3, g=-4, hp=40, fi=20, fo=1100), L(POOL % (1 + i), 0.05, p=-5, g=-10, hp=120, fo=300), L(CRACKLE, 0.5, (24 + i * 10, 26 + i * 10), g=-15, hp=500, fi=200, fo=900)], room=(1.6, 0.12), drive=3)
        cue(PAS + f"wf_erupt_{i + 1}", 3.4, -15.1, [
            L(CHUNKY, 0.0, (0.0, 2.2), p=-4, g=0, fi=1, fo=1000), L(BLASTM, 0.0, p=-3 - i, g=-3, hp=40, fi=1, fo=800), L(DYNAMITE, 0.0, (1.626, 3.3), p=-5, g=-2, lp=280, fi=1, fo=800), L(ROCK, 0.0, p=-4, g=-2, fo=200),
            L(STAFF % [1, 19, 3][i], 0.0, (0.0, 2.6), p=-4, g=-5, hp=40, fi=20, fo=1400), L(FLAME, 0.02, p=-5, g=-9, fo=200), L(TIMBER[i % 2], 0.08, p=-4, g=-11, fo=400), *rubble(0.4, 5, 1.6, i, g=-13)], room=(2.0, 0.14), drive=4)
        # A stone out of the sky.
        cue(PAS + f"wf_impact_{i + 1}", 3.0, -18.5, [
            L([CHUNKY, CANNON, CHUNKY][i], 0.0, (0.0, 1.8), p=-5 - i % 2, g=0, fi=1, fo=800), L(ROCK, 0.0, p=-5 - i, g=1, fi=1, fo=220), L(WALL, 0.0, (1.71, 3.0), p=-5, g=-2, hp=40, fi=1, fo=500),
            L(DYNAMITE, 0.0, (1.626, 3.3), p=-5, g=-1, lp=260, fi=1, fo=800), L(BREAKS[i], 0.03, p=-3, g=-4, hp=60, fo=300), L(CAVE, 0.15, (0.4, 2.6), p=-3, g=-9, hp=80, fi=60, fo=1100)], room=(2.2, 0.16), drive=4)
        cue(PAS + f"wf_crumble_{i + 1}", 3.2, -20.4, [
            L(CAVE, 0.0, (0.3 + 0.3 * i, 3.2 + 0.3 * i), p=-3 - i, g=-2, hp=130, lp=6000, fi=150, fo=1400), *rubble(0.25, 7, 2.2, i, g=-4), L(GRAVEL, 0.5, (14.3 + i * 3, 15.5 + i * 3), p=-2, g=-12, hp=400, fi=200, fo=700),
            L(HISSES[i], 0.3, p=-5, g=-20, hp=1200, fi=200, fo=900)], room=(1.8, 0.14))


def hounds() -> None:
    for i in range(3):
        # Slabs heave up round its foot, and a gate taller than a man is pushed up through the street; then it stands.
        cue(PAS + f"hg_rise_{i + 1}", 2.8, -16.0, [
            *gives_way(0.0, 0.7, i, g=0), shake(0.0, 2.1, i, -1, lp=420, fi=250, fo=800), L(DOOR, 0.25, (0.13, 1.42), p=-9, g=1, hp=45, lp=1800, fi=150, fo=500),
            L(CAVE, 0.1, (0.4, 2.2), p=-6, g=-5, hp=55, lp=3500, fi=200, fo=900), L(STAFF % 24, 0.3, (1 + i * 3, 3 + i * 3), p=-3, g=-14, hp=500, fi=500, fo=900), L(CHAIN[i], 0.55, p=-5, g=-15, hp=300, fo=400)], room=(1.8, 0.14), drive=2)
        cue(PAS + f"hg_settle_{i + 1}", 1.6, -20.0, [
            L(DROP, 0.0, (0.01, 0.55), p=-1 - i, g=0, hp=70, fi=1, fo=300), L(CANNON, 0.0, (0.0, 0.9), p=-1, g=-6, hp=70, lp=500, fi=1, fo=450), L(STONES[i], 0.0, p=-2, g=1, hp=120, fo=300), L(BREAKS[i], 0.0, p=-2, g=-2, hp=200, fi=1, fo=250), L(METALS[(i + 2) % 5], 0.02, p=-9, g=-10, hp=150, fo=500),
            *rubble(0.15, 4, 0.9, i, g=-12)], room=(1.8, 0.15))
        # Two leaves of iron as heavy as a cart: the chains run, the hinges groan, and at 1.2 s they stand wide and the furnace behind them roars out.
        groan = [(2.33, 3.7), (6.82, 8.3), (10.61, 12.0)][i]
        cue(PAS + f"hg_doors_{i + 1}", 3.2, -15.5, [
            L(HINGE, 0.05, groan, p=-10 - i, g=-2, hp=60, lp=2600, fi=90, fo=250), L(HINGE, 0.35, [(8.45, 9.05), (2.33, 3.2), (1.13, 2.2)][i], p=-14, g=-4, hp=50, lp=1800, fi=90, fo=250), L(WINCH % [5, 6, 7][i], 0.0, p=-7, g=-10, hp=150, lp=5000, fo=300),
            L(IRONDOOR, 1.17, p=-6 - i, g=0, hp=45, fi=1, fo=300), L(CANNON, 1.2, (0.0, 1.2), p=-4, g=-2, lp=900, fi=1, fo=600), L(METALS[i], 1.2, p=-11, g=-5, hp=100, fo=700),
            L(STAFF % [1, 19, 3][i], 1.2, (0.0, 1.9), p=-4, g=-1, hp=40, fi=2, fo=1000), L(STAFF % 25, 1.15, (2 + i * 3, 4 + i * 3), p=-3, g=-5, hp=45, fi=60, fo=1200)], room=(2.2, 0.17), drive=3)
        cue(PAS + f"hg_shut_{i + 1}", 2.2, -16.5, [
            L(IRONDOOR, 0.0, p=-5 - i, g=0, hp=45, fi=1, fo=300), L(IRONDOOR, 0.09, p=-8 + i, g=-3, hp=45, fi=1, fo=300), L(CANNON, 0.0, (0.0, 1.0), p=-5, g=-2, lp=600, fi=1, fo=450), bronze(0.0, 1 + i, p=-16.73, g=-8, secs=1.8, fo=1300),
            L(METALS[(i + 1) % 5], 0.02, p=-8, g=-6, hp=120, fo=500), L(CHAIN[i], 0.3, p=-4, g=-15, hp=300, fo=300)], room=(2.2, 0.18))
        cue(PAS + f"hg_sink_{i + 1}", 2.8, -18.8, [
            L(DOOR, 0.0, (0.13, 1.42), p=-10 - i, g=0, hp=45, lp=1800, fi=120, fo=600), shake(0.0, 1.8, i, -2, lp=400, fi=200, fo=900), L(CAVE, 0.2, (0.5, 2.4), p=-6, g=-4, hp=55, lp=3500, fi=200, fo=900),
            *rubble(0.6, 6, 1.6, i, g=-8), L(DROP, 1.25, (0.01, 0.55), p=-4, g=-6, hp=45, fi=1, fo=300)], room=(1.8, 0.14))


def hellmouth() -> None:
    for i in range(3):
        cue(PAS + f"hm_tear_{i + 1}", 1.4, -17.5, [
            *gives_way(0.0, 0.5, i, g=0, slabs=4), shake(0.0, 0.8, i, -2, p=4, lp=400, fi=200, fo=250), L(HISSES[i], 0.12, p=-5, g=-9, hp=500, fi=200, fo=250),
            L(STAFF % 24, 0.1, (2 + i * 3, 3 + i * 3), p=-3, g=-8, hp=200, fi=400, fo=200)], room=(1.4, 0.12))
        # The furnace comes up the hole all at once.
        cue(PAS + f"hm_open_{i + 1}", 2.4, -17.2, [
            L(CHUNKY, 0.0, (0.0, 1.8), p=-4 - i, g=-1, lp=2500, fi=1, fo=700), L(STAFF % [1, 19, 3][i], 0.0, (0.0, 1.9), p=-4, g=-4, hp=38, fi=1, fo=1000), L(ROCK, 0.0, p=-3, g=1, fi=1, fo=200), L(DYNAMITE, 0.0, (1.626, 2.8), p=-3, g=-3, lp=260, fi=1, fo=600),
            L(STAFF % 20, 0.0, (0.0, 1.4), p=-3, g=-4, hp=300, fi=1, fo=700), L(HISSES[i + 1], 0.0, p=-6, g=-8, hp=800, fi=5, fo=700), *rubble(0.3, 4, 1.0, i, g=-13)], room=(1.8, 0.13), drive=4)
        cue(PAS + f"hm_erupt_{i + 1}", 3.0, -17.5, [
            L(BLAST10, 0.0, (0.092, 2.2), p=-3 - i, g=0, fi=1, fo=900), L(STAFF % [3, 1, 19][i], 0.0, (0.0, 2.3), p=-5, g=-4, hp=38, fi=1, fo=1200), L(DYNAMITE, 0.0, (1.626, 3.2), p=-4, g=-2, lp=260, fi=1, fo=700), L(ROCK, 0.0, p=-5, g=-2, fi=1, fo=200),
            L(CAVE, 0.2, (0.4, 2.2), p=-4, g=-9, hp=70, fi=60, fo=1000), *rubble(0.4, 5, 1.5, i, g=-12)], room=(2.0, 0.14), drive=4)
        # It moves under the street to where the god points.
        cue(PAS + f"hm_rumble_{i + 1}", 3.0, -20.3, [
            shake(0.0, 2.6, i, 0, p=4, hp=90, lp=480, fi=60, fo=1500), L(CAVE, 0.0, (0.6, 2.6), p=-5, g=-3, hp=110, lp=3000, fi=80, fo=1100), L(VOLCANO, 0.0, (10 + i * 8, 13 + i * 8), p=6, g=-6, hp=60, fi=80, fo=1500),
            *rubble(0.3, 5, 1.8, i, g=-11)], room=(1.6, 0.12), drive=3)
        cue(PAS + f"hm_ignite_{i + 1}", 2.0, -16.5, [
            L(STAFF % [19, 3, 1][i], 0.0, (0.0, 1.5), p=-2, g=-3, hp=40, fi=1, fo=800), L(BREAKS[i], 0.0, p=-4, g=0, hp=60, fi=1, fo=300), L(CHUNKY, 0.0, (0.0, 1.3), p=-5, g=-3, lp=900, fi=1, fo=500), L(FLAME, 0.02, p=-3, g=-4, fo=150),
            L(STAFF % 20, 0.0, (0.0, 1.1), p=-1, g=-6, hp=400, fi=1, fo=500)], room=(1.6, 0.12), drive=4)
        cue(PAS + f"hm_pulse_{i + 1}", 0.8, -17.9, [
            L(STAFF % [10, 15, 4][i], 0.0, (0.4 + i * 0.3, 1.1 + i * 0.3), p=-3, g=0, hp=45, fi=15, fo=350), L(CRACKLE, 0.0, (24.0 + i * 0.7, 24.6 + i * 0.7), g=-8, hp=350, fi=5, fo=250)], room=(1.0, 0.08))
        # The ground closes over it like a lid.
        cue(PAS + f"hm_shut_{i + 1}", 2.4, -16.3, [
            L(DROP, 0.0, (0.01, 0.55), p=-5 - i, g=0, hp=42, fi=1, fo=300), L(WALL, 0.0, (1.71, 2.6), p=-5, g=-3, hp=45, fi=1, fo=400), L(DYNAMITE, 0.0, (1.626, 2.5), p=-3, g=-4, lp=260, fi=1, fo=400), L(BREAKS[(i + 1) % 3], 0.0, p=-3, g=0, hp=60, fo=300),
            L(STAFF % 7, 0.0, (0.0, 0.9), p=-2, g=-6, hp=100, fi=1, fo=500), L(HISSES[i], 0.04, p=-4, g=-7, hp=700, fi=20, fo=1100), *rubble(0.3, 5, 1.2, i, g=-11)], room=(1.6, 0.12), drive=2)
    cue(PAS + "hm_roar", 12.0, -19.3, [
        L(STAFF % 25, 0.0, (0.15, 12.3), p=-3, g=0, hp=38, fi=300, fo=500), L(STAFF % 24, 0.0, (0.5, 12.5), p=-4, g=-8, hp=500, fi=300, fo=500), L(VOLCANO, 0.0, (8, 20.4), p=3, g=-3, fi=400, fo=600),
        L(STAFF % 4, 2.0, (1.2, 4.6), p=-6, g=-4, hp=38, fi=600, fo=900), L(STAFF % 4, 6.5, (1.3, 4.6), p=-5, g=-5, hp=38, fi=600, fo=900), L(CRACKLE, 0.0, (23, 35), g=-14, hp=450, fi=300, fo=500)], room=(1.4, 0.1), drive=3, loop=True)
    cue(PAS + "hm_breath", 10.0, -18.7, [
        L(STAFF % 25, 0.0, (3.15, 13.3), p=-1, g=0, hp=42, fi=300, fo=500), L(STAFF % 22, 0.0, (0.5, 10.7), p=-3, g=-4, hp=60, fi=300, fo=500), L(WINDY, 0.5, (0.2, 2.6), p=-9, g=-6, hp=60, lp=1500, fi=500, fo=900),
        L(WINDY, 5.0, (12.3, 15), p=-9, g=-6, hp=60, lp=1500, fi=500, fo=900), L(CRACKLE, 0.0, (40, 50), g=-14, hp=450, fi=300, fo=500)], room=(1.4, 0.1), drive=3, loop=True)


def deep() -> None:
    for i in range(3):
        w = [14, 50, 106][i]
        # The street breaks over black water; it is already climbing.
        cue(PAS + f"deep_open_{i + 1}", 1.8, -18.0, [
            *gives_way(0.0, 0.65, i, g=0, slabs=4), shake(0.0, 1.05, i, -3, lp=350, fi=250, fo=250), L(WAVES, 0.15, (w, w + 0.9), p=-7, g=-3, hp=60, lp=3000, fi=500, fo=150),
            L(GURGLE[0], 0.25, p=-7, g=-7, hp=70, fo=200), L(GURGLE[1], 0.5, p=-9, g=-6, hp=60, fo=150)], room=(1.8, 0.15))
        cue(PAS + f"deep_burst_{i + 1}", 3.2, -14.4, [
            L(SPLASH, 0.0, (0.03, 1.6), p=-3 - i, g=0, hp=32, fi=1, fo=700), L(SPLASH, 0.03, (0.03, 1.6), p=-9, g=-1, hp=30, lp=4000, fi=1, fo=900), L(CHUNKY, 0.0, (0.0, 1.5), p=-6, g=-3, lp=700, fi=1, fo=700), L(DYNAMITE, 0.0, (1.626, 2.8), p=-4, g=-3, lp=260, fi=1, fo=600),
            L(ROCK, 0.0, p=-3, g=-5, fi=1, fo=200), L(WAVES, 0.05, (w + 1, w + 4), p=-4, g=-3, hp=55, fi=20, fo=1900), L(POOL % [1, 4, 2][i], 0.3, p=-3, g=-10, hp=150, fo=400), L(POOL % [4, 1, 4][i], 0.65, p=-5, g=-13, hp=150, fo=500), *rubble(0.3, 4, 1.0, i, g=-13)], room=(2.0, 0.14), drive=3)
        # It runs out over the stones, thin and quick at its edge.
        cue(PAS + f"deep_spread_{i + 1}", 3.2, -16.5, [
            L(WAVES, 0.0, (w + 2, w + 4.6), p=-2, g=0, hp=90, fi=250, fo=1500), L(RIVER, 0.0, (8 + i * 7, 11 + i * 7), p=1, g=-5, hp=300, fi=500, fo=1500), L(WATER[i], 0.3, (0.2, 2.8), g=-9, hp=300, fi=400, fo=1300), L(GRAVEL, 0.5, (17.3, 17.7), p=-3, g=-16, hp=300, fi=40, fo=250)], room=(1.6, 0.12))
        cue(PAS + f"deep_gulp_{i + 1}", 1.2, -19.6, [
            L(GURGLE[i % 2], 0.0, p=-8 - i, g=0, hp=55, fo=250), L(GURGLE[(i + 1) % 2], 0.16 + 0.05 * i, p=-10, g=-3, hp=50, fo=250), L(DROPS[1], 0.05, p=-10, g=-6, hp=60, lp=2500, fo=300)], room=(1.8, 0.2))
        # The water turns back into the hole, and the stones fall to behind it.
        cue(PAS + f"deep_drain_{i + 1}", 3.4, -16.6, [
            L(WAVES, 0.0, (w + 3, w + 5.2), p=-5, g=0, hp=55, fi=60, fo=1300, env=[[0, 0], [1.4, -3], [2.4, -14]]), L(WEIR, 0.0, (20 + i * 9, 21.8 + i * 9), p=-7, g=-5, hp=200, fi=60, fo=900), *[L(GURGLE[(i + k) % 2], 0.3 + 0.33 * k, p=-6 - 1.4 * k, g=-7 + k * 0.6, hp=50, fo=250) for k in range(5)],
            L(HOWL, 0.9, (60 + i * 5, 62 + i * 5), p=-6, g=-8, hp=70, lp=1400, fi=500, fo=500), L(DROP, 2.0, (0.01, 0.55), p=-4, g=-4, hp=45, fi=1, fo=300), *rubble(1.75, 4, 0.8, i, g=-9)], room=(1.8, 0.15))
        cue(PAS + f"deep_take_{i + 1}", 1.6, -17.2, [
            L(POOL % [2, 4, 1][i], 0.0, p=-5 - i, g=0, hp=90, fo=300), L(SPLASH, 0.0, (0.03, 0.9), p=-1, g=-5, hp=90, fi=1, fo=500), L(GURGLE[i % 2], 0.25, p=-8, g=-2, hp=55, fo=250), L(GURGLE[(i + 1) % 2], 0.5, p=-10, g=-6, hp=50, fo=250)], room=(1.6, 0.14))
    # A whirlpool as wide as a square: a weir's weight, the river's rush, and under it the hole that swallows, turning.
    cue(PAS + "deep_swirl", 14.0, -17.7, [
        L(WEIR, 0.0, (14, 21.6), p=-10, g=-1, hp=60, lp=3500, fi=600, fo=900), L(WEIR, 6.6, (30, 38), p=-9, g=-1, hp=60, lp=3500, fi=900, fo=900), L(RIVER, 0.0, (4, 18.6), p=-2, g=-3, hp=80, fi=500, fo=700, wobble=[0.43, 4]),
        L(WAVES, 0.0, (50, 61), p=-5, g=-4, hp=50, fi=600, fo=900, wobble=[0.43, 5]), L(HOWL, 0.0, (40, 50), p=-7, g=-11, hp=60, lp=900, fi=900, fo=900), *[L(GURGLE[k % 2], 1.1 + 2.1 * k, p=-9 - (k * 2) % 5, g=-9, hp=50, fo=250) for k in range(6)]], room=(1.6, 0.12), loop=True)


def mirror() -> None:
    for i in range(3):
        # A sheet of silvered glass slides over the paving, settles, and rings like the rim of a bowl; its twin answers.
        cue(QUIET + f"q_mirror_{i + 1}", 2.8, -16.5, [
            L(SHEETS[i * 2], 0.0, p=-9, g=-9, hp=200, lp=5000, fi=60, fo=350), L(STICK, 0.0, (3 + i * 4, 4 + i * 4), p=2, g=-15, hp=1200, fi=80, fo=250), L(GLASS[i % 2], 0.5, p=-9, g=-7, hp=180, fo=300),
            bowl(0.05, ["D4", "A4", "D4"][i], i, g=-4, secs=2.4, fo=1900, fi=250), bowl(0.5, ["A4", "D5", "A4"][i], i, g=-3, secs=2.0, fo=1700, wobble=[3.1, 5]), bowl(0.62, ["D5", "A4", "E5"][i], i + 4, g=-6),
            L(DROPS[2], 0.5, p=-4, g=-10, hp=120, fo=250), L(GALE, 0.0, (2 + i * 3, 3.6 + i * 3), p=4, g=-16, hp=900, fi=400, fo=900)], room=(3.0, 0.26))
        # It lifts: the same, run backwards, and gone.
        cue(PAS + f"mf_lift_{i + 1}", 1.6, -21.0, [
            bowl(0.0, ["A4", "D5", "A4"][i], i, g=0, secs=1.0, fo=30, reverse=True), bowl(0.0, "D4", i, g=-3, secs=1.0, fo=30, reverse=True), L(SPLINTERS[i], 0.86, p=-3, g=-9, hp=700, fo=350), L(WINDY, 0.3, (5.3 + i, 6.3 + i), p=3, g=-8, hp=300, lp=5000, fi=400, fo=250)], room=(2.4, 0.24))
    for i in range(4):
        cue(QUIET + f"q_mirror_hit_{i + 1}", 1.0, -17.0, [
            L(DROPS[[2, 0, 2, 0][i]], 0.0, p=[-3, -1, -5, -4][i], g=-2, hp=150, lp=7000, fo=250), bowl(0.0, ["A4", "D5", "E5", "D4"][i], i, g=0), L(GLASS[i % 2], 0.0, p=-3 - i, g=-10, hp=500, fo=200)], room=(2.0, 0.22))


def roads() -> None:
    for i in range(3):
        # Roads wear into the ground from every side, as if a hundred years of carts had passed at once, and close on the click.
        cue(QUIET + f"q_allroads_{i + 1}", 3.4, -16.7, [
            L(QUERN, 0.0, (6 + i * 4, 8.4 + i * 4), p=-8, g=0, hp=60, lp=1600, fi=200, fo=1300, env=[[0, -8], [0.8, 0], [3, -12]]), L(QUERN, 0.1, (20 + i * 4, 22 + i * 4), p=-3, g=-5, hp=150, lp=3000, fi=250, fo=1100, env=[[0, -8], [0.7, 0], [3, -12]]),
            L(DOOR, 0.0, (0.13, 1.42), p=-7, g=-3, hp=50, lp=1800, fi=150, fo=500), L(GRAVEL, 0.15, (14.3 + i, 15.5 + i), p=-4, g=-9, hp=180, fi=150, fo=400), L(GRAVEL, 0.5, (17.3 + i, 18.3 + i), p=-2, g=-9, hp=250, fi=100, fo=500),
            L(SAND, 0.2, p=-2, g=-11, hp=500, fi=250, fo=700), *draught(0.0, 2.8, i, g=-6, p=-4, env=[[0, -8], [0.8, 0], [2.8, -10]]), L(DROP, 0.78, (0.01, 0.55), p=-5, g=-5, hp=45, fi=1, fo=350), bowl(0.8, ["D3", "A3", "D3"][i], 0, g=-5, secs=2.4, fo=1900),
            L(RENDER + f"pass_rise_{i + 1}.wav", 0.0, (0.55, 3.4), g=-12, hp=130, fi=300, fo=900)], room=(2.2, 0.18))
        cue(PAS + f"ar_end_{i + 1}", 2.2, -21.5, [
            L(SAND, 0.0, p=-3, g=-3, hp=350, fi=80, fo=900), *draught(0.0, 1.9, i + 3, g=0, p=-5), *rubble(0.1, 4, 1.2, i, g=-9), L(QUERN, 0.0, (9 + i * 3, 10 + i * 3), p=-8, g=-7, hp=60, lp=1300, fi=80, fo=800)], room=(1.8, 0.16))
    for i in range(3):
        # A door of stars, and the night behind it.
        cue(QUIET + f"q_fargate_{i + 1}", 4.2, -16.4, [
            L(DOOR, 0.0, (0.13, 1.42), p=-7 - i, g=-3, hp=48, lp=2000, fi=100, fo=500), *gives_way(0.0, 0.45, i, g=-7), *draught(0.1, 3.4, i + 1, g=-3, p=-3, env=[[0, -10], [0.9, 0], [3.4, -12]]), bowl(0.45, "D3", 0, g=-1, secs=3.2, fo=2400), bowl(0.5, "A3", 0, g=-4, secs=3.0, fo=2300),
            *[bowl(0.55 + 0.17 * k, n, i + k, g=-8 - k) for k, n in enumerate([["A4", "D5", "E5", "A5"], ["D5", "A4", "A5", "E5"], ["E4", "A4", "D5", "A5"]][i])], L(RENDER + "pass_hold.wav", 0.2, (1.5 + i * 2, 5.2 + i * 2), g=-3, hp=120, fi=600, fo=1700)], room=(3.4, 0.28))


def ward() -> None:
    for i in range(3):
        # Air as heavy as old glass is folded up on four sides: cloth and glass and pressure; at 0.8 s the folds lock.
        cue(QUIET + f"q_foldward_{i + 1}", 3.0, -15.3, [
            *[L(CLOTH, 0.02 + 0.19 * k, p=-6 + k, g=-5 + k, hp=90, lp=6000, fi=5, fo=250) for k in range(4)], *[L(SWOOP[k % 2], 0.0 + 0.19 * k, p=-8 + k, g=-6 + k, hp=70, fo=200) for k in range(4)], L(LINEN, 0.0, (22.6, 24.2), p=-5, g=-9, hp=250, fo=200),
            L(SHEETS[i], 0.74, p=-10, g=-7, hp=180, lp=5000, fo=450), L(CANNON, 0.8, (0.0, 1.1), p=-3, g=-3, lp=500, fi=1, fo=600), L(DROP, 0.8, (0.01, 0.55), p=-3, g=-4, hp=50, fi=1, fo=300), bowl(0.8, ["D3", "A3", "D3"][i], 0, g=-1, secs=2.1, fo=1700),
            bowl(0.82, ["A4", "D4", "D5"][i], i, g=-4), L(RENDER + f"pass_rise_{i + 1}.wav", 0.0, (0.6, 2.4), g=-11, hp=140, fi=200, fo=500)], room=(2.4, 0.2), drive=2)
        # It comes apart: the folds fall open and the air runs out.
        cue(PAS + f"fw_open_{i + 1}", 2.4, -19.0, [
            *[L(CLOTH, 0.14 * k, p=-3 - 1.5 * k, g=-3 - 2 * k, hp=90, lp=6000, fi=5, fo=300) for k in range(4)], L(SWOOP[2], 0.0, p=-5, g=-4, hp=70, fo=300), *draught(0.05, 2.0, i + 4, g=-4, p=-2), bowl(0.0, "D4", 0, g=-6, secs=1.9, fo=1600), L(SPLINTERS[i], 0.2, p=-3, g=-16, hp=900, fo=500)], room=(2.2, 0.2))
        # Pocket Square: the whole square folds shut like a letter with everyone in it.
        cue(PAS + f"fw_shut_{i + 1}", 1.8, -19.5, [
            *[L(CLOTH, 0.13 * k, p=-7 - 1.5 * k, g=-4 + k, hp=70, lp=5000, fi=5, fo=250) for k in range(4)], *[L(SWOOP[k % 2], 0.13 * k, p=-5 - k, g=-6 + k, hp=70, fo=200) for k in range(4)], L(DROP, 0.58, (0.01, 0.55), p=-2, g=-3, hp=50, fi=1, fo=250),
            bowl(0.58, "D4", i, g=-5), L(RENDER + f"pass_rise_{i + 1}.wav", 0.0, (0.7, 1.45), g=-9, hp=140, fi=150, fo=150)], room=(1.8, 0.18))
    # As long as it stands: wind that leans on thick glass, and an open fifth far inside it.
    cue(PAS + "fw_hold", 18.0, -24.0, [
        L(RENDER + "pass_hold.wav", 0.0, (0.0, 18.0), g=0, hp=120, lp=3500, fi=30, fo=30), L(HOWL, 0.0, (40, 52), p=-5, g=-8, hp=90, lp=900, fi=1500, fo=1500), L(HOWL, 9.5, (88, 96), p=-6, g=-8, hp=90, lp=900, fi=1500, fo=1500), L(WIND3, 0.0, (4, 22), p=0, g=-12, hp=500, lp=4000, fi=900, fo=900),
        bowl(2.0, "D3", 0, g=-11, secs=6.0, fo=4500, fi=900), bowl(10.5, "A3", 0, g=-13, secs=6.0, fo=4500, fi=900)], room=(3.0, 0.22), loop=True)


def heaven() -> None:
    for i in range(3):
        # Something the size of a church comes down out of the sky: it is there at 1.2 s.
        cue(PAS + f"hd_fall_{i + 1}", 2.0, -16.2, [
            *draught(0.0, 1.4, i, g=0, p=3, env=[[0, -16], [0.6, -8], [1.15, 0], [1.3, -12]]), *draught(0.2, 1.1, i + 3, g=-2, p=-4, env=[[0, -14], [0.95, 0], [1.05, -12]]), L(TH1, 0.0, (60 + i * 40, 61.4 + i * 40), p=2, g=-4, hp=55, lp=900, fi=500, fo=150, env=[[0, -14], [1.15, 0]]),
            L(HEAVEN % "fall", 0.0, (0.0, 1.6), g=-5, hp=200, fi=30, fo=200), L(SWOOP[2], 0.35, p=-7, g=-5, hp=50, fo=150)], room=(2.4, 0.18))
        cue(PAS + f"hd_land_{i + 1}", 5.0, -15.6, [
            L(CHUNKY, 0.0, (0.0, 2.6), p=-6, g=0, fi=1, fo=1300), L(SHIP, 0.0, (0.35, 3.6), p=-3 - i, g=-3, hp=45, fi=1, fo=1500), L(ROCK, 0.0, p=-6, g=0, fi=1, fo=220), L(WALL, 0.0, (1.71, 3.0), p=-6, g=-2, hp=38, fi=1, fo=600),
            L(DYNAMITE, 0.0, (1.626, 3.3), p=-6, g=0, lp=240, fi=1, fo=900), bronze(0.0, i, p=-16.73, g=-4, secs=4.5, fo=3000), L(CAVE, 0.2, (0.4, 4.0), p=-4, g=-6, hp=60, fi=80, fo=1800), *[L(BREAKS[(i + k) % 3], 0.05 + 0.13 * k, p=-5 - k, g=-5 - 2 * k, hp=50, fo=300) for k in range(3)],
            *rubble(0.5, 8, 3.0, i, g=-9)], room=(3.2, 0.2), drive=5)
        # The leaves begin to part, bronze on stone, and the light behind them sings. They stand open 2.6 s from here.
        cue(PAS + f"hd_swell_{i + 1}", 4.6, -15.6, [
            L(HINGE, 0.1, [(2.33, 3.7), (10.61, 12.0), (6.82, 8.3)][i], p=-16, g=-5, hp=45, lp=1500, fi=200, fo=500), L(DOOR, 0.0, (0.13, 1.42), p=-11, g=-2, hp=42, lp=1500, fi=250, fo=600), L(DOOR, 1.3, (0.13, 1.42), p=-10, g=-3, hp=42, lp=1500, fi=250, fo=500),
            bronze(0.0, 0, p=-16.73, g=-10, secs=4.0, fo=1500, env=[[0, -18], [1.5, 0]]), L(HEAVEN % "swell", 0.0, (0.0, 3.6), g=0, hp=120, fi=30, fo=900, env=[[0, -9], [2.5, 0], [3.6, -6]]), *draught(0.6, 3.4, i + 2, g=-6, p=-1, env=[[0, -12], [2.0, 0], [3.4, -8]])], room=(3.6, 0.26))
        cue(PAS + f"hd_take_{i + 1}", 1.8, -17.0, [
            L(SWOOP[i % 2], 0.0, p=2, g=0, hp=120, fo=200), L(GUST, 0.0, (0.3 + i * 0.5, 1.3 + i * 0.5), p=4, g=-4, hp=250, fi=20, fo=600), L(HEAVEN % "rise", 0.05, (0.3, 1.5), g=-5, hp=300, fi=30, fo=700), bowl(0.08, ["D5", "A5", "E5"][i], i, g=-8)], room=(2.8, 0.26))
        cue(PAS + f"hd_shut_{i + 1}", 4.6, -15.6, [
            L(IRONDOOR, 0.0, p=-10 - i, g=0, hp=38, fi=1, fo=400), L(WALL, 0.0, (1.71, 2.9), p=-7, g=-1, hp=38, fi=1, fo=600), L(CANNON, 0.0, (0.0, 1.6), p=-6, g=0, lp=900, fi=1, fo=800), L(ROCK, 0.0, p=-6, g=-3, fi=1, fo=200), bronze(0.0, i, p=-16.73, g=-2, secs=4.2, fo=3000),
            L(HEAVEN % "shut", 0.0, (0.0, 2.6), g=-9, hp=180, fi=10, fo=1300), *rubble(0.35, 5, 1.8, i, g=-13)], room=(3.4, 0.22), drive=3)
        cue(PAS + f"hd_rise_{i + 1}", 3.4, -16.5, [
            L(DOOR, 0.0, (0.13, 1.42), p=-9, g=-4, hp=45, lp=1600, fi=60, fo=600), *draught(0.0, 2.6, i + 1, g=0, p=-2, env=[[0, -4], [0.7, 0], [2.4, -14]]), *draught(0.5, 2.0, i + 2, g=-3, p=5, env=[[0, -8], [0.6, 0], [1.8, -14]], lp=7000), L(HEAVEN % "rise", 0.0, (0.0, 3.0), g=-2, hp=200, fi=30, fo=1200),
            *rubble(0.05, 5, 0.9, i, g=-9), bowl(0.9, ["D4", "A4", "D4"][i], 0, g=-10, secs=2.0, fo=1600)], room=(3.2, 0.24))
    # The whole sky goes in at that door.
    cue(PAS + "hd_draw", 16.0, -16.1, [
        L(HOWL, 0.0, (40, 56.6), p=-2, g=0, hp=75, lp=5000, fi=500, fo=800), L(ARWEN, 0.0, (20, 36.6), p=0, g=-4, hp=90, lp=9000, fi=500, fo=800), L(GALE, 0.0, (2, 9.9), p=2, g=-3, hp=70, fi=700, fo=1000), L(GALE, 7.6, (4, 12), p=1, g=-3, hp=70, fi=900, fo=1000),
        L(HEAVEN % "draw", 0.0, (0.0, 8.0), g=-3, hp=180, fi=60, fo=60), L(HEAVEN % "draw", 8.0, (0.0, 8.0), g=-3, hp=180, fi=60, fo=60), L(VOLCANO, 0.0, (6, 22), p=3, g=-8, fi=700, fo=900),
        *[L(TAP, 1.3 + 2.3 * k, (TAPS[k], TAPS[k] + 0.14), p=-4 + k % 3, g=-19, hp=150, fi=1, fo=80) for k in range(6)]], room=(2.0, 0.16), drive=2, loop=True)


def dead() -> None:
    for i in range(3):
        # The warmth goes out of the street. Frost runs along the joints of the paving, tick by tick and quicker, and up the foot of the walls.
        ticks = [L(CRACKLE, 0.25 + 2.2 * (k / 9.0) ** 0.75, (c, c + 0.16), p=3 + (k * 2 + i) % 5, g=-9 + 0.3 * k, hp=900, fi=1, fo=90) for k, c in enumerate([24.1, 44.2, 21.3, 10.3, 24.6, 27.9, 43.4, 19.4, 48.2, 24.9])]
        cue(PAS + f"dead_chill_{i + 1}", 4.6, -16.3, [
            *draught(0.0, 4.2, i, g=0, p=-5, env=[[0, -12], [1.4, 0], [4.2, -6]], lp=2600), L(BREATH, 0.3, (0.2, 2.4), p=-6, g=-5, hp=90, lp=3500, fi=500, fo=1000), *ticks, L(FROST, 0.8, p=-5, g=-13, hp=1200, fi=60, fo=800),
            *[L(ICES[(i + k) % 4], 0.9 + 0.55 * k, p=-7 - k, g=-13 - k, hp=250, lp=7000, fi=2, fo=300) for k in range(3)], L(MOAN % (1 + i), 1.2, p=-5, g=-15, hp=90, lp=1800, fi=500, fo=1000), shake(0.0, 2.9, i, -11, lp=180, fi=900, fo=1200)], room=(3.4, 0.26))
        # A house door bursts out of its frame, rimed with ice; what was behind it comes out cold.
        cue(PAS + f"dead_door_{i + 1}", 3.2, -14.8, [
            L(WOODS[i], 0.0, p=-5, g=0, hp=50, fi=1, fo=300), L(CRACK[i * 3], 0.0, p=-4, g=-1, fi=1, fo=300), L(CANNON, 0.0, (0.0, 1.0), p=-3, g=-3, lp=700, fi=1, fo=450), L(ICES[i], 0.01, p=-5, g=-3, hp=200, fi=1, fo=450), L(TIMBER[i % 2], 0.08, p=-4, g=-6, fo=450),
            *[L(PLANK[(i * 6 + k * 5) % 25], 0.2 + 0.17 * k, p=-3 + k, g=-12 - 2 * k, hp=120, fo=180) for k in range(3)], *draught(0.05, 2.7, i + 2, g=-5, p=-4, lp=3000), L(MOAN % (4 - i), 0.35, p=-3, g=-9, hp=100, lp=3000, fi=250, fo=1000), L(SPLINTERS[i], 0.3, p=-2, g=-15, hp=900, fo=500)], room=(2.6, 0.2), drive=2)
        cue(PAS + f"dead_recall_{i + 1}", 4.4, -16.8, [
            L(HOWL, 0.0, (60 + i * 12, 63.2 + i * 12), p=-4, g=0, hp=80, lp=2600, fi=900, fo=900, reverse=True), L(MOAN % (1 + i), 0.3, p=-4, g=-5, hp=90, lp=2800, fi=300, fo=800), L(MOAN % (4 - i), 1.5, p=-6, g=-6, hp=80, lp=2400, fi=300, fo=900),
            L(BREATH, 0.5, (0.2, 2.8), p=-5, g=-5, hp=90, lp=4000, fi=600, fo=900, reverse=True), bronze(0.6, 2, p=-16.73, g=-10, secs=3.4, fo=2400, lp=900)], room=(3.8, 0.3))
        # Doors along the street fall to one after another, and the ice lets go.
        cue(PAS + f"dead_close_{i + 1}", 3.4, -15.7, [
            *[L(WOODS[(i + k) % 3], [0.0, 0.31, 0.52, 0.94, 1.22, 1.66][k] + 0.02 * i, p=-5 + (k * 2 + i) % 4, g=-1.5 * k, hp=60, lp=6000 - 600 * k, fi=1, fo=300) for k in range(6)], L(CANNON, 0.0, (0.0, 0.8), p=-3, g=-6, lp=500, fi=1, fo=400),
            *[L(ICES[(i + k) % 4], 0.7 + 0.5 * k, p=-3 - k, g=-9 - 2 * k, hp=300, fi=1, fo=350) for k in range(3)], *draught(0.1, 2.9, i, g=-7, p=-5, lp=2200), L(POOL % 3, 1.6, p=-2, g=-20, hp=300, fo=400)], room=(2.4, 0.2))
    for i in range(4):
        cue(PAS + f"dead_creak_{i + 1}", 1.8, -17.9, [
            L(HANDLE if i % 2 else CREAK, 0.0, [(0.97, 1.74), None, (3.12, 3.43), None][i], p=[-6, -5, -8, -8][i], g=0, hp=80, lp=4500, fi=20, fo=300), L(PLANK[i * 5], 0.5, p=-4, g=-6, hp=90, fo=250), L(ICES[i], 0.1, p=-3, g=-11, hp=500, fi=1, fo=350), *draught(0.2, 1.4, i, g=-8, p=-4, lp=2600)], room=(2.2, 0.2))
    # As long as the doors stand open: a cold that comes up the street in breaths, ice that settles in it.
    cold = [24.1, 44.2, 21.3, 10.3, 27.9, 43.4, 19.4, 48.2, 30.9, 39.2, 24.9]
    cue(PAS + "dead_cold", 20.0, -24.0, [
        L(HOWL, 0.0, (40, 55), p=-7, g=0, hp=60, lp=1100, fi=1800, fo=1800), L(HOWL, 11.5, (88, 96), p=-8, g=-1, hp=60, lp=1000, fi=1800, fo=1800), L(WIND3, 0.0, (10, 30), p=-3, g=-9, hp=250, lp=2500, fi=900, fo=900), L(BREATH, 3.0, (0.2, 2.8), p=-8, g=-7, hp=70, lp=1800, fi=900, fo=1100),
        L(BREATH, 13.0, (0.2, 2.8), p=-9, g=-7, hp=70, lp=1800, fi=900, fo=1100), *[L(CRACKLE, 0.9 + 1.75 * k + [0, 0.4, 0.15][k % 3], (c, c + 0.16), p=2 + (k * 3) % 6, g=-15 - (k * 5) % 6, hp=900, fi=1, fo=90) for k, c in enumerate(cold)],
        L(ICES[1], 6.4, p=-9, g=-19, hp=200, lp=5000, fo=400), L(ICES[2], 16.2, p=-10, g=-20, hp=200, lp=5000, fo=400)], room=(3.4, 0.26), loop=True)


def far() -> None:
    for i in range(3):
        cue(f"ability/echo/voice_passage_{i + 1}", 6.5, -20.0, [L(RENDER + f"voice_passage_{i + 1}.wav", 0.0, (0.0, 6.4), g=0, hp=60, lp=5000, fi=60, fo=1800)], room=(5.0, 0.35), stereo=True)


def check() -> bool:
    """real_powers' bar for the blows, the loops and the weight; and every later blow comes to full (within 3 dB of its cue's loudest) on its frame."""
    import numpy as np
    import soundfile as sf
    good = rp.check()
    for path in rp.RECIPES:
        kind = path.rsplit("/", 1)[1].rstrip("0123456789").rstrip("_")
        if kind not in AT:
            continue
        x, sr = sf.read(str(OUT.parents[1].parent / "assets" / "audio" / (path + ".wav")), always_2d=True)
        x = x.mean(axis=1)
        n = int(sr * 0.02)
        level = 20 * np.log10(np.sqrt((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(axis=1)) + 1e-9)
        full = int(np.argmax(level > level.max() - 3)) * 0.02
        early = 0.6 if kind in YIELDS else 0.05  # (Skylift takes them at 1.4 s at level 1 and at 1.0 s at level 5: the climb is at full for both)
        if not -early <= full - AT[kind] <= 0.13:
            good = False
            print(f"{path.rsplit('/', 1)[1]:20s} at full at {full:.2f} s, not {AT[kind]}")
        if kind in YIELDS and kind != "wf_portal":
            after = level[int((AT[kind] + 0.2) / 0.02):].max() - level.max()
            if after > -7:
                good = False
                print(f"{path.rsplit('/', 1)[1]:20s} only {after:.1f} dB down when the blow falls")
    print("every moment on its frame" if good else "not good yet")
    return good


def main() -> None:
    rp.RECIPES.clear()
    for make in (skylift, windfall, hounds, hellmouth, deep, mirror, roads, ward, heaven, dead, far):
        make()
    for path, recipe in rp.RECIPES.items():
        stand(path, recipe)
    if "--list" in sys.argv:
        print("\n".join(sorted(p.rsplit("/", 1)[1] for p in rp.RECIPES)))
        return
    if "--check" in sys.argv:
        sys.exit(0 if check() else 1)
    for path, recipe in rp.RECIPES.items():
        dest = OUT / (path + ".json")
        dest.parent.mkdir(parents=True, exist_ok=True)
        layers = recipe.pop("layers")
        dest.write_text(json.dumps(recipe)[:-1] + ', "layers": [\n' + ",\n".join("  " + json.dumps(x) for x in layers) + "\n]}\n", encoding="utf-8", newline="\n")
    print("wrote", len(rp.RECIPES), "recipes")


if __name__ == "__main__":
    main()
