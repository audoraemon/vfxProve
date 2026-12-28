# Lived-in homes

One batch of the scene work the user chose on 2026-12-29 (after `2026-12-29-streets-and-props.md`; built together with `2026-12-29-capital-house-rows.md`).

## Why

The fenced plot beside a house was one picture, a flower garden, repeated beside most houses of both towns. Nothing in front of a door told that
somebody lives there.

## Yards (`HouseYards`)

Each plot is now one of five yards: flowers as before, vegetable beds (cabbages, leeks or carrots), hens with their coop, washing day, or firewood
with its chopping block. A plot takes the yard its neighbours have least. The hens peck and look about (four frames); they are drawn live, the
other yards lie in the baked floor like the gardens did.

`tools/dev/make_yards.py` draws them by hand-set pixels in the garden's own timber; no art was generated.

## The way to the door

The trodden ways of the streets batch all led to a house's left wall, but a cottage has its door, with its stone step, painted in the wall on the
right, and a house on a plot deeper than wide is drawn mirrored, which moves its door to the other wall. A way now begins at the painted door
(`CityDef.side_doors()`); where a neighbour stands too near that wall it begins at the front as before. No step is drawn into the ground: the
pictures have their own.

## What stays

The plots are the gardens' own: the same places, the same fences, the same ground nobody walks on. No house moves, no dice are thrown, and the
CURRENT look has its flower gardens.

## Switch

`--yards=off` has only flower gardens.
