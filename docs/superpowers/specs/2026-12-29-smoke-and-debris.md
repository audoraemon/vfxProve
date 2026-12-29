# Smoke, dust and debris

The first of the eight improvements the user chose on 2026-12-29. Every puff of smoke or dust in the game was three plain discs, and every flying piece a
dark five-cornered pebble. Now they are drawn from one baked sheet. Drawing only: nothing about how many there are, where they fly or how long they live
has changed, and no die is thrown more or less, so recorded missions stay the same.

## The sheet (`tools/dev/fx_sheets/puffs.py`, `PuffArt`)

- **Billows** of round lobes, lit from the upper left, ragged at the edge, in 22 sizes and four shapes. As one ages it frays, breaks open and ends as wisps.
- **Flames**: tongues that are hot in the middle and redder at the edge. A ramp of fire's colours is drawn as flames by itself (`PixelParticles._burns()`).
- **Pieces**: stones, beams, tiles and shards of ice, in seven sizes and eight turns. They turn as they fly and lie still where they land.
- All of it is near grey; the particle's own colour tints it.

## A cloud is one mass (`PixelParticles._draw_cloud()`)

First the bodies of all its puffs are drawn, then all their lit sides over them. So neighbours join, and only the cloud's far side is in the shade. Where a
fire burns under fresh smoke, its glow comes last. Smoke and dust that has risen drifts with the wind, the way the chimneys' plumes lean.

## What breaks shows (`Breakage`)

- A house throws tiles of its own roof, beams and plaster; a tower its own stones; a stall or a tree wood. `tools/dev/fx_sheets/breakage.py` reads the
  roofs' colours off the buildings' pictures; run it again when a set's art changes.
- Dust is pale lime from walls, brown from wood and fields, and soot from what burned.

## Off, and cost

`--puffs=off` draws the discs and pebbles again (in the new colours). A cloud or a shower of stones is one draw call; before, each stone took three.
