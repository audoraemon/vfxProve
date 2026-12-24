# KAK Crusade War 4 (round 1): The Great Host - Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to
> implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax. Process: `.claude/skills/kak-milestone/SKILL.md` (sonnet
> implementers through `implementer.md`, no full code here, touched references per task, everything else at landing; opus final review).

**Goal:** Halcyon fields 600 to 1000 soldiers and our militia up to 250 at today's frame rate. About 220 of them are full fighters and the rest
are light rank soldiers that look the same, step up without a pop and are reached by every power. Both armies see a lasting ground hazard, halt at
its lip, go round it or bridge it. The ram, the catapult and the tower move their parts while their crews work them. The Deploy panel and its
Faith shop are gone: our captains choose the position and the works from what Halcyon brings, and the troops build them in view.

**Architecture:** `CrusadeMuster` gives the full sizes plus a fixed fighter structure. That structure is CW3's muster at the FRONT sizes. Each
squad's surplus becomes a `WarRanks` store: pure packed arrays that continue the squad's files backwards. A `WarRankLayer` (one Node2D per
ranked squad) draws the store from the same atlas cells as `Person`. `EnemyField` gains rank hosts: every area query first wakes the ranks
inside its area into pooled Persons (`WarHost`). The war's own scans use non-waking twins. `WarHazards` (war field only) polls `fx_lasting`
nodes' `hazard_area()`, marks the `WalkGrid` and halts or reroutes blocks and engines. A `WarBridge` closes a gap when no way round exists.
`WarRig` (pure) drives engine parts cut from today's sheets by `cut_engine_parts.py`. `WarCaptains` (pure) is the captains' fixed table, and
`WarWorksSite` builds the works during the opening 20 s.

**Tech Stack:** Godot 4.7.2 (Forward+), GDScript. Tests are `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check`,
`t.near`), registered in `tests/run_all.gd` `SUITES`. Director tests build the headless War Field with `tests/test_crusade_director.gd`
`_world(...)`. Power tests cast through `Rules.cast` as `tests/test_crusade_powers.gd` does. Python 3 + PIL for the parts tool.

**Spec:** `docs/superpowers/specs/2026-12-21-kak-crusade-war-4-design.md` (§ numbers below are its own). Where the spec says "my call", the
value is fixed. Where it says "left to the builder" (§10), this plan decides; the decisions are listed under "Rulings this plan makes".

## Global Constraints

- **Worktrees.** The main worktree is `C:\BURIN_NITRO\Godot\GIT\vfxProve-crusade` on branch `feat/crusade-war-4`, from feat/staging
  `5261bfdf`. Each lane runs in its own worktree cut from this branch after Task T0 (`git worktree add ../vfxProve-cw4-<lane> -b
  feat/cw4-<lane>`). The controller merges the lanes in the order of "Parallel lanes".
- **Never push.** Never push feat/Develop-Main by hand. Landing is not part of this plan: it goes through `kak-tools/stage.sh` onto
  feat/staging, and `promote.sh` moves Develop-Main.
- `tests/zz_one.gd.uid` is not ours. The tracked `docs/superpowers/specs/assets/cube-maze/*.import` files are never deleted.
- **Commands.** `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`.
  - Import after a new `class_name`, a new test file, or in a fresh worktree:
    `timeout 900 $G --headless --editor --path . --import >/dev/null 2>&1`, run twice.
  - Focused test: `$G --headless --path . -s res://tests/run_part.gd -- --only=<stem>`. Expect `failures=0`.
  - Full suite and full references: on GitHub, started by the controller from the committed tree, never on the laptop.
    decree_cage and chamber_life flake under load: re-run that part alone before calling it a failure.
- **Heavy runs (gate, bench, full refs).**
  - First claim a seat: `cd /c/BURIN_NITRO/Godot/GIT/kak-tools && bash seat.sh claim crusade "<what>"`.
  - Then run `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh --slots=3 "<label>" -- <cmd>`.
  - Release the seat afterwards.
  - Never stop a process you did not launch.
- **References.**
  - `NONCRUSADE` is the regex `^(digest|crowd_check|warning_none_1|lamb_play_1|capital_.*_1)$`.
  - `RUIN_TOWN` is the regex `^(expel_inquisitor_ruin_play_[123]|face_halcyon_ruin_play_[123])$`. These are the town rows that cast tier 3-5
    Ruin.
  - Every hook a lane adds has a neutral default: no rank host, no hazard registry and no parts outside the War Field. So no non-crusade row
    ever moves.
  - **Every `crusade_*` row moves** in this milestone. They are re-recorded once, in Task Z2, never per task.
  - Each task checks `NONCRUSADE`, plus `RUIN_TOWN` when its task says so. Each battle-changing task also prints the crusade smoke.
- **Crusade smoke** (not judged; printed in the report). Run
  `timeout 600 $G --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- --scenario=crusade --case=play
  --god=<t>:1 --seed=1` for ruin and dominion, then the same with `--case=none --seed=1`. Report the outcome, time and idle of each.
- **Halcyon's numbers.**
  - Only §5.1 changes the sizes, and the shares stay.
  - The H rows' stats and the fixed morale blows never change.
  - Task Z1 may tune only the knobs it names: THEIRS_BREAK, OURS_BREAK, CAST_CAP and the pacing knobs.
  - No god power's own numbers change (spec §3 non-goal).
- **Mission rules** (memory `kak-mission-design-lessons`):
  - waits are at most 60 s and idle at most 45 s;
  - doing nothing loses at every level;
  - no luck: no RNG anywhere in the war sim, and the same muster gives the same battle;
  - no hidden losses: every captains' choice, halt, detour and bridge is told by a banner or a countdown tag;
  - win checks run before loss checks.
- Text never names a power (`MissionVerbs` lint).
- Scripted and windowed runs use `user://test_*` files only, never `kak_save.cfg` or `kak_settings.cfg`.
- **Sound.** No march drum, no march loop and no rolling loop. Use existing one-shot `Sfx.CATALOG` cues only. Sonniss sounds never enter the
  repo.
- **Frame budget** (§9; judged in A1 headless and in Z2 windowed): see "Bench budgets". Profile first (`--bench-prof`). Cut per-rank cost
  before counts. Never cut the sizes.
- **Art.** The art lane (controller) runs beside the code. Code never waits for art: engines fall back to today's sheets, crew moves fall back
  to `work`, and props are code-drawn. Task C3 imports the art.
- **Commits and rulings.** Commits end with a blank line, then `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Every `Ruling:`
  line goes into `docs/KAK_Crusade_War_Rulings.md` under a "Crusade War 4" heading. That covers this plan's rulings and any made while
  building.
- Every test build for the user gets a `Play - <what>.bat` in `the KAK Test Builds folder on the user's desktop` (Task Z2).

## Review Focus

These are the inputs the spec implies that no feature test would hit by itself. Each has its test in the owning task.

1. **Every power on ranks:** each power key of all six trees (Veil included) cast on a ranked block hits it as it hits an all-fighter twin:
   dead, down, lifted, frozen, held, burning, sick, whispered and compelled counts equal within max(1, 10%). The woken are in the same
   query's result. Voice of God's whole-field wave compels ranks without waking them. With no rank host, every EnemyField query equals
   today's. *Task A3 (`test_war_ranks_powers`).*
2. **The hand-over never pops or slides:** a woken figure's first drawn cell and ground position equal the rank's last ones (cell equal,
   position within 0.01). This holds in a formed line, mid-wheel, in a column on a road bend, for a STEPPING or FLEEING rank, when the wake
   pool is dry, and when a knocked figure walks back and sleeps. A woken figure's stats checksum equals a spawned one's. *Tasks A2, A3
   (`test_war_step_up`, `test_war_wake`).*
3. **The whole host counts:**
   - HUD strip, war bar, `living()`, morale, outcome and Results read fighters + ranks + columns on the road + the gate reserve. The count
     is conserved every second.
   - A squad with no fighters but living ranks is not gone.
   - A reserve column whose block is gone re-targets.
   - One cast's deaths never take more than CAST_CAP spirit. *Tasks A2, A4.*
4. **Hazards at the edges of the rule:**
   - A pit opened under a block: those inside fall, nobody walks in after.
   - A pit on the only ford: the bridge.
   - An engine mid-road at the lip.
   - The pit closes mid-build.
   - The bridge is wrecked by a power, or its crew is killed.
   - Fire is waited out or gone round.
   - A ranked block's ranks never stand inside.
   - Town missions unchanged (`RUIN_TOWN`). *Tasks B1-B3, I1.*
5. **Captains and removal:**
   - Every commander × level 1-7 × Aldermere/Capital × host size gives one deterministic, valid choice within the spots.
   - Old saves with `deploy_last` / `in_night_works` load and never spend Faith.
   - A work unfinished at Halcyon's arrival stays weaker.
   - Oil is lit by an arrow only with the host on it. *Tasks D1-D3.*

## Numbers

Every value is a starting value. Tune only where its task says. The Home column names where each constant lives.

| Constant | Default | Home |
|---|---|---|
| `HALCYON_BASE`, `HALCYON_PER_LEVEL`, `HALCYON_MAX`, `CAPITAL_EXTRA` | 600, 67, 1000, 200 (spec, fixed) | `CrusadeMuster` |
| `LEVY`, `HOST_MIN`, `HOST_MAX` | 0.6, 8, 250 (spec, fixed) | `CrusadeMuster` |
| `FRONT_THEIRS`, `FRONT_OURS`, `FIGHTER_BUDGET` | 150, 50, 220 | `CrusadeMuster` |
| `FALLEN_PER_BELIEVER` | 5 (spec, fixed; replaces `FALLEN_COST`) | `Conquest` |
| `STEP_TIME` | 0.7 s | `WarRanks` |
| `WAKE_POOL`, `SLEEP_AFTER`, `QUIET_FOE_R`, `CONTACT_WAKE_R`, `CONTACT_WAKES_PER_LOOK` | 192, 3.0 s, 3.0, 1.5, 6 | `WarHost` |
| `THEIRS_BREAK`, `OURS_BREAK` | 0.35, 0.6 (tune in Z1) | `WarMorale` |
| `CAST_CAP`, `GOD_KILL_CAP` | 15, 5 spirit per cast (tune in Z1) | `WarMorale` |
| `ENTRY_X` | -44.0 | `WarField` |
| `CAMP_RANKS`, `RESERVE_AT`, `RESERVE_EVERY`, `COLUMN_GAP` | 3 rows, 20 s, 10 s, 3.0 | `CrusadeDirector` (lane A) |
| `HALT_GAP`, `HALT_LOOK`, `HAZARD_MARGIN`, `HAZARD_DEAR`, `DETOUR_MAX` | 1.0, 2.0 s, 0.5, 8.0, 2.5 | `WarHazards` |
| `BRIDGE_SECONDS` | 12 s (spec) | `WarBridge` |
| `BRIDGE_CREW`, `CARRY_PACE`, `BRIDGE_HP`, `BRIDGE_RETRY`, `BRIDGE_W` | 4, 0.8, 3, 10 s, 2.0 | `WarBridge` |
| `WIND_UP`, `SWING_BACK`, `STRIKE`, `SETTLE`, `JOLT_PX` | 0.8 s, 28°, 0.12 s, 0.4 s, 1 | `WarRig` |
| `RATCHET_STEPS`, `STEP_MOVE`, `SLAM`, `SLAM_OVER`, `HOP_PX`, `HOP_T`, `CHOCK_T` | 6, 0.08 s, 0.15 s, 4°, 2, 0.12 s, 0.5 s | `WarRig` |
| `SWAY_DEG`, `SWAY_PER_U`, `RAMP_DROP` | 1.2°, 0.9, 0.6 s (spec) | `WarRig` |
| `WORKS_PER_HOST`, `WORKS_MAX` | 60, 4 | `WarCaptains` |
| `BUILD_WINDOW` | 20 s (spec) | `WarWorksSite` |
| `BUILD_SECONDS`, `ARRIVE_STOP`, `OIL_CROWD`, `FIRE_FLIGHT` | stakes 12 / oil 6 / barricade 16 s; 4.0; 3; 1.6 s | `WarWorksSite` |
| `BASE_MEDIAN`, `MEDIAN_DRIFT` | 184, 37 (20%, spec §5.4) | `crusade_gate.sh` |

## Where the spec and the code differ (read before your task)

- **Muster** (`crusade_muster.gd`). Today our host is `round(believers / 5)`, Halcyon is `ODDS 3 × host`, and `FIGURES_CAP 200` couples
  them. All three go (A1). `make()` keeps its signature; `c` and `h` become the full sizes, and `c_front` / `h_front` are new.
- **Bench and harness musters.** `--muster=capital` builds the Capital host from half its people: `mission.gd:1338` (bench) and
  `behaviour_check.gd:647`. A1 sets the bench to `believers = Conquest.population("capital")`, which gives H 250, the worst case. A1 sets
  behaviour_check to the campaign's crusade believers, `population × CRUSADE_PERCENT / 100`, which gives H 230.
- **Fallen cost.** `Conquest.FALLEN_COST = 1` per fallen (`conquest.gd:25`, `fallen_cost` :208-219). It is shown at `hub_status.gd:165`,
  `prepare_screen.gd:690`, `world_map.gd:628`, `crusade_deploy.gd:106` and `test_crusade_deploy_ui.gd:60`. The last two are deleted by D1;
  A2 owns the rest.
- **How EnemyField queries iterate.** `in_rect` / `in_rects` iterate `_enemies` directly; the other queries go through `alive()`. The wake
  goes into every public query (A3).
- **War scans that must not wake ranks:** `war_squad.gd:426`, `war_squad.gd:522`, `person.gd:2840` and `crusade_director.gd:2802`. The
  oil burn at :2802 *does* wake, on purpose.
- **Powers that scan `field.alive()` as an area:** mirrorfold_passage, pilgrim_road, anathema, heaven_splitter, voice_of_god, madness_manager,
  plague_manager, trail_fire, fold_ward and `ground_fire.gd:99`. `visitors.gd:676` is not a power and stays as it is.
- **Crowd and Decree reach.** `Crowd._react` (fright) loops citizens and soldiers. Decree laws reach the field through `step_law` →
  `_field.in_rect`.
- **Squad counts.** `WarSquad.alive()` / `living()` count Persons, and the director uses `alive() == 0` as "gone". A2 audits every
  director call: counts and gone-checks move to `alive_count()`, while Person picks keep `alive()`.
- **Deploy timing.** CW3 laid the works before the battle clock (the panel). CW4 builds them on the clock, from 0 to 20 s.
- **Wall archers.** The wall walk has 16 + 16 slots (`WarWallWalk.slots()`). CW3's wall archers were the archer share of a small host. CW4
  perches `min(archers, 32)` and keeps the rest as a reserve.
- **One ford a night** (`WarField.FORDS` picks one). A pit on it closes the stream: there is no way round, so it needs a bridge.
- **Engines' existing road holds:** the ram's `obstacle` Callable, the catapult's `_obstacle_step` and the tower's hold. B2 extends each.
- **People atlas rows.** The row is the ANIMS index × 4 + facing. New anims (push, haul, load) are appended at the end only.
- **Fire-arrow reach.** The ford's oil pots lie about 48 units from the wall, far past archer reach. Fire arrows therefore fly the whole
  field (ruling CW4-P8).
- `--bench-works` calls `apply_deploy` (`mission.gd:316`). D3 replaces it with `bench_works()`.
- **Gate medians.** The gate's base median is `BASE_MEDIAN=177` with a drift of ±15. The spec asks for 184 ± 20% (Z1).
- **Reference rows.** There are 136 `crusade_*` rows. pos_ford/pos_hill (14), pos_*_noneworks (3) and wall_lv2/3 (14) go with their flags
  (D1 removes those rows). The 105 rows left drop `--deploy` / `--works` from their args. Z2 re-records them and adds cap (7) and haz (2):
  114 rows in all.

## Parallel lanes

| Lane | Worktree / branch | Tasks (serial inside the lane) | Needs | Merge order |
|---|---|---|---|---|
| 0 groundwork | `vfxProve-crusade` / `feat/crusade-war-4` | T0 | none | first |
| D captains | `../vfxProve-cw4-captains` / `feat/cw4-captains` | D1, D2, D3 | T0 | 1 |
| A great host | `../vfxProve-cw4-host` / `feat/cw4-host` | A1 (perf proof), A2, A3, A4 | T0 | 2 |
| B hazards | `../vfxProve-cw4-hazards` / `feat/cw4-hazards` | B1, B2, B3 | T0 | 3 (rebase on A first) |
| C engines | `../vfxProve-cw4-engines` / `feat/cw4-engines` | C1, C2 | T0 | 4 |
| E art (controller) | art archive + repo paths | E | none | feeds C3 |
| closing | `feat/crusade-war-4` | I1 (merge), C3 (art import), Z1 (gate), Z2 (bench, refs, launchers) | all | last |

- **Lane order.** All four code lanes start together after T0. A1 runs first in its lane and is the go/no-go: if its performance proof
  fails, the controller stops lane A and decides before A2. B, C and D go on regardless.
- **Merge order.** D goes first: it touches the most files and the least logic. A is the core. B and C rebase on it.

**How lanes avoid clashing in `crusade_director.gd` (3329 lines).**
- T0 adds fenced lane sections and three seam calls (`_lanes_begin`, `_lanes_step`, `_lanes_report`).
- A lane writes new logic only in its own section, in its own new files, and in the functions it owns:
  - **A:** `_squad` (→ `_dress_figure`), `_spawn_halcyon`, `_spawn_ours`, `_spawn_wall_archers`, `living`, `strip_rows`, `war_bar`,
    `_on_killed`, `_count_fled`, `_stone_hurts`, `bench`, `bench_focus`.
  - **B:** the route / waypoint readers of `_routes` and `_arrive_tools`' holds.
  - **C:** `_make_ram`, `_make_tower`, `_make_catapult`, `_fresh_crew`.
  - **D:** the deploy block (`_deploy` … `_lay_works`, `_crest_edge`, `_cut_halcyon`, `_work_effects`, `_burn_oil`) and `report()`'s deploy
    key.
- A line needed anywhere else goes in the lane's report for the controller, who merges it by hand.

**Other shared files** (keep hunks small; the controller merges them by hand):

| File | Lane(s) and what |
|---|---|
| `war_squad.gd` | A: members, ranks, `adopt`, `alive_count`, `snap`, `reslot`, the two scans; B: `_advance`, route, `hazard_check` |
| `person.gd` | A: `sprite_src`/`sprite_dst` and the :2840 twin; C: the anim fallback; B: re-path on a grid version, only if needed |
| `people_art.gd` | C |
| `enemy_field.gd`, `crowd.gd` | A |
| `walk_grid.gd` | B |
| `war_works.gd`, `war_deploy.gd` | D |
| `war_wall_walk.gd` | A (`STAIRS`, `RESERVE`) |
| `mission.gd` | A1: bench muster; D1: removal; D3: `bench_works` |
| `behaviour_check.gd` | A1: Capital believers; D1: flags; Z1: cases |
| `crusade_info.gd`, `mission_info.gd` | A4: counts; B3: the bridge; D2: the captains |
| `war_sound.gd` | B3, C2, D3: append-only |
| `tests/run_all.gd` | every lane: append |

---

### Task T0: Workspace, headless baseline and the director's lane seams (no review)

Spec: §9 (baseline).

**Files:**
- Create: `.superpowers/sdd/2026-12-21-cw4/implementer.md`.
  - Copy it from `.superpowers/sdd/2026-12-18-cw3/implementer.md`.
  - Change the paths, the branch names and the lane worktrees.
  - Art: "code never waits; fallbacks as your task says".
  - Shared files: the table above.
- Create: `.superpowers/sdd/2026-12-21-cw4/bench_headless.sh`.
  - Runs `$G --headless --path . --audio-driver Dummy --scene res://scenes/mission.tscn -- --mission=crusade --bench --bench-prof --board
    --bench-after=100` for the dev muster and with `--muster=capital --crusade-level=7`.
  - Three runs each. Prints the medians of avg ms and slowest 1% ms, plus the bench-prof `people`, `war_squads`, `paths`, `war_ranks`,
    `wake` lines and the counters.
  - The first argument is a label; the script writes `bench-headless-<label>.txt`.
- Create: `.superpowers/sdd/2026-12-21-cw4/bench.sh`, a copy of CW3's `bench13.sh` with the same three rows.
- Modify: `src/game/mission/crusade_director.gd`. Seams only; nothing moves.

**Interfaces (produces; all no-ops until a lane fills them):**
- `func _lanes_begin() -> void`.
  - Called once at the end of `_begin`, after `_wire_orders()`.
  - Calls `_host_begin()`, `_hazards_begin()`, `_works_begin()`, `_engines_begin()`.
- `func _lanes_step(delta: float) -> void`.
  - Called each battle step, right after the squads' step (where `BenchProf.add(&"war_squads", ...)` is, :1795) and before the win/loss
    checks.
  - Calls `_host_step`, `_hazards_step`, `_works_step`, `_engines_step`.
- `func _lanes_report(out: Dictionary) -> void`.
  - Called at the end of `report()`.
  - Calls `_host_report`, `_hazards_report`, `_works_report`.
- At the end of the file, four fenced sections hold the stubs: `# === CW4 lane A: the Great Host ===`, `... lane B: hazards ===`,
  `... lane C: engines ===` and `... lane D: the captains ===`.

- [ ] **Step 1: Baseline.**
  - Check the machine is quiet: no other Godot (`tasklist | grep -i godot`) and on mains power (BatteryStatus).
  - Run `bash .superpowers/sdd/2026-12-21-cw4/bench_headless.sh before` through the lock. It writes the dev muster (156 figures) and the
    Capital lv7 (CW3: 50 v 150) to `bench-headless-before.txt`.
- [ ] **Step 2: Seams.** Run `test_crusade_director` and `test_crusade_tools`: `failures=0`. Run refs
  `^crusade_(day|night)_(ruin_play|none)_1$`: `bad=0` (nothing moves).
- [ ] **Step 3: Commit.** `chore: Crusade War 4 workspace, headless baseline and the director's lane seams`. Then cut the four lane
  worktrees and import in each one.

---

### Task A1: Great Host sizes, the rank store, ranks that march, and the performance proof (review)

Spec: §5.1, §5.2 (store, drawing), §9 (headless budget). This task is the go/no-go for the whole approach.

**Files:**
- Create:
  - `src/game/war/war_ranks.gd`
  - `src/game/war/war_rank_layer.gd`
  - `tests/test_war_ranks.gd`
  - `tests/test_crusade_host_sizes.gd`
- Modify:
  - `src/game/war/crusade_muster.gd`
  - `src/game/war/war_formation.gd`
  - `src/game/war/war_squad.gd`
  - `src/game/war/war_battalion.gd`
  - `src/game/crowd/person.gd`: a pure refactor of `_draw_sprite`.
  - `src/game/mission/crusade_director.gd`: the lane A functions. Squads get their ranks; counts read `alive_count`.
  - `src/game/mission.gd` and `tools/dev/behaviour_check.gd`: the Capital believers.
  - `src/core/bench_prof.gd`: new keys.
  - `tests/test_crusade_muster.gd`: new expected sizes.

**Interfaces (produces):**
- **`CrusadeMuster`.**
  - Constants: the Numbers table plus `FIGHTER_BUDGET`. Remove `BELIEVERS_PER_SOLDIER`, `ODDS`, `FIGURES_CAP` and `crusade_for`; callers
    move to `halcyon_size`.
  - `static func halcyon_size(level: int, town: String) -> int` = `mini(600 + 67 × (level − 1) + (200 if town == "capital" else 0), 1000)`.
  - `static func host_for(believers: int) -> int` = `clampi(roundi(0.6 × believers), HOST_MIN, HOST_MAX)`.
  - `var c_front := mini(c, FRONT_THEIRS)` and `var h_front := mini(h, FRONT_OURS)`.
  - `squads(side)` keeps its shape. The fighter squads come from today's `_count` / `_carve_tools` / `_split` on `c_front` / `h_front`.
    Each squad Dictionary gains `"ranks": int`.
  - **Ranked units:** H1 (line, hold, vanguard, flank; never the guard), H2, H3, H4 (ruling CW4-P2), H5, F1, F3 and unnamed F4.
  - A unit's ranks = its full count (today's shares on `c` / `h`) − its front count. They are shared across the unit's squads in proportion
    to squad size (largest remainder; ties by squad index).
  - **Always fighters, with no ranks:** H6, H7, H8 crews, H9, H10, the guard, F5 and the named.
  - `func archers_wall() -> int` = `mini(F2_full, WarWallWalk.slots().size())`; all of them are fighters.
  - `func archers_reserve() -> int` is the rest.
  - `veterans_front = mini(veterans, h_front / 3)`, named first; the other veterans are F4 ranks.
  - `func fighters_planned() -> int` covers both sides.
  - Test hook: `static var front_override := -1`. When ≥ 0, it replaces both FRONT sizes; `INF` means everyone is a fighter.
- **`WarFormation.depth_slots(unit: String, shape: int, front_n: int, extra: int, block: bool) -> Array[Vector2]`.** Extra slot `j` stands at
  file `j % files`, row `rows_front + j / files`. It uses the front template's gaps and `stagger`.
- **`class_name WarRanks extends RefCounted`** (pure; packed arrays; no allocation per frame).
  - `enum State { IN_RANK, STEPPING, DEAD, FLEEING, KNEEL, HOLD, GATHER, GONE }`.
  - Fields: `unit`, `side`, `design`, `files`, `slot: PackedInt32Array`, `local: PackedVector2Array`, `pos: PackedVector2Array`,
    `hp: PackedFloat32Array`, `phase: PackedFloat32Array`, `state: PackedByteArray`, `until: PackedFloat32Array`.
  - Methods:
    - `setup(unit, side, design, first_slot, n, files, hp0)`
    - `count_alive() -> int`
    - `file_of(i) -> int`, `row_of(i) -> int`
    - `front_of_file(f) -> int`: the first living IN_RANK; -1 if none
    - `bounds() -> Rect2`: the world AABB of the living, kept at each recompute
    - `in_rect(r) -> PackedInt32Array`, `in_radius(at, r) -> PackedInt32Array`, `nearest(at, reach) -> int`
- **`class_name WarRankLayer extends Node2D`** (one per ranked squad).
  - `func setup(sq: WarSquad, ranks: WarRanks, design: String, tint: Color) -> void`; `func mark_dirty() -> void`.
  - A child of the y-sorted parent of the squad's Persons. `material = WarPalette.material()`.
  - Counter `drawn_last: int`: the commands drawn in the last `_draw`.
- **`Person`** (pure refactor; `drawn_src` / `drawn_dst` unchanged):
  - `static func sprite_src(design: String, anim: int, facing: int, frame: int) -> Rect2`
  - `static func sprite_dst(design: String, screen_foot: Vector2) -> Rect2`
  - `_draw_sprite` uses both.
- **`WarSquad`.**
  - `var ranks: WarRanks = null` (null = CW3) and `var rank_layer: WarRankLayer = null`.
  - `func front_count() -> int`, `func alive_count() -> int` (= `living()` + living ranks), `func rank_world(i: int) -> Vector2`,
    `func ranks_bounds() -> Rect2`.
  - `snap`, `reslot` and the wheel update the ranks' locals.
- **`WarBattalion.trail_point(back: float) -> Vector2`:** the public `_on_trail`.
- **BenchProf:** time `war_ranks` (store updates + layer recording); counters `fighters` and `ranks`.

**Algorithm (the tests do not fix it):**
- **Positions in a formed LINE.** A rank's world position is `lead + rotate(local, facing)`. The layer node follows the lead every frame, so
  a rigid march costs nothing. Locals are recomputed only on reslot, on a wheel of 1° or more, or on a step.
- **Positions in a COLUMN on the road.** Row r's centre is `trail_point(back_r)`, with the files spread along the trail's normal. They are
  recomputed at the layer's redraw by one incremental walk down the trail per layer. Rows go in order; never search from the head for each
  row.
- **Redraw.** `queue_redraw` happens only when:
  - the clip frame changes (walk 8 fps, idle 4 fps, run 12 fps). Layers are staggered by `index % 4` so they do not all record on one frame;
  - `mark_dirty()` is called;
  - the block is in COLUMN on a bend, every frame while any row is more than 0.05 off the rigid prediction.
- **Drawing.** Commands go back to front by screen y: one `draw_texture_rect_region(atlas, sprite_dst, sprite_src, tint)` per living rank.
  The frame is `floor((walk_clock + phase) × fps) % frames`, the same clock Persons get from `set_walk_phase(WarFormation.stagger(...))`.
- **Y-sort key.** The node position's y is the screen y of the rank row nearest the fighters, moved 1 px toward the fighters' side. Fighters
  in front of the ranks then draw over them. In a COLUMN the key is the head row's screen y. Captures check this.

- [ ] **Step 1: Write the failing tests.**
  - `test_crusade_host_sizes.gd`:
    - `halcyon_size(1..9, "aldermere")` = 600, 667, 734, 801, 868, 935, 1000, 1000, 1000.
    - `halcyon_size(1..5, "capital")` = 800, 867, 934, 1000, 1000.
    - `host_for`: 198 → 119, 384 → 230, 427 → 250, 5 → 8, 0 → 8.
    - The dev muster (aldermere, 198, lv1) gives c 600 and h 119.
    - For every level 1-7 × believers {198 aldermere, 384 capital, 427 capital} × veterans {0, cap}:
      - per side, fighters + ranks + reserve = `c` / `h`;
      - `fighters_planned() <= FIGHTER_BUDGET`, and Halcyon's fighters ≤ FRONT_THEIRS;
      - always-fighter units have 0 ranks;
      - every unit's full count is within ±1 of today's share × size;
      - `archers_wall() <= 32`.
  - `test_war_ranks.gd`:
    - `depth_slots` continue the files (file `j % files`, rows behind, same gaps), and no extra slot equals a front slot.
    - In LINE, world positions equal the template slots' for 4 facings.
    - A battalion stepped 20 s along `WarField.road()`: every rank row's centre is within 0.3 of the trail, and rows keep their gap ±0.1.
    - `in_rect`, `in_radius`, `nearest` and `bounds` equal brute force over 500 positions from a fixed seed.
    - `Person.sprite_src` / `sprite_dst` equal a Person's `drawn_src` / `drawn_dst` for the 15 WarUnits designs × walk and idle × 4 facings.
    - A standing block's layer re-records at most once every 4 frames and draws exactly `count_alive()` commands (`drawn_last`).
  - In `test_crusade_director` (new `_great_host_counts`): with the dev muster headless, `living()` gives 600 / 119 at 0 s, and the sums of
    `strip_rows` equal it.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
  - In this task the reserve archers stand as a rank-only host at `WarWallWalk.RESERVE`, behind the gate.
  - Waves keep CW3's starts; their ranks extend west.
  - There are no deaths, wakes or columns from the west yet.
- [ ] **Step 4: Run** the two new tests plus `test_war_squad`, `test_war_battalion`, `test_war_formation`, `test_crusade_director`,
  `test_crusade_muster`, `test_crusade_levels`, `test_war_figures` and `test_war_wall_walk`. Expect `failures=0`.
- [ ] **Step 5: Performance proof (judged, through the lock, quiet machine).**
  - Run `bash .superpowers/sdd/2026-12-21-cw4/bench_headless.sh a1` → `bench-headless-a1.txt`.
  - The Capital lv7 is now 1000 v 250 with ranks. Compared with `before`'s Capital row:
    - the median avg must be ≤ before + 3.0 ms;
    - the bench-prof war logic (`people + war_squads + war_ranks + paths`) must be ≤ before + 3.0 ms.
  - The slowest 1% is reported. If it exceeds before + 8 ms, stop.
  - The dev muster (600 v 119) is judged the same way against its own `before`.
  - **If this fails, stop and report** with the bench-prof lines. Cut per-rank cost first; FRONT_* come next; never the sizes. The controller
    decides.
  - Early windowed read (not judged; only on a quiet machine, otherwise say so): one DAY run of `bench.sh`'s Capital row. Report avg, 1% low
    and draws against CW3's 7.73 ms / 54.2 fps / 387.
- [ ] **Step 6: Captures, references, suite, commit.**
  - Captures: `behaviour_check --scenario=crusade --case=none --shots-at=30,100 --out=<dir>` for the dev muster and with
    `--muster=capital --crusade-level=7`; DAY and NIGHT; zoom 1 and far. Look at them for:
    - ranks behind fighters with no gaps or doubles;
    - fighters drawn over the ranks behind them;
    - columns on the road.
  - Refs: `NONCRUSADE` `bad=0`. Print the smoke. Run the suite.
  - Commit `feat: the Great Host: 600-1000 of Halcyon and up to 250 of ours, ranks behind the fighters, drawn in one batch per block`.

### Task A2: Stepping up, rank-own hurts, the fallen, morale by share, town losses (review)

Spec: §5.2 (stepping up; bolts and arrows), §5.1 (town losses), §5.4. Needs A1.

**Files:**
- Create: `tests/test_war_step_up.gd`.
- Modify:
  - `war_squad.gd`, `war_ranks.gd`, `war_rank_layer.gd`
  - `crusade_director.gd`: the lane A functions, plus the `alive()` → `alive_count()` audit (calls at :901, :954, :1053, :1214, :1241,
    :1286, :1332, :1344, :1908, :1924, :1930, :1942, :1945, :1989, :2130, :2333, :2527, :3102, :3170, :3244, :3259)
  - `src/game/war/war_morale.gd`
  - `src/game/crowd/remains.gd`
  - `src/game/god/conquest.gd`, `hub_status.gd:165`, `prepare_screen.gd:690`, `world_map.gd:628`
  - `tests/test_war_morale.gd`, and the conquest test that covers `fallen_cost`

**Interfaces (produces):**
- **`CrusadeDirector._dress_figure(sq: WarSquad, p: Person, unit: String, side: int) -> void`** (lane A). It does exactly what `_squad` does
  per figure today:
  - `_fig` and the shot layer, plate, deathless, sanctum, aura, `blow_cut`, bolts, mounted;
  - our militia blow, kill ledger and prefer;
  - passive, `hold_line`, `loose`, `rout_to`.
  - `_squad` calls it.
- **`CrusadeDirector.wake_rank(sq: WarSquad, i: int, why: int) -> Person`.**
  - `why` is `STEP_UP`, `POWER` or `CONTACT`.
  - In A2 it makes a new Person. A3 swaps in the pool behind the same signature.
  - It places the Person at `rank_world(i)` with the rank's facing, sets `set_walk_phase` from the rank's phase and copies the rank's hp.
    Then it calls `_dress_figure` and `adopt`.
- **`WarSquad.adopt(p: Person, slot: int, phase: float) -> void`.**
- **`WarSquad.step_up(hole_slot: int) -> Person`.**
  - When a fighter dies or leaves, CW3's file-major dress has already moved the rear fighter forward. The hole is the back-most fighter
    slot of that file.
  - It takes `ranks.front_of_file(f)`, else the nearest living IN_RANK of the nearest file.
  - It calls `wake_rank(..., STEP_UP)`, then `ranks.settle_file(f)`.
- **`WarRanks`:**
  - `take(i) -> Dictionary` (`{pos, phase, hp, facing, slot}`; marks GONE)
  - `settle_file(f)`: the rows behind move forward one gap, STEPPING for `STEP_TIME` with the walk clip
  - `hurt(i, amount) -> bool`: true when it died
  - `died` counter
- **Rank-own hurts.**
  - **Shots.** A ranged fighter (`fight_reach > 1`) whose scan finds no fighter foe in reach calls
    `_d.rank_target(side, at, reach) -> Dictionary`. The result is `{sq, i}` (the other side's nearest living rank in reach) or empty.
    The fighter shoots it with the same timing and shot visuals as at a fighter. The hit calls `ranks.hurt(i, blow)`.
  - **Stones.** `_stone_hurts(at, r, hurt)` also hurts ranks within r.
  - **A rank death.** It records a value-only remain with `Remains.add_value(pos, design, facing, soldier, kind)` (body null), then calls
    `_on_rank_killed(sq, i, kind)`. Morale and our kill ledger count it exactly as `_on_killed` counts a fighter.
- **`WarMorale`.**
  - THEIRS_BREAK 0.35 and OURS_BREAK 0.6. `setup(host, crusade)` takes the full sizes.
  - `const CAST_CAP := 15.0` and `const GOD_KILL_CAP := 5.0`.
  - `func cast_began(cast_no: int)` resets the per-cast tallies. The director calls it from `cast_begin`. While a cast's deaths have taken
    CAST_CAP, its further deaths take nothing; its god-kill gift stops at GOD_KILL_CAP.
  - `fled` stays half a death.
- **`Conquest`.** `const FALLEN_PER_BELIEVER := 5`; `fallen_cost(...)` = `ceili(fallen / 5.0)`. Every display line uses it.

- [ ] **Step 1: Write the failing tests** (`test_war_step_up.gd`, headless dev muster plus a small rig).
  - A front fighter killed: the same file's rank wakes within one LOOK at its exact position (within 0.01) with the same cell (`drawn_src`
    equals the rank's last src). The rows behind settle one gap over `STEP_TIME` with the walk clip and are never drawn sliding: the clip
    advances while they move. Run this in LINE and mid-wheel.
  - A file with no ranks left takes the nearest file's.
  - The fighter count per squad stays `front_count()` while ranks remain.
  - A woken figure's stats checksum equals a spawned figure's of that unit.
  - A crossbow with no fighter in reach shoots the nearest rank; the rank's hp falls; its death leaves a remain and costs Halcyon
    `per_crusader`.
  - A stone among ranks hurts those within r.
  - A squad whose fighters all died but which has ranks is not gone: the director never treats it as `alive() == 0`.
  - `test_war_morale`: `per_crusader` = 100 / (0.35 × 600). One cast killing 80 takes exactly CAST_CAP. The god-kill gift per cast stops at
    5. Two casts take 2 × the cap.
  - Conquest: 1-5 fallen cost 1, 6 cost 2, 0 cost 0. The hub, prepare and world-map lines show the new cost (existing screen tests
    updated).
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_war_ranks`, `test_war_squad`, `test_war_line`, `test_war_morale`, `test_crusade_director`,
  `test_crusade_tools`, `test_crusade_named_battle`, `test_conquest`, `test_hub_status`, `test_world_map` and `test_faith_hub`. Expect
  `failures=0`.
- [ ] **Step 5: Refs, smoke, suite, commit.** Refs: `NONCRUSADE` `bad=0`. Smoke. Suite. Commit
  `feat: the Great Host steps up: a rank takes the fallen's place in stride; shots and stones reach the ranks; one cast's toll is capped`.

### Task A3: Powers reach the ranks: waking queries, the wake pool, sleep, Voice (review)

Spec: §5.2 (powers reach the ranks), §3 anti-goal (a crowd the god cannot hit). Needs A2.

**Files:**
- Create:
  - `src/game/war/war_host.gd`
  - `tests/test_war_wake.gd`
  - `tests/test_war_ranks_powers.gd`
- Modify:
  - `src/enemies/enemy_field.gd`
  - `src/game/crowd/crowd.gd`
  - `war_squad.gd`: the twin scans at :426 and :522, plus `release_to_rank`
  - `person.gd:2840`: the twin
  - `crusade_director.gd`: lane A; `wake_rank` uses the pool
  - The alive()-area powers: `src/fx/**/mirrorfold_passage.gd`, `pilgrim_road.gd`, `anathema.gd`, `heaven_splitter.gd`, `voice_of_god.gd`,
    `madness_manager.gd`, `plague_manager.gd`, `trail_fire.gd`, `fold_ward.gd`, and `src/fx/set2/ground_fire.gd:99`. Each makes one
    `wake_*` call before its area scan; nothing else changes.

**Interfaces (produces):**
- **`EnemyField`:**
  - `var rank_hosts: Array = []`. Empty means today's behaviour, byte for byte (town missions).
  - Each host offers `bounds() -> Rect2`, `wake_in_rect(r) -> int`, `wake_in_radius(at, r) -> int` and
    `compel(cmd: StringName, seconds: float, origin: Vector2, wave_speed: float)`.
  - **Waking queries.** Every public area query (`in_radius`, `in_rect`, `in_rects`, `in_lane`, `in_cone`, and through them
    `freeze_radius`, `frozen_in_radius`, `knock_from`, `pull`, `pull_near`, `pull_cone`, `carry_toward`) first wakes the ranks in its area:
    - an AABB reject per host;
    - then the exact shape against that host's ranks.
  - Woken Persons are in `_enemies` before the scan, so they are in that call's result.
  - **Non-waking twins:** `fighters_in_radius(at, r) -> Array` (today's body) and `fighters_in_rect(r) -> Array`.
  - `count_in_radius(at, r, side) -> int` counts fighters plus ranks without waking.
  - `func wake_rect(r: Rect2) -> int` and `func wake_radius(at: Vector2, r: float) -> int`.
  - `func compel_ranks(cmd: StringName, seconds: float, origin: Vector2, wave_speed: float) -> void`.
- **`Crowd.park(p: Person) -> void` / `unpark(p: Person, at: Vector2) -> void`.**
  - A parked Person is in no list any system iterates (soldiers, citizens, field `_enemies`, any crowd index). It is hidden and its
    process is off.
  - `unpark` restores all of that, then `warps += 1` and `_sync_position()`.
  - `Crowd.fright` with `soldiers_too` calls `_field.wake_radius` first.
- **`class_name WarHost extends RefCounted`** (lane A; owned by the director).
  - Constants: `WAKE_POOL`, `SLEEP_AFTER`, `QUIET_FOE_R`, `CONTACT_WAKE_R`, `CONTACT_WAKES_PER_LOOK`.
  - `func setup(d) -> WarHost` builds the pool of parked Persons at `_begin`.
  - `func wake(sq, i, why) -> Person`. A dry pool makes a new Person and counts it in `wake_new`.
  - `func look()` runs each LOOK: sleep, then contact wakes.
  - `func fighters_now() -> int` and `func fighters_steady() -> int` (`fighters_steady` excludes POWER wakes).
  - BenchProf: time `wake`; counter `wake_new`.
- **Sleep.**
  - A figure woken beyond `front_count()` goes back to the ranks once it has been quiet for SLEEP_AFTER without a break.
  - Quiet means all of these:
    - alive, mind POST, within `LOCK_REACH` of its slot;
    - not down, held by a god, whisper-held, frozen, burning or sick;
    - empty statuses and no carried law;
    - no fight target and no foe fighter within QUIET_FOE_R.
  - `WarSquad.release_to_rank(p) -> bool` parks it and `ranks.put_back(slot, pos, hp, phase)`.
- **Contact wakes.**
  - Each LOOK, for each ranked block, take the other side's `fighters_in_rect(bounds.grow(CONTACT_WAKE_R))`.
  - Ranks within CONTACT_WAKE_R of one of those foes wake, at most 6 per block per look.
  - These ignore the budget: they are "always fighters" (ruling CW4-P5).
- **Compel** (rank-own; per host, when the wave reaches the host's centre at `wave_speed`):

  | Command | Effect on the host's ranks |
  |---|---|
  | kneel | KNEEL, the pray clip, for the command's seconds |
  | halt | HOLD, idle |
  | flee | FLEEING away from the origin at the flee speed for the seconds, counted fled once as the Voice counts fighters; then walk back to the slots |
  | gather | GATHER toward the origin, stop within 2 |
  | return, silence | nothing |
  | judge | `wake_radius(origin, JUDGE_REACH)`, then today's judge |

  A compelled host's layer is DETACHED: the node stops following the lead and moves as one rigid group. It re-attaches when its ranks are
  back on their slots.

- [ ] **Step 1: Write the failing tests.**
  - `test_war_ranks_powers.gd` (Review Focus 1):
    - Rig: a 60-figure Halcyon block with `front_override` set so 40 of them are ranks, and its twin with `front_override = INF`.
    - For every key in `GodTree` (six gods, all tiers), cast through `Rules.cast` at the ranks' centroid. A small per-key target table may
      override the target; default the centroid. Step 3 s.
    - Halcyon's dead, down, lifted, frozen, held, burning, sick, whispered and compelled counts equal the twin's within max(1, 10%).
    - Print the keys that hit nothing in both (allowed) and FAIL on any key that differs.
    - Each waking query's result includes the woken.
    - With `rank_hosts` empty, `in_radius` / `in_rect` / `in_lane` / `in_cone` results on a town crowd equal today's (checksum).
  - `test_war_wake.gd` (Review Focus 2):
    - Wake, then the Person's first `drawn_src` equals the rank's last and the position is within 0.01. Cover LINE, a COLUMN mid-bend, a
      STEPPING rank and a FLEEING rank.
    - Sleep after 3 s quiet. Never sleep while held, whispered, frozen, burning, sick or fighting.
    - A knocked figure walks back to its slot, then sleeps.
    - A dry pool makes a new Person and counts it.
    - `park` / `unpark` round trip on a town crowd: the `crowd_check` digest is unchanged.
    - A Voice of God flee: the host's ranks run as one group, return and re-attach, are counted fled once and are never woken.
    - `fighters_steady() <= FIGHTER_BUDGET + 20` every second of a 240 s Capital lv7 `none` battle.
    - Waking 100 ranks in one call: reported; judged ≤ 6 ms headless.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** both plus `test_war_step_up`, `test_crusade_powers`, `test_crusade_director`, the power suites of every touched file
  (their existing tests by stem) and `test_crowd`. Expect `failures=0`.
- [ ] **Step 5: Headless bench, refs, smoke, suite, commit.**
  - Re-run the headless bench → `bench-headless-a3.txt`, judged as in A1.
  - Refs: `NONCRUSADE` and `RUIN_TOWN` `bad=0` (many power files are touched).
  - Smoke. Suite.
  - Commit `feat: every power reaches the ranks: a query wakes the ranks in its area from a pool, quiet ones fall back in; Voice moves whole
    blocks`.

### Task A4: Waves and reserves from the west, our ranks on the wall and behind the gate, the whole host on screen (review)

Spec: §5.2 (our ranks), §5.3, §5.4 (counts), §11.1. Needs A3.

**Files:**
- Create: `tests/test_crusade_great_host.gd`.
- Modify:
  - `crusade_director.gd`: lane A functions `_spawn_halcyon`, `_spawn_ours`, `_spawn_wall_archers`, the counts
  - `war_host.gd`: the entry columns
  - `src/game/war/war_field.gd`
  - `src/game/war/war_wall_walk.gd`
  - `src/game/war/war_marks.gd`: rings and pennants read `alive_count`
  - `crusade_info.gd` / `mission_info.gd`: counts
  - `results_screen.gd`: counts only

**Interfaces (produces):**
- **`WarField`:** `const ENTRY_X := -44.0`; `func entry_point() -> Vector2` (the road's west end, extended to ENTRY_X, off the map).
- **`WarWallWalk`:** `const STAIRS: Array[Vector2]` (the doors in the wall towers and stairs nearest each slot run) and
  `const RESERVE := Vector2(...)` (open ground behind the gate, off the gate's lane).
- **Director (lane A):**
  - `CAMP_RANKS`, `RESERVE_AT`, `RESERVE_EVERY`, `COLUMN_GAP`.
  - `ENTRY_LEAD` = (the wave's CW3 start x − ENTRY_X) / its march speed. It is subtracted from each later wave's go time, so the wave
    reaches its old start at its old time.
- **Halcyon's waves and reserves.**
  - Wave 1 forms in the camp with at most CAMP_RANKS rank rows a block. The rest of each wave-1 block's ranks come as a reserve column.
  - Waves 2 and 3 and the tools march in from `entry_point()` along the road, in column with dust (existing dust FX).
  - A column waits off the map while the previous column's tail is within COLUMN_GAP of the entry.
- **Reserve column:** a rank-only WarSquad (no fighters) in COLUMN that enters at `RESERVE_AT + RESERVE_EVERY × k`.
  - Within 1 of its block's rear, `WarRanks.append_rows(other)` appends its rows to that block, and the column frees.
  - If its block is gone, it goes to the nearest living same-unit block, then any H1 block. With neither, it turns back and leaves by the
    west edge; it is not counted as fled.
- **Our side.**
  - `archers_wall()` are perched as in CW3.
  - The reserve stands at `WarWallWalk.RESERVE`. When a wall archer dies, one reserve rank wakes at the nearest `STAIRS` point, walks to
    the free slot at `DECK_PACE` and perches. With the reserve empty, it behaves as CW3.
  - Our spear line keeps CW3's frontage (the files of `h_front`); the extra spears deepen it. Brawlers and unnamed veterans have ranks
    behind their posts.
- **Counts.** `living()`, `strip_rows`, `war_bar`, the marks, the Info Panel and the Results counts all include ranks, columns on the road
  and the gate reserve.

- [ ] **Step 1: Write the failing tests** (`test_crusade_great_host.gd`, headless).
  - At 0 s the camp holds only wave 1, with at most CAMP_RANKS rank rows a block. No figure stands west of x −40 except hidden columns
    waiting at the entry.
  - Waves 2 and 3 reach their CW3 start points within ±3 s of their CW3 times.
  - Reserve columns join their blocks. A column whose block was killed joins the nearest same-unit block.
  - Halcyon's count is conserved every second: spawned = on field + on road + dead + fled. Ours likewise.
  - Archers on the wall = min(F2, 32). A wall death is refilled from the reserve within 8 s, by a figure that came out of a STAIRS point.
  - The Capital's spear line has CW3's files and at least 4 rank rows.
  - `strip_rows` sums = `living()`.
  - The ford: report the time from the first Halcyon on the ford to the last block across, and the `none` battle length (dev muster and
    Capital lv7). Both are judged in Z1.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_war_wake`, `test_war_step_up`, `test_crusade_wall`, `test_crusade_director`, `test_crusade_ui`,
  `test_crusade_marks`, `test_crusade_levels` and `test_results`. Expect `failures=0`.
- [ ] **Step 5: Captures, headless bench, refs, suite, commit.**
  - Captures (DAY and NIGHT): the camp at 0 s; columns with dust on the road at 60 s; the ford at 120 s; the wall with 32 archers; the
    Capital lv7 at 185 s. Look at them.
  - Headless bench → `bench-headless-a4.txt`, judged as in A1.
  - Refs: `NONCRUSADE` `bad=0`. Smoke. Suite.
  - Commit `feat: the Great Host marches in from the west in columns; the wall holds 32 archers with a reserve; every count reads the whole
    host`.

---

### Task B1: The hazard registry and the walk grid (review)

Spec: §6 (registry, grid, town unchanged).

**Files:**
- Create: `src/game/war/war_hazards.gd`, `tests/test_war_hazards.gd`.
- Modify:
  - `src/fx/solaris/solaris_pit.gd`, `src/fx/ruin/earthshatter.gd` (the `Fissure` class) and the `fx_lasting` ground-fire node
    (`src/fx/set2/ground_fire_sprite.gd`): a pure read only
  - `src/game/town/walk_grid.gd`
  - `crusade_director.gd`: lane B section `_hazards_begin` / `_hazards_step`
  - `person.gd`: re-path only if the test shows a Person does not re-path on a grid version bump. Keep it neutral: only when
    `grid.hazard_count() > 0`.

**Interfaces (produces):**
- **Every lasting hazard node:** `func hazard_area() -> Dictionary`.
  - Returns `{"id": int, "kind": &"pit"|&"crack"|&"fire", "shape": &"circle"|&"segment", "at": Vector2, "r": float, "a": Vector2,
    "b": Vector2, "half": float}`.
  - Returns `{}` while not armed or once over.
  - A future hazard registers just by adding this method and joining `fx_lasting`.
- **`class_name WarHazards extends RefCounted`** (exists only under CrusadeDirector).
  - `func setup(d, grid: WalkGrid) -> WarHazards` and `func step(delta)`. Each LOOK, `step` polls `fx_lasting`, diffs by id and marks or
    clears the grid.
  - `func blocks(a: Vector2, b: Vector2, margin: float) -> Dictionary` returns the first hazard crossed: `{id, kind, enter: Vector2 (the
    lip), s}`.
  - `func detour(from: Vector2, to: Vector2) -> PackedVector2Array` returns a grid path with hazards blocked; empty means none.
  - `func closed(from, to) -> bool`, `func active() -> Array`.
  - Signals: `opened(id)`, `ended(id)`.
- **`WalkGrid`:**
  - `func set_hazard(id: int, cells: Array[Vector2i], blocked: bool, weight := 1.0) -> void`. It is restorable like `set_pile`. Blocked
    cells are solid; otherwise only the weight scale changes and `pace_at` stays.
  - `func clear_hazard(id: int)`, `func hazard_count() -> int`.
  - `func cells_in_circle(at, r) -> Array[Vector2i]`, `func cells_along(a, b, half) -> Array[Vector2i]`.
  - Each change bumps `version`.
- **Marking.** Pits and cracks: blocked, grown by HAZARD_MARGIN. Fire: weight HAZARD_DEAR.

- [ ] **Step 1: Write the failing tests** (`test_war_hazards.gd`).
  - `hazard_area` for each of the three kinds while armed, and `{}` after.
  - The grid's cells are blocked while armed and restored after (byte-equal to before).
  - Fire raises the path cost across it and leaves `pace_at` unchanged.
  - On the War Field, 20 Persons sent across a pit for 100 s all go round or stop at the lip. The pit's only deaths are those standing
    inside at the open.
  - A town Mission with a Solaris pit has no WarHazards and its Persons behave as before (checksum of 30 s of positions).
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_walk_grid`, `test_person`, `test_crusade_powers` and the Solaris / Earthshatter power tests (find their
  stems with `grep -ln "SolarisPit\|Earthshatter" tests/`). Expect `failures=0`.
- [ ] **Step 5: Refs, smoke, suite, commit.** Refs: `NONCRUSADE` and `RUIN_TOWN` `bad=0`. Smoke. Suite. Commit
  `feat: the War Field knows a lasting hazard: pits and cracks block the walk grid, fire is dear to cross`.

### Task B2: Blocks halt at the lip and go round; engines wait (review)

Spec: §6 (halt, other way, engines). Needs B1.

**Files:**
- Create: `tests/test_war_hazard_march.gd`.
- Modify:
  - `war_squad.gd`: `_advance` / route plus `hazard_check`
  - `war_battalion.gd`: halt; COLUMN on a detour
  - `crusade_director.gd`: lane B, route replacement and banners
  - `src/game/war/war_ram.gd`, `war_catapult.gd`, `war_tower.gd`: the road holds

**Interfaces (produces):**
- **`WarSquad.hazard_check: Callable`.** Invalid means CW3. Otherwise it is `(from: Vector2, to: Vector2) -> Dictionary`, set by the
  director for every squad of both sides. Each LOOK it tests the lead's next HALT_LOOK of travel. When blocked, the block holds formed at
  `enter − dir × HALT_GAP` and calls `_d.on_lip(sq, hit)`.
- **Director (lane B): `func on_lip(sq: WarSquad, hit: Dictionary) -> void`.**
  - If `hazards.detour(lead, next waypoint)` exists and its length ≤ DETOUR_MAX × the straight way, the route's next leg becomes the detour
    (simplified to at most 6 points) and the block goes in COLUMN.
  - Else, for fire, the block WAITs until it ends.
  - Else it calls `_call_bridge(hit)` (B3) and holds.
  - Banners, once per hazard and side: `THE HOST HALTS AT THE EDGE`, `THE HOST GOES ROUND`, `THEY WAIT FOR THE FIRE TO DIE`.
- **Engines.** The ram's `obstacle`, the catapult's `_obstacle_step` and the tower's hold also return true when
  `hazards.blocks(pos, pos + dir × 2.0, HALT_GAP)`. An engine holds at the lip and resumes when the hazard ends or the bridge stands.

- [ ] **Step 1: Write the failing tests** (`test_war_hazard_march.gd`, headless War Field).
  - A pit 3 off the road on open ground east of the ford: the block halts within HALT_GAP + 0.3 of the lip, takes the detour in column and
    rejoins its route. After the open, no figure enters the area grown by 0.2.
  - A pit opened under a block: those inside fall (kind pit), and nobody falls after.
  - Fire across the road with open ground beside it: the block goes round.
  - Fire filling the ford: the block waits, then crosses once it ends, with no fire deaths after the wait starts.
  - A crack across the road whose end is within DETOUR_MAX: the block goes round. Otherwise `_call_bridge` is called (a stub records it).
  - The ram, the catapult and the tower each hold at the lip and resume when the hazard ends.
  - A battle with no hazard: the routes' 30 s positions checksum as before this task.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_war_hazards`, `test_war_squad`, `test_war_battalion`, `test_war_ram`, `test_war_catapult`,
  `test_war_tower` and `test_crusade_tools`. Expect `failures=0`.
- [ ] **Step 5: Refs, smoke, suite, commit.** Refs: `NONCRUSADE` `bad=0`. Smoke. Suite. Commit
  `feat: blocks halt at a pit's lip and go round it in column; engines wait at the lip`.

### Task B3: The bridge (review)

Spec: §6 (the bridge). Needs B2.

**Files:**
- Create: `src/game/war/war_bridge.gd`, `tests/test_war_bridge.gd`.
- Modify:
  - `crusade_director.gd`: lane B, `_call_bridge` and the crew
  - `src/game/war/war_field.gd`: `TIMBER`, the timber pile by the camp's road
  - `crusade_info.gd`: the Info Panel's bridge line
  - `war_sound.gd`: existing one-shot cues for a plank laid and the bridge breaking

**Interfaces (produces):**
- **`class_name WarBridge extends Node2D`.**
  - Constants: the Numbers table.
  - `enum Stage { CALLED, CARRYING, BUILDING, STANDING, WRECKED, ABANDONED }`.
  - `func setup(d, hazard_id: int, lip: Vector2, far: Vector2, side: int) -> WarBridge`, `func stage() -> int`, `func left() -> float`,
    `func hit(kind: StringName) -> void`.
- **A field target, like the ram.** The bridge is registered in EnemyField, so power queries reach it; it never counts as a fighter.
  - A fire kind wrecks it at once. Any other damaging kind takes 1 of BRIDGE_HP.
  - WRECKED blocks the strip again; figures on it fall with the hazard's kind.
- **STANDING.** `grid.set_hazard(hazard_id, strip, false)` clears a strip BRIDGE_W wide over the hazard. Blocks cross in column; engines
  follow.
- **Crew.**
  - BRIDGE_CREW fighters come from the Halcyon H1 block at the lip (`hand_to`, as `_crew_squad` does).
  - They walk to `WarField.TIMBER` and carry code-drawn planks back at CARRY_PACE × march.
  - At the lip they BUILD with the work clip, under a tag `BRIDGE 0:12` that counts from the timber's arrival.
- **Retry.** If the whole crew dies, the bridge goes back to CALLED. After BRIDGE_RETRY a new crew comes from the lip's block. The timber
  stays where it fell, and the new crew picks it up there.
- **Abandoned.** If the hazard ends before STANDING, the bridge is ABANDONED and the crew rejoin.
- **Our side.** The same class with our side; the crew are F3. It is used only if our route is closed.

- [ ] **Step 1: Write the failing tests** (`test_war_bridge.gd`; Review Focus 4).
  - A Solaris pit on the ford (dev muster): the host halts, the crew fetch timber, the countdown is 12 s from the timber's arrival, the
    bridge STANDs, then blocks cross in column and the ram follows.
  - A Smite on the BUILDING bridge takes 1 hp. Three casts wreck it. A fire cast wrecks it at once.
  - Killing the crew stops the countdown, and a new crew arrives after 10 s.
  - The pit ending mid-build gives ABANDONED.
  - Doing nothing with the pit: the host still reaches our line within pit time + carry + 12 s + 20 s. There is no stall over 60 s.
  - Nobody walks into the pit.
  - The countdown tag is shown while BUILDING.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_war_hazard_march`, `test_crusade_powers`, `test_crusade_tools` and `test_war_sound`. Expect
  `failures=0`.
- [ ] **Step 5: Captures, refs, smoke, suite, commit.**
  - Captures (DAY and NIGHT): the halt, the crew with planks, the tag, a column on the bridge, a wrecked bridge.
  - Refs: `NONCRUSADE` `bad=0`. Smoke. Suite.
  - Commit `feat: when a pit closes the only way, Halcyon's crew carries timber and bridges it; the god can break the bridge`.

---

### Task C1: Engine parts and the rig math (review)

Spec: §7.

**Files:**
- Create:
  - `tools/dev/cut_engine_parts.py`
  - `assets/pixellab/war/parts/parts_spec.json`: rects, pivots and attach points per engine × se/sw, measured by hand from the sheets at
    zoom
  - generated `assets/pixellab/war/parts/<engine>_<facing>.png` + `parts.json`
  - `src/game/war/war_rig.gd`
  - `tests/test_war_rig.gd`, `tests/test_war_parts.gd`

**Interfaces (produces):**
- **The parts tool:** `cut_engine_parts.py --spec parts_spec.json --atlas assets/pixellab/war/atlas.png --manifest
  assets/pixellab/war/manifest.json --out assets/pixellab/war/parts/ [--check]`.
  - Per engine and facing it writes:
    - the body, with the wheels, log, arm and ramp cleared to alpha;
    - the wheel frames, cut from the 8 roll frames;
    - the log, arm and ramp parts with their `pivot` and `attach`.
  - `parts.json` marks `"filled": false` where the body has a hole for the art lane.
  - `--check` refuses key green (CW29) and lists the holes.
  - It is deterministic: the same bytes twice.
- **`class_name WarRig extends RefCounted`** (pure; the Numbers table):
  - `static func wheel_frame(rolled: float, wheel_r: float, frames: int) -> int`
  - `static func ram_log(t_to_blow: float, t_since_blow: float) -> float` (degrees)
  - `static func ram_jolt(t_since_blow: float) -> float` (px)
  - `static func winch(t: float, reload: float) -> float`: arm degrees, stepped
  - `static func throw(t_since_release: float) -> Dictionary`: `{arm, hop}`
  - `static func chocks(t_since_set: float) -> float`: 0 to 1
  - `static func sway(rolled: float) -> float`
  - `static func ramp(t_since_dock: float) -> float`: 0 to 90, ease-in
  - `static func ramp_thud(t_prev: float, t_now: float) -> bool`

- [ ] **Step 1: Write the failing tests.**
  - `wheel_frame` advances one frame per `2πr / frames` rolled, wraps, and never changes standing still.
  - The log is at rest (0°) after SETTLE, at −SWING_BACK at STRIKE before the blow, monotonic through the wind-up, and back at 0° (the
    strike) at the blow.
  - `winch` has exactly RATCHET_STEPS plateaus over the reload.
  - `throw` overshoots by SLAM_OVER, then rests; the hop is HOP_PX for HOP_T.
  - `sway` depends only on distance (0 change while standing).
  - `ramp` goes 0 → 90 in RAMP_DROP, and `ramp_thud` is true once.
  - `test_war_parts`: `parts.json` is valid; every rect is inside its sheet; every pivot is inside its part; there are 8 wheel frames per
    facing; running the tool twice gives the same bytes.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** both. Expect `failures=0`.
- [ ] **Step 5: Commit.** `feat: engine parts cut from today's sheets and the rig's motion curves`. Hand the hole list to the art lane.

### Task C2: Engines drawn from their parts; crews at work (review)

Spec: §7, §11.3. Needs C1.

**Files:**
- Modify:
  - `war_ram.gd`, `war_catapult.gd`, `war_tower.gd`: `_draw` from parts when `parts.json` has the engine, else today's sheet. The
    wrecked sheets stay as they are.
  - `src/environment/art/people_art.gd`: ANIMS appends `push`, `haul`, `load` at the end, with their FPS / ONCE_AT entries. Add
    `static func has_anim(design: String, anim: int) -> bool`.
  - `person.gd`: a missing anim row falls back to `work`.
  - `crusade_director.gd`: lane C, `_engines_step` and the crews' stand points
  - `war_sound.gd`: existing one-shots only (the log's strike, ratchet clicks, the slam, the ramp's thud). A missing cue is a ruling,
    never a loop.

**Interfaces (produces):**
- **Ram.**
  - The wheels turn with the distance rolled.
  - The log swings by `WarRig.ram_log`, timed to the next blow. The body jolts at the strike and raises the existing dust.
  - The crew push from both sides with the push clip. Two haul the swing rope with the haul clip, timed with the wind-up.
- **Catapult.**
  - The wheels turn while it rolls.
  - Chocks go in at set-up.
  - The arm is winched by `WarRig.winch` over the reload, with the crew on the haul clip at the winch.
  - A loader plays the load clip as the stone goes in.
  - On release the arm slams and the frame hops.
- **Tower.** The wheels turn and it sways with the distance rolled. The crew push from behind. At dock the ramp drops over RAMP_DROP with
  a thud, and the load pours only after the ramp is down.

- [ ] **Step 1: Write the failing tests** (extend `test_war_ram`, `test_war_catapult`, `test_war_tower`, `test_war_figures`,
  `test_war_sound`).
  - **Wheels.** While an engine's ground speed > 0.05, its wheel frame changes at least every `2πr / 8` rolled. This is the anti-slide
    check.
  - **Ram.** The log angle at a blow, the jolt, and the haulers' clip phase match the wind-up.
  - **Catapult.** Chocks in at set-up; the winch is stepped; a load pose shows when the stone goes in; the slam and the hop on release.
  - **Tower.** It sways while rolling and is still when stopped; the ramp drops in 0.6 s with one thud; the load waits for the ramp.
  - **Fallback.** With no `parts.json`, each engine draws exactly today's src rects.
  - **ANIMS.** The 17 old anims keep their indices. A design without `push` draws `work`.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the five tests plus `test_crusade_tools` and `test_war_atlas`. Expect `failures=0`.
- [ ] **Step 5: Captures, refs, smoke, suite, commit.**
  - Captures (DAY and NIGHT, zoom 1 and close): the ram at a blow (3 frames), the catapult's reload and throw, the tower docking.
  - Refs: `NONCRUSADE` `bad=0`. Smoke. Suite.
  - Commit `feat: the ram, the catapult and the tower move every part; their crews push, haul and load`.

---

### Task D1: The Deploy panel and the Faith works go (review)

Spec: §8 (what goes; old saves load).

**Files:**
- Delete: `src/game/ui/crusade_deploy.gd` (and its `.uid`), `tests/test_crusade_deploy_ui.gd` (and its `.uid`).
- Modify:
  - `src/game/mission.gd`: `_deploy`, `_ghosts`, the deploy signal, `works_refused`, `_deploy_wanted`, `_begin_deploy`, `deploy_view`,
    `_on_deployed`, `_hide_gate_plate`. The battle clock starts at once.
  - `src/game/game.gd`: `--deploy-at`, `--deploy-works`, `--show=crusade-deploy`, `works_faith`, `deploy_done`, `_on_deploy_done` and the
    works payment. Keep `--faith` if anything else reads it.
  - `src/game/god/god_night.gd`: `works_faith`, `deploy_last`, `works_price`, `_remember_deploy`, `in_night_works`.
  - `src/game/god/god_slot.gd`: stop writing `deploy_last` / `in_night_works`; the read ignores both keys without error.
  - `mission_def.gd:77`; `mission_info.gd` :142 and :226 (the works card goes; D2 adds the captains'); `results_screen.gd` `_works_line`
    (D2 replaces it).
  - `src/game/god/crusade_book.gd`: `POSITIONS`, `WORKS_MOST`; `mission_director.gd` :103-128.
  - `crusade_director.gd` (lane D):
    - `_stand_at` becomes `stand_at(at)`;
    - `apply_deploy`, `wants_deploy`, `deploy_options`, `deploy_paid`, `refuse_works` and `deploy_ghosts` are removed;
    - `report()["captains"]` replaces `"deploy"`.
  - `war_deploy.gd`: `WORKS` loses `price`, and `price()` goes.
  - `tools/dev/behaviour_check.gd`: `--deploy`, `--works`, `none_works` and `_crusade_deploy` go. Add a dev override `--captains=<at>`.
  - `tools/dev/routes/crusade.gd`: `DEPLOYS` and `deploy_for` go; `pot_work` stays.
  - `tools/dev/crusade_gate.sh`: the pos, works and wall sets and `--deploy` / `--works` go. The sets left are base, lv, cmd, all.
  - `tools/dev/refs/references.tsv`: remove the 31 rows; drop `--deploy=*` / `--works=*` from the kept rows' args. Do not re-record.

**Interfaces (produces):**
- `CrusadeDirector.stand_at(at: String) -> void`: places our host before the clock only.
- `CrusadeDirector.captains() -> Dictionary`: `{"at", "works", "why", "banner", "line"}`. D1 returns `at = "gate"`, no works and empty
  strings; D2 fills it.
- Outcome and report key `captains` replaces `deploy`. Results given an old outcome dict that still has `deploy` render without error.

- [ ] **Step 1: Write the failing tests.**
  - `test_god_slot`: an old-save fixture with `deploy_last: {at: "hill", works: {stakes: 1}}` and `in_night_works: 20` loads; Faith is
    unchanged; a round trip writes neither key.
  - `test_crusade_director`: `report()` has `captains` and no `deploy`.
  - `test_crusade_routes`: no `deploy_for`.
  - `test_results`: an old outcome with `deploy` renders.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** Then run
  `grep -rnE "works_faith|WORKS_MOST|deploy_last|in_night_works|CrusadeDeploy|apply_deploy|deploy_done|deploy_for" src tools tests`.
  Expect hits only in GodSlot's old-save read and its test.
- [ ] **Step 4: Run** `test_god_slot`, `test_crusade_director`, `test_crusade_ui`, `test_crusade_night`, `test_crusade_routes`,
  `test_crusade_levels`, `test_war_deploy`, `test_war_works`, `test_results`, `test_mission_info` and `test_world_map`. Expect
  `failures=0`.
- [ ] **Step 5: Refs, FLOW, suite, commit.**
  - Refs: `NONCRUSADE` `bad=0`.
  - FLOW (the board and god-night flow changed): `timeout 900 $G --path . --audio-driver Dummy --scene res://scenes/game.tscn --
    --flow-test` (as `tools/dev/land.sh` runs it), through the lock, alone on a quiet machine (memory `flow-needs-quiet-machine`).
    Expect `FLOW result` with 0 failures.
  - Suite.
  - Commit `feat: no Deploy panel and no Faith for works; old saves still load`.

### Task D2: The captains' choice, told (review)

Spec: §8 (the choice, the table, told on the field and the screens). Needs D1.

**Files:**
- Create: `src/game/war/war_captains.gd`, `tests/test_war_captains.gd`.
- Modify:
  - `crusade_director.gd`: lane D, `_works_begin` chooses → `stand_at` and the works plan; the banner at 0 s
  - `prepare_screen.gd`: the line where the deploy line was
  - `results_screen.gd`: replaces `_works_line`
  - `mission_info.gd` / `crusade_info.gd`: the captains' card
  - `behaviour_check.gd`: `--captains=<at>` forces only `at`; the works follow the table for that `at`

**Interfaces (produces):**
- **`class_name WarCaptains extends RefCounted`** (pure).
  - `static func works_count(h: int) -> int` = `clampi(1 + h / WORKS_PER_HOST, 1, WORKS_MAX)`.
  - `static func choose(commander: String, tools: Array, h: int, c: int) -> Dictionary` returns
    `{"at", "works": Array[String] in build order, "why": row id, "banner", "line"}`.
- **The table.** The first matching row wins. Works are taken in the row's order and cut to `works_count(h)`. Each position holds at most
  stakes 1, oil 2 and barricade 1.

  | Row | When | At | Works order | Banner |
  |---|---|---|---|---|
  | zealot | commander zealot | ford | oil, oil, stakes, barricade | THE CAPTAINS HOLD THE FORD - OIL ON THE CROSSING |
  | siege | commander siege | gate | barricade, stakes, oil, oil | THE CAPTAINS HOLD THE GATE - A BARRICADE FOR THE ENGINES |
  | hunter | commander hunter | hill | stakes, barricade, oil, oil | THE CAPTAINS TAKE THE HILL - STAKES FOR THE RIDERS |
  | riders | `riders` in tools | hill | stakes, barricade, oil, oil | THE CAPTAINS TAKE THE HILL - STAKES FOR THE RIDERS |
  | engines | `tower` or `catapult` in tools | gate | barricade, stakes, oil, oil | THE CAPTAINS HOLD THE GATE - A BARRICADE FOR THE ENGINES |
  | plain | otherwise | ford | stakes, oil, oil, barricade | THE CAPTAINS HOLD THE FORD - STAKES FOR THE KNIGHTS |

  - With the Marshal, the levels map to positions as `tools_for` gives: lv1 → ford, lv2/3/5 → gate, lv4/6/7 → hill.
  - Halcyon's size `c` is told in the line ("a great host of 1000"); it picks no row (ruling CW4-P7).
- **The line**, for Prepare (before) and Results (after), e.g. "Your captains hold the ford: stakes, two oil pots." The banner shows at
  0 s. Both pass `MissionVerbs`.

- [ ] **Step 1: Write the failing tests** (`test_war_captains.gd`; Review Focus 5).
  - For every commander × level 1-7 × {aldermere, capital} × h {8, 60, 119, 230, 250}:
    - one valid `at`;
    - works within each kind's most and the position's spots;
    - count = `works_count`;
    - twice equal;
    - banner and line non-empty and lint-clean.
  - The rows hit as the table says. `works_count`: 8 → 1, 60 → 2, 119 → 2, 230 → 4, 250 → 4.
  - The director stands our host at `at` before the clock.
  - Prepare shows the line before the battle and Results shows it after.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_crusade_director`, `test_crusade_ui`, `test_crusade_commander`, `test_war_deploy` and the screen tests.
  Expect `failures=0`.
- [ ] **Step 5: Refs, smoke, suite, commit.** Refs: `NONCRUSADE` `bad=0`. Smoke. Suite. Commit
  `feat: the captains choose where the host stands and what to build, from what Halcyon brings; told on the field and the screens`.

### Task D3: The works built in view; half-built works; fire arrows (review)

Spec: §8 (built in view in 20 s; half-built and weaker; oil lit by the wall archers). Needs D2.

**Files:**
- Create: `src/game/war/war_works_site.gd`, `tests/test_war_works_build.gd`.
- Modify:
  - `crusade_director.gd`: lane D, `_works_step`, `bench_works()`, `halcyon_near(at, r) -> int`, `_burn_oil` and `_work_effects` read
    progress
  - `src/game/war/war_works.gd`: `lay(kind, spot, progress)`; strengths and drawn stake count by progress; the barricade's whole / broken
    sprite by progress
  - `mission.gd`: `--bench-works` → `bench_works()`
  - `war_sound.gd`: existing one-shots
  - The countdown tag uses the missions' existing tag system.

**Interfaces (produces):**
- **`class_name WarWorksSite extends RefCounted`.**
  - Constants: the Numbers table.
  - `func setup(d, plan: Dictionary) -> WarWorksSite`, `func step(delta)`, `func progress(i: int) -> float`, `func done() -> bool`.
- **Builders.** `clampi(h / 20, 2, 8)` builders come from F3 fighters, then from F1's back fighter row.
  - They carry code-drawn props (stakes, timber, a pot) from a store behind our line (`anchors(at).line − facing × 6`) to each spot.
  - They work there with the work clip. A work's progress = builder-seconds / BUILD_SECONDS.
  - Builders return to their posts at the end.
- **Freezing.** A work freezes at BUILD_WINDOW, or when `halcyon_near(spot, ARRIVE_STOP) > 0`.
  - D3 counts fighters only. I1 makes it count ranks through `EnemyField.count_in_radius`.
- **The tag.** `WORKS 0:20` shows over the site until done or frozen.
- **Strength by progress p:**
  - Stakes: uses = `ceili(STAKE_USES × p)`, and stakes drawn in proportion.
  - Barricade: none while p < 0.34; then strikes = `maxi(1, roundi(BARRICADE_STRIKES × p))`.
  - An oil pot is there only at p = 1.
- **Fire arrows.**
  - Each LOOK, take every placed, unlit pot with ≥ OIL_CROWD of Halcyon within OIL_R.
  - The nearest living wall archer looses one arcing fire arrow at it. It flies FIRE_FLIGHT with a flaming trail on the shot layer, at
    any distance (ruling CW4-P8).
  - On landing, `works.light_near(pot, -1)`.
  - One arrow per pot. With no wall archer left, the pot waits for a god's fire, as today.
- **`CrusadeDirector.bench_works()`:** the captains' plan with WORKS_MAX works, complete at 0 s.

- [ ] **Step 1: Write the failing tests** (`test_war_works_build.gd`).
  - Builders leave their posts at 0 s and carry props.
  - Stake count rises in stages.
  - The dev muster at the ford finishes by BUILD_WINDOW. Report the times.
  - A Zealot's early wave freezes a work half-built, with the weaker numbers: a half barricade breaks in fewer strikes.
  - Oil is never lit by an arrow before 3 of Halcyon stand on it; it is lit within FIRE_FLIGHT + one LOOK after; it is still lit by a god's
    fire cast.
  - The god's Faith is equal before and after a battle with works.
  - `--bench-works` lays 4 complete works at 0 s.
  - Builders end at their posts.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_war_works`, `test_war_captains`, `test_crusade_director`, `test_crusade_wall` and `test_war_sound`.
  Expect `failures=0`.
- [ ] **Step 5: Captures, refs, smoke, suite, commit.**
  - Captures (DAY and NIGHT): the build at 5 s and 15 s, a half-built barricade, a fire arrow in flight, the oil alight.
  - Refs: `NONCRUSADE` `bad=0`. Smoke. Suite.
  - Commit `feat: the troops build the works in view in the first 20 s; the wall's fire arrows light the oil`.

---

### Task E: The art lane (controller; runs beside wave 1)

Spec: §7 (art), the PixelLab cap.

- [ ] **The bar.** Write `.superpowers/sdd/2026-12-21-cw4/art/00_quality_bar.md` first (memory `art-director-quality`):
  - match the war atlas's palette and outline;
  - 48 px cells, foot anchors as today's;
  - no key green;
  - both looks;
  - every sheet reviewed at 1x and zoomed;
  - a weak clip re-rolled up to 2 times.
- [ ] **E1: body fills.** Fill the body behind the wheels, log, arm and ramp for the ram, catapult and tower × se/sw (6 sheets), from C1's
  hole list. Codex first (memory `codex-cli-imagegen`), with PixelLab single images as the fallback.
- [ ] **E2: crew clips.** `push`, `haul` and `load` for `crusader_footman` × 4 facings with PixelLab character animation. The whole round is
  capped at **150 generations** (1,654 left; resets 2027-01-02). Count every generation in `art/ledger.md`.
- [ ] **E3 (optional): props.** Timber and plank sprites for the bridge and the builders. The code-drawn fallback stays.
- [ ] **Deliver** to `C:\BURIN_NITRO\Godot\art_archive\crusade_2026-12-21\` and to the repo paths C3 names.
  - Order: the ram fill (most seen), push, the catapult, haul, load, the tower.
  - Record ACCEPTED or WEAK per asset in `art-report.md`.

---

### Task I1: Merge the lanes; the seams that need two lanes (controller; a sonnet for fixes; review)

Needs A4, B3, C2, D3.

**Files:**
- Modify:
  - `crusade_director.gd`: `halcyon_near` reads ranks via `count_in_radius`
  - `war_works_site.gd`: builders beyond F3 come from F1 ranks through `wake_rank(..., CONTACT)`
- Create: `tests/test_crusade_cw4_seams.gd`.

- [ ] **Step 1: Merge.** Merge into `feat/crusade-war-4` in the order D, A, B, C (`git merge --no-ff feat/cw4-<lane>`). Resolve the shared
  files by the ownership table. Import twice.
- [ ] **Step 2: Write the seam tests** (`test_crusade_cw4_seams.gd`). A Solaris pit on the ford with the Capital lv7 muster:
  - ranked blocks halt and no rank stands inside;
  - the bridge crew comes from a ranked block, which then steps up to refill;
  - a reserve column queues at the lip and crosses after;
  - the works' arrival check sees ranks;
  - an engine's crew are fighters, never ranks.
- [ ] **Step 3: Run** every lane's new tests plus this one. Expect `failures=0`.
- [ ] **Step 4: Headless bench, refs, smoke, suite, commit.**
  - Headless bench → `bench-headless-i1.txt`, judged as in A1.
  - Refs: `NONCRUSADE` and `RUIN_TOWN` `bad=0`. Smoke. Suite.
  - Commit `merge: Crusade War 4 lanes (captains, the Great Host, hazards, engines)`.

### Task C3: Art import (review; blocked until the art lane delivers)

Needs I1 and the accepted art.

- [ ] **Step 1: Body fills.** Drop E1's fills into `assets/pixellab/war/parts/src/` and re-run `cut_engine_parts.py`, so `parts.json`
  reads `"filled": true`.
- [ ] **Step 2: Crew clips.** Re-pack E2's clips with the atlas tool that owns `crusader_footman`'s sheet (`tools/dev/make_people_atlas.py`
  or its war twin). Afterwards `has_anim("crusader_footman", push/haul/load)` is true.
- [ ] **Step 3: Tests.** Run `test_war_parts`, `test_war_figures`, `test_war_atlas`, `test_war_ram`, `test_war_catapult` and
  `test_war_tower`. Expect `failures=0`.
- [ ] **Step 4: Captures, refs, commit.**
  - Captures as in C2, looked at against the bar.
  - Refs: `NONCRUSADE` `bad=0` (draws only).
  - Commit `feat: Crusade War 4 art: engine bodies whole behind their parts; crews push, haul and load`.

### Task Z1: Morale, policies and the new gate (review)

Spec: §5.4, §6 (Solaris re-proven), §9 (gate), §11.6. Needs I1 (C3 may follow).

**Files:**
- Modify:
  - `war_morale.gd`: THEIRS_BREAK, OURS_BREAK, CAST_CAP, GOD_KILL_CAP
  - the lane A pacing knobs only: CAMP_RANKS, RESERVE_AT, RESERVE_EVERY, the ford column's files
  - `tools/dev/routes/crusade.gd`: policies for the new field, plus `act_ruin_haz`
  - `tools/dev/crusade_gate.sh`
  - `tools/dev/behaviour_check.gd`: `--case=solaris_once`; `--muster=capital` judged
  - `tests/test_crusade_routes.gd`

**Interfaces (produces):**
- **`crusade_gate.sh --judge=<dir> --set=base|lv|cmd|cap|haz|all --bar=3`.**
  - New lines: `set=cap pass=K/6 none_lost=K/3 median=S idle=S PASS|FAIL` and `set=haz pass=K/3 once_lost=K/3 PASS|FAIL`.
  - The base set prints `drift=<median-184>` and FAILs past ±37.
  - Saved files: `crusade.<type>.alt.cap.lv7.txt` and `crusade.ruin.haz.txt`.
- **`--case=solaris_once`** (Ruin with keys up to Tier 3): one Solaris on the ford when the first block is within 6 of the lip, then
  nothing. It must lose 3/3.
- **`act_ruin_haz`** (Ruin, keys `GodTree.keys_for("ruin", 3)`): Solaris on the ford as wave 1 bunches at the lip; smite and ember at the
  lip and on the bridge crew; tornado on a column. It must win 3/3.
- **The other policies** use only Tier 1 keys (as today), and must win wherever the captains stand.

- [ ] **Step 1: Write the failing test** (`test_crusade_routes.gd`). Each policy uses only its set's keys (Tier 1; Tier ≤ 3 for haz). There
  is no filler cast by effect (CW-G1b). `solaris_once` casts exactly once.
- [ ] **Step 2: Tune morale first.**
  - Run base `none` + ruin/dominion `play` (both looks, 3 seeds) until the winning median is in 147-221 s and `none` loses.
  - Fix in this order, each change with a `Ruling:`:
    1. the policy;
    2. THEIRS_BREAK / OURS_BREAK / CAST_CAP;
    3. the pacing knobs.
  - Never touch a power's numbers, the sizes or the shares.
- [ ] **Step 3: Gate** through the lock and a seat. Run one type and one set per call, each under 10 minutes (about 260 runs):
  - base (both looks, `--with-none`);
  - lv 2-7;
  - cmd zealot / siege / hunter;
  - cap (`--muster=capital --crusade-level=7`);
  - haz (`--case=solaris_once` and `act_ruin_haz`).
  - Then `--judge=<dir> --set=all --bar=3`.
  - Expected: every set PASS; none lost everywhere; idle ≤ 45. A cell stuck at 2/3 after the policy and the morale knobs goes to the
    controller.
- [ ] **Step 4: Suite, commit.** Commit
  `feat: Crusade War 4 gate: every god 3/3 at levels 1-7, at the Capital and over a pit; doing nothing loses`.

### Task Z2: Bench, references, captures, launchers, rulings (review: the opus milestone review follows)

Spec: §9, §11. Needs Z1 and C3 (if C3 is still blocked, bench without it and say so).

- [ ] **Step 1: Bench.**
  - Windowed on a quiet, plugged-in machine: `bash .superpowers/sdd/2026-12-21-cw4/bench.sh`, three runs a row, median.
  - Judge against "Bench budgets" below.
  - Also run the headless bench (`bench-headless-z2.txt`), judged as in A1.
  - Over budget: profile first (`--bench-prof`); cut per-rank cost; the controller decides beyond that.
- [ ] **Step 2: References.**
  - Re-record the 105 kept `crusade_*` rows once with `refs_record.sh --only='^crusade_'`. List the outcome flips in the commit message.
  - Add 9 rows:
    - `crusade_cap_{none,<type>_play}_1`: `--muster=capital --crusade-level=7`;
    - `crusade_haz_solaris_once_1`;
    - `crusade_haz_ruin_play_1`.
  - Then `refs_check --only='^crusade_'` `bad=0` (114 rows), and the full `refs_check` `bad=0`.
- [ ] **Step 3: Captures for §11.1-§11.5** (DAY and NIGHT), looked at:
  - Capital lv7 (about 1000 v 230) and Aldermere lv1 (600 v 119);
  - a Solaris pit on the ford with its bridge and a god breaking it; a crack; fire waited out;
  - the three engines working;
  - the captains' banner and the works built;
  - a step-up in close-up (two frames).
- [ ] **Step 4: Launchers** in `the KAK Test Builds folder on the user's desktop`.
  - Update the CW3 five (Line, Wall, Zealot, Siege, Hunter): drop the Deploy panel and Faith lines; say the captains choose.
  - Move "Play - Crusade Deploy.bat" to `KAK Test Builds\retired\`.
  - Add:
    - "Play - Crusade Great Host.bat": Capital lv7, god pick, all-powers option;
    - "Play - Crusade Solaris Ford.bat": Ruin with all powers at Aldermere lv1. The rem lines say "open the pit on the ford, watch them
      halt and bridge it".
    - "Play - Crusade Engines.bat": lv5, tower and catapult.
  - All on `user://test_play.cfg`. Check each flag exists (`--muster=capital` under `--play`). Add it if missing, dev-only.
- [ ] **Step 5: Rulings.** Write this plan's rulings and every `Ruling:` from the reports into `docs/KAK_Crusade_War_Rulings.md` under
  "Crusade War 4". Check the spec's §11 line by line in the report.
- [ ] **Step 6: Suite, commit.** Commit `feat: Crusade War 4 bench, references and launchers`.

## Bench budgets (§9; CW3 numbers from `.superpowers/sdd/2026-12-18-cw3/task-13-report.md`; windowed 1280x720, `--bench-after=185`)

| Row | CW3 avg ms | ≤ avg | CW3 1% low fps | ≥ 1% low | CW3 draws | ≤ draws |
|---|---|---|---|---|---|---|
| Aldermere day (town, must not move) | 9.81 | 10.79 | 43.6 | 39.2 | 644 | 684 |
| Aldermere night | 9.84 | 10.82 | 47.3 | 42.6 | 658 | 698 |
| crusade lv1 day (now 600 v 119) | 6.82 | 7.50 | 58.6 | 52.7 | 328 | 368 |
| crusade lv1 night | 6.71 | 7.38 | 66.4 | 59.8 | 314 | 354 |
| Capital lv7 works day (now 1000 v 250) | 7.73 | 8.50 | 54.2 | 48.8 | 387 | 427 |
| Capital lv7 works night | 7.68 | 8.45 | 63.1 | 56.8 | 377 | 417 |

Headless (A1, A3, A4, I1, Z2): at the biggest muster, avg and war logic must be ≤ T0's `before` Capital row + 3.0 ms.

## Gate (what "done" means)

- All suites green (the known flakes aside). No non-crusade reference row moved. 114 `crusade_*` rows were re-recorded once (Z2) and are
  `bad=0`.
- `crusade_gate.sh --judge --set=all --bar=3`:
  - base 6/6 types 3/3 in both looks, with the median within 147-221 s;
  - lv:2-7, cmd:zealot/siege/hunter and cap each 6/6 types 3/3;
  - haz `act_ruin_haz` 3/3 and `solaris_once` lost 3/3;
  - `none` lost everywhere; idle ≤ 45 s.
- The bench budgets are met (three runs, median). The headless budget is met at 1000 v 250.
- `test_war_ranks_powers` passes for every key of the six trees. The step-up and wake tests pass.
- The captures are looked at for §11.1-§11.5. The art report has every asset ACCEPTED, or WEAK accepted by the controller with a reason.
- No Deploy panel and no Faith for works. Old saves load.
- Every `Ruling:` is in `docs/KAK_Crusade_War_Rulings.md` under "Crusade War 4".

## Rulings this plan makes (copied to the rulings doc in Z2)

- **CW4-P1 (fighter structure).** The fighters are CW3's muster at FRONT sizes (150 v 50). The wall archers (up to 32) are all fighters.
  Ranks deepen the same files, and the budget holds by construction (≤ 220).
- **CW4-P2 (knights).** Knights beyond their front count ride as ranks in the back of the wedge. 70 knights at 1000 cannot all be fighters
  inside 220. *Asked of the user; this default stands if unanswered.*
- **CW4-P3 (powers wake ranks).** Powers reach ranks by waking: every EnemyField area query wakes the ranks in its area first. The war's
  own scans use non-waking twins. Mass effects cost one wake per figure from a pool of 192.
- **CW4-P4 (Voice of God).** It compels ranks per block without waking them (kneel, halt, flee, gather), and judge wakes within its reach.
- **CW4-P5 (contact wakes).** Contact wakes ignore the budget (the spec's "always fighters"), at most 6 per block per look. Step-ups keep
  each squad's front count.
- **CW4-P6 (Capital musters).** The bench's Capital is 1000 v 250 (believers = all its people, the worst case). The gate's cap set is the
  campaign's 230.
- **CW4-P7 (the captains' table).** The table is the one in D2. Halcyon's size is told, not a row. Works = 1 + H/60, up to 4.
- **CW4-P8 (fire arrows).** Fire arrows fly the whole field (the ford's oil is 48 units from the wall). One arrow per pot, and only with 3+
  of Halcyon on it.
- **CW4-P9 (half-built works).** Stakes and barricade scale with progress. An unfinished oil pot is not there. The build stops at 20 s or
  when Halcyon is within 4.
- **CW4-P10 (the bridge).** 3 hp; fire wrecks it at once; a new crew comes 10 s after the old one dies; the timber stays where it fell.
  The countdown starts when the timber arrives.
- **CW4-P11 (later waves).** They enter from x −44, and their go time is moved earlier by the walk in, so contact times stay. Wave-1
  blocks keep 3 rank rows in the camp; the rest come as reserve columns.
- **CW4-P12 (rank drawing).** Ranks are drawn in one layer per squad: re-recorded at the clip rate, the node following the lead each frame,
  with a y-sort key at the rank row nearest the fighters.
- **CW4-P13 (crew anims).** push, haul and load are appended at the end of ANIMS and fall back to `work`.
- **CW4-P14 (gate sets).** pos, works and wall are dropped. cap and haz are added. The base median is 184 ± 20%.

## Self-review

### Spec coverage

| Spec | Task(s) |
|---|---|
| §2 A, §5.1 sizes, town losses | A1 (sizes), A2 (1 per 5) |
| §5.2 fighters and ranks, budget, step-up, powers reach ranks, bolts/arrows, our ranks | A1, A2, A3, A4 |
| §5.3 the field and the waves, ford in column, readable counts | A4; Z1 (length) |
| §5.4 morale by share, doing nothing loses | A2 (form), Z1 (tuning, gate) |
| §2 B, §6 hazards, grid, halt, go round, bridge, engines, town unchanged | B1, B2, B3; I1 (with ranks) |
| §6 Solaris re-proven | Z1 (haz set, `solaris_once`) |
| §2 C, §7 engines alive, art, the 150 cap | C1, C2, E, C3 |
| §2 D, §8 the captains, the banner and screens, built in view, half-built, fire arrows, what goes, old saves | D1, D2, D3; I1 |
| §3 anti-goals (frame rate, unhittable crowd, grind, win button, luck, slides) | Z2 bench; A3; A2/Z1; A2 CAST_CAP + Z1 haz; all (no RNG); A2/A3 |
| §9 constraints (bench, determinism, gate, heavy runs, saves, sound, launchers) | A1 (headless), Z2 (windowed), Z1 (gate), Global Constraints |
| §10 left to the builder | Numbers, the algorithms in A1/A3, the table in D2, B3's numbers, C1's curves, "Rulings this plan makes" |
| §11 acceptance 1-6 | Z2 (captures 1-5), Gate (6) |

### Types and names used across tasks (one spelling each)

- **A1:**
  - `CrusadeMuster.halcyon_size`, `host_for`, `c_front`, `h_front`, `archers_wall`, `archers_reserve`, `fighters_planned`,
    `front_override`, `FRONT_THEIRS`, `FRONT_OURS`, `FIGHTER_BUDGET`
  - `WarFormation.depth_slots`
  - `WarRanks` (State, `count_alive`, `front_of_file`, `bounds`, `in_rect`, `in_radius`, `nearest`)
  - `WarRankLayer` (`setup`, `mark_dirty`, `drawn_last`)
  - `Person.sprite_src`, `sprite_dst`
  - `WarSquad.ranks`, `rank_layer`, `front_count`, `alive_count`, `rank_world`, `ranks_bounds`
  - `WarBattalion.trail_point`
- **A2:**
  - `CrusadeDirector._dress_figure`, `wake_rank`, `rank_target`, `_on_rank_killed`
  - `WarSquad.adopt`, `step_up`
  - `WarRanks.take`, `settle_file`, `hurt`, `STEP_TIME`
  - `WarMorale.cast_began`, `CAST_CAP`, `GOD_KILL_CAP`
  - `Remains.add_value`
  - `Conquest.FALLEN_PER_BELIEVER`
- **A3:**
  - `EnemyField.rank_hosts`, `fighters_in_radius`, `fighters_in_rect`, `count_in_radius`, `wake_rect`, `wake_radius`, `compel_ranks`
  - `Crowd.park`, `unpark`
  - `WarHost` (`wake`, `look`, `fighters_now`, `fighters_steady`)
  - `WarSquad.release_to_rank`
  - `WarRanks.put_back`
- **A4:**
  - `WarField.ENTRY_X`, `entry_point`
  - `WarWallWalk.STAIRS`, `RESERVE`
  - `WarRanks.append_rows`
- **B:**
  - `hazard_area()`
  - `WarHazards` (`blocks`, `detour`, `closed`, `active`, `opened`, `ended`)
  - `WalkGrid.set_hazard`, `clear_hazard`, `hazard_count`, `cells_in_circle`, `cells_along`
  - `WarSquad.hazard_check`, `CrusadeDirector.on_lip`, `_call_bridge`
  - `WarBridge` (Stage, `left`, `hit`)
  - `WarField.TIMBER`
- **C:**
  - `cut_engine_parts.py`, `parts.json`
  - `WarRig` (`wheel_frame`, `ram_log`, `ram_jolt`, `winch`, `throw`, `chocks`, `sway`, `ramp`, `ramp_thud`)
  - `PeopleArt.has_anim`; ANIMS `push`, `haul`, `load`
- **D:**
  - `CrusadeDirector.stand_at`, `captains()`, `halcyon_near`, `bench_works`
  - report key `captains`
  - `WarCaptains.choose`, `works_count`
  - `WarWorksSite` (`progress`, `done`)
  - `WarWorks.lay`
  - harness `--captains=<at>`
- **T0:** `_lanes_begin`, `_lanes_step`, `_lanes_report` and the `_host_*` / `_hazards_*` / `_works_*` / `_engines_*` stubs.
- **Z1:** gate sets `cap`, `haz`; `--case=solaris_once`; `act_ruin_haz`; `BASE_MEDIAN=184`, `MEDIAN_DRIFT=37`.
