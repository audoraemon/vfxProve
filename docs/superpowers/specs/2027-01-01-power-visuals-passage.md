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

**Changed by the user (2027-01-01), for Skylift alone:** "Skylift looks too different from the original, I still want it like a teleport beam." Skylift is a beam again; the other nine keep the opening. Then, on seeing it: "Can you make a beam radius much larger to fit the area and make it more realistic effect?" The beam is now as wide as the circle it takes, at every level, and made as light in haze is. The user approved that ("Yes, this is the beam I want") and then asked: "Can you make it more powerful and maybe add some rune label that's like magical ring?" So a ring of runes is written on the ground along its edge, two rings of runes hang turning round it, its heart is stronger, and the jump bursts.

## What is wrong now, and what each becomes

Judged from photographs of the version before (`41345b936`), by day and by night, five moments each. The right column is written for direction A.

| Power | Now | It becomes |
|---|---|---|
| Skylift | A ruler-straight neon beam, a white blot, white spokes, glassy hoops. Houses turn white. | Still a teleport beam, as wide as the circle it takes, so its edge shows who goes. It is light in haze: shafts that turn slowly round it, drifting haze, thin rays, dust drawn up, a white-hot heart with threads at its skin and surges running down it. Runes are written one after another on the ground along its edge, and two rings of runes come off the ground, hang turning against each other round it, and shoot up with those it takes. At the second place the ring of runes is written first, so one sees where they will stand; at level 5 it stays as long as they stand rooted. It adds light to the houses, the people and the paving instead of painting over them. Light climbs each person from the feet to the head, and they are drawn up thin; a thread of light marks the second place and bursts open as they arrive. |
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
| `PassageParts.dust_ring()`, `stones()` | Dust that rolls out, stones thrown up. |
| `PassageParts.dice()` | Stands in for what an old picture drew from the god's dice. |

| Power | Its own shaders | What went |
|---|---|---|
| Skylift | `lift_beam` (its far and near halves, its heart and its light on the ground) | blot, spokes, hoops |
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
| Skylift, as an opening (not kept) | 10.1 | 9.4 | 9.2 | 8.7 | 583 | 290 |
| Mirrorfold Passage | 9.4 | 7.9 | 8.9 | 7.5 | 312 | 315 |
| The Folded Ward | 15.4 | 8.6 | 14.8 | 7.8 | 684 | 386 |
| Door to the Deep | 10.6 | 8.3 | 9.9 | 7.5 | 392 | 303 |
| Hellmouth Spark | 10.1 | 8.6 | 9.1 | 7.8 | 389 | 383 |
| Hound Gate | 9.9 | 7.9 | 9.1 | 7.3 | 361 | 361 |
| Windfall | 11.3 | 9.8 | 10.5 | 9.0 | 481 | 481 |
| All Roads Lead Here | 12.5 | 8.7 | 12.1 | 8.2 | 600 | 413 |
| Doors of the Dead | 14.1 | 12.1 | 13.0 | 11.0 | 584 | 527 |
| Heaven's Door | 12.7 | 10.9 | 10.6 | 9.7 | 598 | 501 |

**By night, after the merge with Decree** (`feat/staging` `047edbc29` with and without Passage's work, old and new in turn). Each power at level 1 unless it says
otherwise; the value is the middle one of the pairs, and the difference is the middle one of the differences within a pair.

| Power | Pairs | Mean old | Mean new | Difference | Draws old | Draws new |
|---|---|---|---|---|---|---|
| Skylift, as an opening (not kept) | 7 | 6.41 | 6.33 | -0.15 | 601 | 317 |
| **Skylift, the wide beam with its runes** | 6 | 8.55 | 8.50 | -0.16 | 594 | 409 |
| Mirrorfold Passage | 7 | 5.79 | 5.77 | -0.01 | 350 | 319 |
| The Folded Ward | 4 | 9.85 | 6.03 | -3.80 | 736 | 432 |
| Door to the Deep | 6 | 6.98 | 6.31 | -1.07 | 433 | 337 |
| Hellmouth Spark | 10 | 6.15 | 6.01 | -0.17 | 416 | 413 |
| Hound Gate | 10 | 5.60 | 5.67 | **+0.09** | 382 | 384 |
| Windfall | 4 | 7.41 | 7.37 | -0.12 | 503 | 504 |
| All Roads Lead Here | 4 | 8.14 | 6.63 | -1.53 | 649 | 467 |
| Doors of the Dead | 7 | 9.25 | 9.09 | -0.26 | 647 | 591 |
| Heaven's Door | 6 | 8.86 | 8.98 | -0.18 | 620 | 522 |
| The Folded Ward, by day | 4 | 10.27 | 6.41 | -3.77 | 695 | 397 |
| All Roads Lead Here, by day | 4 | 8.27 | 6.79 | -1.48 | 615 | 427 |
| Windfall's stones at level 5, by day | 4 | 7.67 | 7.32 | -0.34 | 584 | 566 |

The beam was timed on its own, later and on a slower hour of the same computer (old: `feat/staging` `50211f81b`), so compare it only with its own old runs: faster in
5 pairs of 6, slower by 0.60 ms in one. Three pairs from half an hour earlier are left out of the table, because the computer was uneven then (the same version took 9.6
to 12.7 ms): in them the beam was 0.13 ms faster, 0.75 and 4.09 ms slower. The beam was not timed by day. Two small changes to its night colours came after the timing.

Hound Gate is the one power that stays slower, by 0.09 ms in 8 pairs of 10 (1.6 %). Not timed: level 5 of the other nine powers.

**What made four of them slower at first** (Skylift, Mirrorfold, Hound Gate, Doors of the Dead, by 0.3 to 0.4 ms), found by leaving out one part at a time in one window:
telling 34 houses a pane the glass's numbers in every frame, of which 7 or 8 ever showed (0.27 ms); building the wind anew in every frame (0.13 ms). Pictures made
of many small pieces are now built 30 times a second (`PassageParts.Beat`), materials are told only what changed, and a house whose image cannot reach the pane has
none. Old and new drew the same pixels: 528 settings of the five shaders, 144 moments of the wind, 72 panes.

**What a picture may ask.** `EnemyField.in_radius()` and the other area questions wake the soldiers of a battle who stand in ranks. Skylift's figures of light and
Mirrorfold's images first asked that way while they were drawn, and 16 recorded Crusade battles of Passage ran another way (the checks in a town never showed it: a town
has no ranks). Pictures ask `fighters_in_radius()`, which wakes nobody; `tests/test_passage_looks.gd` holds them to it. In a battle the men in ranks are therefore not
seen turning to light before the beam takes them.

**Shaders built during a cast.** A test that rebuilds the town in its first second cuts `FxParts.prewarm()` short, and the shaders at the end of its list are
then built at the first cast: one Folded Ward run froze for 330 ms that way. With the warm-up finished, as in a mission, the Ward builds none. All Roads still
builds one (a frame of 51 ms, the first time on a computer): its roads are a mesh, and the warm-up draws only squares. The driver keeps the result.
