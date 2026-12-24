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
