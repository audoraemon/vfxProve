# Town objects (2026-12-28)

The user asked what else in the town could look better, and chose all four suggestions. The objects below fell behind the
buildings, people and ground. Only their look changed: nothing moved, no rule reads any of it.

1. **Plain shapes.** Street lamps, house lanterns, the guards' rope, washing lines and loose stones were flat shapes drawn in
   code. `SmallProps` (`src/environment/art/small_props.gd`) draws them with a dark outline and light from the upper left. The
   lanterns' lit glass keeps its size, so the night's light is the same. Stones keep their shapes (a test pins their random order).
2. **Repeated props.** More pictures for barrels (apples, water, pears), crates (cabbages, sacks) and bushes (berries, blossom),
   rounder shrubs, weathered benches, and practice dummies in the Capital's drill yard instead of farm scarecrows.
3. **Reeds.** Six loose clumps of different heights with uneven feet, one of them low grass that reads as a gap, in place of two
   with roots cut off flat.
4. **Cathedral.** Pale limestone in place of orange brick, chosen by the user over grey castle stone and honey sandstone.

Props come from `tools/dev/small_decor/make_props.py`, the cathedral from `tools/dev/small_decor/stone_cathedral.py`. Both draw
from the approved art with fixed rules, no generator, and a second run changes nothing. A new `<base>_<n>` set in
`assets/pixellab/decor/manifest.json` is used on its own: a piece picks its picture by its seed.

Not done: benches and barrels stand where they stood. Grouping them changes where people can walk; the user chose to land without.
