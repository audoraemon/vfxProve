# Power visuals, batch 2: Decree

Batch 1 (`2026-12-30-power-visuals.md`) redrew Ruin and the shared fire, lightning, dust and soot. This batch does the ten powers of Decree. Drawing only: what a power does, when, to whom, and how many numbers it takes from the god's rng, and in which order, stay as they are.

## The look (decided by the user, 2026-12-31)

A law is **cut into the paving stones and glows from below**. A chisel nobody holds goes round the edge of the law and through the sign in its middle, dust and chips fly, light comes up out of the cut. While the law holds, the cut glows. When it is over the light dies, the cold cut stays in the stones for a while and fills with dust. It takes the place of the gold star in the air, the rings, the hoops and the flat amber discs.

## The bar

The eleven lines of batch 1 hold here too. For Decree above all:

1. A law has an edge that matters (Leaving, Breathing, Fenced Rule, the Cage). The outer groove runs on the exact radius of the rule.
2. The sign lies on the ground: people and houses stand over it.
3. Gold is the light in the cut, not paint over the town. The people inside a law keep their own colours.
4. What a law makes is a thing: resin, iron, chain, parchment, bronze.

## The ten powers

| Power | As it was | As it will be |
|---|---|---|
| Disorder | gold star, two gold hoops, a badge | the ring lies on slabs knocked out of their places, so the writing reads as nonsense, round a bell cut in the paving; paving stones hang in the air over their shadows, dust and grit fall upward; the bell that tolls hangs mouth up and then falls into the sky; at the end every stone drops and lies there a while |
| Leaving Is Prohibited | flat yellow dome with wire ribs | a dome of real amber: thick at rim and foot, clear in the middle, veins and bubbles, a glint; it grows out of the cut, rings where someone is turned back, cracks and falls in lumps that lie there |
| Breathing Is Prohibited | grey disc, gold hoop | the air rushes out and leaves dust hanging; colour drains inside; the edge shimmers where air meets none; breath leaves the choking as vapour; the air slams back with dust |
| The Sealed Verdict | brown discs, straight gold lines, a page | one letter for each second cut round the place, going dark one by one; an hourglass in the paving; the ledger page and the seconds on parchment; the dark comes in from the edge while a bronze bell is let down on a chain; the great seal falls, stands and is drawn up, its face is left in the paving; cracks with light in them run to those it takes |
| Fenced Rule | iron posts, a hoop, two sign boards | an iron fence with spear heads and two rails, driven in bar by bar with dust and sparks, standing in the cut; each rule on a parchment notice nailed to the near side of it, over every roof, so it can always be read |
| The Closing Cage | nearly invisible bars, gold star | a cathedral of law (see below): a high wall of gilded bronze with pointed arches and a band of burning letters, light standing between its bars; its feet plough furrows in the paving as it closes; at the end it is a shrine, a pillar of light goes up out of it, and it sinks into the ground |
| Erasing Distance | gold bar, black sticks | the ground folds like cloth towards a glowing tear; the crash and the dust stay; a healed seam is left in the paving |
| Eminent Domain | gold lines, gold star | two long cuts with a mason's measure between them, a crown in the middle, a surveyor's stakes and cord down both sides that are torn out with everything else; the shove, the dust and the ruins stay |
| Redefine | red plate over a head | a parchment tag with the word in ink under a wax seal; a small quill cut at his feet |
| Bound in Law | thin yellow lines and hoops | a chain of iron links with a shadow on the ground, shackles at the ankles; the links glow as a fate passes along them |

## The Closing Cage: a cathedral of law (chosen by the user, 2026-12-31)

The first version (round bars, two hoops, 56 px high) was right in its material and wrong in its meaning: the user asked for it "more powerful, more sacred", and beside a castle it did look like a garden fence. Of three ways (a cathedral, a cage let down from heaven on chains, twelve bronze judges) the user chose the cathedral, and only the look: size, time and who dies stay as they were.

- **High and heavy.** 137 px to the top of the band, 170 with the pinnacles: over every roof, two thirds of a castle tower. 48 bays; every fourth pillar is a great one.
- **Built like a church.** Plinth, shaft, capital, pointed arch, two lancets and a rose in every bay, a pierced plate, a band with the law's letters, a pinnacle with a burning ball.
- **It stands in the town.** The ring is drawn in 48 pieces, sorted among the houses and the people: what is in front of it hides it, what is behind it is seen through it. The band is above the roofs, so the edge of the law can be read everywhere.
- **It never becomes solid.** As it closes each second pillar slides to its neighbour and is one with it, and half as many bays go on. Nothing jumps; the furrows show where two feet became one.
- **Light from below, as everywhere in Decree.** It stands between the bars and on the ground at their feet, and rises the closer the wall comes.
- **Beginning, blow, end.** The wall comes up out of the ground with dust all round; the letters catch fire from the near side round; at the end ribs close over the top under a crown; one pillar of light; the shrine sinks into the ground, and motes of light rise.

## How it is made

- `assets/fx/law.png` (`tools/dev/fx_sheets/law.py`): ten signs and sixteen letters as distance fields, with the moment the chisel gets to each point.
- `shaders/law_cut.gdshader` and `LawCut`: the cut itself, one quad on the ground layer; `lay()` a ring and a sign, `lay_strip()` two long grooves, `cool()` ends it, `flare()` makes it leap up once. It outlives its cast (`SolarisPit.GROUP`).
- `assets/fx/decree.png` (`tools/dev/fx_sheets/decree.py`) and `LawArt`: chain links, cuffs, slabs that turn over, the bell in twelve leans, the great seal, parchment, wax, stakes, shadows. All worked out in the round, lit from the upper left. One sheet, one draw call a node.
- `LawBars` (`shaders/law_bars.gdshader`): a ring of iron bars, one quad however many bars: the Fence.
- `LawArcade` (`shaders/law_arcade.gdshader`, `law_hem.gdshader` for its light on the ground, `furrows.gdshader` for what its feet plough): the Cage's wall. The three shaders count the bays with one include, `law_bays.gdshaderinc`.
- `shaders/amber_cell.gdshader` with `amber_dye.gdshader` (Leaving), `airless.gdshader` (Breathing), `pleats.gdshader` (Erasing Distance), `verdict_dusk.gdshader` (the Sealed Verdict).
- `DecreeParts.carve()` takes the one number `proclaim()` took, `chip_off()` the two `scatter()` took. `engrave()`, `grains()`, `dust_ring()`, `leave_lumps()` and `pulse()` take none.
- `shaders/on_water.gdshaderinc` with `DecreeParts.mark_water()`: there is no stone in the river. A law lies on it as light that the ripples break up; the Cage's bars leave a wake.
- The lights of the powers stay as they were (radius, strength, seconds): the men of a battle mind a light, so a new one can change a recorded mission.

## Checks

Dice digest old against new; the Decree suites and those of batch 1; frame times and draw calls old against new, eight runs each; day, night, `--mood=2`, `--mood=3`.

## Speed

Old against new, 1280x720, RTX 4050 Laptop. "Old" is the same merged town with Decree's own files put back, not an older town.

| Power | Draw calls, old to new | Frame, ms, old to new | How measured |
|---|---|---|---|
| Leaving Is Prohibited | 359 to 333 | 10.34 to 9.89 | mean of runs in turn, against the old folder |
| Breathing Is Prohibited | 335 to 305 | 10.43 to 9.90 | the same |
| Disorder | 379 to 377 | 10.15 to 10.21 | the same |
| The Sealed Verdict | 659 to 658 | 9.57 to 8.97 | the same |
| Eminent Domain | 598 to 598 | 11.03 to 11.31 | the same |
| The Closing Cage, whole length | 1219 to 1062 | 13.86 to 13.36 | middle frame, 8 casts in turn in one game, quiet machine |
| The Closing Cage, first 10 s | the same | 14.48 to 14.34 | 20 casts in the same way |

The graphics card does about 0.1 ms more a frame in the Cage.

- **The first cathedral was 0.6 ms slower and a frozen town did not show it.** Its shader worked out arches for every empty pixel between the bars,
  and each piece drew margins it then threw away. A trivial shader in its place showed where the time went. `law_arcade.gdshader` now draws its
  rectangles in to what they can show and works out the arches only above where they spring.
- **Runs in turn inside one game settle what separate runs cannot:** the laptop's speed drifts by more than such a difference from start to start.
- `test_decree_cage` holds a step of the whole town with 220 people under 2 ms for 95 of 100 frames. On this laptop old and new both miss that now
  and then; the Cage's own frame stays under it.
