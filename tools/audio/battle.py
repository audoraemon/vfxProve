"""The sounds of the Crusade battle (docs/superpowers/specs/2027-01-01-battle-sound.md): writes their foley recipes.

    python tools/audio/battle.py            # write every recipe, then build with tools/audio/foley.py <cue> ...
    python tools/audio/battle.py --list     # the cue files it writes, one per line; what is made of other built files comes last
    python tools/audio/battle.py --check    # measure the built files against the bar, exit 1 if one is under it

Real weapons struck on real weapons, bows, six horses at a gallop, a riot for the roar of many. Voices have no words: where many men cry out, a dozen single
cries lie over each other, none at the same moment. Horns are rendered by tools/audio/music_render.py (war_horn_*). No marching steps.
"""
from __future__ import annotations

import json
import random
import sys

import real_powers as rp
from holy_powers import BOULDER, CAGE, CHAIN, CREAK, DROP, GRAVEL, IRONDOOR, METALS, POLE, RUMBLE, SPLIT, TIMBER, WINCH
from living_town import CRACK, MILD_WIND, PARK_WIND, QUERN, ROMAN, SPLASH, bed
from real_powers import CANNON, FALLS, L, OGA, OUT, RENDER, WALL, WM, WOODS, cue

LOOP, SHOT = -23.0, -19.0  # how loud the files are; how loud each is played is the catalog's
ARMS, ARMS2 = OGA + "medieval-sound-effects-weapon-impacts/x/", OGA + "medieval-sound-effects-weapon-impacts/y/"
BOWS, MOVES = OGA + "medieval-sound-effects-weapon-textures/x/", OGA + "medieval-sound-effects-weapon-textures/y/"
GEAR = OGA + "fantasy-weapons-and-apparel-sfx-library/x/sfx/"
MADE = "repo:assets/audio/war/"

# ------------------------------------------------------------------------------------------------ the palette
# Single strokes, (file, second): blade on blade, mace and axe on steel, and on a shaft.
BLADES = [(ARMS + "Norse Sword Katana Blade on Blade.wav", 22.07), (ARMS2 + "Seax Norse Sword Blade on Blade.wav", 1.37), (ARMS + "Sabre Norse Sword Blade on Blade.wav", 12.45),
          (ARMS2 + "Spear Spear Blade on Blade.wav", 0.20), (ARMS + "Axe Norse Sword Blade on Blade.wav", 1.35), (ARMS2 + "Seax Norse Sword Blade on Blade.wav", 6.04),
          (ARMS + "Norse Sword Katana Blade on Blade.wav", 13.85), (ARMS2 + "Spear Spear Blade on Blade.wav", 10.54), (ARMS + "Sabre Norse Sword Blade on Blade.wav", 15.24),
          (ARMS2 + "Spear Spear Blade on Blade.wav", 6.09), (ARMS + "Axe Norse Sword Blade on Blade.wav", 4.04), (ARMS2 + "Spear Sabre Blade on Hilt.wav", 4.85)]
HEAVY = [(ARMS + "Mace Norse Sword Blade.wav", 5.32), (ARMS + "Mace Spear Blade.wav", 6.23), (ARMS + "Mace Axe Blade and Haft.wav", 9.53), (ARMS + "Mace Norse Sword Blade.wav", 0.59),
         (ARMS + "Mace Spear Blade.wav", 2.56), (ARMS + "Mace Axe Blade and Haft.wav", 6.24), (ARMS + "Mace Seax Blade.wav", 0.10), (ARMS + "Axe Spear Blade on Blade.wav", 0.83)]
HAFTS = [(ARMS + "Axe Spear Haft on Haft.wav", 0.68), (ARMS + "Mace Spear Haft.wav", 2.99), (ARMS2 + "Spear Spear Blade on Haft.wav", 0.12), (ARMS2 + "Spear Spear Haft on Haft.wav", 1.54),
         (ARMS + "Mace Spear Haft.wav", 0.66), (ARMS2 + "Spear Spear Blade on Haft.wav", 6.54), (ARMS + "Axe Spear Haft on Haft.wav", 2.60), (ARMS2 + "Spear Spear Blade on Haft.wav", 4.07)]
SCRAPES = [(MOVES + "Sabre Draw Fast.wav", t) for t in (8.82, 10.87, 12.24, 5.79)]
DRAWS = [(MOVES + "Sabre Draw Fast.wav", t) for t in (0.07, 4.27, 7.39, 9.48, 11.55, 13.02)]
SWINGS = [(MOVES + "Axe Swing.wav", 1.57), (MOVES + "Axe Swing.wav", 5.18), (MOVES + "Spear Swing.wav", 2.33), (MOVES + "Seax Swing.wav", 3.31)]
LONGBOW = [(BOWS + "English Longbow Shoot.wav", t) for t in (0.10, 1.25, 0.78, 3.20, 0.45)]
RECURVE = [(BOWS + "Scythian Recurve Shoot.wav", t) for t in (0.21, 3.40, 2.95, 1.91)]
CROSSBOW = [(BOWS + "Crossbow Shoot.wav", t) for t in (0.33, 1.42, 2.49, 2.98)]
PASSES = [(BOWS + "Scythian Recurve Arrow Pass.wav", 0.49), (BOWS + "Scythian Recurve Heavy Arrow Pass.wav", 1.43), (BOWS + "Scythian Recurve Arrow Pass.wav", 1.12), (BOWS + "Scythian Recurve Heavy Arrow Pass.wav", 2.73),
          (BOWS + "Scythian Recurve Arrow Passby.wav", 0.74)]
GOES_IN = [(BOWS + "Scythian Recurve Arrow Approach.wav", t) for t in (1.16, 4.21, 5.04, 2.38)] + [(BOWS + "Crossbow Bolt Approach.wav", t) for t in (0.18, 0.83)]
_MELEE = OGA + "150-combat-sound-effects/150gameeffectsounds/01_combat_melee/impact_punch_"
PUNCH = [_MELEE + n for n in ("medium_000_48kHz_16bit_0.36s_bd322da3_s02.wav", "heavy_002_48kHz_16bit_0.46s_565485a1_s02.wav", "heavy_004_48kHz_16bit_0.54s_b437d453_s02.wav", "heavy_000_48kHz_16bit_0.65s_8fb58ba7_s02.wav")]
CLOAK = [OGA + f"footsteps-leather-cloth-armor/footsteps/step_{n}.ogg" for n in ("cloth1", "cloth2", "cloth3", "lth1", "lth2")]
MAIL = [OGA + f"footsteps-leather-cloth-armor/footsteps/step_metal{n}.ogg" for n in ("", " (2)", " (3)", " (4)")]
IMPACT = [OGA + f"35-wooden-crackshitsdestructions/wood_impact/impactwood{i:02d}.mp3.flac" for i in range(1, 26)]
FIRST = (0.09, 0.17, 0.18, 0.29, 0.18, 0.18, 0.12, 0.10, 0.11, 0.05, 0.09, 0.14, 0.14, 0.11, 0.13, 0.09, 0.25, 0.18, 0.29, 0.25, 0.22, 0.10, 0.12, 0.22, 0.23)  # (when each of them falls)
HORSES = WM + "Six_Horses_Galloping_By.ogg"  # they are upon us from 6.3 to 9.6 s
RIOT, CROWD, MANY = WM + "20080618KamagasakiRiot.ogg", OGA + "crowd-shoutingspeaking-ambience/crowd_shouting_0.ogg", WM + "360703_eguobyte_large-crowd-medium-distance-stereo.wav"
LINEN = WM + "Hanging_laundry/Hanging_laundry.wav"
CHOPS = OGA + "woodcutting/woodcutting_0.ogg"
FLAME = OGA + "catching-fire/flame_0.ogg"
_YELL = OGA + "male-gruntyelling-sounds/yelling sounds/yelling sounds/"
YELLS = [_YELL + f"{n}.wav" for n in ("1yell1", "2yell1", "3yell4", "yell6", "1yell8", "2yell3", "3yell7", "yell12", "1yell14", "2yell10", "3yell8", "yell9", "1yell9", "3yell3", "yell13", "1yell6")]
GRUNTS = [_YELL + f"3grunt{i}.wav" for i in (1, 2, 3, 4, 5)]
STRAINS = [OGA + f"15-vocal-male-strainhurtpainjump-sounds/x/slightscream-{i:02d}.flac" for i in range(1, 16)]


def st(one: tuple, at: float = 0.0, secs: float = 0.45, g: float = 0.0, p: float = 0.0, **more) -> dict:
    """One stroke of a recording."""
    more = {"fi": 1.0, "fo": min(160.0, secs * 500), **more}
    return L(one[0], at, (one[1], one[1] + secs), p=p, g=g, **more)


def wood(i: int, at: float = 0.0, secs: float = 0.6, **more) -> dict:
    """A hit on wood, from the moment it falls."""
    more = {"fi": 2.0, "fo": min(700.0, secs * 400), **more}
    return L(IMPACT[i], at, (FIRST[i] - 0.015, FIRST[i] + secs), **more)


def click(i: int, at: float = 0.0, secs: float = 0.28, **more) -> dict:
    """One tooth of a winch."""
    n, t = ((2, 0.48), (5, 0.83), (6, 0.70), (7, 0.44))[i % 4]
    return L(WINCH % n, at, (t, t + secs), **{"fi": 2.0, "fo": 110, **more})


def shot(name: str, length: float, layers: list, room: tuple | None = (0.9, 0.09), lufs: float = SHOT, **more) -> None:
    cue("war/" + name, length, lufs, layers, room, **more)


def loop(name: str, length: float, layers: list, **more) -> None:
    cue("war/" + name, length, LOOP, layers, None, loop=True, **more)


def cries(seed: int, count: int, spread: float, g: float, low: float = -5.0, high: float = 1.0, lp: float = 4200, at: float = 0.0, secs: float = 1.5) -> list:
    """Many men at once: no two begin together, none at his own pitch, so no one is to be made out."""
    r = random.Random(seed)
    return [L(YELLS[(seed * 5 + i * 3) % len(YELLS)], at + spread * r.random() ** 1.3, (0.0, secs), p=round(r.uniform(low, high), 1), g=g - r.uniform(0, 6), hp=130, lp=lp - r.uniform(0, 1400), fi=20, fo=450)
            for i in range(count)]


# ------------------------------------------------------------------------------------------------ single blows
def blows() -> None:
    for i in range(8):  # steel on steel: the stroke, a second edge that slides off it, and the arm behind it
        layers = [st(BLADES[i], 0.0, 0.5, p=(-3, -4, -2.5, -5, -3.5, -2, -4.5, -3)[i], lp=9500, hp=180), st(HEAVY[(i * 3 + 1) % 8], 0.006, 0.4, g=-5, p=-5 - i % 3, lp=6500, hp=150),
                  L(PUNCH[i % 4], 0.0, g=-10, p=-1, lp=900, hp=130, fo=80)]
        if i % 2 == 0:
            layers.append(st(SCRAPES[i // 2], 0.045, 0.3, g=-13, p=-3, lp=8000, hp=900, fo=200))
        shot(f"war_steel_{i + 1}", 0.9, layers)
    for i in range(4):  # a knight's or the Champion's blow on armour
        shot(f"war_heavy_{i + 1}", 1.2, [st(HEAVY[i], 0.0, 0.5, p=-5 - i % 2, lp=7500, hp=110), st(HEAVY[i + 4], 0.012, 0.45, g=-4, p=-8, lp=5000), L(METALS[i], 0.02, g=-9, p=-4, lp=4500, hp=140, fo=260),
                                         L(PUNCH[1 + i % 3], 0.0, g=-7, p=-3, lp=800, hp=85, fo=120)], room=(1.0, 0.1))
    for i in range(6):  # a blade in a shield, a shaft struck aside
        shot(f"war_board_{i + 1}", 0.8, [st(HAFTS[i], 0.0, 0.4, p=(-2, -4, -3, -1, -5, -2)[i], lp=6500, hp=90), L(WOODS[i % 3], 0.0, g=-6, p=-2 - i % 2, lp=3200, hp=120, fo=120), st(BLADES[(i * 5) % 12], 0.004, 0.2, g=-12, p=-4, lp=6000, hp=600),
                                         L(PUNCH[i % 4], 0.0, g=-11, p=-2, lp=800, hp=110, fo=90)])
    for i in range(5):  # a body: cloth and weight
        shot(f"war_body_{i + 1}", 0.7, [L(PUNCH[i % 4], 0.0, g=0, p=-1 - i % 3, lp=3000, hp=130, fo=120), L(CLOAK[i], 0.02, g=-7, p=-2, lp=3800, hp=150, fo=160), L(MAIL[i % 4], 0.03, g=-15, p=-4, lp=4200, hp=400, fo=120)], room=(0.7, 0.06))


def arrows() -> None:
    bows = [LONGBOW[0], RECURVE[0], LONGBOW[1], RECURVE[1], LONGBOW[3]]
    for i, b in enumerate(bows):  # the string, the arrow away
        shot(f"war_bow_{i + 1}", 0.7, [st(b, 0.0, 0.3, p=-2 - i % 2, lp=7000, hp=90), st(SWINGS[2 + i % 2], 0.01, 0.22, g=-12, p=5, lp=3000, hp=200), L(WOODS[i % 3], 0.0, g=-17, p=-4, lp=900, hp=130, fo=60)], room=(0.6, 0.07))
    for i in range(4):
        shot(f"war_xbow_{i + 1}", 0.7, [st(CROSSBOW[i], 0.0, 0.35, p=-3 - i % 2, lp=7500, hp=80), wood((10, 11, 12, 21)[i], 0.0, 0.3, g=-9, p=-4, lp=1800, hp=130, fo=120)], room=(0.6, 0.07))
    for i in range(3):  # a company looses together
        r, layers = random.Random(40 + i), []
        for k in range(14):
            layers.append(st((LONGBOW + RECURVE)[(k * 4 + i) % 9], 0.30 * r.random() ** 0.8, 0.28, g=-r.uniform(0, 7), p=-r.uniform(1, 4.5), lp=6500 - 200 * k, hp=100))
        layers += [st(PASSES[(i + k) % 5], 0.16 + 0.1 * k, 0.5, g=-9 - 2 * k, p=-2 + k, lp=6000, hp=300, fi=60, fo=300) for k in range(3)]
        shot(f"war_volley_{i + 1}", 1.3, layers, room=(0.8, 0.1))
    for i in range(5):  # one goes by
        shot(f"war_arrow_by_{i + 1}", 0.7, [st(PASSES[i], 0.0, 0.55, p=-1 - i % 2, lp=8000, hp=220, fi=40, fo=220)], room=(0.5, 0.05))
    for i in range(6):  # one goes in: a board, the ground, a coat
        shot(f"war_arrow_in_{i + 1}", 0.6, [st(GOES_IN[i], 0.0, 0.3, p=-3 - i % 3, lp=6000, hp=80), L(PUNCH[i % 4] if i % 2 else WOODS[i % 3], 0.002, g=-9, p=-2, lp=1800, hp=130, fo=80)], room=(0.5, 0.05))


def men() -> None:
    picks = [(STRAINS[0], 0), (STRAINS[2], -2), (GRUNTS[2], -1), (STRAINS[7], -3), (STRAINS[10], 1), (GRUNTS[3], 0), (STRAINS[13], -1), (STRAINS[11], -4)]
    for i, (src, p) in enumerate(picks):  # an arm's effort
        shot(f"war_effort_{i + 1}", 0.8, [L(src, 0.0, p=p - 1, hp=110, lp=4200, fo=120)], room=(0.7, 0.1))
    falls = [(STRAINS[9], -2), (YELLS[4], -3), (STRAINS[4], -4), (YELLS[8], -1), (STRAINS[14], 0), (YELLS[12], -4), (STRAINS[8], -5), (YELLS[1], -2)]
    for i, (src, p) in enumerate(falls):  # a man goes down: his cry, and the weight of him
        shot(f"war_fall_{i + 1}", 1.3, [L(src, 0.0, p=p, hp=120, lp=3600, fo=300), L(PUNCH[1 + i % 3], 0.42, g=-9, p=-5, lp=1200, fo=120), L(MAIL[i % 4], 0.45, g=-15, p=-5, lp=3500, fo=160)], room=(0.9, 0.12))
    for i in range(3):  # a host cries out as it strikes
        shot(f"war_cry_{i + 1}", 3.0, cries(3 + i, 16, 0.55, -4) + cries(13 + i, 8, 1.0, -9, -7, -2, 2600) + [L(RIOT, 0.0, (138 + 2.2 * i, 141 + 2.2 * i), g=-4, p=-2, hp=140, lp=2600, fi=250, fo=1200)], room=(1.8, 0.2))
    for i in range(2):  # the lines meet: boards, steel, breath
        r = random.Random(70 + i)
        crash = [st((HAFTS + HEAVY)[(k * 3 + i) % 16], 0.5 * r.random() ** 1.6, 0.4, g=-r.uniform(0, 8), p=-r.uniform(3, 8), lp=5500, hp=80) for k in range(22)]
        shot(f"war_meet_{i + 1}", 2.6, crash + [wood((0, 5)[i], 0.0, 1.4, g=-4, p=-3, lp=2400, hp=75, fo=600)] + cries(23 + i, 9, 0.5, -11), room=(1.5, 0.16))


def horses() -> None:
    for i, (a, p) in enumerate(((6.3, 0), (6.9, -2), (5.6, 1))):  # a few ride by
        shot(f"war_ride_by_{i + 1}", 3.4, [L(HORSES, 0.0, (a, a + 3.3), p=p, hp=70, lp=5200, fi=350, fo=1100), L(HORSES, 0.13, (a + 0.4, a + 3.4), p=p - 3, g=-6, hp=60, lp=2600, fi=400, fo=1000)], room=(0.9, 0.08))
    # Seventy of them: the six, over and over, none of the passes at the same pace.
    rides = [L(HORSES, (k * 1.31) % 8.0, (6.2 + (k * 0.37) % 0.9, 9.2 + (k * 0.37) % 0.9), p=(0, -2, 1.5, -3.5, -1, 0.7, -2.7, -4.5)[k % 8], g=-(k * 2) % 5, hp=60, lp=5200 - 260 * k, fi=700, fo=900) for k in range(12)]
    loop("war_gallop", 8.0, rides + [bed(RUMBLE, 3, 8, g=-8, p=2, hp=40, lp=160)])


# ------------------------------------------------------------------------------------------------ engines
def engines() -> None:
    for i in range(3):  # the ram on the gate: the trunk, the boards, the bars behind them
        shot(f"war_ram_{i + 1}", 2.2, [wood((2, 5, 17)[i], 0.0, 1.4, p=-4, lp=3600, hp=68, fo=700), wood((8, 9, 11)[i], 0.0, 0.9, p=-5, g=-3, lp=2600, hp=90, fo=400), L(DROP, 0.0, p=-1, g=-8, lp=420, hp=55, fo=300), L(IRONDOOR, 0.03, (0.0, 0.9), p=-3 - i, g=-9, lp=3200, hp=160, fo=500),
                                       L(CHAIN[i], 0.09, g=-15, p=-2, lp=4200, hp=400, fo=400), L(CRACK[6 + i], 0.05, (0.0, 0.8), g=-13, p=-3, lp=3000, fo=400)], room=(1.9, 0.18))
    # The gate gives way: one great crack, the leaves go over, boards and iron come down.
    falls = [wood((3 + 2 * k) % 25, 0.55 + 0.21 * k, 1.2, p=-4 - k % 3, g=-3 - k, lp=3200, hp=60, fo=500) for k in range(7)]
    shot("war_gate_break", 4.6, [L(SPLIT, 0.0, (0.0, 1.8), p=-4, lp=6000, hp=60, fo=600), L(TIMBER[0], 0.03, p=-5, g=-1, lp=5000, hp=60, fo=700), L(DROP, 0.5, p=-2, g=-5, lp=600, hp=52, fo=600), L(WALL, 0.5, p=-3, g=-4, lp=3200, hp=70, fo=900), L(METALS[2], 0.62, g=-9, p=-5, lp=4500, fo=500),
                                 L(METALS[4], 1.15, g=-12, p=-3, lp=4500, fo=500), *falls, *cries(31, 8, 0.8, -15, at=0.5)], room=(2.4, 0.2))
    # The siege tower rolls: wheels under a great weight, every joint at work.
    groans = [L(CREAK, 1.1 * k + (0.0, 0.3, 0.1)[k % 3], (0.2 + 0.3 * (k % 4), 1.6 + 0.3 * (k % 4)), p=-6 - (k * 3) % 5, g=-7 - k % 4, hp=70, lp=2200, fi=120, fo=500) for k in range(10)]
    knocks = [L(IMPACT[(k * 7) % 25], 0.43 + 1.53 * k + (0.0, 0.22, -0.16)[k % 3], (0.0, 0.7), p=-6, g=-11 - k % 3, lp=1300, hp=50, fo=300) for k in range(8)]
    loop("war_tower_roll", 12.0, [bed(QUERN, 4, 12, p=-5, g=-3, hp=60, lp=1500), bed(ROMAN, 12, 12, p=-4, g=-7, hp=60, lp=1100), bed(BOULDER, 0.2, 3.2, p=-4, g=-8, hp=45, lp=400), *groans, *knocks])
    shot("war_tower_dock", 2.4, [wood(17, 0.0, 1.5, p=-5, lp=3200, hp=60, fo=700), wood(9, 0.0, 0.8, p=-7, g=-4, lp=2400, hp=100), L(CREAK, 0.12, (0.3, 2.0), p=-7, g=-8, lp=2000, hp=80, fi=60, fo=700), L(CHAIN[1], 0.1, g=-13, p=-4, lp=4000, hp=250, fo=400)], room=(1.5, 0.14))  # it is at the wall
    shot("war_tower_ramp", 2.6, [wood(5, 0.0, 1.8, p=-4, lp=3600, hp=60, fo=800), wood(8, 0.0, 0.9, p=-5, g=-2, lp=2800, hp=100), L(DROP, 0.0, p=-1, g=-9, lp=520, hp=60, fo=400), L(CHAIN[0], 0.03, g=-9, p=-3, lp=5000, hp=250, fo=500), L(FALLS[2], 0.1, g=-11, p=-3, lp=3500, fo=400)], room=(1.6, 0.15))  # its bridge falls on the stones
    for i in range(2):  # the catapult looses: the rope lets go, the beam comes round
        shot(f"war_throw_{i + 1}", 1.6, [st(LONGBOW[i], 0.0, 0.3, p=-9, g=0, lp=4500, hp=90), st(SWINGS[i], 0.02, 0.5, p=3, g=-4, lp=2200, hp=110, fi=30, fo=300), L(CREAK, 0.0, (0.4 + i, 1.2 + i), p=-4, g=-9, lp=2500, hp=90, fi=30, fo=300), L(CHAIN[i], 0.03, g=-15, p=-4, lp=4000, fo=300)], room=(1.0, 0.1))
        shot(f"war_arm_{i + 1}", 1.6, [wood((17, 2)[i], 0.0, 1.0, p=-3, lp=3600, hp=60, fo=500), wood((9, 21)[i], 0.0, 0.5, p=-5, g=-4, lp=3000, hp=110), L(CHAIN[2 - i], 0.04, g=-13, p=-3, lp=4500, fo=300), L(CREAK, 0.14, (0.5, 1.5), p=-6, g=-13, lp=1700, fi=60, fo=400)], room=(1.1, 0.12))
    for i in range(3):  # the stone comes down: earth first, then clods and stones
        shot(f"war_stone_{i + 1}", 3.0, [L(DROP, 0.0, p=-2 - i, g=-7, lp=700, hp=66, fo=600), L(CANNON, 0.0, (0.0, 1.0), p=1, g=-9, lp=700, hp=60, fo=400), L(FALLS[(2, 5, 4)[i]], 0.0, p=-5, g=-3, lp=4200, hp=80, fo=500), L(WALL, 0.0, (0.0, 1.6), p=-4 + i, g=-7 - i, lp=3200, hp=80, fo=800), L(GRAVEL, 0.05, ((14.3, 17.3, 21.1)[i], (15.3, 18.2, 22.0)[i]), g=-9, p=-4, lp=4500, hp=200, fo=500)]
             + rp.rubble(0.25, 6, 1.5, i, g=-12, p=-5), room=(1.6, 0.14))
    for i in range(3):  # one click of the winch
        shot(f"war_winch_{i + 1}", 0.7, [click(i, p=-3, lp=6000, hp=160), L(WOODS[i], 0.01, g=-9, p=-4, lp=1800, hp=130, fo=90), L(CREAK, 0.02, (0.3 + i, 0.8 + i), p=-5, g=-14, lp=2000, hp=150, fi=20, fo=250)], room=(0.6, 0.06))
    for i in range(3):  # a stake or a plank driven home
        shot(f"war_mallet_{i + 1}", 0.6, [wood((9, 21, 11)[i], 0.0, 0.35, p=-2 - i, lp=3600, hp=110, fo=150), L(WOODS[i], 0.0, g=-8, p=-3, lp=2000, hp=130, fo=90)], room=(0.6, 0.07))
    for i in range(2):  # a bridge of planks gives way
        shot(f"war_bridge_break_{i + 1}", 3.0, [L(TIMBER[i], 0.0, p=-4, lp=5500, hp=60, fo=600), L(CRACK[i + 2], 0.0, (0.0, 1.2), p=-4, g=-3, lp=4500, fo=500), *[wood((k * 5 + i) % 25, 0.3 + 0.2 * k, 0.9, p=-4, g=-5 - k, lp=2800, fo=400) for k in range(5)],
                                                L(SPLASH[4 + i], 0.75, g=-5, p=-5, lp=4500, fo=600), L(SPLASH[9 + i], 1.1, g=-8, p=-4, lp=4500, fo=600)], room=(1.3, 0.12))
    for i in range(3):  # a burning arrow
        shot(f"war_fire_arrow_{i + 1}", 1.2, [st(LONGBOW[i], 0.0, 0.3, p=-3, lp=6000, hp=90, g=-2), L(FLAME, 0.02, (0.2 * i, 0.2 * i + 1.0), g=-12, p=-2, lp=5000, hp=150, fi=30, fo=500)], room=(0.7, 0.07))


# ------------------------------------------------------------------------------------------------ horns, flight and victory
def moments() -> None:
    for name, secs in (("host", 7.0), ("wave_1", 5.0), ("wave_2", 5.0), ("ours", 5.0), ("champion", 7.0)):
        src = RENDER + f"war_horn_{name}.wav"
        air = [L(src, 0.42, (0.0, secs - 0.6), g=-13, lp=1500, fo=1500)]  # (off the far walls)
        shot(f"war_horn_{name}", secs, [L(src, 0.0, (0.0, secs), lp=6500, fo=900)] + air, room=(2.6, 0.2))
    for i in range(2):  # Halcyon's host runs: it is all one fear, and it goes away from us
        layers = [L(RIOT, 0.0, (132 + 7 * i, 138.5 + 7 * i), g=-2, p=-1, hp=130, lp=3200, fi=300, fo=2500), L(CROWD, 0.0, (8 * i, 8 * i + 6), g=-6, p=-2, hp=140, lp=2600, fi=400, fo=2500)] + cries(51 + i, 14, 2.6, -8, -4, 2, 3600)
        layers += [st((HAFTS + BLADES)[(k * 3 + i) % 20], 0.3 + 0.37 * k, 0.4, g=-13 - k % 4, p=-4, lp=5000, hp=120) for k in range(9)]  # (they throw their arms away)
        shot(f"war_rout_{i + 1}", 6.5, layers, room=(1.9, 0.2))
    for i in range(2):  # ours have won: one great shout, and boards beaten with spears
        beats = [st(HAFTS[(k + i) % 8], 1.3 + 0.42 * (k // 3) + 0.02 * (k % 3), 0.35, g=-9 - 2 * (k % 3), p=-4, lp=3500, hp=90) for k in range(21)]
        shot(f"war_win_{i + 1}", 6.0, cries(61 + i, 18, 0.9, -5, -3, 3, 4600, secs=2.0) + cries(81 + i, 12, 3.2, -8, -3, 3, 4200, at=0.9, secs=2.0) + [L(OGA + "cheers-0/cheers_1.ogg", 0.1, p=-3, g=-3, hp=140, lp=4500, fo=700), L(OGA + "cheers-0/cheers_1.ogg", 1.5, p=-5, g=-5, hp=140, lp=4000, fo=700),
                                        L(CROWD, 0.0, (3 + 9 * i, 9 + 9 * i), g=-4, hp=150, lp=3600, fi=300, fo=2000), *beats], room=(1.9, 0.18))
    shot("war_lose", 6.0, cries(91, 14, 1.8, -7, -8, -3, 2200, secs=2.0) + [L(RIOT, 0.0, (162, 168), g=-2, p=-4, hp=110, lp=1500, fi=500, fo=3000), L(RENDER + "war_horn_wave_1.wav", 0.5, (0.0, 4.8), p=-5, g=-8, lp=1100, fi=300, fo=1800)], room=(2.4, 0.24))


# ------------------------------------------------------------------------------------------------ what never stops (made of the built files)
def scatter(seed: int, length: float, many: int, kinds: list, g: float, lp: float, p: float = 0.0) -> list:
    """`many` single blows over `length` seconds, as they fall in a fight: in bursts, near and far, left and right."""
    r, out = random.Random(seed), []
    for k in range(many):
        t = length * ((k + r.random() * 1.6) / many)
        if k % 5 == 0:
            t += 0.12 * r.random()
        far = r.random()
        name, n = kinds[r.randrange(len(kinds))]
        out.append(L(f"{MADE}{name}_{r.randrange(n) + 1}.wav", round(t % length, 3), (0.0, 0.6), p=round(p + r.uniform(-2.5, 1.5), 1), g=round(g - 11 * far, 1), hp=90, lp=round(lp * (1.0 - 0.55 * far)), fi=1, fo=200))
    return out


def beds() -> None:
    steel, wood, body, men_ = ("war_steel", 8), ("war_board", 6), ("war_body", 5), ("war_effort", 8)
    flaps = [L(LINEN, (2.1 * k) % 15.0, (1.5 + 3.1 * k, 2.9 + 3.1 * k), p=-4 - k % 3, g=-7 - (k * 2) % 5, hp=80, lp=2600, fi=120, fo=400) for k in range(8)]
    loop("war_field", 16.0, [bed(PARK_WIND, 60, 16, hp=90, lp=1600), bed(MILD_WIND, 4, 16, g=-7, hp=110, lp=2200), *flaps], stereo=True)
    # Many men at rest in their harness, as they come: a murmur, leather, rings of mail. Nothing in it keeps time.
    r, gear = random.Random(5), []
    for k in range(34):
        src = (GEAR + f"quiver-leather-squeeze-{k % 15 + 1:02d}.wav", MAIL[k % 4], GEAR + f"belt-buckle-{k % 5 + 1:02d}.wav", CLOAK[k % 5])[k % 4]
        gear.append(L(src, round(14.0 * r.random(), 2), p=-3 - k % 4, g=-9 - 9 * r.random(), hp=180, lp=3600, fi=8, fo=150))
    gear += [st(DRAWS[k % 6], 2.2 + 2.3 * k, 0.5, g=-21, p=-3, lp=5000, hp=500, fo=300) for k in range(5)]
    loop("war_host", 14.0, [bed(MANY, 8, 14, p=-4, g=-4, hp=90, lp=1100), bed(MANY, 30, 14, p=-7, g=-5, hp=70, lp=700), bed(HORSES, 13, 8, p=-3, g=-3, hp=60, lp=900), *gear], stereo=True)
    # The roar of it from afar: a multitude, and what steel there is in it is dull.
    loop("war_roar", 18.0, [bed(RIOT, 54, 18, p=-3, g=-1, hp=80, lp=1300), bed(RIOT, 96, 18, p=-6, g=-1, hp=60, lp=900), bed(CROWD, 2, 18, p=-4, g=-2, hp=110, lp=1700), bed(MANY, 12, 18, p=-5, g=3, hp=80, lp=1400), bed(RUMBLE, 2, 18, p=2, g=-7, hp=40, lp=170)]
         + scatter(7, 18.0, 110, [steel, steel, wood, ("war_heavy", 4)], -9, 3000, -2), stereo=True)
    # In the thick of it: blow upon blow, breath, now and then a cry.
    loop("war_fray", 15.0, [bed(CROWD, 7, 15, p=-3, g=-10, hp=130, lp=2400), bed(RIOT, 72, 15, p=-3, g=-11, hp=120, lp=1900)] + scatter(11, 15.0, 120, [steel, steel, steel, wood, wood, body], 0, 9000) + scatter(12, 15.0, 22, [men_, men_, ("war_fall", 8)], -7, 4000, -1), stereo=True)


LAST = ("war_roar", "war_fray")  # made of built files
AT_ONCE = ("war_steel", "war_heavy", "war_board", "war_body", "war_bow", "war_xbow", "war_arrow_in", "war_ram", "war_arm", "war_stone", "war_winch", "war_mallet", "war_throw", "war_fire_arrow", "war_tower_dock", "war_tower_ramp")  # at full in the frame they are seen


def check() -> bool:
    """real_powers' bar for blows, loops and weight; and steel must ring above 2 kHz while the roar must not."""
    import numpy as np
    import soundfile as sf
    good = rp.check()
    for path in rp.RECIPES:
        name = path.rsplit("/", 1)[1]
        x, sr = sf.read(str(OUT.parents[1].parent / "assets" / "audio" / (path + ".wav")), always_2d=True)
        power = np.abs(np.fft.rfft(x.mean(axis=1))) ** 2
        high = 10 * np.log10(power[np.fft.rfftfreq(len(x), 1 / sr) > 2000].sum() / power.sum())
        if name.startswith("war_steel") and high < -6 or name == "war_roar" and high > -12:
            good = False
            print(f"{name:20s} above 2 kHz: {high:.1f} dB")
        low = power[np.fft.rfftfreq(len(x), 1 / sr) < 120].sum() / power.sum()
        n = int(sr * 0.01)
        level = 10 * np.log10((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(axis=1) + 1e-9)
        late = int(np.argmax(level > level.max() - 4)) * 0.01
        if name.rstrip("_0123456789") in AT_ONCE and (late > 0.06 or low > 0.5):
            good = False
            print(f"{name:20s} at full at {late:.2f} s, {low:.0%} under 120 Hz")
    print("the battle stands" if good else "not good yet")
    return good


def main() -> None:
    for make in (blows, arrows, men, horses, engines, moments, beds):
        make()
    names = sorted((p.rsplit("/", 1)[1] for p in rp.RECIPES), key=lambda n: (n in LAST, n))
    if "--list" in sys.argv:
        print("\n".join(names))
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
