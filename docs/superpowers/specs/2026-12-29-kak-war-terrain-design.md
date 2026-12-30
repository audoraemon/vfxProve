# The War Field as real land

The Crusade War's battlefield is redrawn: high and low ground, a river in a bed, a stone bridge, a deep wood, a village and a town behind the
wall, in the look the towns have today. The battle itself does not change.

## Why

The user, 2026-12-29: "redesign the terrain to be more realistic as possible I want it to be more complex, more layer like a real town and
consists of detail objects like trees, hill, bridge etc. And try upgrade visual graphic to be realistic pixel as possible."

What is there now:

- The ground is flat. The hill is a patch of lighter grass, the river a straight blue band level with the meadow, and the crossing six grey stones.
- The field was left out of every visual upgrade since December (ground, water, trees, shadows, stone landmarks, air). It has its own sprite
  atlas and its own ground shader, both older than all of them.
- Past the map's edge there is nothing: plain green corners, and an empty cobbled square behind the wall where a town should be.

## Goals

1. Seen at the player's widest view, the field reads as layered country: wherever the camera rests, something higher and something lower than
   the battle ground is in the picture.
2. Next to a photograph of today's Aldermere it looks like the same game: same light, same water, same trees, same stone.
3. The battle the user approved is untouched: every road, crossing, front, army, speed and rule stays.
4. The armies are at least as easy to see as today.
5. The whole battle on screen is at most 10 % slower than now, in the mean and in the slowest 1 % of frames.

## Not in this work

- Fighting on slopes, in the village or over a second bridge (approach C).
- Rain, evenings and dawns on the field. The sky's brightening at the end of the battle (`WarDawn`) stays.
- New rules for height: no power, sight or pace asks how high the ground is.
- The Cube, and the towns themselves.

It has failed, even if all of it works, when the men are lost against a busy ground, when a tall thing hides a fight, or when the field is
pretty in a still picture and slow in a battle.

## Approaches

- **A. New look only:** the town's trees, water, light and stone on today's flat map. Smallest, but still flat with few layers.
- **B. Layered land, same battle (chosen by the user, 2026-12-29):** A, plus high land, a river bed, a bridge, a wood, a village and a town.
  High land stands only where nobody walks.
- **C. New battle map:** B, plus fighting on slopes, in the village and over two bridges. Every route and the balance would have to be proven again.

## The layers, from the back to the front

Directions as on the map: Halcyon's camp west, our gate east. The camera looks from the south-east, so faces that look south or east are seen.

1. **The ridge** (past the north edge). A wooded rise behind the field, with a face of layered rock where the river comes out as a waterfall in
   steps. The windmill stands on a knoll of it.
2. **The terraces** (inside the map's north edge, west of the river: about x -27 to -13, north of y -16.5). Fields in two steps up to the ridge,
   each held by a dry stone wall about as high as a man, with wheat, plough land and an orchard on them. East of the river the north strip
   belongs to the knights' flank and to men in flight, so it stays open meadow; there the ridge rises past the map's edge only.
3. **The river in its bed.** The water lies below the meadow (about 14 px): an earth and stone bank is seen on the far side, reeds and gravel
   on the near one. The banks wander, but only inward, so no man ever stands on water. The water is the town's: deep in the middle, foam at
   the banks, ripples, reflections. A watermill stands at it, away from the crossing.
4. **The bridge.** A stone bridge replaces the ford, at whichever of its two places the night draws. Its deck is level with the road, so men
   walk over it as they walk now, with a low parapet on each side and its arches showing over the lower water.
5. **The battle ground.** Road with wheel tracks, trampled earth, grass in tufts. Slow rises and hollows are shown by light and shade in the
   ground's painting only. The hill keeps its place as such a rise, with the ruined watchtower on it.
6. **The deep wood** (where the wood is now, west of about x 8). Close trees of many kinds and sizes, undergrowth, a dark floor. A tall tree
   covers what lies north and west of it, so those two rims are bushes and young trees. The wood's east third is an open grove of a few trees:
   the ranks of a wide front march through it today, although it is solid to a single man, and they must stay in sight.
7. **The village** (inside the map, south of Halcyon's camp road: about x -28 to -13, y 15.5 to 24, where a wheat field lies now). Four to six
   farmhouses and cottages, a chapel, a well, yards with fences, kitchen gardens and a lane. Its people have fled: nobody is seen in it and
   its windows are dark.
8. **The town behind the wall.** The wall, towers and gate become the towns' redrawn stone. Behind them stand roofs, a church spire and
   chimney smoke, low enough never to cover the wall's walk, the gate or the name plate.

The two farmsteads near our line, the burning ones and their smoke, both camps, the wrecks, graves, stakes, torches and battle litter stay,
drawn again where their old picture no longer fits. The green corners past the edge become woods and meadow.

## The look

- **Light** from the upper left by day, the moon from the same side at night, with the towns' colours for sunlit and shaded faces.
- **Shadows** of everything that stands are painted into the ground once, when the field is built. They cost nothing in the battle.
- **Ground** is made like the towns' (`GroundSkin`): marks and tufts in a few flat colours, no grain sprinkled over it.
- **Cloud shadows** drift over the field by day.
- **Night:** torches, camp fires and burning farms light the ground, the bridge and the wall near them, and streak on the water.
- **The ground under the armies is calmer** than the land round it: fewer colours and less contrast in the lane than in the meadow.
- **Pixels keep today's size.** Nothing is drawn finer or blurred.

All pictures come from what the project already has: the towns' house sets, and its own tree, stone, cliff and field makers
(`tools/dev/small_decor`, `tools/dev/landmarks`). No PixelLab credits are spent; if a piece cannot be made well this way, the user is asked first.

## What keeps the battle the same

- `WarField` (roads, crossing, camps, hill, wood, wall, starts) does not change. In code the crossing keeps the name ford.
- A new solid (terrace, house, mill) may stand only on ground that no man walked on, with 1.5 ground units to spare. A route never moves for it.
- **The count of footsteps** is the first job. It plays whole battles and counts every living man once a second: all three roads, both
  crossings, both flanks and both places of the Champion's rear, at level 1 and at level 7, with no god and with every god's scripted play, so
  the detours round pits, cracks and fires and the routs are in it. Six battles counted so far leave 32 % of the map unwalked, and the places
  named above come from them. If the full count takes one of them, that piece shrinks; what no longer fits stands past the map's edge, where
  the ridge and the woods grow to make up for it. Raised ground is never only painted where men walk, except the slow rises of layer 5.
- The bridge adds no solid and closes nothing. A god's pit on the crossing still opens, still closes the way, and Halcyon's plank bridge is
  still laid over it: the stone bridge is then seen broken there. Its parapets stand in the river's own blockers.
- All 114 `crusade_` references must keep their outcome. Any whose fingerprint moves is explained by a new solid, then re-recorded.
- The 258-battle gate runs once on the finished field: every battle that should be won is won.

## Seeing the men

- A standing piece may cover ground men fought on (the same count of footsteps) by no more than today's trees and houses do at worst.
- Men, banners, aim rings and marks are photographed on the new and the old ground at the same moment, by day and by night. The contrast of
  a man against the ground behind him must not fall.

## Speed

Measured as for the climax: the Capital's battle at level 7, whole length, new against old in turns, on a quiet machine. Limits: 10 % in the
mean and in the slowest 1 %. The field may take at most half a second longer to build. If it is over, the living parts go first (cloud
shadows, then reflections), never the bridge or the high land.

`--terrain=old` drew the old field for these comparisons. It was removed with the old pictures on 2026-12-30, after the user passed the play test.

## Order of work

The user judges by eye, so each part ends in before and after pictures, by day and by night, and waits for a yes.

1. The ground, the river in its bed and the bridge.
2. The ridge with its waterfall, the terraces and the deep wood.
3. The village, the town behind the wall, the stone wall and gate.
4. Light, shadows and air over all of it, then speed, the proofs and the play test.

It lands on feat/staging as one piece after the play test pictures are approved.

## Left to the builder

Exact heights, numbers of trees and houses, which house sets are used, how the pictures are packed, how the ground shader is shared with
`GroundSkin`, and how the bridge's break over a pit is drawn.
