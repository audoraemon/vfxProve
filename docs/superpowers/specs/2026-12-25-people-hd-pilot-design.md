# Sharper people and animals

Date: 2026-12-25. Status: the pilot was approved and played; the user then chose the size, kept the softer lamplight and asked for the whole
town. Nothing lands before the user has seen every design and played it.

## Why

People are 17 px tall today. At the play zoom a face is two or three pixels, so the player can hardly see what a person does or feels. The first
idea (finer pixels than the houses) was refused: it did not fit the buildings.

## What

- Figures painted 22 px tall (a child 18) and drawn at three quarters (`PeopleArt.HD_SCALE`), so they stand as tall as the people did before. At
  full size they looked too big beside the houses (play test). The world is drawn at the screen's own resolution, so no painted pixel is lost.
- Pose first, face second: bigger head and hands, one dark outline, muted town colours, light from the upper left.
- The cast: all 21 town designs (13 citizens, 4 soldiers, 4 children), five dogs and five cats. The prophet and the war's figures keep today's art.
- Lamplight on a figure is eased near a lamp (`DummyEnemy.lit()`), so a face under a lamp is no longer washed out. This is for everyone, with the
  new art or without it.
- The closest zoom goes from 1.6 to 2.4.

## Approaches considered

1. Finer pixels than the houses (twice the detail). Refused by the user: it clashes with the buildings.
2. The same grid, a taller figure (chosen for the pilot): the faces read, but people stood too big beside the houses. Drawn at 75% it was approved;
   85% was offered too.
3. Today's size with better poses. Least change, least gain.

## How

- `assets/pixellab/people_hd/` holds the frames, one atlas (32 px cells) and its manifest, packed by `tools/dev/make_people_hd.py`.
- `PeopleArt.hd` is on by default (user, 2026-12-25). `-- --sprites=today` goes back to the old people and animals. `-- --sprite-scale=0.5..1` tries another size.
- `tools/dev/make_people_hd.json` says which drawn clip makes which move. Designs that move alike share a cast (`_citizen`, `_spearman`, `_child`,
  `_dog`).
- The shepherd and four of the cats are recolours (`tools/dev/recolor_animal.py --hd`).
- Every figure is placed by `PeopleArt.dst()`, which knows the size.
- A design the new atlas holds is drawn from it (`PeopleArt.in_hd()`); the others come from the people and war atlases as before.
- A move not drawn keeps the fallback a person has today.
- What is drawn over a head (marks, crown, flames) is raised by `PeopleArt.extra_height()`.
- `Animal.sheet()` takes the new sheet of a breed when there is one.

## Checks

- The game without the flag: the same tests as today, all green.
- With the flag: every design has all its frames inside the atlas, with its feet in the cell.
- Frame rate: the same night with and without the flag, in one worktree.

## Not included

- The war's figures (crossbowman, footman, pikeman and the rest) and the prophet. They need their own yes, with the cost.
- Mood marks over the head: offered, not chosen.

## Where the drawings are

PixelLab characters, for more moves later (v3, 8 frames, south-east and north-east; the other two directions are mirrored):

| Design | Character |
|---|---|
| resident_a | `16e4aa14-f5be-4406-b152-8c4dde1f2054` |
| resident_b | `17a82c08-60b1-46b3-99ec-5c3ca7824f0b` |
| merchant_a | `d12c9f3c-4c29-40b8-9f51-348f9b82552a` |
| merchant_b | `1b190d09-c84d-415f-bfb0-5c3a32a7d81e` |
| craft_a | `0cefdd1f-76cd-4354-a9b0-1e3e336e47c7` |
| craft_b | `14dd0cee-d502-48ac-aeea-2722b8f341fc` |
| laborer | `b0916724-76ee-40c1-ac89-c08e1e2df9a2` |
| caregiver_a | `d0dca45c-67c4-40ab-8f47-32a4088cf71e` |
| caregiver_b | `fa5b2d26-9315-4b8d-8759-0130ecc44d9a` |
| farmer | `2f4c10e4-a67d-43f7-a59a-6ec62ed93b82` |
| bellkeeper | `3bbb7405-3a53-4383-9872-ce4b502695bd` |
| engineer | `bfa6fec9-6b1d-4de8-8da3-6e7512d460bb` |
| clergy | `9938e40c-52fa-44cc-b8d4-a6ef1edf7ca7` |
| guard | `30f4ad44-5ef6-4028-8585-978d9677d590` |
| marshal | `96ef2a3e-7f8e-408c-bf5e-8e94877678f2` |
| escort | `1b6dd3dd-f7d9-4aae-8b14-34ec00771323` |
| rescue | `6653d3f2-334a-45c3-98cd-0d78ad3231c7` |
| child_a | `f111633e-0169-4682-8ece-4a908ed0499e` |
| child_b | `b26d305b-0b39-40cd-9df1-2eab7e2517fd` |
| child_c | `132a3969-da33-4910-b8c3-91c8aabdf292` |
| child_d | `4f55fb38-4ad0-4bb4-91b4-03baae5645e3` |
| hound | `410771ea-a2e2-4336-ae37-14c9b88be532` |
| terrier | `32f3d104-e334-480c-8160-632e0ea28493` |
| wolfhound | `c3321044-9405-4bf5-a39c-7e2705f34e6e` |
| spaniel | `ceb652c7-f3f9-4e0b-9ce3-513189f53caf` |
| tabby | `a21ccdb7-8158-4582-a1c5-6d25b1b221dd` |

## Frame rate (whole town, 2026-12-25)

The first whole-town bench drew 806 calls against today's 635. A person's shadow and rank were painted from today's atlas while his body
came from the sharper one, so each shadow split the crowd's draw batch. The sharper atlas now has its own white square and
`PeopleArt.paint_of()` gives each design the texture his body is in. Mission bench after that, two pairs, new art first:
636 against 636 draw calls, median frame 8.00 and 8.27 ms against 8.16 and 8.54 ms.

## The war's foot soldiers (2026-12-25)

The user saw one test soldier (the footman) in a real battle first, then all eleven designs, before their moves were drawn. Decisions:

- **Size 65%** (`"size"` in the manifest, times the town's 75%). At the town's size the ranks read as dark blocks from battle zoom.
- **Halcyon's host in pale steel** (`pale()` in `make_people_hd.py`): grey steel and blue-grey mail are lifted and warmed, so that the host reads white and gold from far off.
- **Our militia keep the key green** (`in_key()`): every green of theirs is one of the key's three shades, which a Crusade paints in the god's colour. The spearman has no sash on his
  back in the drawing, so `sashed()` paints one across his tunic in every pose.
- **The siege crew's rows** (push, haul, load) are packed for the footman only; the atlas slot under his own is kept free for them. The loader's clip has five frames: he bends, lifts and
  holds the stone, and from `WarRig.LOAD_LIFT` on his arms are out and empty while the catapult draws the stone in flight. `WarRig.stone_hands()` has this art's own hand positions.
- **Shadows of the ranks** are painted from the body's own atlas (`PeopleArt.paint_of()`), as a Person's are.
- The knight, the champion and the riders came after them (next section).

Frame rate, the crusade bench after 45 s of battle, three pairs on one machine: 236 to 238 draw calls with either art; median 7.30, 6.86 and 6.93 ms against today's 7.10, 7.14 and 6.89.
The atlas grows from 3072 x 8704 to 3072 x 13056 (about 53 MB more video memory).

| design | PixelLab character | moves of its own |
|---|---|---|
| crusader_footman | 58a0bc93-8534-4662-aa2a-82661132eb24 | idle, walk, swing, fall, push, haul, load |
| pikeman | e6754c56-9ac5-41dc-9c72-470ebc445980 | idle, walk, swing, fall |
| crossbowman | 52f31583-630f-4df4-8bcb-bed5f3e77f59 | idle, walk, swing, fall |
| flagellant | d7803527-8168-48db-acf5-97c66dab3686 | idle, run, swing, fall |
| war_priest | a632d019-3321-4c07-ab16-3d851462bdbc | idle, walk, swing, fall, pray |
| standard_bearer | 1cecd0ac-c61d-4c2e-9a8c-11e6efcbabd7 | idle, walk, fall |
| shield_veteran | 78314385-8995-453a-9d44-775b9b081c53 | idle, walk, swing, fall |
| militia_spear | f5a31e7b-e010-4f9f-9817-ccb1ca090309 | idle, walk, swing, fall |
| militia_archer | 7282a94d-1994-46c5-92ab-6566f338a4d1 | idle, walk, swing, fall |
| zealot_brawler | 8fcdb25a-20a9-4915-a755-19435a963e2d | idle, run, swing, fall |
| prophet | cdae0be4-da30-48e8-b992-ebe175747058 | idle, walk, fall |

## The war's big figures (2026-12-25)

The mounted knight, the Halcyon rider, the riders' captain and the Champion. The user saw the four designs in a real battle beside today's, then approved the moves.

- **Size.** They stand on the field as tall as today's: the mounted three at 80% of their own pixels, the Champion at 70% (`"size"` in `make_people_hd.json`, times the town's 75%).
- **Their own texture.** `big.png`, 78 px cells, the foot at (39, 67): a lowered lance needs the width. The full table of 20 moves at this cell would cost about three times the memory, so a
  design's block holds only the rows of `"rows"` (idle, walk, run, death, swing, getup). `PeopleArt.rows_of()` (the tenth entry of `info()`) says which row of the block a move is in; a move that is
  not there shows the idle. Every place that turned a move's number into a pixel row reads that table now.
- **Colours.** The knight's gold crosses are brighter and at least two pixels wide (`gilded()`), because at 80% a thin line fades. The Champion's steel is as pale as the host's (`pale()`).
- **The knight is drawn facing west** (`"west"`): his mace shows on that side. The other side is mirrored, as for everyone.
- **A blow shows for 0.35 s,** so the swing rows keep six frames only: wind-up, hit, follow-through. A third item in a clip's entry names the frames of the back view where they differ.
- **Nobody glides.** A design with no walk of his own walks with his run, and one with no run runs with his walk, as in today's art (`stand_in()` in `make_people_hd.py`). The foot soldiers
  landed without this rule in d71ff17c: the flagellant and the brawler walked, and the other nine ran, on their standing picture. A film of the riders in a battle showed it; the still
  pictures had not. `test_people_hd`'s `_gait()` holds it now, and the eleven rows are repacked.
- **The riders gallop with the lance lowered** and stand with it upright, as today's do. The lowered pose was drawn first and used as the first frame of the gallop and the thrust.

Frame rate, the crusade bench at level 6 after 172 s of battle (the knights are on the field), old and new art side by side on a busy machine: 259 draw calls against today's 257, median
22.5 ms against 24.5 ms: no cost seen. `big.png` is 4992 x 1880, about 38 MB of video memory.

Drawing them took 30 generations for the designs and 46 for the moves (`pixminimax`, one a direction; the Champion's walk is v3).

| design | PixelLab character | moves of its own |
|---|---|---|
| holy_knight | d73e7929-185b-4fbf-bb27-2fe673a1b322 | idle, walk, run, swing, fall |
| halcyon_rider | 625fe026-f38a-49d8-8d99-bebe4e8e0873 | idle, run, swing, fall |
| halcyon_rider_captain | 71a9ff1e-a66b-4f18-ba61-c5209d4c85a4 | idle, run, swing, fall |
| champion | 158fd559-6938-409a-89d8-1706ddaaa968 | idle, walk, swing, fall |
