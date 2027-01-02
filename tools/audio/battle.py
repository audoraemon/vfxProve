"""The sounds of the Crusade battle (docs/superpowers/specs/2027-01-01-battle-sound.md and 2027-01-02-war-sound-in-a-mans-ears.md): writes their foley recipes.

    python tools/audio/battle.py            # write every recipe, then build with tools/audio/foley.py <cue> ...
    python tools/audio/battle.py --list     # the cue files it writes, one per line; what is made of other built files comes last
    python tools/audio/battle.py --check    # measure the built files against the bar, exit 1 if one is under it

Real weapons struck on real weapons, bows, horses, film crowds that fight with swords, and men: their strain, their cries, their breath. A blow begins with the air it cuts and lands
LEAD later, so that it is a man's act and not a noise. Two hosts have two kinds of voices: ours rough and higher, Halcyon's deep. Voices have no words: where many men cry out, a dozen
single cries lie over each other, none at the same moment. What is near keeps its edge: no voice is cut under 7 kHz, no steel under 14. Horns are rendered by
tools/audio/music_render.py (war_horn_*). No marching steps.
"""
from __future__ import annotations

import json
import random
import sys

import real_powers as rp
from holy_powers import RING, RINGS, BOULDER, CAGE, CHAIN, CREAK, DROP, GRAVEL, IRONDOOR, METALS, POLE, RUMBLE, SPLIT, TIMBER, WINCH
from living_town import CRACK, MILD_WIND, PARK_WIND, QUERN, ROMAN, SPLASH, bed
from real_powers import CANNON, FALLS, L, OGA, OUT, RENDER, WALL, WM, WOODS, cue

LOOP, SHOT = -23.0, -19.0  # how loud the files are; how loud each is played is the catalog's
STROKES = ("war_steel", "war_heavy", "war_board", "war_mail", "war_body")  # a swing first: they land at LEAD
# What a voice, a shield or a blade lacks where the ear makes it out (dB at 3 kHz and over), take by take, as the bar below measured it.
PRESENCE = {
    "war_hurt_2": 8, "war_call_host_2": 8, "war_effort_host_8": 7, "war_cry_host_1": 7, "war_cry_host_2": 7, "war_cry_host_3": 7, "war_win_1": 7, "war_win_2": 7, "war_effort_10": 6, "war_rout_1": 6, "war_rout_2": 6,
    "war_fall_host_6": 6, "war_effort_host_7": 5, "war_fall_host_7": 5, "war_fall_host_3": 4, "war_hurt_host_5": 4, "war_hurt_host_7": 4, "war_call_host_1": 4, "war_call_host_3": 4, "war_scream_5": 4, "war_call_3": 3, "war_scream_6": 3,
    "war_scream_7": 2, "war_scream_4": 2, "war_scream_1": 2, "war_board_7": 4, "war_steel_3": 2,
}
LEAD = 0.11  # a blow lands so long after its file begins (WarEar.LEAD): the swing comes first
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

# The film reels (USC library): (reel, the second at which it strikes or begins, how long it is).
U = "lib:usc/"
_SWORDS, _MEN1, _MEN2, _HORSE, _CROWD = U + "Red_Library_Weapons_Swords/", U + "Red_Library_Voices_Men_1/", U + "Red_Library_Voices_Men_2/", U + "GOLD_TAPE_38_Horses/", U + "SSE_Library_CROWDS/"
BIGSWORD = [(_SWORDS + "R26-33-Single Large Sword Hits.wav", t) for t in (0.766, 5.178, 14.310, 18.634, 23.440, 27.504, 31.966, 41.510, 46.576)]
EDGES = [(_SWORDS + "R28-04-Sword Hits ans Slides.wav", t) for t in (1.192, 4.522, 8.046, 2.962, 7.160, 23.982, 25.818, 26.640, 35.644, 0.440)]
SLIDES = [(_SWORDS + "R28-04-Sword Hits ans Slides.wav", t) for t in (16.392, 18.942, 38.160, 9.094)] + [(_SWORDS + "R27-01-Large Sword Stab and Slide.wav", t) for t in (18.178, 21.906, 25.532)]
BITES = [(_SWORDS + "R27-07-Sword Plunges and Retracts.wav", t) for t in (4.322, 1.560, 23.120, 28.230, 54.110, 83.910, 90.160, 61.620)]  # (a blade goes through: dry and bright)
TAPS = [(_SWORDS + "R27-01-Large Sword Stab and Slide.wav", t) for t in (3.112, 12.074, 14.352)]
UNSHEATHED = [(_SWORDS + "R26-25-Drawing Swords From Sheaths.wav", t, n) for t, n in ((4.192, 0.44), (12.602, 0.42), (16.138, 0.50), (20.346, 0.55), (28.528, 0.43))]
SWISH = [(_SWORDS + "R26-27-Sword Whooshes.wav", t) for t in (2.970, 5.600, 8.232, 10.166, 11.964, 14.006, 16.438)] + [(_SWORDS + "R26-31-Large Sword Whooshes.wav", t) for t in (4.026, 5.992, 7.930, 11.984, 13.886, 17.856)]  # (where each is at its height)
PLATE = [(U + "SSE_Library_WEAPONS/WEAPArmr_metal armor helmet open & close; hinges and_CS_USC.wav", t) for t in (1.688, 4.814, 7.914, 10.710, 11.584, 13.620, 21.250, 24.146, 26.364, 32.950, 38.830)]
FLIGHTS = [(U + "SSE_Library_WEAPONS/WEAPArro_Five arrows whoosh by_CS_USC.wav", t, n) for t, n in ((0.358, 0.32), (1.340, 0.40), (2.592, 0.22), (3.584, 0.35), (4.896, 0.32))]
INTO_MAN = [(U + "SSE_Library_WEAPONS/WEAPArro_Shooting person with arrow_CS_USC.wav", t) for t in (2.512, 3.406, 4.652, 7.674)]
BEAM = [(U + "SSE_Library_WEAPONS/WEAPSiege_Battering ram an large heavy door_CS_USC.wav", t) for t in (0.494, 4.070, 7.602, 14.430)]
STRAIN = _MEN2 + "R26-08-Man Grunts and Strains.wav"  # one man, close by, for two minutes
MALE, PAIN, GROWL, YELLED = _MEN2 + "R19-16-Male Grunts.wav", U + "Red_Library_Fights/R15-29-Man Grunting in Pain.wav", _MEN1 + "R15-31-Man Growling and Grunting.wav", _MEN2 + "R28-33-Man Long and Short Yells.wav"
SCREAM1, SCREAM2, MOANS, SOBS, CHOKE = (_MEN1 + n + ".wav" for n in ("R21-09-Man Screams", "R21-11-Man Screams", "R21-08-Man Moans", "R21-33-Man Sobs", "R15-46-Man Choking"))  # (a studio voice speaks in R21-08 from 5.0 to 7.5 s, in R21-33 to 5.7 s and from 14.2 s)
_VOX = U + "SSE_Library_VOICES/"
MALESCREAM, DEATH, CLIFF, WHEEZE = _VOX + "VOXScrm_Male scream_CS_USC.wav", _VOX + "VOXScrm_Man_s death scream_CS_USC.wav", _VOX + "VOXScrm_Man grunts and falls off cliff_CS_USC.wav", _VOX + "VOXMale_Wheezing of dying man who_s been shot_CS_USC.wav"
CALM_AIR, SPENT = _MEN1 + "R15-30-Man Breathing Heavily.wav", _MEN1 + "R15-33-Man Out of Breath.wav"  # (a studio voice from 48.9 s in the first)
GOES_DOWN = [(U + "GOLD_TAPE_24_Body_Falls/G24-03-Body Fall with Grunt, Hit and Roll.wav", t, n) for t, n in ((2.60, 1.4), (5.40, 1.4), (12.80, 1.4), (17.90, 1.4), (22.90, 1.4), (33.30, 1.4))]
CALLS = [(_HORSE + "G38-12-Horse Whinnies.wav", 14.85, 2.1), (_HORSE + "G38-15-Perfect Horse Whinny.wav", 10.78, 1.6), (_HORSE + "G38-12-Horse Whinnies.wav", 18.90, 2.0), (U + "SSE_Library_ANIMALS/ANMLHors_Classic horse whinny_CS_USC.wav", 0.45, 1.6),
         (U + "SSE_Library_ANIMALS/ANMLHors_Excited horse whinny; strange squealing;_CS_USC.wav", 0.68, 1.7), (_HORSE + "G38-12-Horse Whinnies.wav", 6.92, 2.0)]
SHRIEKS = [(_HORSE + "G38-17-Many Horse Whinnies.wav", 4.90, 2.4), (_HORSE + "G38-17-Many Horse Whinnies.wav", 15.90, 1.8), (_HORSE + "G38-17-Many Horse Whinnies.wav", 10.80, 2.3), (U + "Red_Library_Animals_Horses_1/R13-02-Scared Neighs.wav", 0.68, 1.2)]
SNORTS = [(_HORSE + "G38-16-Four Horse Snorts.wav", 2.00, 0.45), (_HORSE + "G38-16-Four Horse Snorts.wav", 5.90, 0.60), (_HORSE + "G38-16-Four Horse Snorts.wav", 8.50, 0.70), (_HORSE + "G38-08-Horses Snorting.wav", 41.60, 0.70), (_HORSE + "G38-08-Horses Snorting.wav", 38.30, 0.90)]
SCOLDS = [(U + "SSE_Library_BIRDS/BIRDMisc_Raven scolding_CS_USC.wav", t, n) for t, n in ((13.88, 1.5), (10.58, 1.2), (25.08, 0.6), (17.48, 1.3), (22.15, 1.0))]
# Crowds that fight with swords (not the first two seconds of the field, nor the last three of the hall: something else plays there), men who riot, a stadium that screams.
FIELD, HALL, CLICKS, GROANS = _CROWD + "CRWDBatl-SWORDS_Large crowd fighting outdoors with swords_CS_USC.wav", _CROWD + "CRWDBatl_Crowd fights in large room_CS_USC.wav", _CROWD + "CRWDBatl_Group of men yelling with sword fight clicking_CS_USC.wav", _CROWD + "CRWDBatl_Sword fight clicking with groans_CS_USC.wav"
MEN_RIOT, GIANT, GIANT_JOY = (U + "GOLD_TAPE_28_29_30_Crowds/" + n + ".wav" for n in ("G29-54-Men Yell  Riot", "G29-39-Giant Crowd Yells", "G29-38-Giant Crowd Cheering"))
SHRIEKERS = U + "Red_Library_Fights/R16-09-Men Grunting and Shrieking.wav"
HEART = OGA + "heartbeat-sounds/heartbeat_slow_0.wav"
COUGHS = [OGA + f"80-cc0-creature-sfx/80-CC0-creature-SFX_0/cough_0{i}.ogg" for i in (1, 2, 3)]
PRAYERS = [OGA + f"creepy-incoherent-chanting/chant{i}.wav" for i in (1, 3, 7, 13, 19, 20)]
CLEAR = [["peak", 3200, 5, 0.7], ["highshelf", 5500, 5]]  # an old or dull voice gets back what makes it a voice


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
    if name.rstrip("_0123456789") in STROKES:  # a blow stands over its own ring: the next one needs the room
        rings = name.startswith(("war_steel", "war_heavy"))
        more.setdefault("env", [[0, 0], [LEAD + 0.05, 0], [LEAD + 0.2, -9 if rings else -14], [LEAD + 0.5, -20 if rings else -28], [length, -34]])
    if name in PRESENCE:
        more["eq"] = [["peak", 3000, PRESENCE[name], 0.7], ["highshelf", 4500, PRESENCE[name]]]
    cue("war/" + name, length, lufs, layers, room, **more)


def loop(name: str, length: float, layers: list, **more) -> None:
    cue("war/" + name, length, LOOP, layers, None, loop=True, **more)


def cries(seed: int, count: int, spread: float, g: float, low: float = -5.0, high: float = 1.0, lp: float = 4200, at: float = 0.0, secs: float = 1.5) -> list:
    """Many men at once: no two begin together, none at his own pitch, so no one is to be made out."""
    r = random.Random(seed)
    return [L(YELLS[(seed * 5 + i * 3) % len(YELLS)], at + spread * r.random() ** 1.3, (0.0, secs), p=round(r.uniform(low, high), 1), g=g - r.uniform(0, 6), hp=130, lp=lp - r.uniform(0, 1400), fi=20, fo=450)
            for i in range(count)]


def swing(k: int, g: float = -9.0, **more) -> dict:
    """The air a blade cuts, at its height just before the blow lands."""
    src, t = SWISH[k % len(SWISH)]
    return L(src, LEAD - 0.095, (t - 0.07, t + 0.14), g=g, hp=180, fi=25, fo=70, **more)


def lands(one: tuple, secs: float, after: float = 0.0, **more) -> dict:
    """A stroke of a reel that lands with the blow."""
    return L(one[0], LEAD + after - 0.004, (one[1] - 0.004, one[1] + secs), **{"fi": 1.0, "fo": min(220.0, secs * 600), **more})


def voice(src: str, t: float, secs: float, at: float = 0.0, **more) -> dict:
    """A man, close by: from second `t` of a reel, its hiss taken away."""
    more = {"hp": 90, "lp": 12000, "hiss": 14, "fi": 6.0, "fo": min(260.0, secs * 450), **more}
    return L(src, at, (t, t + secs), **more)


# ------------------------------------------------------------------------------------------------ single blows
def blows() -> None:
    near = (0.55, 0.05)  # (what is near stands close and dry; a long room would be one more roar)
    for i in range(10):  # steel on steel: the swing, a hard stroke that rings, a second edge, the arm behind it
        main = (BIGSWORD + EDGES)[(0, 9, 2, 10, 4, 11, 6, 14, 8, 15)[i]]
        layers = [swing(i, -8), lands(main, 0.5, p=(0, -2, 1, -1, 0, -3, -1, 0, 2, -2)[i], hp=220), lands(BLADES[i % 12], 0.3, 0.004, g=-5, p=-2 - i % 3, hp=250), lands(HEAVY[(i * 3 + 1) % 8], 0.3, 0.007, g=-9, p=-4, lp=9000, hp=170),
                  L(PUNCH[i % 4], LEAD, g=-13, p=-1, lp=1000, hp=130, fo=80)]
        if i % 3 == 0:  # edge slides on edge
            layers.append(L(SLIDES[i // 3][0], LEAD + 0.05, (SLIDES[i // 3][1], SLIDES[i // 3][1] + 0.4), g=-9, hp=700, fi=20, fo=180))
        shot(f"war_steel_{i + 1}", 0.95, layers, near)
    for i in range(5):  # a knight's or the Champion's blow: plate, and the weight behind it
        shot(f"war_heavy_{i + 1}", 1.25, [swing(7 + i, -7, p=-3), lands(BIGSWORD[(3, 5, 7, 1, 8)[i]], 0.55, p=-4 - i % 2, hp=140), lands(PLATE[(0, 4, 6, 7, 5)[i]], 0.35, 0.003, g=-3, p=-4, hp=110), lands(HEAVY[i], 0.4, 0.008, g=-5, p=-6, lp=9000, hp=110),
                                         L(METALS[i % 5], LEAD + 0.02, g=-12, p=-3, lp=8000, hp=200, fo=260), L(PUNCH[1 + i % 3], LEAD, g=-7, p=-3, lp=900, hp=80, fo=120)], (0.8, 0.07))
    for i in range(8):  # a shield: wood, and the iron rim
        shot(f"war_board_{i + 1}", 0.85, [swing(i + 3, -10 if i != 3 else -16), lands(HAFTS[i if i != 6 else 1], 0.35, p=(-2, -3, -1, 0, -4, -2, -6, -1)[i], lp=12000, hp=100), L(IMPACT[(9, 11, 21, 8, 10, 12, 17, 22)[i]], LEAD - 0.002, (FIRST[(9, 11, 21, 8, 10, 12, 17, 22)[i]] - 0.004, FIRST[(9, 11, 21, 8, 10, 12, 17, 22)[i]] + 0.35), g=-3, p=-2, lp=7000, hp=110, fi=1, fo=200),
                                         lands(PLATE[(4, 6, 0, 7, 2, 9, 3, 8)[i]], 0.2, 0.003, g=-9, p=1, hp=900), L(PUNCH[i % 4], LEAD, g=-11, p=-2, lp=900, hp=110, fo=90)], near)
    for i in range(6):  # mail: a dull blow, a blade that bites, rings that scatter
        shot(f"war_mail_{i + 1}", 0.85, [swing(i + 5, -9), lands(BITES[i], 0.22, p=-1 - i % 2, hp=300), lands(TAPS[i % 3], 0.18, 0.003, g=-4, p=-3, hp=250), L(PUNCH[i % 4], LEAD, g=-3, p=-1 - i % 2, lp=2600, hp=120, fo=110), L(MAIL[i % 4], LEAD + 0.015, g=-5, p=2, hp=500, fo=180),
                                        L(CHAIN[i % 3], LEAD + 0.03, g=-14, p=3, hp=900, fo=240)], near)
    for i in range(6):  # a body: cloth and weight, the breath knocked out of him; nothing wet
        gasp = ((PAIN, 0.828, 0.2), (STRAIN, 30.352, 0.25), (STRAIN, 62.998, 0.13), (STRAIN, 110.920, 0.17), (STRAIN, 120.370, 0.18), (STRAIN, 91.326, 0.26))[i]
        shot(f"war_body_{i + 1}", 0.8, [swing(i, -8), L(PUNCH[i % 4], LEAD, g=0, p=-1 - i % 3, lp=4200, hp=110, fo=130), lands(INTO_MAN[i % 4], 0.25, g=-4, p=-1, hp=110, lp=6000), L(CLOAK[i % 5], LEAD + 0.015, g=-6, p=-1, hp=250, fo=180), voice(*gasp, at=LEAD + 0.04, g=-7, p=-1, hp=160)], near)
    for i, (src, t, n) in enumerate(UNSHEATHED):  # a sword is drawn
        shot(f"war_draw_{i + 1}", 0.9, [L(src, 0.0, (t, t + n + 0.2), p=(0, -1, 1, -2, 0)[i], hp=300, hiss=10, fi=10, fo=200), L(CLOAK[i], 0.0, g=-12, hp=250, fo=150)], near)
    for i in range(6):  # a man shifts in his harness: a buckle, a strap, rings, a helmet set right
        a, b = GEAR + f"quiver-leather-squeeze-{i * 2 + 1:02d}.wav", GEAR + f"belt-buckle-{i % 5 + 1:02d}.wav"
        shot(f"war_gear_{i + 1}", 1.1, [L(a, 0.0, hp=200, fo=200), L(MAIL[i % 4], 0.12 + 0.05 * (i % 3), g=-4, p=1, hp=400, fo=200), L(b, 0.3, g=-8, hp=400, fo=150)] + ([L(PLATE[i][0], 0.34, (PLATE[i][1] - 0.01, PLATE[i][1] + 0.3), g=-8, p=1, hp=300, fo=180)] if i % 2 else []), near)


def arrows() -> None:
    bows = [LONGBOW[0], RECURVE[0], LONGBOW[1], RECURVE[1], LONGBOW[2]]
    for i, b in enumerate(bows):  # the string, the arrow away
        shot(f"war_bow_{i + 1}", 0.7, [st(b, 0.0, 0.3, p=-1 - i % 2, hp=90), L(FLIGHTS[i][0], 0.02, (FLIGHTS[i][1] + 0.1, FLIGHTS[i][1] + 0.3), g=-17 if i < 4 else -27, p=3, hp=500, fi=10, fo=120), L(WOODS[i % 3], 0.0, g=-17, p=-4, lp=1500, hp=130, fo=60)], room=(0.5, 0.05))
    for i in range(4):
        shot(f"war_xbow_{i + 1}", 0.7, [st(CROSSBOW[i], 0.0, 0.35, p=-2 - i % 2, hp=80), wood((10, 11, 12, 21)[i], 0.0, 0.3, g=-9, p=-3, lp=4000, hp=130, fo=120)], room=(0.5, 0.05))
    for i in range(3):  # a company looses together, and the sky hisses
        r, layers = random.Random(40 + i), []
        for k in range(18):
            layers.append(st((LONGBOW + RECURVE)[(k * 4 + i) % 9], 0.30 * r.random() ** 0.8, 0.28, g=-r.uniform(0, 7), p=-r.uniform(0, 3.5), lp=11000 - 300 * k, hp=100))
        for k in range(9):
            f = FLIGHTS[(i + k) % 5]
            layers.append(L(f[0], 0.14 + 0.11 * k + 0.05 * r.random(), (f[1], f[1] + f[2]), g=-7 - k, p=r.uniform(-3, 3), hp=350, fi=60, fo=150))
        shot(f"war_volley_{i + 1}", 1.7, layers, room=(0.8, 0.08))
    for i, (src, t, n) in enumerate(FLIGHTS):  # one goes by, close
        shot(f"war_arrow_by_{i + 1}", 0.6, [L(src, 0.0, (t, t + n + 0.1), p=(0, -1, 1, -2, 2)[i], hp=220, fi=25, fo=120), st(PASSES[i], 0.02, 0.45, g=-8, hp=300, fi=40, fo=200)], room=(0.5, 0.04))
    for i in range(6):  # one goes into the ground
        shot(f"war_arrow_in_{i + 1}", 0.6, [st(GOES_IN[i], 0.0, 0.3, p=-2 - i % 3, lp=9000, hp=90), L(PUNCH[i % 4], 0.002, g=-9, p=-1, lp=2200, hp=130, fo=80), L(GRAVEL, 0.01, (14.3 + 0.9 * i, 14.5 + 0.9 * i), g=-15, p=3, hp=700, fo=90)], room=(0.5, 0.04))
    for i in range(5):  # one goes into a shield, and hums there
        shot(f"war_arrow_shield_{i + 1}", 0.7, [st(GOES_IN[i], 0.0, 0.3, p=-1, hp=110), wood((9, 11, 21, 10, 12)[i], 0.0, 0.3, g=-3, p=1, lp=8000, hp=130, fo=170), L(WOODS[i % 3], 0.0, g=-8, p=1, hp=200, fo=120)], room=(0.5, 0.05))
    for i, one in enumerate(INTO_MAN):  # one goes into a man: a thud, no more
        shot(f"war_arrow_man_{i + 1}", 0.7, [L(one[0], 0.0, (one[1] - 0.006, one[1] + 0.35), hp=90, fi=1, fo=220), st(GOES_IN[(i + 2) % 6], 0.0, 0.2, g=-7, hp=300), L(PUNCH[(i + 1) % 4], 0.0, g=-6, p=-1, lp=3000, hp=120, fo=100), L(CLOAK[i], 0.02, g=-9, hp=300, fo=150)], room=(0.5, 0.04))


def men() -> None:
    close = (0.5, 0.05)
    ours = [(STRAIN, 12.988, 0.39, 1), (STRAIN, 14.680, 0.37, 0), (STRAIN, 16.340, 0.39, 2), (STRAIN, 22.236, 0.41, 0), (STRAIN, 80.048, 0.31, 1), (STRAIN, 89.444, 0.37, -1), (STRAIN, 99.236, 0.47, 1), (STRAIN, 105.660, 0.36, 0), (STRAIN, 106.340, 0.43, 2), (MALE, 0.350, 0.30, 0)]
    for i, (src, t, n, p) in enumerate(ours):  # an arm's effort, one of ours
        shot(f"war_effort_{i + 1}", 0.7, [voice(src, t, n + 0.06, p=p)], close)
    theirs = [(STRAIN, 74.554, 0.33, -4), (STRAIN, 98.342, 0.38, -5), (STRAIN, 103.250, 0.50, -4), (STRAIN, 104.554, 0.52, -3), (STRAIN, 107.764, 0.53, -4), (STRAIN, 82.306, 0.49, -5), (GROWL, 4.508, 0.43, -1), (GROWL, 6.258, 0.33, -2), (STRAIN, 19.386, 0.38, -4)]
    for i, (src, t, n, p) in enumerate(theirs):  # one of Halcyon's: deep and short
        shot(f"war_effort_host_{i + 1}", 0.8, [voice(src, t, n + 0.06, p=p, hp=75, eq=[["highshelf", 3000, 3]])], close)
    for i, (t, n, p) in enumerate(((10.442, 1.38, 0), (28.566, 1.40, -3), (32.050, 1.14, 1), (49.512, 1.22, -4), (33.954, 1.02, -2), (46.964, 1.45, 0), (124.456, 1.00, -4))):  # shield against shield, and neither gives way
        shot(f"war_strain_{i + 1}", 1.9, [voice(STRAIN, t, n, p=p), L(CLOAK[i % 5], 0.3, g=-13, hp=250, fo=200), L(CREAK, 0.2, (0.3 + i * 0.4, 1.1 + i * 0.4), p=2, g=-20, hp=300, lp=6000, fi=60, fo=300)], close)
    for i, (src, t, n, p) in enumerate(((STRAIN, 26.490, 0.77, 0), (STRAIN, 75.370, 0.54, 1), (STRAIN, 79.020, 0.65, 0), (STRAIN, 81.350, 0.45, 2), (STRAIN, 45.248, 0.88, 1), (STRAIN, 83.272, 0.67, 0), (MALE, 2.000, 0.59, 1), (YELLED, 6.204, 0.40, 1))):  # struck, and he lives
        shot(f"war_hurt_{i + 1}", 1.1, [voice(src, t, n + 0.08, p=p, **({"eq": CLEAR} if src != STRAIN else {}))], close)
    for i, (src, t, n, p) in enumerate(((STRAIN, 47.900, 0.52, -4), (STRAIN, 57.224, 0.47, -5), (STRAIN, 61.060, 0.92, -4), (STRAIN, 110.108, 0.58, -5), (STRAIN, 115.280, 0.59, -3), (MALE, 7.956, 0.55, -2), (PAIN, 17.264, 0.51, -1))):
        shot(f"war_hurt_host_{i + 1}", 1.2, [voice(src, t, n + 0.08, p=p, hp=75, eq=[["highshelf", 3000, 3]] if src == STRAIN else CLEAR)], close)
    down = lambda i, at, g=-4: [L(GOES_DOWN[i][0], at, (GOES_DOWN[i][1], GOES_DOWN[i][1] + 1.0), g=g, hp=80, hiss=12, fi=5, fo=350), L(MAIL[i % 4], at + 0.08, g=g - 7, p=-1, hp=350, fo=220)]  # noqa: E731
    cries_ = [(SCREAM2, 2.988, 0.92, 0), (STRAIN, 121.324, 1.02, 1), (SCREAM2, 5.090, 0.95, 1), (STRAINS[9], 0.0, 0.8, 0), (STRAIN, 79.020, 0.65, 3), (STRAINS[14], 0.0, 0.8, 1), (SCREAM2, 7.916, 0.86, 2), (STRAINS[4], 0.0, 0.8, 0)]
    for i, (src, t, n, p) in enumerate(cries_):  # a man of ours goes down: his cry, cut short, and the weight of him
        shot(f"war_fall_{i + 1}", 1.7, [voice(src, t, min(n, 0.8), p=p, **({"eq": CLEAR} if src != STRAIN else {}))] + down(i % 6, 0.34), (0.7, 0.08))
    for i, (src, t, n, p) in enumerate([(SCREAM2, 2.988, 0.9, -4), (STRAIN, 28.566, 0.9, -5), (SCREAM2, 12.016, 0.8, -4), (STRAIN, 121.324, 0.9, -5), (STRAINS[8], 0.0, 0.8, -5), (MOANS, 2.910, 0.9, 0), (YELLS[8], 0.0, 0.8, -4)]):  # one of Halcyon's
        shot(f"war_fall_host_{i + 1}", 1.9, [voice(src, t, n, p=p, hp=70, eq=CLEAR if src != STRAIN else [["highshelf", 3000, 3]])] + down((i + 3) % 6, 0.38, -3), (0.7, 0.08))
    screams = [(SCREAM1, 7.396, 1.24, 0), (SCREAM2, 12.016, 0.80, 1), (DEATH, 0.02, 2.4, 0), (SCREAM1, 1.126, 1.70, 1), (MALESCREAM, 0.15, 2.4, 1), (SCREAM1, 5.240, 1.36, -2), (CLIFF, 4.000, 2.30, 0)]
    for i, (src, t, n, p) in enumerate(screams):  # a scream over the field
        shot(f"war_scream_{i + 1}", 3.2, [voice(src, t, n, p=p, hp=120, eq=CLEAR, fo=400)], (1.5, 0.14))
    dying = [[voice(WHEEZE, 0.33, 1.25, hp=170, eq=[["highshelf", 1800, 12]]), voice(WHEEZE, 6.91, 1.7, at=1.5, g=-2, hp=170, eq=[["highshelf", 1800, 12]])], [voice(MOANS, 2.91, 0.93, eq=CLEAR), voice(WHEEZE, 12.80, 2.3, at=1.1, g=-2, hp=170, eq=[["highshelf", 1800, 12]])],
             [voice(CHOKE, 9.21, 0.5, eq=CLEAR), voice(CHOKE, 4.76, 0.3, at=0.75, g=-3, eq=CLEAR), voice(CHOKE, 10.24, 0.9, at=1.3, g=-3, eq=CLEAR)], [voice(MOANS, 9.57, 0.86, p=-1, eq=CLEAR), voice(SPENT, 4.90, 0.9, at=1.2, g=-7)], [voice(WHEEZE, 3.77, 1.24, p=1, hp=170, eq=[["highshelf", 1800, 12]]), voice(MOANS, 2.91, 0.93, at=1.6, p=-3, g=-4, eq=CLEAR)]]
    for i, layers in enumerate(dying):  # someone lies there who will not get up
        shot(f"war_dying_{i + 1}", 4.0, layers, (0.6, 0.06))
    for i, (t, n) in enumerate(((5.75, 1.85), (8.98, 1.95), (12.30, 1.75))):  # someone weeps when it is over
        shot(f"war_sob_{i + 1}", 2.6, [voice(SOBS, t, n, p=(0, -1, 1)[i], fo=300)], (0.8, 0.08))
    for i, (t, n) in enumerate(((12.134, 1.37), (42.428, 1.35), (45.060, 1.20), (4.690, 1.00), (27.376, 0.94), (1.720, 1.22))):  # the man beside us breathes; his heart
        shot(f"war_breath_{i + 1}", 2.2, [voice(CALM_AIR, t, n, hp=150, fo=300)], None)
    for i, (t, n) in enumerate(((4.902, 0.95), (6.060, 1.05), (3.552, 1.25), (7.538, 0.62))):
        shot(f"war_pant_{i + 1}", 1.4, [voice(SPENT, t, n, hp=150, fo=200)], None)
    for i in range(2):
        shot(f"war_heart_{i + 1}", 0.8, [L(HEART, 0.0, (0.0, 0.62), p=4 + i, hp=45, lp=900, fo=150), L(PUNCH[0], 0.0, p=-7, g=-8, hp=110, lp=520, fo=70), L(PUNCH[0], 0.245, p=-5, g=-11, hp=120, lp=520, fo=60)], None, eq=[["peak", 210, 7, 0.8]])
    # The ears after a blow close by: one soft high tone that stands in the head and goes.
    # (the glass is struck again 1.7 s on: each piece ends before that, and the next has begun)
    shot("war_ears", 4.2, [L(RING, 0.42 * k, (RINGS[2 + k % 2] + 0.25, RINGS[2 + k % 2] + 1.60), p=14, g=-1.5 * k, hp=1500, lp=3800, fi=260, fo=300) for k in range(8)] + [L(RING, 0.15 + 0.95 * k, (RINGS[3 - k % 2] + 0.25, RINGS[3 - k % 2] + 1.60), p=-1, g=-5 - 3 * k, hp=800, lp=3000, fi=450, fo=600) for k in range(3)], (1.2, 0.2), env=[[0, 0], [0.6, -2], [4.1, -24]])
    for i, c in enumerate((COUGHS[0], COUGHS[1], COUGHS[2], CHOKE)):  # before the fight: someone coughs
        shot(f"war_cough_{i + 1}", 1.0, [L(c, 0.0, p=-3, hp=120, lp=8000, fo=150) if i < 3 else voice(CHOKE, 4.752, 0.3, eq=CLEAR)], close)
    for i in range(6):  # and someone says his prayer, low
        shot(f"war_prayer_{i + 1}", 4.4, [L(PRAYERS[i], 0.0, (0.3, 4.2), p=(-2, -4, -3, -5, -2, -4)[i], hp=120, lp=7000, fi=250, fo=700, eq=[["peak", 2800, 4, 0.7]])], (0.6, 0.06))
    for i, (src, t, n, p) in enumerate(((_YELL + "1yell14.wav", 0.0, 1.3, 0), (_YELL + "3yell8.wav", 0.0, 1.3, 1), (_YELL + "yell13.wav", 0.0, 1.3, 0))):  # one voice along the line, without a word
        shot(f"war_call_{i + 1}", 2.0, [voice(src, t, n, p=p, hp=130, eq=CLEAR)], (1.2, 0.14))
        shot(f"war_call_host_{i + 1}", 2.2, [voice(YELLS[(2, 9, 13)[i]], 0.0, 1.3, p=-5, hp=90, eq=CLEAR)], (1.3, 0.16))
    for i in range(3):  # a host cries out as it strikes: ours, then theirs
        layers = cries(3 + i, 18, 0.5, -3, -1, 3, 9000) + cries(13 + i, 8, 1.0, -8, -2, 2, 6000)
        shot(f"war_cry_{i + 1}", 3.0, layers + [L(MEN_RIOT, 0.0, (6 + 4.5 * i, 9 + 4.5 * i), g=-3, hp=160, lp=8000, fi=200, fo=1200), L(SHRIEKERS, 0.1, (0.1 + 2 * i, 2.4 + 2 * i), g=-9, hp=200, hiss=10, fi=150, fo=900)], room=(1.5, 0.14))
        layers = cries(103 + i, 18, 0.35, -3, -7, -4, 7500) + cries(113 + i, 8, 0.8, -8, -8, -5, 5000)
        shot(f"war_cry_host_{i + 1}", 3.2, layers + [L(GIANT, 0.0, (20 + 9 * i, 23 + 9 * i), g=-4, p=-3, hp=110, lp=7000, fi=150, fo=1300)], room=(1.8, 0.16))
    for i in range(3):  # the lines meet: one wall of boards, steel and breath
        r = random.Random(70 + i)
        crash = [st((HAFTS + HEAVY + BLADES)[(k * 3 + i) % 28], 0.02 + 0.55 * r.random() ** 1.7, 0.4, g=-r.uniform(0, 8), p=-r.uniform(1, 6), lp=13000, hp=80) for k in range(30)]
        crash += [L(PLATE[(k * 2 + i) % 11][0], 0.02 + 0.5 * r.random() ** 1.5, (PLATE[(k * 2 + i) % 11][1] - 0.005, PLATE[(k * 2 + i) % 11][1] + 0.35), g=-r.uniform(3, 9), p=-r.uniform(0, 5), hp=120, fi=1, fo=200) for k in range(8)]
        shot(f"war_meet_{i + 1}", 3.0, crash + [wood((0, 5, 17)[i], 0.0, 1.4, g=-2, p=-3, lp=4500, hp=70, fo=600), L(DROP, 0.0, g=-9, lp=420, hp=55, fo=400)] + cries(23 + i, 9, 0.5, -9, -4, 1, 7000) + [L(FIELD, 0.15, (6.0 + 3 * i, 8.7 + 3 * i), g=-6, hp=150, lp=9000, fi=200, fo=1400)], room=(1.2, 0.12))


def horses() -> None:
    for i, (a, p) in enumerate(((6.3, 0), (6.9, -2), (5.6, 1))):  # a few ride by
        snort = SNORTS[i]
        shot(f"war_ride_by_{i + 1}", 3.4, [L(HORSES, 0.0, (a, a + 3.3), p=p, hp=70, lp=9000, fi=350, fo=1100, eq=[["highshelf", 3000, 4]]), L(HORSES, 0.13, (a + 0.4, a + 3.4), p=p - 3, g=-6, hp=60, lp=3600, fi=400, fo=1000), L(snort[0], 1.1, (snort[1], snort[1] + snort[2]), g=-9, p=-2, hp=150, hiss=12, fi=20, fo=200)], room=(0.9, 0.07))
    # Seventy of them: the six, over and over, none of the passes at the same pace.
    rides = [L(HORSES, (k * 1.31) % 8.0, (6.2 + (k * 0.37) % 0.9, 9.2 + (k * 0.37) % 0.9), p=(0, -2, 1.5, -3.5, -1, 0.7, -2.7, -4.5)[k % 8], g=-(k * 2) % 5, hp=60, lp=8500 - 420 * k, fi=700, fo=900, eq=[["highshelf", 2500, 4]]) for k in range(12)]
    loop("war_gallop", 8.0, rides + [bed(RUMBLE, 3, 8, g=-8, p=2, hp=40, lp=160)])
    for i, (src, t, n) in enumerate(CALLS):  # a horse calls
        shot(f"war_neigh_{i + 1}", n + 0.9, [L(src, 0.0, (t, t + n), p=(0, 0, -1, 0, -2, 1)[i], hp=180, hiss=14, fi=20, fo=350, eq=[["peak", 3000, 3, 0.7]])], room=(1.0, 0.1))
    for i, (src, t, n) in enumerate(SHRIEKS):  # a horse is struck
        shot(f"war_shriek_{i + 1}", n + 0.7, [L(src, 0.0, (t, t + n), p=(0, 1, -1, 0)[i], hp=200, hiss=14, fi=8, fo=400, eq=[["peak", 3000, 3, 0.7]])], room=(0.9, 0.09))
    for i, (src, t, n) in enumerate(SNORTS):  # a horse is uneasy
        shot(f"war_snort_{i + 1}", n + 0.5, [L(src, 0.0, (t, t + n + 0.1), p=-1, hp=100, hiss=16, fi=10, fo=200), L(GEAR + f"belt-buckle-{i + 1:02d}.wav", n * 0.5, g=-14, hp=500, fo=150)], room=(0.5, 0.05))
    for i, (src, t, n) in enumerate(SCOLDS):  # ravens come
        shot(f"war_raven_{i + 1}", n + 1.2, [L(src, 0.0, (t, t + n), p=-2, hp=200, hiss=12, fi=10, fo=250)], room=(1.6, 0.16))


# ------------------------------------------------------------------------------------------------ engines
def engines() -> None:
    for i in range(3):  # the ram on the gate: the trunk, the boards, the bars behind them
        shot(f"war_ram_{i + 1}", 2.2, [wood((2, 5, 17)[i], 0.0, 1.4, p=-4, lp=7000, hp=68, fo=700), wood((8, 9, 11)[i], 0.0, 0.9, p=-4, g=-3, lp=6000, hp=90, fo=400), L(DROP, 0.0, p=-1, g=-8, lp=420, hp=55, fo=300), L(IRONDOOR, 0.03, (0.0, 0.9), p=-3 - i, g=-9, lp=3200, hp=160, fo=500),
                                       L(CHAIN[i], 0.09, g=-13, p=-2, lp=9000, hp=400, fo=400), L(CRACK[6 + i], 0.05, (0.0, 0.8), g=-10, p=-3, lp=7000, fo=400), L(BEAM[i][0], 0.0, (BEAM[i][1] - 0.01, BEAM[i][1] + 0.7), g=-3, hp=65, fi=2, fo=300)], room=(1.5, 0.14))
    # The gate gives way: one great crack, the leaves go over, boards and iron come down.
    falls = [wood((3 + 2 * k) % 25, 0.55 + 0.21 * k, 1.2, p=-4 - k % 3, g=-3 - k, lp=6500, hp=60, fo=500) for k in range(7)]
    shot("war_gate_break", 4.6, [L(SPLIT, 0.0, (0.0, 1.8), p=-4, lp=6000, hp=60, fo=600), L(TIMBER[0], 0.03, p=-5, g=-1, lp=5000, hp=60, fo=700), L(DROP, 0.5, p=-2, g=-5, lp=600, hp=52, fo=600), L(WALL, 0.5, p=-3, g=-4, lp=3200, hp=70, fo=900), L(METALS[2], 0.62, g=-9, p=-5, lp=4500, fo=500),
                                 L(METALS[4], 1.15, g=-12, p=-3, lp=4500, fo=500), *falls, *cries(31, 8, 0.8, -15, at=0.5)], room=(2.4, 0.2))
    # The siege tower rolls: wheels under a great weight, every joint at work.
    groans = [L(CREAK, 1.1 * k + (0.0, 0.3, 0.1)[k % 3], (0.2 + 0.3 * (k % 4), 1.6 + 0.3 * (k % 4)), p=-6 - (k * 3) % 5, g=-7 - k % 4, hp=70, lp=2200, fi=120, fo=500) for k in range(10)]
    knocks = [L(IMPACT[(k * 7) % 25], 0.43 + 1.53 * k + (0.0, 0.22, -0.16)[k % 3], (0.0, 0.7), p=-6, g=-11 - k % 3, lp=1300, hp=50, fo=300) for k in range(8)]
    loop("war_tower_roll", 12.0, [bed(QUERN, 4, 12, p=-5, g=-3, hp=60, lp=1500), bed(ROMAN, 12, 12, p=-4, g=-7, hp=60, lp=1100), bed(BOULDER, 0.2, 3.2, p=-4, g=-8, hp=45, lp=400), *groans, *knocks])
    shot("war_tower_dock", 2.4, [wood(17, 0.0, 1.5, p=-4, lp=6500, hp=60, fo=700), wood(9, 0.0, 0.8, p=-6, g=-4, lp=5000, hp=100), L(CREAK, 0.12, (0.3, 2.0), p=-7, g=-8, lp=2000, hp=80, fi=60, fo=700), L(CHAIN[1], 0.1, g=-13, p=-4, lp=4000, hp=250, fo=400)], room=(1.5, 0.14))  # it is at the wall
    shot("war_tower_ramp", 2.6, [wood(5, 0.0, 1.8, p=-4, lp=7000, hp=60, fo=800), wood(8, 0.0, 0.9, p=-4, g=-2, lp=6000, hp=100), L(DROP, 0.0, p=-1, g=-9, lp=520, hp=60, fo=400), L(CHAIN[0], 0.03, g=-9, p=-3, lp=5000, hp=250, fo=500), L(FALLS[2], 0.1, g=-11, p=-3, lp=3500, fo=400)], room=(1.6, 0.15))  # its bridge falls on the stones
    for i in range(2):  # the catapult looses: the rope lets go, the beam comes round
        shot(f"war_throw_{i + 1}", 1.6, [st(LONGBOW[i], 0.0, 0.3, p=-8, g=0, lp=9000, hp=90), st(SWINGS[i], 0.02, 0.5, p=3, g=-6, lp=6000, hp=110, fi=30, fo=300), L(CREAK, 0.0, (0.4 + i, 1.2 + i), p=-4, g=-9, lp=2500, hp=90, fi=30, fo=300), L(CHAIN[i], 0.03, g=-15, p=-4, lp=4000, fo=300)], room=(1.0, 0.1))
        shot(f"war_arm_{i + 1}", 1.6, [wood((17, 2)[i], 0.0, 1.0, p=-3, lp=7500, hp=60, fo=500), wood((9, 21)[i], 0.0, 0.5, p=-4, g=-4, lp=6000, hp=110), L(CHAIN[2 - i], 0.04, g=-13, p=-3, lp=4500, fo=300), L(CREAK, 0.14, (0.5, 1.5), p=-6, g=-13, lp=1700, fi=60, fo=400)], room=(1.1, 0.12))
    for i in range(3):  # the stone comes down: earth first, then clods and stones
        shot(f"war_stone_{i + 1}", 3.0, [L(DROP, 0.0, p=-2 - i, g=-7, lp=700, hp=66, fo=600), L(CANNON, 0.0, (0.0, 1.0), p=1, g=-9, lp=700, hp=60, fo=400), L(FALLS[(2, 5, 4)[i]], 0.0, p=-4, g=-2, lp=9000, hp=80, fo=500), L(WALL, 0.0, (0.0, 1.6), p=-4 + i, g=-6 - i, lp=6500, hp=80, fo=800), L(GRAVEL, 0.05, ((14.3, 17.3, 21.1)[i], (15.3, 18.2, 22.0)[i]), g=-6, p=-3, lp=10000, hp=200, fo=500)]
             + rp.rubble(0.25, 8, 1.7, i, g=-9, p=-4), room=(1.3, 0.1))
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
        layers = [L(RIOT, 0.0, (132 + 7 * i, 138.5 + 7 * i), g=-4, hp=150, lp=6500, fi=300, fo=2500, eq=CLEAR), L(HALL, 0.0, (2 + 7 * i, 8 + 7 * i), g=-3, hp=150, lp=8000, fi=300, fo=2500)] + cries(51 + i, 16, 2.6, -5, -6, 0, 8000)
        layers += [voice((SCREAM1, SCREAM2)[i], (7.396, 12.016)[i], (1.24, 0.8)[i], at=1.1, p=-3, g=-5, eq=CLEAR), voice(SHRIEKERS, 0.1 + 3 * i, 2.6, at=2.2, g=-9, p=-2, fi=200, fo=900)]
        layers += [st((HAFTS + BLADES)[(k * 3 + i) % 20], 0.3 + 0.37 * k, 0.4, g=-9 - k % 4, p=-2, lp=12000, hp=120) for k in range(9)]  # (they throw their arms away)
        shot(f"war_rout_{i + 1}", 6.5, layers, room=(1.9, 0.2))
    for i in range(2):  # ours have won: one great shout, and boards beaten with spears
        beats = [st(HAFTS[(k + i) % 8], 1.3 + 0.42 * (k // 3) + 0.02 * (k % 3), 0.35, g=-9 - 2 * (k % 3), p=-3, lp=8000, hp=90) for k in range(21)]
        shot(f"war_win_{i + 1}", 6.0, cries(61 + i, 18, 0.9, -4, -2, 3, 9000, secs=2.0) + cries(81 + i, 12, 3.2, -7, -2, 3, 8000, at=0.9, secs=2.0) + [L(GIANT_JOY, 0.0, (4 + 9 * i, 10 + 9 * i), g=-4, hp=150, lp=9000, fi=200, fo=2200), L(OGA + "cheers-0/cheers_1.ogg", 0.1, p=-3, g=-4, hp=140, lp=8000, fo=700), L(OGA + "cheers-0/cheers_1.ogg", 1.5, p=-5, g=-6, hp=140, lp=7000, fo=700),
                                        L(CROWD, 0.0, (3 + 9 * i, 9 + 9 * i), g=-4, hp=150, lp=3600, fi=300, fo=2000), *beats], room=(1.9, 0.18))
    shot("war_lose", 6.0, cries(91, 14, 1.8, -5, -8, -3, 6000, secs=2.0) + [L(GIANT, 0.0, (48, 54), g=-4, p=-4, hp=110, lp=4500, fi=500, fo=3000), voice(MOANS, 2.91, 0.93, at=2.2, p=-2, g=-6, eq=CLEAR), L(RENDER + "war_horn_wave_1.wav", 0.5, (0.0, 4.8), p=-5, g=-8, lp=1100, fi=300, fo=1800)], room=(2.4, 0.24))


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
    steel, wood, mail, body = ("war_steel", 10), ("war_board", 8), ("war_mail", 6), ("war_body", 6)
    men_ = [("war_effort", 10), ("war_effort_host", 9), ("war_hurt", 8), ("war_hurt_host", 7), ("war_strain", 7)]
    flaps = [L(LINEN, (2.1 * k) % 15.0, (1.5 + 3.1 * k, 2.9 + 3.1 * k), p=-3 - k % 3, g=-7 - (k * 2) % 5, hp=80, lp=6000, fi=120, fo=400) for k in range(8)]
    loop("war_field", 16.0, [bed(PARK_WIND, 60, 16, hp=90, lp=3200), bed(MILD_WIND, 4, 16, g=-7, hp=110, lp=4500), *flaps], stereo=True)
    # Many men who wait in their harness, or come: a murmur, leather, rings of mail, a horse far back. Nothing in it keeps time.
    r, gear = random.Random(5), []
    for k in range(44):
        src = (GEAR + f"quiver-leather-squeeze-{k % 15 + 1:02d}.wav", MAIL[k % 4], GEAR + f"belt-buckle-{k % 5 + 1:02d}.wav", CLOAK[k % 5])[k % 4]
        gear.append(L(src, round(14.0 * r.random(), 2), p=-2 - k % 3, g=-8 - 9 * r.random(), hp=250, lp=9000, fi=8, fo=150))
    gear += [st(DRAWS[k % 6], 2.2 + 2.3 * k, 0.5, g=-19, p=-3, lp=9000, hp=500, fo=300) for k in range(5)]
    gear += [L(SNORTS[k][0], (1.9, 6.3, 11.2)[k], (SNORTS[k][1], SNORTS[k][1] + SNORTS[k][2]), g=-15, p=-2, hp=150, lp=5000, hiss=16, fi=10, fo=200) for k in range(3)]
    loop("war_host", 14.0, [bed(MANY, 8, 14, p=-4, g=-4, hp=90, lp=3200), bed(MANY, 30, 14, p=-7, g=-5, hp=70, lp=1800), bed(HORSES, 13, 8, p=-3, g=-6, hp=60, lp=1600), *gear], stereo=True)
    # The roar of it from afar: a multitude that screams and strikes, with air over it.
    loop("war_roar", 18.0, [bed(RIOT, 54, 18, p=-3, g=-2, hp=90, lp=3500, eq=CLEAR), bed(GIANT, 30, 18, p=-3, g=-1, hp=90, lp=5200), bed(MEN_RIOT, 5.6, 13.6, p=-2, g=-5, hp=120, lp=6000), L(MEN_RIOT, 13.6, (21.2, 26.4), p=-2, g=-4, hp=120, lp=6000, fi=600, fo=600), bed(CROWD, 2, 18, p=-4, g=-5, hp=130, lp=4200), bed(HALL, 2, 18, p=-3, g=-3, hp=120, lp=6000), bed(RUMBLE, 2, 18, p=2, g=-9, hp=40, lp=170)]
         + scatter(7, 18.0, 130, [steel, steel, wood, mail, ("war_heavy", 5)], -8, 7000, -1), stereo=True)
    # In the thick of it: blow upon blow, breath, cries on every side.
    loop("war_fray", 15.0, [bed(FIELD, 2.2, 13.6, g=-7, hp=150, lp=9000), L(CLICKS, 12.9, (3.0, 5.7), g=-9, hp=200, lp=9000, fi=600, fo=600), bed(GROANS, 4, 15, g=-9, hp=180, lp=9000), bed(HALL, 4, 15, g=-10, hp=150, lp=7000)] + scatter(11, 15.0, 110, [steel, steel, wood, wood, mail, mail, body], -1, 14000) + scatter(12, 15.0, 34, men_, -5, 9000), stereo=True)
    # When it is over, or nobody is left to fight just there: wind, and who lies in it.
    far = [voice(MOANS, 2.91, 0.93, at=3.1, p=-2, g=-9, lp=4500, eq=CLEAR), voice(MOANS, 9.57, 0.86, at=11.6, p=-4, g=-11, lp=3800, eq=CLEAR), voice(SOBS, 8.98, 1.9, at=17.3, g=-15, lp=4500), voice(WHEEZE, 6.91, 1.7, at=7.4, g=-14, lp=4500, hp=170, eq=[["highshelf", 1800, 10]]), voice(SCREAM2, 7.916, 0.86, at=20.8, p=-4, g=-18, lp=2600)]
    far += [L(SCOLDS[k][0], (1.2, 9.3, 14.7, 21.9)[k], (SCOLDS[k][1], SCOLDS[k][1] + SCOLDS[k][2]), p=-3, g=-15 - 2 * (k % 2), hp=250, lp=4500, hiss=12, fi=20, fo=300) for k in range(4)]
    cue("war/war_after", 24.0, LOOP, [bed(PARK_WIND, 90, 24, g=0, hp=90, lp=2600), bed(MILD_WIND, 4, 20, g=-5, hp=140, lp=4500), *far, *[dict(x, at=round((x["at"] * 1.5 + 2) % 23, 2)) for x in flaps[:5]]], (2.2, 0.2), loop=True, stereo=True)


LAST = ("war_roar", "war_fray")  # made of built files
VOICES = ("war_effort", "war_effort_host", "war_strain", "war_hurt", "war_hurt_host", "war_fall", "war_fall_host", "war_scream", "war_call", "war_call_host", "war_cry", "war_cry_host", "war_rout", "war_win", "war_sob")  # clear: their energy reaches over 2.5 kHz
AT_ONCE = ("war_bow", "war_xbow", "war_arrow_in", "war_arrow_shield", "war_arrow_man", "war_ram", "war_arm", "war_stone", "war_winch", "war_mallet", "war_throw", "war_fire_arrow", "war_tower_dock", "war_tower_ramp")  # at full in the frame they are seen


def check() -> bool:
    """real_powers' bar for blows, loops and weight; steel rings above 2 kHz, a blow lands at LEAD, and what makes a voice a voice is there."""
    import numpy as np
    import soundfile as sf
    good = rp.check()
    for path in rp.RECIPES:
        name = path.rsplit("/", 1)[1]
        x, sr = sf.read(str(OUT.parents[1].parent / "assets" / "audio" / (path + ".wav")), always_2d=True)
        power = np.abs(np.fft.rfft(x.mean(axis=1))) ** 2
        high = 10 * np.log10(power[np.fft.rfftfreq(len(x), 1 / sr) > 2000].sum() / power.sum())
        kind = name.rstrip("_0123456789")
        reach = float(np.fft.rfftfreq(len(x), 1 / sr)[np.searchsorted(np.cumsum(power) / power.sum(), 0.95)])
        if kind in VOICES and reach < 2500:
            good = False
            print(f"{name:20s} muffled: 95 % under {reach:.0f} Hz")
        if name.startswith("war_steel") and high < -4 or kind in ("war_board", "war_mail", "war_heavy") and high < -9 or name == "war_roar" and not -16 < high < -6:
            good = False
            print(f"{name:20s} above 2 kHz: {high:.1f} dB")
        low = power[np.fft.rfftfreq(len(x), 1 / sr) < 120].sum() / power.sum()
        n = int(sr * 0.01)
        level = 10 * np.log10((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(axis=1) + 1e-9)
        late = int(np.argmax(level > level.max() - 4)) * 0.01
        if kind in STROKES and abs(late - LEAD) > 0.035:
            good = False
            print(f"{name:20s} lands at {late:.2f} s")
        if kind in AT_ONCE and (late > 0.06 or low > 0.5):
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
