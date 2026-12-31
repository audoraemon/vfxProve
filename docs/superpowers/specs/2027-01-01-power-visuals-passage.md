# Passage's ten powers, as real as pixels allow

Batch 3 of `2026-12-30-power-visuals.md`; its eleven-line bar and its rules hold here unchanged. Drawing only: what a power does, when, whom it
hits, the order of its draws from the god's dice, the camera and the lights that the crowd and the war ask about stay as they are.

## The look, three directions

Passage is the god of doors and crossings. A Passage power may show itself as one of these:

| | Direction | On the ground | In the air | For and against |
|---|---|---|---|---|
| A | **An opening onto the other place** | The paving gives way with a torn edge, and through the hole the other place is seen: sky, deep water, the far street. | The wind that blows through the opening: threads of mist, dust, straw. | The player sees where a door leads. No other god has it. The most work. |
| B | **Only wind** | Dust and straw swept into a turning wheel. | A dense column of dust. | Simple and true to nature. Close to Ruin's Tornado, and it says nothing about doors. |
| C | **The ground folds** | The paving itself is drawn up like cloth, in lit and shaded pleats. | Nothing, or a little dust. | Strange and new. Close to Decree's Erasing Distance; harder to read under a crowd. |

Recommended: A, with B's wind as its breath.

**Decided by the user (2027-01-01):** A, from a picture of all three sketched on Skylift by day and by night.

## What is wrong now, and what each becomes

Judged from photographs of the version before (`41345b936`), by day and by night, five moments each. The right column is written for direction A.

| Power | Now | It becomes |
|---|---|---|
| Skylift | A ruler-straight neon beam, a white blot, white spokes, glassy hoops. Houses turn white. | The paving opens on the sky: clouds drift deep under the feet of those it takes, a wind goes up round them with straw and dust. At the second place the same sky closes under them as they come down. |
| Mirrorfold Passage | Two white frames drawn over ground and roofs alike. No mirror, no reflection. | Two sheets of still, silvered glass on the paving, under houses and people: the houses beside them stand in them upside down, and so does whoever walks over. A thin bevelled edge. A crossing sends one ripple through both. |
| The Folded Ward | A violet wire fence with drawn arrows, a violet glaze over the square. | A wall of folded air, as heavy as thick old glass: each pleat bends the town behind it, one face lit, one in shade, with a foot that casts a shadow. Which way it lets people pass shows by the way its folds lean and run. |
| Door to the Deep | A black disc with a clean white rim. | A hole broken in the paving: torn edge, wet stone and earth down its far wall, water that bends over the lip and falls into the dark. |
| Heaven's Door | A smooth white column; a blot of light burnt out to plain white before the door; straight rays. | The light of the doorway itself on the paving, in the shape of its arch, with dust in it; broken paving under the door; cloud and wind drawn in. The gate stays. |
| Doors of the Dead | A white zigzag line, a pale blue glaze over town and river, houses go white. | Hoarfrost that grows along the joints of the paving and up the foot of the walls; low fog that pours out of each open door and lies on the street; the dead stand out against it. |
| All Roads Lead Here | Thin even gold lines, circles closing on the click. | Roads worn into the ground: trodden stone, two wheel ruts, dust that moves toward the click, a warm light deep in the ruts. |
| Hellmouth Spark | A flat orange star, then the ground burns out to plain white. | A torn mouth with a glowing throat, flames that lick over its lip, light that never goes over to white. The column of fire stays. |
| Hound Gate | A neon hoop by the time the gate has risen; the paving under it is unbroken. | Slabs heaved up round its foot, cracks with embers in them, a low roll of dust. The gate and the hounds stay. |
| Windfall | The warning is a chain of drawn circles; the hole in the sky is a disc with a white rim. | The warning is the shadow of what comes, growing darker on the ground along the true line. The hole shows another sky, with a torn cloud edge. The stones and the dust stay. |

## Order of work

1. The look on Skylift, shown to the user as a picture before anything else follows.
2. Mirrorfold, the Ward, the Deep; then the other six.
3. Dice digest old against new, tests, frame times, draw calls, a film side by side, the user's yes, the full check on GitHub, landing.

## How it is built

Everything Passage's powers share is in `src/fx/control/passage_parts.gd` (`PassageParts`) and three shader includes. A power that opens the ground needs only a
shader that includes the hole and says what is seen through it.

| Part | What it gives |
|---|---|
| `shaders/torn_ground.gdshaderinc` | Paving that has given way: the stones go one by one, the far wall shows the cut slab and the earth under it, loose stones lean, light comes up through their joints. Drive `open` (the hole), `loose` (the joints), `below` (the colour of the light). |
| `shaders/open_sky.gdshaderinc` | A sky with two layers of clouds, by day or with stars. |
| `shaders/lane_glass.gdshaderinc` | Which pixels lie on Mirrorfold's glass, and the ring that runs through it. |
| `PassageParts.well()` | The quad for such a hole. |
| `PassageParts.light()`, `flare()` | A light the walls, the people and the war know of, without a pool of its own on the ground. Its colour is calm, so no wall goes white. |
| `PassageParts.dust_ring()`, `stones()`, `wind()`, `Swept` | Dust that rolls out, stones thrown up, a wind with straw in it, the picture of those who are carried off. |
| `PassageParts.dice()` | Stands in for what an old picture drew from the god's dice. |

| Power | Its own shaders | What went |
|---|---|---|
| Skylift | `sky_well` | beam, blot, spokes, hoops |
| Mirrorfold Passage | `mirror_fold`, `mirror_image` | the two frames over the roofs |
| The Folded Ward | `fold_wall`, `fold_foot` | the drawn wall, the glaze over the square |
| Door to the Deep | `deep_water` | five drawn layers and the bent screen; one picture now |
| Heaven's Door | `door_light`, `sky_shaft` | column, rays, white pool, rings, bent screen |
| Doors of the Dead | `hoarfrost` | frost plate, fog glaze, halos |
| All Roads Lead Here | `worn_road` | gold lines, circles, threads |
| Hellmouth Spark | `hell_throat`, `fire_column` | star, two beams, rays, ring |
| Hound Gate | `hell_throat` | ring, glow |
| Windfall | `sky_rent`, `fall_shadow`; level 5: `great_rock` for the meteor and the boulder it leaves | drawn circles, disc with a white rim, rings, glows, two flat polygons for the rock |

Rules that hold for all ten: every draw from the god's dice keeps its place and kind; every light the crowd, the war or the buildings ask about keeps its place,
reach, strength and time (only its colour is calmer, and no rule reads the colour); no camera shake, place or zoom has changed.

The door of stars that All Roads opens at level 5 (`the_far_gate.gd`, also a power of its own) is drawn the same way: `far_gate`, with `door_light` on the
street before it.

## Speed

Six pairs by day on a quiet machine, old and new in turn, before the merge with the sharp world default. "Old" is the same base with Passage's files put back.
Frame time in ms; draw calls are the most in one frame of the whole scene. The old runs varied more (up to 5.9 ms), so read the gains as rough.

| Power | Mean old | Mean new | Median old | Median new | Draws old | Draws new |
|---|---|---|---|---|---|---|
| Skylift | 10.1 | 9.4 | 9.2 | 8.7 | 583 | 290 |
| Mirrorfold Passage | 9.4 | 7.9 | 8.9 | 7.5 | 312 | 315 |
| The Folded Ward | 15.4 | 8.6 | 14.8 | 7.8 | 684 | 386 |
| Door to the Deep | 10.6 | 8.3 | 9.9 | 7.5 | 392 | 303 |
| Hellmouth Spark | 10.1 | 8.6 | 9.1 | 7.8 | 389 | 383 |
| Hound Gate | 9.9 | 7.9 | 9.1 | 7.3 | 361 | 361 |
| Windfall | 11.3 | 9.8 | 10.5 | 9.0 | 481 | 481 |
| All Roads Lead Here | 12.5 | 8.7 | 12.1 | 8.2 | 600 | 413 |
| Doors of the Dead | 14.1 | 12.1 | 13.0 | 11.0 | 584 | 527 |
| Heaven's Door | 12.7 | 10.9 | 10.6 | 9.7 | 598 | 501 |

Not timed: by night, level 5, the two shaders changed afterwards (`worn_road`, `fold_wall`), and level 5's `great_rock`.

**Shaders built during a cast.** A test that rebuilds the town in its first second cuts `FxParts.prewarm()` short, and the shaders at the end of its list are
then built at the first cast: one Folded Ward run froze for 330 ms that way. With the warm-up finished, as in a mission, the Ward builds none. All Roads still
builds one (a frame of 51 ms, the first time on a computer): its roads are a mesh, and the warm-up draws only squares. The driver keeps the result.
