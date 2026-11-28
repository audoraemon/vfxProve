# Groundwork part A report (G1, G5, G6)

Branch feat/tier1-groundwork, off Develop-Main 84b153ff. Not pushed.

## Commits
1. 2876f2e1 `refactor: extract the quiet rings from StarfallDirector into QuietRings (G1)`
2. ab55f071 `feat: MissionDirector helpers confused_at, send_off_watchers, burn_why (G5)`
3. 7fa98099 `refactor: the Warning policy's posted and each loops and lift_out move to GodT1 (G6)`
(plus this report's commit)

## QuietRings API as built (src/game/mission/quiet_rings.gd, RefCounted)
- Fields: `held_by: Callable() -> Array[int]`, `is_mine: Callable(Person) -> bool`, `watcher_at: Callable(i) -> Vector2` (optional, for the in-play clear-spot witness check), `gate_checkers := true`, `r`.
- `static keepout_of(spots, ring := QUIET_R) -> Array[Vector3]` (readable before setup, so `wish_keepout()` works as before).
- `setup(d: MissionDirector, spots: Array[Vector2], ring := QUIET_R)`: walkable spots, holds gate checkers, moves soldiers and re-anchors idle citizens out of held rings.
- `step(delta)`: release of spots no longer held, then the hush.
- `move_spot(i, at)`: moving doorstep ring (new spot is walkable ground near `at`; men already held stay held; walkers inside the new ring are turned by the hush; old place is quiet no more).
- `busy(p)`, `keepout()`, `spot(i)`, `teardown()`.
- Consts QUIET_R, QUIET_MARGIN, HUSH_EVERY, ANCHOR_R, HUSH_SKIP, enum Gap. StarfallDirector keeps QUIET_R/QUIET_MARGIN aliases and read-only `_men`, `_folk`, `_turned` getters, so test_warning_quiet is untouched.
- Faithful to the old code: `is_mine` exempts citizens at setup and everyone in the hush, but (as before) not soldiers at setup.

## G5 (MissionDirector, appended under `# --- groundwork helpers ---`)
`confused_at(p, at, r)`, const `DREAMT := "THE %s THINKS HE DREAMT IT"` (Warning keeps DREAMT_BANNER), `send_off_watchers(people)` + signal `watcher_gone(person)`, `burn_why(key, at, people, stops := Callable())` + `BURN_BANNER` (moved). WarningDirector calls it through `carrier_burn_why(key, at)` (StarfallDirector uses that); `WarningDirector.BURN_BANNER` still resolves by inheritance.

## G6 (tools/dev/routes/god_t1.gd)
`GodT1.posted(targets, index_of, eta_of)`, `GodT1.each(targets, move, tag)`, `GodT1.lift_out(bc, ctx, who, beyond, ahead := true)`. warning.gd's `_posted`/`_each` are thin wrappers; Passage's two Skylift casts use `lift_out`. ClarityKit.defs_for(id) already returns the board def, so `board_world` was not added.

## Tests
- tests/test_quiet_rings.gd: 16 checks. tests/test_director_helpers.gd: 19. tests/test_god_t1_helpers.gd: 9. All registered in tests/run_all.gd.
- test_starfall 135, test_warning_rework 81, test_warning_quiet 88, test_god_routes 82: green.

## Results
- G1 refs: `refs ok=59 bad=0`.
- G5 refs: `refs ok=59 bad=0`.
- G6 gate: `god_gate tier=1 pass=6/6 none_lost=1/1 PASS` (every god 3/3; ruin 20s, death 50s, veil 21s, passage 42s, decree 54s, dominion 34s idle).
- G6 refs: `refs ok=59 bad=0`.
- Whole suite (8 parts, at the G6 tree): `checks=26587 failures=1`. The one failure is test_decree_cage "level 5 with 220 inside, its own frame stays under 2 ms" (p99.5 1793 us, max 2767 us). Rerun alone on a busy machine (another session's landing gate ran): same check, p99.5 1829 us, max 2158 us; frame-time noise, unrelated to any file touched here. Part 6 produced no result in the 8-way run, its log ends mid-suite (test_legend warnings, no result line; the 1800 s part timeout is the likely cause). A solo rerun of part 6 was queued behind another session's landing gate for over an hour and was cancelled by me: PART 6 IS UNCONFIRMED and should be run by the reviewer (`run_part.gd -- --part=6 --of=8`).

## Fix round
1. `QuietRings.teardown()` now nulls `_d`, `held_by`, `is_mine`, `watcher_at` and clears `_spots`, `_held_once`, `_freed`; `step()` and `move_spot()` are no-ops afterwards (test added).
2. `gate_checkers` defaults to false; `StarfallDirector._open_rings()` sets it true (Warning unchanged).
3. `move_spot(i, at)` first releases every man and citizen held for spot i through the normal release path (`_release_spot`, shared with `_release_posts`), then moves; the next `step()` clears the new place. Doc-commented and tested.
4. `send_off_watchers` latches one attempt per watcher (`_watcher_tried`); `watcher_gone` doc now says it fires at send_off (use `left_the_map` for leaving the map). Test added.
5. groundwork.md has a note that BURN_BANNER, DREAMT and watcher_gone are MissionDirector members: branches must not redeclare them.
Focused: test_quiet_rings 21, test_director_helpers 20, test_warning_quiet 88, test_starfall 135 all green.
