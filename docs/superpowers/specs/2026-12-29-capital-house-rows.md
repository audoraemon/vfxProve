# The Capital's house rows

One batch of the scene work the user chose on 2026-12-29 (`2026-12-29-streets-and-props.md` came before it).

## Why

The Capital's rows are one painted house set down side by side: eight townhouses in the noble quarter, six cottage rows in the new town, pairs and
threes of shops. The coats of 2026-12-28 vary their tiles and plaster a little, but the outline of every house in a row stayed the same.

## What

Each painted house has other fronts, made from its own approved picture (no new art was generated):

| House | Fronts |
|---|---|
| Townhouse (`gpt_patrician`) | a storey taller, ochre, blue slate, red awning; a storey lower, rose, green awning; white, brown tiles, red awning |
| Shop house (`gpt_shophouse`) | a storey taller, rose, red tiles, green awning; ochre, brown tiles, blue awning |
| Cottage row (`gpt_rowhouses`) | rose with blue and red roofs; ochre with brown and red roofs |
| Tenement (`gpt_tenement`) | clay, brown lean-to |

`tools/dev/make_row_fronts.py` makes them: a storey is repeated or taken out along the slope of both walls, then roof, plaster and awning get
another ramp. The damaged picture, the ruins, the mask of the lit windows and the light map of the walls go through the same steps.

`HouseFronts` deals them to the plots of a city: each plot takes the front its neighbours within 4.5 units wear least, so no two houses side by side are
alike while there is another front to wear.

## What stays

A front is drawing only. The plot, the footprint, the height in the rules, the health, the doors and the walking are the plain house's, no building
moves, and no dice are thrown. The CURRENT look has the plain houses.

## Switch

`--fronts=off` shows every house as it was painted.
