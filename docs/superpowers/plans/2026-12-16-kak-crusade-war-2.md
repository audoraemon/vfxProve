# KAK Crusade War 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to
> implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax. Process: `.claude/skills/kak-milestone/SKILL.md` (sonnet
> implementers through `implementer.md`, no full code here, touched references per task, everything else at landing).

**Goal:** The militia and Halcyon march and fight as battalion blocks under one banner; a 20 s deploy before the clock lets the player pick
the ford, the hill or the gate and buy stakes, oil pots and a barricade with Faith; every crusade leaves marks that are saved (veterans, fallen
believers, banners on the town's walls, the Champion's relic in the Chamber); and each crusade at a town brings Halcyon one announced new tool
(siege tower, catapult, riders, then pairs), with an answer for every god.

**Architecture:** `WarBattalion` pins 1-3 `WarSquad`s to one lead and facing through neutral Callables on the squad (`anchor`, `face_with`,
`shape_from`), so slot grids, rout, turning and escorts stay per squad. `WarDeploy` (pure) holds positions, anchors, work spots and prices;
`WarWorks` places and runs the works; `MissionDirector` gains neutral deploy virtuals that `CrusadeDirector` overrides and `Mission` shows as
the `CrusadeDeploy` panel inside intro time. `CrusadeMuster` gains a level and carves each tool's figures out of the footmen; `WarTower extends
WarRam`, `WarCatapult extends DummyEnemy`, the riders are an H10 squad. `GodSlot`/`Conquest`/`GodNight` save and settle the consequences;
screens read the same muster to show what comes.

**Tech Stack:** Godot 4.7.2 (Forward+), GDScript. Tests `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check`, `t.near`),
registered in `tests/run_all.gd` `SUITES`. Director tests build the headless War Field as `tests/test_crusade_director.gd` does.

**Spec:** `docs/superpowers/specs/2026-12-16-kak-crusade-war-2-design.md` (§ numbers below are its; rulings CW2-1 to CW2-22 in its §13).

## Global Constraints

- Worktree `C:\BURIN_NITRO\Godot\GIT\vfxProve-crusade`, branch `feat/crusade-war-2` (from `ccf4eb42`); parallel tasks run in their own
  worktrees cut from this branch (`git worktree add ../vfxProve-cw2-<task> -b feat/cw2-<task>`), merged back by the controller in the order of
  "Parallel lanes". Never push; landing (`kak-tools/stage.sh` onto `feat/staging`) is not part of this plan.
- Commands: `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`. After a new `class_name` or test file, and in every fresh
  worktree: `timeout 900 $G --headless --editor --path . --import >/dev/null 2>&1` twice (memory `godot-class-cache-import`). Focused:
  `$G --headless --path . -s res://tests/run_part.gd -- --only=<stem>` (expect `failures=0`). Suite before each commit, through the lock:
  `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "cw2: suite" -- bash tools/dev/run_suite_parallel.sh 8` (the part-2 frame-time check
  "level 5 with 220 inside" is a known flake under 8-way load: re-run that part alone before calling it a failure). References:
  `bash tools/dev/refs_check.sh --only='<regex>'` (expect `bad=0`).
- **No non-crusade reference moves.** Every new hook has a neutral default. Crusade rows are re-recorded once, in Task 2; Tasks 5 and 6 must
  leave them unchanged with the default deploy at level 1 (invariant), and Task 10 adds the new rows.
- **Halcyon's base numbers never change:** C, the shares, H1-H9 rows, morale weights. Tune in the order of spec §9 (policy and deploy first).
- **Mission rules** (spec §0, memory `kak-mission-design-lessons`): waits <= 60 s; doing nothing loses; idle <= 45 s; every god >= 2/3 on
  seeds 1-3 in every gate set; no luck (no new NightVariety draw; the riders' edge and the Champion are derived); no hidden losses (tags with
  edge arrows that count down; the stone's shadow; Deploy and Results show every number); win checks before loss checks (CW11).
- Mission and deploy text never names a power (`MissionVerbs` lint) and uses the spec's exact copy (§4, §5, §6.6).
- Scripted and windowed runs use `user://test_*` files only, never `kak_save.cfg` / `kak_settings.cfg`.
- **No march drum, no march loop, no rolling loop for the engines**: one-shot existing `Sfx.CATALOG` cues only (Task 12).
- Frame budget CW27 (spec §11). No new figure count: tool figures come out of C.
- Art: greybox first; the PixelLab lane (spec §10) runs beside the code and lands in Task 11. Code never waits for art.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Every `Ruling:` line (spec §13 and any made while building)
  goes into `docs/KAK_Crusade_War_Rulings.md` under a "Crusade War 2" heading.

## Review Focus

Inputs the spec implies that no feature test would hit by itself. Each has its test in the owning task.

1. **Old and odd saves:** no `crusades`/`trophies`/`relics`/`deploy_last` keys; an unknown town; a relic id not in `CHAMPION_IDS`; trophies
   or crusades out of range; `deploy_last` naming an unknown position or too many works. Load drops and clamps. *Task 1.*
2. **A muster too small for a tool** (8 v 24: zero line footmen) and **a pair where only one tool fits**: the second of the pair is dropped,
   and the World Map, Prepare and Deploy show exactly the tools the muster has (one function). *Task 1, Task 8.*
3. **The fallen cost on a win that crosses 90%** (the far crusade is called off, CW2) and **one that would cross 50%** (clamped). A lost
   crusade costs nothing extra. *Task 1.*
4. **Faith:** a purse smaller than a work (greyed, not buyable); quitting during the deploy (nothing paid, nothing forfeited, still
   besieged); abandoning after the clock (paid, not refunded, lost once); a run with no slot (free). Paid once, in the `in_night` write.
   *Task 7.*
5. **The opening's any-key skip** pressed during the pan must not skip the deploy; Esc during the deploy holds its countdown; the deploy
   timing out applies the current choice. *Task 7.*
6. **A battalion losing members:** a member turned by Dominion (CW-W9), a member routing (CW-L5), the crew handed out of a battalion
   (`hand_to`), the last member left; the column crossing the ford with no figure caught on the stream's edges. *Task 2.*
7. **One cast, many burns:** a cast that lights an oil pot under the tower while also striking the ram and wounding the Champion counts
   one blow on each engine (tower: two for fire) and one wound (CW-W1, CW-W1b); a pot lit inside a Sanctified ring spares the ringed. *Task 5,
   Task 6.*
8. **The tower:** wrecked while docked or mid-unbar; its crew turned while docked; its load discorded (the unbar stops while fewer than 3
   stand); docking after the battle is won (nothing happens). The load stands on the solid wall rect: no figure paths there. *Task 4, Task 6.*
9. **The catapult:** a stone in flight when the battle ends (win first); a stone on turned squads, the risen, a barricade; no target in reach
   (it holds); its emplacement for every position in all 72 layouts off the water. *Task 4, Task 6.*
10. **The riders:** arriving after the battle ended; their entry lane in the 72 layouts (the wood is on the south edge, our tents in both far
    corners); stakes hit once per rider. *Task 4, Task 6.*
11. **The level counter:** an abandoned crusade counts; two besieged towns keep separate levels; level 1 is exactly today's battle. *Task 1,
    Task 6.*
12. **Every non-crusade reference unchanged** after the Person/WarSquad/MissionDirector/TownDecor/ChamberLife hooks; `crusade_*` rows
    unchanged by Tasks 5, 6, 9, 11. *Each task's reference step.*

## Numbers

All defaults are spec §9 (every one marked tune). Names and homes:

| Constant(s) | Home |
|---|---|
| `BATTALION_SQUADS`, `BATTALION_BANNER_SCALE` | `WarBattalion`, `WarBanners` |
| `BATTALION_STAGGER` | `CrusadeDirector` (replaces the per-squad use of `WAVE_STAGGER`) |
| `DEPLOY_SECONDS` | `CrusadeDeploy` |
| `FORD_LINE`, `HILL_LINE`, `HILL_ARCHERS`, `WADE_PACE`, `WADE_BLOW`, `HILL_REACH`, `UPHILL_BOLT`, `UPHILL_PACE`, `WORKS` (prices, most), `STAKES_*`, `OIL_*`, `BARRICADE_*` | `WarDeploy` (data), `WarWorks` (behaviour) |
| `FALLEN_COST`, `TROPHY_SHOW`, `TROPHY_CAP` | `Conquest` |
| `TOOL_FOOT_MIN`, tool figures (tower crew 4 + load 8, catapult crew 3, riders 6) | `CrusadeMuster` |
| `TOWER_*`, `LAND_SECONDS`, `UNBAR_*` | `WarTower` |
| `CATAPULT_*`, `STONE_*` | `WarCatapult` |
| `RIDERS_AT`, `RIDER_ENTRY_X` | `WarRiders` |
| `TOWER_SHOCK`, `TOWER_WRECKED`, `CATAPULT_WRECKED` | `WarMorale` |

## Where the spec and the code differ (read before Tasks 2, 5 and 6)

- `WarSquad._advance()` (`war_squad.gd:228`) moves the squad's own `_lead`; a battalion member must take its lead from the battalion. The
  hook is `anchor` (empty = today); `GUARD`/`CREW` orders keep their own lead (never in a battalion).
- `WarSquad._pick_shape()` (:360) chooses COLUMN/LINE per squad; a member must take the battalion's choice (`shape_from`), or two members of
  one block would disagree.
- `_start_wave()` (`crusade_director.gd:536`) staggers squads; it must stagger battalions.
- `_spawn_ours()` (:431) hard-codes `LINE_X` placements; Task 5 replaces them with `WarDeploy.anchors(field, "gate")`, which must return
  exactly those numbers (the GATE invariant).
- `WarRam` has no notion of an obstacle on its road; the barricade needs a neutral `obstacle` Callable (Task 3).
- The Champion is named by the field's draw (`WarScenes.champion_line`, CW-M-4); CW2-15 names him from the muster when the muster says so.
- `CrusadeMuster.make()` has three arguments; the level and the Champion are new optional ones with neutral defaults (1, -1).
- `ChamberLife.MAX_PIECES` (56) caps a frame's pieces; six relics need room (Task 9 raises it with a measured draw-call check).
- The farm's solids (CW-PB1) were kept clear of the GATE line only; new anchors must be placed clear of them (CW2-7), never the farm moved.

## Parallel lanes

| Wave | Tasks (own worktree each) | Needs |
|---|---|---|
| 1 | 1 (save, consequences, escalation data), 2 (battalions), 3 (deploy and works, headless), 4 (new tools, headless) | none |
| 2 | 5 (director: deploy, our side, outcome) | 2, 3 |
| 2 | 7 (deploy phase and panel, Faith) | 1, 3 |
| 2 | 8 (screens: map, hub, Prepare, Info, Results) | 1 |
| 2 | 9 (banners on the town walls, relics in the Chamber) | 1 |
| 3 | 6 (director: escalation in the battle) | 1, 2, 4; merged after 5 (rebase on it) |
| 4 | 10 (routes, scripted deploys, gate sets, references) | 5, 6 |
| any, once art exists | 11 (art import) | 3, 4, 9; the PixelLab lane |
| last | 12 (bench, sounds, launchers, rulings, milestone gate) | all |

Merge order into `feat/crusade-war-2`: 1, 3, 4, 2 (re-records the crusade rows), 5, 7, 8, 9, 6, 10, 11, 12. Shared files merged by hand:
`tests/run_all.gd` (every task), `crusade_director.gd` (2, 5, 6), `behaviour_check.gd` (5, 6, 10), `game.gd` (7, 8), `mission.gd` (7, 9).

The **art lane** (controller, PixelLab) starts with wave 1 against spec §10's list and quality bar; it delivers sheets to
`C:\BURIN_NITRO\Godot\art_archive\crusade_2026-12-16\` (accepted and rejects) for Task 11.

---

### Task 1: Save, consequences and escalation data (review)

Spec: §5, §6.1, §9, §13 CW2-12 to CW2-18.

**Files:**
- Modify: `src/game/god/god_slot.gd`, `src/game/god/conquest.gd`, `src/game/god/god_night.gd`, `src/game/god/crusade_book.gd`,
  `src/game/war/crusade_muster.gd`, `src/game/war/war_units.gd` (H10), `src/game/war/war_formation.gd` (H10 style),
  `src/game/mission/mission_def.gd` (`trophies`, `works_faith`, `deploy_last`).
- Create: `tests/test_crusade_marks.gd` (save, consequences), `tests/test_crusade_levels.gd` (levels, tools, carve-out).
- Modify tests: `tests/test_crusade_muster.gd`, `tests/test_crusade_plan.gd` (old behaviour unchanged).

**Interfaces (produces):**
- `GodSlot`: `var crusades := {}` (town → int), `var trophies := {}` (town → int), `var relics := PackedStringArray()` (Champion ids),
  `var deploy_last := {}` (town → `{"at": String, "works": {"stakes": int, "oil": int, "barricade": int}}`); read clamps and drops (CW2-16),
  write always writes all four; `func pay_works(price: int) -> bool` (false and nothing spent if `faith < price`).
- `CrusadeBook`: `const TOOLS := ["tower", "catapult", "riders"]`; `const PAIRS := [["tower","catapult"], ["catapult","riders"], ["tower","riders"]]`;
  `const CHAMPION_IDS := ["aurelian", "benedict", "cassian", "eudora", "florian", "gratia"]` (the order of `WarScenes.CHAMPIONS`);
  `const RELICS := {id: relic words}` (spec §10 A9 names); `static func level_of(slot, town) -> int` (1 + crusades);
  `static func tools_for(level: int) -> PackedStringArray`; `static func tool_words(tool: String) -> Dictionary` (`name`, `brings`, `answer`:
  the spec §6.6 copy, verbs only); `static func champion_for(slot) -> int` (first not in `relics`, else -1);
  `muster_for(slot, town)` passes level and Champion.
- `CrusadeMuster`: `static func make(town, believers, veterans, level := 1, champion := -1)`; vars `level`, `tools: PackedStringArray` (what
  the muster can man), `champion: int`; `const TOOL_FOOT_MIN := 16`; `static func tool_figures(tool) -> Dictionary` (`{"H8": 4, "H1": 8}` etc.);
  `units[H10]`; `squads(CRUSADE_SIDE)` adds named singles with roles `tower_crew`, `tower_load`, `cat_crew`, `riders` (after `crew`), taken out of
  H1's line count. Level 1 or no tool: `squads()` returns exactly today's list.
- `WarUnits`: `const H10 := "H10"` (Halcyon Rider: spec §6.4 row, design `halcyon_rider`, stand-in the knight's), in `HALCYON`.
  `WarFormation.STYLES["H10"]` = the H4 wedge style.
- `Conquest`: `const FALLEN_COST := 1`, `TROPHY_SHOW := 6`, `TROPHY_CAP := 99`; `static func fallen_cost(slot, town, fallen: int) -> Dictionary`
  (`{"lost", "percent_before", "percent"}`; never below `ceili(pop * FALL_PERCENT / 100)`); `static func take_banners(slot, town, n) -> int`;
  `static func bear_relic(slot, champion: int) -> String` (id, or "" if out of range or held).
- `GodNight._bank_crusade` consumes outcome keys (produced by Task 5/6): `crusade.fallen` (int), `crusade.banners` (int),
  `crusade.champion_felled` (bool), `crusade.champion` (int), `crusade.deploy` (`{"at", "works", "price"}`). Order on a win: `hold` (veterans as
  today), then `fallen_cost`, then banners, then relic, then `plan_crusades` (so a cost under 90% calls the far crusade off, CW2). Always:
  `crusades[town] += 1`. The result's `crusade` dict gains `fallen`, `believers_lost`, `banners`, `trophies`, `relic`, `works_price`,
  `level_next`, `tools_next`. `_forfeit_crusade` counts the crusade too (no other new effect).
- `MissionDef`: `var trophies := 0`, `var works_faith := -1` (-1 = free), `var deploy_last := {}`. `GodNight.def_for()` sets `trophies` for the
  played town on every town night; `_crusade_def` sets `works_faith = slot.faith` and `deploy_last` for the town.

- [ ] **Step 1: Write the failing tests.** `test_crusade_marks.gd`: round-trip of the four keys on `user://test_crusade_marks.cfg`; old save
  loads empty; every odd input of Review Focus 1 dropped or clamped; `pay_works` exact and refusing; bank a win with 12 fallen at Aldermere 198
  (→ 186, CW2 then calls off the far crusade since 186 < 198 = 90%, and the result says next_in -1); a win whose cost would pass 50% is
  clamped; a loss costs nothing beyond the fall; 3 banners on a win, 0 on a loss, cap 99; relic only on a won and felled Champion, never twice,
  `champion_for` walks the six then -1; forfeit counts the crusade.
  `test_crusade_levels.gd`: `tools_for` for levels 1-13 (spec §6.1 table); Aldermere 198 at every level: C unchanged (117), H1-H9 counts
  except H1 unchanged, H1 + tool figures = today's H1, line footmen >= 16; 8 v 24 brings no tool at any level; a pair that fits one tool keeps
  the first; level 1 `squads()` equal to today's list element by element; H10 row and style present.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** No node, no RNG.
- [ ] **Step 4: Run** both plus `test_crusade_plan`, `test_crusade_muster`, `test_god_slot`, `test_conquest`, `test_god_night`. `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|warning_none_1|lamb_play_1|crusade_night_ruin_play_1)$'`: OK (the crusade row
  must not move: level 1 and no new outcome key change the battle). Suite. Commit
  `feat: Crusade War 2 data: saved marks of a crusade, the fallen's cost, banners, relics and Halcyon's level`.

### Task 2: Battalion blocks (review)

Spec: §3, CW2-1 to CW2-4. Hard rule: keep `WarFormation` and CW-L1-L10.

**Files:**
- Create: `src/game/war/war_battalion.gd`, `tests/test_war_battalion.gd`.
- Modify: `src/game/war/war_squad.gd` (hooks), `src/game/war/war_banners.gd`, `src/game/mission/crusade_director.gd` (grouping after spawn,
  waves by battalion, release on turn/rout/hand_to), `tools/dev/refs/references.tsv` (the 42 `crusade_*` rows re-recorded).

**Interfaces (produces):**
- `WarSquad`: `var anchor := Callable()` (→ Vector2 lead), `var face_with := Callable()` (→ Vector2 facing), `var shape_from := Callable()` (→
  `WarFormation.Shape`); all empty = today, byte for byte. `func in_battalion() -> bool`.
- `class_name WarBattalion extends RefCounted`: `const BATTALION_SQUADS := 3`; `static func plan(entries: Array[Dictionary]) -> Array[PackedInt32Array]`
  (pure: groups of indices into the muster's `squads()` list, by unit, role and wave per spec §3.2; singles never grouped);
  `static func make(members: Array[WarSquad]) -> WarBattalion`; `var facing: Vector2`; `func lead() -> Vector2`; `func arrangement() -> int`
  (`COLUMN` or `ABREAST`); `func order(o: WarSquad.Order, at: Variant)`; `func step(delta: float)`; `func members() -> Array[WarSquad]`;
  `func release(sq: WarSquad)`; `func alive() -> int`; `func centre() -> Vector2`; `func banner_carrier() -> Person`; `func offset_of(sq) -> Vector2`.
  Holds no reference from squad to battalion (the squad's Callables capture it; `release` clears them) so no RefCounted cycle leaks.
- `CrusadeDirector`: `var battalions: Array[WarBattalion]`; `const BATTALION_STAGGER := 28.0`; `_routes` keyed by battalion or plain squad;
  `func block_of(sq: WarSquad) -> WarBattalion` (null if none).
- `WarBanners`: one banner per battalion at `BATTALION_BANNER_SCALE`; plain squads keep `BANNER_MIN`.

- [ ] **Step 0: Bench before.** A quiet-machine pair on `ccf4eb42` (`--mission=crusade --bench --bench-after=185`, DAY and NIGHT, Capital
  muster) and Aldermere's, kept in `.superpowers/sdd/2026-12-16-cw2/bench-before.txt`, plus a `--bench-prof` of one DAY run (spec §11: the 1% low
  is already thin).
- [ ] **Step 1: Write the failing tests.** `test_war_battalion.gd`: `plan()` on Aldermere's and the Capital's musters gives exactly the
  groups of spec §3.2 (Halcyon 3+3 footmen, 2 crossbows, pikes alone at Aldermere; 3+3+2, 2, 2 at the Capital; ours: the spears; flagellants,
  brawlers, singles, crews, guard, knights never); member offsets abreast differ by the member widths plus one `gap_x`, in column by depths plus
  one `gap_y`; headless march (the test_war_squad rig) of a 3-member battalion: mean slot error over all its figures <= 0.6 (CW-L10 bound) after
  settling; the column crosses the ford with every figure past x -6 within the time a lone squad takes + 10%; a member turned, routed or
  handed off leaves and the others close up centred; the last member alone behaves as a plain squad; with all hooks empty a lone squad's
  positions match today's for 30 s (checksum).
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** No allocation per frame in `step`; offsets recomputed only on membership change.
- [ ] **Step 4: Run** it plus `test_war_squad`, `test_war_formation`, `test_crusade_director`, `test_war_scenes`. `failures=0`. Capture far
  zoom and zoom 1 in both looks (`--shots-at=60,150 --out=...`) and look: blocks under one banner, no seam, the column on the march.
- [ ] **Step 5: Gate (base set)** `crusade_gate.sh --type=<t> --save=<dir>` for the six types (one with `--with-none`), then `--judge`:
  6/6 both looks, none 6/6 lost, median 150-240 s. A failure is fixed by `BATTALION_STAGGER` and the policies, never Halcyon. Then re-record the
  42 `crusade_*` rows (`refs_record.sh --only='^crusade_'`), outcome flips listed in the commit message. `refs_check --only='^(digest|crowd_check|lamb_play_1)$'`
  OK. Bench pair after (same command), recorded beside the before. Suite. Commit `feat: battalion blocks: squads march and fight as one block under one banner`.

### Task 3: Deploy positions and field works, headless (review)

Spec: §4.2, §4.3, CW2-6 to CW2-11.

**Files:**
- Create: `src/game/war/war_deploy.gd`, `src/game/war/war_works.gd`, `tests/test_war_deploy.gd`, `tests/test_war_works.gd`.
- Modify: `src/game/war/war_ram.gd` (neutral `obstacle`), `src/game/mission/mission_director.gd` (neutral deploy virtuals).

**Interfaces (produces):**
- `class_name WarDeploy extends RefCounted` (pure): `const AT := ["gate", "ford", "hill"]`; `const DEFAULT := {"at": "gate", "works": {}}`;
  `const WORKS := {"stakes": {"faith": 10, "most": 1}, "oil": {"faith": 8, "most": 2}, "barricade": {"faith": 20, "most": 1}}`;
  `static func valid(d: Dictionary) -> Dictionary` (clamped copy, unknown keys dropped, unknown position → gate);
  `static func price(d: Dictionary) -> int`; `static func anchors(field: WarField, at: String) -> Dictionary` (`line`, `facing`, `line_span`,
  `archers`, `brawlers`, `prophet`, `veterans`); `static func host_target(field, at, lane: int) -> Vector2`;
  `static func work_spots(field, at) -> Dictionary` (`stakes`: PackedVector2Array of 2 ends, `oil`: Array[Vector2] of 2, `barricade`:
  PackedVector2Array of 2 ends); `static func perks(at) -> Dictionary` (`wade` / `hill` numbers or {}); `static func words(at) -> Dictionary`
  (`name`, `gives`, `costs`: the panel's verbs-only lines, spec §4.2).
- `class_name WarWorks extends Node2D`: `func setup(field: WarField, deploy: Dictionary) -> WarWorks`; `func pace_mult(p: Person, halcyon: bool) -> float`;
  `func touch(p: Person) -> float` (the stake hurt this figure takes now, once per figure, mounted only; also sets its halt);
  `func light_near(at: Vector2, cast_no: int) -> Array` (patches lit: `{"at", "r", "cast"}`); `func lit() -> Array`; `func holds(engine_s: float, road: PackedVector2Array) -> bool`;
  `func strike_barricade() -> bool` (true when it breaks); `func standing() -> Dictionary`. One batched draw for stakes and pots, one y-sorted
  barricade child; greybox shapes until Task 11.
- `WarRam`: `var obstacle := Callable()` (→ bool, "held here"; empty = today); while held it strikes the obstacle at `RAM_STRIKE` and calls
  `obstacle_struck` (signal) instead of rolling.
- `MissionDirector` (neutral, every other director unchanged): `func wants_deploy() -> bool` (false), `func deploy_options() -> Dictionary` ({}),
  `func apply_deploy(_d: Dictionary) -> void` (no-op), `func deploy() -> Dictionary` ({}), `func deploy_ghosts() -> Array` ([]).

- [ ] **Step 1: Write the failing tests.** `test_war_deploy.gd`, over `WarField.combinations()` (72) x 3 positions: every anchor and
  every figure slot of our blocks (from `WarFormation.slots` of the Aldermere and Capital musters) off `WarFieldCity`'s blockers (stream, wood,
  tents, wall, `WarFarm.solids()`), off the ford's water; FORD's line faces west at `ford_y`; HILL's archers inside `HILL`; GATE's anchors equal
  today's numbers exactly (`LINE_X` 31, +1.5, +2.5, `LINE_X - VET_FRONT`, +3); every barricade crosses the ram's road; every oil spot on an
  engine path or the dock; stakes before the line; `valid`/`price`/`DEFAULT`; `words` pass the verbs lint (no power name).
  `test_war_works.gd`: stakes slow a footman, hurt a mounted figure 2.0 once and halt it 1.5 s, spent after 6; oil lights only within 1.5 and
  carries the cast number; a stub ram on a road with a barricade stops for exactly three strikes and then rolls on; figures cross it at x0.5;
  with no works nothing changes; the ram with an empty `obstacle` checksums as today.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** If a farm solid blocks an anchor, move the anchor (CW2-7) and say which in the report.
- [ ] **Step 4: Run** both plus `test_war_field`, `test_war_ram` (or the ram's director tests), `test_mission_director`. `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|lamb_play_1|crusade_night_ruin_play_1)$'`: OK. Suite. Commit
  `feat: the deploy's positions and field works (data and behaviour, headless)`.

### Task 4: Halcyon's new tools, headless: siege tower, catapult, riders (review)

Spec: §6.2-§6.4, §8, CW2-19 to CW2-21.

**Files:**
- Create: `src/game/war/war_tower.gd`, `src/game/war/war_catapult.gd`, `src/game/war/war_riders.gd`, `tests/test_war_tower.gd`,
  `tests/test_war_catapult.gd`, `tests/test_war_riders.gd`.
- Modify: `src/game/war/war_shots.gd` (`Kind.STONE`, an arc), `src/game/war/war_marks.gd` (`add_shadow(at, r, until)`, `set_ghosts(list)`
  for Task 5's deploy preview; both in the existing batched draw).

**Interfaces (produces):**
- `class_name WarTower extends WarRam`: `func setup_tower(field: EnemyField, parent: Node, road: PackedVector2Array, dock: Vector2, crowd: Crowd) -> WarTower`
  (the road to the last bend, then the leg to the dock); consts `TOWER_BLOWS`, `TOWER_ARRIVE`, `TOWER_NEW_CREWS`, `LAND_SECONDS`, `UNBAR_SECONDS`,
  `UNBAR_MIN`, `UNBAR_BLOWS`; `var load_provider := Callable()` (→ Array[Person], the load to stand on the wall walk), `var unbar_counts := Callable()`
  (Person → bool: counts toward the unbar); signals `docked`, `landed(load)`, `unbarred(blows: int)`, `tower_wrecked`; `func take_blow(kind) -> bool`
  (fire kinds two, one per cast through `cast_serial`); `func eta() -> float`; `func unbar_left() -> float`; `func tag_words() -> String`.
  It never strikes the gate itself; the unbar is a signal the director turns into gate blows.
- `class_name WarCatapult extends DummyEnemy`: `static func emplacement(field: WarField, line_centre: Vector2) -> Vector2` (pure);
  `func setup(field: EnemyField, parent: Node, road: PackedVector2Array, at: Vector2, crowd: Crowd) -> WarCatapult`; `var crew: Array[Person]`,
  `var new_crew_provider`, `var target_provider := Callable()` (→ Vector2 or INF), `var hurt_at := Callable()` (Vector2, float r, float hurt),
  `var turned := false`; consts `CATAPULT_*`, `STONE_*`; signals `throw_warned(at: Vector2, eta: float)`, `stone_landed(at: Vector2)`,
  `catapult_wrecked`; `take_blow`, `blows_left`, `next_in() -> float`, `tag_words() -> String`; a held crewman (`p.held` or the director's rule
  through `crew_free: Callable`) does not count as crew.
- `class_name WarRiders extends RefCounted` (pure): `const RIDERS_AT := 120.0`, `const RIDER_ENTRY_X := 22.0`; `static func entry(field) -> Dictionary`
  (`edge` "NORTH"/"SOUTH" opposite `field.flank_north()`, `from` (on the map edge), `lane`: PackedVector2Array to our side).
- `WarShots.Kind.STONE`; `WarMarks.add_shadow()`, `set_ghosts()` (rings and work outlines, cleared with `[]`).

- [ ] **Step 1: Write the failing tests.** Tower: unhindered on Aldermere's road (all 72 layouts) docks at `TOWER_ARRIVE` ± 5 s from a start at 84 s;
  three blows wreck it, a fire blow counts two, two burns of one cast count once; below 2 crew it stands, one fresh crew after 20 s, then it
  stands for good; docking emits `docked`, `landed` after 6 s, the unbar counts only while 3 count, emits `unbarred(4)` once; wrecked while
  docked stops the countdown; the load positions are on the wall walk and never asked to path.
  Catapult: `emplacement` for line centres (31, 0), (-6.5, ±8), (9, -10.5) in all 72 layouts is off the water and the ford, on or beside the road;
  a throw every 14 s once emplaced; `throw_warned` 2.5 s before `stone_landed` at the same point; `hurt_at` called with r 1.6 and 1.5; two
  blows wreck it; no target → no throw; `turned` asks the provider for Halcyon's point.
  Riders: `entry` is the side opposite the knights' flank in all 72 layouts; the lane is clear of the wood, hill, tents, farm solids and the wall.
  Marks and shots: the new kinds add no node and no draw call (the existing layers' draw counts unchanged in a headless count).
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** Greybox drawing (a box tower with a cloth roof, a frame and arm) until Task 11; `_faces_left` as the ram.
- [ ] **Step 4: Run** the three plus `test_war_ram` and `test_war_marks` (or their director tests). `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crusade_night_ruin_play_1)$'`: OK. Suite. Commit
  `feat: Halcyon's new tools: the siege tower, the catapult and the riders' entry (headless)`.

### Task 5: The director: deploy, our side and the outcome (review)

Spec: §4, §5 (outcome keys), §8 (oil), CW2-5 to CW2-11, CW2-13 to CW2-15. Needs 2, 3.

**Files:**
- Modify: `src/game/mission/crusade_director.gd`, `tools/dev/behaviour_check.gd` (`--deploy=<gate|ford|hill|auto>`, `--works=<stakes,oil,oil,barricade>`,
  case `none_works`), `tests/test_crusade_director.gd`.

**Interfaces:**
- Consumes: `WarDeploy`, `WarWorks`, `WarRam.obstacle`, `WarMarks.set_ghosts` (Task 4; if 4 is not merged yet, ghosts are skipped behind
  `has_method`), `WarBattalion`.
- Produces on `CrusadeDirector`: `wants_deploy()` true; `deploy_options()` (`{"positions": [{"at", "words"}], "works": WarDeploy.WORKS,
  "faith": def.works_faith, "default": def.deploy_last or WarDeploy.DEFAULT, "host", "veterans", "veteran_cap", "fallen_cost", "town",
  "town_percent", "level", "tools", "banners"}`); `apply_deploy(d)` (validated; re-places our battalions and singles at `WarDeploy.anchors`,
  places `WarWorks`, sets ghosts; callable any number of times before the clock, the last stands; after the clock it is refused);
  `deploy()`; `deploy_ghosts()`. Perks: `_aura_halcyon` gives `WADE_BLOW` in the ford rect and `UPHILL_BOLT` to a crossbow whose foe stands on
  the hill; a pace rule gives `WADE_PACE`/`UPHILL_PACE`/stakes; hill archers get `+HILL_REACH`. Halcyon's route `to` is `WarDeploy.host_target`.
  `cast_begin` lights oil (`WarWorks.light_near`, the cast's number); the barricade is every engine's `obstacle`.
- `report()` gains `fallen` (our figures killed by Halcyon, the Prophet in, turned and risen out), `banners` (bearers felled or turned, counted
  only if won), `deploy` (`{"at", "works", "price"}`). (`champion` and `champion_felled` come in Task 6.)

- [ ] **Step 1: Write the failing tests.** apply each position: our squads' leads at the anchors, battalion intact; apply twice, the last
  stands; an invalid deploy clamps; after the clock refused; GATE + no works equals today's start positions exactly; works placed at
  `work_spots`; a cast within 1.5 of a pot lights it with that cast's number and one ram blow at most; the barricade holds the ram three strikes;
  perks change pace and blows only inside their rects; `fallen` counts a Halcyon kill and not a god kill (CW-W8) nor a turned figure;
  `banners` counts a turned bearer.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_war_deploy`, `test_war_works`, `test_war_battalion`. `failures=0`.
- [ ] **Step 5: Invariant and smoke.** `refs_check --only='^crusade_'`: `bad=0` (default deploy reproduces Task 2's rows). Smoke (not
  judged): `behaviour_check --scenario=crusade --case=play --god=ruin:1 --deploy=ford --seed=1` and `--god=veil:1 --deploy=hill`, and
  `--case=none_works --deploy=hill`: print outcomes. Suite. Commit `feat: the crusade's deploy wired: positions, works, perks and the outcome's marks`.

### Task 6: The director: Halcyon's tools in the battle (review)

Spec: §6, §8, CW2-17 to CW2-21. Needs 1, 2, 4; rebase on 5 before merging.

**Files:**
- Modify: `src/game/mission/crusade_director.gd`, `src/game/war/war_morale.gd` (`tower_docked()`, `tower_wrecked()`, `catapult_wrecked()`),
  `src/game/war/war_scenes.gd` (`champion_line_at(i)`), `src/game/mission/crusade_info.gd` (spots `tower`, `catapult`, `riders`),
  `tools/dev/behaviour_check.gd` (`--crusade-level=N` on the dev muster; probe targets for spec §8), `tests/test_crusade_director.gd`,
  `tests/test_crusade_tools.gd` (new).

**Interfaces:**
- Consumes: `muster.level`, `muster.tools`, `muster.champion`, the `tower_crew`/`tower_load`/`cat_crew`/`riders` squads (Task 1); `WarTower`,
  `WarCatapult`, `WarRiders`, `WarShots.Kind.STONE`, `WarMarks.add_shadow` (Task 4).
- Produces: the tower leaves with wave 2, the catapult rolls with wave 2 to `WarCatapult.emplacement(field, our line centre)`, the riders ride
  in at `RIDERS_AT` from `WarRiders.entry` with the 8 s telegraph (CW-M-3's pattern: horn, plume, banner "RIDERS ON THE %s EDGE"); tags
  "TOWER - WALL IN %d" / "UNBARRING %d", "CATAPULT - NEXT %d", "RIDERS %d", edge-arrowed; the unbar strikes the gate `UNBAR_BLOWS`; stones hurt
  ours through `hurt_at` (a crusader blow); engines never picked by the militia (`prefer` → `SKIP_RANK` for every engine crew); one cast one
  blow across ram, tower and catapult (CW-W1); field rules of spec §8 (`refusal_for` Skylift on tower and catapult, `ember_target` /
  `blight_target` take the nearest engine, Leaving holds the tower, a held crewman cannot load, whisper on a tower or catapult crewman turns
  the crew, the riders' captain turns the riders, a turned catapult crew aims at Halcyon's densest block, discorded load does not count).
  `report()` gains `champion` (index used) and `champion_felled`. The Champion's banner names `muster.champion` when >= 0.
  `deploy_options().tools` lists `muster.tools`.

- [ ] **Step 1: Write the failing tests** (`test_crusade_tools.gd`, the headless field with `--crusade-level` musters): level 1 spawns no tool
  (and checksums as Task 5's); level 2 a tower that docks and unbars 4 blows unhindered; level 3 a catapult that emplaces off the water and
  throws at our largest block with a shadow first; level 4 six riders from the right edge at 120 s after a banner at 112 s; levels 5-7 the
  pairs; the 8 v 24 muster no tool at level 6; one Ember on a pot under the tower: two tower blows, no ram blow unless the ram is in it, one
  wound; Skylift on the tower refused before payment; a whisper on a tower crewman turns the crew (success only, CW-W9d); a stone during the
  winning step: won; riders after the win: none spawn.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** Then run the power probe for every type on a level-7 field (`crusade_probe.sh` with the new targets) and write the
  per-key table into the task report; any misbehaviour gets a field rule (never a new ability) and a ruling.
- [ ] **Step 4: Run** it plus `test_crusade_director`, `test_war_tower`, `test_war_catapult`, `test_war_riders`. `failures=0`.
- [ ] **Step 5: Invariant.** `refs_check --only='^crusade_'`: `bad=0` (level 1 untouched). Suite. Commit
  `feat: Halcyon escalates: the siege tower, the catapult and the riders on the War Field`.

### Task 7: The deploy phase and its panel; Faith at the clock (review)

Spec: §4.1, §5 (shown numbers), CW2-5, CW2-8, CW2-11. Needs 1, 3.

**Files:**
- Create: `src/game/ui/crusade_deploy.gd`, `tests/test_crusade_deploy_ui.gd`.
- Modify: `src/game/mission.gd` (the deploy inside intro time after the opening lines; harness path), `src/game/game.gd` (`_on_clock_started`
  pays `WarDeploy.price` through `GodSlot.pay_works` and writes `deploy_last`, in the one `_write_god()`; `--show=crusade-deploy`).

**Interfaces:**
- Consumes: `MissionDirector.wants_deploy/deploy_options/apply_deploy/deploy/deploy_ghosts` (Task 3; Task 5's real answers once merged),
  `GodSlot.pay_works`, `deploy_last`, `MissionDef.works_faith` (Task 1), `CrusadeBook.tool_words`.
- Produces `class_name CrusadeDeploy extends Control`: `const DEPLOY_SECONDS := 20.0`; `func setup(options: Dictionary) -> CrusadeDeploy`;
  `signal changed(d: Dictionary)` (Mission calls `apply_deploy`), `signal ready(d: Dictionary)`; `func choice() -> Dictionary`;
  `func seconds_left() -> float`; `func hold(on: bool)` (pause); keys: 1/2/3 positions, Q/W/E works (oil steps 0-1-2), Enter/Space Ready.
  Layout in the 640 x 360 design frame (memory `kak-ui-resolution`): position column with `WarDeploy.words`; works with price and Faith left
  (unaffordable greyed); "HALCYON BRINGS" with each tool's `brings` and `answer`; "YOUR HOST" (host, veterans and cap, "Each who falls costs 1
  believer of <town> (now P%)", banners on the walls); the countdown and Ready.
- `Mission`: `signal deploy_done(d: Dictionary, price: int)`; `func deploy_open() -> bool`; scripted runs and the harness never show the panel
  (they `apply_deploy` from the command line before the clock); the opening's any-key skip does not reach the panel.

- [ ] **Step 1: Write the failing tests.** Panel words pass the verbs lint; Faith arithmetic and greying; keys; countdown reaching 0 emits
  `ready` with the current choice; Ready at 0.1 s starts; the any-key skip during the pan leaves the deploy up; Esc holds the countdown;
  a Game-level test on `user://test_cw2_deploy.cfg`: clock start pays once and writes `deploy_last` and `in_night` in one write; leaving during the
  deploy pays nothing and the town is still besieged; abandon after the clock does not refund; `works_faith == -1` pays nothing.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_hud`, `test_crusade_ui`, `test_pause_menu`, `test_mission_flow` (or their current names). `failures=0`.
  Windowed `--show=crusade-deploy` captures at 1280 x 720 and 1920 x 1080, looked at (memory `kak-ui-resolution`: real captures).
- [ ] **Step 5: References** `--only='^(digest|crowd_check|lamb_play_1|crusade_night_ruin_play_1)$'`: OK (scripted runs skip the panel).
  FLOW alone only if the shared intro path changed for other missions (it must not). Suite. Commit `feat: the crusade's deploy phase and panel; works paid when the clock starts`.

### Task 8: Screens: World Map, hub, Prepare, Info Panel, Results (review)

Spec: §5 (shown), §6.6. Needs 1.

**Files:**
- Modify: `src/game/ui/world_map.gd` (`battle_symbol(id)` gains `tools`; glyphs drawn procedurally beside the swords; `crusade_plate_line`,
  `info_lines`), `src/game/ui/hub_status.gd` (`crusade_words` "- it brings ..."), `src/game/ui/prepare_screen.gd` (rows BRINGS, COST),
  `src/game/ui/results_screen.gd` (`_crusade_lines`: fallen and believers, banners, relic, works spent, the next crusade and what it brings),
  `src/game/mission/mission_info.gd` (cards tower, catapult, riders, works, shown only when present), `src/game/game.gd` (`--show` names
  `world-crusade-lv2`, `world-crusade-lv6`, `prepare-crusade-lv3`, `results-crusade-won-marks`, `results-crusade-lost-lv4`),
  `tests/test_crusade_ui.gd`.

**Interfaces:**
- Consumes: `CrusadeBook.level_of`, `CrusadeBook.muster_for(slot, town).tools` (the one answer, Review Focus 2), `tool_words`, the bank
  result's new `crusade` keys (Task 1).
- Produces: words exactly as spec §5 and §6.6; glyphs inside the symbol rect rules of CW-U3 (clear of every other spot, plate, title, Back).

- [ ] **Step 1: Write the failing tests.** Each line per level and state (held, warned, besieged); a pair cut to one tool shows one; Results
  for a won crusade with 12 fallen, 3 banners and a relic, and one whose cost called off the next crusade ("No crusade until..."); a lost one
  shows no fallen-cost line; Info cards only for tools present; verbs lint.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_world_map`, `test_results_screen`, `test_prepare_screen`, `test_info_panel`, `test_mission_book`. `failures=0`.
  Windowed `--show=` captures of each new name, looked at.
- [ ] **Step 5: References** `--only='^(digest|crowd_check)$'`: OK. Suite. Commit `feat: what Halcyon brings and what a crusade cost, on the map, Prepare and Results`.

### Task 9: Banners on the town walls, relics in the God's Chamber (review)

Spec: §5 (banners, relic), CW2-14, CW2-15. Needs 1.

**Files:**
- Modify: `src/game/town/town_decor.gd` (banners after the ship, no generator), `src/game/town/city_def.gd` (neutral
  `trophy_spots() -> Array[Vector2]`), `src/game/town/cities/aldermere_city.gd` and `capital_city.gd` (spots on their walls by the gates),
  `src/game/mission.gd` (hands `def.trophies` to the decor before `Town.build`, reset after), `src/game/ui/chamber_life.gd` (`state()` gains
  `relics`; pieces on the wall layer at `RELIC_SHELF` rects; `MAX_PIECES` raised by six with a measured draw count), `src/game/ui/god_chamber.gd`
  (hover line "Relics: <names>"), tests `tests/test_town_trophies.gd`, `tests/test_chamber_life.gd`.

**Interfaces:**
- Produces: `TownDecor.trophies := 0` (static, neutral), `CityDef.trophy_spots()`, `ChamberLife.RELIC_SHELF: Array[Rect2]` (six, chosen against
  the painting beside the trophy cups at about (489-549, 77) and recorded in the report), greybox drawing (a hung cloth rect with a gold disc; a
  small relic silhouette) until Task 11.

- [ ] **Step 1: Write the failing tests.** Trophies 0: the decor list is identical (count and order) to today's on both towns; trophies 9:
  exactly `TROPHY_SHOW` (6) more pieces, last, on wall spots, no generator call (a spy rng untouched); the Capital's ship still last before them;
  chamber state with 0, 1 and 6 relics; pieces inside the frame and off the stations' hover rects; a frame's pieces <= the new `MAX_PIECES`.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_town_decor`, `test_city`, `test_god_chamber`. `failures=0`. Windowed captures: Aldermere and the Capital
  with 6 banners (`--show` with a test slot), the Chamber with 6 relics, looked at.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|lamb_play_1|warning_none_1|capital_.*_1)$'`: OK (no town row moves). Suite.
  Commit `feat: captured banners hang on the town's walls; the Champions' relics rest in the Chamber`.

### Task 10: Routes, scripted deploys, gate sets and references (review)

Spec: §0, §6.5, §7.1, §15, CW2-22. Needs 5, 6.

**Files:**
- Modify: `tools/dev/routes/crusade.gd`, `tools/dev/crusade_gate.sh`, `tools/dev/behaviour_check.gd` (`--deploy=auto` reads `deploy_for`),
  `tools/dev/refs/references.tsv` (59 new rows), `tests/test_crusade_routes.gd`.

**Interfaces:**
- Produces in `routes/crusade.gd`: `static func deploy_for(type: String, level: int) -> Dictionary` (spec §7.1 table, `WarDeploy.valid`);
  per type, answers to each tool inside the existing `act_<type>` (priority: an unbar running, a tower with ETA under 60 s, the catapult
  emplaced, riders tagged; then today's routes); every cast aimed at a live crusader, engine or pot (CW-G1b), Tier 1 keys only.
- `crusade_gate.sh`: `--deploy=<gate|ford|hill|auto>` (default `gate`), `--level=N` (default 1), `--case=none_works`; saves
  `crusade.<type>.<look>[.<deploy>][.lv<N>].txt`; `--judge=<dir> --set=base|pos|works|lv|all` prints one line per set:
  `crusade_gate set=base pass=K/6 none_lost=K/6 median=S PASS|FAIL`, `set=pos:ford ...`, `set=pos:hill ...`, `set=works lost=K/9 PASS|FAIL`,
  `set=lv:N ...`. Position and level runs use DAY on odd seeds, NIGHT on even (CW2-22).
- Reference rows (seed 1 of every new case): `crusade_pos_{ford,hill}_{none,<type>_play}_1` (14), `crusade_pos_{gate,ford,hill}_noneworks_1`
  (3), `crusade_lv{2..7}_{none,<type>_play}_1` (42). The 42 base rows stay as Task 2 recorded them.

- [ ] **Step 1: Write the failing test.** `deploy_for` is valid for every type and level 1-13 and costs at most 46; policies use only
  `GodTree.keys_for(type, 1)`; no filler (by effect); `act_none` casts nothing; none uses `WarDeploy.DEFAULT`.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement** the deploys, the tool answers and the gate sets.
- [ ] **Step 4: Gate** through the lock, one type and one set per call, each under 10 minutes
  (`heavy.sh --slots=3 "cw2: gate <set> <type>" -- bash tools/dev/crusade_gate.sh --type=<t> --deploy=<d> --level=<n> --save=<dir> [--with-none]`),
  then `--judge=<dir> --set=all`. Expected: base 6/6 both looks, none 6/6 lost, median 150-240 s; pos:ford and pos:hill 6/6, none lost; works
  lost 9/9; lv:2-7 each 6/6, none lost; idle <= 45 s everywhere. A FAIL is fixed in the policy or the deploy table first, then spec §9's
  order, each change and its reason a ruling. (About 177 runs beyond the base 42.)
- [ ] **Step 5: References** record the 59 rows (`refs_record.sh`), then `refs_check --only='^crusade_'`: `bad=0`. Suite. Commit
  `feat: Crusade War 2 gate: deploys for every god, answers to every tool, position and level rows`.

### Task 11: Art import (review; blocked until the art lane delivers)

Spec: §10. Needs 3, 4, 9 and the accepted sheets.

**Files:**
- Modify: `tools/dev/make_people_atlas.py` input list (H10 rider and captain into the 48 px war atlas), `src/environment/art/people_art.gd`
  (designs `halcyon_rider`, `halcyon_rider_captain`, drop their stand-ins), `src/game/war/war_tower.gd` / `war_catapult.gd` (object sheets, the
  ram's `_draw_sprite` pattern), `src/game/war/war_field_atlas.gd` + `assets/pixellab/warfield/atlas.*` (stakes, oil pot unlit/lit, barricade
  whole/broken), town banner sprites, `assets/chamber/life/relic_<id>.png` (+ `ChamberLife.FILES`), the import check (no key green in any Halcyon
  or works frame; Task 12 of CW1's checker extended).
- Tests: `test_war_atlas` (new designs and cells), `test_war_figures` (riders' frames and facings), `test_chamber_life` (files exist).

- [ ] **Step 1: Review** every sheet against spec §10's bar at 1x and zoomed; record ACCEPTED or WEAK per asset with the reason in
  `.superpowers/sdd/2026-12-16-cw2/art-report.md`; send WEAK back to the lane (up to 2 re-rolls).
- [ ] **Step 2: Import** and run the tests above. `failures=0`.
- [ ] **Step 3: Captures** (windowed, both looks, zoom 1 and the far zoom): the tower rolling and docked, the catapult throwing, riders charging,
  works placed, banners on both towns' walls, the relic shelf; looked at against the bar.
- [ ] **Step 4: References** `--only='^crusade_'` and `^(digest|crowd_check)$`: `bad=0` (art draws only). Suite. Commit
  `feat: Crusade War 2 art: siege tower, catapult, riders, field works, captured banners, Champion relics`.

### Task 12: Bench, sounds, launchers, rulings and the milestone gate (review: opus milestone review follows)

Spec: §11, §15, §0. Needs all.

**Files:**
- Modify: `src/game/war/war_sound.gd` (one-shot kinds: tower leaves, tower docks, unbar, catapult throw, stone lands, riders' horn and hooves;
  existing `Sfx.CATALOG` cues only, no loop, no drum), `src/game/mission/crusade_director.gd` (emit them), `docs/KAK_Crusade_War_Rulings.md`
  ("Crusade War 2": spec §13 plus every ruling made while building), launchers in `Desktop\KAK Test Builds` ("Play - Crusade Deploy.bat",
  "Play - Crusade Level 2.bat" ... "Level 7", on `user://test_play.cfg`, `--play=crusade --crusade-level=N --god=<type>`).
- Tests: `test_war_sound` (each kind maps to an existing cue; no kind loops).

- [ ] **Step 1: Sounds** and their test. `failures=0`.
- [ ] **Step 2: Bench** on a quiet, plugged-in machine with `--always-on-top --disable-vsync --bench-after=185` (no other Godot running): Aldermere;
  crusade level 1 (against Task 2's before); the Capital muster with every work at levels 5, 6 and 7, DAY and NIGHT. Pass: CW27 (median <= 110%
  of Aldermere, 1% low > 60 fps, draw calls <= Aldermere's) in every row. Over budget: profile first, cut per-figure cost before counts.
- [ ] **Step 3: Whole gate** `--judge=<dir> --set=all` from Task 10's saved lines re-run on the merged tree; `refs_check` all rows `bad=0`.
- [ ] **Step 4: Rulings** collected; spec §0 table checked line by line in the report.
- [ ] **Step 5: Suite.** Commit `feat: Crusade War 2 sounds, bench and launchers`.

## Gate (what "done" means for the milestone)

- All suites green; no non-crusade reference row moved; the 42 base rows re-recorded once in Task 2 and unchanged since; the 59 new rows OK.
- `crusade_gate.sh --judge --set=all`: base 6/6 both looks, none 6/6 lost, median 150-240 s; FORD and HILL 6/6 with none lost; none_works lost 9/9;
  levels 2-7 6/6 each with none lost; idle <= 45 s everywhere.
- Bench within CW27 at level 1 and at levels 5-7 on the Capital with every work, both looks.
- Captures looked at: blocks under banners at the far zoom; the deploy panel at two resolutions; each tool; banners on both towns; the relic
  shelf.
- Every `Ruling:` in `docs/KAK_Crusade_War_Rulings.md`; the user's answers to spec §14 copied there when they come.

## Self-review

### Spec coverage

| Spec | Task(s) |
|---|---|
| §0 rules table | 10 (gate sets), 12 (line-by-line check) |
| §3 battalions (grouping, arrangement, movement, leaving, banner, waves) | 2 |
| §4.1 deploy flow, default, Faith at the clock | 7 (flow, Faith), 5 (apply), 3 (virtuals), 1 (`pay_works`, `deploy_last`) |
| §4.2 positions, perks, anchors clear of the farm | 3 (data, tests), 5 (wired) |
| §4.3 works | 3 (behaviour), 5 (oil in `cast_begin`, barricade obstacle), 11 (art) |
| §5 consequences (veterans, fallen, banners, relic, counts, last deploy) | 1 (save, settle), 5 (`fallen`, `banners`), 6 (`champion`), 8 (shown), 9 (town, Chamber) |
| §6.1 levels and the carve-out | 1 |
| §6.2-§6.4 tower, catapult, riders | 4 (headless), 6 (in battle) |
| §6.5 counterplay per god | 6 (field rules), 10 (policies prove it) |
| §6.6 telegraph and screens | 6 (tags, banners), 8 (map, Prepare, Info), 7 (Deploy) |
| §7 routes, scripted deploys, playstyles | 10 |
| §8 powers on new objects | 6 (rules and probe) |
| §9 numbers | Numbers table above; homes per task |
| §10 art | art lane + 11 |
| §11 frame budget | 2 (before/after), 12 (binding) |
| §13 rulings | each task; collected in 12 |
| §14 open questions | the controller asks the user before Task 1 merges (Q1-Q3 change `tools_for`/`level_of`, Q4 `fallen_cost`, Q5 `WarWorks` lifetime); defaults stand if unanswered |
| §15 tests, references, launchers | every task; 10 (rows), 12 (launchers) |

### Types and names used across tasks (one spelling each)

- `CrusadeMuster.make(town, believers, veterans, level := 1, champion := -1)`; vars `level`, `tools`, `champion`; roles `tower_crew`,
  `tower_load`, `cat_crew`, `riders` (Tasks 1, 6, 10).
- `CrusadeBook.level_of(slot, town)`, `tools_for(level)`, `tool_words(tool)`, `champion_for(slot)`, `CHAMPION_IDS`, `TOOLS`, `PAIRS` (1, 6, 7, 8).
- `GodSlot.crusades`, `trophies`, `relics`, `deploy_last`, `pay_works(price)` (1, 7, 8, 9).
- `MissionDef.trophies`, `works_faith`, `deploy_last` (1, 5, 7, 9).
- Outcome `crusade.fallen`, `banners`, `deploy` (5), `champion`, `champion_felled` (6), consumed by `GodNight._bank_crusade` (1).
- `WarDeploy.AT`, `DEFAULT`, `WORKS`, `valid`, `price`, `anchors`, `host_target`, `work_spots`, `perks`, `words` (3, 5, 7, 10).
- `MissionDirector.wants_deploy`, `deploy_options`, `apply_deploy`, `deploy`, `deploy_ghosts` (3 declares, 5 overrides, 7 calls).
- `WarSquad.anchor`, `face_with`, `shape_from`, `in_battalion()`; `WarBattalion.plan`, `make`, `release`, `block_of` on the director (2, 5, 6).
- `WarTower` signals `docked`, `landed`, `unbarred`, `tower_wrecked`; `WarCatapult` signals `throw_warned`, `stone_landed`, `catapult_wrecked`;
  `WarRiders.entry(field)` (4, 6).
- `WarRam.obstacle` (3, 5, 6 for the tower through inheritance); `WarMarks.add_shadow`, `set_ghosts`; `WarShots.Kind.STONE` (4, 5, 6).
- Unit `WarUnits.H10`, designs `halcyon_rider`, `halcyon_rider_captain` (1, 6, 11).
