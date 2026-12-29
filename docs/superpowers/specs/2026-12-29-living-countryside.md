# Living countryside

The user chose this on 2026-12-29 as the fourth of eight steps towards a more realistic pixel picture, and allowed
PixelLab for sheep, cows and ducks, up to about 90 generations.

## What was wrong

- The pastures held nine animals each that stood on one spot for the whole night and only nodded.
- They were painted from the side, twice as tall as a townsman, and the cows were flat boxes on four posts.
- Beyond the last field there was nothing but meadow and wood: a town of this size fed by ten fields.
- The dogs and cats at the house doors were drawn a third larger than the same dogs and cats in the streets.

## Quality bar

- Sizes against a townsman (18 px as drawn): a sheep reaches the hip to the waist, a cow the shoulder, a lamb the knee.
- The same pixel size, outline and light (upper left) as the townspeople and the pets.
- An animal is never still for long, and never moves without its legs. It turns its body the way it goes.
- No two animals stand on each other. A flock keeps loosely together; cows keep apart.
- Coats differ: three sheep, three cows, lambs and calves among them.
- Farm buildings, fields and trees come from the town's own painted sets, so they belong to the same place.

## What is added

- **Herds** (`Herds`): sheep in the north pasture, cows in the east one, and flocks on the open land past the map's
  edge. They graze a few steps at a time, look up, lie down, and move on together. By night most of them sleep.
- **A shepherd and a dog** go with the flocks past the edge: every so often the shepherd walks on and the dog brings
  up the stragglers.
- **Farmsteads** past the map's edge (`FarFarms`): huts and farmhouses, orchards in rows, fields half cut with the
  sheaves standing on the stubble, and a few people reaping.
- A danger near them makes the animals run and the people hide indoors. A power that lands on them kills them.
- **Lamps** in the windows of every other far home by night. The same window masks light the Capital's own huts and
  farmhouses, which were dark.

## Rules that stay as they are

- Drawing only. Nothing here is a structure, a citizen or an animal of the pack: no mission counts it, no rule reads
  it, and it draws from its own random numbers.
- The scenery past the edge takes no damage, as the woods there never did.
- `--country=off` shows the old pastures and the empty land. The CURRENT look never has any of it.
- The new land is worked out once per town. A mission must start as quickly as before.

## Measured

One mission, 1920x1055, the herds and farms switched on and off every 40 frames in the same run (30 pairs): 0.31 ms a frame more
by day and 0.09 ms by night at zoom 0.85, 0.21 and 0.30 ms at zoom 0.35, against 12 to 18 ms a frame.
