# Homes in use

Four improvements the user chose on 2026-12-29, after the scene work (`2026-12-29-lived-in-homes.md`): homes in use, calm loud colours, destruction that
leaves marks, and trees that frame homes. All of it is drawing only: no building moves, no way or spot of the rules changes, no die of the town is thrown.

## People use the painted door (`HouseDoors`)

The rules have every house's door in the middle of its front wall. 43 of Aldermere's 75 houses and 119 of the Capital's 151 have it painted in the other
wall (`CityDef.side_doors()`). The door that opens, with its light at night, is now the painted one. Whoever comes out is drawn from it, round the corner,
to where the rules have them; whoever goes in is hidden at once by the rules and walks to the door as a figure of their own, and is gone in it.

## Work in the yards and before the door (`HouseChores`)

One who is at home, with nothing to do and 13 seconds or more still to stay, and who has a yard beside them, goes into it: tends the flowers or the beds,
feeds the hens, hangs the washing, splits wood. By day anyone at home may also sweep before their painted door, five at once in the whole town, where
nothing and nobody stands. By night only the hens and the wood. The axe and the broom are drawn in their hands. One at a time in each yard.

They work only in plain sight, for most yards lie partly behind the next house: at a spot, no more than one of seven points of the body may lie behind a
house or a tree. This is measured from the pictures themselves (`house_shapes.json` and `tree_shapes.json`, both written by
`tools/dev/small_decor/tree_shapes.py`), turned round where a house is drawn mirrored. A new building set needs that script run again; without a row it
counts as its outline. Spots where no place in the drawing order would be right are left out too. In Aldermere 12 yards and 42 doorsteps remain.

They are borrowed from the town's talk as those who grieve are, never drawn more than 1.3 units from their true place, and a power that picks people counts
them there. Whoever has just come home and may still go in to rest does not begin (`RoutineManager.may_go_in()`, which only reads). A fright, an order, a
talk of the mission, a spoilt yard, or a house that burns or falls ends the work at once.

## Destruction leaves marks (`HouseMarks`)

A house that burns down leaves soot and charred pieces on the ground past its ruin and burns the yard beside it; one that is struck down leaves dust,
stones, beams and tiles, and the yard is trampled. Nothing lies on water. A house that burns fiercely for 4 seconds chars its yard while it still stands. A power that strikes a yard spoils it too
(20 damage of fire, 30 of force; frost does nothing). The marks stay for the night; a house that rises again takes its own away.

The pictures are drawn by hand-set pixels (`tools/dev/small_decor/spoilt_yards.py`), all in one sheet and one canvas item over the floor and its shadows. A spoilt yard is
laid over the whole one the floor was painted with, so it covers every pixel of that. Hens and washing are drawn by nodes, which are hidden.

## Trees that frame homes (`HomeView`)

A tree that covers more than 0.18 of the doors and yards behind it is looked at. The small trees behind the houses, which have no rules, move along the
wall they grow by or become the other kind; where nothing helps, a bush. The town's own trees keep their spot and their height for the rules and wear
another of their kind's pictures (ten for the greens, seven between the houses), a birch or a high crown.

## Calm colours

The cathedral's glass was screen blue and lemon, the fountain neon cyan. `tools/dev/small_decor/calm_colours.py` lays both into the town's palette: slate
blue, wine and old gold; the river's grey green.

## Switches

`--homes=off`, `--chores=off`, `--marks=off`, `--trees=old`.
