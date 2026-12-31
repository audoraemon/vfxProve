# The living town's sound (2027-01-01)

**Why.** The play test of the real power sounds passed ("They're all good. What next that you suggest we improve the sound to be more realistic?"), and the
user chose the first of three suggestions: "Ok let's start with the living town." Until now the calm town had two beds, birds, dogs, cats, children and
muffled voices; its river, waterfall, fountains, mills, workers, boats and farm animals moved in silence.

**What it must do.** Everything that runs, turns, works or grazes in the picture is heard from where it is: louder as the camera comes near, muffled far
off, quiet when the town is afraid. Sound only: no rule, no person and no power reads it. What must not happen: a wall of noise, a sound the eye cannot
find, thin or buzzing sounds, and the soldiers' march (removed at the user's word).

## Approaches

1. **One more bed** that mixes river, hens and hammers. Cheap, but it sounds the same everywhere, which is what the town has already.
2. **A sound in each thing's own script** (the boat, the herd, the person). Exact, but eight files would each need the same rules for distance, panic,
   season, pause and headless runs.
3. **One listener for the whole town** (chosen): `TownSounds`, a look node beside `HouseSounds`, reads what the others already draw. One place for the
   rules, nothing in the way of the town's own code.

## The sounds

| Kind | Cues | From where | When |
|---|---|---|---|
| Water and mills (`LOOPS`) | `river_loop`, `fall_loop`, `fountain_loop`, `quay_loop`, `watermill_loop`, `windmill_loop` | the nearest point of the water; the thing itself | always; a broken fountain or mill is still |
| Rain (`LOOPS`) | `rain_river`, `rain_roof` | the river; the two nearest roofs | as hard as it rains (`TownAir.falling`), over the old rain bed |
| Work (`WORK`) | `anvil_hit`, `axe_split`, `hoe_dig`, `broom_sweep` | the one at work | at the frame the tool strikes |
| Boats | `oar_stroke` | the boat | each time the oars or the pole go in |
| Animals (`CALLS`) | `hen_cluck`, `rooster_crow`, `sheep_baa`, `cow_moo` | the nearest, one of three at random | every few seconds by day; the cock every 7-19 s at dawn |
| Ducks | `duck_dabble`, `duck_flush` | the duck | a head goes under; the flock takes off |
| Fright | `herd_bolt`, `flock_bolt` | the cattle, the sheep | once, as they bolt |
| The year (`Ambience`) | `amb_autumn`, `amb_winter` | everywhere | leaves in autumn; a low soft wind over the snow, with the day's birds and the night's crickets down to 0.4 and few bird calls |

- **Blows are counted, not watched.** A person's frame number counts on without end and wraps only where it is drawn, so `blows_of()` works out how many
  blows the shown move has had; one more than at the last look is a blow. Nothing is missed on a slow machine. One who works
  on and on grows softer, 0.35 dB a blow down to 6: the ear gets used to them.
- **Distance.** Sfx's three buses by the share of the screen, as every other sound, and `zoom_db()`: -4 to +3 dB for how near the camera is.
- **Snow.** Things sound as from 1.45 times as far, and 2 dB softer.
- **Fear.** `hush()` takes the water and the mills to 0.45 in a full panic, 0.6 under the darkest mood and 0.6 in the aftermath, never to nothing: the river
  over a ruined town is the point. Animals are silent then (`calm()`); workers stop by themselves.
- **Off.** FLOW, `--capture` and headless runs are silent, as for the house sounds; `--town-sound=off` is the town as it was, seasons too.

## The recordings

All CC0 or public domain, downloaded with the user's leave (2027-01-01) from OpenGameArt and Wikimedia Commons; `assets/audio/CREDITS.md` lists each one.
`tools/audio/living_town.py` writes the recipes and holds the bar they are checked against (`--check`): loops of 8 s or more without a seam or a second
that stands out, blows at full within 0.05 s, nothing thin. No free recording of a duck's quack was found, so ducks are heard by the water they move.

## Checks

`tests/test_town_sounds.gd` (what is heard where, blow for blow, frights, rain, seasons, silence when off), `test_sfx_catalog`, `test_ambience`,
`test_house_sounds`, `test_audio_mix`; an old and new page for the user before anything lands.
