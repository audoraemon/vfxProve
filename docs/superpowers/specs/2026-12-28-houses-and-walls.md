# Houses and town walls (2026-12-28)

The user asked for the next step toward a more natural look and chose eight things, in four batches, each shown before it lands:

1. Houses that differ, and the town walls (this note).
2. Natural trees, and softer outlines.
3. Aldermere's waterfall and cliff, its fields and meadow, and the market.
4. Living air: cloud shadows, softer chimney smoke, falling leaves, light rain.

## What changed

The town's houses share a few painted pictures, so whole rows were one house copied down to its moss. `BuildingCoat`
(`src/environment/art/building_coat.gd`) now gives each house a coat, worked out in the building shader
(`building_coat.gdshaderinc`) from the picture's own pixels:

- **Roof:** seven colours for red tiles and seven for blue slates, a few new and dark tiles along the painted rows, and moss on some,
  mostly along the eave.
- **Walls:** five plaster shades, painted shutters beside the windows, damp at the foot.
- **Town walls and towers:** odd stones on the painted courses, rain lines from the battlements, damp, and ivy in a few places. The
  pattern runs on from one piece of wall to the next.
- **Window boxes** (`SmallProps.draw_window_box()`) lean with their wall and hold leaves and flowers instead of a flat brown bar.

## Rules

- DAY and NIGHT only. `--coats=off` shows the houses without.
- A coat comes from where the house stands. No dice are thrown and nothing in the game reads it.
- The colours step 2 across and 3 along through seven, so houses up to two steps apart never share a roof colour.
- Roof and wall are told apart by the face maps of the real light (`tools/dev/face_maps.py`). A new house set needs a face map, then its
  name in `BuildingCoat.HOUSES`. The Capital's tenement, hut and farmhouse have no usable roof in theirs and keep their painted look.
- Ruins and the fall have another shape than the map, so there the tiles' colour alone decides.

Measured by day at the streets view: 6.3 and 6.5 ms a frame with coats, 6.6 and 7.0 ms without, 341 draw calls both ways.
