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
- Ruling (M1, parked; settled 2026-12-27, see The higher chambers): a temporary seal (Thornwall, `THORN_TIME` 25 s) across the party's last road longer than `stuck_seconds` (8 s) turns the file into RETREAT. No Tier 1 god can seal today. Fix before any chamber whose god can seal (count `dry` only when the goal is unreachable with every power structure ignored, and test a seal of `THORN_TIME`).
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

## The higher chambers (2026-12-27)

Three more rites on the same Cube: The Young Tree (`cube_t2`, god level 20, into Tier 3), The Elder Tree (`cube_t3`, 30, into Tier 4), The Ancient Tree (`cube_t4`, 40, into Tier 5).
Spec `docs/superpowers/specs/2026-12-27-kak-cube-higher-awakens-design.md`, plan `docs/superpowers/plans/2026-12-27-kak-cube-higher-awakens.md`. The user approved the design and one number on
2026-12-27: Halcyon's Gaze, full, stops the tree for 12 s and never loses the rite.

### What the player sees
- The number in an id is the god's tier when it plays the rite. Every rite starts from a new seed; the painted tree climbs one painting at a time from `tree_0` to the chamber's own stage.
- Entrances: north is added at 20 and 30, south at 40. The north and south arches are the west painting sheared, never flipped (light from the upper left).
- A road is "long" at 1.5 times its open length, and no legal set of gates makes every road long. The Sapling keeps its own check.
- The Believer Gate switch costs 4, 5 and 6 Might: a full gauge pays for it twice, as in the Sapling.
- Marchers wait behind a sealed road, and nothing holds a road longer than 60 s (`seal_life`). The Sapling keeps "they leave after 8 s".
- Lantern bearer: his light passes through walls, wakes inquisitors and soldiers but never believers, and does not shorten a hold (Whisper, Enthrall, stuns, law). A soldier put to sleep in these
  chambers sleeps the power's full time (his party does not wake him while it still marches); a bearer near him cuts it short.
- Stone-breaker: he walks on to the next raised gate after each one he breaks, and ignores believers until none is left on his road. In the pinned layouts that is one gate a wave at most.
- Halcyon's Gaze: a death counts when a waking marcher who is not blinded sees it within 6.0 on a clear line. Men killed by one blow do not see each other die. The Gaze keeps its value between
  waves; deaths during the look add nothing.
- Gifts: Walls that Hold leaves the Citadel and a mission's own buildings alone. Plagues Stay Away changes the pace of plague, madness, Divine Schism's spreading and Anathema's mark, not their
  chance or reach. With Halcyon's Voice guards and clergy take fright from 20% farther away and freeze 20% shorter; guards still stand fast before ordinary dangers.
- A rule introduces itself with one banner in the first wave; the hint line shows a rule's step only while that rule matters.
- Ruling (M1 above) is settled: a road sealed by a power no longer turns the file away in these chambers.

### Powers in the maze
- Eminent Domain and Erasing Distance open no way through the Cube's walls or gates, and leave no heaps or mound there: law rubble never clears, so it would change a road for the whole rite.
- Solaris's pit closes after 60 s in the Cube (everywhere else it stays the night), counted on the effect's own time, so a pit laid while planning is partly wasted.
- A pull (Tornado Tempest and the rest) and the Folded Ward cannot carry a man across a wall; Door to the Deep opens only on open ground.
- A structure that ends over a raised gate does not reopen the gate (`WalkGrid.hold_shut`).
- Anathema does nothing in the Cube (no building to mark), and Cloak does nothing for the chanters.

Tier 2 powers in The Young Tree (before the rules above):

| Key | corridor | ring | stone | gate | bearer's light | breaker | Gaze | Verdict | Cube rule needed |
|---|---|---|---|---|---|---|---|---|---|
| tornado | party dies (wind), bearer too | die; chanters die | die | die | dies with him | n/a | n/a | **fault** | pull stops at walls (below) |
| scatter | frightens inquisitor | as control, +1 chanter | 1 dies (orbital) | none | ends the fright | n/a | n/a | fine | - |
| pestilence | die (plague), bearer too | die; 5 chanters hit (control 7) | no effect | die | dies with him | n/a | n/a | play | - |
| gravecall | inquisitor/soldiers hit | chanters and party frightened | party frightened | frightened | ends the fright; not the soldiers' stun (a hold) | n/a | n/a | fine | - |
| slumber | marchers sleep 20 s | as control | sleeps | none seen | wakes them: bearer 3 s, then others 2 s (pinned); 20 s without him | n/a | n/a | play | - |
| cloak | hides up to 3 from the watch | cloaked chanters still killed | nothing | nothing | no interaction | n/a | n/a | fine (does nothing for the chanters: soldiers fight with TARGET_ONLY) | - |
| houndgate | party dies (frenzy), bearer too | hounds eat chanters (10) and marchers | 2 die | party dies | dies with him | n/a | n/a | play (a hound hunts anyone, its own words) | - |
| hellspark | die (fire) | die | die | die | dies with him | n/a | n/a | play | - |
| redefine | marks only | guards turn on the marked | marks only | marks only | no interaction | n/a | n/a | fine | - |
| bound | binds two | 1 dies (bound) | binds | binds | no interaction | n/a | n/a | fine | - |
| madness | inquisitor confused or frenzied | chanters and party hit | as control | inquisitor confused | does not end it (a status; a PANIC outcome it would) | n/a | n/a | play | - |
| wisp | holds the inquisitor at the light (lure 12-16 s; enthrall 30-40 s); soldiers are hurrying and are not led | as control | 1 hit | nothing | ends a lure near him after 2 s; an Enthrall is a hold and lasts | n/a | n/a | play (walks, never faster than a march; no wave hung) | - |

Tier 3 powers in The Elder Tree (before the rules above):

| Key | corridor | ring | stone | gate | bearer's light | stops the breaker | Gaze | Verdict | Cube rule needed |
|---|---|---|---|---|---|---|---|---|---|
| solaris | ok, kills 2 | ok, kills the party | ok, kills 2 | ok, kills the party | nothing to end; dies with the bearer | yes (kills him) | 16 | play (see concern 1) | none required |
| dragon | ok | ok | ok | not judged: fresh party already wiped (why=plan / no breaker, both seeds) | dies with the bearer | yes (kills) | 24 | play | none |
| guise | ok | ok | ok | ok | nothing to end | no | no deaths | fine | none |
| walker | ok | ok | ok | ok | nothing to end | no (first order only walks) | no deaths; its ATTACK kill (grave) would count (code, not run) | fine | none |
| unseen | ok | ok | ok | ok | nothing to end | no | deaths inside the veil are not seen (code) | fine | none |
| dreamless | ok | ok | ok | ok | ENDS it: wakes the sleeper, he lives (tested, with control) | not at the gate spot; a sleeping breaker would stop until woken | kind dreamless would count, dreamt is silent (code) | play | none |
| deep | ok, kills 1 | ok | **FAULT: carries into the trunk** | ok | ends nothing (a carry, not a hold) | yes at gate/corridor (kills) | 8 | **fault** (walls + script error) | two, below |
| mirror | ok | ok | ok | ok | nothing to end | no | no deaths | fine (folds through Person.fold, so the send rule applies) | none |
| erase | **FAULT: 8 cells** | ok (no wall under the line) | **FAULT: 7 cells** | **FAULT: 10 cells of a raised gate** | dies with the bearer | yes (crushes) | 0-8 | **fault** | below |
| disorder | ok | ok | ok | ok | nothing to end | no | no deaths | fine: the maze's flee rule ignores the wanted point, so nobody runs to the tree (tested, with control) | none |
| clearmind | ok | ok | ok | ok | nothing to end: the trance is no fright or sleep | no | no deaths | fine (it only shields marchers from the god's frights) | none |
| saint (both modes) | ok | ok | ok | ok; sinner: a frenzy death | does not end a compulsion (by design) | saint: COMPELLED breaker leaves off; sinner: can kill him | sinner frenzy 8 | play | none |

Tier 4 powers in The Ancient Tree (before the rules above; "1 to 3 below" are the three rules above for streets, the Folded Ward and Pocket Square):

| Key | corridor | ring | stone | gate | bearer's light | stops the breaker | Gaze | Verdict | Cube rule needed |
|---|---|---|---|---|---|---|---|---|---|
| tsunami | wipes the group | 1 marcher, believers hit | 1 marcher | group dies, walls hold | ends its fright only | yes, kills | 0-8 (all die at once) | fine | - |
| cinder | wipes | 2 dead, believers hit | 3 dead | group dies | ends fright | yes, kills | <=24 | fine | - |
| gatebelow | wipes (pit) | 2 dead, believers hit | 4 dead | group dies | ends fright | yes, kills | <=64 | fine | - |
| pale | wipes | group dies, believers hit | group dies | group dies | ends fright | yes, kills | 16-100: fills with a whole wave in (t=100, 16 or 24 men) | play (12 s stop after a wipe; not useless) | - |
| dread | no effect on those outside it | same | same | walls hold | no (status, not a mind) | yes, freezes him; count restarts | - | play: wall of dark, held 24.5 s (L1), 34.5 s (L5) | - |
| shadowplay | nothing on marchers | nothing | nothing | holds | n/a | no | - | fine | - |
| allroads | nothing by itself in 8 s | - | - | holds | no | no (broke 0->1) | Last Mile takes as `gone`: no Gaze | fine (bent roads are walked, on the grid) | - |
| foldward | nothing in 8 s | - | - | holds | no | no | - | **FAULT** (NO WAY IN; Pocket Square) | 2 and 3 below |
| eminent | opens 12 cells | opens 9 | opens 23 | 0 opened at the gate spot | no | no | - | **FAULT** | 1 below |
| fenced | law only | - | - | holds | no | no | - | fine (first mode only probed; NO LEAVING uses the send rule, pinned by the Tier 1 audit) | - |
| sanctuary | whole group made a wall | same | same | holds | no (compulsion is a hold) | yes, compels him | - | play: held 39 s (L1), 54.5 s (L5), then they march again | none (L5 is 5 s under the minute) |
| anathema | marks 0 buildings | 0 | 0 | holds | n/a | no | - | fine, but does nothing in any Cube chamber | - |

### The proof
- Ruling: a bot brings its type's whole tree up to the chamber's tier, at level 1, because a god's night does (`GodNight.night_loadout()`). The plan had given it the old draft's slots.
- Ruling: a night won by holding one wave to the end is no proof. The Ancient Tree's winning nights send 3 to 5 waves.
- The none runs (Begin in every Plan, nothing cast) lose 3 of 3 in each chamber; a type passes with 2 of 3. No number of any of the three rites was tuned.
  One cell stands below that by the user's decision: Dominion in The Elder Tree, 1 of 3 (below).

The Young Tree:

| type | seed | outcome | time s | idle | checksum |
|---|---|---|---|---|---|
| ruin | 1/2/3 | win/win/win | 276.0/276.2/275.3 | 14 | 394263758, 485071906, 27599996 |
| passage | 1/2/3 | win/win/win | 255/255/255 | 20 | 848893644, 961764280, 894364272 |
| veil | 1/2/3 | win/win/win | 255/255/255 | 10 | 955683825, 326423035, 253921891 |
| decree | 1/2/3 | win/LOSS(chant_late)/win | 258.2/355.5/257.8 | 25 | 586266041, 211890308, 808317454 |
| death | 1/2/3 | win/win/win | 255/255/255 | 8 | 363038718, 799462949, 257158842 |
| dominion | 1/2/3 | LOSS(chant_few)/win/win | 310.8/384.9/273.2 | 15 | 957046144, 237950995, 381579969 |

One power alone, seed 1 ("most" is the most marchers one cast stopped):

| type | key: won alone? / most per cast |
|---|---|
| ruin | smite WON 255 s / 4; ember WON 291.9 / 2; tornado lost / 5; scatter lost / 3 |
| passage | windfall WON 308.8 / 3; hellspark WON 255 / 4; houndgate lost / 6; skylift lost / 0 |
| veil | doom WON 255 / 3; blight lost / 3; slumber lost / 0; cloak lost / never cast |
| decree | noleave lost / 0; breath lost / 3; redefine lost / 1; bound lost / 0 |
| death | deathmark WON 255 / 2; raise lost / 7; pestilence lost / 4; gravecall lost / 2 |
| dominion | whisper WON 283.4 / 1; discord lost / 0; madness lost / 2; wisp lost / 0 |

The Elder Tree:

| type | seed | outcome | time s | idle | checksum |
|---|---|---|---|---|---|
| ruin | 1/2/3 | win/win/win | 283.4/293.9/297.4 | 29 | 154524836, 673529657, 81639137 |
| passage | 1/2/3 | win/win/win | 270/270/270 | 20 | 314112770, 26574599, 256137084 |
| veil | 1/2/3 | win/win/win | 275.1/275.3/275.0 | 14 | 170285680, 828077677, 105618713 |
| decree | 1/2/3 | win/win/win | 270/270/270 | 25 | 784808463, 536329362, 472820480 |
| death | 1/2/3 | win/win/win | 280.4/280.7/280.3 | 14 | 687281167, 620785957, 256240745 |
| dominion | 1/2/3 | LOSS(chant_few)/LOSS(chant_few)/win | 296.3/329.4/298.3 | 14 | 854288017, -23605879, -73468035 |

- Decided by the user on 2026-12-28: soldiers whose inquisitor is dead hold the court until the wave's last inquisitor is dead, in all four rites, as in the first review of The Sapling.
  Dominion pays for it in The Elder Tree: it kills inquisitors, not soldiers, and its lost nights end at 79% and 74% growth.
- Tried and dropped: groups 18 s and 12 s apart (Dominion and Death 0 of 3 with either), a reserve of 28 (no change), Dominion's powers at levels 2 and 3 (0 of 3), and soldiers who walk out as
  soon as their own inquisitor dies. With that last rule Dominion wins 3 of 3, but no winning night ever has its stone lit, and Death wins with one Death Mark for each group.
- Death's scripted player marks every inquisitor with Death Mark. Frightening one does not help: his soldiers go on to the court without him.

The Ancient Tree:

| run | result | time | idle | waves sent | growth | checksum |
|---|---|---|---|---|---|---|
| cube_t4_none_1 | lost (chant_late) | 203.7 | 204 | 1 | 13 | 690386522 |
| cube_t4_none_2 | lost (chant_late) | 203.8 | 204 | 1 | 13 | 961020683 |
| cube_t4_none_3 | lost (chant_late) | 203.7 | 204 | 1 | 13 | 493267892 |
| cube_t4_ruin_play_1 | won | 405.9 | 27 | 5 | 100 | 590169227 |
| cube_t4_ruin_play_2 | lost (chant_late) | 438.6 | 30 | 4 | 95 | 305542949 |
| cube_t4_ruin_play_3 | won | 345.0 | 30 | 4 | 100 | 460101901 |
| cube_t4_death_play_1 | won | 321.0 | 5 | 5 | 100 | 845921778 |
| cube_t4_death_play_2 | won | 321.0 | 5 | 5 | 100 | 405075701 |
| cube_t4_death_play_3 | won | 321.0 | 5 | 5 | 100 | 411985283 |
| cube_t4_veil_play_1 | won | 393.2 | 35 | 3 | 100 | 263224485 |
| cube_t4_veil_play_2 | won | 392.5 | 35 | 3 | 99 | 461978538 |
| cube_t4_veil_play_3 | won | 391.8 | 35 | 3 | 100 | 918392591 |
| cube_t4_passage_play_1 | won | 314.2 | 20 | 4 | 100 | 841899401 |
| cube_t4_passage_play_2 | won | 321.6 | 21 | 4 | 100 | 570537324 |
| cube_t4_passage_play_3 | won | 311.6 | 20 | 4 | 100 | 840584489 |
| cube_t4_decree_play_1 | won | 339.9 | 24 | 4 | 100 | 602968356 |
| cube_t4_decree_play_2 | won | 365.0 | 24 | 4 | 99 | 696146009 |
| cube_t4_decree_play_3 | won | 341.9 | 24 | 4 | 100 | 455117781 |
| cube_t4_dominion_play_1 | won | 316.4 | 13 | 4 | 100 | -211789193 |
| cube_t4_dominion_play_2 | won | 429.2 | 15 | 4 | 100 | -852597521 |
| cube_t4_dominion_play_3 | lost (chant_few) | 295.2 | 13 | 2 | 58 | 783003197 |

- For the play test: some cheap powers win The Young Tree alone, and Death Mark carries The Ancient Tree (216 of Death's 225 casts) without heeding the Stone-breaker or the Gaze. The rows are not
  made harder for that: the scripted player never misses, and Decree and Dominion stand at the floor.

### Frame rate (Task 20)
- The bench of a chamber with rules sends its largest wave, 24 marchers, all at once. PASS rule: the median of The Ancient Tree at least The Warning's minus 1.0, in both views. Normal view 120.6
  against 72.3; whole map 87.5 against 57.1.
- A wave behind a sealed road asked for its way over and over (17 to 60 ms every 0.3 s). `WalkGrid.remember_dead_ends` keeps the closed-off part until the grid changes; worst frame headless 39 to
  67 ms before, 2.6 to 2.9 ms after. On only where marchers wait at seals. A seal that cuts the maze in two large halves was not measured.
  - The Warning: bench[mission] frames=651 avg_ms=13.83 avg_fps=72.3 worst_ms=38.52 min_fps=26.0 draw_calls=518 primitives=5203 med_ms=12.76 low1_ms=31.68 low1_fps=31.6 bake_ms=0
  - The Ancient Tree: bench[mission] frames=953 avg_ms=9.45 avg_fps=105.8 worst_ms=31.75 min_fps=31.5 draw_calls=419 primitives=15556 med_ms=8.64 low1_ms=24.14 low1_fps=41.4 bake_ms=0
  - The Warning: bench[mission] frames=613 avg_ms=14.68 avg_fps=68.1 worst_ms=51.33 min_fps=19.5 draw_calls=517 primitives=5155 med_ms=14.15 low1_ms=35.74 low1_fps=28.0 bake_ms=0
  - The Ancient Tree: bench[mission] frames=1086 avg_ms=8.30 avg_fps=120.6 worst_ms=34.22 min_fps=29.2 draw_calls=420 primitives=15558 med_ms=7.78 low1_ms=22.89 low1_fps=43.7 bake_ms=0
  - The Warning: bench[mission] frames=734 avg_ms=12.27 avg_fps=81.5 worst_ms=33.89 min_fps=29.5 draw_calls=521 primitives=5261 med_ms=10.95 low1_ms=30.81 low1_fps=32.5 bake_ms=0
  - The Ancient Tree: bench[mission] frames=1118 avg_ms=8.05 avg_fps=124.2 worst_ms=24.74 min_fps=40.4 draw_calls=419 primitives=15554 med_ms=7.72 low1_ms=18.41 low1_fps=54.3 bake_ms=0
  - The Warning: bench[mission-whole] frames=552 avg_ms=16.31 avg_fps=61.3 worst_ms=37.18 min_fps=26.9 draw_calls=2439 primitives=12887 med_ms=15.51 low1_ms=33.39 low1_fps=30.0 bake_ms=0
  - The Ancient Tree: bench[mission-whole] frames=894 avg_ms=10.07 avg_fps=99.3 worst_ms=28.30 min_fps=35.3 draw_calls=893 primitives=26206 med_ms=9.14 low1_ms=23.09 low1_fps=43.3 bake_ms=0
  - The Warning: bench[mission-whole] frames=514 avg_ms=17.51 avg_fps=57.1 worst_ms=36.45 min_fps=27.4 draw_calls=2438 primitives=12884 med_ms=16.15 low1_ms=34.32 low1_fps=29.1 bake_ms=0
  - The Ancient Tree: bench[mission-whole] frames=503 avg_ms=17.91 avg_fps=55.8 worst_ms=46.37 min_fps=21.6 draw_calls=893 primitives=26199 med_ms=17.26 low1_ms=40.20 low1_fps=24.9 bake_ms=0
  - The Warning: bench[mission-whole] frames=381 avg_ms=23.63 avg_fps=42.3 worst_ms=58.20 min_fps=17.2 draw_calls=2442 primitives=12782 med_ms=21.19 low1_ms=52.79 low1_fps=18.9 bake_ms=0
  - The Ancient Tree: bench[mission-whole] frames=788 avg_ms=11.43 avg_fps=87.5 worst_ms=30.15 min_fps=33.2 draw_calls=893 primitives=26194 med_ms=10.37 low1_ms=26.80 low1_fps=37.3 bake_ms=0
