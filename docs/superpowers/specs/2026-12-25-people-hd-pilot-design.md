# Sharper people and animals: the pilot

Date: 2026-12-25. Status: approved by the user (look and pilot), nothing lands before the play test.

## Why

People are 17 px tall today. At the play zoom a face is two or three pixels, so the player can hardly see what a person does or feels. The first
idea (finer pixels than the houses) was refused: it did not fit the buildings.

## What

- Figures 22 px tall (a child 18), drawn on the houses' own pixel grid: one art pixel is one world pixel, never scaled or smoothed.
- Pose first, face second: bigger head and hands, one dark outline, muted town colours, light from the upper left.
- The pilot cast: resident, guard, priest, child, one dog, one cat. Everyone else keeps today's art.
- The closest zoom goes from 1.6 to 2.4.

## Approaches considered

1. Finer pixels than the houses (twice the detail). Refused by the user: it clashes with the buildings.
2. The same grid, a taller figure (chosen): the faces read, and people match the houses.
3. Today's size with better poses. Least change, least gain.

## How

- `assets/pixellab/people_hd/` holds the frames, one atlas (32 px cells) and its manifest, packed by `tools/dev/make_people_hd.py`.
- `PeopleArt.hd` turns it on. In the pilot that is the flag `-- --sprites=hd`; without it the game is unchanged.
- A design the new atlas holds is drawn from it (`PeopleArt.in_hd()`); the others come from the people and war atlases as before.
- A move not drawn keeps the fallback a person has today.
- What is drawn over a head (marks, crown, flames) is raised by `PeopleArt.extra_height()`.
- `Animal.sheet()` takes the new sheet of a breed when there is one.

## Checks

- The game without the flag: the same tests as today, all green.
- With the flag: every design has all its frames inside the atlas, with its feet in the cell.
- Frame rate: the same night with and without the flag, in one worktree.

## Not in the pilot

- The rest of the town (17 more designs, the soldiers' other corps, the war's figures). That needs a new yes, with its cost.
- Mood marks over the head and the lamplight limit: offered, not chosen.
