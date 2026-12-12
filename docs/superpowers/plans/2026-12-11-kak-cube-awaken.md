# The Cube Awaken (Tier 1 chamber, stand-in art) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to
> implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Process: `.claude/skills/kak-milestone/SKILL.md`
> (sonnet implementers, dispatch through `implementer.md`, no full code here, touched references per task, everything else at landing).

**Goal:** Awaken at god level 10 plays the Cube's Tier 1 chamber -- a maze tower-defence round a sacred tree, Plan then Fight against
Halcyon's parties, won by growing the Sapling before dawn -- instead of the town rite, with stand-in art, a proof for every god type and a
play-test launcher.

**Architecture:** The Cube is a *pocket* `CityDef` (`CubeCity`, id `cube_t1`) that switches the town's systems off by one flag, built from
a pure, deterministic maze (`CubeMaze`) and a per-tier data row (`CubeChamber`). A `CubeDirector` (with `CubeGrowth`, `CubeBelievers`,
`CubeParty` helpers and a `CubeLayer` for Plan input and route drawing) runs the rite; `Rules` gains a neutral "hold time / cast gate"
hook and `MissionDirector`/`Crowd` gain neutral maze hooks that only the Cube sets. `RiteBook`'s level-10 row points at `cube_t1`; the
town rite (The First Taste, `RiteDirector`, Chain of the Forgotten) is deleted.

**Tech Stack:** Godot 4.7.2 (Forward+), GDScript. Tests `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check(cond, msg)`,
`t.near(a, b, eps, msg)`), registered in `tests/run_all.gd` SUITES. Director tests build a headless world as `tests/test_first_taste.gd`'s
`_world()` / `_done()` / `_step()` do (Town.build, WalkGrid, Crowd.setup, Rules.setup, `rules.caster` stub, def.make_director()).

**Spec:** `docs/superpowers/specs/2026-12-11-kak-cube-awaken-design.md` (approved; § numbers below are its). Spike `spike/cube-maze`
661e3197 is throwaway: reuse its maze generator, gate toggling, route drawing and probe idea; replace its stand-ins (one stand-in
district, parked Citadel, town soldiers and citizens as marchers, `cube_spike` mission, `--cube-*` flags).

## Global Constraints

- Work only in this worktree; never push; landing (stage.sh, refs at large, FLOW at promote) is NOT part of this plan.
- Commands: `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`. After a new `class_name`/test file:
  `timeout 900 $G --headless --editor --path . --import >/dev/null 2>&1` (twice in a fresh worktree). Focused:
  `$G --headless --path . -s res://tests/run_part.gd -- --only=<stem>` (expect `failures=0`). Suite before each commit, through the lock:
  `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "cube: suite" -- bash tools/dev/run_suite_parallel.sh 8` (expect `failures=0`; seat
  `cube` claimed with `kak-tools/seat.sh`). References: `bash tools/dev/refs_check.sh --only='<regex>'` (expect `bad=0`).
- No existing reference checksum moves, except the 21 `first_taste_*` rows Task 10 deletes (named in its commit body).
- Every new hook has a neutral default; only the Cube sets it. No new god power, no new ability (§3, §7.3).
- No luck (§3, §6.2): no RNG in any Cube decision (spawn spots, pace, assignments, schedule); people keep their own rng. No `NightVariety`.
- Mission rules (memory `kak-mission-design-lessons`): every timed wait <= 60 s, idle <= 45 s for an acting player, doing nothing loses
  3/3, the scripted player wins >= 2/3 per god type, countdown tags, edge arrows on moving targets, no hidden losses.
- Exact spec copy: `THE TREE MUST STAY REACHABLE`, `THE TREE IS NOT GROWING - <reason>`, `AT THIS PACE THE TREE WILL NOT RIPEN`, `DAWN m:ss`.
- Scripted and windowed runs use `user://test_*` files only, never `kak_save.cfg` / `kak_settings.cfg`.
- Both Might modes keep working (`GodNight.draft`, `--god-draft`; `tests/test_god_draft_switch.gd` green).
- Art is stand-in only (§10 round A); the Codex art round is out of scope. Stand-ins meet §4's readability rule.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Every `Ruling:` line below, and any made while building,
  goes into `docs/KAK_Cube_Awaken_Rulings.md` (created in Task 1).

## Numbers (first guesses from the spec unless marked; tuned only in Task 12, in the order given there)

| Name | Value | Spec |
|---|---|---|
| Map / grid / pitch / corridor / wall | 64x64, 12x12 cells, 4.5, 3.5, 1.0 | §4, §11 |
| Entrances / gate slots / stones / Believer Gates / seats | 2 / 4 / 3 / 2 / 8 | §4, §7.1, §8 |
| Reserve / replacement gap | 12 / 4.0 s | §6.1 |
| Dawn (fight time) | 360 s + `GodSlot.extra_clock()` | §5.2 |
| Full growth with 8 chanters, no counter-ritual | 210 s (per chanter 100/(8x210) %/s) | §5.3 |
| Parties (soldiers, entrance) | (3, W), (4, E), (4, W), (5, E), then repeat | §6.2 |
| Party in at its entrance | all members within 3.0 s (gap 0.5 s) | §6.2 |
| Believer Gate switch in Fight | 3 Might (free in Plan; ruled in Task 12) | §6.4 |
| Lighting the counter-ritual | 3.0 s beside the stone (my call) | §6.2 |
| March pace | 0.62 for every marcher (my call; the spike drew 0.55-0.7) | §6.2 no luck |
| Stuck marcher | no path to his goal for 8.0 s -> leaves (my call) | §6.3 |

## Where the spec and the code differ (read before Task 8 and Task 10)

- §7.3's three named powers are no Tier 1 keys (`god_tree.gd:42-50`: Voice is dominion tier 5, Wisp dominion tier 2, Thornwall is in no
  type's row). A level-10 god cannot cast them in the Cube; Task 8 builds their rules for later chambers and tests them by direct cast.
  Task 9 is the Tier 1 check that matters at level 10.
- "Chain of the Forgotten" is not a PowerBook power: it is the town rite's free key C (`rite_director.gd:4`, `mission.gd:85-86`, HUD
  chain plate, Prepare `CHAIN_ROW`, `person.gd:481 chained`). Retiring it is deleting that mechanic (Task 10).
- §2's Eclipse at level 50 cannot be offered today: `GodNight.awaken_state()` returns "" at `MAX_LEVEL` (`god_night.gd:83`). Out of
  scope (its own spec later); nothing here changes it.
- The milestone rule "median clear 180-240 s" cannot hold below 210 s here (§5.3: 3:30 is the fastest ripening). The Cube's gate prints
  the median and does not judge it, as every per-type god gate does.

---

### Task 1: Pocket cities switch the town off (review)

Spec: §4 (closed area, always night), §11 (town systems off), §13 (clean switches).

**Files:**
- Modify: `src/game/town/city_def.gd`, `src/game/town/city.gd`, `src/game/mission.gd` (people split ~567, look ~530), and every town
  system the fixture run below shows reading a Citadel, a district, a duty, the bell, Suspicion, animals, children, the border woods or
  shrubs (the spike found `Crowd.setup` duties, `SweepDuty`, `AlarmManager.district_of`, the Citadel; the implementer greps the rest).
- Create: `tests/test_cube_pocket.gd`, `tests/pocket_fixture_city.gd` (a 64x64 pocket `CityDef`, one blocker, 0 people),
  `docs/KAK_Cube_Awaken_Rulings.md`.

**Interfaces:**
- Produces: `CityDef.pocket() -> bool` (false); `CityDef.fixed_look() -> int` (-1 = none, else a `Town.Look`);
  `CityDef.pocket_art() -> Node2D` (null); `City.POCKETS := [&"cube_t1"]`, `City.has()`/`by_id()` know pockets, `City.IDS`/`ids()`
  unchanged; `static func Mission.town_split(people: int, citizens: int, soldiers: int) -> int` (citizens share, no division by zero);
  `static func Mission.pick_look(city: CityDef, override: int, args: PackedStringArray) -> Town.Look` (fixed_look wins).

- [ ] **Step 1: Write the failing test** `tests/test_cube_pocket.gd` (register it in `run_all.gd`):

```gdscript
static func _lists(t) -> void:
	t.check(City.IDS == [&"aldermere", &"capital"] and not (&"cube_t1" in City.ids()), "a pocket is no town: IDS and ids() unchanged")
	t.check(City.has(&"cube_t1"), "City.has knows the pocket")
	t.check(Conquest.towns() == ["aldermere", "capital"], "the World Map's towns are unchanged")  # use conquest.gd:22's real name
static func _pocket_world(t) -> void:  # City.register(&"pocket_fixture", PocketFixtureCity.new()); build env/town/grid/crowd/rules as _world()
	t.check(s.town.citadel == null, "no Citadel in a pocket")
	t.check(s.crowd.citizens.is_empty() and s.crowd.soldiers.is_empty(), "no townsfolk")
	t.check(s.crowd.sweep == null and s.crowd.guard_jobs.duty_count() == 0, "no town duty exists")  # duty_count: whatever GuardJobs exposes
	# advance 10 s with a person killed by a stub director: no error (run_all counts runtime errors), alarm stage unchanged, no bell
	t.check(Mission.town_split(0, 0, 0) == 0 and Mission.town_split(200, 150, 50) == 150, "the split never divides by zero")
	t.check(Mission.pick_look(PocketFixtureCity.new(), Town.Look.DAY, PackedStringArray(["--look=day"])) == Town.Look.NIGHT, "fixed look wins")
	t.check(Mission.pick_look(AldermereCity.new(), -1, PackedStringArray()) == Town.look_from_args(PackedStringArray()), "towns as before")
```
  The fixture's `fixed_look()` is `Town.Look.NIGHT`; it unregisters and `City.use(&"aldermere")` at the end.

- [ ] **Step 2: Run** `--only=test_cube_pocket`. Expected: FAIL (`pocket` / `town_split` not declared).
- [ ] **Step 3: Implement** the three `CityDef` virtuals, `City.POCKETS` (by_id of `&"cube_t1"` returns `CubeCity.new()` from Task 3; until
  then guard it with `push_error` + Aldermere so the build compiles), and the pocket guards: Town builds no Citadel, no border woods,
  shrubs or decor; Crowd sets up no GuardJobs duties, no bell keeper, no Suspicion, no animals or children; AlarmManager and anything
  indexing `districts()` accept an empty list; Rules/stability accept a null Citadel. Each guard reads `City.current().pocket()`.
- [ ] **Step 4: Run** `--only=test_cube_pocket`, `test_city`, `test_places`, `test_town_overrides`, `test_capital`. Expected: `failures=0`.
- [ ] **Step 5: References** `bash tools/dev/refs_check.sh --only='^(digest|crowd_check|calm|gates|fire|warning_none|lamb_play_1|capital_tax)'`:
  all OK (a pocket guard must not change a town). Suite. Commit `feat: pocket cities switch the town's systems off (the Cube's ground)`.

Ruling: the Cube is a pocket, not a town -- `City.IDS`, `City.ids()`, Conquest and the DEV tab's town list never list it.
Ruling: the pocket city id equals the chamber id and the mission id (`cube_t1`); later chambers add `cube_t2`... to `City.POCKETS`.

### Task 2: CubeChamber and CubeMaze, the Tier 1 layout as data (review)

Spec: §2 (stages), §4 (size, layout parts), §6.2 (schedule), §7.1 (slots, stones, refusal), §8 (one row per chamber).

**Files:**
- Create: `src/game/cube/cube_chamber.gd`, `src/game/cube/cube_maze.gd`, `tests/test_cube_maze.gd`.

**Interfaces:**
- Produces: `class_name CubeChamber extends RefCounted` -- `const T1 := "cube_t1"`, `const STAGES := ["Sapling", "Young Tree",
  "Elder Tree", "Ancient Tree", "World Tree"]`, `static func for_id(id: String) -> CubeChamber` (null for unknown), fields `id, level (10),
  stage ("Sapling"), map (Rect2(-32,-32,64,64)), cells (12), pitch (4.5), wall (1.0), maze_seed, seats (8), reserve (12),
  replace_gap (4.0), stones (3), dawn (360.0), full_seconds (210.0), switch_cost (3), light_seconds (3.0), spawn_gap (0.5), pace (0.62),
  stuck_seconds (8.0), parties: Array[Dictionary]` (`{"entrance": int, "soldiers": int}`), `func party_at(n: int) -> Dictionary`
  (`parties[n % size]`), `func per_chanter() -> float`.
- Produces: `class_name CubeMaze extends RefCounted` -- `static func of(c: CubeChamber) -> CubeMaze` (built once per id, cached),
  `walls() -> Array[Rect2]`, `entrance_spawns() -> Array[Vector2]`, `slots() -> Array[Dictionary]` (`{"edge": Vector3i, "rect": Rect2,
  "at": Vector2, "kind": "shortcut"|"route"}`), `believer_gates() -> Array[Vector2]`, `seats() -> Array[Vector2]`, `tree_at() -> Vector2`,
  `stone_at() -> Vector2`, `court() -> Rect2`, `reaches_with(raised: Array[int]) -> bool`, `steps_with(raised: Array[int]) -> Array[int]`
  (cells from each entrance to the court), `legal_sets(stones: int) -> Array` (every raised set of size <= stones that reaches),
  `signature() -> int` (hash of the sorted wall keys and slots).

- [ ] **Step 1: Write the failing test** `tests/test_cube_maze.gd`:

```gdscript
var c := CubeChamber.for_id("cube_t1"); var m := CubeMaze.of(c)
t.check(c.map.size == Vector2(64, 64) and c.map.size.x >= 60.0, "not smaller than Aldermere's 60x60 (§4)")
t.check(m.entrance_spawns().size() == 2 and m.slots().size() == 4 and m.believer_gates().size() == 2 and m.seats().size() == 8, "Tier 1 parts")
t.check(c.stones == 3 and c.reserve == 12 and c.dawn == 360.0 and c.full_seconds == 210.0, "Tier 1 numbers")
t.check(c.parties.map(func(p): return p.soldiers) == [3, 4, 4, 5] and c.party_at(4) == c.party_at(0), "schedule and repeat (§6.2)")
t.near(c.per_chanter() * 8.0 * 210.0, 100.0, 0.001, "8 chanters ripen in 210 s")
t.check(m.signature() == CubeMaze.of(c).signature() and m.signature() == <pinned>, "the layout is deterministic and pinned")
t.check(m.reaches_with([]), "all gates down reaches")
t.check(range(4).all(func(i): return m.reaches_with([i])), "every single gate is legal alone")
t.check(m.legal_sets(3).size() < _all_subsets(4, 3).size(), "at least one 3-stone set is refused (the rule matters)")
t.check(_best_gain(m) >= 1.5, "the best legal 3-stone set lengthens each entrance's route to >= 1.5x the open one")
t.check(m.believer_gates().all(func(g): return _path_to_tree(m, g) < _min_entrance_path(m)), "Believer Gates closer than any entrance (§4)")
t.check(m.seats().all(func(s): return m.court().has_point(s)) and m.court().has_point(m.stone_at()), "seats and stone in the clearing")
t.check(m.seats().all(func(s): return s.distance_to(m.stone_at()) >= 1.2), "the stone is not on the ring")
```
  `<pinned>` is filled with the value the first green run prints (the test prints it on failure).

- [ ] **Step 2: Run** `--only=test_cube_maze`. Expected: FAIL (`CubeChamber` not declared).
- [ ] **Step 3: Implement** from the spike's `CubeCity._make()` (recursive backtracker on a seeded RNG used only at build, court cells
  5-6 opened): 3 `shortcut` slots by the spike's greedy rule (>= 7 from the tree, >= 8 apart) plus 1 `route` slot at 40% of the west
  entrance's way; Believer Gates on two corridor cells at BFS distance 2-3 from the court, on opposite sides; seats on a ring of radius 2.6
  round the tree; the stone 3.4 south of the tree. If the conditions fail, try `maze_seed` from 20261211 upward and pin the first that passes.
- [ ] **Step 4: Run** `--only=test_cube_maze`. Expected: PASS. Suite. Commit `feat: the Cube's Tier 1 chamber as data (CubeChamber, CubeMaze)`.

Ruling: Tier 1's four slots are three shortcuts and one route slot, so the reachability refusal can actually happen (a perfect maze plus
three shortcuts would never refuse).
Ruling: reachability is judged on the maze's own cell graph (walls + raised gates), never on the live WalkGrid, so a Thornwall standing
when Plan begins never makes a gate refused (Task 5 proves the two agree with no thorns).

### Task 3: CubeCity and batched stand-in art (review)

Spec: §4 (theme, readability, night, walls), §10 (stand-in round), §11 (167 wall structures cost ~1000 draw calls).

**Files:**
- Create: `src/game/town/cities/cube_city.gd`, `src/game/cube/cube_art.gd`, `tests/test_cube_city.gd`.
- Modify: `src/game/town/city.gd` (by_id `&"cube_t1"`), the Battlefield/Town spot that adds `pocket_art()` to the y-sorted world.

**Interfaces:**
- Consumes: Task 1 hooks; `CubeMaze.of()`, `CubeChamber.for_id()`.
- Produces: `class_name CubeCity extends CityDef` -- `_init(chamber_id := CubeChamber.T1)`, `id()` = `&"cube_t1"`, `pocket()` true,
  `fixed_look()` NIGHT, `citizens()`/`soldiers()` 0, `wishes()` false, `exits()` [], `districts()` [], `structures()` [],
  `blockers()` = maze walls + the tree's block, `border()` 0, `place(&"tree"|&"stone"|&"entrance_0"|&"entrance_1") -> Vector2`,
  `pocket_art()` = `CubeArt`; `var chamber: CubeChamber`, `var maze: CubeMaze`.
- Produces: `class_name CubeArt extends Node2D` -- `setup(maze: CubeMaze) -> CubeArt`, `wall_chunks() -> Array[Node2D]`,
  `set_stage(percent: float)`, `set_stone_lit(on: bool)`, `set_gate(i: int, raised: bool)`, `set_believer_gate(i: int)`;
  `const WALL_H := 22.0`.

- [ ] **Step 1: Write the failing test** `tests/test_cube_city.gd`:

```gdscript
City.use(&"cube_t1"); var s := _world()   # env, town, grid as test_first_taste's _world, no people
t.check(City.current() is CubeCity and City.current().pocket(), "by_id builds the Cube")
t.check(s.env.structures().is_empty(), "no maze piece is a Structure: no power can break one (§4)")
t.check(CubeMaze.of(cc).walls().all(func(r): return not s.grid.walkable(r.get_center())), "every wall is solid")
t.check(_lane_width(s.grid, cc) >= 3.0, "every corridor keeps >= 3.0 walkable across")
t.check(s.grid.reaches(maze.entrance_spawns()[0], maze.tree_at()) and s.grid.reaches(maze.entrance_spawns()[1], maze.tree_at()), "open")
var art := CubeArt.new().setup(maze)
t.check(art.wall_chunks().size() <= cc.cells + 2, "walls drawn in <= 14 chunks, never one node per wall (§11)")
t.check(not s.grid.walkable(Vector2(cc.map.position.x + 0.5, 0.0)), "the cloud void beyond the maze is closed (§4 closed area)")
City.use(&"aldermere")
```
- [ ] **Step 2: Run** `--only=test_cube_city`. Expected: FAIL (`CubeCity` not declared).
- [ ] **Step 3: Implement.** Walls are WalkGrid blockers, not Structures. `CubeArt` draws: a plain pale-marble floor and the clearing's
  inlay, the cloud void beyond the outer wall (dark blue with stars), walls as iso prisms batched one chunk per maze row band (each chunk's
  y-sort origin its band's front edge, so people sort in front of and behind them), plain fronts with a lighter carved top band only,
  entrance arches, gate slots (lowered: a floor slab; raised: a block), two Believer Gates (open/shut), eight seat stones, a placeholder
  tree per stage (a trunk and crown scaled by growth, warm glow) and the Lantern stone (cold grey / lit gold). Moonlit night via
  `fixed_look()`; the tree carries the warmest light.
- [ ] **Step 4: Run** `--only=test_cube_city`, `test_cube_pocket`. Expected: PASS. Suite. Commit
  `feat: CubeCity and the Cube's batched stand-in art`. (The look is judged in Task 5, the first task that can play it.)

Ruling: maze walls and gate stones are never Structures (walls are blockers, gates are grid stamps), so "indestructible" holds by
construction and no power needs a Cube exception for them.

### Task 4: Hold time, gate casts, and the Cube's neutral hooks (review; shared code)

Spec: §5.1 item 5 (clock, growth and Might frozen in Plan; no cast), §7.3 (maze-aware behaviour through existing powers), §5.2 (win
plate drawn from the tree).

**Files:**
- Modify: `src/game/rules.gd` (`advance()` ~305-341, `cast()` ~535), `src/game/mission/mission_director.gd`, `src/game/crowd/crowd.gd`.
- Create: `tests/test_cube_hooks.gd`.

**Interfaces:**
- Produces on `MissionDirector` (defaults in brackets): `holds_time() -> bool` [false], `casts_open() -> bool` [true],
  `rite_id() -> String` [""], `rite_light() -> Vector2` [Vector2.INF], `thorn_length(at: Vector2, dir: Vector2, length: float) -> float`
  [length]. `refused_words(slot, "plan")` is how the HUD words the refusal.
- Produces on `Crowd`: `var flee_rule := Callable()`, `func flee_point(p: Person, want: Vector2) -> Vector2` (want when no rule).
- Rules: while `director.holds_time()`: cooldowns, `might.advance`, `time_left`, `_mission_elapsed` do not move; `director.step(delta)`
  still runs. `cast()` refuses with reason `"plan"` while `not director.casts_open()`, before any Might is paid.

- [ ] **Step 1: Write the failing test** `tests/test_cube_hooks.gd` (a stub director class in the file with a `hold` flag):

```gdscript
rules.might = MightPool.make(20); rules.might.value = 5.0; stub.hold = true
var t0 := rules.time_left; var cd := rules._cooldowns.duplicate()
rules.advance(5.0)
t.check(rules.time_left == t0 and rules.might.value == 5.0 and rules._cooldowns == cd, "held: clock, Might and cooldowns frozen")
t.check(stub.stepped >= 5.0, "the director still steps while time is held")
t.check(rules.cast(0, Vector2.ZERO) == null and refused[-1] == "plan" and rules.might.value == 5.0, "no cast while closed, nothing paid")
stub.hold = false; rules.advance(5.0)
t.check(rules.time_left < t0 and rules.might.value > 5.0, "released: all run again")
var d := MissionDirector.new()
t.check(not d.holds_time() and d.casts_open() and d.rite_id() == "" and d.rite_light() == Vector2.INF and d.thorn_length(Vector2.ZERO, Vector2.RIGHT, 3.0) == 3.0, "neutral defaults")
t.check(crowd.flee_point(p, Vector2(3, 4)) == Vector2(3, 4), "no flee rule: the wanted point")
```
- [ ] **Step 2: Run** `--only=test_cube_hooks`. Expected: FAIL.
- [ ] **Step 3: Implement** the hooks as above. Wire the consumers in this task: Voice of God's `"flee"` target and `Person._dash()` go
  through `p.crowd.flee_point(p, to)` (when `p.crowd` is set); Thornwall's length goes through
  `ctx.rules.director.thorn_length(at, dir, THORN_LENGTH)` when a director exists.
- [ ] **Step 4: Run** `--only=test_cube_hooks`, `test_might_pool`, `test_god_draft_switch`, and the Thornwall/Voice/panic suites the
  grep finds (`grep -l "thornwall\|voice_of_god\|_dash" tests/`). Expected: `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|calm|warning_|lamb_play_|tax_play_1|god_dominion_)'` all OK (neutral defaults).
  Suite. Commit `feat: neutral hooks for held time, closed casts and maze-aware powers`.

### Task 5: CubeDirector -- Plan and Fight, gates, routes, Begin (review)

Spec: §5.1 items 1-3, 5; §7.1 (stones, Plan-only, refusal banner, live route); §5.2 (dawn clock); §8 (chamber reuse).

**Files:**
- Create: `src/game/mission/cube_director.gd`, `src/game/mission/cube_objective.gd`, `src/game/cube/cube_layer.gd`,
  `tests/test_cube_director.gd`.
- Modify: `src/game/mission/mission_book.gd` (`cube_t1()`; added to `dev_missions()` until Task 10), `mission_needs.gd` (`"cube_t1": []`).

**Interfaces:**
- Consumes: Tasks 1-4.
- Produces: `class_name CubeDirector extends MissionDirector` -- `enum Phase { PLAN, FIGHT, WON, LOST }`, `var phase`, `var chamber:
  CubeChamber`, `var maze: CubeMaze`, `var raised: Array[bool]`, `var parties_sent: int`; `toggle_gate(i: int) -> String` ("" done, else
  the refusal words), `stones_free() -> int`, `route(k: int) -> PackedVector2Array`, `begin() -> bool`, `holds_time()` (phase == PLAN),
  `casts_open()` (phase == FIGHT), `refused_words(slot, "plan")`; consts `NO_STONES := "NO GATE STONES LEFT"`,
  `NO_ROUTE := "THE TREE MUST STAY REACHABLE"`, `PLAN_ONLY := "GATES MOVE ONLY WHILE YOU PLAN"`,
  `PLANNING := "PLANNING - PRESS ENTER TO BEGIN"`, `PLAN_BANNER := "PLAN - RAISE GATE STONES (1-4), THEN PRESS ENTER"`.
- Produces: `class_name CubeObjective extends Objective` (reason `"ripened"`; PENDING until Task 6 gives growth).
- Produces: `class_name CubeLayer extends Node2D` -- `director: CubeDirector`, `accepts_input() -> bool`; Plan keys 1..slots and a click
  on a slot toggle a gate, Enter/Space/the Begin button call `begin()`; nothing in Fight.
- Produces: `MissionBook.cube_t1() -> MissionDef` -- id/city `cube_t1`, tier 1, clock 360.0, `director = CubeDirector`,
  objectives `[CubeObjective.new(), ClockObjective.new(false, "Dawn", "dawn")]`, intro banner `"THE SAPLING"`, brief (3 lines, below),
  `default_loadout = GodTree.starting("ruin") + GodTree.starting("dominion")`, `lantern` none, camera on the tree.

- [ ] **Step 1: Write the failing test** `tests/test_cube_director.gd` (world from `MissionBook.cube_t1()` with `City.use(&"cube_t1")`):

```gdscript
t.check(d.phase == CubeDirector.Phase.PLAN and d.holds_time() and not d.casts_open() and d.stones_free() == 3, "starts in Plan")
t.check(d.toggle_gate(0) == "" and d.raised[0] and d.stones_free() == 2, "a gate rises, a stone is used")
t.check(_len(d.route(0)) >= before0 and _len(d.route(1)) >= before1, "the drawn routes update live (never shorter)")
t.check(d.toggle_gate(0) == "" and not d.raised[0] and d.stones_free() == 3, "lowering gives the stone back")
for i in 3: d.toggle_gate(i)  # a legal 3-set, then a 4th
t.check(d.toggle_gate(3) == CubeDirector.NO_STONES, "no fourth stone")
# a refused set from maze.legal_sets(): raise its first two, then the third
t.check(d.toggle_gate(bad[2]) == CubeDirector.NO_ROUTE and not d.raised[bad[2]] and banners[-1] == CubeDirector.NO_ROUTE, "refused, banner")
t.check(_agree(d), "maze.reaches_with == grid.reaches from both entrances for every set of <= 3 gates (no thorns)")
var t0 := rules.time_left; rules.advance(5.0)
t.check(rules.time_left == t0, "the dawn clock is stopped in Plan")
t.check(d.begin() and d.phase == CubeDirector.Phase.FIGHT and d.casts_open() and not d.begin(), "Begin once")
t.check(d.toggle_gate(0) == CubeDirector.PLAN_ONLY, "gates move only in Plan (§7.1)")
rules.advance(5.0); t.near(rules.time_left, t0 - 5.0, 0.01, "the clock runs in Fight")
t.check(def.clock == 360.0 and def.brief.size() == 3, "the def's clock and three rule lines (§5.1 item 1)")
t.check(def.make_objectives.call().map(func(o): return o.reason) == ["ripened", "dawn"], "won by ripening, lost only at dawn (§5.2)")
```
  And a `_layer` case: in Plan, a `KEY_1` press through `CubeLayer._input` raises gate 1 and is handled; `KEY_ENTER` begins; in Fight
  `KEY_1` is not handled. `_layer_ignores` (Review Focus 4): with `accepts_input()` false (in the intro, the tree paused, or the Info
  panel open) `KEY_ENTER` and `KEY_1` change nothing.

- [ ] **Step 2: Run** `--only=test_cube_director`. Expected: FAIL.
- [ ] **Step 3: Implement.** Gates are `WalkGrid.stamp(rect, true/false)` on the slot rect, refused by `maze.reaches_with()` before
  stamping; the director keeps the CubeArt gate looks in step. The layer draws both entrances' routes on the floor with marching dots
  (spike `CubeLayer._draw`), the next party's entrance brighter; the Begin button is a UiTheme button on a CanvasLayer child, shown in
  Plan only. `tags()`: the tree, the stone, both entrances (`IN`, the next one `NEXT`), gate numbers in Plan. `tour()`: tree, stone,
  entrances, Believer Gates. The intro then Plan with `PLAN_BANNER`.
- [ ] **Step 4: Run** `--only=test_cube_director`, `test_cube_hooks`, `test_mission_needs`. Expected: PASS. Play once by hand:
  `$G --path . -- --mission=cube_t1 --loadout=smite,ember` (Plan, gates, routes, Begin) and look at it zoomed out: people stay readable
  against the walls (§4); say what you saw in the report. Suite. Commit
  `feat: the Cube's Plan and Fight, gate stones and live routes`.

Ruling: brief lines (my copy): "Raise gate stones to lengthen Halcyon's road; the tree must stay reachable." / "Believers chant to grow
the tree; a burning Lantern stone stops it." / "Grow the Sapling before dawn. Gates move only while you plan."
Ruling: the clock that dawn reads is `Rules.time_left` itself, held in Plan; there is no second clock.
Ruling: abandoning or closing the game after the intro is a lost rite as today, also in the first Plan (GodNight unchanged).

### Task 6: Tree growth, believers, the open Believer Gate, the HUD lines (review)

Spec: §5.1 items 5-6, §5.2 (HUD, warnings, win, dawn the only loss), §5.3, §6.1, §6.4.

**Files:**
- Create: `src/game/cube/cube_growth.gd`, `src/game/cube/cube_believers.gd`, `tests/test_cube_growth.gd`.
- Modify: `cube_director.gd`, `cube_objective.gd`, `cube_layer.gd` (B key / click on a Believer Gate), `cube_art.gd` wiring.

**Interfaces:**
- Produces: `class_name CubeGrowth extends RefCounted` -- `var value := 0.0` (percent, never decreases), `step(dt: float, chanters: int,
  lit: bool)`, `rate(chanters: int) -> float`, `ripe() -> bool`, `static func will_ripen(value: float, rate: float, seconds_left: float)
  -> bool`.
- Produces: `class_name CubeBelievers extends RefCounted` -- `setup(d: CubeDirector) -> CubeBelievers`, `seated() -> Array[Person]`,
  `chanting() -> int`, `var reserve: int`, `walkers() -> Array[Person]`, `var open_gate: int`, `step(dt: float, held: bool)`,
  `all() -> Array[Person]`.
- Produces on CubeDirector: `growth: CubeGrowth`, `believers: CubeBelievers`, `set_open_gate(i: int) -> String` (`NO_MIGHT :=
  "NOT ENOUGH MIGHT"`), `not_growing() -> String` (`"THE LANTERN STONE BURNS"`, `"NO BELIEVER CHANTS"`, or ""), `will_ripen() -> bool`,
  `hud_lines() -> PackedStringArray`, `lit() -> bool` (false until Task 7), `_force_lit(on: bool)` (tests only: stands in for a burning
  stone), `grow(amount: float)` (test and FLOW hook, the real growth path),
  `report() -> Dictionary` (`{"growth": int, "stage": String, "parties": int}`).

- [ ] **Step 1: Write the failing test** `tests/test_cube_growth.gd`:

```gdscript
t.check(d.hud_lines() == PackedStringArray(["DAWN 6:00", "SAPLING 0%", "GATE STONES 3/3", "BELIEVERS IN RESERVE 12"]), "HUD at the start")
t.check(d.believers.chanting() == 8 and d.believers.seated().all(func(p): return p.is_alive()), "the ring starts full (§6.1)")
rules.advance(10.0); t.check(d.growth.value == 0.0, "no growth in Plan")
d.begin(); _run(s, 210.0); t.near(d.growth.value, 100.0, 0.5, "8 chanters ripen in about 3:30 (§5.3)")
t.check(rules.won and rules.result().reason == "ripened", "ripe is the win")
# fresh world, 4 chanters killed: 4 chant
_run(s, 105.0); t.near(d.growth.value, 25.0, 0.5, "half the ring, half the rate")
d._force_lit(true); var g := d.growth.value; _run(s, 10.0)
t.check(d.growth.value == g and d.not_growing() == "THE LANTERN STONE BURNS", "a lit stone halts it (§5.3)")
t.check("THE TREE IS NOT GROWING - THE LANTERN STONE BURNS" in d.hud_lines(), "the warning line")
t.check(_min_delta == 0.0, "growth never goes down")
# pace: 2 chanters, 100 s of dawn left
t.check(not d.will_ripen() and "AT THIS PACE THE TREE WILL NOT RIPEN" in d.hud_lines(), "loss warned in advance")
t.check(CubeGrowth.will_ripen(50.0, 1.0, 50.0) and not CubeGrowth.will_ripen(50.0, 1.0, 49.0), "the pace arithmetic")
```
  Believers: `_replacement` -- a seated believer killed in Fight: 4.0 s later one appears at the open Believer Gate, walks to that seat,
  kneels, reserve 11; two deaths at once give arrivals 4.0 s apart. `_held` -- a death in Plan spawns nobody until Begin, and walkers stand
  still while in Plan. `_switch` -- in Plan `set_open_gate(1) == ""` costs nothing; in Fight it costs 3 Might; with 2 Might it returns
  `NO_MIGHT` and nothing changes. `_fearless` -- a seated believer next to a cast's panic stays seated (a damage power still kills him).
  `_hopeless` (Review Focus 3) -- every believer dead and reserve 0: `not_growing() == "NO BELIEVER CHANTS"`, `will_ripen()` false, the
  rite is not over until `time_left` reaches 0, then lost with reason `dawn`.

- [ ] **Step 2: Run** `--only=test_cube_growth`. Expected: FAIL.
- [ ] **Step 3: Implement.** Believers are director-owned citizens (`crowd._add_person(false, at)` and in `crowd.citizens`, `busy()` true,
  kneel pose, `fearless_left` topped up every step). Replacements spawn at the open gate every `replace_gap` while reserve > 0 and
  `held` is false; the timer does not run in Plan. Growth steps only in Fight. `hud_lines()` order: DAWN, stage %, stones, reserve,
  then the not-growing line, then the pace line (Fight only). Strip: nothing yet (Task 7 adds the lighting countdown).
- [ ] **Step 4: Run** `--only=test_cube_growth`, `test_cube_director`. Expected: PASS. Suite. Commit
  `feat: the sacred tree grows from the believers' chant; reserve and Believer Gates`.

Ruling: believers are fearless in the Cube (they came to chant) but not immune: the god's own damage kills them, visibly.
Ruling: the pace warning uses the seated chanters' rate as if the stone were dark (the lit stone has its own line); shown in Fight only.
Ruling: B (or a click on a Believer Gate) switches the open gate; check B is free among Mission's keys (mission.gd:85-86 lists them).
Ruling: a hopeless rite runs to dawn as §5.2 says (dawn is the only loss); the HUD says so and Abandon stays open.

### Task 7: Halcyon's parties (review) -- the loop is now playable

Spec: §5.1 item 4, §6.2, §6.3, §6.4 (soldier at the gate), §11 (Cube roles, not town soldiers), §12 (no waiting).

**Files:**
- Create: `src/game/cube/cube_party.gd`, `tests/test_cube_party.gd`.
- Modify: `cube_director.gd` (Begin sends the next party; ended party -> Plan; tags; strip), `cube_art.gd` (stone lit).

**Interfaces:**
- Produces: `class_name CubeParty extends RefCounted` -- `static func make(d: CubeDirector, n: int) -> CubeParty`, `var inquisitor:
  Person`, `var soldiers: Array[Person]`, `step(dt: float)`, `lighting_left() -> float` (-1 when not lighting), `lit() -> bool`,
  `ended() -> bool`, `members() -> Array[Person]`, `left() -> int`.
- Director: `party() -> CubeParty` (null in Plan), `lit()` now the party's; banners `PARTY_BANNER := "THE LANTERN SENDS PARTY %d - AN
  INQUISITOR AND %d SOLDIERS"`, `BROKEN_BANNER := "THE PARTY IS BROKEN - PLAN THE NEXT"`, `LIT_BANNER := "THE LANTERN STONE BURNS"`.

- [ ] **Step 1: Write the failing test** `tests/test_cube_party.gd`:

```gdscript
d.begin(); _run(s, 3.0)
t.check(d.party().members().size() == 4 and d.party().inquisitor.is_alive(), "1 inquisitor + 3 soldiers within 3 s (§6.2)")
t.check(d.party().members().all(func(p): return s.grid.walkable(p.ground_pos) and p.ground_pos.distance_to(maze.entrance_spawns()[0]) < 3.0), "at the west entrance")
t.check(_spots(build_a) == _spots(build_b), "same spots and paces in two builds (no luck)")
t.check(d.party().inquisitor.answers_lure and d.party().soldiers.all(func(p): return p.soldier and not p.answers_lure and p.hurrying), "roles")
t.check(d.party().members().all(func(p): return d.busy(p) and not _in_any_duty(s.crowd, p)), "no town duty touches them (§11)")
_walk_to_stone(s); t.check(d.party().lighting_left() > 0.0 and d.strip_rows().size() == 1, "lighting counts down on the strip")
_run(s, 3.0); t.check(d.lit() and banners.has(CubeDirector.LIT_BANNER), "lit after 3 s")
_move(d.party().inquisitor, 2.0); t.check(not d.lit(), "he must stay beside it (§6.2)")
# 5-soldier party: 2 block the open Believer Gate, the rest stand the ring and kill chanters
t.check(_at_gate(d) == 2 and _on_ring(d) == 3, "blockers 2 for 5 soldiers, 1 for 3-4")
_run(s, 30.0); t.check(d.believers.chanting() < 8, "soldiers kill chanting believers")
t.check(_replacement_killed_at_gate(s), "a blocker kills a replacement as it steps in")
d.party().inquisitor.die(&"smite"); _run(s, 1.0)
t.check(d.party().soldiers.all(func(p): return _goal_is_nearest_entrance(p)), "soldiers retreat when he is gone (§6.3)")
_run_until_left(s); t.check(d.phase == CubeDirector.Phase.PLAN and d.holds_time() and banners.has(CubeDirector.BROKEN_BANNER), "back to Plan")
t.check(chamber.party_at(d.parties_sent).soldiers == 4, "the next Begin sends party 2")
```
  More cases: `_fled` -- a frightened inquisitor runs along the walk grid to the nearest entrance (`crowd.flee_rule`, never closer to the
  tree by path) and leaves alive; the party ends when the soldiers have left. `_calm_resumes` -- fright that wears off before an entrance:
  he marches again. `_repeat` -- after party 4 is ended, party 5 is party 1's shape. `_none_loses` -- with the longest legal gate set and
  8 chanters, the first inquisitor lights the stone while growth < 100 (doing nothing loses). `_stuck` (Review Focus 1) -- a member set on
  a cell with no path to his goal leaves within `stuck_seconds` + 1 s (walks out, or is removed if he reaches nothing) and the party still
  ends. `_seal` (Review Focus 2) -- a temporary stamp across the route stops the march; unstamped, every member moves again within 1 s.

- [ ] **Step 2: Run** `--only=test_cube_party`. Expected: FAIL.
- [ ] **Step 3: Implement.** Members spawn by `chamber.spawn_gap` in file order soldier, inquisitor, soldiers, on fixed offsets across the
  entrance lane; inquisitor a clergy-looking citizen (`answers_lure = true`), soldiers `crowd.add_soldier()` with `post_group = -1`,
  corps NONE, the Lantern Knight's gold tabard as a look only, `hurrying = true` on the march; all walk at `chamber.pace`; soldiers march
  the route to the clearing (they do not follow him off it), blockers take the open Believer Gate (they move if the player switches it),
  the rest stand the ring and `fight()` the nearest chanter (TARGET_ONLY). The director sets `crowd.flee_rule` in `_begin()` and clears it in
  `teardown()`; it re-paths every member when `grid.version` changes (spike's REROUTE_PER_STEP 6). Inquisitor edge-arrowed and tagged
  `INQUISITOR` with a ring while lighting; the stone tagged `LANTERN STONE` / `BURNING`.
- [ ] **Step 4: Run** `--only=test_cube_party`, `test_cube_growth`, `test_cube_director`. Expected: PASS. Play by hand once
  (`-- --mission=cube_t1 --loadout=smite,ember`): Plan -> party -> broken -> Plan. Suite. Commit `feat: Halcyon's parties march the maze`.

Ruling: a frightened inquisitor runs out along the route to the nearest entrance; reaching it he leaves the Cube (the party breaks);
calm before then, he marches again. The same flee rule serves Voice of God's flee (§7.3) and panic.
Ruling: blockers = 1 for 3-4 soldiers, 2 for 5; the party file is soldier, inquisitor, soldiers.
Ruling: party banner and Plan return copy as in Interfaces (my copy).

### Task 8: Cube rules for the §7.3 powers (review)

Spec: §7.3 (Voice of God, Thornwall, Will-o'-Wisp, building breakers).

**Files:**
- Modify: `cube_director.gd` (`thorn_length`, flee rule body), `src/fx/control/thornwall.gd` / `src/fx/dominion/voice_of_god.gd` /
  `src/fx/control/will_o_wisp.gd` only if Task 4's hooks are not enough.
- Create: `tests/test_cube_powers.gd`.

**Interfaces:**
- Consumes: Task 4 hooks; `CubeParty` roles.
- Produces: `CubeDirector.thorn_length(at, dir, length) -> float` -- the corridor's walkable width across `dir` at `at` plus 2 x
  `WalkGrid.CELL`, capped at `chamber.pitch`, when `at` is in a corridor; `length` elsewhere.

- [ ] **Step 1: Write the failing test** `tests/test_cube_powers.gd` (casts through `rules.cast` with the real fx; `GodTree.dev_fill`
  and a loadout of `voice, thorns, wisp, tornado, cinder, shatter`):

```gdscript
# Thornwall across the west entrance's first corridor
t.check(not s.grid.reaches(spawn_w, tree) and s.grid.reaches(spawn_e, tree), "a Thornwall closes one lane for its life (§7.3)")
_run(s, thorn_life + 1.0); t.check(s.grid.reaches(spawn_w, tree), "and opens again")
# Voice of God, flee, on a marcher in a corridor
t.check(_path_len(compel_target, tree) >= _path_len(p0, tree) and s.grid.walkable(compel_target), "flee follows the maze away from the tree")
# Will-o'-Wisp in front of the party
t.check(inq.lured() and soldiers.all(func(p): return not p.lured()), "the inquisitor answers lures, soldiers do not")
# tornado, cinder, shatter cast on a wall and on a raised gate
t.check(_walls_solid(s) and _gates_solid(s) and s.env.structures().is_empty(), "no power breaks the maze")
```
- [ ] **Step 2: Run** `--only=test_cube_powers`. Expected: FAIL on the Thornwall (3.0 cannot close 3.5) and the flee target.
- [ ] **Step 3: Implement** `thorn_length` and the flee rule (the walk-grid point `FLEE_RUN` along the path from the person toward the
  nearest entrance; the person's own spot when he is at it).
- [ ] **Step 4: Run** `--only=test_cube_powers`, `test_cube_party`, the Thornwall/Voice/Wisp suites. Expected: PASS. References
  `--only='^(digest|crowd_check|calm|god_dominion_)'` OK. Suite. Commit `feat: maze-aware Thornwall, flee and lures in the Cube`.

Ruling: a Thornwall may close the last route (it is temporary; marchers wait at it), as §7.3 allows; gates still may not.

### Task 9: Every Tier 1 ability checked in the Cube (review)

Spec: §7.3 last paragraph ("every learned power must be checked"), §7.4 (the six types' Tier 1 keys).

**Files:**
- Modify: `tools/dev/behaviour_check.gd` (scenario `cube_t1`, case `probe`), `cube_director.gd` and the fx a finding needs (hooks of
  the kind of Task 4 only), `docs/KAK_Cube_Awaken_Rulings.md` (findings table).
- Create: `tests/test_cube_tier1_audit.gd`.

**Interfaces:**
- Consumes: Tasks 4-8. Produces: `--scenario=cube_t1 --case=probe --god=<type>:1` prints, per key of `GodTree.keys_for(type, 1)` and per
  spot (a corridor knot of the party, the ring next to seated believers, the Lantern stone), one line
  `CUBEPROBE key=<k> spot=<corridor|ring|stone> cast=<bool> in_wall=<n> closer_to_tree=<f> walls_ok=<bool> gates_ok=<bool>
  marchers_hit=<n> believers_hit=<n> inq=<mind> soldiers=<minds>` (spike `_probe_step` measures), then `CUBEPROBE done`.

- [ ] **Step 1: Run the probe** for the six types (ruin, passage, veil, decree, death, dominion; 12 keys) and write the findings table:
  key, what it does in the maze, pass/fail against: `in_wall == 0`, `walls_ok`, `gates_ok`, `closer_to_tree <= 0` for every displacing
  key (skylift, windfall, whisper), and the role answers of §6.2 (inquisitor fear/lure/knock-back/kill; soldiers no panic, no lure). Check
  first: Skylift's drop point, Windfall's push, Mind Whisper's walk target, Raise the Dead's targets (believers?), Discord's fighters,
  Blight's target with no structures (`blight_target` / `blight_takes`), Ember's fire on the floor, Leaving/Breathing Is Prohibited on a
  corridor.
- [ ] **Step 2: Write the failing test** `tests/test_cube_tier1_audit.gd`: one case per FAIL row, asserting the Cube rule's outcome (e.g.
  `t.check(_path_len(landing, tree) >= _path_len(start, tree), "skylift lands away from the tree in the Cube")`), plus
  `t.check(_all_keys() == 12, "the audit covers all six types' Tier 1 keys")` over `GodTree.keys_for(type, 1)`.
- [ ] **Step 3: Implement** each Cube rule through `crowd.flee_point`, `thorn_length`, an existing director hook (`blight_target`,
  `keeps_alive`, `busy`) or one new neutral hook of the same kind; never a new ability, never a change outside the Cube.
- [ ] **Step 4: Run** the probe again (every row passes) and `--only=test_cube_tier1_audit`, `test_cube_powers`. References
  `--only='^(digest|crowd_check|calm|god_)'` OK. Suite. Commit `feat: every Tier 1 ability behaves in the Cube (audit + rules)`.

Ruling: a power that harms the god's own believers (Smite, Ember near the ring) stays as it is: a visible cost, not a misbehaviour.

### Task 10: Awaken plays the Cube; the town rite and Chain of the Forgotten retire (review; FLOW)

Spec: §5.2 (win plate from the tree), §7.2 (powers and Might as a night), §9 (what stays, what goes).

**Files:**
- Modify: `src/game/god/rite_book.gd`, `src/game/god/god_night.gd` (`_rite_def` ~214, `_bank_rite` ~370, `_forfeit_rite` ~472,
  `look_for`), `src/game/mission/mission_book.gd` (rite_missions = [cube_t1()]; first_taste removed; dev_missions drops cube_t1),
  `mission_hints.gd`, `mission_steps.gd`, `mission_needs.gd`, `src/game/mission.gd` (CHAIN_KEY, chains(), chain_pressed(),
  chain_aim and its sync/end, `_rite()` -> `rite_id()`/`rite_light()`), `src/game/ui/hud.gd` (chain plate), `prepare_screen.gd`
  (CHAIN_ROW), `results_screen.gd` (`ripened` title, lost line), `src/game/crowd/person.gd` (`chained`) and its readers in
  `src/fx/decree/*`, `src/game/game.gd` (FIRST_TASTE uses, RITE_SHOWS, show fixtures ~2137-2180, `_flow_rite` ~4283),
  `tools/dev/behaviour_check.gd` (first_taste scenario and FT_*), `tools/dev/refs/references.tsv` (21 first_taste rows out),
  `tests/run_all.gd`, every test the grep `first_taste|FIRST_TASTE|RiteDirector|RiteFlame|chain_aim|chain_plate|CHAIN_ROW` finds.
- Delete: `src/game/mission/rite_director.gd`, `first_taste_director.gd`, `rite_flame_objective.gd` (+ `.uid`), `tests/test_rite_director.gd`,
  `tests/test_first_taste.gd`, `tests/test_rite_hud.gd`.
- Create: `tests/test_cube_rite.gd`.

**Interfaces:**
- Produces: `RiteBook.SAPLING := CubeChamber.T1`; row `{"level": 10, "id": SAPLING, "name": "The Sapling", "stage": "Sapling",
  "gift": WATCHFUL_BELL, "plate": "Plant the seed in the Cube. Grow a Sapling before dawn.", "lose_line": "Dawn comes before the Sapling
  ripens."}` (no shards, victims, answer). `GodNight._rite_def` sets `def.clock = chamber.dawn + slot.extra_clock()` and
  `def.intro_banner = "THE SAPLING - DAWN IN %s" % UiTheme.clock(def.clock)`; `look_for` returns NIGHT for a pocket mission.
  `_bank_rite`/`_forfeit_rite` "rite" dict: `{"id", "name", "won", "tier", "points", "gift", "growth" (int %), "stage"}`.
  `CubeDirector.rite_id()` = chamber id, `rite_light()` = tree. Results: reason `ripened` titled `"THE TREE IS CONSUMED"`; a lost rite's line
  `"The Sapling grew to %d%%"` then `"The god is still capped. Awaken again when ready."`.

- [ ] **Step 1: Write the failing test** `tests/test_cube_rite.gd` and rewrite `tests/test_god_rite.gd`'s FIRST_TASTE checks onto SAPLING:

```gdscript
var s := _slot()  # tier 1, level 10, capped (test_god_rite's fixture)
t.check(GodNight.awaken_state(s) == "rite" and Game.awaken_target(s) == "cube_t1", "Awaken at level 10 opens the Cube (§9)")
var def := GodNight.def_for(s, "cube_t1")
t.check(def.city == &"cube_t1" and def.clock == 360.0 + s.extra_clock() and def.director == CubeDirector, "the chamber at the god's numbers")
t.check(GodNight.look_for(s, "cube_t1") == Town.Look.NIGHT, "always night (§4)")
var won := GodNight.bank(s, "cube_t1", PackedStringArray(), {"won": true, "rite": {"growth": 100}})
t.check(s.tier == 2 and won.points == GodSlot.AWAKEN_POINTS and s.gifts == PackedStringArray([RiteBook.WATCHFUL_BELL]) and won.notice_change == 0, "win pays as today")
var lost := GodNight.bank(s2, "cube_t1", PackedStringArray(), {"won": false, "rite": {"growth": 63}})
t.check(s2.tier == 1 and s2.capped() and lost.notice_change == GodNight.NOTICE_LOST_RITE and lost.rite.growth == 63, "loss pays as today")
var f := GodNight.forfeit(s3)  # in_night = cube_t1 (Review Focus 5)
t.check(f.rite.id == "cube_t1" and not f.rite.won and s3.notice == 25, "abandoned in Plan or Fight is a lost rite")
t.check(not RiteBook.has("first_taste") and MissionBook.rite_missions().map(func(m): return m.id) == ["cube_t1"], "the town rite is gone")
t.check(not ProjectSettings.get_global_class_list().any(func(c): return c.class in ["RiteDirector", "FirstTasteDirector", "RiteFlameObjective"]), "its classes are gone")
t.check(_rite_row_labels(prep) == ["RITE", "WIN", "LOSE", "IF WON", "IF LOST"], "Prepare's rite rows, no CHAIN")  # prep: a PrepareScreen set up for s on cube_t1
t.check(ResultsScreen.title_for({"reason": "ripened", "won": true}) == "THE TREE IS CONSUMED", "the win's title")
```
- [ ] **Step 2: Run** `--only=test_cube_rite`, `--only=test_god_rite`. Expected: FAIL.
- [ ] **Step 3: Implement** the row and GodNight changes; Mission's rite win uses `_rules.director.rite_id() != ""` and
  `_hud.rise(director.rite_light(), RITE_RISE)` with `RiteBook.plate_lines()`; delete the chain (key, plate, aim, Person.chained and
  its NoLeave/law readers keep their non-chain behaviour), the CHAIN row, the town rite's files, hints, steps, the behaviour_check scenario,
  the 21 reference rows and the three tests; port the still-meaningful win-plate checks of `test_rite_hud.gd` into `test_cube_rite.gd`.
  Hints/steps for `cube_t1` (verbs only): steps "Shape the maze", "Keep the believers chanting", "Stop the inquisitor"; hint "Raise gate
  stones (1-4), then press Enter. Stop the inquisitor (red) before he lights the Lantern stone."
- [ ] **Step 4: FLOW.** Rewrite `_flow_rite`'s steps 3-6 for the Cube: Awaken -> "THE AWAKENING RITE" with five rows (RITE, WIN, LOSE, IF
  WON, IF LOST; IF LOST exact as today) -> MANIFEST -> past the intro: `in_night == "cube_t1"`, the director in PLAN, `time_left`
  unchanged over 1 s, `_flow_key(KEY_1)` raises gate 1, `_flow_key(KEY_ENTER)` begins, a party within 3 s; win by `director.grow(100.0)`
  (the director's own growth path) -> plate, results "Tier 2: Omen" and the gift; then the capped fixture lost by today's dawn force-end.
  Show fixtures keep their names (`hub-awaken`, `prepare-rite`, `results-rite-*`, `pause-rite`) on SAPLING; the `first_taste-*` shows go.
- [ ] **Step 5: Run** focused: every test file touched, `test_cube_*`, `test_endless_flow`, `test_endless_screens`, `test_hub_status`,
  `test_god_chamber`, `test_clarity_*` (clarity_kit sweeps rite_missions(): the Cube must meet it), `test_mission_hints`,
  `test_mission_steps`, `test_mission_needs`, `test_watchful_bell`, `test_god_draft_switch`. References
  `--only='^(digest|crowd_check|calm|rite|gates|god_)'` OK; the first_taste rows are gone (named in the commit body). FLOW once, alone,
  on a quiet machine: `heavy.sh "cube: FLOW" -- <land.sh's FLOW command>`. Suite. Commit
  `feat: Awaken plays the Cube; The First Taste and Chain of the Forgotten retire`.

Ruling: the Tier 1 rite is named "The Sapling"; its plate, lose line and results copy as in Interfaces (my copy, the user may rename).
Ruling: the stolen gift of the level-10 rite stays the Watchful Bell (§9: "the stolen gift for that rite").
Ruling: the rite pays no believers or Faith and nothing in the save counts the Cube's dead (§6.1) -- `_bank_rite` already pays none.

### Task 11: DEV jump, `--play=cube_t1`, photographs (review)

Spec: §9 ("the DEV tab keeps a way to jump straight into each chamber"), §12 (test files).

**Files:**
- Modify: `src/game/game.gd` (`play_id`, `play_tier`, show list), `src/game/ui/mission_board.gd` only if its rite row needs it.
- Test: `tests/test_cube_rite.gd` (extend), `tests/test_board_test_mode.gd` or the board suite that checks the DEV tab.

**Interfaces:**
- Produces: `Game.play_id("cube_t1", "") == "cube_t1"` (any `RiteBook` id is a play id); `Game.play_tier("cube_t1") == 1`; shows
  `"cube-plan"` and `"cube-fight"`.

- [ ] **Step 1: Write the failing test:**

```gdscript
t.check(Game.play_id("cube_t1", "") == "cube_t1" and Game.play_tier("cube_t1") == 1, "--play opens the chamber at Tier 1")
t.check(Game.file_branch(PackedStringArray(["--play=cube_t1"])) == "play" and Game.play_files(PackedStringArray(["--play=cube_t1"])).save.begins_with("user://test_"), "on test files, never kak_save.cfg")
t.check(_dev_tab_ids(board).has("cube_t1") and _card_title(board, "cube_t1") == "The Sapling (rite)", "the DEV tab jumps into the chamber")
```
- [ ] **Step 2: Run** the touched suites. Expected: FAIL.
- [ ] **Step 3: Implement** `play_id` accepting rite ids; the two shows (Plan with routes after one gate raised; Fight with a party at the
  ring and the stone lit).
- [ ] **Step 4: Run** the touched suites + `test_endless_screens`. Expected: PASS. Suite. Commit `feat: DEV and --play into the Cube; Cube photographs`.

### Task 12: Every god type's proven route; the Cube gate (review)

Spec: §7.4, §12 (mission rules), §13 (numbers tuned with the per-type policies).

**Files:**
- Create: `tools/dev/routes/cube_t1.gd` (policies), `tools/dev/cube_gate.sh`.
- Modify: `tools/dev/behaviour_check.gd` (scenario `cube_t1`, cases `none`/`play`), `tools/dev/refs/references.tsv` (21 rows),
  `tests/test_god_routes.gd` or a new `tests/test_cube_routes.gd` (policy lint).

**Interfaces:**
- Consumes: CubeDirector API (`toggle_gate`, `begin`, `set_open_gate`, `party()`, `believers`, `growth`, `lit()`), GOD_T1 helpers
  (`FILL`, `note_cast`).
- Produces: `cube_t1.gd` (no class_name; preloaded as `CUBE_T1`): `const FILLED := ["ruin", "passage", "veil", "decree", "death",
  "dominion"]`, `static func plan_gates(type: String) -> Array[int]`, `static func act_<type>(bc, ctx: Dictionary) -> String`,
  `static func state(bc, ctx: Dictionary) -> String` (`growth=%d lit=%s party=%d/%d chanting=%d reserve=%d phase=%s`).
- Produces: `cube_gate.sh --type=<type> [--with-none] [--save=<dir>] [--jobs=N] [--from-refs=FILE]` (runs
  `gate.sh cube_t1 --god=<type>:1 --extra='--dev-tree'`) and `cube_gate.sh --judge=<dir>`, last line
  `cube_gate tier=1 pass=K/6 none_lost=K/3 median=S PASS|FAIL` (hunt_gate.sh's shape: a call per type stays under 10 minutes).

- [ ] **Step 1: Scenario.** `--scenario=cube_t1`: loadout `GodTree.keys_for(type, 1)` (refused with `BEHAVIOUR refused` when a key is
  missing), hit-stop off first (as first_taste did), the Might gauge of a level-10 tier-1 god with nothing bought
  (`MightPool.for_god(GodSlot at level 10)`), clock 360. `none`: Begin at every Plan at once, no gate, no cast. `play`: in each Plan raise
  `plan_gates(type)` and Begin; in Fight `act_<type>` every LOOK_FRAMES through `_scripted("cube_t1", ...)`.
- [ ] **Step 2: Policy lint test** (`test_cube_routes`): FILLED has all six; each `act_<type>` casts only `GodTree.keys_for(type, 1)`
  keys (source scan as test_god_routes does); no filler cast (`FILL`) remains; `plan_gates()` is a legal set (`maze.reaches_with`).
- [ ] **Step 3: Write the six policies.** Intended routes (the user's playstyle rule: each type wins with its own powers): ruin -- Smite
  the inquisitor in the maze, Ember the soldiers at the ring; death -- Death Mark the inquisitor early, Raise the fallen against the
  soldiers; veil -- Silent Doom the inquisitor, Blight per the Task 9 rule; passage -- Skylift/Windfall the inquisitor away from the
  stone along the Task 9 rule, keep the open Believer Gate clear (switch it when blocked); decree -- Leaving Is Prohibited on the party in
  a corridor, Breathing Is Prohibited inside it; dominion -- Discord in the party, Mind Whisper the inquisitor off the stone. Every type
  switches the open Believer Gate away from a blocker when it has the Might.
- [ ] **Step 4: Gate.** For each type: `heavy.sh --slots=3 "cube: gate <type>" -- bash tools/dev/cube_gate.sh --type=<type> --save=$T`
  (ruin with `--with-none`), then `cube_gate.sh --judge=$T`. PASS = every type wins >= 2/3, idle <= 45 s, none_lost 3/3; the median is
  printed, never judged (as the god gates, rulings D10). If a type misses: first make its policy work the opposition as a player would;
  then tune at most three rounds in this order -- party soldiers (3,4,4,5 down by one in the last two), `light_seconds` 3 -> 5, reserve
  12 -> 16, `replace_gap` 4 -> 3; never dawn, never growth. Still missing: DONE_WITH_CONCERNS with the numbers.
- [ ] **Step 5: References.** Record `cube_t1_none_1..3` and `cube_t1_<type>_play_1..3` (21 rows, `--scenario=cube_t1 --case=<c>
  --seed=<n> [--god=<type>:1 --dev-tree]`) with `tools/dev/refs_record.sh` into `references.tsv`; `refs_check.sh --only='^cube_t1_'` OK.
  Any first-guess number changed in Step 4 is written into CubeChamber and the rulings doc. Suite. Commit
  `feat: a proven Cube route for every god type; cube_gate.sh`.

Ruling: the gate plays a level-10 god with no Faith upgrades (dawn 6:00, base Might); upgrades only make it easier.
Ruling: `none` presses Begin (a player who does nothing but start); a player who never begins only pauses the rite, which gains nothing.

### Task 13: Frame rate against Aldermere (mechanical; measured, no per-task review)

Spec: §11 (draw calls), §12 ("no worse than Aldermere's on the same machine").

**Files:** Modify `cube_director.gd` (`--bench`: Begin at once, parties keep coming, growth held at 0 so the run never ends),
`docs/KAK_Cube_Awaken_Rulings.md` (numbers).

- [ ] **Step 1:** Quiet, plugged-in machine (check `heavy.sh status`; memory `flow-needs-quiet-machine`). Run
  `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "cube: bench" -- bash tools/dev/land.sh --bench-only --bench=HEAD --pairs="warning:cube_t1"`
  and again with `--extra="--bench-zoomed-out"` (the whole map in view).
- [ ] **Step 2:** PASS when, in both views, the Cube's `avg_fps` >= The Warning's - 1.0 and its `draw_calls` <= The Warning's. On a miss:
  profile first (BenchProf), fix the batching or the marcher cost, bench again. Record both `bench[...]` lines in the rulings doc. Commit
  `perf: the Cube benched against The Warning` (only if code or the doc changed).

Ruling: Aldermere's reference is The Warning's board night, land.sh's first bench pair.

### Task 14: Milestone final review (opus) and one fix wave

Spec: all; Review Focus below.

- [ ] **Step 1:** One opus reviewer reads the spec, this plan, the rulings doc and `git diff origin/feat/staging...HEAD`; checks every §
  against a task, every Review Focus line against its test, no reference moved but the first_taste deletions, no `kak_save.cfg` path.
- [ ] **Step 2:** One fix wave by the implementers of the touched tasks; a sonnet re-review of the fixes.
- [ ] **Step 3:** Re-run: `--only=test_cube_` suites, the suite, `refs_check.sh --only='^(digest|crowd_check|calm|rite|cube_t1_|god_)'`,
  `cube_gate.sh --judge` on fresh saves for any type a fix touched, FLOW alone once if game.gd/mission.gd/hud.gd changed in the wave.
  Collect every `Ruling:` into `docs/KAK_Cube_Awaken_Rulings.md`. Commit `docs: the Cube Awaken rulings and review fixes`.

### Task 15: Play-test launcher (mechanical)

Spec: §8 ("the user sees it in the play test"), §12 (test saves).

- [ ] **Step 1:** Write `C:\Users\dorae\OneDrive\Desktop\KAK Test Builds\Play - The Cube (Tier 1).bat` (CRLF), in the style of
  `Play - Cube Maze spike.bat`:

```bat
@echo off
rem The Cube, Tier 1 chamber (Awaken at god level 10), stand-in art. Branch feat/cube-awaken.
rem Pick a god type: you play its two Tier 1 powers with the Might gauge.
rem PLAN (dawn clock stopped): 1-4 or click raise/lower gate stones (3), B or click picks the open Believer Gate, ENTER/SPACE begins.
rem FIGHT: stop Halcyon's inquisitor before he lights the Lantern stone; grow the Sapling before DAWN.
rem Uses its own test save (user://test_play*), never your kak_save.cfg.
start "" "C:\BURIN_NITRO\Godot\Godot_v4.7.2-stable_win64.exe" --path "C:\BURIN_NITRO\Godot\GIT\vfxProve\.claude\worktrees\lucid-murdock-4d8491" -- --play=cube_t1
```
  (the `--path` is the worktree the build was made in; change it if the plan ran elsewhere).
- [ ] **Step 2:** Double-click it once: the god select shows, a pick opens the Cube's intro then Plan. Tell the user the file name, what to
  look at (readability of walls vs people, Plan feel, party pressure, dawn margin) and that `Play - Cube Maze spike.bat` is superseded
  (remove it only if they say so). Nothing to commit.

---

## Review Focus

1. **A marcher who can never reach his goal** (a knock-back, a lift or a lure left him in a pocket with no path) would stall the party
   and so the whole rite with no way back to Plan: he leaves within `stuck_seconds` + 1 s and the party still ends --
   `test_cube_party._stuck` (Task 7).
2. **A temporary seal of the last route** (Thornwall, a law circle) mid-Fight: marchers wait at it and move again within 1 s of it
   lifting; nothing is refused or stuck -- `test_cube_party._seal` (Task 7), `test_cube_powers` Thornwall case (Task 8).
3. **A hopeless rite** (no believer left, reserve 0): the player must be told plainly and may Abandon; it is lost only at dawn --
   `test_cube_growth._hopeless` (Task 6).
4. **Begin or gate keys while paused, in the intro, or with the Info panel open** must do nothing -- `test_cube_director._layer_ignores`
   (Task 5).
5. **Abandoning or closing the game in Plan or Fight** is a lost rite with today's cost, and the Prepare IF LOST line says so before it
   happens -- `test_cube_rite` forfeit case (Task 10).

## Task order and review

| Task | Depends on | Per-task review |
|---|---|---|
| 1 Pocket cities | -- | sonnet review |
| 2 Chamber + maze data | -- (parallel with 1, 4) | sonnet review |
| 3 CubeCity + batched art | 1, 2 | sonnet review |
| 4 Hold-time and maze hooks | -- (parallel with 1, 2) | sonnet review (shared code) |
| 5 Director: Plan/Fight, gates | 3, 4 | sonnet review |
| 6 Growth + believers | 5 | sonnet review |
| 7 Parties (loop playable) | 6 | sonnet review |
| 8 §7.3 power rules | 7 | sonnet review |
| 9 Tier 1 audit | 8 | sonnet review |
| 10 Awaken wiring + retirement + FLOW | 7 (after 9: shares behaviour_check.gd) | sonnet review |
| 11 DEV / --play / shows | 10 | sonnet review |
| 12 Proof policies + gate + refs | 9, 10 | sonnet review |
| 13 Bench | 7 (run after 12) | none (mechanical) |
| 14 Final review | all | opus, one fix wave, sonnet re-review |
| 15 Launcher | 11, 14 | none (mechanical) |
