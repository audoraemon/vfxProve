# Waterfall, fields and market (2026-12-28)

Batch 3 of the eight steps toward a more natural look (`2026-12-28-houses-and-walls.md` has the list). Looks only: no rule, no walkable
ground and no dice changed.

## The river's source (DAY and NIGHT)

The west branch began at a row of round boulders with striped water between them, and a tree grew out of the fall.

- `TownFall` (`town_fall.gd`, `town_fall.gdshader`), a child of `TownWater`: two polygons, two draw calls.
- The cliff is a painted strip, `assets/town/cliff.png` (`tools/dev/small_decor/make_cliff.py`): cracked beds of rock, moss on the ledges,
  grass over the lip, boulders at the foot. It leans along the ground line and sinks into the east bank. Its image swims in the water.
- The spring breaks out of a cave, falls in two steps past two teeth of rock, and boils in a pool with foam, rings, drops and mist.
- Trees and plants painted on the face step back from the edge (`TownFall.stand_back()`): pictures only, the count stays the same.
- `--fall=off` keeps the old one. A city with no west branch (the Capital) has neither.

## Fields

`tools/dev/small_decor/make_fields.py` repaints the four field sets inside their old fence and outline: uneven furrows, cabbage, kale,
lettuce and carrots of many sizes with gaps and weeds, and wheat of uneven height with wheel tracks, laid patches, poppies and
cornflowers. The wheat's four idle frames are a wave of wind that crosses the field. These are the sets' own pictures, so every look has
them. The ruins did not change.

## Meadow (DAY and NIGHT)

- `MeadowDetail` paints haycocks and stooks by the fields and barns, lines of molehills and drifts of wild flowers into the floor when the
  town is built (`assets/town/meadow.png`, `make_meadow.py`). Placed by its own hash, only on open meadow. `--meadow=off` has none.
- `GroundSkin` treads a path from each field's gate and each barn's door to the nearest road, never through a crop.

## Market (DAY and NIGHT)

The stalls' awnings were the brightest thing in the town. They wear a third kind of `BuildingCoat`: four sorts of undyed linen, plant-dyed
red, blue and yellow gone pale by a different amount at each stall, folds down the slope, old stains, and shade on the goods under the
cloth. A stall's fruit no longer counts as a lamp at night; its lantern still does. `--coats=off` has none.

## Cost

Measured by day, by turns, all of it on and off (the houses' coats included), median frame: market 6.09 and 6.09 ms on, 5.60 and 6.04 off;
waterfall 4.18 and 4.14 ms on, 3.68 and 4.16 off. The difference is no larger than between two runs of the same; one draw call more.
