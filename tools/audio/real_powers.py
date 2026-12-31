"""The real power sounds (docs/superpowers/specs/2026-12-31-power-sounds.md): writes their foley recipes.

    python tools/audio/real_powers.py            # write every recipe, then build with tools/audio/foley.py <cue> ...
    python tools/audio/real_powers.py --list     # the cue files it writes, one per line
    python tools/audio/real_powers.py --check    # measure the built files against the design's bar, exit 1 if one is under it

One place holds the palette (which recording, which seconds of it) and how each power is put together, so the takes of a
cue differ by their recordings and not only by pitch, and the next powers can use the same thunder, stone, fire and water.
Every source is CC0 or public domain (or the Sonatina choir, credited), so everything here can live in the public repo.
A cue keeps the loudness it had ("lufs"), so the catalog's levels and the balance between powers stay as they were.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parent / "foley"

# ------------------------------------------------------------------------------------------------ the palette
WM, OGA = "lib:wikimedia/", "lib:oga/"
BOLT = WM + "Storm_thunderbolts.flac"            # close strikes: 6.2, 67.96, 88.47 and 91.9 s
TH1, TH2, TH3 = (WM + f"Thunderstorm_after_hot_summer_day_17_minutes_0{i}_of_04.flac" for i in (1, 2, 3))
VOLCANO = WM + "385098_morganpurkis_volcano.ogg"  # a volcano's own rumble, all under 200 Hz
GALE = WM + "Killiney_Hill_Storm_Floris_20250804_1537.ogg"
HOWL = WM + "Howling_wind.ogg"
ARWEN = OGA + "storm-arwen-2022/storm_arwen_2022.flac"
WIND1, WIND3 = OGA + "wind1/wind1.wav", OGA + "wind1/wind3.wav"
DYNAMITE = OGA + "dynamite-sound-effect/Dynamite with sensor.wav"  # the charge goes at 1.63 s
CHUNKY = OGA + "chunky-explosion/Chunky Explosion.mp3"
BLAST1, BLAST3 = OGA + "explosions-4/explosion1_0.ogg", OGA + "explosions-4/explosion3.ogg"
BLAST10 = WM + "Explosion_10.ogg"
BLASTM = OGA + "mechanical-explosion/mechanical_explosion.wav"
CANNON = OGA + "cannon-fire/cannon_fire_0.ogg"
GUNS150, GUNS152 = WM + "Explosions-LS100150.ogg", WM + "Explosions-LS100152.ogg"
SHIP = OGA + "battle-at-sea/ship_destroyed_1.ogg"
WALL = OGA + "battle-at-sea/cannon_hit_wall_1.ogg"
CAVE = OGA + "cave-in/cave_in_-_starninjas_0.ogg"
ROCK = OGA + "breaking-rock/rock_break_0.ogg"
SHAKE = OGA + "earthquake-and-open-sesame/shake.flac"
DOOR = OGA + "stone-door/stone_door.ogg"
STONES = [OGA + f"100-cc0-sfx-2/sfx_100_v2/sfx100v2_stones_0{i}.ogg" for i in (1, 2, 3)]
BFH = OGA + "75-cc0-breaking-falling-hit-sfx/sfx_breaking_and_falling/bfh1_"
FALLS = [BFH + f"rock_falling_0{i}.ogg" for i in range(1, 10)]
BREAKS = [BFH + f"rock_breaking_0{i}.ogg" for i in (1, 2, 3)]
STAFF = OGA + "fire-staff-sound-effects/legit_audio_fire_staff_-_free_0/LEGIT Audio_FIRE STAFF - FREE/Wavs/LEGIT_FIR_Fire_Staff %d-Audio.wav"
CRACKLE = WM + "Bones_breaking_wood_fire_ice_crackling.wav"
GRASS = WM + "Dry_grass_burning_in_open_fireplace.wav"
WAVES = OGA + "sea-and-river-wave-sounds/VistulaShort_0.mp3"
SPLASH = OGA + "ocean-splash/cannon_miss_0.ogg"
WATER = [OGA + f"100-cc0-sfx-2/sfx_100_v2/sfx100v2_loop_water_0{i}.ogg" for i in (1, 2, 3)]
ROAR = OGA + "cc0-deep-monster-roar/monster_roar.wav"
TROLL = OGA + "big-scary-troll-sounds/troll-roars_0.ogg"  # roars at 0, 1.8, 3.55, 5.3, 7.0 and 9.35 s
MOAN = OGA + "ghost-monster-voice-moaning-growling/qubodup-GhostMoans/qubodup-GhostMoans/wav/qubodup-GhostMoan0%d.wav"
BREATH = OGA + "ghost-breath/ghostbreath.flac"
CLOTH = OGA + "rpg-sound-pack/rpg_sound_pack/RPG Sound Pack/inventory/cloth-heavy.wav"
SAND = OGA + "sand-spell/sand-spell.flac"
HORROR = OGA + "ambient-horror/ambient_horror.wav"
CROW, RAVEN = WM + "American_Crow.ogg", WM + "Common_Raven.ogg"
BELL, TOLL = WM + "Striking_a_bell_15cm_large.wav", (46.355, 52.0)  # one clean stroke
GLASS = [BFH + f"glass_{n}.ogg" for n in ("hit_01", "hit_02", "falling_01", "falling_03")]
WOODS = [BFH + f"wood_hit_0{i}.ogg" for i in (1, 2, 3)]
RENDER = "repo:tools/audio/music/render/"

RECIPES: dict[str, dict] = {}


def L(src: str, at: float = 0.0, cut: tuple | None = None, p: float = 0.0, g: float = 0.0, hp: float | None = None,
      lp: float | None = None, fi: float = 3.0, fo: float = 200.0, **more) -> dict:
    """One layer: seconds `cut` of `src` at `at`, pitched `p` semitones, `g` dB, between `hp` and `lp` Hz."""
    if src == VOLCANO:
        # Nearly all of it lies under 50 Hz, where a laptop is silent and a mix only loses room: heard higher, and less of it.
        p, g, hp = p + 6.0, g - 6.0, hp or 48
    if src == DYNAMITE:
        p, hp = p + 3.0, hp or 38
    out: dict = {"src": src, "at": round(at, 3)}
    if cut:
        out["cut"] = [round(c, 3) for c in cut]
    else:
        out["onset"] = True
    if p:
        out["pitch"] = round(p, 2)
    if g:
        out["gain_db"] = round(g, 2)
    if hp:
        out["hp"] = hp
    if lp:
        out["lp"] = lp
    out["fade_in"], out["fade_out"] = fi, fo
    out.update(more)
    return out


def cue(path: str, length: float, lufs: float, layers: list, room: tuple | None = (1.8, 0.12), drive: float | None = None,
        **more) -> None:
    """A recipe: `room` is the reverb's (rt60, mix), None for a dry one."""
    name = path.rsplit("/", 1)[1].rstrip("0123456789").rstrip("_")
    out: dict = {"length": length, "lufs": lufs, **more}
    if name in HITS:
        out.update(hit(*HITS[name]))
        drive = min(drive or 0.0, 1.5)
    if name in AIR:
        out["eq"] = [["highshelf", 2200, AIR[name]], ["hp", 30]]
    if room:
        out["reverb"] = {"rt60": room[0], "mix": room[1], "predelay_ms": 18, "damp": 4200}
    if drive:
        out["drive"] = drive
    out["layers"] = layers
    RECIPES[path] = out


def hit(hold: float, fall: float, by: float = -9.0) -> dict:
    """The blow stands over its own tail: `hold` seconds at full, then `by` dB lower `fall` seconds later, and on down."""
    return {"env": [[0, 0], [hold, 0], [hold + fall, by], [hold + fall * 4.0, by * 1.5]]}


# The blows: seconds at full, seconds to fall, by how much (hit()).
HITS = {
    "smite_strike": (0.12, 0.5, -7), "smite_crack": (0.18, 0.7, -6), "scatter_burst": (0.10, 0.4, -8), "scatter_boom": (0.15, 0.6, -7),
    "quake_open": (0.12, 0.6, -6.5), "quake_fissure": (0.10, 0.5, -6), "quake_settle": (0.12, 0.6, -4), "dr_erupt": (0.15, 0.6, -6), "dr_ignite": (0.09, 0.55, -9),
    "cf_erupt": (0.20, 0.8, -7), "cf_impact": (0.08, 0.35, -8), "sky_clap": (0.25, 1.0, -7), "sky_bolt": (0.12, 0.5, -8), "ts_crash": (0.20, 0.8, -5),
    "solar_blaze": (0.20, 0.9, -6), "q_ember_hit": (0.10, 0.4, -6), "drama_toll": (0.20, 1.2, -5),
}
# What the air carries of it, dB above 2.2 kHz: the hiss of a flame, spray, the edge of a crack.
AIR = {
    "dr_breath": 10, "dr_burn": 3, "dr_roar": 7, "dr_ignite": 3, "dr_erupt": 3, "cf_erupt": 6, "cf_lava": 9, "cf_fall": 6, "cf_impact": 3, "solar_blaze": 7, "solar_burn": 8,
    "solar_fade": 5, "tn_wind": 9, "tn_form": 8, "tn_gust": 3, "ts_roar": 5, "ts_rise": 5, "ts_crash": 4, "ts_surge": 4, "q_ember": 6, "q_ember_hit": 2, "sky_clap": 5, "sky_roll": 3,
    "smite_crack": 5, "scatter_burst": 3, "scatter_boom": 4, "scatter_mark": 8, "gatebelow_open": 5, "gatebelow_close": 5, "pit_grab": 5, "serpent_rise": 5, "serpent_glide": 5,
    "serpent_coil": 4, "mood_storm": 6, "mood_ruin": 8, "mood_uneasy": 6, "after_bed": 6,
}


def rubble(at: float, count: int, spread: float, take: int, g: float = -10.0, p: float = -3.0) -> list:
    """Stones coming down: `count` falls from `at`, further apart and softer as they go."""
    out = []
    for i in range(count):
        share = i / max(1, count - 1)
        out.append(L(FALLS[(take * 4 + i * 2) % 9], at + spread * share ** 1.4, p=p + ((take + i) % 3) - 1.0,
                     g=g - 9.0 * share, hp=60, lp=7000 - 3000 * share, fo=180))
    return out


# ------------------------------------------------------------------------------------------------ Smite, Ember, Scatter
STRIKES = [(88.465, 90.6), (6.2, 8.6), (67.96, 70.4)]


def smite() -> None:
    for i, (a, b) in enumerate(STRIKES):
        # The air before it: a far roll turned round, climbing into the strike 0.35 s after the call.
        cue(f"ability/ruin/smite_call_{i + 1}", 1.1, -17.5, [
            L(TH1, 0.0, (241.0 + i * 1.7, 241.55 + i * 1.7), g=0, lp=900, fi=5, fo=40, reverse=True),
            L(BOLT, 0.0, (a, a + 0.42), g=-7, hp=500, lp=7000, fi=5, fo=20, reverse=True),
            L(VOLCANO, 0.0, (22 + i * 6, 23.1 + i * 6), p=5, g=-3, fi=60, fo=500)], room=(1.4, 0.16))
        cue(f"ability/ruin/smite_strike_{i + 1}", 3.0, -16.0, [
            L(BOLT, 0.0, (a, b), g=0, hp=35, fi=1, fo=900),
            L(BLASTM, 0.0, (0.0, 0.6), p=2 - i, g=-6, hp=1400, fi=1, fo=300),
            L(DYNAMITE, 0.0, (1.626, 2.9), p=-2 - i, g=-3, lp=260, fi=1, fo=600),
            L([CAVE, WALL, CAVE][i], 0.05, [(0.3, 1.3), (1.71, 2.6), (2.0, 3.1)][i], p=-3, g=-13, hp=90, lp=5000, fo=500),
            L(STAFF % 11, 0.05, (0.0, 0.9), p=-1 - i, g=-11, hp=80, fo=500),
            # The burnt spot steams.
            L(STAFF % 24, 0.3, (2 + i * 2.5, 4.4 + i * 2.5), p=3, g=-23, hp=2600, fi=350, fo=1700)], drive=3)
        # Level 5: the storm it gathered cracks open: a second, longer strike.
        t, roll = [(TH3, (193.42, 196.6)), (TH2, (227.8, 230.8)), (TH1, (159.715, 163.0))][i]
        cue(f"ability/ruin/smite_crack_{i + 1}", 3.4, -14.9, [
            L(BOLT, 0.0, [(91.9, 94.6), (88.465, 91.2), (6.2, 9.0)][i], g=0, hp=35, fi=1, fo=1200),
            L(t, 0.02, roll, g=-6, hp=30, fi=4, fo=1400),
            L(BLASTM, 0.0, (0.0, 0.6), p=-i, g=-7, hp=1200, fi=1, fo=300),
            L(DYNAMITE, 0.0, (1.626, 2.9), p=-4, g=-2, lp=220, fi=1, fo=700)], drive=4)


def ember() -> None:
    # A lump of fire coming down: a body of flame that swells until it lands at 0.7 s. No thin flutter: the last one buzzed.
    fires = [(4, (1.4, 2.7)), (19, (0.0, 1.3)), (4, (2.5, 3.8))]
    for i, (n, c) in enumerate(fires):
        cue(f"ability/quiet/q_ember_{i + 1}", 1.1, -16.3, [
            L(STAFF % n, 0.0, c, p=-2 - i * 0.7, g=0, hp=45, lp=5200, fi=30, fo=260, env=[[0, -15], [0.35, -7], [0.68, 0], [1.1, -14]]),
            L(STAFF % 25, 0.0, (2 + i * 2, 3.1 + i * 2), p=-4, g=-4, lp=1200, fi=40, fo=260, env=[[0, -12], [0.68, 0], [1.1, -16]]),
            L(CRACKLE, 0.1, (50 + i * 5, 51 + i * 5), p=-3, g=-15, hp=300, lp=6000, fi=60, fo=300)], room=(0.8, 0.08), drive=2)
        cue(f"ability/quiet/q_ember_hit_{i + 1}", 2.0, -18.9, [
            L(STAFF % [11, 20, 11][i], 0.0, (0.0, 1.0), p=-2 - i, g=0, hp=40, fi=1, fo=500),
            L(DYNAMITE, 0.0, (1.626, 2.3), p=3 - i, g=-6, lp=320, fi=1, fo=400),
            L(STAFF % 4, 0.08, (3.0 + i * 0.4, 4.6 + i * 0.4), p=-3, g=-8, hp=50, lp=6000, fi=60, fo=1000),
            L(CRACKLE, 0.15, (52 + i * 6, 53.8 + i * 6), p=-2, g=-13, hp=250, lp=8000, fi=40, fo=900)], room=(1.0, 0.1), drive=2)


def scatter_strike() -> None:
    for i in range(3):
        # The ground is chosen: a breath of dust and a low pressure that has not yet found its place.
        cue(f"ability/ruin/scatter_mark_{i + 1}", 2.0, -22.4, [
            L(VOLCANO, 0.0, (5 + i * 9, 7 + i * 9), p=4, g=0, fi=250, fo=900),
            L(GALE, 0.0, (22 + i * 9, 24 + i * 9), p=-4, g=-9, hp=60, lp=1400, fi=400, fo=900),
            L(STONES[i], 0.35, p=-4, g=-14, hp=120, lp=5000, fo=300)], room=(1.8, 0.16))
        # The air drawn in, 0.35 s, before each blast.
        cue(f"ability/ruin/scatter_draw_{i + 1}", 0.55, -19.3, [
            L([CHUNKY, BLAST10, BLAST1][i], 0.0, [(0.05, 0.4), (0.12, 0.47), (0.03, 0.38)][i], g=-2, lp=2600, fi=20, fo=12, reverse=True),
            L(GALE, 0.0, (35 + i * 4, 35.4 + i * 4), p=3, g=-6, hp=200, lp=5000, fi=200, fo=25)], room=(0.9, 0.1))
        # The last and largest.
        cue(f"ability/ruin/scatter_boom_{i + 1}", 3.4, -18.2, [
            L(DYNAMITE, 0.0, (1.626, 3.3), p=-4 - i * 0.7, g=0, fi=1, fo=700),
            L([BLAST10, CHUNKY, CANNON][i], 0.0, [(0.092, 2.2), (0.0, 2.4), (0.0, 1.8)][i], p=-3, g=-3, hp=30, fi=1, fo=900),
            L(GUNS152, 0.05, [(0.6, 2.9), (4.0, 6.6), (1.6, 3.6)][i], p=-4, g=-9, lp=2500, fi=30, fo=1200),
            *rubble(0.35, 4, 1.3, i, g=-15, p=-4)], drive=4)
    blasts = [(CHUNKY, (0.0, 1.7), -1), (BLAST10, (0.092, 1.7), 0), (BLAST1, (0.0, 1.6), -2), (CANNON, (0.0, 1.5), 1)]
    for i, (src, c, p) in enumerate(blasts):
        cue(f"ability/ruin/scatter_burst_{i + 1}", 2.2, -15.4, [
            L(src, 0.0, c, p=p, g=0, hp=30, fi=1, fo=700),
            L(BLASTM, 0.0, (0.0, 0.5), p=1 - i, g=-7, hp=1300, fi=1, fo=250),
            L(DYNAMITE, 0.0, (1.626, 2.6), p=-1 - i * 0.5, g=-4, lp=230, fi=1, fo=400),
            L(CAVE, 0.08, (0.4 + i * 0.6, 1.5 + i * 0.6), p=-2, g=-15, hp=150, lp=5000, fo=700),
            *rubble(0.22, 4, 0.9, i, g=-14)], room=(1.5, 0.12), drive=4)


# ------------------------------------------------------------------------------------------------ Earthshatter
def earthshatter() -> None:
    for i in range(3):
        cue(f"ability/ruin/quake_groan_{i + 1}", 2.4, -18.2, [
            L(VOLCANO, 0.0, (3 + i * 11, 5.4 + i * 11), p=3, g=0, fi=250, fo=700, env=[[0, -10], [1.2, 0], [2.4, -8]]),
            L(SHAKE, 0.0, (0.3 + i * 0.5, 2.5 + i * 0.5), p=-3, g=-4, hp=30, lp=1800, fi=500, fo=700, env=[[0, -12], [1.2, 0], [2.3, -8]]),
            L(DOOR, 0.15, (0.1, 1.5), p=-6 - i, g=-6, hp=40, lp=2600, fi=120, fo=500),
            L(BREAKS[i], 0.95, p=-5, g=-9, hp=60, fo=300),
            L(STONES[(i + 1) % 3], 1.1, p=-3, g=-14, hp=200, fo=300)], room=(2.2, 0.16), drive=2)
        # The street tears: a first crack, then three more running away from it, and the ground's whole weight under them.
        cue(f"ability/ruin/quake_open_{i + 1}", 3.8, -14.6, [
            L(ROCK, 0.0, p=-5 - i, g=0, fi=1, fo=200), L(BREAKS[i], 0.0, p=-4, g=-2, fi=1, fo=300),
            L(DYNAMITE, 0.0, (1.626, 3.3), p=-5, g=-1, lp=400, fi=1, fo=800),
            L(WALL, 0.03, (1.71, 3.0), p=-4 + i, g=-5, hp=40, fi=2, fo=500),
            L(CAVE, 0.1, (0.3, 3.9), p=-4 - i, g=-3, hp=45, fi=60, fo=1300),
            L(ROCK, 0.24 + i * 0.03, p=-2, g=-6, hp=100, fo=150), L(BREAKS[(i + 1) % 3], 0.46, p=-6, g=-6, hp=60, fo=300),
            L(ROCK, 0.72 - i * 0.04, p=-7, g=-7, fo=200), L(BREAKS[(i + 2) % 3], 1.02, p=-3, g=-10, hp=100, fo=300),
            L(VOLCANO, 0.0, (30 + i * 5, 33.8 + i * 5), p=2, g=-5, fi=20, fo=1500),
            # The melt that glows at the bottom.
            L(STAFF % 25, 0.7, (1 + i, 3.9 + i), p=-7, g=-14, lp=900, fi=500, fo=1200)], room=(2.4, 0.15), drive=4)
        cue(f"ability/ruin/quake_run_{i + 1}", 1.8, -19.3, [
            L(CAVE, 0.0, (0.5 + i * 0.9, 2.0 + i * 0.9), p=-3, g=0, hp=45, fi=40, fo=700),
            L(ROCK, 0.05, p=-4 + i, g=-3, fo=200), L(BREAKS[i], 0.42, p=-5, g=-6, fo=300), L(ROCK, 0.8, p=-7, g=-9, fo=200),
            L(VOLCANO, 0.0, (12 + i * 8, 13.8 + i * 8), p=4, g=-3, fi=60, fo=700)], room=(1.8, 0.14), drive=3)
        # The stones that were thrown up find the ground, further and further apart.
        cue(f"ability/ruin/quake_settle_{i + 1}", 4.2, -16.5, [
            L(CAVE, 0.0, (1.6, 4.1), p=-4 - i, g=0, hp=40, lp=4500, fi=10, fo=1300),
            L(DYNAMITE, 0.0, (1.626, 2.9), p=-6, g=-5, lp=200, fi=2, fo=700),
            L(SHAKE, 0.0, (2.6, 5.2), p=-4, g=-7, lp=900, fi=60, fo=1200), *rubble(0.3, 8, 3.1, i, g=-6)], room=(2.4, 0.16), drive=3)
        cue(f"ability/ruin/quake_fissure_{i + 1}", 2.6, -18.2, [
            L(BREAKS[(i + 1) % 3], 0.0, p=-3, g=0, fi=1, fo=300), L(ROCK, 0.0, p=-4, g=-1, hp=45, fi=1, fo=200),
            L(DYNAMITE, 0.0, (1.626, 2.8), p=-3, g=-4, lp=260, fi=1, fo=600),
            L(CAVE, 0.12, (0.6 + i * 0.5, 2.6 + i * 0.5), p=-2, g=-8, hp=60, fi=30, fo=900), *rubble(0.5, 4, 1.5, i, g=-12)],
            room=(2.0, 0.14), drive=3)


# ------------------------------------------------------------------------------------------------ Dragonfire Parade
ROARS = [(TROLL, (0.0, 1.3)), (TROLL, (7.05, 8.75)), (TROLL, (1.8, 3.2))]


def dragonfire() -> None:
    for i in range(3):
        cue(f"ability/fire/dr_rumble_{i + 1}", 2.2, -18.4, [
            L(VOLCANO, 0.0, (17 + i * 6, 19.2 + i * 6), p=4, g=0, fi=200, fo=800, env=[[0, -8], [1.2, 0], [2.2, -8]]),
            L(SHAKE, 0.0, (0.2 + i * 0.4, 2.2 + i * 0.4), p=-2, g=-6, lp=1600, fi=400, fo=700, env=[[0, -10], [1.2, 0], [2.1, -8]]),
            # Something under the ground, breathing.
            L(ROAR, 0.2, (0.3, 2.0), p=-7 - i, g=-7, hp=45, lp=500, fi=400, fo=800),
            L(STONES[i], 0.7, p=-4, g=-13, hp=150, fo=300)], room=(1.8, 0.14), drive=2)
        # The slabs of the street heave up.
        cue(f"ability/fire/dr_erupt_{i + 1}", 3.4, -17.2, [
            L([CHUNKY, BLAST10, CANNON][i], 0.0, [(0.0, 2.2), (0.092, 2.3), (0.0, 1.8)][i], p=-4, g=-1, fi=1, fo=900),
            L(ROCK, 0.0, p=-5, g=0, fi=1, fo=200), L(WALL, 0.0, (1.71, 3.0), p=-3 - i, g=-3, hp=40, fi=1, fo=500),
            L(DYNAMITE, 0.0, (1.626, 3.3), p=-4, g=-2, lp=300, fi=1, fo=800),
            L(CAVE, 0.12, (0.4, 3.6), p=-3 - i, g=-6, hp=60, fi=60, fo=1200), L(BREAKS[i], 0.3, p=-5, g=-7, fo=300),
            *rubble(0.6, 5, 2.0, i, g=-12)], drive=4)
        src, c = ROARS[i]
        cue(f"ability/fire/dr_roar_{i + 1}", 3.4, -16.3, [
            L(ROAR, 0.0, (0.05, 3.2), p=-2 - i, g=0, hp=50, fi=15, fo=900, eq=[["peak", 420, 4, 0.8]]),
            L(src, 0.02, c, p=-7 + i, g=-2, hp=50, fi=15, fo=500), L(src, 0.06, c, p=-3, g=-9, hp=700, fi=20, fo=400),
            # The breath in its throat: flame, not voice, for everything over 1 kHz.
            L(STAFF % 4, 0.0, (1.2, 3.6), p=2, g=-9, hp=900, fi=120, fo=1200),
            L(TH2, 0.0, (96.65, 99.4), g=-10, lp=180, fi=30, fo=1200)], room=(2.6, 0.2), drive=7)
        cue(f"ability/fire/dr_inhale_{i + 1}", 0.9, -20.1, [
            L(src, 0.0, (c[0], c[0] + 0.5), p=-4, g=-6, lp=1400, fi=40, fo=30, reverse=True),
            L(STAFF % 13, 0.0, (0.1, 0.65), p=-1 + i, g=0, hp=60, fi=50, fo=25, reverse=True),
            L(GALE, 0.0, (52 + i * 3, 52.6 + i * 3), p=4, g=-6, hp=250, lp=6000, fi=300, fo=60)], room=(1.2, 0.12))
        cue(f"ability/fire/dr_ignite_{i + 1}", 2.0, -14.2, [
            L(STAFF % [1, 19, 3][i], 0.0, (0.0, 1.3), p=-3, g=0, hp=35, fi=1, fo=700),
            L(STAFF % 20, 0.0, (0.0, 1.2), p=-2 + i, g=-4, hp=300, fi=1, fo=500),
            L(CHUNKY, 0.0, (0.0, 1.5), p=-5 - i, g=-4, lp=900, fi=1, fo=600),
            L(DYNAMITE, 0.0, (1.626, 2.7), p=-2, g=-5, lp=220, fi=1, fo=500)], drive=4)
        # It goes back under, and the street closes on it.
        cue(f"ability/fire/dr_sink_{i + 1}", 3.4, -18.4, [
            L(CAVE, 0.0, (0.4, 3.9), p=-5 - i, g=0, hp=35, lp=3500, fi=150, fo=1300), L(DOOR, 0.0, (0.1, 1.5), p=-8, g=-4, lp=1800, fi=80, fo=600),
            L(ROAR, 0.1, (0.6, 2.8), p=-10, g=-6, lp=450, fi=200, fo=1200, env=[[0, 0], [2.5, -14]]),
            L(VOLCANO, 0.0, (40 + i * 3, 43.4 + i * 3), p=2, g=-4, fi=100, fo=1600), *rubble(0.8, 5, 2.0, i, g=-9)], room=(2.0, 0.15), drive=3)
    cue("ability/fire/dr_breath", 9.0, -15.1, [
        L(STAFF % 25, 0.0, (0.15, 9.15), p=-1, g=0, hp=30, fi=250, fo=260),
        L(STAFF % 4, 0.0, (1.2, 4.6), p=-3, g=-2, hp=35, fi=500, fo=700), L(STAFF % 4, 3.4, (1.4, 4.6), p=-4, g=-2, hp=35, fi=500, fo=700),
        L(STAFF % 4, 6.6, (1.2, 4.4), p=-2, g=-3, hp=35, fi=500, fo=700),
        L(STAFF % 24, 0.0, (0.5, 9.7), g=-13, hp=1500, fi=400, fo=500), L(VOLCANO, 0.0, (8, 17.4), p=2, g=-4, fi=400, fo=700)],
        room=(1.4, 0.1), drive=4, loop=True)
    # The street it breathed on, burning: deep flame with timber splitting in it.
    cue("ability/fire/dr_burn", 11.0, -18.7, [
        L(STAFF % 22, 0.0, (0.3, 11.6), g=0, hp=30, lp=9000, fi=500, fo=600), L(STAFF % 25, 0.0, (0.2, 9.0), p=-6, g=-5, lp=1400, fi=900, fo=1500),
        L(CRACKLE, 0.0, (36, 47.6), p=-2, g=-9, hp=120, lp=9000, fi=300, fo=600), L(GRASS, 0.0, (3, 14.6), g=-12, hp=1000, fi=400, fo=600)],
        room=(1.4, 0.1), drive=2, loop=True)
    cue("ability/fire/dr_embers", 9.0, -23.0, [
        L(CRACKLE, 0.0, (56, 65.5), p=1, g=0, hp=300, lp=11000, fi=300, fo=500), L(GRASS, 0.0, (12, 21.5), g=-10, hp=900, fi=400, fo=500),
        L(STAFF % 22, 0.0, (1, 10.5), p=-3, g=-10, lp=700, fi=500, fo=500)], room=(1.0, 0.08), loop=True)


# ------------------------------------------------------------------------------------------------ Cinderfall Barrage
def cinderfall() -> None:
    for i in range(3):
        cue(f"ability/fire/cf_rumble_{i + 1}", 2.2, -19.7, [
            L(VOLCANO, 0.0, (1 + i * 13, 3.2 + i * 13), p=2, g=0, fi=200, fo=800, env=[[0, -8], [1.2, 0], [2.2, -6]]),
            L(SHAKE, 0.0, (0.1 + i * 0.5, 2.1 + i * 0.5), p=-4, g=-5, lp=1500, fi=450, fo=800),
            L(STONES[i], 0.6, p=-5, g=-12, hp=120, fo=300), L(DOOR, 0.3, (0.2, 1.4), p=-7, g=-9, lp=1500, fi=150, fo=500)], room=(1.8, 0.14), drive=2)
        # The cone grinds up out of the street for 1.3 s and stops with a jolt.
        cue(f"ability/fire/cf_rise_{i + 1}", 2.8, -18.2, [
            L(CAVE, 0.0, (0.3, 2.6), p=-6 - i, g=0, hp=35, lp=5000, fi=120, fo=900, env=[[0, -8], [1.25, 0], [2.6, -14]]),
            L(DOOR, 0.0, (0.05, 1.5), p=-5, g=-2, hp=40, lp=3000, fi=60, fo=400), L(DOOR, 0.62, (0.1, 1.5), p=-9, g=-3, lp=2400, fi=80, fo=600),
            L(VOLCANO, 0.0, (20 + i * 7, 22.8 + i * 7), p=3, g=-3, fi=100, fo=1000), L(ROCK, 1.28, p=-6, g=-3, fo=200),
            *rubble(1.35, 4, 1.1, i, g=-10)], room=(1.8, 0.14), drive=3)
        cue(f"ability/fire/cf_erupt_{i + 1}", 5.0, -18.6, [
            L(DYNAMITE, 0.0, (1.626, 3.4), p=-6, g=0, fi=1, fo=900),
            L([CHUNKY, BLAST10, BLAST1][i], 0.0, [(0.0, 3.5), (0.092, 2.6), (0.0, 3.0)][i], p=-4, g=-1, fi=1, fo=1300),
            L(BLASTM, 0.0, (0.0, 0.6), p=-2 - i, g=-7, hp=900, fi=1, fo=300),
            L(STAFF % 19, 0.08, (0.0, 1.8), p=-5, g=-3, hp=35, fi=20, fo=900), L(STAFF % 4, 0.5, (1.3, 4.7), p=-5, g=-6, hp=40, fi=500, fo=1900),
            L([TH3, TH2, TH1][i], 0.05, [(193.42, 197.6), (227.8, 231.8), (159.715, 163.9)][i], p=-3, g=-6, lp=700, fi=30, fo=2200),
            *rubble(0.9, 6, 3.0, i, g=-13)], room=(2.4, 0.16), drive=5)
    for i in range(4):
        # A burning boulder coming in: it tears the air and is cut short by the blow.
        cue(f"ability/fire/cf_fall_{i + 1}", 0.7, -15.1, [
            L(STAFF % [13, 12, 14, 16][i], 0.0, [(0.75, 1.35), (1.65, 2.25), (0.95, 1.55), (0.05, 0.65)][i], p=-1 - i * 0.6, g=0, hp=45, fi=60, fo=90,
              env=[[0, -12], [0.45, 0], [0.7, -4]]),
            L(HOWL, 0.0, (40 + i * 7, 40.7 + i * 7), p=2 - i, g=-9, hp=250, lp=3500, fi=80, fo=100, env=[[0, -10], [0.5, 0]]),
            L(VOLCANO, 0.0, (10 + i * 5, 10.7 + i * 5), p=6, g=-6, fi=150, fo=100)], room=(0.9, 0.08), drive=3)
        cue(f"ability/fire/cf_impact_{i + 1}", 2.2, -22.6, [
            L([DYNAMITE, CANNON, DYNAMITE, DYNAMITE][i], 0.0, [(1.626, 2.9), (0.0, 1.2), (1.626, 2.9), (1.626, 2.9)][i], p=[-1, -2, -3, 1][i], g=0, lp=[500, 2500, 700, 900][i], fi=1, fo=500),
            L(ROCK, 0.0, p=-3 - i, g=-1, fi=1, fo=200), L(BREAKS[i % 3], 0.01, p=-4, g=-4, hp=50, fi=1, fo=300),
            L(STAFF % [11, 20, 3, 1][i], 0.02, (0.0, 1.1), p=-2, g=-4, hp=50, fi=2, fo=600),
            *rubble(0.2, 4, 1.0, i, g=-10), L(CRACKLE, 0.3, (48 + i * 5, 49.8 + i * 5), g=-17, hp=300, fi=80, fo=1000)], room=(1.6, 0.13), drive=3)
    # Lava: heavy, slow and wet, bubbles bursting in it, over the volcano's own rumble.
    cue("ability/fire/cf_lava", 10.0, -17.6, [
        L(VOLCANO, 0.0, (25, 35.6), p=2, g=0, fi=500, fo=600), L(STAFF % 22, 0.0, (0.4, 10.9), p=-4, g=-2, lp=1800, fi=500, fo=500),
        L(WATER[0], 0.0, (0.1, 6.2), p=-14, g=-6, hp=60, lp=700, fi=500, fo=1500), L(WATER[2], 4.2, (0.5, 5.0), p=-17, g=-6, hp=50, lp=600, fi=900, fo=1500),
        L(STAFF % 24, 0.0, (1, 11.5), p=-2, g=-14, hp=700, fi=500, fo=500), L(CRACKLE, 0.0, (40, 50.4), p=-7, g=-13, hp=80, lp=3000, fi=300, fo=400)],
        room=(1.4, 0.1), drive=3, loop=True)


# ------------------------------------------------------------------------------------------------ Wrath of the Sky
def tempest() -> None:
    gathers = [(TH2, (96.7, 102.5), TH1, (166.7, 171.5)), (TH3, (184.1, 190.0), TH2, (138.1, 143.0)), (TH3, (113.1, 119.0), TH2, (102.9, 108.0))]
    for i, (a, ca, b, cb) in enumerate(gathers):
        cue(f"ability/ruin/sky_gather_{i + 1}", 6.0, -15.0, [
            L(a, 0.0, ca, g=0, hp=25, fi=900, fo=1500), L(b, 1.6, cb, p=-1, g=-1, hp=25, fi=500, fo=1500),
            L(GALE, 0.0, (8 + i * 14, 14 + i * 14), p=-1, g=-4, hp=40, lp=5000, fi=1500, fo=1200, env=[[0, -12], [4.6, 0], [6, -8]]),
            L(HOWL, 1.0, (20 + i * 25, 25 + i * 25), p=-3, g=-15, lp=2500, fi=1800, fo=1300)], room=(2.8, 0.15), drive=2)
        cue(f"ability/ruin/sky_clap_{i + 1}", 5.5, -18.8, [
            L(BOLT, 0.0, [(67.96, 71.8), (88.465, 91.4), (6.2, 9.6)][i], g=-1, hp=35, fi=1, fo=1500),
            L([TH3, TH2, TH1][i], 0.0, [(193.42, 198.8), (227.8, 233.0), (159.715, 165.0)][i], g=0, hp=25, fi=2, fo=2200),
            L(BLASTM, 0.0, (0.0, 0.6), p=-1, g=-9, hp=1200, fi=1, fo=300),
            L(DYNAMITE, 0.0, (1.626, 3.4), p=-6, g=-3, lp=200, fi=1, fo=900)], room=(3.0, 0.16), drive=4)
        cue(f"ability/ruin/sky_roll_{i + 1}", 5.0, -17.9, [
            L([TH1, TH2, TH3][i], 0.0, [(168.0, 173.0), (149.6, 154.6), (50.6, 55.6)][i], g=0, hp=25, fi=60, fo=2200),
            L([TH2, TH3, TH1][i], 0.5, [(22.0, 26.5), (84.6, 89.0), (8.0, 12.4)][i], p=-1, g=-4, hp=25, lp=1500, fi=300, fo=1900)], room=(3.4, 0.2), drive=2)
        cue(f"ability/ruin/sky_clear_{i + 1}", 5.2, -16.8, [
            L([TH2, TH1, TH3][i], 0.0, [(138.1, 143.3), (174.0, 179.2), (214.0, 219.2)][i], p=-1, g=0, hp=25, lp=1200, fi=300, fo=3200),
            L(ARWEN, 0.0, (70 + i * 20, 75.2 + i * 20), g=-4, hp=50, lp=4000, fi=400, fo=3000), L(WATER[2], 0.4, (0.5, 5.0), g=-18, hp=800, fi=600, fo=2500)],
            room=(2.8, 0.18))
    bolts = [(88.465, 90.4), (6.2, 8.4), (67.96, 70.0), (91.9, 93.8)]
    for i, (a, b) in enumerate(bolts):
        cue(f"ability/ruin/sky_bolt_{i + 1}", 2.8, -15.5, [
            L(BOLT, 0.0, (a, b), p=[0, 1, -1, 0][i], g=0, hp=35, fi=1, fo=1000), L(BLASTM, 0.0, (0.0, 0.5), p=3 - i, g=-7, hp=1500, fi=1, fo=250),
            L(DYNAMITE, 0.0, (1.626, 2.7), p=-2 - i * 0.6, g=-5, lp=230, fi=1, fo=500),
            L([TH3, TH2, TH1, TH2][i], 0.03, [(193.42, 196.0), (227.8, 230.3), (159.715, 162.3), (22.0, 24.6)][i], g=-6, hp=30, fi=10, fo=1300),
            L(ROCK, 0.02, p=-4 + i, g=-10, fo=200)], room=(2.4, 0.13), drive=4)
    rain = OGA + "rain-long-thunder/rain-thunder.ogg"
    cue("ability/ruin/sky_rain", 14.0, -19.6, [
        L(rain, 0.0, (1.0, 16.2), p=0, g=0, hp=120, fi=900, fo=1200), L(rain, 0.0, (5.0, 20.8), p=-2, g=-3, hp=90, fi=900, fo=1200),
        L(GALE, 0.0, (20, 35.0), g=-9, hp=40, lp=2500, fi=900, fo=1000), L(TH1, 0.0, (175.0, 190.0), g=-13, lp=400, fi=1500, fo=1500)],
        room=None, loop=True)


# ------------------------------------------------------------------------------------------------ Tsunami
def tsunami() -> None:
    for i in range(3):
        w = [151.0, 163.0, 243.0][i]  # the river's largest waves
        # The sea draws back and hisses over the stones.
        cue(f"ability/water/ts_surge_{i + 1}", 3.2, -15.0, [
            L(WAVES, 0.0, (w, w + 2.4), p=-5, g=0, hp=35, fi=300, fo=1300, env=[[0, -8], [1.0, 0], [3.2, -12]]),
            L(VOLCANO, 0.0, (4 + i * 8, 7.2 + i * 8), p=5, g=-2, fi=300, fo=1400), L(SPLASH, 0.15, (0.0, 1.5), p=-7, g=-8, hp=50, fi=60, fo=900),
            L(STONES[i], 0.5, p=-2, g=-17, hp=400, fo=400)], room=(1.8, 0.13), drive=2)
        # The wall of water stands up.
        cue(f"ability/water/ts_rise_{i + 1}", 2.8, -15.9, [
            L(WAVES, 0.0, (w + 3, w + 4.6), p=-9, g=0, hp=30, fi=200, fo=1100, env=[[0, -10], [0.75, 0], [2.6, -8]]),
            L(WAVES, 0.0, (w + 6, w + 8.2), p=-3, g=-6, hp=300, fi=250, fo=1100, env=[[0, -10], [0.8, 0], [2.6, -10]]),
            L(VOLCANO, 0.0, (14 + i * 9, 16.8 + i * 9), p=4, g=1, fi=150, fo=1200, env=[[0, -8], [0.8, 0], [2.8, -8]]),
            L(DYNAMITE, 0.7, (1.626, 2.9), p=-7, g=-6, lp=180, fi=30, fo=900)], room=(1.8, 0.13), drive=4)
        cue(f"ability/water/ts_roar_{i + 1}", 4.0, -15.2, [
            L(WAVES, 0.0, (w + 1, w + 4.4), p=-3, g=0, hp=60, fi=120, fo=1300), L(WAVES, 0.0, (w + 9, w + 11.4), p=-9, g=1, hp=30, lp=2500, fi=100, fo=1300),
            L(SPLASH, 0.3, (0.0, 1.5), p=-5, g=-7, fi=30, fo=900), L(SPLASH, 1.3, (0.0, 1.5), p=-8, g=-7, fi=60, fo=900),
            L(VOLCANO, 0.0, (30 + i * 6, 34.0 + i * 6), p=3, g=-2, fi=100, fo=1500)], room=(1.8, 0.12), drive=4)
        # It breaks: the blow is at once, then the town goes under it.
        cue(f"ability/water/ts_crash_{i + 1}", 5.0, -18.0, [
            L(SPLASH, 0.0, (0.03, 1.6), p=-3 - i, g=0, hp=30, fi=2, fo=700), L(SPLASH, 0.05, (0.03, 1.6), p=-10, g=0, hp=25, lp=4000, fi=2, fo=1100),
            L(CHUNKY, 0.0, (0.0, 2.2), p=-7, g=-2, lp=700, fi=1, fo=1100), L(DYNAMITE, 0.0, (1.626, 3.3), p=-6, g=-1, lp=260, fi=1, fo=900),
            L(WAVES, 0.0, (w + 2, w + 6), p=-4, g=-2, hp=50, fi=20, fo=2600), L(WAVES, 0.7, (w + 8, w + 12), p=1, g=-10, hp=700, fi=500, fo=2400),
            L(CAVE, 0.25, (0.5, 3.0), p=-5, g=-9, hp=60, lp=2500, fi=80, fo=1300), L(WOODS[i], 0.5, p=-4, g=-12, fo=300), L(WOODS[(i + 1) % 3], 0.95, p=-6, g=-14, fo=300)],
            room=(2.4, 0.15), drive=5)
        cue(f"ability/water/ts_drip_{i + 1}", 4.2, -29.6, [
            L(WATER[i], 0.0, (0.2, 4.4), g=0, hp=150, fi=60, fo=2600), L(WAVES, 0.0, (25 + i * 5, 28.6 + i * 5), p=-2, g=-4, hp=80, lp=3500, fi=80, fo=3000),
            L(WATER[(i + 1) % 3], 0.8, (1, 4.2), p=-6, g=-6, hp=80, lp=2500, fi=400, fo=2000)], room=(1.6, 0.12))


# ------------------------------------------------------------------------------------------------ Tornado
def tornado() -> None:
    gusts = [(GALE, (15.0, 17.0)), (ARWEN, (52.0, 54.0)), (GALE, (61.5, 63.5)), (ARWEN, (99.0, 101.0))]
    for i, (src, c) in enumerate(gusts):
        cue(f"ability/wind/tn_gust_{i + 1}", 2.0, [-17.2, -19.8, -17.6, -18.7][i], [
            L(src, 0.0, c, p=-1 - i * 0.5, g=0, hp=40, lp=6000, fi=350, fo=1000, env=[[0, -8], [0.7, 0], [2.0, -10]]),
            L(HOWL, 0.0, (30 + i * 11, 32 + i * 11), p=-4 + i, g=-10, hp=100, lp=2500, fi=500, fo=900),
            L(WIND1, 0.0, (5 + i * 9, 7 + i * 9), p=2, g=-7, hp=500, fi=300, fo=900)], room=(1.6, 0.12))
    for i in range(3):
        # The funnel comes down: the air winds up, and at 1.2 s it touches the ground.
        cue(f"ability/wind/tn_form_{i + 1}", 3.6, -15.9, [
            L(GALE, 0.0, (10 + i * 16, 13.6 + i * 16), p=-3, g=0, hp=30, lp=5000, fi=300, fo=1300, env=[[0, -14], [1.2, 0], [3.6, -8]]),
            L(WIND1, 0.0, (2 + i * 14, 5 + i * 14), p=-3, g=-3, hp=60, fi=300, fo=1200, env=[[0, -12], [1.2, 0], [3.0, -8]]),
            L(HOWL, 0.0, (52 + i * 9, 55.6 + i * 9), p=-7 + i, g=-9, lp=2500, fi=600, fo=1300, env=[[0, -16], [1.3, 0], [3.6, -10]]),
            L(VOLCANO, 0.0, (6 + i * 15, 9.6 + i * 15), p=5, g=0, fi=300, fo=1300, env=[[0, -14], [1.2, 0], [3.6, -8]]),
            L(DYNAMITE, 1.15, (1.626, 2.9), p=-7, g=-6, lp=200, fi=20, fo=900), *rubble(1.3, 5, 1.7, i, g=-15, p=0)], room=(2.0, 0.13), drive=4)
        cue(f"ability/wind/tn_dissipate_{i + 1}", 3.8, -12.7, [
            L(GALE, 0.0, (57 + i * 2, 60.8 + i * 2), p=-2, g=0, hp=35, lp=4500, fi=60, fo=2400, env=[[0, 0], [3.8, -16]]),
            L(WIND3, 0.0, (10 + i * 12, 13.4 + i * 12), p=-2, g=-4, hp=80, fi=60, fo=2300), L(CAVE, 0.15, (0.5, 3.0), p=-1, g=-7, hp=100, fi=60, fo=1100),
            L(WOODS[i], 0.3, p=-3, g=-8, fo=300), L(WOODS[(i + 1) % 3], 0.75, p=-5, g=-10, fo=300), *rubble(0.4, 7, 2.6, i, g=-10, p=0)], drive=2)
    # The funnel standing over the street: a freight train of wind that turns, with the ground shaking under it.
    cue("ability/wind/tn_wind", 13.0, -15.0, [
        L(GALE, 0.0, (28, 41.8), p=-4, g=0, hp=28, lp=4000, fi=700, fo=900), L(ARWEN, 0.0, (110, 123.9), p=-3, g=-2, hp=30, lp=5000, fi=700, fo=900, wobble=[0.846, 5]),
        L(WIND3, 0.0, (20, 32.9), p=-1, g=-4, hp=200, fi=700, fo=900, wobble=[0.846, 7]), L(HOWL, 0.0, (70, 80.4), p=-7, g=-10, lp=2000, fi=900, fo=900, wobble=[0.423, 6]),
        L(VOLCANO, 0.0, (36, 49.8), p=4, g=1, fi=700, fo=900), L(SHAKE, 0.0, (0.2, 3.6), p=-3, g=-9, lp=700, fi=900, fo=1300), L(SHAKE, 5.0, (0.2, 3.4), p=-5, g=-9, lp=600, fi=900, fo=1300),
        L(CAVE, 2.0, (0.5, 3.8), p=2, g=-17, hp=300, fi=700, fo=1500), L(CAVE, 8.0, (0.5, 3.8), p=0, g=-17, hp=300, fi=700, fo=1500)], room=(1.6, 0.08), drive=4, loop=True)


# ------------------------------------------------------------------------------------------------ Light of Solaris
def solaris() -> None:
    choir = RENDER + "solar_choir_%s.wav"
    for i in range(3):
        cue(f"ability/ruin/solar_call_{i + 1}", 2.4, -15.1, [
            L(choir % "rise", 0.0, (0.0, 2.4), p=[0, -1, 1][i], g=-6, fi=30, fo=900), L(VOLCANO, 0.0, (9 + i * 10, 11.4 + i * 10), p=5, g=-1, fi=300, fo=700, env=[[0, -12], [1.2, 0], [2.4, -8]]),
            L(STAFF % 4, 0.0, (1.2 + i * 0.4, 3.0 + i * 0.4), p=-1, g=-3, hp=60, fi=500, fo=700, env=[[0, -16], [1.2, 0], [2.0, -10]]),
            L(GALE, 0.0, (44 + i * 6, 46.2 + i * 6), p=5, g=-9, hp=600, fi=700, fo=700)], room=(2.4, 0.2), drive=2)
        # A pillar of fire from the sky: a blast furnace opening, with the light's own voice far inside it.
        cue(f"ability/ruin/solar_blaze_{i + 1}", 4.6, -15.6, [
            L(STAFF % [19, 1, 3][i], 0.0, (0.0, 1.8), p=-5, g=0, hp=30, fi=1, fo=900), L(STAFF % 4, 0.05, (1.2, 4.9), p=-4 - i, g=-2, hp=35, fi=60, fo=1900),
            L([CHUNKY, BLAST10, CANNON][i], 0.0, [(0.0, 2.8), (0.092, 2.5), (0.0, 1.8)][i], p=-5, g=-1, fi=1, fo=1200),
            L(DYNAMITE, 0.0, (1.626, 3.4), p=-6, g=-1, lp=260, fi=1, fo=900), L([TH3, TH2, TH1][i], 0.0, [(193.42, 197.7), (227.8, 231.9), (159.715, 164.0)][i], p=-2, g=-7, hp=30, fi=4, fo=2200),
            L(BLASTM, 0.0, (0.0, 0.6), g=-9, hp=1500, fi=1, fo=300), L(choir % "blaze", 0.0, (0.0, 3.3), g=-13, fi=20, fo=1200)], room=(3.0, 0.18), drive=5)
        cue(f"ability/ruin/solar_fade_{i + 1}", 3.4, -18.4, [
            L(STAFF % 4, 0.0, (2.6 + i * 0.3, 4.9), p=-4 + i, g=0, hp=35, fi=60, fo=1500, env=[[0, 0], [2.8, -14]]), L(STAFF % 25, 0.0, (4 + i, 7.2 + i), p=-6, g=-5, lp=900, fi=80, fo=2300),
            L(choir % "burn", 0.0, (2.5, 5.7), g=-12, fi=80, fo=2400), L(CRACKLE, 0.5, (58 + i * 4, 60.8 + i * 4), g=-13, hp=300, fi=200, fo=1700),
            L(VOLCANO, 0.0, (33 + i * 4, 36.4 + i * 4), p=3, g=-4, fi=80, fo=2300)], room=(2.4, 0.18), drive=2)
    cue("ability/ruin/solar_burn", 10.0, -17.8, [
        L(STAFF % 25, 0.0, (0.15, 9.2), p=-3, g=0, hp=28, fi=600, fo=900), L(STAFF % 24, 0.0, (0.4, 10.9), p=-1, g=-5, hp=60, fi=500, fo=500), L(VOLCANO, 0.0, (12, 22.6), p=3, g=0, fi=500, fo=600),
        L(STAFF % 22, 0.0, (0.5, 11.0), p=3, g=-12, hp=1200, fi=500, fo=500), L(choir % "burn", 0.0, (0.1, 5.8), g=-15, fi=900, fo=1300), L(choir % "burn", 4.9, (0.1, 5.8), g=-15, fi=900, fo=1300)],
        room=(2.0, 0.14), drive=3, loop=True)


# ------------------------------------------------------------------------------------------------ Death: the Serpent and the Gate
def serpent() -> None:
    def slide(at: float, n: float, p: float, g: float, take: int) -> list:
        """A body as long as a street drawn over stone: scales, sand and gravel under one long weight."""
        return [L(SAND, at, (0.0, 0.9 * n), p=p, g=g - 4, hp=120, lp=6000, fi=200, fo=500), L(CLOTH, at + 0.1, p=p - 5, g=g - 3, hp=50, lp=5000, fi=80, fo=300),
                L(CLOTH, at + 0.45 * n, p=p - 8, g=g - 3, hp=40, lp=4000, fi=80, fo=300), L(CAVE, at, (0.4 + take * 0.4, 0.4 + take * 0.4 + 0.8 * n), p=p - 1, g=g - 5, hp=60, lp=3500, fi=300, fo=600)]
    for i in range(3):
        cue(f"ability/death/serpent_rise_{i + 1}", 3.8, -16.6, [
            L(VOLCANO, 0.0, (2 + i * 12, 5.8 + i * 12), p=4, g=0, fi=150, fo=1400, env=[[0, -8], [0.9, 0], [3.8, -10]]), L(SHAKE, 0.0, (0.2, 2.6), p=-5, g=-5, lp=1200, fi=200, fo=1000),
            L(ROCK, 0.55, p=-6 - i, g=-3, fo=200), L(BREAKS[i], 0.8, p=-6, g=-4, fo=300), *slide(0.5, 2.4, -4, -1, i),
            # The breath it lets out when it stands: long, low and close.
            L(MOAN % [5, 4, 2][i], 0.9, p=-8, g=-7, lp=1200, fi=300, fo=900), L(BREATH, 1.0, p=-5, g=-9, hp=200, fi=300, fo=900), *rubble(1.0, 4, 1.8, i, g=-13)], room=(2.4, 0.18), drive=3)
        cue(f"ability/death/serpent_coil_{i + 1}", 3.6, -16.0, [
            *slide(0.0, 1.9, -6 - i, 0, i), *slide(1.2, 1.9, -8, -1, (i + 1) % 3), L(VOLCANO, 0.0, (22 + i * 8, 25.6 + i * 8), p=4, g=-1, fi=200, fo=1200),
            L(MOAN % [2, 5, 3][i], 0.7, p=-9, g=-8, lp=900, fi=400, fo=900), L(STONES[i], 0.9, p=-4, g=-12, hp=100, fo=300)], room=(2.0, 0.16), drive=3)
        cue(f"ability/death/serpent_depart_{i + 1}", 3.8, -16.0, [
            *slide(0.0, 2.6, -5 - i, 0, i), L(CAVE, 0.3, (1.0, 4.0), p=-7, g=-3, hp=35, lp=2500, fi=300, fo=1500), L(VOLCANO, 0.0, (44 + i * 2, 47.8 + i * 2), p=2, g=-1, fi=200, fo=2000, env=[[0, 0], [3.8, -12]]),
            L(BREATH, 0.2, p=-7, g=-7, hp=120, fi=300, fo=900), L(MOAN % [4, 3, 5][i], 0.3, p=-10, g=-9, lp=800, fi=300, fo=1200), *rubble(1.2, 5, 2.0, i, g=-13)], room=(2.4, 0.18), drive=3)
        cue(f"ability/death/serpent_shadow_{i + 1}", 1.6, -18.0, [
            L(BREATH, 0.0, p=-4 - i, g=0, hp=120, lp=4500, fi=60, fo=600), L(MOAN % [3, 2, 4][i], 0.0, p=-9, g=-3, hp=70, lp=900, fi=80, fo=600), L(VOLCANO, 0.0, (16 + i * 7, 17.6 + i * 7), p=8, g=-6, fi=60, fo=700),
            L(CLOTH, 0.05, p=-8, g=-6, lp=3500, fo=300)], room=(2.0, 0.18), drive=2)
    cue("ability/death/serpent_glide", 5.6, -14.6, [
        *slide(0.0, 2.8, -5, 0, 0), *slide(1.7, 2.8, -7, 0, 1), *slide(3.0, 2.4, -4, -2, 2), L(VOLCANO, 0.0, (27, 32.6), p=4, g=0, fi=400, fo=1600), L(BREATH, 1.4, p=-8, g=-10, hp=100, fi=400, fo=900)],
        room=(2.0, 0.15), drive=3)


def gate_below() -> None:
    for i in range(3):
        cue(f"ability/death/gatebelow_open_{i + 1}", 4.4, -16.9, [
            L(VOLCANO, 0.0, (1 + i * 14, 5.4 + i * 14), p=3, g=0, fi=120, fo=1500, env=[[0, -10], [1.0, 0], [4.4, -8]]), L(DOOR, 0.0, (0.05, 1.55), p=-8 - i, g=-1, hp=30, lp=3000, fi=60, fo=500),
            L(DOOR, 0.75, (0.05, 1.5), p=-11, g=-2, lp=2200, fi=100, fo=700), L(ROCK, 0.95, p=-8, g=-1, fo=250), L(DYNAMITE, 0.97, (1.626, 3.3), p=-7, g=-2, lp=300, fi=2, fo=900),
            L(CAVE, 0.95, (0.3, 3.6), p=-6 - i, g=-3, hp=40, lp=4500, fi=30, fo=1400), L(MOAN % [4, 5, 2][i], 1.1, p=-10, g=-7, lp=900, fi=500, fo=1300),
            # The cold that comes up out of it.
            L(HOWL, 1.0, (30 + i * 20, 33.4 + i * 20), p=-12, g=-12, lp=1500, fi=900, fo=1500), *rubble(1.2, 5, 2.4, i, g=-12)], room=(3.0, 0.2), drive=3)
        cue(f"ability/death/gatebelow_close_{i + 1}", 4.0, -17.0, [
            L(DOOR, 0.0, (0.05, 1.5), p=-9, g=-3, lp=2600, fi=40, fo=200), L(DYNAMITE, 0.8, (1.626, 3.3), p=-5 - i, g=0, lp=900, fi=1, fo=900), L(ROCK, 0.8, p=-7, g=0, fi=1, fo=250),
            L(WALL, 0.8, (1.71, 3.0), p=-6, g=-4, hp=35, lp=3500, fi=1, fo=600), L(CAVE, 0.9, (1.2, 3.8), p=-5, g=-7, hp=45, lp=3500, fi=30, fo=1300),
            L(VOLCANO, 0.0, (35 + i * 4, 39.0 + i * 4), p=2, g=-3, fi=60, fo=2200), *rubble(1.1, 5, 2.2, i, g=-12)], room=(3.0, 0.2), drive=4)
        cue(f"ability/death/pit_grab_{i + 1}", 1.6, -18.2, [
            L(CLOTH, 0.0, p=-6 - i, g=0, hp=75, lp=4500, fo=250), L(BREAKS[i], 0.06, p=-5, g=-4, hp=55, fo=250), L(DYNAMITE, 0.05, (1.626, 2.3), p=4, g=-8, hp=55, lp=300, fi=2, fo=400),
            L(MOAN % [1, 3, 5][i], 0.05, p=-7, g=-5, hp=70, lp=1300, fi=40, fo=600), L(FALLS[i * 2], 0.3, p=-4, g=-9, hp=55, fo=200)], room=(2.2, 0.18), drive=3)
    cue("ability/death/pit_rumble", 13.0, -22.0, [
        L(VOLCANO, 0.0, (38, 52.0), p=0, g=0, fi=900, fo=900), L(HORROR, 0.0, (1, 9.6), p=-9, g=-4, lp=900, fi=1200, fo=1800), L(HOWL, 0.0, (100, 107.4), p=-12, g=-7, lp=1200, fi=1500, fo=1800),
        L(MOAN % 4, 2.0, p=-12, g=-9, lp=600, fi=800, fo=1500), L(MOAN % 2, 7.5, p=-14, g=-9, lp=500, fi=800, fo=1500), L(SHAKE, 5.0, (0.2, 3.2), p=-7, g=-9, lp=500, fi=900, fo=1500)], room=(3.4, 0.2), drive=2, loop=True)


# ------------------------------------------------------------------------------------------------ the echo and the voice
def echoes() -> None:
    def far(path: str, n: float, layers: list, room: tuple = (4.2, 0.45)) -> None:
        cue(f"ability/echo/{path}", n, -20.0, layers, room=room, stereo=True)
    L2R, R2L = [[0, -0.7], [3.5, 0.6]], [[0, 0.7], [3.5, -0.6]]
    for i, (src, c) in enumerate([(TH2, (228.4, 234.4)), (TH3, (194.4, 200.4)), (TH1, (160.6, 166.4)), (TH2, (139.0, 145.0))]):
        far(f"echo_thunder_{i + 1}", 6.5, [L(src, 0.0, c, g=0, hp=30, lp=1600, fi=180, fo=3200)], room=(4.6, 0.3))
    for i in range(3):
        side = [L2R, R2L, L2R][i]
        back = [R2L, L2R, R2L][i]
        # A blast coming back from the city walls: once from one side, again from the other, then the hills.
        far(f"echo_blast_{i + 1}", 5.0, [
            L([GUNS150, GUNS152, GUNS150][i], 0.0, [(0.3, 2.4), (0.6, 2.8), (1.3, 3.4)][i], p=-3, g=0, lp=1500, fi=25, fo=1300, pan=side),
            L([CHUNKY, BLAST10, CANNON][i], 0.38, [(0.0, 2.0), (0.092, 2.0), (0.0, 1.6)][i], p=-5, g=-4, lp=900, fi=40, fo=1000, pan=back),
            L(DYNAMITE, 0.8, (1.626, 3.3), p=-7, g=-6, lp=400, fi=60, fo=1000, pan=side)])
        far(f"echo_stone_{i + 1}", 5.0, [
            L(CAVE, 0.0, (0.4 + i * 0.4, 3.6), p=-5 - i, g=0, hp=40, lp=1600, fi=120, fo=1500, pan=side), L(BREAKS[i], 0.35, p=-7, g=-4, lp=1800, fo=300, pan=back[0][1]),
            L(TH3, 0.0, (113.2 + i * 2, 117.0 + i * 2), g=-7, lp=500, fi=200, fo=2000), *[dict(r, pan=round(0.8 * (-1) ** k, 2)) for k, r in enumerate(rubble(0.8, 5, 2.6, i, g=-10, p=-4))]])
        far(f"echo_water_{i + 1}", 5.5, [
            L(WAVES, 0.0, ([155, 167, 247][i], [159, 171, 251][i]), p=-6, g=0, hp=40, lp=1800, fi=200, fo=2800, pan=side), L(SPLASH, 0.5, (0.0, 1.5), p=-11, g=-5, lp=1200, fi=60, fo=1200, pan=back[0][1])])
        far(f"echo_fire_{i + 1}", 4.6, [
            L(STAFF % [19, 1, 3][i], 0.0, (0.0, 1.6), p=-8, g=0, lp=900, fi=100, fo=900, pan=side), L(TH1, 0.0, (8.0 + i, 11.6 + i), g=-4, lp=500, fi=150, fo=2000)])
        far(f"echo_wind_{i + 1}", 5.5, [
            L(GALE, 0.0, (30 + i * 9, 35.4 + i * 9), p=-3, g=0, hp=40, lp=1600, fi=500, fo=2800, pan=side), L(HOWL, 0.2, (15 + i * 30, 20 + i * 30), p=-6, g=-8, lp=1500, fi=900, fo=2500, pan=back)])
    for god in ("ruin", "death"):
        for i in range(3):
            cue(f"ability/echo/voice_{god}_{i + 1}", 6.5, -20.0, [
                L(RENDER + f"voice_{god}_{i + 1}.wav", 0.0, (0.0, 6.0 if god == "ruin" else 6.4), g=0, hp=35, lp=3200, fi=60, fo=1800)], room=(5.0, 0.35), stereo=True)


# ------------------------------------------------------------------------------------------------ the drama
def drama() -> None:
    for i in range(3):
        # A breath held before a sight that comes late.
        cue(f"ambience/drama_breath_{i + 1}", 2.4, -22.0, [
            L(TH2, 0.0, (97.0 + i * 3, 99.0 + i * 3), g=0, lp=500, fi=900, fo=60, reverse=True), L(GALE, 0.0, (12 + i * 15, 14 + i * 15), p=-3, g=-6, hp=60, lp=2500, fi=1500, fo=80)], room=(3.0, 0.3), stereo=True)
    for i in range(2):
        # The last blow of the night: one deep toll, and the ground under it.
        cue(f"ambience/drama_toll_{i + 1}", 7.0, -17.0, [
            L(BELL, 0.0, TOLL, p=-19 - i * 2, g=0, hp=30, lp=2600, fi=2, fo=3000), L(DYNAMITE, 0.0, (1.626, 3.4), p=-6, g=-6, hp=45, lp=220, fi=2, fo=1000),
            L(RENDER + f"voice_ruin_{i + 2}.wav", 0.1, (0.0, 6.0), g=-9, hp=35, lp=1800, fi=300, fo=2400)], room=(5.0, 0.35), stereo=True)
    # What the town answers after the loudest blows: shutters and doors, tiles sliding, a pane.
    for i in range(4):
        cue(f"ambience/town_rattle_{i + 1}", 1.8, -22.0, [
            L(WOODS[i % 3], 0.0, p=1 - i, g=0, hp=120, lp=6000, fo=200), L(WOODS[(i + 1) % 3], 0.13 + i * 0.02, p=3, g=-5, hp=150, fo=200), L(WOODS[(i + 2) % 3], 0.31, p=2, g=-9, hp=150, fo=200),
            L(GLASS[i % 2], 0.08, p=-2, g=-9, hp=600, fo=300), L(STONES[i % 3], 0.35, p=4, g=-8, hp=300, fo=300), *([L(GLASS[2 + i // 2], 0.5, g=-8, hp=500, fo=500)] if i % 2 else [])], room=(1.6, 0.22))
    # The town's mood, three beds: a wrong wind, then a storm of it, then the end.
    cue("ambience/mood_uneasy", 26.0, -24.0, [
        L(HOWL, 0.0, (2, 24), p=-4, g=-5, lp=1600, fi=3000, fo=3000), L(WIND3, 0.0, (5, 29), p=-5, g=0, hp=40, lp=1400, fi=3000, fo=3500), L(VOLCANO, 0.0, (5, 31), g=-6, fi=3000, fo=3500),
        L(HORROR, 6.0, (0.5, 14), p=-7, g=-13, lp=900, fi=3500, fo=4500)], room=(3.4, 0.2), stereo=True, loop=True)
    cue("ambience/mood_storm", 28.0, -22.0, [
        L(GALE, 0.0, (3, 34), g=0, hp=30, lp=4500, fi=3000, fo=3500), L(ARWEN, 0.0, (60, 90), p=-1, g=-2, hp=35, lp=4500, fi=3000, fo=3000), L(HOWL, 2.0, (50, 72), p=-3, g=-11, lp=2200, fi=3000, fo=3500),
        L(TH3, 5.0, (184.0, 193.0), g=-8, lp=500, fi=1500, fo=4500), L(TH2, 17.0, (138.2, 147.0), g=-9, lp=500, fi=1500, fo=4500), L(VOLCANO, 0.0, (12, 42), p=1, g=-5, fi=3000, fo=3500)], room=(3.0, 0.15), stereo=True, loop=True)
    cue("ambience/mood_ruin", 30.0, -20.0, [
        L(VOLCANO, 0.0, (2, 35), p=1, g=0, fi=3000, fo=3500), L(STAFF % 22, 0.0, (0.3, 11.6), p=-2, g=-5, lp=4000, fi=2500, fo=3500), L(STAFF % 22, 10.0, (0.3, 11.6), p=-4, g=-5, lp=3000, fi=2500, fo=3500),
        L(STAFF % 22, 20.0, (0.3, 11.6), p=-3, g=-5, lp=3500, fi=2500, fo=3500), L(CRACKLE, 0.0, (36, 66), p=-3, g=-13, hp=150, lp=6000, fi=2500, fo=3500, pan=0.4), L(ARWEN, 0.0, (20, 52), p=-3, g=-5, hp=35, lp=3000, fi=3000, fo=3500),
        L(SHIP, 4.0, (0.2, 9), p=-6, g=-14, lp=900, fi=1500, fo=3500, pan=-0.5), L(CAVE, 19.0, (0.4, 3.9), p=-8, g=-15, lp=900, fi=600, fo=1500, pan=0.6), L(RENDER + "mood_choir.wav", 9.0, (0.0, 16.0), p=-2, g=-9, lp=1500, fi=3000, fo=3500)],
        room=(3.0, 0.16), stereo=True, loop=True)
    # The quiet after: wind over what is left, small fires, now and then a crow; one bell a long way off.
    cue("ambience/after_bed", 20.0, -25.0, [
        L(WIND1, 0.0, (8, 30), p=-3, g=0, hp=60, lp=2200, fi=2500, fo=2500), L(ARWEN, 0.0, (125, 146), p=-1, g=-5, hp=40, lp=2500, fi=2500, fo=2500), L(HOWL, 3.0, (84, 98), p=-6, g=-12, lp=1300, fi=3000, fo=3500),
        L(CRACKLE, 0.0, (48, 69), g=-14, hp=300, lp=7000, fi=2000, fo=2500, pan=-0.45), L(GRASS, 0.0, (2, 23), p=-1, g=-17, hp=400, fi=2000, fo=2500, pan=0.5)], room=(2.8, 0.14), stereo=True, loop=True)
    crows = [(CROW, (0.05, 0.75)), (CROW, (2.15, 3.6)), (RAVEN, (7.6, 9.4)), (CROW, (6.7, 8.4))]
    for i, (src, c) in enumerate(crows):
        cue(f"ambience/after_crow_{i + 1}", 2.6, -24.0, [L(src, 0.0, c, p=[-2, -3, -1, -4][i], g=0, hp=350, lp=5000, fi=15, fo=300)], room=(3.0, 0.3))
    for i in range(2):
        cue(f"ambience/after_bell_{i + 1}", 7.0, -26.0, [L(BELL, 0.0, TOLL, p=-15 - i * 2, g=0, hp=60, lp=1500, fi=5, fo=3500)], room=(5.0, 0.45))


def check() -> bool:
    """The bar in numbers. A blow is at full within 0.12 s, stands 12 dB over its own average, and has both weight (under
    120 Hz) and an edge (over 2 kHz); no sound lives mostly under 50 Hz; a loop is 8 s or longer and has no seam."""
    import numpy as np
    import soundfile as sf
    good = True
    for path, recipe in RECIPES.items():
        name = path.rsplit("/", 1)[1]
        kind = name.rstrip("0123456789").rstrip("_")
        x, sr = sf.read(str(OUT.parents[1].parent / "assets" / "audio" / (path + ".wav")), always_2d=True)
        x = x.mean(axis=1)
        power = np.abs(np.fft.rfft(x)) ** 2
        hz = np.fft.rfftfreq(len(x), 1 / sr)
        part = lambda a, b: 10 * np.log10(power[(hz >= a) & (hz < b)].sum() / power.sum() + 1e-9)  # noqa: E731
        n = int(sr * 0.02)
        level = 20 * np.log10(np.sqrt((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(axis=1)) + 1e-9)
        full = int(np.argmax(level > level.max() - 3)) * 0.02
        crest = 20 * np.log10(np.abs(x).max() / np.sqrt(np.mean(x ** 2)))
        weight, edge, floor = part(20, 120), part(2000, 20000), part(0, 50)
        rules = [(floor > -4 and "voice" not in name, f"under hearing {floor:.1f}")]
        if kind in HITS and kind != "drama_toll":
            rules += [(full > 0.12, f"late {full:.2f} s"), (crest < 12, f"flat {crest:.1f} dB"), (weight < -9, f"light {weight:.1f}"), (edge < -17, f"dull {edge:.1f}")]
        if recipe.get("loop"):
            seam = abs(x[0] - x[-1]) / (np.abs(np.diff(x)).max() + 1e-9)
            rules += [(len(x) / sr < 8, "short"), (seam > 1.0, f"seam {seam:.1f}")]
        faults = [what for wrong, what in rules if wrong]
        if faults:
            good = False
            print(f"{name:20s} " + ", ".join(faults))
    print("the bar:", "all" if good else "not all", len(RECIPES), "files over it")
    return good


def main() -> None:
    for make in (smite, ember, scatter_strike, earthshatter, dragonfire, cinderfall, tempest, tsunami, tornado, solaris, serpent, gate_below, echoes, drama):
        make()
    if "--list" in sys.argv:
        print("\n".join(sorted(p.rsplit("/", 1)[1] for p in RECIPES)))
        return
    if "--check" in sys.argv:
        sys.exit(0 if check() else 1)
    for path, recipe in RECIPES.items():
        dest = OUT / (path + ".json")
        dest.parent.mkdir(parents=True, exist_ok=True)
        layers = recipe.pop("layers")
        head = json.dumps(recipe)[:-1]
        body = ",\n".join("  " + json.dumps(x) for x in layers)
        dest.write_text(head + ', "layers": [\n' + body + "\n]}\n", encoding="utf-8", newline="\n")
    print("wrote", len(RECIPES), "recipes")


if __name__ == "__main__":
    main()
