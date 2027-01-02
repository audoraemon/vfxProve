# Power visuals, batches 4 and 5: Veil and Death

Batch 1 (`2026-12-30-power-visuals.md`) redrew Ruin and the shared materials, batch 2 Dominion and Decree, batch 3 Passage (its own session). These two do the last gods: Veil's ten powers, then Death's eight. Drawing only: what a power does, when, to whom, how many numbers it takes from the god's rng and in which order, its sounds and its camera shakes stay as they are.

## What is wrong today (photographs of 2026-12-30, by day and by night)

- Veil's sign is violet paint: flat discs, hoops, thin lines over the houses. Nothing in the town is made of that.
- The Swallowing Dark is a whirlpool of violet rings with a white lip. The houses stand in the air over it until the fold takes them.
- Slumber draws a small white eye over a violet hoop. Unseen Hour lays a glaze and a net of straight lines over the roofs. Shadow Play draws three hoops, and its shades are flat black paper.
- Dreamless and Silent Doom are a few flat black blots. By night they cannot be seen.
- Blight turns a house dark green in one step. By night the change is lost.
- Pestilence leaves nothing in the picture after one second. Gravecall's dead are flat black by day and stand on a pale blot of light.

## The look

The user chose **A** on 2027-01-01, and said yes to drawing the dark ground every Veil power leaves behind (`src/game/crowd/dusk.gd`) in the same way; its size, place and time stay. The three ways that were shown:

- **A, the living shadow (chosen).** The town's own shadows come loose and run together. Nearly colourless, deepest in the middle, the paving still seen in it, the edge torn into fingers, the dark running ahead in the joints of the stones.
- **B, black mist.** Low cold billows of darkness, lit faintly from the upper left.
- **C, a piece of the night.** Inside a torn edge it is moonlit night over ground, houses and people.

## The bar

The eleven lines of batch 1 hold. For Veil above all:

1. The Dark is nearly colourless. Violet is left only where something glints.
2. A dark place never hides who stands in it. People inside stay readable by night.
3. The edge of a rule (who sleeps, who is unseen, who is swallowed) can be read on the ground.
4. The Dark moves slowly and never flickers.
5. It comes from somewhere (a wall, a corner, the joints, somebody's feet) and goes back there.

## Veil, one line a power

| Power | As it was | As it will be (under A) |
|---|---|---|
| The Swallowing Dark | violet whirlpool with a white lip, houses hang over it | a pool of black with no ground under it; the stones at its edge sink and go out one by one; a slow inward current; long smooth fingers stand up out of flat pools of the dark and feel their way over the ground; the dark climbs the houses' walls; at the end a black billowing rim closes over it; pale, dry, cracked earth stays |
| Unseen Hour | violet glaze with a net of lines, a shut eye in a ring | evening in one circle under a thin dark gauze with folds and a torn hem; a cloud's shadow on the ground |
| Slumber | violet hoop, a drawn eye | the circle itself closes like an eye: shade comes in from the far side and the near side and meets in the middle; then low mist, dust settling on the sleepers |
| Shadow Play | three hoops, flat black paper people | real long shadows lengthen, darken and stand up out of the ground; ragged at the feet, a dim edge of light from the upper left |
| Dreamless | flat blots on a hoop | shade creeps out of the nearest wall; one thin thread like moonlit silk is drawn from each head; a slow breath that fails |
| Cloak of Night | a purple frame round each man | strips of dark cloth fly up out of a shadow on the ground, wind round each man and become a cloak with folds, a hood and a hem that moves |
| Blight | a house turned dark green in one step | mould stains climb the walls from the ground, spores and plaster dust fall; to be seen by night too |
| Silent Doom | a few flat squares | a thin strand of black smoke curls into each victim; a shade stays under the body |
| Dread of the Dark | rows of dark with drawn eyes | the same wall with a real body: billows, wet pale eyes that catch the light |
| Evernight | good | small touches; the craters of the Moon's Face lit from the upper left |

## Death, one line a power

| Power | As it was | As it will be |
|---|---|---|
| Pestilence | a puff a victim, then nothing | a low yellow-grey miasma that crawls from one to the next, flies over the sick, a stain where they stood |
| Gravecall | flat black dead, a pale blot of light | the ground opens in narrow graves with earth thrown up, the dead climb out in grey rags with light and shade, cold light comes out of the graves |
| Raise the Dead, Walking Corpse, Death Mark | good or nearly | the cold of the grave: a pale breath low on the stones where a body gets up or falls |
| Corpse Guise | a grey tint, a bar over the head | old grave linen wound round each of them, a shut eye on the plate the watch's open eye has |
| Pale Reign, Grave Tide | good | unchanged (falling ash was tried for Pale Reign: first it looked like fog, then like puddles; dropped) |
| The Pale Serpent, The Gate Below | approved by the user | not touched |

## How Veil is made

- `living_shadow.gdshaderinc` holds the Dark: its five tones (`dark_shade`, `dark_left`), its torn edge (`dark_torn`), the joints it runs ahead in (`dark_joint`), and the black smoke's whirl and tones (`dark_whirl`, `dark_tone`). Every shader of this batch takes them from there.
- Joints and broken slabs are drawn on paving only. `stones.gdshaderinc` holds the town's paved rectangle and its rivers; `VeilCastLooks.tell_ground(material, middle)` tells them to a look's material. On the river The Swallowing Dark puts the light out in steps and breaks nothing. On the battlefield there are no joints.
- On the ground: `living_shadow.gdshader` through `VeilCastLooks.Wave` (a pool, a front that runs out, two lids that close), `dusk_ground.gdshader` (the dark ground left behind, all patches in one call; also the shade under Dreamless's sitters), `dread_pool.gdshader` (the ground a Dread holds, read from a small picture of its dark cells; it used to be drawn in rows of cells over everybody, and now lies under the people), `swallow_hole` and `swallow_earth`, `moon_crater`.
- On walls: `dark_lap` (`DarkLap`, the dark climbing a house's foot), `rot_creep` (`RotCreep`, Blight's mould). The mould is a stain (it multiplies what is under it): painted over the wall it also covered lit lanterns and windows.
- Cloth: `night_gauze` (Unseen Hour's blanket), `night_cloak` (the cloak on each person; it is cut to `VeilCastLooks.head_of()`, feet to crown, because `PeopleArt.head_y()` is the top of the picture's cell and made every cloak half as tall again as its man). The strips that fly to them out of the shadow on the ground (a `Wave`) are `VeilCastLooks.ribbon()`, two to a man, drawn in whole pixels and turning over in the air. A dome of gauze over the whole group was tried first: it looked like a black rock.
- Smoke: `VeilCastLooks.strand()` draws a rope of smoke along a path from the shared puff sheet (`PuffArt`): Silent Doom's strand (rough) and the Swallowing Dark's fingers (smooth and darker, each on a flat pool of pixel rows; with a round foot they looked like onions). `dark_bank.gdshader` is a standing ring of black billows: the Swallowing Dark's rim and Evernight's front (it replaces `evernight_wall.gdshader`). `dread_wall.gdshader` is Dread's wall.
- Eyes: `PaleEye` is painted once into three small pictures (open, half shut, shut) and only blinks. The sign of Unseen Hour is the same eye twice as large (`VeilCastLooks.ClosingEye`): it opens, looks once and shuts.
- No look takes a number from `ctx.rng`; each has a seed made from where it was cast.
- No picture asks `field.in_radius()`, `in_rect()`, `in_lane()` or `in_cone()` who stands somewhere: in a Crusade battle these wake the ranks, and the recorded battle runs another way (found by the Passage session). `field.fighters_in_radius()` and `field.alive()` wake nobody. `tests/test_veil_looks.gd` guards the files that only draw.

- The bare earth the Swallowing Dark leaves is painted far paler than it is meant to look: the dark ground that every Veil power leaves, and the day's own tint, darken it to about a quarter.

## How Death is made

The drafts stand on a branch of their own and wait for the user's word (the look, and the landing).

- The common sign is **the cold of the grave**: `LowAir.breath()` (`low_air.gdshader`), a pale low bank of cold air on the stones, heaped like the other smokes of this work, light from the upper left. Raise the Dead, Walking Corpse and Death Mark each lay one. Thinner and shorter it could not be seen at all in the photographs.
- Pestilence uses the same shader in other colours (`LowAir.lay()`): foul yellow-grey air wells up at the aim, crawls over the stones to each one it makes sick, lies round his feet and thins. Flies find the sick and stay with them (`LowAir.Flies`). Its old green puffs are now small square spores, as many as before. Darker, the air looked like moss on the paving.
- The sick (`Person`, with the user's yes) keep their own clothes: the sickness colours the face as strongly as before (`SICK_SKIN` 0.7) and the clothes only lightly (`SICK_CLOTH` 0.35, was 0.7). A sprite has no map of its skin, so a small patch over the face (`SICK_FACE`, `SICK_FACE_WIDE`, measured over all the designs) is drawn a second time, only for those who face us. The ring at the feet, which tells how near death is, is unchanged.
- Gravecall's dead come out of a real grave (`OpenGrave`, `open_grave.gdshader`): the paving breaks, earth is thrown up on both sides, cold light stands in the pit; then the earth runs back in, so that nobody walks over a hole for long, and the turned soil wears away when the haunt is over. Nothing is dug in the river.
- Corpse Guise winds a sheet of old linen round each of the guised, from the head down, open at the face, in rags below (`winding_sheet.gdshader`).
- The bright green tint and the coloured rings of the sick belong to `plague_manager.gd` and `person.gd`; they are not touched.
- The air and the graves outlive their cast, so they are in `SolarisPit.GROUP` (a restart frees them). The flies lie on `ctx.overhead_back`: a test wants `ctx.overhead` empty when a cast is freed.

## Two old town faults, mended with the user's yes (2027-01-02)

After a house was taken away whole (The Swallowing Dark, Eminent Domain), by night the light on its walls stayed in the picture in the house's shape, and its chimney went on smoking. `TownRelief.shows()` and `ChimneySmoke._smokes()` now ask for `taken` as well as `destroyed`; `test_real_light` and `test_town_decor` hold it.

Seen, not changed: a lamp post taken away whole leaves its pool of light on the ground, because `EnvironmentField.remove_decor()` does not send `Decor.fell`, which the pools listen to. `PaleEye` prints an error when the whole town is freed in the middle of a power (the old version does too).

## Speed

Old (staging 8c898ee0b) against new in turn, four runs each, 1280x720, a whole town, the quicker half of the runs (mean ms a frame; draw calls at most):

| Power | day old | day new | night old | night new | draws old | draws new |
|---|---|---|---|---|---|---|
| The Swallowing Dark | 7.01 | 6.94 | 7.98 | 7.89 | 470 | 546 |
| Unseen Hour | 6.89 | 5.65 | 6.80 | 5.56 | 350 | 319 |
| Slumber | 6.04 | 5.60 | 5.98 | 5.42 | 377 | 317 |
| Shadow Play | 5.70 | 5.64 | 5.80 | 5.56 | 316 | 327 |
| Dreamless | 6.22 | 5.60 | 6.19 | 5.51 | 357 | 310 |
| Cloak of Night | 5.91 | 5.68 | 5.81 | 5.61 | 327 | 307 |
| Silent Doom | 5.72 | 5.65 | 5.68 | 5.62 | 312 | 312 |
| Blight | 5.67 | 5.62 | 6.00 | 5.96 | 348 | 348 |
| Dread of the Dark | 6.63 | 6.54 | 6.68 | 6.46 | 412 | 396 |
| Evernight | 8.22 | 8.28 | 8.12 | 8.09 | 610 | 606 |

The Swallowing Dark was 12% slower at first (6.98 against 7.88 by day, 6.94 against 7.71 by night): its 22 fingers were worked out anew every frame. Now each is drawn 24 times a second, in its own turn, and the dark on the walls tells its material only what has changed. Its night was timed again on its own at a later hour (three pairs, the mean of all three; a first pair was left out because another program ran beside it), so its numbers stand only against each other, not against the other rows.

## Checks

Dice digest old against new; the Veil and Death suites and those of batch 1; frame times and draw calls old against new; day, night, `--mood=2`, `--mood=3`, levels 1 and 5. Before landing a full GitHub check in which every recorded mission is the same.

Veil, done on 2027-01-02: the dice digest is the same as the old version's in all 11 runs; no new call wakes the battle's sleeping ranks; nothing stays behind when a power is cut short or the town is started again; frame times above. Photographed by day and by night, under both moods, at level 5, and on the river. Not photographed: every power in every combination of these.

Death, done and approved by the user from a before-and-now film on 2027-01-02: the dice digest is the same as the old version's in all 7 runs (levels 1 and 5); no new call wakes the battle's ranks; when powers are cut short the grave and the air end by themselves within seconds and the flies leave at 16 s, and a restart frees them at once. Photographed by day and by night, under both moods, at level 5, and on the river. Frame times, old against new in turns, three pairs by day and three by night: by night within 0.1 ms, by day up to 0.3 ms more for Pestilence, Walking Corpse and Death Mark, with the same number of draw calls. A second run by day was disturbed by a virus scan and proves nothing. So one mist was measured by itself, in one window, blocks of frames with twelve of them and without in turns: 0.03 ms a frame for one at the most, which does not explain the 0.3 ms; the rest is the computer's own noise. The time limits in the suites of Pale Reign and Grave Tide (5 ms and 8 ms) fail now and then on this computer with the old version as well.
