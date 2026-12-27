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
| Shoved | 0% | 22.8% | 2.2% |
| Legs walk, but he gets nowhere | 0% | 7.1% | 0.6% |
| Wobbles a minute | 0 | 30 | 9 |
| Standing people take steps, seconds a minute | 0 | 3.9 | 2.2 |
| Too close to another | 31.1% | 2.2% | 5.0 to 6.3% |

| Level 6 crusade, 60 s to 135 s | First version | Now |
|---|---|---|
| Shoved | 10.2% | 3.6% |
| Wobbles a minute | 19 | 12 |
| Too close to another | 2.5% (19.5% without) | 6.0% |

A few more people brush past each other than in the first version. That is the price of never moving anybody by force.

A walker who found nobody in his way for the next two seconds looks only every other time. That saves a fifth of the looking, at the same quality.

## Walking smoothly
The user still saw people shake as they walked ("I want movement to be smooth"). Four causes, all fixed:

| Cause | Now |
|---|---|
| People were placed on whole art pixels, 2 to 6 pixels of the screen, x and y at different moments | On the screen's own pixels (`DummyEnemy.screen_px`) |
| A calm person moves in every second frame, and misses a step at a bend | Moved in every frame at an even pace; bends are rounded, missed steps bridged (`Person._walk_evenly`, at most 6 pixels beside his feet) |
| Front or back view hung on rounding crumbs of the direction | He turns only when the direction clearly changes (`_walk_face`) |
| A new route begins with a step back to the middle of the cell | He is drawn on the straight line to its second waypoint, and is there when the rules are (`Person._short_cut`) |

| Zoom 2, 1080p (`people_smooth.gd`) | Before | Now |
|---|---|---|
| Unevenness, share of a step | 150% | 38% |
| Hitches a minute | 37 | 2.1 |
| About-turns a minute | 10 | 1.8 |

It costs 0.2 to 0.4 ms a frame with 268 people on the screen. `--no-smooth-walk` turns it off in a played game, `--smooth-walk` on in a
scripted one.

The straight start was a change of the rules at first: people arrived a moment earlier. That moved every mission record and broke 34 checks of battles, guards
and missions, for something only the eye minds. So the rules walk as they always did, and only the picture takes the short cut.

### Feet on the ground
Some children seemed to float. Four causes, all older than this work and easier to see once people moved evenly:
- The blond child's whole walk was drawn 1 to 2 pixels above his shadow, and single pictures of ten others 1 pixel. `make_people_hd.py`
  (`grounded()`) now sets the feet of every picture on the ground. Nothing was repainted. `test_people_hd` allowed 2 pixels of air; it allows
  none now.
- Every figure had the same shadow, 9 pixels wide and half a pixel to the right, with its middle at the front edge of the soles. By day and by night
  it was moved one more pixel to the right. Under a child most of it lay beside and before the feet. The packer now measures where each design's
  feet are in each move and how wide its shadow should be (`feet` and `under` in the manifest), and `PeopleArt.under()` lays it there: for people,
  for the ranks of the war and for the walking dead. A horse's is as wide as the horse. Dogs and cats have theirs under all four paws. By day and by
  night the shadow begins under the feet and reaches 2 pixels further to the right.
- Legs moved too slowly for the ground covered, most of all a child's, whose steps are small. `Person._legs()` fits them to the length of a step.

The films showed one more fault, not a matter of floating: the boots of nine designs (the brown townsman, the rescuer, the pikeman and others) were
drawn 3 pixels too long. Godot's `draw_texture_rect_region` holds a picture to its edges (`clip_uv`, on by default) in half precision, and in a sheet
13 056 pixels high that is up to 3 rows off, so the lowest row was drawn four times. Every picture from the people's and the war's sheets is now
drawn with `clip_uv` off; nearest sampling does not need it. `tools/dev/people_sheet_check.gd` counts wrong pictures on the graphics card: 314 of 3072
with it on, none with it off. No headless test can see this, so `test_people_hd` checks that the calls are written that way.

## Pets, company and soldiers (2026-12-27)
The user picked these from a list of what else looks strange.

- **Dogs and cats beside people, not behind them.** A pet whose picture would show over somebody's shoulder is drawn a few pixels aside
  (`Animal.elbow`, given by `ElbowRoom`). One that sits gets up, takes a few steps and sits again. Hidden for a second or longer: 22-23 % of the
  counts before, 6 % now.
- **Pets go evenly.** A dog at heel is faster than its person, so it stepped in one frame and waited in the next, and it turned its head for a hair's
  breadth. `Animal.go_evenly()` lets the picture follow the place as on a soft leash (at most 9 pixels behind). Uneven part of a step: 79 % before,
  34 % now; turns to and fro: 136 a minute before, 14 now.
- **Pets that ran on the spot.** With its goal just behind a wall a pet took the straight walk and the way round in turns, for up to 57 seconds. Now it
  gives up when it has walked three quarters of a cell without leaving the spot. This is the one change to a rule here; the references have no pets.
  Only the town's own dogs and cats do so (`Animal.gives_up`): the dead that a power raises walk with the same code, and a reference moved.
- **People in company look at each other** (`Person.elbow_gaze`): a group at a well or on a square faces its middle, a shopper faces the stall. Turned
  away: 37-39 % before, 5-6 % now.
- **Soldiers keep their footing.** In the press a file is stepped back and forward by 0.2 cells at every look, four times a second. A soldier of the lines
  (`side` set, on a leash) is now drawn standing until his place is 14 pixels off or he truly goes somewhere, and he looks at his foe, or the way his
  squad faces, while he gives way. Share of 1.5-second looks spent stepping to and fro (level 6, seed 1): the enemy at his post 43 % before, 19 % now;
  our men in the fight 20 % before, 4 % now.
- `WarSquad._lock()` sets the men of a block on their places outside their own step. It does so through `Person.be_carried(to)`: for the rules he is there at
  once, in the picture he walks it. **New code that sets a soldier's `ground_pos` outside `Person.frame()` uses it too**, or he jerks.

- **Shoppers stand where they are seen.** The next row's awnings hid most shoppers. At most stalls a step of 5 to 17 pixels is enough
  (`CityDef.stall_steps()`, one for each stall), so a shopper is drawn that step beside his place; a second one stands beside him. Shoppers of whom less
  than a quarter shows, in the running game: 36 of 48 before and 18 now in Aldermere's market, 13 of 34 and 7 in the Capital's. Seven stalls of
  Aldermere's 30 have no place in reach from which one is seen: there it stays as it was. Moving the places themselves (tried first) sent every citizen
  another way: some forty tests failed and missions changed.

## Drawing only
The step aside and the smooth walk are drawing only: `ground_pos`, minds and random numbers do not change, and neither does what an area reaches. A mission played with it on ends with the same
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
- `tools/dev/people_sheet_check.gd` compares the people's pictures on the graphics card with the sheet.
- `tools/dev/people_smooth.gd` measures how evenly people move across the screen, in its own pixels.
- `tools/dev/people_pass_film.gd` films the busiest meeting place, the same people at the same moment in every version. With
  `--follow=child|grown|soldier|animal|run` the camera goes along with one walker after another. Look at the pictures: three times the numbers
  were fine and the user still saw a fault.
- `tools/dev/town_tidy.gd` counts pets behind people and people who turn their backs to their company, and takes pictures of the worst, before and now.
- `tools/dev/stall_spots.gd` measures how much of a shopper shows at every spot about every stall, for `stall_steps()`.
- `tools/dev/people_apart_shots.gd` takes pictures of one moment with and without, and measures what a look costs.
