# Landmarks redrawn (visual direction, batch 2)

The user chose "Landmarks redrawn" on 2026-12-28 as the second batch after "Sun and shade by day" and "People stand out at night".

## Why

The Citadel, the wall towers, the gate and the town walls were the oldest art in the town: flat brick textures with black outlines, a painted
orange glow on the tower tops, and light from no clear side. Next to the relit cathedral, the painted houses and the new ground they looked
like cardboard boxes.

## What

- Every one of these sets is modelled in small stone blocks (32 to a ground unit, one to a pixel of height) and drawn from the model in the
  game's angle: `tools/dev/landmarks`. The light comes from the upper left, the shadows are cast by the stones themselves, corners are darker,
  courses and stones differ in size, moss and rain streaks follow the shape.
- Real depth: corbels under the parapets, merlons with thickness, buttresses, sloped feet, arched doorways and windows cut into the wall.
- The Citadel keeps its pale stone and the town its warmer, darker stone. Both have fewer than 60 colours to a set, and a dark outline.
- All states come from the same model: intact, damaged (lumps out of the stone, cracks, soot, fallen blocks), ruins (stumps of the walls round
  a heap) and the Citadel's fall in nine frames.
- Kept from the old art: fires, flags, banners, the gate's wooden doors, the bushes at the wall's foot.
- The face maps for the sun and the lamps come from the model too, so they are exact.

## What does not change

Sizes, anchors, footprints, the heights rules read, collision, and the doors where the wall walk meets a tower. Only the pictures, the
places of the painted fires and the height of the lit decks (`TownRelief.PAINTED`, `DECKS`) are new. The battlefield of the Crusade War has
its own atlas and keeps its look.

## How to change a landmark

Edit its model in `tools/dev/landmarks/landmarks.py`, run it with the set's name (`--to=<folder>` writes somewhere else for a look first), then
import. `tests/test_landmarks.gd` checks frames, anchors, fires, face maps and that the wall's strip repeats.
