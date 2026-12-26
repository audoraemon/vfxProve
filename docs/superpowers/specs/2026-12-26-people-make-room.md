# People make room for each other

## Why
The user saw people drawn on top of each other. Counted in a calm town: 30% of the people on screen stood too close to another to tell apart,
8% on exactly the same spot, up to four deep. The rules send everybody who visits one stall, well or guard post to one shared point, and
all who walk one street along one line.

## What
`ElbowRoom` (`src/game/crowd/elbow_room.gd`) has everyone on the screen look about him 5 times a second, and draws him a little aside of where
he is (`DummyEnemy.elbow`, in pixels), the way people do it:

- Somebody who walks looks up to 2 seconds ahead. If he would run into somebody, he drifts to the nearest free side, or hangs back a little,
  at no more than 42% of his own speed. He keeps to his choice while it serves, and goes back to his own line when there is nobody about.
- Somebody who arrives where another already stands walks straight to a free place beside him.
- Who stands is never moved by one who walks. Of two who stand on one spot the later comer takes a few steps to a free place, once, and faces
  the way he steps.
- For the moment of passing, two people need 90% of the room they need to stand beside each other.
- Everybody who walks a street keeps a line of his own beside the route (towns only).
- Nobody is drawn farther than 1.5 bodies from where he stands, nor on ground one cannot stand on.
- People in a conversation, asleep, frozen, knocked down, standing in a rank, on a deck, at an engine or under a load keep their place. Others go
  round them.
- In a battle the rules make men in the press step to and fro about one spot. Who gets nowhere counts as standing there, and a man takes his exact
  place in the rank only when he has halted for 1.5 s.

### Why not simply push people apart
The first version (landed 2026-12-26, 44d8446f) moved two people once they touched, at up to twice their walking speed, and let them go back
to their line at once. In pictures nobody overlapped. In motion people looked as if they shoved each other out of the way (the user saw it the
same day). Counting overlaps does not see that, so there is now a second measure, of motion. "Shoved" is time a walker is drawn moving sideways or
back at more than 55% of his own speed. "Wobbles" are turns from one side to the other in a minute of walking.

| Calm town, 30 s | No elbow room | First version | Now |
|---|---|---|---|
| Shoved | 0% | 22.8% | 4.2% |
| Legs walk, but he gets nowhere | 0% | 7.1% | 1.0% |
| Wobbles a minute | 0 | 30 | 8 |
| Standing people take steps, seconds a minute | 0 | 3.9 | 2.3 |
| Too close to another | 31.1% | 2.2% | 5.3% |

| Level 6 crusade, 60 s to 135 s | First version | Now |
|---|---|---|
| Shoved | 10.2% | 4.1% |
| Wobbles a minute | 19 | 12 |
| Too close to another | 2.5% (19.5% without) | 6.2% |

A few more people brush past each other than in the first version. That is the price of never moving anybody by force.

It costs about 0.2 ms a frame with 160 people on the screen (the first version: 0.15 ms).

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
- `tools/dev/people_pass.gd` measures how people look in motion: shoved, on the spot, wobbles, steps while standing. Change nothing here
  without it.
- `tools/dev/people_pass_film.gd` films the busiest meeting place, the same people at the same moment in every version.
- `tools/dev/people_apart_shots.gd` takes pictures of one moment with and without, and measures what a look costs.
