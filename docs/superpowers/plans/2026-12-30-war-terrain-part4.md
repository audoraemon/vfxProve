# The War Field as real land, part 4: light, shadows and air

> **For agentic workers:** one builder does all tasks in order in this session; a fresh reviewer reads the finished part.

**Goal:** one light over the whole field: the shadows of clouds drift over it, and at night its fires light the ground, the bridge and the wall, and streak
on the river.

**Architecture:** nothing new is drawn over the picture. `WarAir` hands numbers to shaders that run anyway: the towns' colour grade already draws the
clouds' shadows, the light map already lights what lies round a fire, and the river's own shader draws the fires' images.

**Spec:** `docs/superpowers/specs/2026-12-29-kak-war-terrain-design.md`, "The look", "Speed" and "Proof".

## Constraints

- Looks only. No rain, evening or dawn from the towns' weather. `--terrain=old` keeps its light; `--air=off` takes the clouds' shadows away.
- The men stand out as much as before, by day and by night. The ground under the armies has fewer colours and less contrast than the meadow.
- At most 10 % slower than the old field over the whole battle. If it is slower, the clouds' shadows go first, then the streaks.

## Tasks

1. **Clouds.** `WarAir`: the grade's `cloud` and `cloud_drift`, on the towns' wind, about half as dark as over a town (the men must stand out in them); one town always has the same sky.
2. **Fires on the bridge.** `war_bridge.py` paints an iron basket; one stands on each end post (`WarStoneBridge.POSTS`), its flame in `WarFire`.
3. **Firelight.** `WarFieldCity.look_lights()`: wider, stronger pools round camp fires, torches, burning farms, the bridge and the wall. The light map's light
   is taken off the open water (`TownPools.damp()`), where `war_river.gdshader` draws the fires' glitter on the ripples, and a fire's image as a broken
   streak where it falls on open water (the south-west post's; the other three fall on the deck or the bank). A fire goes out with the gate, or when the
   ground opens under its post, and the river's fires fade with the dawn (`WarAir`).
4. **Calm ground.** Measured on the ground's own picture (`field_shots.gd --floor`): colours and contrast in the lane against the meadow.
5. **Tests** (`tests/test_war_land.gd`): every fire stands on its post; the damped water lies between the banks and off the deck; the clouds drift.
6. **Proof:** field tests, photographs by day and night, contrast, build time, speed by day and night, a fresh review; all 114 crusade references, the
   258-battle gate, GitHub; then the user's yes, the play test and the landing.
