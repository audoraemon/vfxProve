# Work in their hands

2026-12-31. The user saw farmers in the fields who held their tool in the wrong place, and asked to fix every strange animation. Approved the same day:
new drawings by PixelLab, up to 120 of them (79 used).

## What was wrong

- The `work` clips of the townspeople were drawn without saying what is held: a farmer had a stick beside his leg, a smith a hammer in the air.
- The reaper, the shepherd, and whoever split wood or swept had no drawing of their work at all. The tool was painted over another move, so the scythe
  came out of the reaper's chin and the broom began at the face.
- Seen from behind, those who throw water threw it from empty hands.

## What there is now

| Move | Who | Shown |
|---|---|---|
| `trade` | farmer (hoe), merchants (account book; red cloth), craftsmen (hammer and hot iron; clay pot), laborer (sack), clergy (holy book), bell keeper (broom), engineer (plan) | at their place of work |
| `work` | everyone, now with empty hands | at a stall, filling a bucket, at the flowers, the beds, the hens and the washing; a farmer at the mill |
| `chop` | resident, farmer, laborer, smith, merchant, engineer | splitting wood in a yard |
| `sweep` | both residents, both caregivers, merchant, potter (the bell keeper sweeps with his trade) | before a door |
| `crook`, `lean` | the shepherd | walking and standing with the herd |
| reaping | the reapers in the far fields | mowing (12 pictures, both ways), and the scythe on the shoulder |
| `douse`, back view | 13 townspeople, 4 kinds of soldiers | throwing water, seen from behind |

- The watchman and the Mayor only wear the looks of the bell keeper and a merchant, so they do not do that trade.
- Chores with a tool go to those who are drawn with it. Which people do chores is chosen by the chores' own dice; no die of the town is thrown.
- What a person holds is never dyed with the clothes: tools have colours of their own (`"tool"` in `make_people_hd.json`).
- All of it is drawing. No rule, mission, or recorded run changes. `-- --sprites=today` still shows the old art with the painted tools.

## Where it is kept

`tools/dev/make_people_hd.py` packs it. `trade` lies in the row of a move that only soldiers have; the chores and the shepherd lie under the atlas
(`"annex"`), and the reaper beside the cheers on cells of 48 pixels. The atlas grew by 384 rows (13 600 in all; the limit of a texture is 16 384).
To add a clip later: `make_people_hd.py --import <design>=<folder> --states <moves>` leaves the design's other pictures alone.
