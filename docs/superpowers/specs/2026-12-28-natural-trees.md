# Natural trees and softer outlines (2026-12-28)

Batch 2 of the eight steps toward a more natural look (`2026-12-28-houses-and-walls.md` has the list).

## Trees

The town and the forest had eight standing tree pictures and ten flat ones, all full round crowns in one loud green.

- `tools/dev/small_decor/make_trees.py` grows new ones: a trunk with roots, a bough to each clump of the crown, and every clump a pile of
  leaf sprays lit from the upper left. Kinds: old oak, elm, birch, apple, spruce, fir, and two autumn trees.
- 9 standing sets (`tree_6..10`, `oak_4..7`: still, damaged, felled, and four wind frames) and 12 flat ones (`forest_oak_4..7`,
  `forest_pine_3..4`, `town_oak_4..7`, `town_pine_3..4`: still and stump). They are picked from a tree's seed like the old ones, so no
  tree moved and no rule changed; many trees did take another picture.
- Autumn trees are few: one of ten standing trees, one of seven forest and town oaks, none of the small street oaks.
- The old trees and the bushes keep their shapes in calmer greens, nearer the new ground's. The tool reads them from the commit before
  the change, so it can run again without calming them twice.
- A new standing set needs its surface map: `tools/dev/face_maps.py <name>`.

## Outlines

The sun and moon rim (`rim_amt` in `structure_sprite.gdshader`) pulled the painted dark outline itself up to a pale cream, which read as the
edge of a sticker. The outline now stays as painted. The pixel inside it takes a little of the light in its own colour, fading to nothing
at the ground. Mission targets keep their own marked outline: that is another part of the shader and did not change.

Measured by day at the wide view (the most trees on screen), by turns: 130 and 128 fps with the houses and trees, 131 and 131 without.
