# KAK Crusade War 4, round 2: The Battle Line - Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use
> checkbox (`- [ ]`) syntax. Process: `.claude/skills/kak-milestone/SKILL.md` (sonnet implementers through `implementer.md`, opus final review).

**Goal:** Our army stands before the gate in three wide companies, steps out to meet Halcyon, turns in on his sides, uses a reserve and walks
home. At least a third of our foot fights while the enemy is near.

**Architecture:** `WarDeploy` keeps one position. `CrusadeMuster` splits our spears and veterans into three companies, and `WarSquad` learns a
wide shape (three rows, ranks filling the front row's ends). A pure class, `WarBattleLine`, decides each company's state and place from plain
facts; `CrusadeDirector` feeds it and turns its answers into the squads' existing `PRESS`/`HOLD` orders. Halcyon's bodies use the same fight
rule and share out our front, go round its ends or wait in rows behind.

**Tech Stack:** Godot 4.7.2, GDScript. Tests are `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check`, `t.near`),
registered in `tests/run_all.gd` `SUITES`. Director tests build the headless War Field with `tests/test_crusade_director.gd` `_world(...)`.

**Spec:** `docs/superpowers/specs/2026-12-24-kak-battle-line-design.md` (§ numbers below are its own).

## Global Constraints

- **Worktree:** `C:\BURIN_NITRO\Godot\GIT\vfxProve-crusade`, branch `feat/crusade-battle-line` (from feat/staging `d48efe34`). Never touch
  `vfxProve-cw4-engines` (the user's play test launchers start there). `tests/zz_one.gd.uid` is not ours.
- **Never push.** Landing goes through `kak-tools/stage.sh` onto feat/staging, by the controller, as one squashed commit without the user's
  Windows account name.
- **Commands.** `G=/c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh` (memory guard; never the .exe directly), always with `timeout`.
  Import after a new `class_name` or test file: `timeout 900 $G --headless --editor --path . --import >/dev/null 2>&1`, twice.
  Focused test: `timeout 600 $G --headless --path . -s res://tests/run_part.gd -- --only=<stem>`; expect `failures=0`.
  Full suite, full references and the balance check: on GitHub only, started by the controller from a clean committed tree.
- **Only the crusade changes** (§9). Non-crusade reference rows never move. Every `crusade_*` row moves; Task 12 re-records them once.
- **No luck:** no unseeded randomness and no dependence on dictionary order. The same muster gives the same battle.
- **Figures as keys:** never loop over a dictionary keyed by figures and never keep a possibly freed one in a typed variable. Key by instance id.
- **Halcyon's sizes, waves, health, blows and commanders do not change** (user, CW2-18). No god power's number changes.
- **Orders of the user that stay:** idle front men rest (2026-12-22); the crossbows' two stands at (31.5, +-12.8) (CW3-22); army sizes and
  fronts of 150 and 50.
- **Mission rules:** waits at most 60 s, idle at most 45 s, doing nothing loses, nothing hidden. Screen text never names a power.
- Scripted and windowed runs use `user://test_*`, never `kak_save.cfg`.
- **Commits** end with a blank line and the Co-Authored-By line of the agent's own system reminder. Every decision the plan leaves open becomes
  a `Ruling:` line in the task report; Task 12 collects them in `docs/KAK_Crusade_War_Rulings.md`.

## Review Focus

1. **A very small host** (8 men: 4 spears, no veterans, one or two brawlers): one company, no crash, no empty squad, the night plays to its end.
   *Task 3.*
2. **A company is gone in the middle of a move** (killed, broken, or turned while stepping out or turning in): the others go on, nobody waits for
   it, no freed squad is asked. *Task 6.*
3. **A pit, crack or fire opens under or before the line** at home, mid step and mid turn: nobody walks in, and the line comes home by itself
   afterwards. *Task 6.*
4. **The ram or the tower arrives while the company in its way is out, fighting or turned in:** the lane opens where the company is, or is not
   needed; no man is left standing in the engine. *Task 9.*
5. **An old save** whose last battle names the hill or the ford loads, and the next battle stands at the gate. *Task 2.*

## Numbers

Starting values. Only Task 10 and Task 11 change them, and only those marked T.

| Constant | Value | Home |
|---|---|---|
| `GATE_LINE_X` (home) | 28.0 (was 31.0), T | `WarDeploy` |
| `WALL_REACH_BONUS` | 5.0 (was 3.0), T | `WarDeploy` |
| `STAKES_AHEAD`, `OIL_X` | 5.0 (was 2.5), 20.5 (was 24.0) | `WarDeploy` |
| `RESERVE_BACK`, `RESERVE_SIDE`, `PROPHET_BACK` | 3.0, 3.5, 3.0 | `WarDeploy` |
| `ROWS`, `COMPANY_MIN` | 3, 6 men | `WarBattleLine` |
| `MEET_AT`, `STEP_MAX` | 7.0, 2.6 (P2), T | `WarBattleLine` |
| `FREE_AT`, `TURN_AFTER`, `TURN_MAX` | 5.0, 3.0 s, 7.0, T | `WarBattleLine` |
| `BACK_AFTER` | 3.0 s, T | `WarBattleLine` |
| `FIGHT_ROWS`, `LEASH_FIGHT` | 2 (fixed by the spec), 1.5, T | `WarSquad` |
| `WAKE_FIGHT_R` | 2.4 (leash plus a spear's reach) | `WarHost` |
| `LANE_HALF`, `LANE_OPEN`, `LANE_SHUT` | 1.6, 4.0 before the front, 1.0 behind the rear row | `WarBattleLine` |
| `WAIT_GAP` | 1.5 | `WarBattleLine` |

## Rulings this plan makes

- **BL-1** Left is `+WarDeploy.side_of(facing)` (ground +y, the lower left of the screen), as `_wrap_words` has it.
- **BL-2** A company is one or two plain squads, not a battalion: left and right are spears; the centre is the veterans' squad in front and a spear
  squad behind it that moves up as the veterans' rows empty. `F1:line` leaves `WarBattalion.GROUPED`.
- **BL-3** Our fighters stay about 25 spears at the start (user: fronts of 50 and 150). They stand in the middle of the front row; rank soldiers fill
  the row's ends and the rows behind, and wake when a foe comes near.
- **BL-4** `_anchors.line` stays the line's home. Everything that asks where our front is now asks `CrusadeDirector.line_front()`.
- **BL-5** "An enemy body within 7" counts only bodies before the line; one beside or behind it is the reserve's work.
- **BL-6** The front is shared: a body of Halcyon's that arrives takes a free stretch of our front, else goes round a free end, else waits in rows.
- **BL-7** A fire arrow is not loosed while one of ours stands within the pot's burn radius plus 0.5.

## Pre-flight rulings (binding; the evidence is in the workspace's preflight.md)

They win over a task's text where the two differ.

- **P1** (5, 6) For touching, free and MEET a body counts for a company only when its span along the line covers at least a third of the company's width, or at least half of the body's own width lies before the company (span widened by half the gap, 0.225; amended after Task 5's review); the distance is measured along the facing. For the whole
  line any overlap counts, and the body's lead is before the front row.
- **P2** (5) `STEP_MAX` 2.6. `side_pose` may slide the company along the body's side toward our line by up to 0.45 to come within `TURN_MAX`.
- **P3** (3) `WarRanks.place_of(file, row)` and `file_x(file)` are the only sums over `seat0`; `file_of`, `row_of`, `settle_file`, `_fill_across`, `step_up_for`, `_row_depth` and the rank layer use them.
- **P4** (3) A squad with `wide_files > 0` lays fighters and ranks from `wide_slots` before `rank_layout` is asked, whatever way it faces, wherever the template is built. `_our_layout` stays for the reserve only.
- **P5** (3) The centre is one grid: `wide_slots(n, files, seat0 := 0)`, the spears start at seat `vets` (`row0 = vets / files`, `seat0 = vets % files`). When a file has no living veteran left, its front spear takes that place at the next look.
- **P6** (8) "Goes round an end" is tested at Aldermere level 1, staged. A body too deep for the end waits in rows.
- **P7** (9) A man in the lane is mirrored at its nearer edge and goes `rows` rows back. Every company the lane overlaps opens. `ranks.walk_next = true` before the resync; step-up and row reads use the template without the lane.
- **P8** (3, 7) A reserve half's ranks stand behind its fighters toward the wall, 8 files wide, nobody past |y| 5.5. `_beside_layout` goes.
- **P9** (2, 8) Until Task 8 nobody goes round at the gate, however far our line has stepped out. Task 2 cuts the staged hill and ford cases of `test_crusade_wrap`; Task 8 writes the gate's.
- **P10** (2) The catapult's emplacement is measured from (31, 0), a constant of `WarCatapult`'s own.
- **P11** (2) Also in Task 2's list: `war_works.gd:73-75`, `war_field_dressing.gd:178-195`, `crusade_info.gd:52`; tests `test_war_works`, `test_war_field_dressing`, `test_war_line`, `test_war_formation`, `test_war_scenes`, `test_war_field`,
  `test_crusade_tools`, `test_crusade_ui`, `test_crusade_marks`; `behaviour_check`'s `workshots`. `LINE_X` becomes `WarDeploy.GATE_LINE_X`.
- **P12** (3) Also: `test_war_line:391-440`, `test_crusade_great_host:275-282, 439`, `test_crusade_named_battle:89`, the F1 cases of `test_war_battalion`; each change is named with its reason in the report.
- **P13** (2, 3) `VET_FRONT` and `_vet_front` go: the veterans' row is the front row.
- **P14** (3) A wide squad lends builders from its ranks first. Its fighters keep their places; a hole is filled from the same file only.
- **P15** (3, 4) `fight_row` of a man out of the ranks adds the rows the fighters fill (0 in a wide squad).
- **P16** (3) `stand()` sets `line_span` to the companies' real half width.
- **P17** (6) `_our_line_box` counts only companies in line; `_line_end_goal` reads the ranks too.
- **P18** (1, 6) One shared list of the roles that are bodies: line, hold, vanguard, shoot, flank, riders, guard, champion.
- **P19** (3) A company's first living squad bears its one banner, at `BATTALION_BANNER_SCALE`.
- **P20** (3) A wide squad's ranks sort by strips of at most 4 files.
- **P21** (3) A wide squad does not bend.
- **P23** (2) `WarFarm.STAKE_X` 22.0, our torch posts at x 30.0.

---

### Task 1: The count

**Files:** Create `tools/dev/crusade_census.gd`, `tests/test_crusade_census.gd`. Modify `tools/dev/behaviour_check.gd` (a `--case=census` branch beside
`--case=none`), `tests/run_all.gd`. Model: `.superpowers/sdd/2026-12-21-cw4/playtest/zz_census.gd`.

**Interfaces - Produces:** `class_name CrusadeCensus`
- `static func read(d: CrusadeDirector) -> Dictionary`: `{"t", "ours", "fighting", "theirs", "theirs_fighting", "near", "home_max", "through"}`.
  `ours` counts living men of the roles `line`, `gate`, `charge` (fighters, resting men, ranks) that are not turned; `near` is whether a body of
  Halcyon's (roles line, hold, vanguard, shoot, flank, riders, guard, champion) has a living man within 7 of one of them.
- `func note(row: Dictionary)`, `func summary() -> Dictionary`: `{"share"` (mean of fighting/ours over the rows with `near`), `"idle_max"` (the longest
  run of seconds with `near` and no one of ours fighting), `"home_max", "through", "rows"}`.
- Until Task 6, `home_max` and `through` are 0. Printed line: `CENSUS town=.. level=.. seed=.. share=0.12 idle_max=31.0 home_max=0.0 through=0 rows=140`.

- [ ] Test `_summary`: rows `{ours 100, fighting 40, near true}`, `{100, 0, true}` twice at 1 s steps, `{100, 0, false}` give `share` 0.133 (+-0.001) and
  `idle_max` 2.0; no near row gives `share` 0 and `rows` 0.
- [ ] Test `_field`: at 0 s of a dev battle `ours` equals the muster's F1 + F3 + F4 and `fighting` is 0.
- [ ] Run RED, implement, run GREEN (`--only=test_crusade_census`).
- [ ] Record the start: `--scenario=crusade --case=census` at Aldermere level 1 and `--muster=capital --crusade-level=7`, seeds 1-3. Put the six lines in the
  report. Commit `feat(crusade): a count of who fights`.

### Task 2: One place

**Files:** Modify `src/game/war/war_deploy.gd`, `war_captains.gd`, `war_commander.gd`, `war_works_site.gd:542-557`, `src/game/mission/crusade_director.gd`
(every `_anchors.at` test, `_perks`, `_crest_edge`, `_cut_halcyon`, `stand_at`, `force_captains_at`, `LINE_X`), `tools/dev/behaviour_check.gd:6194-6200`,
`tools/dev/cw4_shots.gd`; tests `test_war_deploy`, `test_war_captains`, `test_crusade_wrap`, `test_crusade_great_host`, `test_crusade_wall`, `test_crusade_director`,
`test_war_works_build`, `test_crusade_cw4_seams`, `test_results`, `test_god_slot`.

**Interfaces - Produces:**
- `WarDeploy.anchors(field: WarField) -> Dictionary` (no `at` parameter; keys `line, facing, line_span, prophet, veterans, reserve` (Array of two points,
  left first), `archers, archers_span`), `WarDeploy.work_spots(field) -> Dictionary`, `WarDeploy.perks() -> Dictionary` (`wall_reach`, `wall_cover` only).
- `WarCaptains.choose(commander, tools, h, c) -> Dictionary` keeps its keys; `at` is always `"gate"`. `choose_at`, `--captains` and `force_captains_at` go.
- `CrusadeDirector.stand() -> void` replaces `stand_at(at)`.

Works order by row (the numbers of works do not change): zealot `oil, oil, stakes, barricade`; siege and engines `barricade, stakes, oil, oil`; hunter and riders
`stakes, barricade, oil, oil`; plain `stakes, oil, oil, barricade`. Banners, exactly:

| Row | Banner |
|---|---|
| zealot | `THE CAPTAINS HOLD THE GATE - OIL ON THE ROAD` |
| siege, engines | `THE CAPTAINS HOLD THE GATE - A BARRICADE FOR THE ENGINES` |
| hunter, riders | `THE CAPTAINS HOLD THE GATE - STAKES FOR THE RIDERS` (`KNIGHTS` when no riders come) |
| plain | `THE CAPTAINS HOLD THE GATE - STAKES FOR THE KNIGHTS` |

Commander words: zealot tell `He charges early: oil burns him.`, counter `Light the oil on the road; wreck the ram first.`; decree against the zealot
`Pen the first block on the road.` `line_of` always says `Your captains hold the gate against ...`.

- [ ] Tests: `anchors` gives line (28, 0), facing (-1, 0), reserve (31, 3.5) and (31, -3.5), prophet (31, 0); stakes stand at x 23.0, road oil at x 20.5, the dock pot and
  the barricade where they were; for every commander x level 1-7 x town `at == "gate"` and the works count equals today's `works_count(h)`; `perks()` has exactly two keys.
- [ ] Test `_reach`: a front-row wall archer reaches a foe straight before him at x 24.3 and none at x 23.5.
- [ ] Test `_old_save` in `test_god_slot`: a slot whose `deploy_last` is `{"at": "hill"}` loads, and the next night's director stands at the gate.
- [ ] Test `_no_fire_on_ours`: with three of Halcyon's on the pot and one of ours 2.9 from it no arrow flies; when he steps away it does (BL-7).
- [ ] RED, implement, GREEN. `grep -rnE '"(hill|ford)"' src` finds only the terrain (`war_field*.gd`). Commit `feat(crusade): our army always holds the gate`.

### Task 2b: A column straightens before it forms its line

`test_crusade_on_the_field` is red since Task 2 (3 of 16): with our line at x 28 Halcyon's hold block meets `WarSquad.FORM_RANGE` while it is still bent round the road's corner at (4, -4), so its rear ranks run to their
places abreast (up to 6.4 a second); at the Capital level 7 a crossbow rank stands past the map's edge at 210 s.

**Files:** Modify `src/game/war/war_battalion.gd` (the column's change to abreast), `war_squad.gd` or `war_ranks.gd` where the cause lies; tests `test_war_battalion` or `test_war_ranks_march`.

- [ ] A small staged test for each fault first (a bent column that forms; the crossbows' ranks at the edge), RED, so that nobody needs a whole battle to see it.
- [ ] Rule: a block in column whose trail is still bent marches on until its whole length lies on one straight stretch before it forms, unless a foe stands within 8 of one of its men; then it forms at once, and no rank ever
  goes faster than 3.8 a second to his place. The edge fault: find the cause and mend it there.
- [ ] GREEN, then `test_crusade_on_the_field` 16 of 16 with its bounds unchanged. Commit `fix(crusade): a bent column straightens before it forms its line`.

### Task 3: Three wide companies and the reserve's posts

**Files:** Modify `src/game/war/war_formation.gd`, `war_squad.gd` (the ten `in_battalion()` gap sites, `_index`, `_rank_of_slot`, `ranks_resync`), `war_ranks.gd` (`file_of`,
`row_of`), `war_battalion.gd` (`GROUPED`), `crusade_muster.gd` (`squads`), `crusade_director.gd` (`_spawn_ours`, `stand`), `src/game/war/war_battle_line.gd` and
`tests/test_war_battle_line.gd` (Task 5 makes both); extend `tests/test_war_formation.gd`, `tests/test_war_step_up.gd`.

**Interfaces - Produces:**
- `WarBattleLine.companies(spears: int, vets: int) -> Array[Dictionary]`: `{"name", "files", "spears", "vets", "y"}`, order left, centre, right; `y` is the company's middle along
  `side_of(facing)`. Fewer than `3 * COMPANY_MIN` men: one company, `centre`. Files in all: `ceil((spears + vets) / ROWS)`; the centre has
  `max(round(files / 3), ceil(vets / ROWS))` of them, left and right share the rest (left the odd one).
- `WarFormation.wide_slots(n: int, files: int) -> PackedVector2Array`: slot `k` in row `k / files`, file `_centre_out(files)[k % files]`, gaps `BLOCK_GAP_X`, `BLOCK_GAP_Y`.
- `WarSquad`: `var wide_files := 0` (0: every squad as today), `var tight := false` (block gaps without a block), `var row0 := 0` (rows of its company before its first),
  `func fight_row(p: Person) -> int` (`row0` + his row, whether a front man, a resting man or one out of the ranks).
- `WarRanks.seat0 := 0`: `file_of(i)` and `row_of(i)` count from `slot[i] - first_slot + seat0`.
- `CrusadeMuster.squads(OURS_SIDE)` rows of roles `line` and `gate` carry `"company"`; fighters are shared by the men of each company, at least one each.
- `CrusadeDirector._companies: Array[Dictionary]` `{"name", "squads": Array[WarSquad], "home": Vector2, "half": float}`; each squad's `block_place` is its company's name.

- [ ] Tests `_companies`: (115, 0) gives 39 files as 13, 13, 13 and `y` +5.85, 0, -5.85; (39, 76) gives a centre of 26 files holding all 76 veterans; (4, 0) gives one company of 2 files; over
  spears 0-150 x vets 0-80 the men add up, neighbours touch (gap of middles minus half widths <= 0.45) and no company is empty.
- [ ] Tests `wide_slots(39, 13)`: three rows of 13, widest |x| 2.7, slot 0 in the middle of row 0. With 9 fighters and 30 ranks no two men share a slot and row 0 holds 13.
- [ ] Test `_step_up_wide`: the front man of a file falls; the man behind him in that file is in his place within 2 s and no other file moves.
- [ ] Test `_small_host` (Review Focus 1): a host of 8 plays 60 s with no error and one company.
- [ ] Test `_pots_clear`: at home at the Capital level 7 and Aldermere level 1 nobody of ours stands within 3.0 of either oil pot; `test_war_works_build`'s `_volley` no longer leaves the reserve out of `ours`.
- [ ] Test `_field_line`: at the Capital level 7 the living men of the three companies span |y| <= 9.0 and x from 27.5 to 29.5, and the two reserve halves stand at their posts.
- [ ] RED, implement, GREEN, then `test_war_ranks`, `test_war_wake`, `test_war_rest`, `test_war_battalion`, `test_war_squad`. Commit `feat(crusade): three wide companies before the gate`.

### Task 4: The front two rows fight

**Files:** Modify `src/game/war/war_squad.gd` (`_may_engage`, `_engages`, `_leash_for`, `_tether`, `_threats`), `war_host.gd` (`_wake_at_blades`); tests `test_war_line`, `test_war_wake`, `test_war_rest`.

**Interfaces - Consumes:** `fight_row`. **Produces:** `WarSquad.FIGHT_ROWS := 2`, `WarSquad.LEASH_FIGHT := 1.5` (both sides, replacing `LEASH_OURS` and `LEASH_THEIRS`),
`WarHost.WAKE_FIGHT_R := 2.4`.

Rule for a `hold_line` squad (ours and Halcyon's): a man whose `fight_row` is below `FIGHT_ROWS` fights and is tethered by `LEASH_FIGHT`, also when he is out of the ranks; the others
keep `REAR_LEAN` and `_threats`. A rank in a fighting row wakes for a foe within `WAKE_FIGHT_R`, the others within `CONTACT_WAKE_R`; at most `CONTACT_WAKES_PER_LOOK` a look as today.

- [ ] Tests: in a 39-man company against a pressing block, men of rows 0 and 1 fight, woken ranks among them, and none of row 2; a fighter is never more than 1.6 from his slot; a foe 2.6 from the slot is
  let go; Halcyon's block obeys the same three checks; a squad without `hold_line` behaves as before.
- [ ] Change the old checks that pin 0.5, 0.8 and "a rank behind Halcyon's front one never fights" to the new rule, each named in the report.
- [ ] RED, implement, GREEN. Census at both rows, seed 1, in the report. Commit `feat(crusade): the front two rows fight, on both sides`.

### Task 5: The line's judgement (pure)

**Files:** Create `src/game/war/war_battle_line.gd` (`class_name WarBattleLine`, with every constant of its rows in Numbers), `tests/test_war_battle_line.gd`. Modify `tests/run_all.gd`.

**Interfaces - Produces:**
- `enum State { STAND, MEET, FIGHT, TURN_IN, BACK }`
- `class Company`: `name: String, home: Vector2, half: float, state: int, at: Vector2, face: Vector2, lead: Vector2, alive: int, broken: bool, touching: bool, free_for: float`
- `func setup(facing: Vector2, companies: Array[Company]) -> WarBattleLine`
- `func look(dt: float, bodies: Array[Dictionary]) -> Array[Dictionary]`: sets each company's `state`, `at`, `face`; returns the events `{"kind": "out" | "turn" | "back", "company"}`. A body is
  `{"id": int, "pts": PackedVector2Array, "lead": Vector2, "face": Vector2, "hw": float, "deep": float}`; the caller leaves out the dead, the broken and the engines' crews.
- `func out() -> float` (how far the line stands before home now), `static func side_pose(c: Company, body: Dictionary, facing: Vector2) -> Dictionary` (`{"at", "face"}`; empty when it
  lies more than `TURN_MAX` from home), `var ground: Callable` (`(from: Vector2, to: Vector2, half: float) -> Vector2`, the farthest safe point; none: `to`).

Rules, in this order at every look:
1. The line's distance is one number. A body before the line within `MEET_AT` of its front sends it out, no farther than `STEP_MAX` and no farther than touching (`CONTACT_GAP` 0.9) the
   nearest body. It does not go back while a body is within `MEET_AT`; after `BACK_AFTER` without one it goes home.
2. A company that touches is in FIGHT, whether the line still moves or not.
3. Left or right turns in after `TURN_AFTER` with no body within `FREE_AT` of its own front while the centre, or the only company beside it, touches a body. It takes `side_pose`: along that body's
   near side, facing it, its inner end level with the body's front row. It does not turn when another body stands within `MEET_AT` of its home front, or would reach it within the time the
   turn takes at a walk.
4. A turned company goes back into line when its body is gone or another body comes within `MEET_AT` of its home front.
5. The centre never turns in. Broken and empty companies are skipped and never waited for.

- [ ] Tests (each a scripted list of bodies stepped at 0.25 s): nothing within 7 leaves all in STAND at home; a body closing from 12 sends all three out by the same distance, never past `STEP_MAX`,
  and they stop with a gap of 0.9 +-0.1; a body before the centre alone turns left and right in after 3 s, not before, facing (0, -1) for left and (0, 1) for right, within 7.0 of home; a second body 6 before
  the left company's home keeps it in line, and calls it back when it was turned; the centre never leaves FIGHT, MEET, BACK or STAND; 3 s with nobody near brings all home; a broken left company changes nothing for the others;
  `ground` that stops at 1.0 holds the whole line at 1.0; two runs of the same script give the same states.
- [ ] RED, implement, GREEN. Commit `feat(crusade): the battle line's judgement`.

### Task 6: The line steps out on the field

**Files:** Modify `src/game/mission/crusade_director.gd` (`_look`, `_front_point`, `_press_look`, `_our_line_box`, `_line_look`, `line_at`), `src/game/war/war_squad.gd` (`_advance`), `tools/dev/crusade_census.gd`.
Create `tests/test_crusade_battle_line.gd`.

**Interfaces - Consumes:** Task 3's `_companies`, Task 5. **Produces:** `CrusadeDirector.line_front() -> Vector2` (the middle of our front now), `battle_line() -> WarBattleLine`,
`_bodies_near() -> Array[Dictionary]`; `WarSquad.face_to := Vector2.ZERO` (set: the squad turns to it and not to its nearest foe).

- The look asks `WarBattleLine.look` every `LOOK`; a company's squads get `PRESS` at `at` (the centre's spears behind the veterans' living rows) and `face_to = face`; at home with STAND they get `HOLD`.
- `_front_point`, `_press_to` and the routes' ends follow `line_front()`: a pressing body whose point moved more than 0.3 is ordered to the new one. The Siege-master's wait stays measured from home.
- The Prophet goes with the centre, `PROPHET_BACK` behind it. `ground` asks `hazards` and the walk grid. A rallied company goes home to its place, not to the line's end.
- Banners, once a battle each: `THE LINE STEPS OUT`, `THE %s COMPANY TURNS IN` (LEFT, RIGHT), `THE LINE COMES HOME`.
- Census: `home_max` is the farthest a company's lead stood from its home, `through` the number of living men of a line, hold or vanguard body behind the rear row between the line's two ends while the centre stands.

- [ ] Tests on the field: at the Capital level 7, no god, the line is out within 10 s of the first body coming within 7, all companies have the same distance +-0.3 while in MEET, and an outer company turns in at least
  once in 200 s; when the last near body is removed every man stands within 0.6 of his home slot after 20 s; no company's lead is ever past 7.0; two runs of 200 s give the same census line.
- [ ] Test (Review Focus 2): the left company is killed whole while it turns in, then the right one is broken in MEET; the battle runs 60 s more with no error and the centre still fights.
- [ ] Test (Review Focus 3): a pit 2 before the line keeps it at the lip with nobody inside; a pit under the turning company's way stops the turn; after it closes the line is home within 25 s.
- [ ] Test: a man lifted while the line is home and set down while it is out walks to his place in the line now; a rank woken in mid step does not jump (position within 0.01).
- [ ] RED, implement, GREEN, then every `test_crusade_*` and `test_war_*` suite. Census at both rows, seeds 1-3. Commit `feat(crusade): our line steps out to meet the enemy`.

### Task 7: The reserve

**Files:** Modify `src/game/war/war_battle_line.gd`, `src/game/mission/crusade_director.gd` (`FLANK_REACH`, the `charge` squads), `tests/test_war_battle_line.gd`, `tests/test_crusade_battle_line.gd`, `tests/test_war_line.gd` (`_flank_guard`).

**Interfaces - Produces:** `static func reserve_calls(companies: Array[Company], ends: Array[Dictionary], halves: Array[Dictionary]) -> Array[Dictionary]`: `ends` are bodies beside or behind the line
`{"id", "at", "s"}` (`s` +1 left, -1 right), `halves` `{"i", "alive", "busy": String}`; the answer is `{"i", "to": Vector2, "why": "broke" | "end" | "worn"}`.

- Order: a broken company's place; a body at an end or behind; the company with the fewest living men by share, below 0.7. The half on that side goes first. One half stays unless there are calls of the first two kinds on both sides.
- A half keeps its errand until it is over (the company rallied or its place is held by the half; the body is gone, broken or 9 away; the worn company is out of contact), then goes to its post.
- The halves are loose with `LEASH_FIGHT` at the place they go to. Banner once: `THE RESERVE GOES IN`.

- [ ] Tests: each `why` alone sends the near half; broken left and riders on the right send both; worn left and worn right send only one; a finished errand brings it back; a half with nobody alive is never sent.
- [ ] Field test: riders at Aldermere level 7 meet the reserve's half on their side before they reach the Prophet, or within 3 s of reaching the line's rear.
- [ ] RED, implement, GREEN. Commit `feat(crusade): the reserve goes where the line needs it`.

### Task 8: Halcyon shares the front, goes round, or waits

**Files:** Modify `src/game/mission/crusade_director.gd` (`_wrap_look`, `_wrap_walled` and `WRAP_WALL` go, `_front_planned`, `_close_in`, `_champion_goal`, `_escort_look`), `src/game/war/war_battle_line.gd`, `tests/test_crusade_wrap.gd`,
`tests/test_crusade_commander_battle.gd`.

**Interfaces - Produces:** `static func free_front(lo: float, hi: float, taken: Array[Vector2], hw: float, want: float) -> float`: the place nearest `want` along our front where a body of half width `hw` has at least 0.7 of its width
free of the spans in `taken`; `INF` when there is none.

- A pressing foot body asks for `free_front` first and slides there; then for a free end (`WRAP_PER_SIDE` 1 as today); else it stands `WAIT_GAP` behind the rear row of the body before it, in rows, and asks again every `WRAP_LOOK`.
- No wrap at an end whose company is turned in; the body takes that company on instead.
- The ram's guards (escort squads) and the Champion stop at `CONTACT_GAP` before our front and fight there. With the ram wrecked the Champion goes for the centre company.

- [ ] Tests `free_front`: an empty front of -8 to 8 gives `want`; one body on the middle moves the next beside it; three bodies of half width 2.7 fill it and the fourth gets INF.
- [ ] Field tests at the gate: staged at Aldermere level 1, a third foot body whose column has not joined goes round an end (P6); at the Capital level 7 no foot body waits while the front has a free stretch; no two foot bodies' front rows overlap by more than 0.3 of a width after 10 s side by side; a waiting body stands clear of the one before it and
  moves up within 5 s of its fall; the Champion and the Siege-master's escort are never behind our rear row while the centre stands;
  a body on its way round an end goes round a pit in its way and never walks into a solid (the two cases Task 2 cut from `test_crusade_wrap`).
- [ ] RED, implement, GREEN. Commit `feat(crusade): Halcyon's bodies share our front`.

### Task 9: A lane for the engines

**Files:** Modify `src/game/war/war_battle_line.gd`, `war_squad.gd` (`_offset`, `ranks_resync`), `crusade_director.gd`; tests `test_war_battle_line`, `test_crusade_battle_line`.

**Interfaces - Produces:** `static func lane_slots(offs: Array[Vector2], x: float, half: float, rows: int) -> Array[Vector2]`: every offset within `half` of `x` goes behind the nearest file outside the lane, `rows` rows farther back; the others stay.
`WarSquad.lane := Vector2.ZERO` (x in the squad's frame, half width; half 0: none).

- The lane opens when the ram or the tower, still rolling, is `LANE_OPEN` before the front of the company its road crosses, follows the road's place on the front, and shuts when the engine is `LANE_SHUT` behind the rear row, wrecked, or stopped for 5 s.
  The Prophet and the reserve step aside from it. A company turned in or gone needs none.

- [ ] Tests: `lane_slots` leaves nobody within the lane, moves nobody outside it and gives no two men one place; on the field the ram passes with no living man of ours within 0.8 of its middle, and every man is back in his file 6 s later; the same with the
  company out by `STEP_MAX`; a ram wrecked in the lane shuts it (Review Focus 4).
- [ ] RED, implement, GREEN. Commit `feat(crusade): our line opens a lane for the ram`.

### Task 10: A third of us fights, and the god still decides

**Files:** Modify the numbers marked T, `src/game/mission/crusade_director.gd` (`MILITIA_BLOW`), `src/game/war/war_morale.gd` (`OURS_BREAK`), `tools/dev/routes/crusade.gd`; `tests/test_crusade_census.gd`.

- [ ] Census, Capital level 7 and Aldermere level 1, seeds 1-3: `share` >= 0.333 as the mean of each town's three, `idle_max` <= 10.0, `home_max` <= 7.0, `through` = 0. Below it, trace which rows or companies stand and why before changing a T number.
- [ ] Balance check on GitHub (controller): `kak-tools/crusade_gate_ci.sh <seat> bl-1 <worktree> <outdir>`. Wanted: `set=all PASS`, every none run lost, the base median 147-221 s.
- [ ] When our side wins with no god acting, change in this order and stop at the first that works: T distances and times; `MILITIA_BLOW`; `OURS_BREAK`; no wrap at the gate (`_wrap_look` off). Halcyon's numbers only after asking the user.
- [ ] When a god type loses, fix its scripted player first, then the same list. Never a power's number.
- [ ] Put the final census limits into `test_crusade_census` for seed 1 of both towns. Commit `balance(crusade): the battle line`.

### Task 11: The frame rate

- [ ] A bench worktree `../vfxProve-bl-bench`: check out `d48efe34` and the branch head in turn, three on-screen reads each, on a plugged-in quiet laptop, with `.superpowers/sdd/2026-12-21-cw4/bench_window_one.sh` and
  `--mission=crusade --muster=capital --crusade-level=7 --look=day --bench-works --bench-after=185 --bench-prof`, through `heavy.sh --slots=12`.
- [ ] Limit (§9): the mean frame time at most 10 % above the start's, the slowest 1 % at most 10 % above. Over it: profile, then make waking, resting and the look cheaper. Not the army sizes, not the third. If it cannot be met, the controller asks the user.
- [ ] Commit any change with its before and after reads in the message.

### Task 12: Pictures, words, references

**Files:** `tools/dev/cw4_shots.gd`, `src/game/mission/mission_info.gd`, `docs/KAK_Crusade_War_Rulings.md`, `tools/dev/refs/references.tsv`.

- [ ] Pictures by day and night at Aldermere level 1 and the Capital level 7: at home with the gate behind, the step out, the fight, a turn in, the reserve in a hole, the ram's lane, the return. The controller looks at each against §1 and sends faults back.
- [ ] The Mission Info card and the Results screen say nothing of a hill or ford stand; `BL-*` and the reports' `Ruling:` lines go into the rulings file under "Round 2: The Battle Line", with what they replace (CW3-3, CW3-4, CW3-10, CW3-19, "no wrap at the gate").
- [ ] The controller runs the full suite and all references on GitHub, reads that only `crusade_*` rows moved, and re-records them from that run.
- [ ] Launchers in the KAK Test Builds folder: `Play - Crusade Battle Line.bat` (Capital level 7) and `Play - Crusade Battle Line Aldermere.bat`. The older Crusade launchers move to the new build only when the user has it.

## Order

1 and 5 run first, side by side in two worktrees (they share only one line of `tests/run_all.gd`). Then 2, 3, 4, 6, 7, 8, 9 one after another: they share `war_squad.gd` and `crusade_director.gd`. Then 10, 11, 12, the final review and the landing.
