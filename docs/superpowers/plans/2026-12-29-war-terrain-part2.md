# The War Field as real land, part 2: the high land, the terraces and the woods

> **For agentic workers:** one builder does all tasks in order in this session; a fresh reviewer reads the finished part.

**Goal:** past the battlefield the land rises in steps (walled terraces, rock faces, a river that falls three times, a windmill), and the woods are
deep, without one new solid and without hiding a fight.

**Architecture:** everything past the map's north and west edge is painted once into the ground's texture, so it costs nothing in a battle: the land
shader draws raised ground by looking down the screen for the ground that stands in front (`WarHighLand`), and the trees on it are stamped into
the same texture (`WarCountry`). Only what stands in front of men, or among them, is a sprite in the battle: the deep wood, the grove, the south woods.

**Spec:** `docs/superpowers/specs/2026-12-29-kak-war-terrain-design.md`; part 1's findings at the end of its plan narrow it: no new solid at all.

## Constraints

- `WarField`, its blockers and every rule stay. Nothing random is drawn: placing is by hashes of the place.
- Ground inside the map (and 0.3 units past it) is never raised.
- `--terrain=old` still gives the old field to the pixel.
- The men hidden by standing pieces (man-seconds of the 116 counted battles, by the pictures' own pixels) are no more than on the old field.
- No PixelLab. Trees are grown by the towns' own maker, rock is the towns' cliff.

## Tasks

1. **Trees.** `tools/dev/small_decor/make_war_trees.py` grows the field's trees with `make_trees.py`'s kinds, more shapes and sizes (giants for the deep
   wood, young ones for its rims, apples for the orchard) into `assets/pixellab/warfield/trees/`; `make_cliff.py` paints a taller strip for the
   ridge. The atlas takes them in under the sprites it has.
2. **`WarHighLand`** (`src/game/war/war_high_land.gd`): five steps, each a front line (y for every x) and a height in px: two walled terraces west of the
   river (x -29 to -14.6, 17 px each), three rock faces along the whole north. `high(g)`, `texture()`, the falls' places. Tests: level inside the
   map, higher to the north everywhere, the river's bed cut through every step.
3. **The land shader** draws it: tops with their own ground, dry stone or rock faces lit by the way they face, shade at their feet, scree; the
   zone map gives the terraces wheat, plough land and orchard grass.
4. **The river above:** the same water on each step, and `WarFall`, one node for the three falls.
5. **`WarCountry`** (`src/game/war/war_country.gd`): the trees and stones of the high land, the west and the south, the deep wood with its low north and
   west rims, the grove; cast shadows of all that stands, painted into the ground. Tests: nothing stands on the map but in the wood, in the
   river, on a crop or on a cliff's lip; the rims are low; the grove is open.
6. **Proof:** field tests, photographs by day and night old against new, the count of hidden men, contrast, the whole battle's frame rate, a fresh
   review. Then the user's yes.
