# People make room for each other

## Why
The user saw people drawn on top of each other. Counted in a calm town: 30% of the people on screen stood too close to another to tell apart,
8% on exactly the same spot, up to four deep. The rules send everybody who visits one stall, well or guard post to one shared point, and
all who walk one street along one line.

## What
`ElbowRoom` (`src/game/crowd/elbow_room.gd`) looks at everyone on the screen 15 times a second and draws those who are too close a little
aside (`DummyEnemy.elbow`, in pixels):

- Somebody who walks goes round somebody who stands.
- Of two who stand, the later comer shuffles over, taking steps; after 1.5 s of shuffling he stays where he is.
- Everybody who walks a street keeps a line of his own beside the route (towns only).
- Nobody is drawn farther than 1.5 bodies from where he stands, nor on ground one cannot stand on.
- People in a conversation, asleep, frozen, knocked down, standing in a rank, on a deck, at an engine or under a load keep their place. Others go
  round them.
- A step aside is drawn as a glide, a little every frame.

Counted on the screen (`tools/dev/people_apart.gd`, and the same count in a level 6 crusade), people too close to another:

| Where | Before | After |
|---|---|---|
| Calm town | 30.0% | 2.4% |
| Town after a fright | 27.2% | 1.4% |
| Crusade, 60 s to 135 s | 19.5% | 3.4% |

## Drawing only
`ground_pos`, minds and random numbers do not change, and neither does what an area reaches. A mission played with it on ends with the same
checksum as its reference without it. It is off in headless and scripted runs (`--elbow-room` turns it on there, `--no-elbow-room` turns it
off in a played game).

One thing does go by where people are drawn, on purpose: a power that takes one person under the pointer (Whisper, Ember, Bound in Law, the
Dominion picks) takes the one the player sees there.

Rules for new code:
- Rules never read `position`: it holds the step aside. Whether somebody is in view is asked with `stand_px`, his place without it. (How
  often a person thinks hangs on that; the first version asked `position`, and every mission ended differently.)
- A mark, puff or line at a person's feet starts from `p.foot_px()`, not `Iso.ground_to_screen(p.ground_pos)`.
- What the player points at is picked by `p.seen_ground()`.

## Approaches
1. Drawing only (chosen): no balance change, no new references.
2. Give everyone a spot of his own in the rules (queues at stalls, rings at wells): truer, but it changes every mission's timing.
3. Push people apart in the rules (steering): the same cost as 2, and it can jam doors and gates.

## Tools
- `tools/dev/people_apart.gd` counts overlaps on the screen.
- `tools/dev/people_apart_shots.gd` takes pictures of one moment with and without, and measures what a look costs.
