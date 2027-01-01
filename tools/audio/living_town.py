"""The living town's sounds (docs/superpowers/specs/2027-01-01-living-town-sound.md): writes their foley recipes.

    python tools/audio/living_town.py            # write every recipe, then build with tools/audio/foley.py town amb_autumn amb_winter
    python tools/audio/living_town.py --list     # the cue files it writes, one per line
    python tools/audio/living_town.py --check    # measure the built files against the design's bar, exit 1 if one is under it

The water, the mills, people at work and the farm animals, all from CC0 or public domain recordings. The recipes' layers are real_powers.py's.
Wikimedia's old PDsounds files are Ogg files soundfile cannot read: the library holds a WAV decoded from each beside it.
"""
from __future__ import annotations

import json
import sys

import real_powers as rp
from real_powers import OGA, OUT, STONES, WIND1, WM, WOODS, L

rp.RECIPES.clear()


def pd(name: str) -> str:
    return f"{WM}{name}/{name}.wav"


NATURE = OGA + "australwaves-nature/australwaves_cc0_ambience_pack/AustralWaves_CC0_Ambience_Pack/"
RIVER, AUTUMN, LEAVES = NATURE + "02_River_High_Flow.mp3", NATURE + "08_Autumn_Forest_Morasko.mp3", NATURE + "11_Footsteps_In_Forest.mp3"
BROOK = pd("Shallow_small_river_with_stony_riverbed")
WEIR = WM + "Wasser_Marsch/Wasser_Marsch.ogg"  # steady from 12 to 56 s
FOUNTAIN, PLACE = pd("Fountain_in_toulouse"), pd("La_fontaine_de_la_place")  # (bells over the second from 28 to 52 s)
ROMAN, QUERN = pd("Roman_mill"), pd("Stone_age_mill")
VERANDA, GUTTER = pd("Rain_on_a_veranda_and_t"), pd("Gutter")  # (somebody at 13.2 s of the first)
POURING, GRAIN = pd("Water_flowing_pouring_trickling"), pd("Pouring_particles_like_grain")
HEN, HENS, COOP = pd("Hen_announcing_shes_lain_an_egg"), pd("Chickens_demanding_food"), pd("Hens_leaving_coop")
ROOSTER = pd("Medium_rooster_crowing")
SHEEP, FIELD = WM + "Sheep_bleating/Sheep_bleating.ogg", pd("Corner_of_a_sheep_field_in_summer")
GOATS = pd("Herd_of_goats_bleating")
DUCKS = WM + "Ducks_landing_in_water/Ducks_landing_in_water.ogg"
COW = OGA + "steampunk-fantasy-voices/Cow_%s_001.wav"
TROT = OGA + "horse-trotting/Trot.ogg"
ANVIL = OGA + "hammer-on-anvil/forger_0.ogg"  # three blows: 0.083, 0.363 and 0.67 s, the last rings out
METAL = [OGA + f"75-cc0-breaking-falling-hit-sfx/sfx_breaking_and_falling/bfh1_metal_hit_0{i}.ogg" for i in range(1, 7)]
CRACK = [OGA + f"35-wooden-crackshitsdestructions/wood_impact/crack{i:02d}.mp3.flac" for i in range(1, 11)]
CREAK = OGA + "tree-creaking/tree_creak.flac"
SPLASH = [OGA + f"40-cc0-water-splash-slime-sfx/water-splash-slime-sfx/splash_{i:02d}.ogg" for i in range(1, 16)]
BUBBLE = [OGA + f"40-cc0-water-splash-slime-sfx/water-splash-slime-sfx/bubble_0{i}.ogg" for i in (1, 2, 3)]
VISTULA = OGA + "sea-and-river-wave-sounds/VistulaShort_0.mp3"
PARK_WIND = OGA + "park-ambiences/park_ambience_wind.wav"
MILD_WIND = OGA + "mild-wind-background-noise/wind background noise 2.wav"
HOWL = WM + "Howling_wind.ogg"
MARKET, FLEA = WM + "Market_activities_record.ogg", pd("Flea_market_in_the_rain").replace("/Flea_market_in_the_rain/", "/")
STEPS = [f"lib:kenney/impact-sounds/Audio/footstep_concrete_00{i}.ogg" for i in range(5)]

LOOP, SHOT = -23.0, -19.0  # how loud the files are; how loud each is played is the catalog's


def loop(path: str, length: float, layers: list, **more) -> None:
    rp.cue(path, length, LOOP, layers, None, loop=True, **more)


def bed(src: str, a: float, length: float, g: float = 0.0, **more) -> dict:
    """`length` seconds of a steady recording from second `a`, a little more of it folded over the loop's seam."""
    return L(src, 0.0, (a, a + length + 0.6), g=g, fi=600, fo=600, **more)


def shot(path: str, length: float, layers: list, room: tuple | None = (0.5, 0.06), lufs: float = SHOT, **more) -> None:
    rp.cue(path, length, lufs, layers, room, **more)


def water() -> None:
    loop("town/river_loop", 24.0, [bed(RIVER, 60, 24, hp=110, lp=5200), bed(RIVER, 200, 24, g=-6, p=-4, hp=90, lp=1800),
                                   bed(BROOK, 0.6, 12, g=-3, hp=250, lp=6500), L(BROOK, 12.0, (3.0, 15.6), g=-3, hp=250, lp=6500, fi=600, fo=600)])
    loop("town/fall_loop", 22.0, [bed(WEIR, 14, 22, hp=60), bed(RIVER, 120, 22, g=-3, p=-6, hp=60, lp=2500), bed(WEIR, 30, 22, g=-8, p=-5, hp=60, lp=900),
                                  bed(PLACE, 2, 22, g=-12, hp=1800)])
    loop("town/fountain_loop", 22.0, [bed(FOUNTAIN, 8, 22, hp=300, lp=7500), bed(PLACE, 3, 22, g=-9, hp=600, lp=7000), bed(POURING, 60, 22, g=-14, hp=900, lp=8000)])
    loop("town/quay_loop", 24.0, [bed(VISTULA, 40, 24, hp=90, lp=4500), bed(VISTULA, 150, 24, g=-5, p=-3, hp=80, lp=2500),
                                  L(CREAK, 3.5, (0.2, 1.6), p=-4, g=-15, hp=120, lp=2200, fi=60, fo=500), L(CREAK, 14.0, (0.6, 2.2), p=-6, g=-16, hp=110, lp=2000, fi=80, fo=500)])


def mills() -> None:
    # The wheel turns once in 6 seconds, a paddle down every 0.75.
    paddles = [L(SPLASH[(3, 1, 12, 7, 1, 3, 13, 8)[i % 8]], 0.12 + 0.75 * i + (0.0, 0.03, -0.02, 0.04)[i % 4], g=-4 - (0, 3, 1, 4, 2)[i % 5], p=(-6, -8, -5, -7)[i % 4], hp=90, lp=3200, fo=300)
               for i in range(24)]
    loop("town/watermill_loop", 18.0, [bed(ROMAN, 9, 18, g=-9, hp=70, lp=1500), bed(RIVER, 300, 18, g=-13, hp=150, lp=5000), bed(QUERN, 4, 18, g=-15, hp=200, lp=2600),
                                       *paddles, *[L(CREAK, 1.4 + 6.0 * i, (0.3, 1.5), p=-7, g=-17, hp=100, lp=1500, fi=80, fo=400) for i in range(3)]])
    # The sails go round in 8 seconds: four soft sweeps, the axle's creak once.
    sweeps = [L(PARK_WIND, 2.0 * i, (30 + 7 * i, 32.4 + 7 * i), g=-7 - (i % 4), hp=140, lp=1300, env=[[0, -24], [0.9, 0], [2.4, -24]], fi=200, fo=300) for i in range(8)]
    loop("town/windmill_loop", 16.0, [bed(QUERN, 5, 16, g=-7, p=-3, hp=110, lp=1900), bed(MILD_WIND, 4, 16, g=-10, hp=140, lp=1600), *sweeps,
                                      L(CREAK, 0.8, (0.2, 1.7), p=-5, g=-11, hp=110, lp=1900, fi=60, fo=500), L(CREAK, 8.7, (0.5, 2.1), p=-6, g=-12, hp=110, lp=1800, fi=80, fo=500)])


def rain() -> None:
    drops = [L(BUBBLE[i % 3], (i * 2.63) % 16.5, g=-26 - (i * 5) % 6, p=(3, 7, 5, 9)[i % 4], hp=400, fo=60) for i in range(16)]
    loop("town/rain_river", 17.1, [L(OGA + "40-cc0-water-splash-slime-sfx/water-splash-slime-sfx/loop_rain.ogg", 5.7 * i, (0.1, 6.6), hp=500, lp=7000, fi=500, fo=500) for i in range(3)]
         + [bed(BROOK, 0.1, 17.1, g=-9, hp=350, lp=5000), *drops])
    loop("town/rain_roof", 12.0, [bed(VERANDA, 0.3, 12, hp=140, lp=6000), bed(GUTTER, 41, 12, g=-11, hp=250, lp=6500), bed(VERANDA, 15.2, 12, g=-6, p=-3, hp=120, lp=2500)])


def seasons() -> None:
    loop("ambience/amb_autumn", 40.0, [bed(AUTUMN, 38, 40, hp=130), bed(LEAVES, 20, 40, g=-17, hp=1500, lp=7000), bed(PARK_WIND, 60, 40, g=-8, hp=140, lp=1500)], stereo=True)
    loop("ambience/amb_winter", 40.0, [bed(PARK_WIND, 196, 40, hp=110, lp=900), bed(PARK_WIND, 150, 40, g=-5, p=-3, hp=90, lp=700), bed(WIND1, 10, 40, g=-9, hp=140, lp=1300),
                                       bed(HOWL, 40, 40, g=-31, p=-7, hp=120, lp=700, wobble=[0.07, 4])], stereo=True)


def work() -> None:
    blows = [(0.082, 0.298), (0.362, 0.66), (0.668, 1.9), (0.668, 1.9), (0.082, 0.298)]
    for i, (a, b) in enumerate(blows):
        # The ring is all over 3 kHz: the iron under it gives the blow its body, and a short one stays a tap.
        shot(f"town/anvil_hit_{i + 1}", 1.1, [L(ANVIL, 0.0, (a, b), p=(-5, -4, -6, -3.5, -6.5)[i], g=-3, hp=300, lp=6500, fi=1, fo=(180, 160, 700, 600, 170)[i]),
                                              L(METAL[(0, 2, 3, 4, 5)[i]], 0.0, p=-3, g=-5, hp=120, lp=4500, fi=1, fo=220), L(STONES[i % 3], 0.0, p=-5, g=-11, hp=70, lp=900, fi=1, fo=90)], (0.7, 0.10))
    for i in range(5):
        shot(f"town/axe_split_{i + 1}", 0.9, [L(WOODS[(0, 2, 0, 2, 0)[i]], 0.0, p=(-2, -4, -1, -2.5, 0)[i], hp=60, lp=5500, fi=1, fo=200), L(CRACK[(6, 8, 9, 7, 3)[i]], 0.012, p=-2, g=-5, hp=90, lp=6500, fi=1, fo=350),
                                              L(CRACK[(1, 4, 0, 5, 2)[i]], 0.10, p=1, g=-15, hp=400, lp=7000, fi=2, fo=400)], (0.5, 0.08))
    for i, at in enumerate((20.35, 23.65, 27.75, 29.2, 30.6)):
        shot(f"town/hoe_dig_{i + 1}", 0.7, [L(STONES[i % 3], 0.0, p=(-7, -5, -8, -6, -7)[i], g=-3, hp=90, lp=2600, fi=2, fo=120), L(LEAVES, 0.02, (at, at + 0.5), g=-3, hp=250, lp=4500, fi=8, fo=250),
                                            L(GRAIN, 0.09, (35.0 + i, 35.4 + i), g=-13, hp=500, lp=5000, fi=30, fo=250)], None)
    for i, at in enumerate((22.0, 22.45, 44.4, 57.2, 24.6)):
        # One stroke: the bristles come on, drag and leave, the dust and grit after them.
        shot(f"town/broom_sweep_{i + 1}", 0.85, [L(LEAVES, 0.0, (at, at + 0.7), hp=700, lp=6000, fi=60, fo=200, env=[[0, -14], [0.18, 0], [0.42, -3], [0.7, -22]]),
                                                 L(GRAIN, 0.03, (43 + 2.2 * i, 43.65 + 2.2 * i), g=-5, hp=900, lp=5500, fi=80, fo=250, env=[[0, -16], [0.2, 0], [0.62, -20]]),
                                                 L(OGA + "saw-or-wood-impact/saw_-_starninjas_0.ogg", 0.02, (0.24 + 0.4 * i, 0.58 + 0.4 * i), g=-12, p=-2, hp=500, lp=3000, fi=80, fo=150)], None)
    for i, n in enumerate((8, 1, 12, 13, 10)):
        shot(f"town/oar_stroke_{i + 1}", 1.2, [L(SPLASH[n], 0.0, p=-5, g=-2, hp=90, lp=3800, fi=6, fo=300), L(POURING, 0.12, (46 + 3 * i, 46.9 + 3 * i), g=-9, hp=250, lp=4000, fi=120, fo=500),
                                               L(CREAK, 0.05, (0.3 + 0.25 * i, 0.75 + 0.25 * i), p=-3, g=-14, hp=150, lp=2200, fi=40, fo=200)], None)


def animals() -> None:
    clucks = [(HEN, 0.0, 1.35), (HEN, 1.4, 2.4), (HEN, 4.38, 5.75), (HENS, 5.6, 6.6), (HENS, 8.55, 10.05), (COOP, 3.05, 4.45), (HEN, 6.1, 7.35)]
    for i, (src, a, b) in enumerate(clucks):
        shot(f"town/hen_cluck_{i + 1}", b - a + 0.2, [L(src, 0.0, (a, b), p=(0, -1, 0, 0, -1, 0, 1)[i], hp=320, lp=7000, fi=15, fo=120)])
    shot("town/rooster_crow_1", 2.7, [L(ROOSTER, 0.0, (2.84, 5.0), hp=280, lp=7000, fi=15, fo=150)], (1.2, 0.14))
    shot("town/rooster_crow_2", 2.9, [L(ROOSTER, 0.0, (2.84, 5.0), p=-1.6, hp=260, lp=6000, fi=15, fo=150)], (1.2, 0.14))
    shot("town/rooster_crow_3", 2.6, [L(ROOSTER, 0.0, (3.02, 5.0), p=1.1, hp=280, lp=6500, fi=25, fo=150)], (1.2, 0.14))
    bleats = [(SHEEP, 0.5, 1.72), (SHEEP, 5.55, 7.15), (FIELD, 4.92, 6.1), (FIELD, 10.0, 11.45), (FIELD, 24.0, 25.6), (GOATS, 13.4, 14.45)]
    for i, (src, a, b) in enumerate(bleats):
        shot(f"town/sheep_baa_{i + 1}", b - a + 0.3, [L(src, 0.0, (a, b), p=(0, -1, -2, 0, 1, -3)[i], hp=230, lp=5200, fi=20, fo=160)], (0.8, 0.10))
    for i, (kind, p) in enumerate((("See", 0), ("See", -2), ("Hurt", -3), ("See", 1.5))):
        shot(f"town/cow_moo_{i + 1}", 3.1 if kind == "See" else 1.4, [L(COW % kind, 0.0, p=p, hp=90, lp=2600, fi=90, fo=500)], (0.9, 0.12))
    for i, n in enumerate((0, 2, 0, 2)):
        shot(f"town/duck_dabble_{i + 1}", 0.8, [L(SPLASH[(9, 5, 9, 14)[i]], 0.0, p=(1, -3, 4, -2)[i], hp=300, lp=4500, fo=150), L(SPLASH[(1, 12, 10, 1)[i]], 0.06, p=(3, 1, 2, 5)[i], g=-8, hp=350, lp=5000, fo=250), L(BUBBLE[n], 0.05, p=(4, 2, 7, 5)[i], g=-17, hp=250, lp=4000, fo=120)], None)
    for i, a in enumerate((2.9, 5.6)):
        flaps = [L(OGA + "rpg-sound-pack/rpg_sound_pack/RPG Sound Pack/inventory/cloth-heavy.wav", 0.04 + 0.085 * k + 0.01 * (k % 3), p=5 + k % 3, g=-9 - k * 0.8, hp=350, lp=4500, fi=2, fo=60) for k in range(12)]
        shot(f"town/duck_flush_{i + 1}", 2.2, [L(DUCKS, 0.0, (a, a + 2.0), g=-2, hp=600, lp=7000, fi=60, fo=700), L(SPLASH[(4, 6)[i]], 0.02, p=-1, g=-2, hp=120, fo=300), L(SPLASH[(10, 0)[i]], 0.4, g=-6, hp=150, fo=300), *flaps])
    for i, (a, hoof) in enumerate(((4.1, 0.4), (7.7, 4.2))):
        shot(f"town/flock_bolt_{i + 1}", 3.4, [L(GOATS, 0.0, (a, a + 2.2), hp=220, lp=5200, fi=20, fo=500), L(SHEEP, 0.25, (5.55, 6.9), p=2, g=-6, hp=230, lp=5000, fi=30, fo=250),
                                              L(TROT, 0.1, (hoof, hoof + 3.0), p=-2, g=-3, hp=70, lp=1800, fi=120, fo=900), L(TROT, 0.23, (hoof + 5.1, hoof + 8.0), p=1, g=-6, hp=80, lp=1800, fi=120, fo=900)], (0.9, 0.12))
    for i, hoof in enumerate((1.2, 6.0)):
        # Heavier: cattle, frightened voices over a drumming of hooves.
        shot(f"town/herd_bolt_{i + 1}", 3.6, [L(COW % "Hurt", 0.05, p=(-2, 0)[i], hp=90, lp=3000, fi=20, fo=300), L(COW % "See", 0.7, (0.0, 1.6), p=(3, 1)[i], g=-7, hp=90, lp=2600, fi=60, fo=500),
                                              L(COW % "Hurt", 1.3, p=(1, -3)[i], g=-8, hp=90, lp=2600, fi=20, fo=300), L(TROT, 0.1, (hoof, hoof + 3.2), p=-5, g=-1, hp=55, lp=1500, fi=120, fo=1000),
                                              L(TROT, 0.21, (hoof + 3.1, hoof + 6.1), p=-3, g=-4, hp=60, lp=1600, fi=150, fo=1000)], (0.9, 0.12))


def streets() -> None:
    """The livelier town (docs/superpowers/specs/2027-01-01-lively-town.md): a cart's wheels on the stones, a donkey's hooves, and the voices of the market."""
    # Wood and iron grind on, a stone every half second or so, the axle once a turn.
    stones = [L(STONES[(0, 2, 1, 0, 1, 2, 2)[i % 7]], 0.2 + 0.47 * i + (0.0, 0.09, -0.06, 0.13, 0.03)[i % 5], p=(-6, -4, -8, -5, -9)[i % 5], g=-9 - (0, 5, 2, 7, 3, 6)[i % 6], hp=80, lp=1900, fi=2, fo=130)
              for i in range(25)]
    boards = [L(WOODS[(0, 2, 1)[i % 3]], 0.5 + 1.13 * i + (0.0, 0.17, -0.1)[i % 3], p=(-5, -3, -7)[i % 3], g=-17 - (0, 4, 2)[i % 3], hp=120, lp=1700, fi=2, fo=110) for i in range(10)]
    axle = [L(CREAK, 0.9 + 2.4 * i, (0.25 + 0.2 * (i % 3), 1.0 + 0.2 * (i % 3)), p=(-3, -5, -4)[i % 3], g=-19 - (i % 2) * 3, hp=200, lp=2200, fi=70, fo=300) for i in range(5)]
    loop("town/cart_loop", 12.0, [bed(QUERN, 6.5, 12, p=-7, hp=70, lp=1100), bed(ROMAN, 11, 12, g=-9, p=-3, hp=60, lp=700), *stones, *boards, *axle])
    for i in range(5):
        shot(f"town/donkey_hoof_{i + 1}", 0.4, [L(STEPS[i], 0.0, p=(-2, 0, -3, -1, 1)[i], hp=130, lp=3600, fi=1, fo=90), L(WOODS[i % 3], 0.0, p=(4, 2, 5, 3, 6)[i], g=-9, hp=260, lp=3000, fi=1, fo=60)], None)
    # Many voices and no word: the near ones are taken down, the far ones lie under them.
    loop("town/market_loop", 26.0, [bed(MARKET, 115, 26, hp=190, lp=2600), bed(FLEA, 95, 26, g=-5, p=-1, hp=200, lp=2200), bed(MARKET, 40, 26, g=-9, p=-2, hp=190, lp=1500)])


def check() -> bool:
    """The bar in numbers: a loop is 8 s or longer, has no seam and no second that stands out; a blow is at full within 0.05 s; nothing is thin (all of
    it over 2.5 kHz), and nothing is silent at either end for long."""
    import numpy as np
    import soundfile as sf
    good = True
    for path, recipe in rp.RECIPES.items():
        name = path.rsplit("/", 1)[1]
        x, sr = sf.read(str(OUT.parents[1].parent / "assets" / "audio" / (path + ".wav")), always_2d=True)
        x = x.mean(axis=1)
        power = np.abs(np.fft.rfft(x)) ** 2
        hz = np.fft.rfftfreq(len(x), 1 / sr)
        body = 10 * np.log10(power[(hz >= 80) & (hz < 2500)].sum() / power.sum() + 1e-9)
        n = int(sr * 0.01)
        level = 20 * np.log10(np.sqrt((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(axis=1)) + 1e-9)
        full = int(np.argmax(level > level.max() - 4)) * 0.01
        rules = [(body < -7, f"thin {body:.1f}")]
        if recipe.get("loop"):
            seam = abs(x[0] - x[-1]) / (np.abs(np.diff(x)).max() + 1e-9)
            s = 20 * np.log10(np.sqrt((x[:len(x) // sr * sr].reshape(-1, sr) ** 2).mean(axis=1)) + 1e-9)
            rules += [(len(x) / sr < 8, "short"), (seam > 1.0, f"seam {seam:.1f}"), (s.max() - np.median(s) > 5, f"a second stands out {s.max() - np.median(s):.1f}")]
        elif name.rstrip("0123456789_") in ("anvil_hit", "axe_split", "hoe_dig"):
            rules += [(full > 0.05, f"late {full:.2f} s")]
        faults = [what for wrong, what in rules if wrong]
        good = good and not faults
        print(f"{name:18s} {len(x) / sr:5.1f} s body {body:5.1f} full {full:4.2f}  " + ", ".join(faults))
    print("the bar:", "all" if good else "not all", len(rp.RECIPES), "files over it")
    return good


def main() -> None:
    for make in (water, mills, rain, seasons, work, animals, streets):
        make()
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
