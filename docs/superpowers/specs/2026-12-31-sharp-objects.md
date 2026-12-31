# Every painted thing sharp (2026-12-31)

**Asked:** "analyze every object in the scene that's look blurry and try make them sharper as much as possible like others".

## What was blurry, and why

The world is painted at one pixel a texel and shown 2.5 to 3 times as large. Until now the world's viewport smoothed every picture on the way
(`WorldView`, linear by default); people and animals opted out, buildings and the ground drew their own sharp pixels. Everything nobody had thought of
stayed smeared. Measured by freezing the town and switching one kind of thing at a time to hard pixels (11 places, day and night):

- props: barrels, crates, carts, benches, wells' and fountains' water, lamps, logs, stalls' goods, bunting, boats;
- trees, bushes, reeds and flowers, near and far;
- torches and fire bowls on walls, people at their doors, washing lines, what is left after a fire;
- fire, smoke puffs, sparks, cracks and the powers' own figures (dragon, golem, serpent, hands);
- on the battlefield: banners, engines' parts, bridges, stones in the air, works.

Eighteen older leafy trees and firs were also soft in their own painting: greens that ran into each other.

## What was done

- The world's default is now **nearest**: whatever is painted is drawn in whole hard pixels, new things included.
- Still things keep pixels of one size: buildings, the ground, props, plants, trees and boats draw through `PixelAa` (every texel flat, one blended
  screen pixel at its edge), so nothing shimmers while the camera moves. `wind.gdshader` does it for what sways.
- Soft on purpose, and listed in `test_world_view.gd` (`_soft`): pools of light, the Cube's mist, sky and glows, words written on the world. Light,
  shadow, mist, rain and smoke haze are drawn by shaders and were never pictures.
- `tools/dev/sharpen_leaves.py`: clear leaves on the eighteen old trees; outline, trunk and foot as painted. Their autumn pictures follow
  (`make_season_trees.py --autumn`); their bare winter branches are untouched.

## Rules for new work

- A painted thing needs nothing: it is sharp. If it stands still and is large, give it `PixelAa.material()` and call `PixelAa.blend()`.
- A shader that reads its picture through `pixel_aa.gdshaderinc` needs `PixelAa.blend()` on its node.
- Something soft on purpose sets linear itself and goes into the test's list.

## Checked

- The same dealt town before and after (day, night, autumn, winter), the battlefield and its engines, and 73 powers: sharper, nothing worse. The Cube by
  eye in the new version.
- A slow pan of a frozen town: what is left between two frames is 0.54 of the picture's own sharpness, before and after (no added shimmer).
- Draw calls unchanged (market about 1180, wide view about 1560). Frame time within the noise between two runs (about 1 ms); a smaller cost would
  not show in that test.
