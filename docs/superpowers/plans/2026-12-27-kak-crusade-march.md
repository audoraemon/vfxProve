# Crusade War: marching and turning like men. Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A body of the crusade that turns takes its new front and each man walks to his own new place, facing the way he walks; a column goes round a bend row by row.

**Architecture:** The rank store already lets a man walk on his own feet (`WarRanks.loose`, `own`, `way_of`, `on_way`, `_step_loose`) and the rank layer already draws such a man by himself (`face_of`, `_gait_of`). A turn uses that: the frame (lead and facing) is set to the new front in one go, the ranks are let go where they stand, each with a short wait and a pace of his own, and are tied again in their places. Columns keep the block's trail; the rows are drawn facing the trail and the men stand a little unevenly on it.

**Tech Stack:** Godot 4.7.2, GDScript, the repo's own test runner (`tests/run_part.gd`).

**Spec:** docs/superpowers/specs/2026-12-27-kak-crusade-march-design.md (approved by the user 2026-12-27)

## Global Constraints

- Unchanged: army sizes, waves, health, blows, commanders, fronts of 150 and 50, the speeds of men, when a body decides to turn and to where, the line's rules, engines, hazards, riders, loose mobs. No new art.
- Nobody goes faster than `ranks.run_max` (CrusadeDirector.RANK_RUN) and nobody jumps: `test_war_speed_audit` stays green.
- A turn takes at most 1.2 times as long as before, from the order to the last man in his place.
- Deterministic: a man's wait, pace and unevenness come from his index (a hash), never from a random number or from how often something was looked at (ruling BL-42).
- Never leave a man out of a record because the main camera does not see him (ruling BL-50).
- The frame rate on the screen: at most 10 % slower than staging 3b498944, mean and slowest 1 %.
- What a man does in contact (the press, stepping to and fro) belongs to the Visual Upgrade session: leave `_update_bend`, `person.gd` and `elbow_room.gd` alone. Where new code sets a fighter's `ground_pos`, it does so in one helper, `WarSquad._carry(p, to)`, so that the other session's `be_carried()` can go in there.
- Numbers of the 258 battles are held by changing the turning, never Halcyon's numbers.
- The Windows account name goes into no tracked file. Agents never push.

## Review Focus

1. A second turn ordered while the first is still walked: every man goes on from where he is; nobody is set back or jumps. (Task 2)
2. A body that loses half its men, is let go by its block, or breaks while it turns: the living end in their places, nobody stays on his way for ever, and the half step ends. (Task 2)
3. A turn beside a pit, a crack or a fire, or at the field's edge: nobody walks into it. (Task 2)
4. A foe who reaches a man on his way to his place: he fights at once; a body in contact does not take a new front in one go. (Task 2)
5. A column that halts, waits or forms its line in the middle of a bend: rows do not swing back, and no man is drawn walking while he stands. (Task 3)

## Order

Task 1 first. Then 2 and 3 side by side in two worktrees (2 owns war_squad.gd, war_battalion.gd and the turn in war_ranks.gd; 3 owns `_trail_world` and the drawing of a column). Then 4, 5, 6 by the controller.

---

### Task 1: A man faces the way he walks (M1)

**Files:** Modify `src/game/war/war_ranks.gd` (`_begin_step`, `advance`, `facing_of`), `src/game/war/war_rank_layer.gd` (`face_of`, `_rebuild`, `_rebuild_walkers`, `_draw_rows`, `src_of`). Create `tests/test_war_march.gd`; register it in `tests/run_all.gd`.

**Interfaces:**
- Produces: `const WarRanks.OWN_WAY := 0.785` (radians off the front from which a walking man faces his own way); `func WarRanks.walks_his_way(i: int) -> bool` (a STEPPING rank, loose or not, whose way is a row or longer, or who is loose, and lies more than OWN_WAY off the front); `way_of[i]` is the world way of every STEPPING rank, not only of a loose one; `WarRankLayer.face_of(i: int) -> int` answers for every rank what he is drawn with, in a column the facing of his row (`row_dir(i)`).

- [ ] Write `tests/test_war_march.gd` with: (a) `_walker_faces_his_way`: a block of 60 ranks at rest gets its places laid out anew (`walk_next`) so that a known man walks 3 rows back: `face_of(i) == facing_index(way)` while he walks and `face_index()` once he stands; (b) `_small_step_keeps_the_front`: a man who closes up one row keeps `face_index()`; (c) `_column_rows_face_the_road`: a solo column of 60 ranks led round a 90 degree corner: at each half second every row's `face_of` equals `facing_index(row_dir(i))`, and rows before and after the corner differ while it straddles it; (d) `_drawn_as_asked`: `src_of(i)` lies in the atlas row of `face_of(i)`.
- [ ] Run `$G --headless --path . -s res://tests/run_part.gd -- --only=test_war_march`: it fails on (a) and (c).
- [ ] Implement. In `_draw_rows` keep the one list of cells for the men who share the body's facing (most of them) and build the lists of other facings only when a man needs one: no per-man atlas arithmetic in the usual case.
- [ ] Green: `test_war_march`, `test_war_ranks`, `test_war_ranks_once`, `test_war_ranks_powers`, `test_war_rest`, `test_war_wake`, `test_war_step_up`, `test_war_colours`, `test_war_battalion`.
- [ ] A look only: the reference rows `^crusade_` must not move (`refs_check.sh --only='^crusade_.*seed1'` or the smallest matching set). Commit.

### Task 2: A turn is walked (M2, M3, M4, M7, M8)

**Files:** Modify `src/game/war/war_ranks.gd`, `src/game/war/war_squad.gd` (`_advance`, `_turn`, `_lock`, constants at 36-46), `src/game/war/war_battalion.gd` (`step`). Test: `tests/test_war_march.gd`, and the wheel tests of `tests/test_war_battalion.gd` that describe the old turn.

**Interfaces:**
- Consumes: `WarRanks.walks_his_way`, `way_of` (Task 1).
- Produces: `const WarSquad.TURN_WALK := 0.35` (20 degrees: from here a turn is walked); `const WarSquad.HALF_STEP := 0.5`; `const WarSquad.TURN_HOME := 0.9` (the share in place from which the full step is taken again); `func WarSquad.turning() -> bool`, `func WarBattalion.turning() -> bool`; `func WarRanks.turn_from(was: PackedVector2Array, pivot: Vector2) -> void` (the frame has been set: every living rank stands at `was[i]`, on his own feet, and walks to his place); `static func WarRanks.wait_of(i: int, d: float) -> float` (0 to 0.5 s, growing with the distance `d` from the pivot, plus his own share), `static func WarRanks.pace_of(i: int) -> float` (0.9 to 1.1); `func WarSquad._carry(p: Person, to: Vector2) -> void`.

What the task decides, once:
- A turn is walked when a body stands abreast (not in column), the way it is to face lies `TURN_WALK` or more off its facing, and none of its men fights (`fighting() == 0`). Otherwise it eases round as before.
- The pivot of a body that chooses its own ground (a Halcyon block or plain squad on MARCH, CHARGE or PRESS with no `front_to`) is the end man of the front row on the side it turns to: the lead is moved so that his place stays where it was. The lead never moves into a hazard or off the field: then it pivots on its middle. A body with `face_to` or `front_to` (ours, or placed on our front) keeps the lead it is given.
- While `turning()`, a body on MARCH, CHARGE or PRESS moves its lead at `HALF_STEP` of its pace until `TURN_HOME` of its living are in their places.
- A new way that differs by less than TURN_WALK from the front just taken is eased; one that differs by more starts a new turn from where everyone is.
- Fighters: their slots are the new ones at once; each goes there by the squad's look, as he goes to any slot that is far off, with the same wait as a rank at his place would have.
- Way of a walker and hazards: `_step_loose` as it is, with his own pace in place of STEP_PACE (never above `go_pace`).

- [ ] Tests first, in `test_war_march.gd`, each stepping whole bodies by hand at 60 steps a second: `_turn_is_walked` (a block of three squads with 150 ranks turned 90 degrees: `facing` is the new way within one step; no man moves in the first step; in no frame does a living man go faster than `run_max`; at most 5 % of the samples of walking men are drawn another way than they walk, at most 5 % go backwards to their own drawn facing; all are in their places within 1.2 times the time of the old wheel, `PI / 2 / wheel_rate(reach)`); `_pivot_is_the_end_man` (turned left and right: the place of the end man on that side has moved less than 0.05); `_line_company_keeps_its_place` (a squad with `face_to`: its lead is not moved by the turn); `_small_turn_eases` (0.3 radians: no man leaves his place in the frame); `_half_step` (lead speed while turning is HALF_STEP of the march, full again after TURN_HOME); the five lines of Review Focus 1 to 4 as `_turned_again`, `_broken_while_turning`, `_released_while_turning`, `_turn_by_a_pit`, `_foe_on_the_way`, `_no_turn_in_contact`.
- [ ] RED, then implement, then GREEN. Rewrite the tests of `test_war_battalion` that measure the old wheel (`_wheel`, `_wheel_pace`, `_wheel_with_a_column`) so that they hold the new turn to the same limits; say in the report which checks changed and why.
- [ ] Green as well: every suite that reads `facing` or walks a body: `test_war_squad`, `test_war_line`, `test_war_battle_line`, `test_war_battle_line_calls`, `test_war_hazard_march`, `test_war_speed_audit`, `test_war_formation`, `test_war_rest`, `test_war_ranks*`, `test_crusade_battle_line`, `test_crusade_wrap`, `test_crusade_companies`, `test_crusade_reserve`, `test_crusade_lane`, `test_crusade_director`, `test_crusade_joint`.
- [ ] Commit.

### Task 3: A column goes round a bend row by row (M5, M6)

**Files:** Modify `src/game/war/war_rank_layer.gd` (`_trail_world`, ROW_SPAN), `src/game/war/war_battalion.gd` only if the members' fighters need it. Test: `tests/test_war_march.gd` (own functions; the file is merged by hand with Task 2's).

**Interfaces:**
- Produces: `const WarRankLayer.UNEVEN := 0.1` (share of the space between men a marching man may stand off his exact place, each way); `static func WarRankLayer.uneven(i: int) -> Vector2` (his fixed difference, from his index).

- [ ] Tests first: `_rows_turn_on_the_same_ground` (a solo column of 100 ranks round a 90 degree corner: the middle of every row turns within 1.0 unit of the corner); `_inner_short_outer_late` (while a row turns, its inner man goes slower than the march and its outer man is behind the row's line by more than on the straight, and level again within 4 units after the corner); `_nobody_runs_at_a_bend` (no man goes faster than 1.5 times the march, none moves backwards along the road); `_uneven_on_the_march` (men differ from the grid by up to UNEVEN of the gap, always the same for a man, and two neighbours are never nearer than 0.7 of the gap); `_dressed_when_formed` (formed or halted for 2 s, every man is within 0.05 of his exact place); `_halt_in_the_bend` (Review Focus 5: stopped halfway round, no row moves after 1 s and nobody is drawn walking).
- [ ] RED, implement, GREEN; then `test_war_battalion`, `test_war_ranks*`, `test_war_hazard_march`, `test_war_bridge`, `test_war_speed_audit`, `test_crusade_great_host`.
- [ ] Commit.

### Task 4: Look at it (controller)

- [ ] Merge 3 into 2's branch. `tools/dev/march_trace.gd`, the same battle (Capital 7, seed 1, day, 190 s) and Aldermere 1: walking men drawn another way than they walk at most 5 % in every "turning" row, backwards at most 5 %.
- [ ] A film: `march_film.gd` in `tools/dev/`, one block turning, one column at a bend, our outer company turning in and walking home; before (3b498944) and after, looked at frame by frame. Tune waits, paces and UNEVEN on it.

### Task 5: The checks (controller)

- [ ] GitHub, side by side: the 258 battles (`crusade_gate_ci.sh`), the full suite and all references (`ci_run.sh`). Only `crusade_*` rows may move; re-record them with checksums and prove them against the gate (`refs_vs_gate.py`).
- [ ] The laptop, plugged in and unused: `closing14.sh 3b498944 <head>`: at most 10 % slower, mean and slowest 1 %, at the Capital, at Aldermere and with men dying.
- [ ] The final review of the whole branch by a fresh reviewer; one fix wave.

### Task 6: Landing (controller)

- [ ] Rulings `MA-1` onward in docs/KAK_Crusade_War_Rulings.md, with what they replace (CW-L2's wheel, Task A4's WHEEL_RUN, I2).
- [ ] Merge the Visual Upgrade session's work if it has landed (`be_carried` in `_lock` and `_carry`).
- [ ] `stage.sh` on feat/staging with a squashed, clean commit; two launchers in KAK Test Builds; the Ledger, Discord and memory.
