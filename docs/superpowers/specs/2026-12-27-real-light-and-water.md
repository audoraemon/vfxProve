# Real light and water

The user asked for a more realistic look that keeps the pixel art (2026-12-27) and chose, after a test at the main gate, to have
light and water that behave like real ones. No art is redrawn. Everything here is drawing only: no rule, no random number and no
saved value reads it.

## What the player sees

- **NIGHT, light with a direction.** A wall turned to a lamp glows; its neighbour round the corner stays in the moonlight. The fires
  painted into the art (the gate's torches, the towers' braziers, the smithy, the barracks) and the bridge's torches light the
  stones round them. A lamp that is knocked down, a house that goes dark and a power that dims the lights change it at once.
- **DAY and NIGHT, living water.** Rivers and the harbour have pale banks and deep middles, slow sky, ripples and foam. What stands
  by the bank, the boats and the bridges show upside down in it. At night the lamps lay broken streaks on it.
- **DAY and NIGHT, powers and fires.** Lightning, dragonfire and every other power's light falls on the walls that face it, stone by
  stone. A building in flames lights its own front, its neighbours and, at night, the street.
- **The mist** thins out toward the water instead of ending in a straight edge.

## How it works

| Part | File |
|---|---|
| Which way each pixel of a building faces | `assets/pixellab/faces/<set>.png`, made by `tools/dev/face_maps.py` |
| The lamps' light on each building, kept in one atlas | `src/game/town/town_relief.gd`, `relief_bake.gdshader` |
| That light laid into NIGHT's light map | `town_pools.gd`, `relief_light.gdshader` |
| Powers' and burning buildings' light on the walls | `town_power_light.gd`, `structure_sprite.gdshader` (`power_light`, `facing_at`) |
| Where a texel of a building lies in space (both lights use it) | `face_light.gdshaderinc` |
| The water, its images and streaks | `town_water.gd`, `town_water.gdshader`, `town_reflect.gdshader` |
| The mist at the banks | `town_mist.gd`, `town_mist.gdshader` |

A lamp is a pool of `TownPools` (the same index). When its strength changes, only the buildings it reaches are worked out again.

The light map is drawn only when the view or a light changes (`TownPools.touch()`), not every frame: with a still camera the new night
costs no more than the old one (2026-12-27, three runs by turns; about 6% beside burning houses). While the camera moves it is drawn
every frame, about 5 to 16% slower than the old light, the most when zoomed out.

## Rules for new work

1. **A new building set needs a face map.** Run `python tools/dev/face_maps.py <set>` and import; `tests/test_real_light.gd` fails
   without it. A round thing (a tree, a tent, a well) goes into `ROUND`; a building with a flat top goes into `TOPS`.
2. **A fire painted into a building's art** goes into `TownRelief.PAINTED`, or it lights nothing.
3. **A light on a flat roof or a deck** needs the deck's height in `TownRelief.DECKS`.
4. **Shadows and lamplight on water** are weakened (`town_silhouette.gdshader` `ON_WATER`, `TownPools.damp()`): water shows the lamp as a
   streak, not as a yellow patch.
5. A power needs nothing: any light it registers in `LightField` reaches the walls.
6. **Anything new drawn into the light map** calls `TownPools.touch()` when it changes, or the change is not seen until the camera moves.
7. `-- --real-light=off` starts the game with the old light and water, to compare.

## Limits

- What is built during a night (the law's works, barricades) takes the ground's light, as before: it has no place in the atlas.
- The drawn art (F7) keeps the old light and the floor's flat water.
- The war's field and the Cube have their own ground and are unchanged.
