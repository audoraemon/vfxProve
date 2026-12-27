# KAK Crusade War: marching and turning like men (design)

Date: 2026-12-27. Branch: `feat/crusade-march` (from feat/staging 3b498944). Follows the Battle Line (CW4 round 2).

## 1. Why

The user played the Battle Line. The fighting is approved. The marching is not: "when they marching and rotating it's looks so strange the way they keep line
together and rotate like in the circle". They asked for research into how real armies turned, and for the game to do it that way.

One traced battle (Capital, level 7, seed 1, day, no god, the first 190 s; `tools/dev/march_trace.gd`, a sample every 0.5 s) shows three causes:

1. **A block turns as one plate.** Every man's place is the block's lead plus an offset turned by the block's facing, and the facing is turned a little each frame round the middle of the
   front row. In a turn of our companies 40 % of the walking men go backwards and 64 % are drawn facing another way than they walk.
2. **A column has one drawn facing.** When its head goes round a corner, every man to the last row is drawn facing the new way while he still walks the old one: 39 % of the walking men in
   Halcyon's turning columns.
3. **Nobody is ever late.** Each man is exactly on his place in the grid in every frame.

## 2. What real armies did

- A formed body turned on a man at the END of its front, never on its middle, so everyone else walked forward. (Asclepiodotus, Tactics X.4, writes of the whole body moving "like the body of
  one man"; his editor notes that the larger turns were for the drill ground, not for battle.)
- US Infantry Drill Regulations 1911, 118 and 119: the pivot man faces the new way and marks time or takes the half step; the others walk slantwise to their places beside him and face front
  there; the full step is taken again when the last man has arrived.
- The same book, 118, 180, 181: in a column each row turns on the same ground, one after another; the rows behind march straight on until they reach it.
- Men in the rear keep their place by the men before them, so the body flexes (Bret Devereaux, acoup.blog, 2022-06-17; he marks this as his own reading).

## 3. Approaches

| | What | For | Against |
|---|---|---|---|
| **A. Each man walks (picked by the user, 2026-12-27)** | The block takes its new front; each man walks from where he stands to his new place, in his own time | No plate at all; follows the drill book; the ranks can already walk on their own feet | Men stand elsewhere during a turn, so battles must be checked again |
| B. Small groups | Groups five wide turn one after another and join up again | Looks trained | Each group is still a small plate; groups inside a block are new code |
| Drawing only | Turn as today, draw each man facing the way he walks | Battles stay the same | The plate still swings; it does not answer the request |

## 4. The design

**M1. A man faces the way he walks.** A man of the ranks who walks more than 45 degrees off his body's front is drawn facing his own way, and faces front again once he stands in his place. A small
step (under one row: closing up, giving ground before a foe) keeps his face to the front. In a column each row faces the way the road runs where that row stands.

**M2. A block that turns takes its new front at once, and its men walk there.** When a body standing abreast must turn by more than about 20 degrees, its places are laid out for the new front in
one go. Each man starts after a short wait of his own (up to about half a second, those near the pivot first), walks straight to his place at his own pace (about a tenth faster or slower than the
next man) and faces front there. Below 20 degrees the front eases round as today: over so small an angle that reads as dressing.

**M3. The pivot is the end man on the side it turns to.** This holds for a body that chooses its own ground (Halcyon's blocks and plain squads). A company of ours, or a half, has its place set by the
line: its men walk to that place wherever it lies, and those whose place is behind them turn about, walk there and face front again.

**M4. The body waits for its last men.** While more than a few of its men are still on the way, the lead goes at the half step. It goes on at the full step when they have arrived. A turn must
not take longer than it does today by more than a fifth.

**M5. A column goes round a bend row by row.** Each row turns on the same ground. The inner man steps short, the outer man falls a little behind and catches up on the straight.

**M6. A marching column is not a ruled grid.** Each man keeps a small, fixed difference from his exact place while he marches (up to about a tenth of the space between men). A body that stands
formed dresses to its exact places.

**M7. Fighters and ranks alike.** The front men (full figures) and the ranks behind them follow the same rules, so no seam shows between them.

**M8. A foe at hand comes first.** A man who meets a foe on the way fights him as today. A body that is already in contact does not take a new front in one go; it turns as today. That he fights where he is
met holds for bodies that press or hold. A body that charges is a fight: once it is in contact its men go on with it, as today (ruling MA-14).

## 5. What does not change

Army sizes, waves, health, blows, commanders, the fronts of 150 and 50, the speeds of men, when a body decides to turn and which way, the line's rules (step out, meet, turn in, walk home), engines,
hazards, riders and loose mobs. The stepping to and fro in the press belongs to the Visual Upgrade session. No new art.

## 6. How we know it works

- The trace again, same battle: at most 5 % of the walking men are drawn facing another way than they walk while a body turns (64 % and 39 % today), and at most 5 % walk backwards to their own
  facing (40 % and 13 %).
- No man goes faster than the run allowed today, and nobody jumps (the speed audit stays green).
- Pictures and a short film of the same turns before and after, looked at before anything is shown to the user.
- The 258 battles on GitHub hold their limits. If one does not, the turning is changed, never Halcyon's numbers.
- The war suites, the full suite and all references on GitHub; the crusade references recorded anew and proven against the gate.
- The frame rate on the screen, by turns in one worktree: at most 10 % slower than staging, the mean and the slowest 1 %.
- Two launchers for the user (the Capital and Aldermere).

## 7. Left to the builder

The exact waits, paces and small differences between men (tuned on film); whether M2 uses the ranks' own feet (`loose`) or the step to a place (`walk_from`), by what costs less on the screen; how a second
turn that comes during the first is joined to it (each man goes on from where he is).
