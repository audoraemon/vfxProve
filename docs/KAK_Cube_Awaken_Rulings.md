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
  PLAN`); with a gauge it costs `switch_cost` (3 since Task 12 fix round 1; first guess 10) through `MightPool.can_pay`/`pay`, and a short gauge gives `NOT ENOUGH MIGHT`.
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

## Task 9: every Tier 1 ability checked in the Cube

The probe: `behaviour_check --scenario=cube_t1 --case=probe --god=<type>:1 --seed=1` (free play: no clock, Might or cooldown; two gates raised). For each of the type's two
Tier 1 keys and for each spot (`corridor`: the densest knot of a fresh party in the maze; `ring`: beside the first seated believer, the party stood round it;
`stone`: the Lantern stone, the party stood round it) it prints `CUBEPROBE key= spot= cast= in_wall= closer_to_tree= walls_ok= gates_ok= marchers_hit= believers_hit= inq= soldiers=
displaced= walled=`, preceded by a `key=none` control per spot (nothing cast, what the party does alone). A fresh party is sent for every cast. `in_wall` counts persons
the cast put inside a wall (no walkable cell within a cell's width); `closer_to_tree` is the mean road gain of those it moved further than a march could; `walls_ok` and
`gates_ok` are true when no wall cell and no raised gate cell opened. `--no-send-rule` runs the Cube without the Task 9 rule (the "before" below).

| Key (type) | In the maze | Verdict | Cube rule |
|---|---|---|---|
| smite (ruin) | kills what it strikes; beside the ring it kills chanters | pass | none. Believers it hits are the visible cost (brief ruling) |
| ember (ruin) | burns marchers (the inquisitor runs the flee rule out), fire on the floor; near the ring it burns chanters | pass | none. Same cost ruling |
| deathmark (death) | marks and kills one | pass | none |
| raise (death) | needs a body (a fallen soldier or chanter); zombies walk the grid and hunt the nearest living, chanters too near the ring; spirits drift through walls but are no person. Reproduced a script error: with two soldiers beside a zombie the first guard fells and frees it and the second reads the freed node in `Visitors._guard` (a typed `var a: Animal`); the same class as `_nearest`'s typed `skip` | fixed | `Visitors._guard` and `_nearest` take the possibly freed node untyped (neutral: they only stop erroring). Chanters bitten are the cost |
| doom (veil) | silent kill | pass | none |
| blight (veil) | no structure in the Cube: it takes the person under the click and sends him home sick; with no house he sits inside where he stands. A sick inquisitor stayed a living member for ever: the party never ended, the night never returned to Plan | FAIL | `CubeParty._here` leaves out a sick person (`home_sick`): a sick inquisitor is a gone one (soldiers retreat, party ends), a sick soldier no longer holds it open |
| skylift (passage) | lifts the knot and sets it down at `to`: with `to` by the tree the party landed closer by 40.1 road units (corridor), the inquisitor and soldiers at the clearing | FAIL | send rule (below): never set down closer to the tree by road |
| windfall (passage) | the heap line bars a corridor for its life like a Thornwall (§7.3); inquisitor answers its call to clear (a lure, allowed); every wall and gate cell stays solid; when the line goes the walls are as they were | pass | none (the probe's first `walls_ok=false` was my metric: heaps add solid cells) |
| noleave (decree) | holds a circle of 3.0; a man stepping out is set back to the circle's edge point, which in the maze is the trunk or a wall (`in_wall` 1 at the ring and at the stone) | FAIL | send rule at the law's set-back (`LawZone.step`) |
| breath (decree) | chokes inside its circle; no one in a wall | pass | none |
| whisper (dominion) | the whispered man walks to `to` by the grid; soldiers hear it (an order, not a lure, §6.2 unchanged); `to` may be the ring beside the tree or inside a wall | FAIL | send rule at the whisper's walk target |
| discord (dominion) | confuses the knot for 15 s, soldiers too; they are back in the party when it wears off (tested) | pass | none |

Rulings:
- Ruling (send rule, the one new neutral hook): `Crowd.send_rule` / `Crowd.send_point(person, want)`, beside `flee_rule`, unset everywhere but the Cube. It is asked by
  `Person.fold` (Skylift's and Mirrorfold's landing), `Person.whisper` (the walk target) and `LawZone.step` (the set-back at the edge). `CubeDirector._send_rule`:
  `want` on ground (nearest walkable cell); a move of more than `SEND_NUDGE` (1.0) that would put him closer to the tree by road than he stands is the flee rule's
  point instead (out along the road, or where he stands when neither way is safe); a nudge only needs the ground. No random number. The control cases of
  `test_cube_tier1_audit` show each misbehaviour with the rule cleared.
- Ruling (a sick person is out of the party): Blight on a party member leaves the Cube's party code to say what a sick man is; Blight itself and `Person.send_home_sick` are untouched.
- Ruling: Smite or Ember hurting the god's own chanters, and zombies biting them, stay as they are (brief ruling).
- No power was changed, no ability added; the three Cube-wide hooks (`flee_rule`, `thorn_length`, `send_rule`) and the director's own rules are the whole of it.
- The Voice, Wisp and Thornwall rules of Task 8 are not Tier 1 keys; they stay tested by direct cast.
- P6 (Task 8 review): `test_cube_powers` counts the successful casts of the no-break test and asserts one per power; its hand-reset of `rules._cooldowns` / `_playing` is gone
  (free play leaves no cooldown, a finished effect leaves no busy lock); `CD._world(keys)` gives the loadout a world is made with. `thorn_length`'s doc says it measures along `dir`, the wall's own line.

### Fix round 1 (review I1, I2, the set-back)
- I1, raise: reproduced in `test_cube_tier1_audit._raise` (a fallen soldier raised at the ring and beside the party, the inquisitor killed, the soldiers retreat and leave): `Trying to assign invalid previously freed instance`
  at `Visitors._guard` (several guards near one zombie; the first fells it). The `_nearest` freed-`skip` error is the same class (a freed node in a typed parameter, as `visitors.gd` already notes at `_free`); both are now untyped and keep their `is_instance_valid` checks.
- I2, a soldier inside a wall at (7.1, 4.4): not a party bug. The probe's `_cube_gather` set `ground_pos` directly, leaving the man's old road (from the entrance) to be walked straight through the wall; a power moves a man with
  `Person.fold`, which plans his road again. The probe now uses `fold`; every `in_wall` row is 0. `test_cube_party._in_the_walls` runs all four party shapes (3 W, 4 E, 4 W, 5 E; gates 0 and 3 up) 260 s each, checked every step: nobody more than 0.25 inside a wall.
- The law's set-back through the send rule: a set-back moves a man at most `LawZone.CARRIED` (1.5). The nudge limit was 1.0, so a set-back of 1.0-1.5 toward the tree would have been taken for a real send and the flee point (9 units out) put in its place, throwing him out of the law. `SEND_NUDGE` is now `LawZone.CARRIED`; a set-back only has to land on ground (in a corner the snapped ground may lie just outside the circle: he is then still within CARRIED, held and set back again next turn; he leaves the law only by walking beyond CARRIED, as before). Case in `_nudge`.

## Task 10: Awaken plays the Cube; The First Taste and Chain of the Forgotten retire
- Ruling: the Tier 1 rite is named "The Sapling" (id `cube_t1` = `RiteBook.SAPLING` = `CubeChamber.T1`); its plate "Plant the seed in the Cube. Grow a Sapling before dawn.", lose line "Dawn comes before the Sapling ripens.", results
  title "THE TREE IS CONSUMED" (reason `ripened`) and lost line "The Sapling grew to %d%%" are my copy; the user may rename. The stolen gift stays the Watchful Bell (§9).
- Ruling (R1/R4/R10): `MissionBook.rite_missions()` is `[cube_t1()]`; the DEV tab's last card is the Cube. `_bank_rite`/`_forfeit_rite` carry `{"id","name","won","tier","points","gift","growth","stage"}` and read `outcome.rite.growth`
  (`CubeDirector.report()`); `shards`/`need` are gone. `ResultsScreen.title_for(won, reason, def)` keeps its signature; `ripened` is in `ACT_TITLES`.
- Ruling (R9, chain readers): the chain went with `Person.chained`. Readers of it keep their non-chain behaviour: `LawZone`, `Breathing Is Prohibited`, `The Closing Cage`, `NightRules.lays_idle` lose only the `chained` test;
  Bound in Law's `_seized` is now only the director's `is_seized()` (the tests that used `chained` use a stub seizer director). `Rules.chained` and `_casts[].chained` (cast chaining) are another mechanic and untouched.
- Ruling: `look_for` returns NIGHT for any rite id (the pocket is always night, §4); `_rite_def` sets `clock = chamber.dawn + extra_clock()` and `intro_banner = "THE SAPLING - DAWN IN m:ss"`.
- Ruling (carried item a, the dead of the Cube): believers killed by the god's powers, and a stuck walker's `&"gone"` removal, do raise `Crowd.killed_citizens`. Nothing reads it for the Cube: the Cube is an unscored mission
  (`MissionDef.scored` false), so `Rules.result()` has no `lines` and the results show no "Citizens killed" line or points; no PureFaith objective runs; `_bank_rite` pays no believers or Faith and writes nothing of the dead to the save.
  `Stability` reads `killed_citizens` but its worst case in the Cube (every citizen dead, every soldier dead, no structures) is 0.55, above `AlarmManager.COLLAPSE_STABILITY` (0.25), so `order_collapses()` never fires. Tested in `test_cube_rite._unscored`.
- Ruling (carried item b, Plan freezes the Lantern and descent steps): the rite has no Lantern clock to freeze that matters (a rite def has no Descent: `Mission.has_descent` false) and the intro transition belongs to Game, not Rules. FLOW's rite walk passes the intro, checks
  that the clock holds for a second in Plan, that gate key 1 and Enter work and that the first party arrives within 3 s of Enter.
- The old shows `first_taste-*` (RITE_SHOWS, `_stage_rite`, `_show_rite_loadout`) are deleted; `hub-awaken`, `prepare-rite`, `results-rite-*` and `pause-rite` stay, on `RiteBook.SAPLING`.
- References: the 21 `first_taste_*` rows (none, and play for ruin, death, veil, passage, decree, dominion, seeds 1-3) are deleted from `tools/dev/refs/references.tsv`; no other row moved.

## Task 12: every god type's proven route; the Cube gate
- The gate: `bash tools/dev/cube_gate.sh --type=<type> [--with-none] [--save=<dir>]` (one type per call, `gate.sh cube_t1 --god=<type>:1 --extra=--dev-tree`) then `--judge=<dir>`;
  last line `cube_gate tier=1 pass=K/6 none_lost=K/3 median=S PASS|FAIL`. PASS = every type wins at least 2/3, idle at most 45 s, the none runs lose 3/3. The median is printed, never judged (R0).
- Ruling (the scripted player is `tools/dev/routes/cube_t1.gd`): in each Plan it raises `plan_gates()` (of the legal sets of at most 3 stones the one with the longest nearer road,
  the same for every type), sets the open Believer Gate to the one farthest by road from the entrance the next party comes in by (free in Plan), and presses Begin. In the Fight it works the
  party with its own two keys: ruin Smite (led ahead), Ember; death Death Mark, Raise; veil Silent Doom, Blight; passage Windfall across his road, Skylift toward the entrance (a soldier on
  the ring is lifted off it first); decree Leaving Is Prohibited then Breathing Is Prohibited (the amber); dominion Mind Whisper (a soldier set on the inquisitor, the inquisitor whispered
  off the stone) and Discord. No filler cast, no luck. `none` presses Begin in every Plan and nothing else.
- Ruling (found while writing the dominion route): `CubeParty._soldier` took a soldier back from Mind Whisper's attack order at its next look (the order is a FIGHT mind with `_ordered`, which
  `held_by_god()` does not cover), so a whispered soldier never struck. It now leaves a soldier on an ordered fight alone, as it leaves a whispered or confused one; the order lifts as it does
  in the town (`stop_fighting`, `_wake`). Cube only.
- Ruling (the Believer Gate switch in the Fight, controller, fix round 1): the Tier 1 chamber's `switch_cost` is 3 Might (was 10): a level-10 Tier 1 god holds 6 (`TierBook.dp(1)`), so §6.4's escape must be affordable (twice a night from a full gauge). The policies switch the open gate away from a blocker when `might.can_pay(chamber.switch_cost)`; `test_cube_growth._switch` checks a god at 6 switches and is left with 3.
- Gate result (no number tuned, 0 rounds): every type wins 3/3 at 210.0 s, the fastest the tree can ripen (§5.3): the scripted player breaks or delays every party before its inquisitor lights the
  stone, so the stone never burns. Idle (the longest stretch between two acts, Plan's Begin counted) 8-22 s. The none runs lose 3/3 at dawn (growth stopped by the party). The numbers (party
  pace 1.1, parties 3/4/4/5, light_seconds 3, reserve 12, replace_gap 4, dawn 360) stand as the spec's first guesses.
- References: `tools/dev/refs/cube_t1.tsv`, the 21 `cube_t1_*` rows (none seeds 1-3, play per type seeds 1-3), recorded here for the first time.

## Final review fix wave
- Ruling (M3, accepted): Plan freezes the Rules (clock, growth, Might, casts, replacements), not the world. A god's lingering powers (FX timelines, Visitors, fires) keep running while the player plans; Begin is one key, so waiting in Plan costs at most what the player chooses to wait.
- Ruling (M1, parked): a temporary seal (Thornwall, `THORN_TIME` 25 s) across the party's last road longer than `stuck_seconds` (8 s) turns the file into RETREAT. No Tier 1 god can seal today. Fix before any chamber whose god can seal (count `dry` only when the goal is unreachable with every power structure ignored, and test a seal of `THORN_TIME`).
- Ruling (I1): the layer takes a Believer Gate click only with no power focused (`Mission.aim_focused`), off the drawn HUD (`Mission.hud_owns`) and on the closed gate; anything else reaches the Mission. G is the Fight's switch with a power focused.
- Ruling (M4): a save closed mid-`first_taste` reads as the Sapling's open night, so the forfeit and the +25% Notice apply.
- Ruling (M6): the "Keep the believers chanting" step is dropped: Plan shows "Shape the maze", the Fight "Stop the inquisitor".
- Ruling (M8): the Cube's believers carry a CitizenProfile with faith BELIEVER, so the believer view counts them.

## Frame rate against Aldermere (Task 13)

Bench: `--mission=<id> --bench --board`, HEAD 9604cc38 + the chunk-mesh change, quiet machine, exclusive heavy.sh lock, plugged in, `--always-on-top`.
The Cube's `--bench` holds the night open (Begin at once, parties keep coming, growth 0).

- land.sh --bench-only medians (avg_fps, no always-on-top, the Warning's was throttled): normal view warning A 28.6 / cube_t1 B 88.9; `--bench-zoomed-out` A 18.5 / B 61.0.
  The Warning's 28.6 is far below its usual ~120 fps quiet: the background-window throttle (~27 ms). land.sh keeps only avg_fps.
- First direct run (draw_calls missed: every wall prism was five polygon calls):
  - bench[mission] warning: frames=914 avg_ms=9.86 avg_fps=101.5 worst_ms=35.59 min_fps=28.1 draw_calls=616 primitives=5224
  - bench[mission] cube_t1: frames=2343 avg_ms=3.84 avg_fps=260.3 worst_ms=7.85 min_fps=127.4 draw_calls=2486 primitives=8309
  - bench[mission-whole] warning: frames=654 avg_ms=13.77 avg_fps=72.6 worst_ms=37.74 min_fps=26.5 draw_calls=2605 primitives=12447
  - bench[mission-whole] cube_t1: frames=1586 avg_ms=5.68 avg_fps=176.2 worst_ms=16.50 min_fps=60.6 draw_calls=5270 primitives=13735
- Fix (round 1): each wall Chunk draws one vertex-coloured ArrayMesh (CubeArt.prism_mesh) instead of five polygons a prism. Re-bench, PASS in both views:
  - bench[mission] cube_t1: frames=3562 avg_ms=2.53 avg_fps=395.7 worst_ms=16.05 min_fps=62.3 draw_calls=316 primitives=8314
  - bench[mission-whole] cube_t1: frames=3392 avg_ms=2.65 avg_fps=376.9 worst_ms=5.68 min_fps=176.1 draw_calls=442 primitives=13728
  - PASS rule (fps >= Warning - 1, draw_calls <= Warning): normal 395.7 >= 100.5 and 316 <= 616; whole map 376.9 >= 71.6 and 442 <= 2605.

Chanters carry a BELIEVER profile, so Blight and Evernight skip them as they skip the god's own believers in town (intended).
