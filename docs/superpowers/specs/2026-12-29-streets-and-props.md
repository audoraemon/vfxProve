# Real streets, and props in order

Second batch of the scene work the user chose on 2026-12-29 (the first: `2026-12-29-living-animals-and-dawn-mist.md`).

## Why

The town has straight streets between ten quarters, but nothing showed them: cobbles faded into grass and earth in ragged patches, small bushes
stood everywhere at even distances, also at the kerb, and lamps of three designs stood in yards as well as in streets.

## Streets (`GroundSkin.streets()`)

Drawn into the ground when the town is built, so they cost nothing afterwards. No building, no wall and no walking rule moves.

- **Kerb**: long pale stones along every edge of the paving. On the far side of a street its face is in shade, on the near side its top is lit.
- **Gutter**: a darker course of flat stones inside the kerb of a street, wet here and there. The squares have a kerb and no gutter.
- **Ruts**: two wheel tracks along every street, where the stones are ground smooth and dusty. They run through the market too.
- **Ways to the doors**: every house has a trodden way from its door to the street. It goes round the house's corner where the street lies behind,
  and never through another house. A house deep in its quarter joins its neighbour's way. In the Capital the shops and each of the three doors of a
  row house have one too (`City.more_doors()`): 75 doors in Aldermere, 151 in the Capital.
- The streets are kept in repair: fewer stones are missing there than on the ground beside the walls.

## Props

- **Lamps** line the streets at even distances on both sides, by day as at night. None stands in a yard, and no two stand nearer than
  1.5 units (`LAMP_APART`).
- **One lamp design** in the whole town: wood in Aldermere, iron in the Capital (`tools/dev/make_street_lamp.py` draws both). By day its glass
  shows the sky and it casts no light; it burns in the evening, at dawn and at night,
  with a warmer flame at night. The small lanterns at the doors take the town's colour, wood or iron.
- **Firewood** stands where those lamps were.
- **No bush or flower on paving**: the stalls, the taverns and the halls have barrels and crates instead.
- **Shrubs** grow by a wall, by a garden or in a thicket. None grows at a kerb or on the way to a door.

Every prop keeps its place and its seed, only its kind changes; the places people walk round (`TownLayout.street_props()`) are untouched.

## Switch

`--streets=off` shows the town as it was. The plain CURRENT look never has them.
