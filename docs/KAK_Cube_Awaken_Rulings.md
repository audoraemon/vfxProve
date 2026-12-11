# KAK Cube Awaken: rulings

The Cube: Awaken as a maze rite. Every `Ruling:` line of the plan, and any made while building, is kept here.

## Task 1: pocket cities

- The Cube is a pocket, not a town: `City.IDS`, `City.ids()`, Conquest and the DEV tab's town list never list it.
- The pocket city id equals the chamber id and the mission id (`cube_t1`); later chambers add `cube_t2`... to `City.POCKETS`.
- A pocket switches the town's systems off through `CityDef.pocket()`: no Citadel, no decor, shrubs or border woods in `Town`; no
  guard-board duty (the duty fields stay null, `GuardJobs` stays empty), no Suspicion (`Suspicion.off`), no children, no animals in
  `Crowd`; a death there raises no alarm, sweep or keeper. The bell network and alarm manager stay but nothing feeds them.
- `CityDef.fixed_look()` wins over `--look=` and the override (`Mission.pick_look()`): a pocket is always night.
- Until Task 3 builds `CubeCity`, `City.by_id(&"cube_t1")` reports an error and answers Aldermere so the build compiles.

## Task 6: growth, believers, the Believer Gate, the HUD lines

- Believers are fearless in the Cube (they came to chant) but not immune: the god's own damage kills them, visibly. They are director-owned
  citizens held by an absolute compulsion at their seat (kneeling once there), so a cast's fright does not move them.
- The pace warning uses the seated chanters' rate as if the stone were dark (the lit stone has its own line); shown in Fight only.
- A hopeless rite (no believer, no reserve) runs to dawn as §5.2 says; the HUD says `THE TREE IS NOT GROWING - NO BELIEVER CHANTS` and Abandon
  stays open.
- R5: the Believer Gate switch is G (it cycles) or a click on a Believer Gate; B stays Mission's believer view. Both work in Plan and in the Fight.
- R15: with no Might gauge (the draft mode, `GodNight.draft`) the Believer Gate cannot move in the Fight (`THE BELIEVER GATE MOVES ONLY WHILE YOU
  PLAN`); with a gauge it costs `switch_cost` (10) through `MightPool.can_pay`/`pay`, and a short gauge gives `NOT ENOUGH MIGHT`.
- Replacements: the timer runs only in the Fight and only while a seat is free and the reserve lasts; it resets to 0 when a replacement
  appears, so two deaths at once give arrivals 4.0 s apart. A replacement takes the lowest-numbered free seat. If the open gate has no walk
  route to that seat (a raised gate between), the other gate is used. In Plan the walkers stand still (a zero pace hold) and spawn nobody.
- R7: the HUD shows the director's lines through `MissionDirector.hud_rows()` (empty by default), always, collapsed too; a line `NAME n%` is
  drawn as a bar behind its text (`Hud.bar_fraction`). The dawn clock has no row of its own; `DAWN m:ss` is the first of those lines.
- R4: `CubeDirector.report()` is `{"rite": {"id", "growth", "stage", "parties"}}`.
- R2: `CubeDirector.quiet` (tests only): Begin sends no party once Task 7 lands.
- Growth is ripe at 99.999 (float drift over 2100 steps must not hold back a win); a ripe tree is WON, dawn with it unripe is LOST.
- The Begin plate hides until the intro ends (and with the interface hidden or a panel open) and answers only when the keys would; a world
  click while the mouse is over any HUD control (including the plate) is the HUD's, never a gate's.

## Task 7: Halcyon's parties

- A party is the file soldier, inquisitor, soldiers (one every `spawn_gap` 0.5 s on fixed offsets across the entrance lane, one apart); they all
  stand there until the last is in (at most 3.0 s for 6) and then march together. Everyone walks at `chamber.pace`; no random number is drawn.
- Roles: the first soldiers of the file are the blockers (1 for 3-4 soldiers, 2 for 5), the rest stand the ring (angles 200, 340, 270, 160,
  20, 110 degrees, radius 3.4 from the tree, clear of the stone). All march hurrying to their place; a ring man goes for the chanters once he is
  within 8 of the tree. Blockers kill the replacement nearest the open gate within 7 of it; they move when the player switches the gate.
  A blow is 0.5 of a citizen's health (two swings), so a kill takes about 1.6 s.
- Cube roles, not town ones (§11): `add_soldier` soldiers with `post_group` -1, corps NONE (no guard job or duty takes them; the director's
  `busy()` holds them). The gold tabard is a look only: `Person.tabard_tint` (alpha 0 = the town's), not corps KNIGHT. The inquisitor is a
  citizen with a clergy profile (cream robe), `answers_lure`, on DUTY.
- Lighting: he must be within 1.8 of the stone on DUTY, calm and not held by a power for `light_seconds` 3.0; the count goes on while he stays
  within 2.4 (a shuffle on the edge of the first circle does not restart it). Leaving, a fright, a hold or death puts it out
  (`THE LANTERN STONE GOES OUT`); coming back, it takes 3 s again. `lighting_left()` is -1 when nobody is lighting.
- A frightened inquisitor (panic, flee, or a running Voice compulsion) is not ordered on; reaching an entrance (within 2.0 of its spawn) while
  frightened he leaves alive (`fled()`); calm again (RECOVER/CALM/OBSERVE not held) before that, he marches again. A soldier held by a power is
  not ordered; the hold's own return takes him back to what he was doing.
- R6, the flee rule (`CubeDirector._flee_rule`, set in `_begin()`, cleared in `teardown()`): FLEE_RUN (9) along the walk-grid road to the nearest
  entrance by road (west on a tie); an entrance whose first FLEE_RUN would bring him closer to the tree by road is skipped; with none left he stays.
  `Person._flee_local` (panic) now asks `crowd.flee_point` too (neutral when no rule is set), beside the Voice flee and `_dash`. Everyone is
  covered by the rule, believers included (they are held absolutely and do not run).
- The party is ended when nobody is left in the maze (the inquisitor dead or out and every soldier dead or out). With the inquisitor gone the
  soldiers retreat to the nearest entrance by road (`_inq_gone`), and are out within 2.0 of its spawn. The night then returns to Plan with the
  banner `THE PARTY IS BROKEN - PLAN THE NEXT`; the next Begin sends `party_at(parties_sent)`.
- Stuck (§6.3): every 0.5 s each member's road to his goal is looked at (the inquisitor the stone, a working soldier his place, a retreating one
  his entrance); with none for `stuck_seconds` 8.0 he becomes a retreater (walking out by the nearest entrance with a road), and a member
  who reaches no entrance is removed at once. When the grid version changes, REROUTE_PER_STEP (6) members are sent again each step.
- Route dots: in the Fight the layer draws no route (they froze after Begin); a marching party is the signal, and Plan draws them again.
- Tags: INQUISITOR (red, edge arrow, ring = the lighting count; full while it burns), the soldiers small pips with no arrow, the stone
  LANTERN STONE / BURNING; the strip row `The Lantern stone is lit` counts the 3 s.
- Pace: `chamber.pace` is 1.1, not 0.62. A marcher covers about 0.72 of Person.PANIC_SPEED x pace along the road (1.27 units a second at 1.1);
  with the longest legal gate set ([0,1,2]) the west road is 240 units, 233 s at 0.9 and the tree ripens at 210 s before anyone arrives. At 1.1
  the first inquisitor lights the stone at about 178 s (tree 89.6%) and doing nothing loses. Task 12 tunes from here (the plan's order does not
  include pace; stones or the road are the other levers).
- `CubeCity.long_steps()` is true (the capital's rule): without it a step longer than 0.05 overshoots a waypoint and the walker rocks about it
  for ever (a marcher stood still on a corner at pace 0.9).

## Task 8: the §7.3 powers in the maze

- Thornwall's length (`CubeDirector.thorn_length`): at a walkable point whose two sides across `dir` both meet a wall within one pitch (4.5), the
  walkable width there plus 2 x `WalkGrid.CELL`, capped at `chamber.pitch` (4.0 in the first corridor, 3.0 walkable). Anywhere else (the court,
  along a corridor, off the map, on a wall) the usual 3.0. The wall's ends sink into both maze walls, so the grid is closed across the corridor with no gap
  (tested at the cast length, R16). A Thornwall may close the last route for its 25 s (§7.3); a raised gate may not be broken.
- Voice of God's flee and the Wisp need no code: the flee rule (Task 7) and `answers_lure` already do it. They are tested by direct cast with
  `GodTree.dev_fill` (Voice is dominion tier 5, the Wisp dominion tier 2, Thornwall in no row: a level-10 god cannot cast them in the Cube; Task 9 checks Tier 1).
- Tornado, Cinderfall and Earthshatter cast on a wall and on a raised gate leave every wall and gate cell solid and add or remove no structure.
- P5 fixed (it was a real bug, hidden by a vacuous test): a frightened man for whom the flee rule says "stay" kept walking the road he was on
  (the march to the stone), so a 10 s fright took the inquisitor 12 road units closer to the tree. `Person._scurry` now follows the flee rule where
  one is set (a hop along its road; on "stay" the goal is dropped and he holds). Without a flee rule (every other city) it is unchanged. The `_stay`
  test re-scares him as a danger that stays would, and asserts he was PANIC or FLEE for at least 2 s.
