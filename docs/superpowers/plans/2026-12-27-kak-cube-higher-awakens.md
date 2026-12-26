# The Cube: the three higher Awakens Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to
> implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Process: `.claude/skills/kak-milestone/SKILL.md`
> (sonnet implementers, dispatch through `implementer.md`, touched references per task, everything else at landing). This plan gives
> signatures, tests and numbers, not function bodies.

**Goal:** A god at level 20, 30 and 40 can Awaken: The Young Tree, The Elder Tree and The Ancient Tree, each the Sapling's game with a larger
maze, attacks from more sides and one new problem, each with a stolen gift, a proof for every god type and a play-test launcher.

**Architecture:** One system, three more rows of numbers. `CubeMaze` and its callers learn any number of entrances (a refactor that leaves the
Sapling identical), `CubeChamber.for_id()` gains three rows, and the three new problems are `CubeRule` subclasses that a chamber row switches
on. Each rule lives in its own file and reaches the night only through neutral hooks. The three gifts are neutral scales (1.0) on the
crowd and the environment, set where the Watchful Bell's is.

**Tech Stack:** Godot 4.7.2 (Forward+), GDScript. Tests are `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`,
`t.check(cond, msg)`, `t.near(a, b, eps, msg)`), registered in `tests/run_all.gd` SUITES.

**Spec:** `docs/superpowers/specs/2026-12-27-kak-cube-higher-awakens-design.md` (approved; § below is its). Parent:
`2026-12-11-kak-cube-awaken-design.md` ("parent §"; its §13 to §15 win over its earlier sections). Rulings so far:
`docs/KAK_Cube_Awaken_Rulings.md`.

## Global Constraints

- Work only in the milestone's worktrees; never push; landing (`stage.sh`) is not part of this plan. The user plays all three before landing (§8).
- **The Sapling does not change (§1, §8):** `CubeMaze.of(CubeChamber.new()).signature() == 3118852982`, and the 21 rows of
  `tools/dev/refs/cube_t1.tsv` keep their checksums. Every task that touches `src/game/cube/`, `cube_director.gd` or a shared crowd file runs
  `bash tools/dev/refs_check.sh --only='^cube_t1_'` (expect `bad=0`). A moved row is a bug in the task, never a re-record.
- No other existing reference moves. Every new hook and scale has a neutral default. Without a gift nothing changes, bit for bit (§5).
- No luck: no random number in any Cube decision. People keep their own generators. No `NightVariety`.
- Higher tiers never change marchers' hit points (§2, user).
- No new god power, no new ability (§4), no new painted art, no new sound files (§6).
- `TierBook.ENDLESS_TOP` stays 2 (§5). Eclipse (level 50) is out of scope.
- Mission rules: no timed wait over 60 s, idle at most 45 s for an acting player, doing nothing loses 3 of 3, every type wins at least 2 of 3,
  countdown tags, no hidden losses.
- Freed people: loop untyped, `is_instance_valid()` before any typed assignment, key dictionaries by instance id. Never capture a person in a lambda.
- Any new code that draws a person goes through `PeopleArt.draw_cloth`. This plan draws only things beside people, at `p.foot_px()`.
- Both Might modes keep working (`GodNight.draft`, `--god-draft`; `tests/test_god_draft_switch.gd` green).
- Scripted and windowed runs use `user://test_*` files only, never `kak_save.cfg`.
- Commands, with `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`:
  - After a new `class_name` or test file: `timeout 900 $G --headless --editor --path . --import >/dev/null 2>&1` (twice in a fresh worktree).
  - Focused test: `$G --headless --path . -s res://tests/run_part.gd -- --only=<stem>` (expect `failures=0` and `checks` above 0).
  - Suite before a commit: `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "cube: suite" -- bash tools/dev/run_suite_parallel.sh 8`, or on GitHub
    `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/ci.sh --seat=<seat> --wait`, which runs the whole suite and all references. Either needs a seat (`kak-tools/seat.sh`).
  - Bots always run with `--fixed-fps 60` (the gate and reference scripts pass it).
- Implementers never kill a process they did not start. Commits end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.
- Every `Ruling:` line here, and each one made while building, goes into the rulings doc in Task 21. Implementers report theirs; they do not edit the doc.

## Numbers (first guesses, spec §2 and §3 unless marked "plan"; tuned only in Tasks 16 to 18)

| Name | `cube_t2` Young Tree | `cube_t3` Elder Tree | `cube_t4` Ancient Tree | Source |
|---|---|---|---|---|
| God level / tier it plays at / into | 20 / 2 / 3 | 30 / 3 / 4 | 40 / 4 / 5 | §2 |
| Might gauge (`TierBook.dp`) / slots | 8 / 4 | 10 / 4 | 13 / 5 | code |
| Cells / pitch / map | 12 / 4.5 / (-32,-32,64,64) | 14 / 4.5 / (-37,-37,74,74) | as Elder | §2, plan |
| Entrances (side, row or column) | west 2, east 9, north 9 | west 2, east 11, north 11 | west 2, east 11, north 11, south 2 | §2, plan |
| Shortcuts + route slots = slots / stones | 5+3 = 8 / 4 | 6+3 = 9 / 5 | 5+4 = 9 / 5 | §2, plan |
| Seats / reserve / stone south of the tree | 10 / 20 / 3.4 | 12 / 24 / 3.6 | 12 / 28 / 3.6 | §2, plan |
| Full ring ripens / dawn | 255 / 390 s | 270 / 420 s | 285 / 450 s | §2 |
| Believer Gate switch in the Fight | 4 | 5 | 6 | plan |
| Rules | bearer | bearer, breaker | bearer, breaker, gaze | §2 |

| Rule number | Value | Source |
|---|---|---|
| Light radius / marcher comes to / bearer frees himself | 4.0 / 2.0 s / 3.0 s | §3.1 |
| Hammering a gate / tag | 10.0 s / `BREAKS IN n` | §3.2 |
| Gaze full / a seen death / the look | 100 / 8 / 12.0 s | §3.3 |
| How far a marcher sees a death | 6.0, with a clear line | plan |
| A seal's longest life in the new chambers | 60 s | plan, mission rule |
| Layout: a road counts as long at | 1.5 x its open length | plan (the Sapling's `MIN_GAIN`) |
| Gifts | damage x1.2, spread interval / 1.25, fright reach x1.2 and freeze / 1.2 | §5, plan |

Waves (plan). Each group is one inquisitor and 3 soldiers; groups come 14 s apart; the list repeats. `b` = that group has the bearer, `k` = the breaker.

| Chamber | Wave 1 | Wave 2 | Wave 3 | Wave 4 |
|---|---|---|---|---|
| `cube_t2` | W, W b, N | E, N b, E, N | N, W b, E, W | W, E b, N, W, E |
| `cube_t3` | W, N b, W k, N | E, W b, E k, N | N, E b, W, N k, E | W, E b, N k, W, N |
| `cube_t4` | W, S b, N k, W | E, N b, S k, E, N | S, W b, E k, S, W | N, S b, W k, E, N, S |

## Where the spec and the code differ (read before Tasks 2, 3, 5 and 15)

1. **"No legal set may lengthen every road at once; the layout check enforces it."** Today's check demands the opposite. `CubeMaze._valid()` accepts a
   layout only if some legal set makes *both* roads at least 1.5 times as long. The Sapling's check stays; the new chambers get their own (Task 2).
2. **"Frightened" soldiers hardly exist.** `Crowd._react()` frightens soldiers only when a power asks for it (`soldiers_too`), and `Person.lure()` refuses a
   hurrying soldier. The bearer's light therefore protects mostly inquisitors and sleepers, and Halcyon's Voice reaches guards only under such powers.
3. **The arch painting fits west and east walls only** (`CubeArt._draw_arch` uses `_along_y`). North and south use the same painting mirrored (Task 8).
4. **M1 and the Sapling.** Changing how a sealed party behaves could move Passage's rows (Windfall seals a corridor and is a Tier 1 key). The fix is a chamber
   field that the Sapling leaves off (Task 4).
5. **`WalkGrid.open_street()` opens closed cells.** Eminent Domain and Erasing Distance call it. The maze's walls are plain blockers, so both would cut a way through them (Task 15).
6. **`awaken_state() == "unwritten"` becomes unreachable** at levels 20, 30 and 40. The state stays as a guard; its tests and photograph set it by hand (Task 9, 10).

## Review Focus

1. **A wave that never ends.** Marchers now wait behind a seal, so a long or permanent one (Windfall stands 180 s, a Solaris pit all night) would hold the Fight while the tree grows
   for free. A seal in the new chambers falls after 60 s, and a marcher the maze itself cuts off still leaves: `test_cube_rules._seal_waits`, `._cut_off_leaves` (Task 4).
2. **A power opens a maze wall for good.** After every key's cast each wall cell and raised gate cell is still solid: `test_cube_rule_powers._walls_stand` (Task 15).
3. **A gift applied twice or to an exact amount.** The Bishop's filter forwards into `damage()`, and Erasing Distance cracks a house to exactly under the crack line; a scaled call would destroy it:
   `test_rite_gifts._once`, `._crack_stays_standing` (Task 3).
4. **The bearer or breaker is killed and freed while his rule counts.** No engine error, no light, no tag, and the gate stays up: `test_cube_bearer._freed` (Task 5), `test_cube_breaker._killed_mid_count` (Task 6).
5. **A broken gate's stone is lost or doubled** when the wave ends just as the gate breaks: `test_cube_breaker._stone_back_once` (Task 6).

## File structure

| File | Holds | Tasks |
|---|---|---|
| `src/game/cube/cube_maze.gd` | layout with any number of entrances; road queries | 1, 2, 4 |
| `src/game/cube/cube_chamber.gd` | the four rows | 1, 2 |
| `src/game/cube/cube_rule.gd` (new) | the rule base class and its factory | 4 |
| `src/game/cube/cube_bearer.gd`, `cube_breaker.gd`, `cube_gaze.gd` (new) | one rule each | 4 (empty), then 5, 6, 7 |
| `src/game/mission/cube_director.gd`, `src/game/cube/cube_party.gd`, `cube_layer.gd`, `cube_chant.gd` | the night, the groups, Plan input | 1, 4, 15 |
| `src/game/cube/cube_art.gd`, `cube_sound.gd`, `src/game/town/cities/cube_city.gd` | look and sound per chamber | 1, 2, 8 |
| `src/game/god/rite_book.gd` | `GIFTS` (Task 3), `RITES` (Task 9) | 3, 9 |
| `src/environment/structure.gd`, `environment_field.gd`, `src/game/crowd/*`, `src/game/mission.gd` | the gifts' scales | 3 |
| `src/game/mission/mission_book.gd`, `mission_hints.gd`, `mission_steps.gd`, `mission_needs.gd`, `src/game/god/god_night.gd` | entry and words | 9 |
| `src/game/game.gd` | `--play`, photographs, FLOW | 10, 19 |
| `tools/dev/behaviour_check.gd`, `cube_gate.sh`, `routes/cube_kit.gd` (new) | bots and probe | 11 |
| `tools/dev/routes/cube_t2.gd`, `cube_t3.gd`, `cube_t4.gd` and `tools/dev/refs/cube_t2.tsv`, `cube_t3.tsv`, `cube_t4.tsv` (new) | one policy file and 21 rows a chamber | 16, 17, 18 |
| `tests/cube_rig.gd` (new), and the new `tests/test_*.gd` named in each task | tests | 1 registers all |

## Task order and what can run together

Tasks in one group touch no common file, with one exception: 16, 17 and 18 each edit their own function in `cube_chamber.gd` (`_t2()`, `_t3()`, `_t4()`). Each parallel
task gets its own worktree; the controller merges the group before the next starts.

| Group | Tasks | Waits for |
|---|---|---|
| A | 1 entrances as lists, 3 gifts | - |
| B | 2 chamber rows and layout check | 1 |
| C | 4 rule seam, seals, words | 2 |
| D | 5 bearer, 6 breaker, 7 gaze, 8 look and sound, 9 entry (9 also needs 3) | 4 |
| E | 10 `--play` and photographs, 11 dev tools | D |
| F | 12, 13, 14 power audits, Tiers 2, 3, 4 | 11 |
| G | 15 the audit's Cube rules | F |
| H | 16, 17, 18 policies, tuning, references; 19 FLOW (code beside them, its run alone) | 15 (19 needs 10) |
| I | 20 bench, then 21 rulings, launchers, final review | H |

Per-task sonnet review: Tasks 1 to 9, 11, 15 to 19. None for 10, 12 to 14 (their findings are reviewed with 15), 20 and 21. Opus final review in 21.

---

### Task 1: Any number of entrances; the Sapling identical

Spec §2, §7 A, §8. Pure refactor, no behaviour change.

**Files:**
- Modify: `src/game/cube/cube_maze.gd:21-22, 49-92, 134-146, 187-300, 337-370`; `src/game/cube/cube_chamber.gd:29-31`; `src/game/mission/cube_director.gd:103, 637-643, 783-792`;
  `src/game/cube/cube_layer.gd:205-220`; `src/game/cube/cube_party.gd:274-278`; `src/game/cube/cube_art.gd:637-638, 1568-1574`; `src/game/town/cities/cube_city.gd:75-100`; `tests/run_all.gd:35-37, 407-415`
- Create: `tests/test_cube_entrances.gd`, and a stub for each later test file: `test_rite_gifts`, `test_cube_chambers`, `test_cube_rules`, `test_cube_bearer`, `test_cube_breaker`, `test_cube_gaze`,
  `test_cube_look`, `test_cube_higher_rites`, `test_cube_tools`, `test_cube_tier2_audit`, `test_cube_tier3_audit`, `test_cube_tier4_audit`, `test_cube_rule_powers`, `test_cube_higher_routes`

**Interfaces:**
- Produces, `CubeChamber`: `var entrances: Array[Dictionary] = [{"side": &"west", "at": 2}, {"side": &"east", "at": 9}]` (`side` is west, east, north or south; `at` is the row, or the column for north and south).
- Produces, `CubeMaze`: `entrance_cells() -> Array[Vector2i]`, `entrance_side(k: int) -> StringName`, `entrance_name(k: int) -> String` ("WEST"), `lanes() -> Array[Rect2]` (the 16-wide walkable strip outside
  each entrance, in entrance order). `entrance_spawns()` and `steps_with()` return one entry an entrance.
- Produces, `CubeDirector`: `static func sides(names: Array) -> String` ("WEST", "WEST AND EAST", "WEST, EAST AND NORTH").

- [ ] **Step 1:** Create the stubs (`static func run(t) -> void: t.check(true, "stub: filled by Task N")`) and register all fifteen files after `test_cube_rite.gd` in SUITES, so no later task edits `run_all.gd`.
  Commit this alone (`test: places for the higher Awakens' suites`); Task 3 branches from this commit.
- [ ] **Step 2:** Write `test_cube_entrances`, failing. Its synthetic chamber is `CubeChamber.new()` with `id = "test_four"` and `entrances` west 2, east 9, north 9, south 2:
  - `_sapling_same`: `signature() == 3118852982`; `entrance_spawns() == [Vector2(-30.5, -15.75), Vector2(30.5, 15.75)]`; `walls().hash()`, `believer_gates()`, `seats()` and `CubeCity.new().blockers().hash()`
    equal literals recorded from the unchanged code in this step (print them once, paste them in).
  - `_four_sides`: `entrance_spawns()[2] == Vector2(15.75, -30.5)` and `[3] == Vector2(-15.75, 30.5)`; `lanes()` has 4 rects, `[2]` is 16 wide, spans y -32 to -27, and contains spawn 2; no wall rect contains a spawn.
  - `_one_region`: a `WalkGrid` built on that chamber's blockers has one region and `grid.reaches(spawn k, tree)` for every k.
  - `_words`: `CubeDirector.sides(["WEST"]) == "WEST"`, two give `"WEST AND EAST"`, three give `"WEST, EAST AND NORTH"`.
  - `_lane_spot`: four people entering from the north stand in a row along x (equal y, 1.0 apart); from the west along y, as today.
- [ ] **Step 3:** Run `--only=test_cube_entrances`; expect FAIL (`entrances` not found).
- [ ] **Step 4:** Implement. `_entrance_w` and `_entrance_e` become a list built in `_build()`; `base[0] + base[1]` becomes a sum over all entrances. Slot 3 stays entrance 0's route slot; every further entrance's route slot is
  appended in entrance order, each found as the east one is now, on its own road. `CubeDirector._routes` is sized to the entrances. `Floor._draw`, `void_rects()` and `setup()`'s arches loop over the maze.
- [ ] **Step 5:** Run `--only=test_cube_` (every Cube suite green, no old assertion edited), then `refs_check.sh --only='^cube_t1_'`; expect 21 rows, `bad=0`. Suite.
- [ ] **Step 6:** Commit `refactor: the Cube's maze takes any number of entrances; the Sapling is unchanged`.

Ruling: entrances are numbered west 0, east 1, north 2, south 3 in every chamber. Ruling: the fourth side's place mirrors the others by a quarter turn, so no two lanes share a corner.

### Task 2: The three chamber rows and their layout check

Spec §2.

**Files:** Modify `src/game/cube/cube_chamber.gd`, `src/game/cube/cube_maze.gd` (`_make_seats`, `stone_at`, `_valid`, `first_valid_seed`), `src/game/town/city.gd:10`, `src/game/town/cities/cube_city.gd` (`place`). Test: `tests/test_cube_chambers.gd`.

**Interfaces:**
- Produces, `CubeChamber`: `const T2 := "cube_t2"`, `T3 := "cube_t3"`, `T4 := "cube_t4"`, `const IDS := [T1, T2, T3, T4]`; `static func for_id(chamber_id: String) -> CubeChamber`, which calls one function a chamber (`_t2()`, `_t3()`, `_t4()`); new fields `tier := 1` (the god's tier when it plays the rite),
  `stone_south := 3.4`, `every_road_long := true`, `wait_at_seals := false`, `seal_life := 0.0` (0: a seal keeps its own time), `rules: Array[StringName] = []`; `largest_wave() -> int` (index of the wave with most people, the later on a tie).
  `groups_at(n)` passes `"bearer"` and `"breaker"` through as bools.
- Produces, `CubeMaze`: `const LONG_ROAD := 1.5`; `road_gains(raised: Array) -> Array[float]` (each entrance's road over its open length).

- [ ] **Step 1:** Write the tests, failing:
  - `_rows`: for each id, every value in the Numbers table (cells, slots, stones, seats, reserve, `full_seconds`, `dawn`, `switch_cost`, `rules`, `level`, `tier`, `stage`), `slots().size() <= 9`, `for_id("x") == null`, and `for_id("cube_t1")` still has
    `every_road_long`, no rules and `wait_at_seals == false`.
  - `_waves`: the wave table as written: group count 3 to 5, 4 to 5, 4 to 6; one bearer in every wave; one breaker in every wave of `cube_t3` and `cube_t4`; at least two different entrances in each wave; every entrance used within the four waves.
  - `_layout`: for each new chamber `CubeMaze.of(c).ok`; for each entrance k some legal set has `road_gains(set)[k] >= 1.5`; for *every* legal set `road_gains(set).min() < 1.5`; every gate is raised in some entrance's best set or refused in some set; each seed is
    pinned by `first_valid_seed(c) == c.maze_seed` and by its `signature()` literal.
  - `_seats`: seats on the 2.6 ring, each at least 1.2 from `stone_at()`, neighbours at least 1.3 apart; the Sapling's first seat is still at 22.5 degrees.
  - `_pocket`: `City.has(StringName(id))`, `City.ids()` holds none of them, `(City.by_id(&"cube_t4") as CubeCity).chamber.id == "cube_t4"`, and its grid has one region.
  - `_build_time`: print the milliseconds `CubeMaze.of()` takes for each; fail only above 1000.
- [ ] **Step 2:** Run `--only=test_cube_chambers`; expect FAIL.
- [ ] **Step 3:** Implement. Seats start at `90.0 - 540.0 / seats` degrees (22.5 for 8, 36 for 10, 45 for 12). `_valid()` branches on `every_road_long`: true keeps today's lines; false asks for the two `_layout` conditions. Search each set's roads once from the court.
  Pin the first valid seed of each. If 2000 seeds give none, lower the single-road demand to 1.4, then 1.3, and report which; never raise the "every road" ceiling.
- [ ] **Step 4:** Run the Cube suites and the 21 rows (`bad=0`). Suite. Commit `feat: the Cube's three higher chambers as data`.

Ruling: the number in an id is the god's tier when it plays the rite: `cube_t2` is The Young Tree, played by a Tier 2 god. City, chamber and mission share the id, as `cube_t1` does.
Ruling: "lengthen every road at once" means every entrance at 1.5 times its open length or more.

### Task 3: The three gifts

Spec §5. Shared code: review carefully. May run beside Task 1.

**Files:**
- Modify: `src/game/god/rite_book.gd:17-32, 83-89`; `src/environment/structure.gd:356-372`; `src/environment/environment_field.gd:58`; `src/game/crowd/plague_manager.gd:49, 73, 98, 308`; `src/game/crowd/madness_manager.gd:85, 178, 515`;
  `src/fx/dominion/divine_schism.gd:145, 227-231`; `src/fx/dominion/anathema.gd:68`; `src/fx/decree/magnify.gd:61`; `src/fx/decree/erasing_distance.gd:523`; `src/game/mission/trial_director.gd:769`;
  `src/game/crowd/crowd.gd:204, 2050, 2078, 2116`; `src/game/crowd/person.gd:1761`; `src/game/mission.gd:629`
- Test: `tests/test_rite_gifts.gd`

**Interfaces:**
- Produces, `RiteBook`: `WALLS_THAT_HOLD := "walls_that_hold"`, `PLAGUES_STAY_AWAY := "plagues_stay_away"`, `HALCYONS_VOICE := "halcyons_voice"`; GIFTS rows with keys `damage` 1.2, `spread` 1.25, `panic` 1.2; `static func scale(gifts: PackedStringArray, what: String) -> float`
  (product, exactly 1.0 for none); `climb_scale(gifts)` calls it.
- Produces: `EnvironmentField.damage_scale := 1.0` (a setter hands it to every structure, `add_structure` to new ones); `Structure.damage_scale := 1.0`; `Structure.damage(amount: float, source: Vector2, damage_kind: StringName, exact := false)`;
  `Crowd.spread_scale := 1.0`, `Crowd.panic_scale := 1.0`, `Crowd.nerve_of(p: Person) -> float` (`panic_scale` for a soldier or clergy, else 1.0).

| Gift | Effect line | `stolen` line |
|---|---|---|
| Walls that Hold | `Buildings take 20% more damage` | `the town's walls crack 20% sooner` |
| Plagues Stay Away | `Sickness, curses and madness spread 25% faster` | `sickness, curses and madness spread 25% faster` |
| Halcyon's Voice | `Guards and clergy panic 20% sooner` | `guards and clergy panic 20% sooner` |

- [ ] **Step 1:** Write the tests, failing. Reuse `test_watchful_bell._world()`'s shape.
  - `_scales`: `scale([], "damage") == 1.0` exactly; `scale(["watchful_bell"], "damage") == 1.0`; with all four gifts `climb` 1.2, `damage` 1.2, `spread` 1.25, `panic` 1.2.
  - `_damage`: a house of hp 100 hit for 50 has 50 left at 1.0 and 40 at 1.2.
  - `_once`: a structure whose `damage_filter` clears itself and calls `damage(50, ...)` again loses 60, not 72. A Citadel part hit for 50 costs the Citadel the same health at 1.0 and 1.2.
  - `_crack_stays_standing`: with 1.2, Erasing Distance's `_crack()` leaves a house standing at exactly `keep` hp; Magnify on a house that lost 30 takes the same extra as at 1.0.
  - `_spread`: seconds between two plague spreads are 1.0 and 0.8; the same for madness and for Schism's recruiting; Anathema's spread comes at `T_CAST + 20.0` and `T_CAST + 16.0`.
  - `_panic`: a danger of radius 2.0, so today's reach is 3.5. A priest 4.0 away panics at 1.2 and not at 1.0; a merchant 4.0 away panics at neither; a soldier 4.0 away panics at 1.2 only with `soldiers_too`. A priest's freeze is divided by 1.2.
  - `_mission_reads_def`: `mission.gd`'s source sets all four scales from `_def.gifts` before `spawn()`.
- [ ] **Step 2:** Run `--only=test_rite_gifts`; expect FAIL.
- [ ] **Step 3:** Implement. The scale is applied only on the `hp -= amount` line, never in the filter branch, and not when `exact`; Magnify, Erasing Distance's crack and the Trial's platform pass `exact = true`.
  Intervals are `SPREAD_EVERY / _crowd.spread_scale` wherever the counter is set. Fright reach is `(radius + Person.THREAT_MARGIN) * nerve_of(p)`; in `_watch_threats` the margin is multiplied.
- [ ] **Step 4:** Run `--only=test_rite_gifts`, `test_watchful_bell`, `test_god_rite`; `refs_check.sh --only='^(digest|crowd_check|calm|gates|cube_t1_|god_)'` (expect `bad=0`); suite.
- [ ] **Step 5:** Commit `feat: the gifts of the higher Awakens: walls, plagues, Halcyon's voice`.

Ruling: a building whose health someone else owns (the Citadel, a mission's own building) keeps its own rules. Ruling: "sooner" means frightened from 20% farther away and frozen 20% shorter; no nerve value exists to lower.
Ruling: guards still stand fast before ordinary dangers, so the gift reaches them only under powers that frighten soldiers. Ruling: chances and radii of a spread do not change, only its pace. Death Mark's leap happens on a death, so it has no pace and is left alone.

### Task 4: The rule seam, waiting at a seal, and words per chamber

Spec §2 to §4 (M1).

**Files:**
- Create: `src/game/cube/cube_rule.gd`, `cube_bearer.gd`, `cube_breaker.gd`, `cube_gaze.gd` (the last three empty subclasses), `tests/cube_rig.gd`
- Modify: `src/game/mission/cube_director.gd`, `src/game/cube/cube_party.gd:27, 71-105, 243-271, 320-350, 463-498`, `src/game/cube/cube_layer.gd:19`, `src/game/cube/cube_chant.gd:12, 29`, `src/game/cube/cube_maze.gd` (`road_to_court`),
  `src/game/mission/mission_director.gd:395`, `src/fx/control/windfall.gd` (its heaps' life), `src/game/cube/cube_objective.gd`
- Test: `tests/test_cube_rules.gd`

**Interfaces:**
- Produces, `class_name CubeRule extends RefCounted`, every method neutral:

```gdscript
static func make_all(d: CubeDirector) -> Array[CubeRule]   # one per id in d.chamber.rules, in order: &"bearer", &"breaker", &"gaze"
func setup(d: CubeDirector) -> CubeRule                    # keeps a WeakRef; `_d` reads it, as CubeParty does
func begin_wave() -> void
func on_spawn(p: Person, kind: StringName, party: CubeParty) -> void   # kind: &"", &"bearer", &"breaker"
func step(dt: float) -> void                               # the Fight only
func order(p: Person, party: CubeParty, force: bool) -> bool           # true: this rule moved the soldier; the party does not
func end_wave() -> void
func stops_growth() -> String                              # "" or the reason, in capitals
func tags() -> Array[MapTag]
func gate_note(i: int) -> String                           # words after slot i's Plan label, or ""
func hud_lines() -> PackedStringArray
func strip_rows() -> Array[Dictionary]
func holds_stone(i: int) -> bool                           # slot i's stone is not free this wave
func wave_words() -> String                                # a banner the first time the rule meets the player, or ""
func teardown() -> void
```

- Produces, `CubeDirector`: `var rules_on: Array[CubeRule]`; `func rule(id: StringName) -> CubeRule`; `func plan_banner() -> String`; `func seal_life(seconds: float) -> float` (overrides `MissionDirector.seal_life(seconds) -> float`, which returns `seconds`).
- Produces, `CubeMaze.road_to_court(at: Vector2, raised: Array) -> bool` (the maze's own cells, powers ignored). `CubeParty.RING_ANGLES` gains `[215.0, 325.0, 125.0, 55.0]`.
- Produces, `tests/cube_rig.gd`: `static func world(chamber_id: String, keys := PackedStringArray()) -> Dictionary` (as `test_cube_director._world`, any chamber, `MissionBook.cube_t1()`'s frame with that chamber's clock), `static func wave(s, groups: Array[Dictionary])`
  (this world's next wave), `static func done(s)` (also `City.use(&"aldermere")`). It steps time with `test_cube_party`'s `_run` and `_until`.

- [ ] **Step 1:** Write the tests, failing:
  - `_neutral`: in the Sapling `rules_on` is empty, `plan_banner() == "PLAN - RAISE GATE STONES (1-7), THEN PRESS ENTER"`, and `hud_lines()`, `tags()` and `tour()` give today's words.
  - `_seam`: with a recording `CubeRule` pushed into `rules_on`, one wave calls `begin_wave` once, `on_spawn` for every person with the right `kind`, `end_wave` once; `order() == true` leaves that soldier unmoved by the party; `stops_growth() == "X"` freezes `growth.value` and
    `not_growing() == "X"`.
  - `_seal_waits`: in `cube_t2` a sealed corridor for `ThornwallFx.THORN_TIME` (25 s): nobody has left at 24 s, and every member moves within 1 s of the opening. In the Sapling the same seal still makes them leave (today's `_stuck`).
  - `_cut_off_leaves`: in `cube_t2` a man walled into a pocket of the maze by gate cells leaves within 9 s; the wave ends.
  - `_seal_life`: `seal_life(180.0)` is 60.0 in `cube_t2` and 180.0 in the Sapling; Windfall's heap in `cube_t2` is gone at 61 s.
  - `_words`: in `cube_t3` the banner says `(1-9)`, `next_line()` for wave 1 is `NEXT: 4 GROUPS, 12 SOLDIERS FROM THE WEST AND NORTH`, the tree's tag is `ELDER TREE`, `tour()[0][1]` starts `The Elder Tree.`; keys 8 and 9 toggle slots 7 and 8.
  - `_chant`: with 12 seats two neighbours' bows are `8.0 / 12` s apart; with 8 seats 1.0, as today.
- [ ] **Step 2:** Run `--only=test_cube_rules`; expect FAIL.
- [ ] **Step 3:** Implement. The bearer is the group's first ring soldier; the breaker is the next one, or the first when the group has no bearer. In `_roads()`, when `wait_at_seals` is on, `dry` counts only while `road_to_court()` is false.
  Growth stops on `lit()` or any rule's reason, the stone's reason first.
- [ ] **Step 4:** Run the Cube suites and the 21 rows (`bad=0`). Suite. Commit `feat: the Cube's rule seam; higher chambers' marchers wait behind a seal`.

Ruling: the Sapling keeps "leaves after 8 s", because its rows may not move. Ruling: a power's seal stands at most 60 s in the new chambers, so one cast cannot hold a wave while the tree grows.

### Task 5: The Lantern bearer

Spec §3.1.

**Files:** Modify `src/game/cube/cube_bearer.gd`, `src/game/crowd/person.gd` (one method after `wake()`, line ~2602). Test: `tests/test_cube_bearer.gd`.

**Interfaces:**
- Consumes: `CubeRule`, `cube_rig`, `CubeDirector._art`, `CubeArt._ring(centre, radius)`.
- Produces: `CubeBearer.RADIUS := 4.0`, `COMES_TO := 2.0`, `FREES_HIMSELF := 3.0`, `TAG := "LANTERN BEARER"`; `func bearer() -> Person` (or null); `func in_light(p: Person) -> bool`; `Person.come_to() -> bool` (ends a fright, a lure or a sleep now; a soldier goes back to his
  post, anyone else recovers at once; false when none held him).

- [ ] **Step 1:** Write the tests, failing:
  - `_wakes`: in `cube_t2` an inquisitor asleep for 20 s at distance 3.0 from the bearer is awake after 2.0 to 2.3 s and marches again; one at 5.0 still sleeps at 10 s. The same pair for `panic()` and `lure()`.
  - `_himself`: the bearer asleep for 20 s wakes after 3.0 to 3.3 s.
  - `_dies`: he falls to the same `field.kill()` and the same blow as a soldier (equal `hp`); from that step nobody is woken.
  - `_holds_last`: Mind Whisper, a compulsion, a stun, and a marcher moved to 5.0 away all last their full time.
  - `_freed`: the bearer is freed 1.0 s into a count: 60 more steps run, `bearer() == null`, no tag, no engine error.
  - `_only_marchers`: a sleeping believer in the light is not woken.
- [ ] **Step 2:** Run; expect FAIL. **Step 3:** Implement. Counts are kept by instance id and reset when the state ends or the man leaves the light; the distance is ground distance, so what the player sees is the rule. Draw one ring on the floor and a lantern on a pole at `foot_px()`;
  tag him `TAG`; `wave_words()` is `ONE CARRIES THE LANTERN - HIS LIGHT WAKES THE FRIGHTENED AND THE SLEEPING`.
- [ ] **Step 4:** Run `--only=test_cube_`, the 21 rows, the suite. Commit `feat: the Lantern bearer`.

Ruling: walls do not block the light. Ruling: Will-o'-Wisp's lure is shortened, its Enthrall is a hold and lasts. Ruling: a power that frightens afresh every second starts a new 2 s count each time.

### Task 6: The Stone-breaker

Spec §3.2.

**Files:** Modify `src/game/cube/cube_breaker.gd`. Test: `tests/test_cube_breaker.gd`.

**Interfaces:**
- Consumes: `CubeRule.order`, `gate_note`, `holds_stone`; `CubeDirector.raised`, `_stamp(i, false)`, `_after_gate(i)`; `CubeMaze._bfs_full(from, {})`'s parents (the road with every gate down).
- Produces: `CubeBreaker.BREAK_SECONDS := 10.0`, `REACH := 1.0`, `TAG := "BREAKS IN %d"`, `TAG_MAN := "STONE-BREAKER"`, `NOTE := " BREAKER"`; `static func first_gate(maze: CubeMaze, at: Vector2, raised: Array) -> Dictionary` (`{"gate": int, "stand": Vector2}`, gate -1 for none);
  `func breaks_in() -> float` (-1 when nobody hammers); `func broken() -> Array[int]`.

- [ ] **Step 1:** Write the tests, failing, in `cube_t3`:
  - `_first_gate`: with no gate raised it is -1 from every entrance; with entrance 0's route slot raised it is that slot, and `stand` is within one cell of it on the entrance's side; with two gates on the road it is the nearer, and after that one falls the other.
  - `_breaks`: the breaker reaches the gate and it falls 10.0 to 10.3 s after his first blow; `raised[i]` is false, the grid is open there, and `route(0)` changed in the same step.
  - `_restarts`: a 0.5 s stun at 9 s puts `breaks_in()` back to 10.0.
  - `_killed_mid_count`: killed and freed at 5 s: the gate stands, no tag, `breaks_in() == -1.0`, no engine error.
  - `_stone_back_once`: a gate broken in the same step the wave ends, and one broken mid-wave: `stones_free()` does not rise during the Fight, and in the next Plan it is exactly 5 minus the gates still raised.
  - `_plan_mark`: in the Plan, `tags()` marks the slot the next breaker reaches first with ` BREAKER`, and the mark moves when that gate is lowered.
  - `_no_gate`: with every gate down he walks to the ring and fights as a ring soldier.
- [ ] **Step 2:** Run; expect FAIL. **Step 3:** Implement. He ignores believers while a raised gate lies ahead. The count needs him within `REACH` of `stand`, at his post, on his feet and in nobody's hold.
  Show a ring that fills on the gate, a hammer drawn at his side, stone dust through `CubeArt.burst`, and the cue `msn_knock` each second; `wave_words()` is `A STONE-BREAKER COMES - HE BREAKS THE FIRST GATE ON HIS ROAD`.
- [ ] **Step 4:** Run `--only=test_cube_`, the 21 rows, the suite. Commit `feat: the Stone-breaker`.

Ruling: after one gate falls he walks on to the next raised one. Ruling: his road is the maze's own cell road with every gate down, so the Plan's mark is always right.

### Task 7: Halcyon's Gaze

Spec §3.3.

**Files:** Modify `src/game/cube/cube_gaze.gd`. Test: `tests/test_cube_gaze.gd`.

**Interfaces:**
- Consumes: `EnemyField.enemy_killed(enemy, kind)`, `WalkGrid.clear_line(from, to)`, `Crowd.is_veiled(at)`, `Person.hidden_from_watch()`, `Person.veil_blind()`.
- Produces: `CubeGaze.FULL := 100.0`, `SEEN := 8.0`, `SIGHT := 6.0`, `LOOK := 12.0`, `WHY := "HALCYON LOOKS INTO THE CUBE"`, `ROW := "Halcyon looks away"`; `var value: float`; `func looking() -> float` (seconds left, 0 when he does not look).

- [ ] **Step 1:** Write the tests, failing, in `cube_t4`:
  - `_seen`: a marcher killed 3.0 from a living marcher on a clear line: `value == 8.0` one step later. The same with a maze wall between, 7.0 apart, with the only other marcher asleep, in an Unseen Hour, or the dead man cloaked: 0.0.
  - `_one_blow`: two men killed in one step with nobody else near add 0.0 (a cast's victims do not witness each other).
  - `_not_deaths`: a man who leaves by an entrance, a rout and a believer's death add 0.0.
  - `_look`: 13 seen deaths fill it (104, held at 100). `stops_growth() == WHY` for 12.0 s, the growth does not move, then `value == 0.0` and it grows again; deaths during the look add nothing.
  - `_never_loses`: with the meter filled again and again for 200 s, the phase stays FIGHT and no loss reason names the Gaze.
  - `_waits_for_the_fight`: a look with 6 s left when the wave ends still has 6 s left at the next Begin.
  - `_hud`: `hud_lines()` holds `HALCYON'S GAZE 8%` and `Hud.bar_fraction` of it is 0.08; during the look `strip_rows()` holds `{"in": 12.0, "label": ROW}`.
- [ ] **Step 2:** Run; expect FAIL. **Step 3:** Implement. Deaths are noted as positions in the signal and judged at the next `step()`. Show a column of light on the tree in code and the cue `lantern_flare`; `wave_words()` is
  `HALCYON WATCHES - DEATHS HIS MEN SEE FILL HIS GAZE`; the full banner is `HALCYON LOOKS INTO THE CUBE - THE TREE STOPS FOR 12 SECONDS`.
- [ ] **Step 4:** Run `--only=test_cube_`, the 21 rows, the suite. Commit `feat: Halcyon's Gaze in the Ancient Tree's chamber`.

Ruling: the Gaze keeps its value between waves. It is the Cube's own small meter, not the town's `GazeMeter`, whose filling loses a night.

### Task 8: Look and sound of each chamber

Spec §6.

**Files:** Modify `src/game/cube/cube_art.gd:23-24, 141, 162-163, 912, 980-990, 1503-1574, 1726-1740`, `src/game/town/cities/cube_city.gd:38-41`, `src/game/cube/cube_sound.gd`. Test: `tests/test_cube_look.gd`.

**Interfaces:**
- Produces: `CubeArt.LOOKS: Dictionary` (chamber id to `{"void", "far", "island", "mist", "sky", "grade", "light", "hum"}`), `static func look_of(c: CubeChamber) -> Dictionary`; `CubeArt.stage_index(c: CubeChamber) -> int` (`STAGES.find(c.stage)`).

| Chamber | `void` / `far` | Light | Grade |
|---|---|---|---|
| `cube_t1` | today's consts | today's | today's `look_grade()` |
| `cube_t2` deep blue | (0.03, 0.08, 0.24) / (0.01, 0.03, 0.13) | cool white gold | `gain` (0.68, 0.74, 0.94) |
| `cube_t3` violet | (0.11, 0.05, 0.22) / (0.05, 0.02, 0.12) | rose gold | `gain` (0.78, 0.68, 0.92) |
| `cube_t4` gold before dawn | (0.26, 0.17, 0.14) / (0.10, 0.07, 0.13) | warm gold | `gain` (0.90, 0.78, 0.70) |

- [ ] **Step 1:** Write the tests, failing: `_sapling_same` (`look_of(T1)` equals today's consts, `CubeCity.new().look_grade()` equals today's dictionary); `_distinct` (four different `void` colours); `_tree` (a higher chamber shows `tree_0` at 0% and climbs one painting at a time to its own stage's, evenly over the growth, never back; the Sapling's painting at every percent is as today;
  `set_stage()` compares with the chamber's stage, not 0); `_arches` (one arch part an entrance; the north and south ones use the `arch` painting mirrored, foot on the outer wall line); `_seats` (as many seat discs as `chamber.seats`); `_cues` (every cue named in `src/game/cube/` is in `Sfx.CATALOG`).
- [ ] **Step 2:** Run; expect FAIL. **Step 3:** Implement. The hum's pitch falls a step a stage; all else in `CubeSound` is reused.
- [ ] **Step 4:** Capture the Sapling with `--show=cube-plan` and `--show=cube-fight` before and after; it must look the same. The new chambers are judged by eye in Task 10, whose shows can open them. Run `--only=test_cube_`, the 21 rows, the suite. Commit `feat: a sky and a light for each of the Cube's chambers`.

### Task 9: Awaken at 20, 30 and 40

Spec §2, §5.

**Files:** Modify `src/game/god/rite_book.gd` (`RITES`), `src/game/god/god_night.gd:240-249`, `src/game/mission/mission_book.gd:290, 1174-1203`, `src/game/mission/mission_hints.gd:194`, `mission_steps.gd:262`, `mission_needs.gd:57`, `src/game/tips/tip_book.gd:93-95`,
`src/game/ui/hub_status.gd` and `src/game/ui/prepare_screen.gd` (only if the four gifts overflow). Tests: `tests/test_cube_higher_rites.gd`; retarget `test_god_rite.gd:53, 84`, `test_endless_flow.gd:267-274`, `test_god_chamber.gd:175`, `test_hub_status.gd:125`,
`test_board_test_mode.gd:271`, `test_tier_board.gd:217`, `test_mission_hints.gd:180`.

**Interfaces:**
- Consumes: Task 3's gift ids, Task 2's ids, Task 4's `sides()` and `plan_banner()`.
- Produces: `RiteBook.YOUNG := CubeChamber.T2`, `ELDER := CubeChamber.T3`, `ANCIENT := CubeChamber.T4`; `MissionBook.cube_rite(chamber_id: String) -> MissionDef` (`cube_t1()` calls it and returns the same def as today); `rite_missions()` returns the four in order.

| Row | `cube_t2` | `cube_t3` | `cube_t4` |
|---|---|---|---|
| level, stage, name | 20, Young Tree, The Young Tree | 30, Elder Tree, The Elder Tree | 40, Ancient Tree, The Ancient Tree |
| gift | `walls_that_hold` | `plagues_stay_away` | `halcyons_voice` |
| plate | `Plant a new seed in the Cube. Grow a Young Tree before dawn.` | `Plant a new seed in the Cube. Grow an Elder Tree before dawn.` | `Plant a new seed in the Cube. Grow an Ancient Tree before dawn.` |
| brief, third line | `A lantern bearer wakes the frightened and the sleeping near him.` | `A stone-breaker breaks the first raised gate on his road in 10 seconds.` | `Deaths that marchers see fill Halcyon's Gaze; full, it stops the tree.` |
| hint | `Raise gate stones (1-8), then press Enter. Kill the lantern bearer first, then each inquisitor (red).` | `Raise gate stones (1-9), then press Enter. Stop the stone-breaker before he breaks a gate.` | `Raise gate stones (1-9), then press Enter. Strike where no other marcher sees it.` |
| steps | Shape the maze; Stop the inquisitors; Put out the lantern | the same three; Stop the breaker | the same four; Kill unseen |

- [ ] **Step 1:** Write the tests, failing:
  - `_offered`: for tier 2, 3 and 4 gods at their cap, `awaken_state() == "rite"`, `Game.awaken_target()` is the chamber's id, and Awaken in the hub is lit. At level 19 nothing; at 50 nothing; with the Notice at 100 the Hunt still comes first.
  - `_def`: `GodNight` gives `cube_t3` for a level-30 god with `tier == 3`, `clock == 420.0 + slot.extra_clock()`, `city == &"cube_t3"`, the banner `THE ELDER TREE - DAWN IN 7:00`, a Night look, the learned abilities, and the gifts it already has.
  - `_won`: each banked win raises the tier by one and the cap by 10, gives 2 points and the row's gift once; plate lines are `AWAKENED - WRATH`, `AWAKENED - RECKONING`, `AWAKENED - ASCENDANCE` with that gift's name and `stolen` line. `_lost`: Notice +25, still capped, no gift.
  - `_saves`: a slot written with `in_night` each of the three ids reads back with it and `forfeit()` returns a lost rite of that name; four gifts survive a write and a read; a capped level-20 save from before this work offers the rite.
  - `_words`: hint, steps, needs, the Info Panel's cards and the tour exist for each id, within `MissionInfo`'s limits; no "Sapling" in any text of a higher chamber.
  - `_sapling_def`: every field of `cube_t1()`'s def as before.
  - `_dev_tab`: the DEV tab's last four cards are `cube_t1`, `cube_t2`, `cube_t3`, `cube_t4`.
  - `_four_gifts`: `gifts_line()` and Prepare's GIFTS row with four gifts fit their boxes.
- [ ] **Step 2:** Run; expect FAIL. **Step 3:** Implement. `_rite_def` reads the clock and banner from the chamber for every Cube rite. The retargeted "unwritten" tests set `HubStatus.awaken = "unwritten"` by hand. Prepare, the results and the awakening scene already read the row; change them only where a test fails.
- [ ] **Step 4:** Run the named suites, `--only=test_cube_`, the 21 rows, `refs_check.sh --only='^(digest|god_)'`, the suite. Commit `feat: Awaken at levels 20, 30 and 40`.

Ruling: tips stay the Sapling's three (a god sees them once); the new rules are taught by their banners, tags and the Info Panel. Ruling: like the Sapling, the higher rites have no Town Talk or Mission Talk rows (nobody lives in the Cube) and no tarot card.

### Task 10: `--play`, the photographs and the capture flags

Spec §6 (the look is judged here).

**Files:** Modify `src/game/game.gd:134, 466-483, 730, 1605-1615, 2195-2207, 2380-2420, 2465-2574`, and `CubeArt.LOOKS`' numbers if a picture asks for it. Test: extend `tests/test_cube_higher_rites.gd` with `_play` and `_shows`.

**Interfaces:**
- Produces: `--play=cube_t2|cube_t3|cube_t4 [--god=<type>]` (that chamber's tier of keys and Might); `--cube-chamber=<id>` (default `cube_t1`) for `hub-awaken`, `prepare-rite`, `results-rite-won`, `results-rite-lost`, `pause-rite`, `cube-plan` and `cube-fight`; `static func show_chamber(args: PackedStringArray) -> String`;
  new `--cube-end=` values `bearer`, `breaker`, `gaze` (each stages its rule and holds the camera on it).

- [ ] **Step 1:** Write `_play` (`Game.play_id("cube_t3", "") == "cube_t3"`, `play_tier("cube_t3") == 3`, `play_might_tier("cube_t4", "ruin", false, false) == 4`) and `_shows` (`show_chamber` returns the id, and `cube_t1` for none or an unknown one). Run; expect FAIL.
- [ ] **Step 2:** Implement. The `--play` error names every rite id. `hub-unwritten` sets the state by hand.
- [ ] **Step 3:** Capture every show for the three chambers, and the three new ends. Look at each: the HUD's stack with the Gaze line, 9 slot labels, three or four arches, the result's gift line. Fix what overlaps.
  Take the Plan and the Fight at zoom 1.0 and with the whole map in view: people, gate stones and the red route must be as easy to read as in the Sapling. A chamber that fails gets new `LOOKS` numbers, at most three rounds, reported.
- [ ] **Step 4:** Run the suites; commit `dev: play and photograph every chamber of the Cube`.

### Task 11: Bots, probe and gate take the chamber

**Files:** Create `tools/dev/routes/cube_kit.gd`. Modify `tools/dev/behaviour_check.gd:515, 690-694, 873, 976, 5913-6165`, `tools/dev/cube_gate.sh`. Test: `tests/test_cube_tools.gd`.

**Interfaces:**
- Consumes: `tools/dev/routes/cube_t1.gd`'s helpers, unchanged (that file is not edited).
- Produces, `cube_kit.gd` (all static): `plan_gates(chamber_id: String, entrances: Array) -> Array[int]` (the legal set with the largest sum of `road_gains` over those entrances, then the longest shortest one, then the lowest slots); `far_gate(d)`; `gate_switch(ctx) -> String`;
  `bearer(d) -> Person`; `breaker(d) -> Person`; `unseen(d, p: Person) -> bool`; `loadout(chamber_id, type) -> PackedStringArray` (at most `TierBook.slots(tier)` of `GodTree.keys_for(type, tier)`); `act(chamber_id, type, bc, ctx) -> String`, `act_none(bc, ctx)`, `state(bc, ctx)`, which load `cube_t2.gd` to `cube_t4.gd`.
- Produces: `--scenario=cube_t2|cube_t3|cube_t4` with `--case=none|play|probe`, `--god=<type>:<tier>` (any other tier is refused) and `--probe-keys=a,b`; `cube_gate.sh --chamber=<id>` (default `cube_t1`), files `<chamber>.<type>.txt`, last line `cube_gate tier=N pass=K/6 none_lost=K/3 median=S PASS|FAIL`.

- [ ] **Step 1:** Write the tests, failing: `plan_gates("cube_t1", [0])` equals `CUBE_T1.plan_gates("ruin", 0)`; for each new chamber and wave the set is legal and within the stones; each `loadout` fits its slots and `GodTree.outside(type, tier, loadout)` is empty; `cube_gate.sh --chamber=cube_t9` exits 2.
- [ ] **Step 2:** Run; expect FAIL. **Step 3:** Implement. Copy the per-key casts for Tiers 2 to 4 (second clicks, drags, modes) from `_crusade_probe`'s table. The probe gains a fourth spot, `gate` (a marcher beside a raised gate), and the fields `streets=` (cells opened) and `sealed=` (longest time a road was shut).
- [ ] **Step 4:** `bash tools/dev/cube_gate.sh --type=ruin --with-none --save=<scratch>` prints the same lines as before the change; the 21 rows `bad=0`; a `none` run of each new chamber ends without a script error. Suite. Commit `dev: the Cube's bots, probe and gate take a chamber`.

### Tasks 12, 13, 14: Every power of Tier 2, 3 and 4 in the maze

Spec §4. Three independent tasks of the same shape. They change no game file.

| Task | Chamber | Keys (12 each) | Test file |
|---|---|---|---|
| 12 | `cube_t2` | tornado, scatter, pestilence, gravecall, slumber, cloak, houndgate, hellspark, redefine, bound, madness, wisp | `tests/test_cube_tier2_audit.gd` |
| 13 | `cube_t3` | solaris, dragon, guise, walker, unseen, dreamless, deep, mirror, erase, disorder, clearmind, saint | `tests/test_cube_tier3_audit.gd` |
| 14 | `cube_t4` | tsunami, cinder, gatebelow, pale, dread, shadowplay, allroads, foldward, eminent, fenced, sanctuary, anathema | `tests/test_cube_tier4_audit.gd` |

- [ ] **Step 1:** For each type run `--scenario=<chamber> --case=probe --god=<type>:<tier> --probe-keys=<its two keys>` (through `heavy.sh --slots=3`, `--fixed-fps 60`). Judge each key at each spot against the control:
  nobody inside a wall; nobody moved closer to the tree by road than a march could; every wall and raised gate cell solid; no road shut over 60 s; the wave still ends; believers hurt only by a power that says so; no script error.
- [ ] **Step 2:** Also judge each against the chamber's new rules: whether the bearer's light ends it, whether it stops the breaker, whether its deaths count as seen.
- [ ] **Step 3:** Write the audit test. `_all_keys`: the 12 keys are exactly `GodTree`'s for that tier. One case for each key that misbehaves, asserting the misbehaviour as it is today (Task 15 turns it round). One real cast of every other key, asserting walls and gates solid and nobody in a wall.
- [ ] **Step 4:** Run the file; commit `test: Tier N powers audited in the Cube`. Report the table (Key, In the maze, Verdict, Cube rule needed) to the controller.

Look first at: `eminent` and `erase` (known to open walls, see "differ" 5), `foldward`, `deep`, `tornado` and `allroads` (they move people without `Person.fold`), `solaris` (a pit that stays all night on the only road), `dread` and `sanctuary` (a wall of dark, a wall of people),
`houndgate` and `gravecall` (creatures near the ring), `disorder` (sends the frightened toward danger).

### Task 15: The Cube rules the audits asked for

Spec §4, parent §7.3.

**Files:** Modify `src/game/mission/mission_director.gd`, `src/game/mission/cube_director.gd`, `src/fx/decree/eminent_domain.gd:346`, `src/fx/decree/erasing_distance.gd:468`, and only the effect files the three tables name; the three audit tests. Test: `tests/test_cube_rule_powers.gd`.

**Interfaces:**
- Produces: `MissionDirector.opens_streets() -> bool` (true; false in the Cube), asked by both callers of `open_street()`. Any further rule reuses `_send_rule`, `_flee_rule`, `seal_life()` or one new neutral `MissionDirector` virtual named in the commit.

- [ ] **Step 1:** Write `_walls_stand`, failing: for all 48 keys of Tiers 1 to 4, cast across a wall and across a raised gate, every wall cell and that gate cell stays solid and `grid.path()` between two entrances' spawns is unchanged after the effect ends. Turn each audit case round (it now asserts the rule's outcome) and keep its control with the rule off.
- [ ] **Step 2:** Run; expect FAIL on `eminent`, `erase` and the audits' list. **Step 3:** Implement the rules, one table row at a time. The powers keep their look and their kills; only where they put people, what they open and how long they seal changes, and only in the Cube.
- [ ] **Step 4:** Probe the changed keys again; expect every verdict `pass`. Run `--only=test_cube_`, the 21 rows, `refs_check.sh --only='^(digest|god_|crusade)'` (`bad=0`), the suite. Commit `feat: the Cube's rules for the higher powers`.

### Tasks 16, 17, 18: A proven route for every type, and the references

Spec §8. Three parallel tasks: 16 is `cube_t2`, 17 is `cube_t3`, 18 is `cube_t4`.

**Files:** Create `tools/dev/routes/cube_tN.gd`, `tools/dev/refs/cube_tN.tsv`. Modify `src/game/cube/cube_chamber.gd` (that chamber's row only; the controller merges the three rows). Test: `tests/test_cube_higher_routes.gd` (written by Task 16 for every chamber whose route file exists; 17 and 18 do not edit it).

**Interfaces:** Produces, a file: `const FILLED: Array`, `static func plan(bc, ctx, type) -> String`, `static func act(type, bc, ctx) -> String`. A policy uses only `CubeKit.loadout()`'s keys, at level 1, and the gauge of its tier.

- [ ] **Step 1:** Test (Task 16 writes and commits it first; 17 and 18 branch from that commit): all six types filled; each source names only its loadout's keys; every loadout uses at least one key of the chamber's own tier. Run; expect FAIL.
- [ ] **Step 2:** Write the policies. In the Plan: the gates for the next wave's entrances, the breaker's marked gate considered, the Believer Gate farthest from the first entrance. In the Fight: the bearer first when the type works by fright, lure or sleep; the breaker before his count reaches 3; then the inquisitor nearest the stone;
  in `cube_t4` Ruin and Death prefer `unseen()` targets once the Gaze passes 70.
- [ ] **Step 3:** Run the three `none` seeds first; all must lose (`chant_late`, `chant_few` or `chant_none`). Then `cube_gate.sh --chamber=cube_tN --type=<type> --save=<dir>` for each type, `--with-none` on one, then `--judge=<dir>`. Expect `pass=6/6 none_lost=3/3 PASS`.
- [ ] **Step 4:** If it fails, mend the policy first. Then tune the row, at most three rounds, in this order: the seconds between groups (12 to 18); which entrance a group uses; groups in a wave (inside the spec's range); reserve by 4; dawn by 15 s. Never more soldiers in a group, never hit points. Watch Passage first.
  If a type still fails after three rounds, stop and report its table instead of loosening the gate.
- [ ] **Step 5:** Record 21 rows in `cube_t1.tsv`'s form (`cube_tN_none_1..3`, `cube_tN_<type>_1..3`), then `refs_check.sh --only='^cube_t'`; expect `bad=0` twice in a row. Commit `test: <chamber> proven for all six types`.

### Task 19: FLOW, a level-20 god

Spec §8.

**Files:** Modify `src/game/game.gd:4914-5160` (`_flow_rite`, `_flow_enter_rite`).

**Interfaces:** Produces: `func _flow_higher_rite(step: Callable) -> void`, called after `_flow_rite`; `_flow_enter_rite(step, id: String)`, whose default is the Sapling's walk as it is.

- [ ] **Step 1:** Add the walk with a fixture god over slot 1 (tier 2, level 20, bar full, Notice 0, the Watchful Bell): the hub offers Awaken; Prepare names The Young Tree and its gift; MANIFEST; `in_night == "cube_t2"`, the director in its Plan, three entrances, the clock held; key 8 raises slot 8 or is refused in words; Enter begins;
  `grow(100)` wins; the results say `Tier 3: Wrath` and Walls that Hold; the hub shows two gifts and no Awaken; the next def carries both gifts. The board's save is what it was.
- [ ] **Step 2:** On a quiet, plugged-in machine run FLOW once, alone, through `heavy.sh`: `$G --path . --audio-driver Dummy --scene res://scenes/game.tscn -- --flow-test`; expect `FLOW result` with 0 failures and more steps than before. Commit `test: FLOW walks a level-20 god through The Young Tree`.

### Task 20: Frame rate of the largest wave

Spec §8.

**Files:** Modify `src/game/mission/cube_director.gd:356` (`bench()` starts at `chamber.largest_wave()` when the chamber has rules; the Sapling's bench is unchanged) and `tests/test_cube_chambers.gd` (`largest_wave()` of `cube_t4` is 3, with 24 people).

- [ ] **Step 1:** In one worktree, on screen, quiet and plugged in, by turns and three times each, through `heavy.sh`:
  `$G --path . --always-on-top --audio-driver Dummy --disable-vsync --scene res://scenes/mission.tscn -- --mission=warning --bench --board`, then the same with `--mission=cube_t4`; then both again with `--bench-zoomed-out`.
- [ ] **Step 2:** PASS when in both views the median `avg_fps` of `cube_t4` is at least The Warning's minus 1.0. On a miss profile first, fix the cost, bench again. Report every `bench[...]` line. Commit `perf: the largest chamber benched against Aldermere`.

### Task 21: Rulings, launchers, final review

- [ ] **Step 1:** Add a section "The higher chambers (2026-12-27)" to `docs/KAK_Cube_Awaken_Rulings.md`: every `Ruling:` of this plan and of the tasks, the three audit tables, the tuned numbers, the bench lines. Mark M1 as settled. Commit `docs: the higher Awakens' rulings`.
- [ ] **Step 2:** One opus reviewer reads the spec, this plan, the rulings and the whole diff, and checks each § against a task, each Review Focus line against its test, that no `stub: filled by` text is left in `tests/`, and that no reference outside `cube_t2`, `cube_t3` and `cube_t4` moved. One fix wave, then a sonnet re-review.
- [ ] **Step 3:** Whole suite and references on GitHub (`ci.sh --seat=<seat> --wait`), the three `cube_gate.sh --judge` tables on fresh saves for whatever the fixes touched, FLOW once more if `game.gd`, `mission.gd` or `hud.gd` changed.
- [ ] **Step 4:** Write three launchers (CRLF) in the Desktop folder `KAK Test Builds` (find it first; create it if it is gone): `Play - The Young Tree (Awaken 20).bat`, `Play - The Elder Tree (Awaken 30).bat`, `Play - The Ancient Tree (Awaken 40).bat`. Each has comment lines with the keys (1-8 or 1-9, G, Enter), its new rule in one line and that it uses
  `user://test_play*`, then `start "" "C:\BURIN_NITRO\Godot\Godot_v4.7.2-stable_win64.exe" --path "<the worktree>" -- --play=cube_t2` (`cube_t3`, `cube_t4`). Open each once: the god select, then the Cube's Plan.
- [ ] **Step 5:** Hand over to the user for the play test. Nothing lands before it. The Dev Ledger and Discord updates are the controller's.

---

## Planner's rulings

Decided here because the spec is silent or cannot be taken literally. Those marked **(seen)** change what the player sees.

1. Ids `cube_t2`, `cube_t3`, `cube_t4`: the number is the god's tier when it plays the rite.
2. **(seen)** Entrances: north is added at 20 and 30, south at 40.
3. A road is "long" at 1.5 times its open length; the new layout check allows no legal set that makes every road long. The Sapling keeps its own, opposite check.
4. **(seen)** The Believer Gate switch costs 4, 5 and 6 Might, so a full gauge pays for it twice, as in the Sapling.
5. **(seen)** In the new chambers marchers wait behind a sealed road, and no seal stands longer than 60 s (Windfall's 180 s is cut). The Sapling keeps "they leave after 8 s".
6. **(seen)** The bearer's light passes through walls, wakes inquisitors and soldiers but never believers, and does not shorten holds (Whisper, Enthrall, stuns, law).
7. **(seen)** The breaker walks on to the next raised gate after each one he breaks, and ignores believers until none is left on his road.
8. **(seen)** A death is seen within 6.0 on a clear line by a waking marcher who is not blinded. Men killed by one blow do not see each other die. The Gaze keeps its value between waves, and deaths during the look add nothing.
9. **(seen)** Walls that Hold does not touch the Citadel or a mission's own buildings, whose health follows their own rules.
10. **(seen)** Halcyon's Voice: guards and clergy are frightened from 20% farther away and freeze 20% shorter. Guards still stand fast before ordinary dangers.
11. Plagues Stay Away changes the pace of plague, madness, Divine Schism's spreading and Anathema's spreading mark, not their chance or reach.
12. **(seen)** Twelve believers sit closer together, and the stone moves 0.2 south in the two large chambers to keep clear of them.
13. **(seen)** A rule introduces itself with one banner in the first wave; tips are not repeated.
14. Eminent Domain and Erasing Distance open no way through the Cube's walls or gates.
15. The "unwritten" state of Awaken stays in the code as a guard, though no level reaches it.
16. (controller) **(seen)** Every rite starts from a new seed (parent §2). In a higher chamber the painted tree starts as `tree_0` and climbs one painting at a time
    to its own stage, evenly over the growth; the Sapling's painting rule does not change. Task 8 builds it, with a test.
