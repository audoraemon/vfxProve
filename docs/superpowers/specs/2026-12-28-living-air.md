# Living air (natural look, batch 4)

The user's wish (2026-12-27): more realistic, still pixel art. Batch 4 of the natural look: the air moves. DAY and NIGHT only, looks only:
no rule, no person and no power reads the weather.

## What there is

- **Cloud shadows.** Broad soft shapes drift over the town from the upper left, about a quarter of it covered at a time. Drawn by the colour
  grade (`town_grade.gdshader`, `cloud_at()`) before the lamps' light, so what a lamp lights at night stays lit. `TownAir` keeps the drift.
- **Chimney smoke.** The white squares gave way to one soft plume a chimney (`chimney_plume.gdshader`): narrow at the chimney, bending with
  the wind, breaking up. The plume still tells House Life's level (`ChimneySmoke.PLUME_OF`): an empty house has none, a full one the
  thickest. It swells and dies down over seconds. One still quad a chimney, drawn anew only when a house's smoke changes.
- **Falling leaves.** Four from each autumn tree, one from every second green one, fewer than 800 in a town, in two draw calls (in the air, and
  lying on the ground under everything that stands). The graphics card moves them. A tree that comes down sheds no more.
- **Light rain.** The first comes 50 to 200 s into a town's life, then one every 4 to 8 minutes, about four in ten of them skipped; each lasts
  45 to 80 s. The sky dulls first (sunbeams and cast shadows fade), then streaks and small splashes, the stones darken, puddles gather on the
  paving and the roads, and they dry in about a minute. `town_wet.gdshader`, one sheet over the ground, hidden while it is dry.
- **Its sound.** One loop of 28 s, `amb_rain`, made drop by drop from noise and oscillators (`tools/audio/procedural/ambience/amb_rain.py`, no
  recording): a fine patter, nearer drops, now and then one in a puddle, a soft wash behind. `Ambience` plays it as loud as it rains
  (`TownAir.falling`), under the town's bed at its loudest (-30 LUFS), lower in a panic; the birds keep quiet meanwhile.

## Rules it keeps

- Its own dice (`TownAir._rng`), never the game's: a run with a seed plays out the same.
- Rain never falls on a burning town: it would promise to put the fire out. A rain that is falling leaves within seconds.
- Everything runs on the idle clock, so it stands still while the game is paused.
- None in the Cube and on the war's field (pockets have skies of their own), none in CURRENT.

## Switches

`--air=off` (all of it, and the old smoke), `--rain=on` (at once, does not stop), `--rain=quick` (the weather seven times as fast),
`--rain=off`. For pictures: `tools/dev/real_light/shots.gd`, `--hearths=1` (everyone at home, every chimney smokes), views `woods`, `glade`.

## Measured

Day, 1920x1080, by turns, median: market 5.54 and 5.83 ms without, 5.67 and 5.63 ms in the rain; the wide view 7.76 and 6.88 ms without, 7.07
and 7.03 ms with the air, 6.96 and 7.13 ms in the rain. No difference beyond that between two runs of the same. Test: `tests/test_town_air.gd`.
