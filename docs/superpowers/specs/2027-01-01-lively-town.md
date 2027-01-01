# A livelier town (2027-01-01)

The user asked what else would make the town more lively and realistic, got five suggestions, and answered "Please do all of your suggestion by your
order." It all changes what is seen and heard; no mission rule reads any of it, and no random number of the town is drawn for it.

## Order

1. Flat leftovers painted like the rest: the lanterns at doors and stalls, washing lines, strings of flags.
2. People and their things: loads in their arms, seats that are used, shadows in the shape of who throws them.
3. A market with real trades: twelve stalls, each with its own wares, sellers behind the counters, buyers who leave with what they bought.
4. Traffic: hand carts and a donkey cart from the gates to the market.
5. Sound for what is new here only. The sound of the living town is a session of its own.

## 1. Painted leftovers

`tools/dev/make_town_life.py` cuts `concepts/street/life_a..c.png` into `assets/pixellab/town_life/` and `decor/bunting_x|y`. Everything is in the
people's finer pixels (0.75). A hung lantern has a day and a night picture and four pictures of its burning panes (`TownLookDecor.hung()`); it says for
itself how it hangs (door on the right wall, door on the left wall, stall). `--lanterns=old` brings back the old ones.

## 2. People and their things

- **Loads** (`src/game/crowd/loads.gd`, `--loads=off`): `RoutineManager.sent_on` tells who sets off and from where. What they take is a hash of their own
  seed and the trip. The load is painted from the people's own sheet, rises and falls with the head, and stands beside the feet of one who stops.
  Whoever is frightened lets it fall; it lies in the street for the rest of the night (forty at most).
- **Seats** (`HouseChores.SEAT`, `--seats=off`): a free place on a bench or at a table is one more yard. One who has time and stands within 1.9 units
  sits down, goes round the end of the bench if they stand behind it and nothing is in the way, eats a little, and is back before the stay ends. At the
  market's tables shoppers sit too. The reach is no longer, because a power counts them where the rules have them and not where they sit. The sitting move is drawn for all thirteen townspeople; five of them from the front only.
- **Shadows** (`PeopleArt.draw_shadow()`, `draw_cast()`, `--shapes=off`): the figure's own silhouette, laid over the way the sun falls
  (`TownHour.sun_fall()`). Townspeople, animals, farm beasts and the people of the far fields. The war's thousand men keep the bar.

## 3. The market

`tools/dev/make_market.py` lays `concepts/street/market_a..c.png` on a plan of one stall (0.9 x 0.7): the canopy over the seller's half, the counter in
the open before it. The twelve trades take the numbers of the twelve old designs, so which stall wears which goes by the layout as before. Three recolours
of the four striped designs are gone: each trade has its own cloth. All stalls share one tone, so their wood is one wood.

- `Trades.WARES`: what is bought at each. `Loads` asks for the stall the buyer stands at.
- `HouseChores.COUNTER` (`--sellers=off`): one whose work is a stall walks round its open end and stands behind the counter as long as the stay lasts,
  now at the wares and now with still hands. The rules have them before the stall, as ever.
- The stalls are drawn a seventh smaller than their plan. At its full size they stood seven pixels taller than the old ones, and the next row's canopies hid
  whoever shopped before nine of Aldermere's thirty stalls (`tools/dev/stall_spots.gd`). Each seller has a place of their own (`Trades.SPOTS`): where the
  most of head and shoulders shows.
- They are drawn after the stall and only through the gap its canopy and wares leave (`Trades.window()`, found by the converter in the paint, column by
  column), so nothing of the stall is drawn twice and the crowd stays one batch.

The lantern of a stall hangs from the front corner of its canopy and lights the wares; the light is small, or the market reads as one lit sheet.

## 4. Traffic

`src/game/town/cart_traffic.gd` (`CartTraffic`, `--traffic=off`), the art from `tools/dev/make_carts.py`.

- Nobody is added. `RoutineManager.sent_on` tells who sets off; the cart goes with a citizen on the way they would have gone anyway. A farmer never goes
  to the market without one (the way from the fields leads through the gates), and takes one to the field and home now and then; traders and labourers
  fetch wares with theirs. Half of the farmers lead a donkey, the others push a hand cart. At most ten at once by day (four donkeys), five by night (two).
- It is full on the way to the market and from the fields. Where they stop it is left standing and unloaded, and they take it along when they set off
  again from beside it. One comes and goes only where nobody looks.
- The hand cart keeps to the hands of the one who pushes it (`Person.CART_ANIM`); the donkey follows on its rope, and the cart follows the donkey as on
  two hinges. The body, the shaft behind and the shaft before the one between them are three pieces in the y-order, so nobody walks on top of a shaft.
- Whoever takes fright lets go. A danger that lands on a cart leaves a wreck, and one that lands on the donkey kills it.
- No rule reads any of it and nobody bumps into it: the elbow room has people drawn beside a cart instead of in it.
- By night the donkeys are lifted out of the dark like people and animals (`Moonlit`); the carts are as dark as the street they stand in.

## 5. Sounds

Seven recordings made by `tools/audio/living_town.py` from CC0 and public domain sources, and placed by `src/audio/town_sounds.gd` like the rest:

- `cart_loop`: wood and iron on the stones, from each cart that rolls (the nearest two).
- `donkey_hoof_1..5`: one for each fall of a hoof of the nearest walking donkey, four to a stride.
- `market_loop`: many voices and no word, from the middle of those who buy and sell in peace, when there are six or more. It stops when they run.

## Checks

`tests/test_lively_town.gd`; the counts of moves in test_people_art, test_war_figures and test_work_moves.
