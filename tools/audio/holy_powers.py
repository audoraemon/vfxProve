"""The sounds of Dominion's and Decree's powers (docs/superpowers/specs/2027-01-01-holy-power-sounds.md): writes their foley recipes.

    python tools/audio/holy_powers.py            # write every recipe, then build with tools/audio/foley.py <cue> ...
    python tools/audio/holy_powers.py --list     # the cue files it writes, one per line
    python tools/audio/holy_powers.py --check    # measure the built files against the design's bar, exit 1 if one is under it

Dominion is a church waking: glass that rings, an organ, high voices. Decree is a law being cut: a chisel on stone, iron, one great bronze bell,
men on a single note. The organ and the choirs are rendered by tools/audio/music_render.py (church_*, voice_dominion_*, voice_decree_*); every other
source is a CC0 or public domain recording. A cue keeps the loudness it had ("lufs"), so the balance between powers stays as it was; only what leads up
to a great blow is softer than it was (q_voice, dom_strain, ed_roar), so that the blow stands out.
"""
from __future__ import annotations

import json
import sys

import real_powers as rp
from real_powers import BLASTM, BREAKS, BREATH, CAVE, CLOTH, CRACKLE, DOOR, DYNAMITE, FALLS, GALE, GRASS, L, OGA, OUT, RENDER, SAND, SHAKE, STAFF, STONES, VOLCANO, WALL, WIND1, WM, WOODS, cue, rubble

# ------------------------------------------------------------------------------------------------ the palette
# Glass: single strokes on one glass (C#6, 44 cents flat), so each can be tuned; stained glass breaking; sheets of it falling.
RING, RINGS = WM + "Binging_glass/Binging_glass.wav", [21.715, 23.495, 25.425, 27.145, 28.885, 34.085]
NOTE = {"D6": 1.44, "B5": -1.56, "A5": -3.56, "G5": -5.56, "F#5": -6.56, "F5": -7.56, "E5": -8.56, "Eb5": -9.56, "D5": -10.56, "B4": -13.56, "A4": -15.56, "F#4": -18.56, "D4": -22.56}
SMASH = [OGA + f"150-combat-sound-effects/150gameeffectsounds/03_explosions_destruction/BreakGlass_0{i}_s01.wav" for i in (1, 2, 3)]
BFH = OGA + "75-cc0-breaking-falling-hit-sfx/sfx_breaking_and_falling/bfh1_"
SHEETS = [BFH + f"glass_breaking_0{i}.ogg" for i in range(1, 7)]
SPLINTERS = [BFH + f"glass_falling_0{i}.ogg" for i in range(1, 5)]
ICE = OGA + "ice-breakingshattering/IceShatters_0/IceShatters/LedasLuzta33.ogg"
LITTLE = WM + "Soothing_jingling_little_bells_ambience/Soothing_jingling_little_bells_ambience.wav"  # little bells on a string
PEAL = WM + "Cathedralofthedowns/Cathedralofthedowns.wav"                                        # a cathedral's bells, far off
# Bronze: strokes on one great bell, a hair under G3 and D once it is brought down; the same bell humming by itself. The first two ring clean; the
# last three throb (two partials 7 Hz apart), so they only ever serve a third take or a second bell.
BRONZE, STROKES = WM + "Gong_or_bell_vibrant/Gong_or_bell_vibrant.wav", [39.8, 0.28, 30.13, 56.0, 46.84]
D3, D2 = -4.73, -16.73
# Stone: taps on stone one by one, stone ground on stone, gravel and chips.
TAP = WM + "Grinding_and_tapping_ro/Grinding_and_tapping_ro.wav"
# (stone dragged over stone, on and on: 13.1 to 18.6 s)
TAPS = [19.066, 19.376, 20.056, 21.406, 23.976, 25.546, 25.926, 30.886, 31.226, 11.985, 12.235, 12.505]
GRAVEL = WM + "Assorted_gravel_rock_and_stones/Assorted_gravel_rock_and_stones.wav"
CHIPS = [(14.3, 14.6), (17.3, 17.75), (26.66, 26.92), (8.67, 8.95), (21.11, 21.5), (25.6, 26.1)]
BOULDER, DROP = OGA + "moving-boulder/move_boulder_0.ogg", OGA + "moving-boulder/boulder_drop_0.ogg"
STICK = WM + "Rainstick_1_/Rainstick_1_.wav"                                                     # grit running, as long as it is wanted
# Iron: a chisel's ring, hammers, chains on a winch, a cage struck, a loose door of sheet iron, old hinges and clasps.
PING = OGA + "31-pings-and-metal-filing-sounds/pings_and_scrapes/pings and scrapes/pings and scrapes - Marker #%d.wav"
PERC = "lib:orchestra/VSCO-2-CE-1.1.0/Percussion/"
BRAKE = [PERC + f"BrakeDrum1_Hammer_v{i}_Sum.wav" for i in (3, 2, 1)]
ANVIL = [PERC + f"Anvil_Hit1_v{i}_Sum.wav" for i in (3, 2, 1)]
DRUM = [PERC + f"BDrumNewhit_v{i}_rr1_Sum.wav" for i in (6, 5, 7)]
GONG = PERC + "gongHit_fff.wav"
FORGE = OGA + "hammer-on-anvil/forger_0.ogg"
WINCH = OGA + "chain-winch-sounds/winch/winch - Marker #%d.wav"
CHAIN = [OGA + f"80-cc0-rpg-sfx/80-CC0-RPG-SFX_0/chain_0{i}.ogg" for i in (1, 2, 3)]
CAGE = WM + "Hitting_a_wire_cage/Hitting_a_wire_cage.wav"                                        # struck at 0.81 and 4.42 s
SHEET = WM + "Metal_cabinet_door_jarring/Metal_cabinet_door_jarring.wav"
CLASP, CLASP2 = WM + "Rusty_metal_door_clasp/Rusty_metal_door_clasp.wav", WM + "Rusty_metal_door_clasp_02/Rusty_metal_door_clasp_02.wav"
LOCK = WM + "Springlocked_cellar_door/Springlocked_cellar_door.wav"                              # the spring goes home at 4.23 s
IRONDOOR = OGA + "iron-door/iron_door_0.ogg"
METALS = [BFH + f"metal_falling_0{i}.ogg" for i in range(1, 6)]
THUMP = WM + "Metal_drop_thump/Metal_drop_thump.wav"
POLE = WM + "Hitting_wooden_pole/Hitting_wooden_pole.wav"
# Parchment, pen and book.
PEN = WM + "Writing_with_inkpen/Writing_with_inkpen.wav"
PAGES = WM + "Book_paper_pages_assorted/Book_paper_pages_assorted.wav"
LEAF = WM + "Turning_a_page/Turning_a_page.wav"
SHEAF = OGA + "various-paper-sound-effects/sounds_6/WAV/Paper %s.wav"
# Breath, wind, fire, water.
WINDY = WM + "Windy_breath/Windy_breath.wav"                                                      # long breaths: 0.2, 5.2 and 12.2 s
PANT = WM + "Heavy_breathing_2/Heavy_breathing_2.wav"
MAN = WM + "Breathing_man/Breathing_man.wav"
HEART = OGA + "heartbeat-sounds/heartbeat_slow_0.wav"
RUMBLE = OGA + "low-rumbling/low-rumbling-176033.mp3"
GUST, AIRWIND = OGA + "air-whoosh/whoosh2_0.wav", OGA + "wind/wind/wind/Wind3.ogg"
CREAK = OGA + "tree-creaking/tree_creak.flac"
SPLIT = OGA + "35-wooden-crackshitsdestructions/wood_impact/crack02.mp3.flac"
TIMBER = [BFH + f"wood_breaking_0{i}.ogg" for i in (1, 2)]
STEAM = WM + "Water_vaporizing_on_hot_stones/Water_vaporizing_on_hot_stones.wav"
HISS = [OGA + f"dialog-vocal-samples/whisper_{i}.ogg" for i in (1, 2, 3, 4)]
VOICES = [OGA + f"dialog-vocal-samples/{n}.ogg" for n in ("male_deep_2", "female_standard_1", "male_standard_1", "female_light_2", "male_deep_4", "quick_1", "female_standard_3", "male_deep_1")]
def quake(at: float, cut: tuple, g: float, lp: float = 260, p: float = 3.0, **more) -> dict:
    """The ground itself. Most of that recording lies where small speakers are silent, so it is heard a little higher."""
    return L(SHAKE, at, cut, p=p, g=g, hp=62, lp=lp, **more)


DOM, DEC = "ability/dominion/", "ability/decree/"

rp.HITS.update({
    "dom_speak": (0.35, 1.2, -5), "dom_crack": (0.06, 0.35, -7), "dom_break": (0.10, 0.6, -6), "er_crash": (0.10, 0.6, -6), "er_spring": (0.06, 0.4, -7), "ed_tear": (0.14, 0.7, -5),
    "cg_shut": (0.12, 0.7, -6), "cg_clang": (0.05, 0.4, -7), "q_sealed_hit": (0.12, 0.7, -4), "br_return": (0.14, 0.5, -7),
})
rp.AIR.update({"ed_tear": 3, "er_crash": 3, "br_return": 3, "cg_shut": 2, "er_fold": 3, "q_sealed_hit": 5})
## The cues whose blow comes later than their start, where the picture strikes: seconds.
AT = {"q_noleave": 0.6, "br_hush": 0.5, "q_redefine": 0.35, "q_bound": 0.45, "di_bell": 0.85, "fe_posts": 0.8, "cg_rise": 0.8, "q_sealed": 0.6}


def stand(path: str, recipe: dict) -> None:
    """A later blow stands over what comes before it and over its own tail."""
    at = AT.get(path.rsplit("/", 1)[1].rstrip("0123456789").rstrip("_"))
    if at is not None:
        recipe["env"] = [[0, -2], [at - 0.03, -2], [at, 0], [at + 0.15, 0], [at + 0.7, -4], [at + 2.5, -6]]


def glass(at: float, note: str, take: int, g: float = 0.0, fo: float = 900.0, **more) -> dict:
    """One ring of glass on `note`."""
    t = RINGS[take % 6]
    return L(RING, at, (t, t + 1.55), p=NOTE[note], g=g, hp=more.pop("hp", 180), fi=1, fo=fo, **more)


def panes(at: float, span: float, notes: list, take: int, g: float = -4.0, up: float = 3.0) -> list:
    """Panes of a window lighting one after another: a ring for each of `notes`, from `at` over `span`, a little louder each time."""
    n = max(1, len(notes) - 1)
    return [glass(at + span * (k / n) ** 0.85 + 0.012 * ((take + k) % 3), x, take + k, g + up * (k / n - 1.0), fo=700) for k, x in enumerate(notes)]


def splinters(at: float, count: int, spread: float, take: int, g: float = -8.0, p: float = -4.0) -> list:
    """Glass coming down on stone, sparser and softer as it goes."""
    return [L((SPLINTERS + SHEETS)[(take * 3 + k * 2) % 8], at + spread * (k / max(1, count - 1)) ** 1.3, p=p - (take + k) % 4, g=g - 9.0 * k / max(1, count - 1), hp=200, lp=11000, fo=260)
            for k in range(count)]


def bronze(at: float, take: int, p: float = D3, g: float = 0.0, secs: float = 4.5, fo: float = 2200.0, **more) -> dict:
    """A stroke on the great bell."""
    t = STROKES[take % 5]
    return L(BRONZE, at, (t, t + secs * 2 ** (p / 12.0)), p=p, g=g, hp=more.pop("hp", 45), fi=1, fo=fo, **more)


def chisel(at: float, strokes: int, every: float, take: int, g: float = -3.0) -> list:
    """A chisel nobody holds, cutting a law into the paving: each stroke a tap of stone, the iron's short ring and chips; then the grit runs off."""
    out = []
    for k in range(strokes):
        t = at + every * k + 0.009 * ((take * 7 + k * 5) % 3)
        a = TAPS[(take * 5 + k * 3) % 12]
        soft = -1.5 * ((take + k * 2) % 3)
        out += [L(TAP, t, (a, a + 0.16), p=[3.0, 1.0, 4.5, 2.0][(k + take) % 4], g=g + soft, hp=90, fi=1, fo=70),
                L(PING % [3, 5, 6, 8, 9][(take + k) % 5], t, (0.0, 0.5), p=-13.0 - (k * 2 + take) % 4, g=g - 11.0 + soft, hp=900, lp=8000, fi=1, fo=300)]
        c = CHIPS[(take + k) % 6]
        out.append(L(GRAVEL, t + 0.03, c, p=1.0, g=g - 13.0 + soft, hp=500, fi=3, fo=150))
    out.append(L(STICK, at + every, (3.0 + take * 5, 3.0 + take * 5 + every * strokes + 0.7), p=-2, g=g - 20.0, hp=1200, lp=9000, fi=80, fo=600))
    return out


# ------------------------------------------------------------------------------------------------ Dominion
def dominion_small() -> None:
    for i in range(3):
        # Mind Whisper: almost nothing, on purpose. A breath with words nobody can make out, one ring of glass, the mind turning.
        cue(f"ability/quiet/q_whisper_{i + 1}", 2.0, -17.35, [
            L(HISS[i], 0.0, p=-3, g=0, hp=160, lp=7500, fo=250), L(HISS[(i + 1) % 4], 0.34, p=-5, g=-3, hp=140, lp=6000, fo=300), L(HISS[(i + 2) % 4], 0.72, p=-4, g=-7, hp=160, lp=5000, fo=300),
            L(WINDY, 0.0, (5.3 + i * 2, 7.1 + i * 2), p=-2, g=-9, hp=200, lp=3500, fi=450, fo=900), glass(0.16, "A5", i, -16, fo=1200),
            L(RENDER + "church_calm.wav", 0.1, (3 + i * 4, 5 + i * 4), g=-15, hp=200, lp=4000, fi=500, fo=900)], room=(2.8, 0.24))
        cue(DOM + f"dom_turn_{i + 1}", 2.2, -19.2, [
            glass(0.0, ["D5", "A4", "D5"][i], i, 0, fo=1300), glass(0.05, ["A5", "D5", "F#5"][i], i + 2, -7, fo=1200), L(WINDY, 0.0, (12.3 + i, 13.9 + i), g=-9, hp=220, lp=3000, fi=250, fo=900),
            L(HISS[(i + 2) % 4], 0.3, p=-4, g=-12, hp=160, lp=5000, fo=250)], room=(3.0, 0.24))
        cue(DOM + f"dom_release_{i + 1}", 2.0, -19.5, [
            L(WINDY, 0.0, (0.3 + i * 0.7, 2.0 + i * 0.7), p=-1, g=0, hp=180, lp=4000, fi=60, fo=1400), glass(0.06, ["A4", "F#4", "A4"][i], i + 1, -5, fo=1300)], room=(2.6, 0.2))
        # Discord: an eddy of dust, straw and scraps, and a quarrel in it: two notes a half tone apart, voices that talk across each other.
        cue(f"ability/quiet/q_discord_{i + 1}", 2.4, -17.3, [
            L(GALE, 0.0, (40 + i * 11, 42.4 + i * 11), p=3, g=-1, hp=180, lp=6000, fi=250, fo=900, wobble=[4.0 + i * 0.7, 9]), L(SHEAF % f"Crushed - {1 + i % 2}", 0.1 + i * 0.08, p=-2, g=-7, hp=300, lp=8000, fo=300),
            L(SAND, 0.0, g=-9, hp=300, lp=8000, fi=150, fo=700), L(GRASS, 0.2, (5 + i * 6, 7 + i * 6), p=2, g=-10, hp=600, fi=200, fo=800),
            glass(0.05, "D5", i, -7, fo=1300), glass(0.08, "Eb5", i + 3, -8, fo=1300),
            *[L(VOICES[(i * 3 + k) % 8], 0.3 + k * 0.17 + 0.03 * ((i + k) % 3), p=-3.0 + (k * 2 + i) % 5, g=-9.0 - (k % 3) * 2, hp=180, lp=4500, fo=160) for k in range(7)]], room=(1.6, 0.16))
        # Madness Bloom: dark flowers push out of the paving: stone splits, roots creak up, a breath of dust, a heart under it.
        cue(f"ability/quiet/q_madness_{i + 1}", 2.4, -17.0, [
            L(BREAKS[i], 0.02, p=-5, g=-3, hp=60, lp=6000, fo=300), L(BREAKS[(i + 1) % 3], 0.34, p=-3, g=-7, hp=70, lp=6000, fo=250), L(BREAKS[(i + 2) % 3], 0.62, p=-2, g=-10, hp=80, lp=6000, fo=250),
            L(CREAK, 0.05, [(0.95, 1.9), (3.1, 3.7), (0.5, 1.2)][i], p=-7, g=-5, hp=70, lp=3500, fi=40, fo=300), *rubble(0.1, 4, 0.9, i, g=-12, p=-1),
            L(BREATH, 0.55, (0.2 + i * 0.3, 1.9 + i * 0.3), p=-4, g=-4, hp=120, lp=5000, fi=200, fo=900), L(HEART, 0.5, (0.0, 1.7), p=-2, g=-5, hp=40, lp=400, fo=400), L(SAND, 0.6, g=-14, hp=800, fi=150, fo=700),
            glass(0.55, "F5", i, -15, fo=1100), glass(0.6, "E5", i + 2, -15, fo=1100)], room=(2.0, 0.18))


def wisp() -> None:
    for i in range(3):
        # A cold flame: a flame's own flutter without its weight, glass over it, dew.
        flame = STAFF % [22, 25, 22][i]
        cue(f"ability/quiet/q_wisp_{i + 1}", 4.0, -17.7, [
            L(flame, 0.0, (0.3 + i * 1.5, 3.9 + i * 1.5), p=4, g=-3, hp=260, lp=5000, fi=120, fo=2200), *panes(0.0, 0.7, [["A4", "D5", "A5", "D6"], ["F#4", "B4", "F#5", "B5"], ["A4", "E5", "A5", "D6"]][i], i, g=-2),
            L(RENDER + "dom_choir_wisp.wav", 0.1, (0.0, 3.6), g=-5, hp=180, lp=6000, fi=150, fo=1600), L(WINDY, 0.0, (5.3 + i, 8.3 + i), p=3, g=-14, hp=400, lp=6000, fi=300, fo=1800)], room=(3.2, 0.24))
        cue(DOM + f"wisp_enthrall_{i + 1}", 5.0, -18.07, [
            L(flame, 0.0, (0.3 + i * 1.5, 4.9 + i * 1.5), p=1, g=-4, hp=160, lp=4500, fi=200, fo=2600), L(RENDER + "dom_choir_enthrall.wav", 0.0, (0.0, 4.6), g=-1, hp=90, lp=7000, fi=60, fo=2000),
            *panes(0.0, 1.1, [["D5", "A5", "D6"], ["B4", "F#5", "B5"], ["A4", "E5", "A5"]][i], i, g=-5), L(HEART, 0.1, (0.0, 1.8), p=-1, g=-10, hp=40, lp=300, fo=300), L(HEART, 2.1, (0.0, 1.8), p=-1, g=-13, hp=40, lp=300, fo=300)], room=(3.4, 0.26))
        cue(DOM + f"wisp_take_{i + 1}", 1.0, -19.8, [
            glass(0.0, ["D5", "F#5", "A5"][i], i, 0, fo=700), L(STAFF % [1, 3, 19][i], 0.0, (0.0, 0.7), p=5, g=-6, hp=300, lp=6000, fo=350), L(BREATH, 0.0, (0.25, 0.8), p=1, g=-9, hp=300, lp=5000, fi=30, fo=300)], room=(2.0, 0.2))
        cue(DOM + f"wisp_out_{i + 1}", 2.2, -19.4, [
            L(WINDY, 0.0, (0.25 + i * 0.6, 1.1 + i * 0.6), p=2, g=-2, hp=250, lp=5000, fi=10, fo=500), L(STEAM, 0.12, (0.3 + i, 2.1 + i), g=-13, hp=1200, fi=60, fo=1200),
            glass(0.04, ["A4", "F#4", "D5"][i], i + 2, 0, fo=1300), glass(0.3, ["F#4", "D4", "A4"][i], i + 4, -6, fo=1300)], room=(2.8, 0.22))
    cue(DOM + "wisp_hum", 12.0, -21.15, [
        L(STAFF % 22, 0.0, (0.3, 11.4), p=2, g=-3, hp=200, lp=3200, fi=2500, fo=2500), L(STAFF % 22, 6.0, (0.3, 9.0), p=3, g=-4, hp=220, lp=3200, fi=2500, fo=2500),
        L(RENDER + "church_calm.wav", 0.0, (1.0, 14.5), g=-7, hp=200, lp=3500, fi=2500, fo=2500), glass(1.4, "D5", 0, -13, fo=1300), glass(4.1, "A5", 1, -15, fo=1300), glass(6.6, "F#5", 2, -14, fo=1300), glass(9.3, "A4", 3, -12, fo=1300)],
        room=(3.0, 0.22), loop=True)


def dominion_windows() -> None:
    for i in range(3):
        draw, blaze, dark = (RENDER + f"church_{n}_{i + 1}.wav" for n in ("draw", "blaze", "dark"))
        # Clear Mind: pale light through bull's-eye glass. The panes open over 0.9 s, low and round; then the calm spreads like a ring on water.
        cue(f"ability/quiet/q_clearmind_{i + 1}", 3.6, -17.9, [
            *panes(0.0, 0.85, [["D4", "A4", "D5", "F#5", "A5"], ["F#4", "A4", "D5", "A5", "D6"], ["D4", "G5", "B4", "D5", "B5"]][i], i, g=-1), L(draw, 0.0, (0.0, 3.4), g=-3, hp=80, lp=5000, fi=150, fo=1500),
            L(WINDY, 0.0, (12.4 + i, 14.9 + i), p=-2, g=-12, hp=160, lp=2500, fi=600, fo=1500)], room=(3.6, 0.26))
        cue(DOM + f"dom_trance_{i + 1}", 3.0, -20.3, [
            glass(0.0, ["D4", "A4", "D4"][i], i, 0, fo=1400), glass(0.0, ["A4", "D5", "B4"][i], i + 1, -4, fo=1300, wobble=[2.6, 8]), glass(0.45, "D5", i + 2, -9, fo=1300, wobble=[2.2, 8]), glass(0.95, "A4", i + 3, -13, fo=1300, wobble=[1.8, 8]),
            bronze(0.0, 0, p=D3, g=-9, secs=2.8, fo=1800, lp=900), L(RENDER + "church_calm.wav", 0.0, (2 + i * 4, 5 + i * 4), g=-6, hp=120, lp=3000, fi=250, fo=1700)], room=(3.8, 0.28))
        # Saint or Sinner: a medallion draws together on the chosen. A saint stands in sunlight, a cathedral's bells far off; a sinner in red.
        cue(f"ability/quiet/q_saint_{i + 1}", 3.6, -16.05, [
            L(draw, 0.0, (0.0, 3.5), g=-1, hp=70, lp=9000, fi=60, fo=1400), L(blaze, 0.86, (0.0, 2.7), g=-4, hp=70, lp=9000, fi=10, fo=1500), *panes(0.05, 0.8, [["A4", "D5", "F#5", "D6"], ["F#4", "A4", "D5", "A5"], ["B4", "D5", "G5", "B5"]][i], i, g=-6),
            L(PEAL, 0.9, (1.15 + i * 5, 3.7 + i * 5), g=-15, hp=300, lp=5000, fi=200, fo=1500)], room=(3.4, 0.22))
        cue(DOM + f"dom_sinner_{i + 1}", 3.6, -16.5, [
            L(dark, 0.0, (0.0, 3.5), g=0, hp=40, lp=6000, fi=30, fo=1400), bronze(0.86, i, p=D2 + 3, g=-5, secs=2.7, fo=1600, lp=2400), L(STAFF % [4, 19, 4][i], 0.1, [(1.4, 2.7), (0.0, 1.3), (2.5, 3.8)][i], p=-5, g=-9, hp=60, lp=3000, fi=250, fo=700),
            L(HISS[i], 0.45, p=-7, g=-15, hp=120, lp=4000, fo=300), glass(0.3, "F5", i, -13), glass(0.55, "E5", i + 1, -12)], room=(3.4, 0.24))
        cue(DOM + f"dom_bind_{i + 1}", 1.8, -19.9, [
            L(DRUM[i], 0.0, p=-2, g=-2, hp=45, lp=500, fo=600), glass(0.0, ["D5", "A4", "B4"][i], i, -2, fo=1200), L(HEART, 0.12, (0.0, 1.5), p=-1, g=-5, hp=45, lp=500, fo=400), L(BREATH, 0.0, (0.3, 1.5), p=-3, g=-12, hp=200, lp=3000, fi=40, fo=700)], room=(2.6, 0.2))
        # Sacred Sanctuary: a cloister's window opens; at one second the guards take their ground and the wall stands.
        cue(f"ability/quiet/q_sanctuary_{i + 1}", 4.0, -16.7, [
            L(draw, 0.0, (0.0, 3.9), g=-1, hp=45, lp=8000, fi=80, fo=1600), *panes(0.0, 0.95, [["D4", "A4", "D5", "A5", "D6"], ["A4", "D5", "F#5", "A5", "D6"], ["G5", "B4", "D5", "G5", "B5"]][i], i, g=-5),
            L(RENDER + "church_ward.wav", 0.5, (0.6 + i * 3.4, 4.0 + i * 3.4), g=-6, hp=45, lp=3500, fi=500, fo=1600)], room=(3.8, 0.26))
        stamps = [(0.095, 0.3), (1.285, 1.6), (3.145, 3.36), (3.555, 3.77), (1.885, 2.2)]
        cue(DOM + f"dom_wall_{i + 1}", 3.0, -18.1, [
            *[L(POLE, 0.012 * k, stamps[(i + k) % 5], p=-9 - k, g=-4 - k, hp=50, lp=3500, fi=1, fo=160) for k in range(4)], L(DRUM[i], 0.0, p=-3, g=-3, hp=45, lp=400, fo=700), L(DOOR, 0.0, (0.14, 1.3), p=-4, g=-8, hp=50, lp=2500, fi=5, fo=700),
            L(blaze, 0.0, (0.0, 2.9), g=-3, hp=60, lp=5000, fi=4, fo=1500), glass(0.0, ["D5", "A4", "B4"][i], i, -6, fo=1300)], room=(3.4, 0.24))
        # Anathema, cursed: the light falls cold and its panes die one by one, lower and lower; ash lifts off the houses.
        down = [["A5", "F5", "D5", "Eb5", "A4"], ["G5", "Eb5", "B4", "F5", "A4"], ["B5", "F5", "E5", "B4", "F#4"]][i]
        cue(f"ability/quiet/q_anathema_{i + 1}", 3.4, -17.4, [
            L(dark, 0.0, (0.0, 3.3), g=-1, hp=40, lp=5000, fi=60, fo=1300), bronze(0.0, i + 1, p=D2, g=-3, secs=3.2, fo=1800, lp=2000), *[glass(0.15 + k * 0.42, x, i + k, -7 - k, fo=500) for k, x in enumerate(down)],
            *[L(SHEETS[(i + k * 2) % 6], 0.3 + k * 0.42, p=-6, g=-19, hp=500, lp=7000, fo=150) for k in range(4)], L(WIND1, 0.6, (12 + i * 5, 14.7 + i * 5), p=-2, g=-9, hp=100, lp=3000, fi=600, fo=1100), L(SAND, 1.2, g=-17, hp=900, fi=300, fo=800)], room=(3.6, 0.26))
        # Hallowed: the window of gold, and the bells of a feast day.
        cue(DOM + f"dom_hallowed_{i + 1}", 3.4, -16.5, [
            L(draw, 0.0, (0.0, 3.3), g=-2, hp=60, lp=9000, fi=40, fo=1300), L(blaze, 0.95, (0.0, 2.4), g=-3, hp=60, lp=9000, fi=10, fo=1200), L(PEAL, 0.0, (2.0 + i * 6, 5.3 + i * 6), g=-9, hp=250, lp=7000, fi=120, fo=1400),
            bronze(0.0, i, p=D3, g=-8, secs=3.2, fo=1800), *panes(0.0, 0.9, ["D5", "F#5", "A5", "D6"], i, g=-8)], room=(3.4, 0.24))
        cue(DOM + f"dom_mark_{i + 1}", 2.6, -19.3, [
            bronze(0.0, [0, 1, 2][i], p=D3, g=0, secs=2.5, fo=1700, lp=3000), L(DRUM[i], 0.0, p=-2, g=-5, hp=45, lp=400, fo=600), L(DOOR, 0.0, (0.14, 1.2), p=-5, g=-9, hp=50, lp=2000, fi=5, fo=600), glass(0.0, "D5", i, -10, fo=1200)], room=(3.2, 0.24))
        # Voice of God: the rose lights ring by ring, everyone holds their breath, and then the whole church speaks.
        rose = [["D4", "A4", "D5", "F#5"], ["A4", "D5", "F#5", "A5"], ["B4", "D5", "G5", "B5"]][i]
        cue(f"ability/quiet/q_voice_{i + 1}", 2.2, -20.5, [
            *[glass(k * 0.4, x, i + k, -4 + k, fo=800) for k, x in enumerate(rose)], *[glass(k * 0.4 + 0.02, "D6", i + k + 2, -15 + k * 2, fo=600) for k in range(4)],
            L(RENDER + "dom_choir_murmur.wav", 0.0, (0.0, 2.1), g=-4, hp=90, lp=5000, fi=150, fo=400), L("lib:orchestra/VSCO-2-CE-1.1.0/Keys/Organ/Quiet/NT5_PedalQuiet_064_rr1.wav", 0.0, (0.6, 2.9), p=2, g=-7, hp=45, lp=900, fi=700, fo=450),
            L(WINDY, 0.5, (0.4 + i * 0.5, 1.6 + i * 0.5), p=1, g=-9, hp=200, lp=5000, fi=5, fo=150, reverse=True)], room=(3.2, 0.22), env=[[0, -7], [1.3, 0], [1.6, -3]])
        cue(DOM + f"dom_speak_{i + 1}", 5.0, -14.8, [
            L(blaze, 0.0, (0.0, 4.9), g=0, hp=35, fi=1, fo=2200), L(RENDER + "dom_choir_voice.wav", 0.0, (0.0, 3.4), g=-5, hp=60, fi=2, fo=1500), bronze(0.0, i, p=D2, g=-3, secs=4.6, fo=2600), L(BLASTM, 0.0, (0.0, 0.5), p=-i, g=-6, hp=1500, fi=1, fo=250),
            L(DYNAMITE, 0.0, (1.626, 2.9), p=-3, g=0, lp=260, fi=1, fo=700), L(rp.TH3, 0.1, (193.5 + i, 198.0 + i), g=-13, lp=600, fi=200, fo=2200), glass(0.0, "D5", i, -12), glass(0.0, "D6", i + 1, -14)], room=(4.2, 0.24))
    # What stays while a window stands: the calm of Clear Mind, the cloister of Sanctuary.
    cue(DOM + "dom_hold_calm", 14.0, -22.0, [
        L(RENDER + "church_calm.wav", 0.0, (0.2, 15.9), g=0, hp=90, lp=3200, fi=1700, fo=1700), glass(0.9, "D5", 0, -11, fo=1400, wobble=[1.3, 9]), glass(3.2, "A4", 1, -9, fo=1400, wobble=[1.1, 9]), glass(6.1, "F#5", 2, -13, fo=1400, wobble=[1.4, 9]),
        glass(8.4, "D5", 3, -11, fo=1400, wobble=[1.2, 9]), glass(11.3, "A4", 4, -10, fo=1400, wobble=[1.0, 9]), L(WINDY, 0.0, (5.3, 11.3), p=-4, g=-15, hp=120, lp=1800, fi=1800, fo=1800), L(WINDY, 7.0, (12.4, 19.3), p=-4, g=-15, hp=120, lp=1800, fi=1800, fo=1800)],
        room=(4.0, 0.3), loop=True)
    cue(DOM + "dom_hold_ward", 14.0, -22.0, [
        L(RENDER + "church_ward.wav", 0.0, (0.2, 15.9), g=0, hp=45, lp=2600, fi=1700, fo=1700), bronze(0.6, 0, p=D3, g=-13, secs=5.0, fo=3200, lp=1200), bronze(7.6, 1, p=D3, g=-14, secs=5.0, fo=3200, lp=1200), glass(4.0, "A4", 2, -17, fo=1400), glass(11.0, "D5", 4, -18, fo=1400)],
        room=(4.0, 0.28), loop=True)
    for i in range(3):
        # A cloud draws over the window: the organ lets go of its breath and the light is gone.
        cue(DOM + f"dom_close_{i + 1}", 3.0, -21.0, [
            L(RENDER + "church_calm.wav", 0.0, (2.5 + i * 4, 5.3 + i * 4), p=-1, g=0, hp=90, lp=2400, fi=250, fo=2300), glass(0.1, ["A4", "F#4", "B4"][i], i, -4, fo=1400), glass(0.55, ["F#4", "D4", "F#4"][i], i + 2, -6, fo=1400), glass(1.1, "D4", i + 3, -8, fo=1400),
            L(WINDY, 0.0, (12.4 + i, 15.0 + i), p=-3, g=-7, hp=120, lp=1800, fi=700, fo=1500)], room=(3.6, 0.26))


def schism() -> None:
    for i in range(3):
        torn, blaze, dark = (RENDER + f"church_{n}_{i + 1}.wav" for n in ("torn", "blaze", "dark"))
        # The wheel window strains: a chord pulled a half tone apart, lead and glass complaining, the ground with them, up to the break at 1.8 s.
        cue(DOM + f"dom_strain_{i + 1}", 2.2, -18.0, [
            L(torn, 0.0, (0.0, 2.1), g=0, hp=40, lp=8000, fi=150, fo=250), L(CLASP, 0.15 + i * 0.1, [(4.9, 5.33), (0.56, 0.88), (10.03, 10.28)][i], p=-7, g=-10, hp=150, lp=6000, fi=30, fo=150),
            L(CREAK, 0.5, [(0.95, 1.8), (3.1, 3.5), (0.5, 1.2)][i], p=-4, g=-8, hp=100, lp=5000, fi=100, fo=200), *[L(SHEETS[(i + k) % 6], 0.35 + 1.35 * (k / 6) ** 0.7, p=-2 - k % 3, g=-17 + k * 1.2, hp=500, lp=10000, fo=110) for k in range(7)],
            quake(0.0, (1.0 + i, 3.1 + i), g=-5, lp=220, fi=900, fo=250)], room=(1.6, 0.14), env=[[0, -12], [1.2, -3], [1.75, 0]])
        cue(DOM + f"dom_crack_{i + 1}", 2.0, -15.0, [
            L(SMASH[i], 0.0, p=-4, g=0, hp=200, fi=1, fo=300), L(BREAKS[i], 0.0, p=-2, g=-3, hp=60, lp=9000, fi=1, fo=250), L(DYNAMITE, 0.0, (1.626, 2.5), p=-1, g=0, lp=300, fi=1, fo=450), L(BLASTM, 0.0, (0.0, 0.4), g=-9, hp=1800, fi=1, fo=200), L(SPLIT, 0.0, p=-4, g=-6, hp=100, fi=1, fo=200),
            glass(0.0, ["Eb5", "F5", "E5"][i], i, -9), *splinters(0.12, 4, 0.9, i, g=-11), L(RENDER + "dom_choir_crack.wav", 0.0, (0.0, 1.6), g=-9, hp=90, lp=6000, fo=800)], room=(2.4, 0.18))
        # It breaks: one half gold, one half blood red. A great window comes down, the crack runs through the paving, both chords at once.
        cue(DOM + f"dom_break_{i + 1}", 4.6, -14.8, [
            L(SMASH[(i + 2) % 3], 0.0, p=-3, g=-1, hp=130, fi=1, fo=500), L(SMASH[(i + 1) % 3], 0.02, p=-7, g=-2, hp=110, fi=1, fo=500), L(SHEETS[i], 0.05, p=-5, g=-4, hp=150, fo=400), L(ICE, 0.03, (0.0, 1.2), p=-6, g=-6, hp=140, fi=1, fo=500),
            L(DYNAMITE, 0.0, (1.626, 3.0), p=-3, g=3, lp=320, fi=1, fo=900), L(DRUM[i], 0.0, p=-3, g=-1, hp=45, lp=260, fi=1, fo=900), L(CAVE, 0.05, [(0.3, 1.9), (2.0, 3.5), (1.2, 2.8)][i], p=-3, g=-7, hp=60, lp=6000, fo=800), L(BLASTM, 0.0, (0.0, 0.5), g=-8, hp=1500, fi=1, fo=250),
            *splinters(0.3, 8, 2.9, i, g=-8), *rubble(0.35, 4, 1.8, i, g=-13), L(blaze, 0.02, (0.0, 4.4), g=-7, hp=60, lp=8000, fi=2, fo=2000), L(dark, 0.02, (0.9, 5.3), g=-7, hp=40, lp=5000, fi=40, fo=2000)], room=(3.4, 0.22))


# ------------------------------------------------------------------------------------------------ Decree
def leaving() -> None:
    for i in range(3):
        # Leaving Is Prohibited: the law is cut, and at 0.6 s a dome of amber closes over it with the great bell.
        cue(f"ability/quiet/q_noleave_{i + 1}", 3.2, -17.2, [
            *chisel(0.0, 4, 0.135, i, g=-5), bronze(0.6, i, p=D3, g=0, secs=2.5, fo=1500), L(DRUM[i], 0.6, p=-2, g=-2, hp=45, lp=300, fi=1, fo=700), L(DROP, 0.6, p=-3, g=-4, hp=50, lp=3000, fi=1, fo=250),
            glass(0.6, ["D5", "A4", "D5"][i], i, -6, fo=1300), glass(0.62, ["A4", "D4", "F#4"][i], i + 1, -7, fo=1300), L(DOOR, 0.3, (0.3, 1.4), p=-6, g=-10, hp=50, lp=1800, fi=150, fo=500)], room=(2.6, 0.2))
        # Turned back at the edge: the amber rings, thick, not like a pane.
        cue(DEC + f"law_turn_{i + 1}", 1.3, -19.0, [
            glass(0.0, ["D5", "A4", "F#4"][i], i, 0, fo=900), glass(0.0, ["A4", "F#4", "D4"][i], i + 2, -3, fo=900), bronze(0.0, 0, p=D3 + 7, g=-9, secs=1.2, fo=700, lp=2500), L(TAP, 0.0, (TAPS[i * 2], TAPS[i * 2] + 0.16), p=-5, g=-5, hp=60, fi=1, fo=80)], room=(1.8, 0.18))
        # The law ends: the amber cracks, and falls to the ground in lumps.
        cue(DEC + f"law_crack_{i + 1}", 2.8, -17.27, [
            L(ICE, 0.0, (0.0, 1.0), p=-7 - i, g=0, hp=90, lp=8000, fi=1, fo=400), L(SHEETS[i], 0.03, p=-8, g=-5, hp=120, lp=7000, fo=300), L(SPLIT, 0.0, p=-6, g=-6, hp=80, lp=6000, fi=1, fo=200), glass(0.0, "Eb5", i, -11, fo=500),
            *[L(FALLS[(i * 3 + k * 2) % 9], 0.45 + 0.09 * k + 0.02 * ((i + k) % 3), p=-5 + k % 4, g=-4 - k * 1.3, hp=55, lp=5500, fo=180) for k in range(7)], *[L(SPLINTERS[(i + k) % 4], 0.5 + k * 0.17, p=-9, g=-10 - k * 2, hp=150, lp=6000, fo=250) for k in range(4)],
            L(DROP, 0.5, p=-2, g=-5, hp=55, lp=2500, fo=250)], room=(2.0, 0.18))
    cue(DEC + "law_hum", 12.0, -14.18, [
        L(BRONZE, 0.0, (15.0, 28.9), p=7, g=0, hp=60, lp=1500, fi=1700, fo=1700), L(BRONZE, 6.0, (16.0, 24.0), p=7.1, g=-4, hp=60, lp=1200, fi=2500, fo=2500), L(RENDER + "voice_decree_1.wav", 0.5, (0.3, 6.2), g=-9, hp=90, lp=1000, fi=2000, fo=2500),
        L(RENDER + "voice_decree_1.wav", 6.4, (0.3, 6.2), g=-9, hp=90, lp=1000, fi=2000, fo=2500), L(RENDER + "church_ward.wav", 0.0, (0.5, 14.0), g=-8, hp=50, lp=500, fi=1700, fo=1700), glass(3.0, "D5", 1, -20, fo=1300), glass(9.1, "A4", 4, -19, fo=1300)],
        room=(3.0, 0.2), loop=True)


def breathing() -> None:
    gasps = [(11.0, 11.5), (14.44, 14.95), (27.96, 28.6)]
    breaths = [((4.4, 4.75), (5.45, 6.0)), ((8.65, 9.15), (12.05, 12.7)), ((22.48, 22.85), (25.85, 26.35))]
    for i in range(3):
        # Breathing Is Prohibited: the law is cut while the air rushes out, and at half a second there is none: a shut thud, and a heart.
        cue(DEC + f"br_hush_{i + 1}", 3.0, -18.0, [
            L(GUST, 0.0, (0.35, 0.95), p=-1 - i, g=0, hp=120, lp=8000, fi=5, fo=10, reverse=True), L(WINDY, 0.0, (0.3 + i * 0.6, 0.8 + i * 0.6), p=2, g=-4, hp=150, lp=7000, fi=10, fo=20, reverse=True), *chisel(0.0, 3, 0.14, i, g=-9),
            L(DRUM[i], 0.5, p=-4, g=-1, hp=45, lp=260, fi=1, fo=900), L(DOOR, 0.5, (0.9, 1.5), p=-7, g=-7, hp=50, lp=900, fi=2, fo=400), L(HEART, 0.75, (0.0, 1.8), p=-2, g=-4, hp=45, lp=300, fi=40, fo=500),
            bronze(0.5, 1, p=D2 + 5, g=-9, secs=2.3, fo=1500, lp=420)], room=(1.4, 0.1))
        cue(DEC + f"br_gasp_{i + 1}", 0.9, -16.9, [
            L(PANT, 0.0, gasps[i], p=[0, -1.5, 1][i], g=0, hp=320, lp=6000, fi=8, fo=120), L(OGA + "breathing-tired/breathing tired.wav", 0.02, (0.12, 0.5), p=-1 + i, g=-5, hp=400, lp=5000, fi=20, fo=120)], room=(0.7, 0.06))
        cue(DEC + f"br_breathe_{i + 1}", 1.3, -17.3, [
            L(PANT, 0.0, breaths[i][0], g=-1, hp=280, lp=6000, fi=15, fo=120), L(PANT, 0.5, breaths[i][1], p=-1, g=-2, hp=250, lp=5000, fi=30, fo=250), L(OGA + "breathing-tired/breathing tired.wav", 0.02, (0.07, 0.75), p=-2 + i, g=-5, hp=300, lp=5000, fi=30, fo=200)], room=(0.8, 0.06))
        # The air comes back all at once, with the dust.
        cue(DEC + f"br_return_{i + 1}", 3.0, -16.92, [
            L(DYNAMITE, 0.0, (1.626, 2.7), p=-1 - i, g=-2, lp=420, fi=1, fo=600), L(BLASTM, 0.0, (0.0, 0.6), p=-4 - i, g=-4, hp=500, lp=9000, fi=1, fo=350), L(GUST, 0.0, (0.55, 1.5), p=-4 - i, g=-2, hp=70, lp=6000, fi=4, fo=600),
            L(GALE, 0.05, (44 + i * 7, 46.9 + i * 7), p=1, g=-6, hp=100, lp=5000, fi=60, fo=1900), L(SAND, 0.1, g=-10, hp=600, fi=30, fo=900), L(AIRWIND, 0.1, (0.1, 1.7), p=-4, g=-9, hp=100, lp=3500, fi=100, fo=1400), *rubble(0.3, 3, 0.9, i, g=-15, p=1)], room=(1.8, 0.14))
    # Inside: a heart, pressure on the ears, and far away the town, as if through a wall.
    cue(DEC + "br_void", 12.0, -19.95, [
        *[L(HEART, 0.1 + k * 3.0, (0.0, 1.8), p=-2, g=-1 - (k % 2), hp=45, lp=260, fi=5, fo=300) for k in range(4)], L(RUMBLE, 0.0, (2.0, 15.5), p=2, g=-4, hp=48, lp=240, fi=1700, fo=1700), L(BRONZE, 0.0, (15.0, 27.0), p=5, g=-11, hp=60, lp=300, fi=1800, fo=2200),
        L(WIND1, 0.0, (20, 33.5), p=-5, g=-8, hp=60, lp=420, fi=1700, fo=1700), L(PANT, 4.4, (10.95, 11.6), p=-5, g=-17, hp=150, lp=1200, fi=80, fo=300), L(PANT, 9.6, (27.9, 28.6), p=-5, g=-18, hp=150, lp=1200, fi=80, fo=300)], room=(1.6, 0.1), loop=True)


def words() -> None:
    for i in range(3):
        pen = [(8.0, 8.5), (17.9, 18.45), (9.9, 10.4)][i]
        # Redefine: a tag of parchment, one word in ink, and the seal pressed into the wax at 0.35 s.
        cue(f"ability/quiet/q_redefine_{i + 1}", 2.0, -20.13, [
            *chisel(0.0, 2, 0.12, i, g=-11), L(PEN, 0.02, (pen[0], pen[0] + 0.33), p=2, g=-3, hp=900, lp=9000, fi=10, fo=40), L(SHEAF % f"Sound - {1 + i}", 0.0, p=-1, g=-6, hp=200, lp=8000, fi=5, fo=250),
            L(DRUM[i], 0.35, p=1, g=-2, hp=55, lp=500, fi=1, fo=350), L(THUMP, 0.35, (0.07, 0.5), p=-1, g=-3, hp=60, lp=2500, fi=1, fo=250), L(WOODS[i], 0.35, p=-5, g=-6, hp=90, lp=3000, fi=1, fo=120),
            bronze(0.35, 0, p=D3 + 12, g=-14, secs=1.5, fo=1000, lp=3500), L(LEAF, 0.55, (1.5, 2.3), p=-2, g=-15, hp=400, fi=60, fo=400)], room=(1.8, 0.16))
        cue(DEC + f"rd_write_{i + 1}", 1.5, -20.72, [
            L(PEN, 0.0, pen, p=3, g=-1, hp=900, lp=9000, fi=10, fo=40), L(DRUM[(i + 1) % 3], 0.3, p=2, g=-4, hp=55, lp=500, fi=1, fo=300), L(THUMP, 0.3, (0.07, 0.45), g=-4, hp=60, lp=2500, fi=1, fo=200), L(SHEAF % f"Sound - {2 + i}", 0.1, p=1, g=-8, hp=250, lp=8000, fi=10, fo=250)], room=(1.6, 0.14))
        cue(DEC + f"rd_lift_{i + 1}", 2.0, -16.66, [
            L(SHEAF % "Ripped - 1", 0.0, p=-2 + i, g=0, hp=180, lp=9000, fi=2, fo=250), L(SHEAF % f"Crushed - {1 + i % 2}", 0.3, p=-1, g=-7, hp=200, lp=8000, fi=10, fo=350), L(WINDY, 0.25, (12.4 + i, 13.9 + i), p=2, g=-8, hp=200, lp=4500, fi=200, fo=900),
            L(SAND, 0.3, g=-13, hp=900, fi=80, fo=700)], room=(1.6, 0.14))
        # Bound in Law: a chain runs out of the ground, and at 0.45 s both shackles shut.
        cue(f"ability/quiet/q_bound_{i + 1}", 2.4, -16.1, [
            L(WINCH % [5, 6, 2][i], 0.0, [(0.26, 0.72), (0.12, 0.6), (0.35, 0.8)][i], p=-3, g=-3, hp=120, lp=9000, fi=5, fo=80), L(CHAIN[i], 0.05, p=-3, g=-5, hp=120, fo=200), L(LOCK, 0.44, (4.23, 4.5), p=-2, g=0, hp=70, fi=1, fo=120), L(LOCK, 0.56, (6.65, 6.95), p=-1, g=-10, hp=70, fi=1, fo=150),
            L(BRAKE[i], 0.45, (0.0, 0.9), p=-9, g=-3, hp=50, lp=5000, fi=1, fo=500), L(DRUM[i], 0.45, g=-6, hp=50, lp=300, fi=1, fo=400), bronze(0.45, i, p=D3, g=-7, secs=1.9, fo=1200, lp=3500), L(CHAIN[(i + 1) % 3], 0.7, p=-5, g=-12, hp=150, lp=6000, fo=350)], room=(1.8, 0.16))
        # A fate passes along the links.
        cue(DEC + f"bd_pass_{i + 1}", 1.2, -19.08, [
            L(WINCH % [6, 5, 7][i], 0.0, [(0.5, 1.25), (0.4, 1.0), (0.18, 0.7)][i], p=-1, g=0, hp=150, fi=3, fo=150), L(CHAIN[(i + 2) % 3], 0.05, p=-2, g=-5, hp=150, fo=200), L(PING % [5, 6, 9][i], 0.35, (0.0, 0.8), p=-12, g=-9, hp=400, lp=6000, fi=1, fo=500),
            L(LOCK, 0.55, (4.23, 4.45), p=-3, g=-7, hp=80, fi=1, fo=100)], room=(1.6, 0.16))
        cue(DEC + f"bd_snap_{i + 1}", 1.8, -19.77, [
            L(BRAKE[(i + 1) % 3], 0.0, (0.0, 0.5), p=-3, g=-2, hp=70, fi=1, fo=300), L(LOCK, 0.0, (16.05, 16.25), p=-2, g=-3, hp=90, fi=1, fo=100), L(PING % [8, 3, 9][i], 0.0, (0.0, 0.9), p=-10, g=-8, hp=500, lp=8000, fi=1, fo=600), L(METALS[i], 0.16, p=-5, g=-4, hp=90, lp=8000, fo=300),
            L(CHAIN[2 - i], 0.2, p=-5, g=-2, hp=100, lp=8000, fo=300), L(CHAIN[i], 0.55, p=-6, g=-8, hp=100, lp=6000, fo=300)], room=(1.6, 0.15))


def ground() -> None:
    for i in range(3):
        # Erasing Distance: two seams tear open, the ground between them folds like cloth, and crashes shut.
        cue(DEC + f"er_tear_{i + 1}", 2.3, -21.0, [
            L(TAP, 0.0, [(4.35, 5.5), (4.0, 5.2), (2.5, 3.5)][i], p=-5, g=0, hp=60, lp=5000, fi=60, fo=400), L(CLOTH, 0.02, p=-6, g=-3, hp=90, lp=7000, fo=250), L(SHEAF % "Ripped - 1", 0.0, p=-9 - i, g=-4, hp=120, lp=5000, fi=3, fo=300),
            L(GRAVEL, 0.15, CHIPS[i], p=-2, g=-9, hp=200, fo=200), L(GRAVEL, 0.45, (16.8, 17.75), p=-3, g=-8, hp=120, lp=7000, fi=40, fo=400), quake(0.2, (1 + i, 3 + i), g=-5, lp=260, fi=500, fo=600), *rubble(0.3, 4, 1.2, i, g=-13)], room=(1.6, 0.14))
        cue(DEC + f"er_fold_{i + 1}", 2.0, -24.27, [
            L(TAP, 0.0, (13.2, 14.7), p=-6 - i, g=-2, hp=50, lp=3500, fi=300, fo=200), L(BOULDER, 0.0, p=-7, g=-5, hp=50, lp=2500, fi=100, fo=150), L(BOULDER, 0.62, p=-5, g=-4, hp=50, lp=3000, fi=60, fo=150), L(CLOTH, 0.1, p=-10, g=-3, hp=60, lp=5000, fo=300), L(CLOTH, 0.7, p=-8, g=-2, hp=70, lp=6000, fo=300),
            L(CREAK, 0.3, (0.9, 1.75), p=-9, g=-8, hp=60, lp=2500, fi=200, fo=250), quake(0.0, (1 + i, 2.9 + i), g=-1, lp=300, fi=700, fo=250, env=[[0, -12], [1.5, 0], [2.0, -4]]), L(STICK, 0.2, (8 + i * 3, 9.6 + i * 3), g=-15, hp=900, fi=300, fo=250)], room=(1.4, 0.12))
        cue(DEC + f"er_crash_{i + 1}", 4.2, -17.1, [
            L(DYNAMITE, 0.0, (1.626, 3.0), p=-3, g=0, lp=420, fi=1, fo=800), L([WALL, CAVE, WALL][i], 0.0, [(1.71, 2.9), (2.0, 3.6), (1.71, 2.8)][i], p=-2, g=-1, hp=60, lp=8000, fi=1, fo=600), L(CAVE, 0.08, [(0.3, 2.6), (0.9, 3.2), (1.6, 3.8)][i], p=-4, g=-5, hp=55, lp=6000, fo=900),
            L(BREAKS[i], 0.0, p=-4, g=-2, hp=60, fi=1, fo=250), L(BLASTM, 0.0, (0.0, 0.5), p=-3, g=-8, hp=1000, fi=1, fo=250), L(DROP, 0.0, p=-5, g=-3, hp=50, fi=1, fo=300), *rubble(0.3, 7, 2.4, i, g=-8), L(SAND, 0.25, g=-15, hp=500, fi=150, fo=1200)], room=(2.4, 0.18))
        # The seam heals: the two edges meet like a slab let down, and one low note of the bell says it is law.
        cue(DEC + f"er_spring_{i + 1}", 2.6, -16.22, [
            L(DROP, 0.0, p=-4, g=0, hp=50, fi=1, fo=300), L(BREAKS[(i + 1) % 3], 0.0, p=-5, g=-4, hp=60, fi=1, fo=200), L(DYNAMITE, 0.0, (1.626, 2.5), p=1, g=-3, lp=260, fi=1, fo=500), L(DOOR, 0.02, (0.2, 1.3), p=-5, g=-7, hp=50, lp=3000, fi=2, fo=500),
            L(CLOTH, 0.0, p=-2, g=-4, hp=200, fi=1, fo=200), L(BLASTM, 0.0, (0.0, 0.3), p=1, g=-12, hp=1800, fi=1, fo=150), bronze(0.02, i, p=D3, g=-9, secs=2.4, fo=1700, lp=2500), *rubble(0.2, 4, 0.9, i, g=-12)], room=(2.2, 0.18))
        # Eminent Domain: two long cuts run down the strip and the surveyor's stakes are torn out of them ...
        cue(DEC + f"ed_roar_{i + 1}", 1.6, -18.5, [
            L(TAP, 0.0, [(4.35, 5.45), (4.1, 5.2), (2.5, 3.55)][i], p=-7, g=0, hp=55, lp=5000, fi=60, fo=250), *chisel(0.0, 4, 0.16, i, g=-7), L(TAP, 0.0, (13.2, 14.4), p=-5 - i, g=-5, hp=50, lp=3500, fi=200, fo=300), L(CREAK, 0.15, (0.95, 1.8), p=-6, g=-5, hp=70, lp=4000, fi=100, fo=200),
            L(WOODS[i], 0.5, p=-4, g=-8, hp=100, fo=150), L(WOODS[(i + 1) % 3], 0.64, p=-3, g=-7, hp=100, fo=150), quake(0.0, (1 + i, 2.5 + i), g=-2, lp=300, fi=600, fo=400)], room=(1.4, 0.12))
        # ... and at 0.8 s the strip is shoved open, houses, trees and all.
        cue(DEC + f"ed_tear_{i + 1}", 4.6, -16.4, [
            L(DYNAMITE, 0.0, (1.626, 3.0), p=-4, g=0, lp=420, fi=1, fo=900), L(CAVE, 0.0, [(0.3, 3.4), (1.0, 3.9), (0.6, 3.7)][i], p=-4, g=-2, hp=50, lp=7000, fi=2, fo=900), L(TIMBER[i % 2], 0.0, p=-3, g=-3, hp=80, fi=1, fo=400), L(TIMBER[(i + 1) % 2], 0.14, p=-5, g=-5, hp=70, fo=400),
            L(BREAKS[i], 0.0, p=-3, g=-3, hp=60, fi=1, fo=250), L(WALL, 0.3, (1.71, 2.9), p=-4, g=-4, hp=55, lp=6000, fo=500), L(BLASTM, 0.0, (0.0, 0.6), p=-5, g=-7, hp=900, fi=1, fo=300), L(TAP, 0.05, (13.2, 14.6), p=-7, g=-6, hp=50, lp=3500, fi=20, fo=500), *rubble(0.45, 8, 2.8, i, g=-7)], room=(2.4, 0.18))
        cue(DEC + f"ed_settle_{i + 1}", 2.6, -16.95, [
            L(DROP, 0.0, p=-4, g=-1, hp=75, lp=4000, fi=1, fo=300), L(STONES[i], 0.1, p=-4, g=-3, hp=80, fo=300), L(STONES[(i + 1) % 3], 0.55, p=-5, g=-7, hp=60, fo=300), L(BFH + f"wood_falling_0{1 + i % 2}.ogg", 0.2, p=-3, g=-5, hp=70, fo=300), *rubble(0.15, 6, 1.7, i, g=-5), L(SAND, 0.1, g=-13, hp=600, fi=100, fo=1200),
            L(CREAK, 0.7, (3.1, 3.7), p=-7, g=-11, hp=70, lp=2500, fi=60, fo=300)], room=(1.8, 0.14))


def disorder() -> None:
    for i in range(3):
        # Disorder: the law is cut, at 0.6 s the slabs are knocked out of their places, and at 0.85 s the bell that hangs mouth up is struck. It
        # comes out of its own echo: the ring climbs into the stroke, and a second bell beside it is a little wrong.
        t = STROKES[i]
        cue(DEC + f"di_bell_{i + 1}", 4.8, -15.55, [
            *chisel(0.0, 4, 0.13, i, g=-7), L(BRONZE, 0.0, (t + 0.05, t + 0.05 + 0.84 * 0.76), p=D3, g=-7, hp=60, lp=5000, fi=5, fo=10, reverse=True), L(DROP, 0.6, p=-2, g=-5, hp=55, fi=1, fo=250), L(BREAKS[i], 0.6, p=-3, g=-7, hp=70, fi=1, fo=200), L(FALLS[i], 0.68, p=-2, g=-8, hp=70, fo=150, reverse=True),
            bronze(0.85, i, p=D3, g=0, secs=3.9, fo=2300), bronze(0.865, i + 1, p=D3 - 0.55, g=-5, secs=3.8, fo=2300), bronze(0.85, 1, p=D2, g=-4, secs=3.9, fo=2500, lp=900), L(DRUM[i], 0.85, g=-7, hp=50, lp=300, fi=1, fo=500)], room=(3.0, 0.22))
        # At the end every stone drops, and the bell falls away into the sky.
        cue(DEC + f"di_lift_{i + 1}", 3.6, -17.0, [
            L(BRONZE, 0.0, (t + 0.02, t + 1.4), p=D3 + 5, g=-3, hp=120, lp=5000, fi=900, fo=15, reverse=True), *[L(FALLS[(i * 2 + k) % 9], 1.0 + 0.055 * k + 0.02 * ((i + k) % 3), p=-4 + k % 4, g=-2 - k * 0.8, hp=55, lp=7000, fo=180) for k in range(9)], L(DROP, 1.0, p=-4, g=-1, hp=50, fi=1, fo=300),
            L(DROP, 1.17, p=-1, g=-5, hp=55, fi=1, fo=250), L(STONES[i], 1.2, p=-3, g=-8, hp=70, fo=300), L(SAND, 1.05, g=-14, hp=700, fi=60, fo=900), bronze(1.0, i, p=D3, g=-12, secs=2.4, fo=1700, lp=2000)], room=(2.4, 0.18))
    cue(DEC + "di_drone", 12.0, -14.45, [
        *[L(BRONZE, [0.0, 3.1, 6.0, 8.9][k], (STROKES[k] + 0.05, STROKES[k] + 2.35), p=[D3, D3 - 1, D3 + 6, D3 - 0.5][k], g=-3 - (k % 2) * 2, hp=70, lp=2400, fi=1500, fo=500, reverse=True) for k in range(4)], L(BRONZE, 0.0, (15.0, 28.0), p=7.4, g=-2, hp=60, lp=1000, fi=1700, fo=1700),
        L(STICK, 0.0, (2.0, 13.7), p=2, g=-17, hp=900, lp=8000, fi=1700, fo=1700, reverse=True), L(CREAK, 4.2, (0.95, 1.8), p=-10, g=-15, hp=60, lp=1800, fi=300, fo=400, reverse=True), L(TAP, 9.4, (13.3, 14.7), p=-8, g=-14, hp=55, lp=2000, fi=300, fo=400, reverse=True)], room=(3.0, 0.22), loop=True)


def fence() -> None:
    for i in range(3):
        # The Fenced Rule: iron bars driven in one after another from 0.2 to 0.8 s, then the notices nailed on.
        bars = []
        for k in range(6):
            t, last = 0.2 + 0.12 * k, k == 5
            a = TAPS[(i + k * 2) % 12]
            bars += [L(BRAKE[(i + k) % 3], t, (0.0, 0.8 if last else 0.35), p=-6 - (k + i) % 3 - (3 if last else 0), g=-3 if last else -7 + k * 0.5, hp=60, lp=7000, fi=1, fo=450 if last else 160), L(TAP, t, (a, a + 0.16), p=-2, g=-3 if last else -6, hp=60, fi=1, fo=80),
                     L(FORGE, t, (0.67, 1.1), p=-5 - k % 3, g=-10, hp=300, lp=7000, fi=1, fo=250)]
        nails = [L(FORGE, 1.25 + k * 0.17, (0.08, 0.4), p=-1 + k, g=-13 - k, hp=400, lp=7000, fi=1, fo=160) for k in range(3)]
        cue(DEC + f"fe_posts_{i + 1}", 3.2, -19.52, [
            *bars, L(CAGE, 0.8, [(0.805, 2.2), (4.415, 5.8), (0.805, 2.0)][i], p=-3, g=-2, hp=50, lp=6000, fi=1, fo=900), L(DROP, 0.8, p=-4, g=-4, hp=50, fi=1, fo=250), L(DRUM[i], 0.8, p=-2, g=-5, hp=45, lp=300, fi=1, fo=500), L(SHEAF % f"Sound - {1 + i}", 1.15, p=-1, g=-13, hp=300, fi=5, fo=200), *nails,
            *rubble(0.5, 4, 0.9, i, g=-14)], room=(2.0, 0.17))
        cue(DEC + f"fe_sink_{i + 1}", 2.4, -18.36, [
            L(CLASP2, 0.0, [(10.29, 11.16), (5.72, 6.19), (14.0, 14.69)][i], p=-12, g=-3, hp=60, lp=3500, fi=40, fo=300), L(DOOR, 0.0, (0.14, 1.4), p=-4, g=-1, hp=50, lp=3000, fi=60, fo=300), L(SHEET, 0.1, [(1.0, 2.2), (6.9, 8.2), (10.6, 11.8)][i], p=-9, g=-9, hp=60, lp=2500, fi=150, fo=400),
            L(TAP, 0.1, (13.2, 14.5), p=-6, g=-4, hp=50, lp=3000, fi=80, fo=250), L(DROP, 1.2, p=-4, g=-1, hp=50, fi=1, fo=300), L(BRAKE[i], 1.2, (0.0, 0.6), p=-12, g=-7, hp=50, lp=2500, fi=1, fo=400), *rubble(1.25, 3, 0.6, i, g=-11)], room=(1.8, 0.15))


def cage() -> None:
    for i in range(3):
        # The Closing Cage: a cathedral of bronze comes up out of the ground and stands at 0.8 s; then its letters catch fire, one after another.
        cue(DEC + f"cg_rise_{i + 1}", 5.0, -18.93, [
            L(DOOR, 0.0, (0.14, 1.1), p=-6, g=-4, hp=50, lp=3500, fi=40, fo=150), L(TAP, 0.0, (13.2, 14.1), p=-7 - i, g=-4, hp=50, lp=3500, fi=40, fo=100), L(SHEET, 0.0, [(1.2, 2.2), (7.0, 8.2), (10.6, 11.6)][i], p=-10, g=-7, hp=55, lp=2500, fi=150, fo=120), L(WINCH % 2, 0.1, (0.33, 0.9), p=-7, g=-10, hp=80, lp=5000, fi=20, fo=80),
            bronze(0.8, i, p=D2, g=0, secs=4.1, fo=2600), bronze(0.8, i + 1, p=D3, g=-5, secs=3.9, fo=2400), L(CAGE, 0.8, [(0.805, 2.4), (4.415, 6.0), (0.805, 2.4)][i], p=-7, g=-2, hp=45, fi=1, fo=900), L(DYNAMITE, 0.8, (1.626, 2.9), p=-3, g=-1, lp=300, fi=1, fo=800), L(CAVE, 0.84, (0.4 + i * 0.5, 2.2 + i * 0.5), p=-4, g=-8, hp=60, lp=6000, fo=800),
            *[L(STAFF % [1, 3, 19, 1, 3][k], 1.25 + k * 0.27, (0.0, 0.8), p=-2 + k, g=-12 + k * 0.5, hp=120, lp=7000, fi=10, fo=400) for k in range(5)], L(RENDER + f"voice_decree_{i + 1}.wav", 0.9, (0.2, 4.2), g=-9, hp=60, lp=2000, fi=400, fo=1700), *rubble(0.9, 5, 1.7, i, g=-12)], room=(2.8, 0.2))
        # It has closed: the walls meet, the ribs shut under the crown, and a pillar of light goes up while the shrine sinks into the ground.
        cue(DEC + f"cg_shut_{i + 1}", 6.0, -18.83, [
            L(DYNAMITE, 0.0, (1.626, 3.1), p=-4, g=0, lp=420, fi=1, fo=900), L(CAGE, 0.0, [(0.805, 2.4), (4.415, 6.0), (0.805, 2.4)][i], p=-9, g=-1, hp=45, fi=1, fo=900), L(IRONDOOR, 0.0, (0.06, 0.75), p=-7, g=-3, hp=60, fi=1, fo=300), bronze(0.0, i, p=D2, g=0, secs=5.8, fo=3500), bronze(0.0, i + 1, p=D3, g=-4, secs=5.0, fo=3000),
            L(WALL, 0.0, (1.71, 2.9), p=-4, g=-4, hp=55, lp=7000, fi=1, fo=500), L(BLASTM, 0.0, (0.0, 0.5), p=-2, g=-8, hp=1200, fi=1, fo=250), L(RENDER + f"church_blaze_{i + 1}.wav", 0.12, (0.0, 4.5), g=-9, hp=60, lp=6000, fi=120, fo=2300), L(STAFF % [19, 1, 3][i], 0.1, (0.0, 1.3), p=-4, g=-9, hp=80, lp=6000, fi=60, fo=600),
            L(DOOR, 0.45, (0.14, 1.45), p=-6, g=-7, hp=50, lp=2500, fi=150, fo=500), *rubble(0.35, 6, 2.3, i, g=-11)], room=(3.4, 0.22))
        cue(DEC + f"cg_clang_{i + 1}", 1.8, -18.51, [
            L(CAGE, 0.0, [(4.415, 5.8), (0.805, 2.2), (4.415, 5.6)][i], p=-4 - i, g=0, hp=50, fi=1, fo=800), L(BRAKE[i], 0.0, (0.0, 0.6), p=-6, g=-5, hp=60, fi=1, fo=350), L(BREAKS[i], 0.0, p=-3, g=-3, hp=60, fi=1, fo=200), L(TIMBER[i % 2], 0.02, p=-3, g=-6, hp=80, fo=250), L(DYNAMITE, 0.0, (1.626, 2.2), p=2, g=-6, lp=260, fi=1, fo=300), *rubble(0.15, 4, 0.9, i, g=-9)], room=(1.6, 0.14))
    # The feet plough through the paving.
    grind = [(4.35, 5.5), (2.5, 3.55), (4.05, 5.3)]
    cue(DEC + "cg_grind", 12.0, -17.62, [
        *[L(TAP, k * 1.5, grind[k % 3], p=-10 - k % 3, g=-3 - (k % 2) * 2, hp=50, lp=3000, fi=500, fo=600) for k in range(8)], L(SHEET, 0.0, (1.0, 3.7), p=-12, g=-8, hp=50, lp=1800, fi=900, fo=1200), L(SHEET, 4.2, (6.9, 9.0), p=-12, g=-8, hp=50, lp=1800, fi=900, fo=1200), L(SHEET, 8.0, (10.6, 12.1), p=-12, g=-8, hp=50, lp=1800, fi=700, fo=1000),
        quake(0.0, (0.2, 5.2), g=-5, lp=240, fi=1500, fo=1500), quake(4.0, (0.2, 5.2), g=-5, lp=240, fi=1500, fo=1500), quake(8.0, (0.2, 5.2), g=-5, lp=240, fi=1500, fo=1500), L(WINCH % 9, 1.0, (0.3, 2.6), p=-9, g=-13, hp=80, lp=3000, fi=300, fo=500), L(WINCH % 9, 7.0, (0.3, 2.6), p=-10, g=-13, hp=80, lp=3000, fi=300, fo=500),
        L(GRAVEL, 2.4, (16.8, 17.75), p=-4, g=-12, hp=120, lp=5000, fi=100, fo=300), L(GRAVEL, 6.3, (25.6, 27.2), p=-4, g=-12, hp=120, lp=5000, fi=100, fo=300), L(GRAVEL, 10.2, (16.8, 17.75), p=-5, g=-12, hp=120, lp=5000, fi=100, fo=300)], room=(1.6, 0.12), loop=True)


def verdict() -> None:
    for i in range(3):
        # The Sealed Verdict: the sentence is cut, a page of the ledger turns, and the bell is let down on its chain.
        cue(f"ability/quiet/q_sealed_{i + 1}", 3.6, -19.35, [
            *chisel(0.0, 5, 0.12, i, g=-4), L(PAGES, 0.05, [(13.7, 14.2), (25.8, 26.3), (31.05, 31.5)][i], p=-4, g=-6, hp=120, lp=9000, fi=5, fo=200), L(DRUM[i], 0.6, p=-1, g=-4, hp=50, lp=400, fi=1, fo=450), L(THUMP, 0.6, (0.07, 0.55), p=-3, g=-4, hp=55, lp=2500, fi=1, fo=250),
            L(WINCH % 9, 0.8, (0.3 + i * 0.3, 2.3 + i * 0.3), p=-6, g=-12, hp=100, lp=5000, fi=150, fo=400), bronze(0.6, i % 2, p=D3, g=-6, secs=2.8, fo=1900, lp=1800), L(LEAF, 0.9, (1.4, 2.35), p=-2, g=-15, hp=500, fi=40, fo=300)], room=(2.6, 0.2))
        # Each of the last seconds: a letter of the sentence goes dark and the bell is tolled once, softly.
        cue(DEC + f"sv_tick_{i + 1}", 1.6, -20.17, [
            bronze(0.0, i % 2, p=D3 - 0.1 * i, g=0, secs=1.55, fo=1000, lp=2600), L(TAP, 0.0, (TAPS[i + 4], TAPS[i + 4] + 0.16), p=-6, g=-5, hp=60, fi=1, fo=80), L(LOCK, 0.0, (16.05, 16.2), p=-6, g=-9, hp=120, lp=6000, fi=1, fo=70)], room=(2.2, 0.18))
        cue(DEC + f"sv_dusk_{i + 1}", 5.0, -22.13, [
            L(RENDER + f"voice_decree_{i + 1}.wav", 0.0, (0.0, 4.4), g=0, hp=50, lp=1800, fi=1500, fo=250, env=[[0, -10], [4.2, 2]]), quake(0.0, (0.2, 5.2), g=-4, lp=220, fi=2500, fo=300), L(WINCH % 9, 0.3, (0.3, 2.4), p=-9, g=-13, hp=80, lp=3000, fi=300, fo=500), L(WINCH % 9, 2.5, (0.5, 2.4), p=-8, g=-11, hp=80, lp=3000, fi=200, fo=300),
            L(WIND1, 0.0, (8 + i * 6, 13 + i * 6), p=-4, g=-7, hp=60, lp=1200, fi=2200, fo=300)], room=(3.0, 0.2))
        # The seal comes down: stone on stone under the one great bell; the cracks run out to those it takes.
        cue(f"ability/quiet/q_sealed_hit_{i + 1}", 6.5, -17.37, [
            bronze(0.0, i, p=D2, g=0, secs=6.3, fo=3800), bronze(0.0, i + 1, p=D3, g=-1, secs=5.6, fo=3400), L(DYNAMITE, 0.0, (1.626, 3.1), p=-4, g=0, lp=420, fi=1, fo=900), L(DROP, 0.0, p=-5, g=-2, hp=50, fi=1, fo=300), L(BREAKS[i], 0.0, p=-4, g=-4, hp=60, fi=1, fo=250), L(BLASTM, 0.0, (0.0, 0.45), p=-3, g=-5, hp=1200, fi=1, fo=220),
            *[L(SPLIT, 0.1 + 0.09 * k, p=-5 + (k + i) % 4, g=-14 - k, hp=120, lp=8000, fi=1, fo=120) for k in range(5)], *rubble(0.4, 5, 1.6, i, g=-14), L(DOOR, 0.45, (0.3, 1.3), p=-5, g=-13, hp=50, lp=2500, fi=100, fo=400)], room=(4.0, 0.24))


# ------------------------------------------------------------------------------------------------ over the town
def far() -> None:
    def back(path: str, n: float, layers: list, room: tuple) -> None:
        cue(f"ability/echo/{path}", n, -20.0, layers, room=room, stereo=True)
    there, here = [[0, -0.7], [3.5, 0.6]], [[0, 0.7], [3.5, -0.6]]
    for i in range(3):
        side, other = (there, here) if i % 2 == 0 else (here, there)
        back(f"echo_church_{i + 1}", 6.0, [
            L(RENDER + f"church_blaze_{i + 1}.wav", 0.0, (0.1, 4.0), g=0, hp=120, lp=2200, fi=200, fo=2500, pan=side), L(RENDER + f"church_blaze_{(i + 1) % 3 + 1 if i != 1 else 1}.wav", 0.55, (0.1, 3.4), p=0, g=-9, hp=150, lp=1300, fi=300, fo=2200, pan=other)], room=(5.0, 0.45))
        back(f"echo_bell_{i + 1}", 7.0, [
            bronze(0.0, i, p=D3, g=0, secs=5.0, fo=3000, hp=70, lp=1700, pan=side), bronze(0.5, i + 1, p=D3, g=-6, secs=4.5, fo=3000, hp=70, lp=1100, pan=other), bronze(1.15, 0, p=D3, g=-12, secs=4.0, fo=2800, hp=70, lp=700, pan=side)], room=(5.0, 0.45))
        for god in ("dominion", "decree"):
            back(f"voice_{god}_{i + 1}", 6.5, [L(RENDER + f"voice_{god}_{i + 1}.wav", 0.0, (0.0, 6.4), g=0, hp=35 if god == "decree" else 150, lp=3200 if god == "decree" else 6000, fi=60, fo=1800)], room=(5.0, 0.35))


def check() -> bool:
    """real_powers' bar for the blows, the loops and the weight; and every later blow comes to full (within 3 dB of its cue's loudest) on its frame."""
    import numpy as np
    import soundfile as sf
    good = rp.check()
    for path in rp.RECIPES:
        kind = path.rsplit("/", 1)[1].rstrip("0123456789").rstrip("_")
        x, sr = sf.read(str(OUT.parents[1].parent / "assets" / "audio" / (path + ".wav")), always_2d=True)
        x = x.mean(axis=1)
        n = int(sr * 0.02)
        level = 20 * np.log10(np.sqrt((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(axis=1)) + 1e-9)
        if kind in AT:
            full = int(np.argmax(level > level.max() - 3)) * 0.02
            if not -0.05 <= full - AT[kind] <= 0.13:
                good = False
                print(f"{path.rsplit('/', 1)[1]:20s} at full at {full:.2f} s, not {AT[kind]}")
    print("every moment on its frame" if good else "not good yet")
    return good


def main() -> None:
    for make in (dominion_small, wisp, dominion_windows, schism, leaving, breathing, words, ground, disorder, fence, cage, verdict, far):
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
