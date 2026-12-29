# Living river

The user's wish (2026-12-27): more realistic, still pixel art. "Living river" was chosen on 2026-12-29 out of the art review's list. DAY and
NIGHT looks only.

## What was wrong

- The water moved, but nothing on it did: the ship, a few moored boats, and an empty river between them.
- A river town whose river nobody used.

## What is added

- **Boats under way** (`RiverLife`): skiffs with one rowing and barges with one at the pole, loaded with hay, casks or sacks. They go up and
  down the river in convoys of two or three, with a pause between two convoys. They pass beneath the bridges.
- **A fisher at anchor**, with a rod, a line and a float that dips now and then.
- **Ducks**: a drake, a hen and her ducklings in a row. They swim, look about, dip, preen and stand on their heads. By night they sleep.
- Every boat has its image in the water, and a wake.
- **Danger**: a boat hurries away from a power that lands near it and turns round if it must. One that is hit sinks. Ducks flap away. No convoy
  comes while the river is not safe. A bridge that falls takes the boat under it along, and none passes until it stands again.
- Aldermere and the Capital. No boat is out by night.

## Quality bar

- Drawn from small solid models in the game's own view (`tools/dev/make_river_boats.py`, `make_river_ducks.py`): one pixel size, light from the
  upper left, five tones a material, a dark outline. No generated art.
- A skiff is about three times as long as one person is tall. The rower's back is to the bow, and the blades are in the water while they pull.
- Nothing slides: a boat moves with the strokes' own speed, and a duck only while its feet paddle.

## Rules that stay as they are

- Drawing only. The crews are pictures: no citizens, no mission counts them, no rule reads them. They draw from their own random numbers.
- The ship at the dock and its ferry service are untouched, and the boats' lane keeps clear of the dock.
- While `HouseLife.moving` is off (FLOW, `--capture`, headless) nothing moves.
- `--river=off` shows the old river. The CURRENT look never has any of it.

## Test

`tests/test_river_life.gd`.
