# KAK Crusade War 3 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to
> implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax. Process: `.claude/skills/kak-milestone/SKILL.md` (sonnet
> implementers through `implementer.md`, no full code here, touched references per task, everything else at landing).

**Goal:** Blocks march at a steady pace and close with a short 1.2x charge (cavalry still gallops) and nobody outruns his block; our footmen hold
one shield line that bends or breaks but never scatters, and Halcyon meets it as a second line; every archer of ours shoots from the wall walk,
where the tower, the catapult and Halcyon's crossbows reach them; the War Field is painted in PixelLab textures with moving water and dressed with
the litter of war; the town's best veterans earn names; each crusade is led by a commander whose temperament the player reads beforehand; and the
CW2 leftovers (lances, the load's walk, the plate, Passage 3/3, the Capital level 7 bench) are closed.

**Architecture:** `WarPace` (pure) holds every speed; a neutral `Person.speed_cap` and `Person.leash` let `WarSquad` cap and tether its figures
(`hold_line`, a new PRESS order, file-major step-up, bend). `WarWallWalk` (pure) holds the deck's slots; a neutral `WarSquad.perched` lets a
set-down squad shoot. The ground bake gains a CPU zone map and a one-time terrain shader over PixelLab swatches (`WarFieldTerrain`), a scrolling
water overlay (`WarFieldWater`), and `WarFieldDressing` (pure) adds baked, low and tall pieces (tall ones are blockers). `GodSlot.named` and
`CrusadeBook.veteran_name` carry named veterans; `CrusadeBook.commander_for` picks the commander and `WarCommander` (pure) turns a temperament
into orders, targets and stage times the director reads.

**Tech Stack:** Godot 4.7.2 (Forward+), GDScript. Tests `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check`, `t.near`),
registered in `tests/run_all.gd` `SUITES`. Director tests build the headless War Field as `tests/test_crusade_director.gd` does. Python 3 + PIL for
the atlas and swatch tools.

**Spec:** `docs/superpowers/specs/2026-12-18-kak-crusade-war-3-design.md` (§ numbers below are its; rulings CW3-1 to CW3-38 in its §14).

## Global Constraints

- Worktree `C:\BURIN_NITRO\Godot\GIT\vfxProve-crusade`, branch `feat/crusade-war-3` (from `38f20bc9`); parallel tasks run in their own worktrees
  cut from this branch (`git worktree add ../vfxProve-cw3-<task> -b feat/cw3-<task>`), merged back by the controller in the order of "Parallel
  lanes". Never push; landing (`kak-tools/stage.sh` onto `feat/staging`) is not part of this plan. `tests/zz_one.gd.uid` is not ours; the tracked
  `docs/superpowers/specs/assets/cube-maze/*.import` files are never deleted.
- Commands: `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`. After a new `class_name`, a new test file, or in every fresh
  worktree: `timeout 900 $G --headless --editor --path . --import >/dev/null 2>&1` twice (memory `godot-class-cache-import`). Focused:
  `$G --headless --path . -s res://tests/run_part.gd -- --only=<stem>` (expect `failures=0`). Suite before each commit, through the lock:
  `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "cw3: suite" -- bash tools/dev/run_suite_parallel.sh 8` (part 2's "level 5 with 220 inside"
  frame check flakes under 8-way load: re-run that part alone before calling it a failure; part 5 can run past 30 min, CW2-T12f). References:
  `bash tools/dev/refs_check.sh --only='<regex>'` (expect `bad=0`).
- **References.** No non-crusade row moves, ever: every new hook (`Person.speed_cap`, `leash`, `walk_anim_until`; `WarSquad.perched`,
  `hold_line`; `WarFieldAtlas` stand-ins) has a neutral default. **All 101 `crusade_*` rows move** in this milestone (speed, line, archers,
  crossbows, blockers): they are **not** re-recorded per task. Battle-changing tasks (1, 2, 3, 5, 8, 9) check the non-crusade rows
  `^(digest|crowd_check|warning_none_1|lamb_play_1|capital_.*_1)$` and run the crusade smoke (below); Task 11 re-records all 101 once and adds 35.
- **Crusade smoke** (not judged, printed in the report): `behaviour_check --scenario=crusade --case=play --god=<t>:1 --seed=1` for ruin and
  dominion, and `--case=none --seed=1`: the outcome, time and idle of each, so a task that breaks the battle shows it at once.
- **Halcyon's numbers never change:** C, the shares, H1-H10 rows, morale weights. Our F rows never change either. A temperament changes orders,
  targets and stage times only (CW3-31, tested by a checksum of every figure's stats).
- **Mission rules** (spec §0, memory `kak-mission-design-lessons`): waits <= 60 s; doing nothing loses; idle <= 45 s; **every god 3/3** on seeds
  1-3 in every gate set (spec §10, Q5); no luck (no new NightVariety draw; names, commanders, kill credit derived); no hidden losses (line-break
  banner, named-veteran banner and Results lines, commander told before the clock); win checks before loss checks (CW11).
- Text never names a power (`MissionVerbs` lint) and uses the spec's copy (§3.2, §5.3, §7.4, §8.1, §8.5).
- Scripted and windowed runs use `user://test_*` files only, never `kak_save.cfg` / `kak_settings.cfg`.
- **No march drum, no march loop, no rolling loop**; one-shot existing `Sfx.CATALOG` cues only.
- Frame budget CW27 plus spec §13.5 (draws <= CW2's + 4 on the same row; bake +150 ms). No new figure.
- **Art:** the PixelLab lane (controller) runs beside the code against spec §13. Code never waits for art: terrain runs on placeholder swatches
  (`make_warfield_terrain.py --placeholder`), dressing on stand-ins (`WarFieldDressing.STAND_IN`), lances on today's sheets. Task 12 imports.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Every `Ruling:` line (spec §14 and any made while building)
  goes into `docs/KAK_Crusade_War_Rulings.md` under a "Crusade War 3" heading.

## Review Focus

Inputs the spec implies that no feature test would hit by itself. Each has its test in the owning task.

1. **Speeds after a status:** a capped figure under Death Mark's slow, a stakes or wade pace hold, a Decree hold and a power's panic: the cap is
   applied last and never raises a speed; panic stays uncapped (CW3-2). A rider entering at a gallop and then fighting in his wedge. *Task 1.*
2. **The leash against the god:** a leashed figure lifted (Skylift), whispered (CW-W4, CW-W9d), confused (Discord) or held (Decree): the leash
   never fights the god's hand (a held or whispered figure is off-leash until released, then returns to his slot). *Task 2.*
3. **A line of one rank** (the 8 v 24 muster) and **the last file**: step-up with no rear; bend on a file with nobody behind; a break when the
   block has one member left (CW2-R3's dissolve). *Task 2.*
4. **A turned Halcyon squad** joining our line (CW-W9) gets `hold_line` and a place at the nearer end; turned crews (CW-W9b) never do. *Task 2.*
5. **The wall walk full:** the Capital's 12-13 archers plus a give-way for the tower; a stone landing among archers and the landed load at once;
   a load figure Skylifted off the walk (CW2-T6f) next to an archer; the tower wrecked while the deck melee runs; the last archer on a side dies
   (the stone rota skips that side). *Task 3.*
6. **Crossbow flank stands** in all 72 layouts at the GATE only; at FORD and HILL crossbows behave as CW2 (spec §5.4). A crossbow block that lost a
   member before its last waypoint (one squad left: it takes the nearer stand). *Task 3.*
7. **HILL's new crest** in 72 layouts for both musters (every slot on walkable hill ground, off the farm's solids, CW2-7). *Task 3.*
8. **The terrain fallback:** no `swatches.json` (CW2 look byte for byte in a capture diff of the bake's checksum), a swatch name missing from the
   JSON (that zone falls back to the palette), NIGHT toning of crop swatches. Headless never bakes. *Task 4.*
9. **Dressing in 72 layouts x 3 positions x 2 musters:** no tall piece within 0.8 of any listed path or footprint; no low piece on the road, the
   ford or an anchor's slot; counts under the budgets. *Task 5.*
10. **Named veterans' odd saves:** a `named` list longer than `veterans`, duplicate ids, an unknown town, kills negative or huge; a town whose
    veterans drop to zero at a loss; a named archer. Two named with the same derived name (the step rule). *Task 6.*
11. **The commander pick:** n = 0 is the Marshal; n = 1..20 never repeats the previous; `--commander` forced; a town with no slot (dev) is the
    Marshal. A temperament leaves every figure's stats and the morale weights equal (checksum). *Task 7, Task 9.*
12. **Siege-master with no engine** (all wrecked before they strike): his hold ends at `SIEGE_WAIT`; the push fires; idle <= 45. **Hunter with no
    named veterans and the Prophet dead:** the party falls back to CW2's targets. **Zealot's early wave 2** with tools: the tower and catapult
    leave with it and their tags show. *Task 9.*
13. **Every non-crusade reference unchanged** after the Person, WarSquad, WarFieldAtlas, GodSlot and screen hooks. *Each task's reference step.*

## Numbers

All defaults are spec §11 (every one marked tune). Names and homes:

| Constant(s) | Home |
|---|---|
| `CHARGE_STRETCH`, `CHARGE_MULT`, `GALLOP_MULT`, `DRESS_CAP`, `DRESS_MIN`, `CONTACT_CAP`, `CREW_CAP`, `ROUT_MULT` | `WarPace` |
| `LEASH_OURS`, `LEASH_THEIRS`, `LEASH_LOOSE`, `BEND_PRESS`, `BEND_STEP`, `BEND_MAX` | `WarSquad` |
| `CONTACT_GAP`, `FLANK_REACH`, `BANNER_LINE_BREAKS` | `CrusadeDirector` |
| `DETAIL_TEXTURED`, `SWATCH`, terrain ids `T_*` | `WarFieldFloor`, `WarFieldTerrain` |
| `WATER_FLOW` | `WarFieldWater` |
| `BAKED_MAX`, `LOW_MAX`, `TALL_MAX`, `LOW_PX`, `LANE_LITTER`, `STAND_IN` | `WarFieldDressing` |
| `PLATE_LIFT` | `WarFieldArt` |
| `FRONT_X`, `BACK_X`, slot table, `DECK_PACE`, `GIVE_WAY`, `DECK_REACH`, `deck_h` table | `WarWallWalk` |
| `WALL_REACH_BONUS`, `WALL_COVER`, `FLANK_SHOT`, `HILL_LINE`, `UPHILL_BLOW`, `UPHILL_PACE` | `WarDeploy` (perks and anchors) |
| `WALL_EVERY` | `WarCatapult` (rota state), read by the director |
| `NAMED_MAX`, `NAMED_MIN`, `NAME_KILLS`, `VET_GIVEN`, `VET_EPITHET` | `Conquest` (settle), `CrusadeBook` (names) |
| `ZEALOT_EARLY`, `ZEALOT_PUSH`, `SIEGE_SHORT`, `SIEGE_WAIT`, `ESCORT_OFFSET`, commander names | `WarCommander`, `CrusadeBook` |
| `MEDIAN_DRIFT`, `--bar` | `crusade_gate.sh` |

## Where the spec and the code differ (read before Tasks 1, 2, 3 and 9)

- Speeds are not one number: a figure's speed is `Person._base_speed()` by mind (FIGHT `FLEE_SPEED * pace`, hurried POST `PANIC_SPEED * pace`,
  person.gd:1011) and Halcyon's body squads multiply `pace` by 2.5 / 2.0 at spawn (`crusade_director.gd:472`). The lead's speed is computed twice
  (`WarSquad._advance` :259-260, `WarBattalion.step` :205-206): Task 1 puts both through `WarPace.lead_speed(...)`. Do **not** remove the
  `WAVE_PACE` multiplier: it sets the march speed the medians depend on; the caps are what stop the sprints.
- `_may_engage` (:507) lets any rear figure out at a foe within 1.6 and a CHARGE lets everyone fight: `hold_line` changes both for the squads
  that carry it. `_dress` (:436) fills holes highest-slot-first by distance: `hold_line` needs file-major (Task 2).
- `_front_point(2.0, c)` aims a charge **inside** our line (crusade_director.gd:1025): Task 2 gives it `CONTACT_GAP` before our front rank.
- `_spawn_ours` (:602) places archers in a row (`WarDeploy.place(..., "archers", ...)`) and groups them (`WarBattalion.GROUPED` has `F2:shoot`);
  `_stand_at` (:1932) re-places them and sets `set_reach_bonus(hill_reach)`. Task 3 removes all three.
- `_rider_goal` (:2388) and `_archer_centre` (:1408) read the archers' figures; with the archers on the wall they must not (spec §5.4).
- `WarSquad.stationed` (:80) never picks a foe; `perched` is a new sibling, not a change to `stationed` (the tower's load keeps CW2-T6m).
- `WarFieldFloor.zone()` folds HILL, BANK and ROAD into MEADOW/EARTH: the zone map needs its own finer ids (Task 4).
- The War Field has no notion of a figure's kills: Task 8 adds the look-to-look credit in `WarSquad` (no Person change).
- `CrusadeMuster.make()` has five arguments: named veterans and the commander ride as new optional ones with neutral defaults (`[]`, "marshal").

## Parallel lanes

| Wave | Tasks (own worktree each) | Needs | Art it waits on (placeholder first) |
|---|---|---|---|
| 1 | 1 (pace model, caps) | none | none |
| 1 | 4 (terrain bake, water) | none | G1-G13 (placeholder swatches) |
| 1 | 6 (named veterans: data, save, settle, names) | none | none |
| 1 | 7 (commanders: pick, words, screens) | none | none |
| 1 | 3a (wall walk and perched squads, headless) | none | none |
| 2 | 2 (hold the line) | 1 | none |
| 2 | 5 (field dressing) | 4 | O1-O22 (stand-ins) |
| 2 | 10 (plate, walk clip on the deck) | 3a | A-R2 optional |
| 3 | 3 (archers on the wall in battle; crossbows; HILL crest; riders) | 1, 3a; merged after 2 (rebase on it) | none |
| 4 | 8 (named veterans in battle and on screens) | 2, 3, 6 | none |
| 4 | 9 (commanders in battle) | 2, 3, 7 | none |
| 5 | 11 (routes, Passage, gate sets, references) | 5, 8, 9, 10 | none |
| any, once art exists | 12 (art import) | 4, 5, 10 | G1-G13, O1-O22, A-R1, A-R2 |
| last | 13 (bench, sounds, launchers, rulings, milestone gate) | all | all |

Merge order into `feat/crusade-war-3`: 1, 4, 6, 7, 3a, 2, 5, 10, 3, 8, 9, 11, 12, 13. Shared files merged by hand: `tests/run_all.gd` (every task),
`war_squad.gd` (1, 3a, 2, 8), `crusade_director.gd` (2, 3, 8, 9), `person.gd` (1, 2, 10), `war_field_art.gd` (4, 5, 10), `war_field_floor.gd`
(4, 5), `crusade_deploy.gd` (3, 6, 7, 8), `prepare_screen.gd`/`results_screen.gd`/`world_map.gd` (6, 7, 8), `behaviour_check.gd` (3, 8, 9, 11).

The **art lane** (controller, PixelLab) starts with wave 1 against spec §13's list and quality bar, writes
`.superpowers/sdd/2026-12-18-cw3/art/00_quality_bar.md` first, and delivers to `C:\BURIN_NITRO\Godot\art_archive\crusade_2026-12-18\` and the
paths in spec §13.2-§13.4 for Task 12. Order: G1, G4 (meadow, water: the most seen), O13-O21 (tall, they set the field's read), A-R1, the rest.

---

### Task 1: The pace model and speed caps (review)

Spec: §3.1, CW3-1, CW3-2.

**Files:**
- Create: `src/game/war/war_pace.gd`, `tests/test_war_pace.gd`, `tests/test_war_speed_audit.gd`.
- Modify: `src/game/crowd/person.gd` (neutral `speed_cap`), `src/game/war/war_squad.gd` (`_advance`, `_look` sets caps), `src/game/war/war_battalion.gd`
  (`step`), `src/game/mission/crusade_director.gd` (charge points carry the stretch; crews' engine speed for `CREW_CAP`).

**Interfaces (produces):**
- `Person`: `var speed_cap := INF` (units a second), applied last in `_mind_speed()` as `minf(v, speed_cap)`; never applied to minds PANIC or FLEE
  set by a power (`Person.panic(...)` with a power kind) — a rout's run is a hurried POST and **is** capped.
- `class_name WarPace extends RefCounted` (pure): the spec §11 constants; `static func lead_speed(slowest_pace: float, pace_scale: float, order: int,
  mounted: bool, to_target: float) -> float` (MARCH: `0.6 x pace x 0.8 x scale`; CHARGE foot: march speed beyond `CHARGE_STRETCH`, x `CHARGE_MULT`
  within; mounted: x `GALLOP_MULT` throughout); `static func dress_cap(lead_now: float) -> float`; `static func contact_cap(march: float) -> float`;
  `static func crew_cap(engine_speed: float, own_walk: float, dist: float) -> float`; `static func rout_speed(march: float) -> float`.
- `WarSquad`: `func march_speed() -> float` (its lead's MARCH speed now), `func lead_speed_now() -> float` (last frame's), and per look each active
  figure's `speed_cap` by its state (dressing, fighting, crewing, routing); mounted squads (`mounted()`, plus H9) cap at their gallop.
- `WarBattalion.step` uses `WarPace.lead_speed`; members read the block's `lead_speed_now`.

- [ ] **Step 1: Write the failing tests.** `test_war_pace.gd`: the table; a wave-1 footman block's lead: MARCH 1.2 u/s, CHARGE 1.2 u/s at 10 from its
  point and 1.44 within 6; riders CHARGE 0.6 x 1.8 x 1.6; a cap never raises a speed; `speed_cap` INF changes nothing (a non-War Person's
  `_mind_speed` equal before and after for every mind). `test_war_speed_audit.gd` (headless field, dev muster, levels 1, 5, 7 via
  `--crusade-level`'s muster, DAY and NIGHT, 240 s): sample every foot figure of a block each 0.25 s; over every 1 s window its speed <= 1.2 x its
  lead's (routed <= `ROUT_MULT` x march + 5%; a power's panic exempt); mounted <= `GALLOP_MULT` x theirs; the Champion and every crew likewise; the
  CW2 figures (wave-1 hurry 4.0 u/s) fail it before the change (record that in the report).
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** No allocation per frame; caps set at the look (0.25 s), not per frame.
- [ ] **Step 4: Run** both plus `test_war_squad`, `test_war_battalion`, `test_war_formation`, `test_crusade_director`, `test_crusade_tools`,
  `test_person` (or the crowd suites that cover `_mind_speed`). `failures=0`.
- [ ] **Step 5: References and smoke.** Non-crusade rows (Global Constraints) `bad=0`. Crusade smoke printed. Bench pair (quiet machine,
  `--mission=crusade --bench --bench-after=185`, DAY, Aldermere muster) before/after in `.superpowers/sdd/2026-12-18-cw3/bench-task1.txt`. Suite.
  Commit `feat: Crusade War 3 pace: steady march, a 1.2x last-stretch charge, cavalry gallops, nobody outruns his block`.

### Task 2: Hold the line (review)

Spec: §3.2-§3.4, CW3-3 to CW3-10. Needs 1.

**Files:**
- Modify: `src/game/crowd/person.gd` (neutral `leash`), `src/game/war/war_squad.gd` (`hold_line`, `Order.PRESS`, file-major `_dress`, bend,
  `_may_engage`), `src/game/war/war_formation.gd` (`file_of(unit, shape, n, k, block)`), `src/game/war/war_battalion.gd` (PRESS as a block order;
  a member's place left/centre/right), `src/game/mission/crusade_director.gd` (`_front_point` with `CONTACT_GAP`, PRESS at contact, the line-break
  banner and cue, veterans as the front rank's centre, brawlers as flank guard, turned squads at the line's end), `src/game/war/war_deploy.gd`
  (veterans' anchor = the line's front centre; brawlers' two flank posts), `src/game/war/war_sound.gd` (`LINE_BREAKS` -> an existing one-shot),
  `src/game/war/war_moments.gd` (the break's shake, CW-M-2 rules).
- Create: `tests/test_war_line.gd`.

**Interfaces (produces):**
- `Person`: `var leash := {}` (`{"at": Vector2, "r": float}`; empty = none). A leashed FIGHT never sets a goal farther than `r` from `at`; a target
  beyond `r + fight_reach` ends the fight (`stop_fighting`) and the figure returns to `at`. A figure `held_by_god()`, whisper-held, confused, lifted
  or panicked ignores its leash.
- `WarSquad`: `var hold_line := false`; `enum Order` gains `PRESS` (hold the lead where it is, formed, front fights); `const LEASH_OURS`,
  `LEASH_THEIRS`, `LEASH_LOOSE`, `BEND_PRESS`, `BEND_STEP`, `BEND_MAX`; `func file_bend(file: int) -> float`; `func place_in_block() -> String`
  ("left" / "centre" / "right", for the banner); signal-free: the director reads `broken()` transitions it already watches.
- `WarFormation.file_of(...) -> int`.
- `CrusadeDirector`: `const CONTACT_GAP := 0.9`, `const FLANK_REACH := 5.0`, `const BANNER_LINE_BREAKS := "THE LINE BREAKS %s"` (with "ON THE
  LEFT" / "IN THE CENTRE" / "ON THE RIGHT"); `_front_point(gap, c)` returns the point `gap` before our front rank's line at c's side.

- [ ] **Step 1: Write the failing tests** (`test_war_line.gd`, the headless rig): our line block (2 x 10 spears + 4 veterans) against a 26-figure
  footman block charging: at contact the two front ranks stand 0.6-1.2 apart for 20 s (mean), no figure of ours more than `LEASH_OURS` + 0.1 from
  its slot while not held, rank >= 2 never fights, rank 1 spears strike only from the slot; a front-rank death is filled by the same file's rear
  man within 2 s; a file facing 3 foes bends back and no further than `BEND_MAX`, and eases back after; a member with half fled breaks, the director
  raises the banner with the right side word once, the block closes up; the 8 v 24 muster's one-rank line shortens from its ends; a Skylifted /
  whispered / Decree-held leashed figure is never pulled by the leash; a turned Halcyon squad stands at the nearer end with `hold_line`; the
  brawlers stay at their posts until a foe comes within 5 and return after; Halcyon's late push ends with its front rank `CONTACT_GAP` before
  ours; with `leash` empty and `hold_line` false a squad's 30 s positions checksum as after Task 1.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_war_pace`, `test_war_speed_audit`, `test_war_squad`, `test_war_battalion`, `test_crusade_director`,
  `test_crusade_tools`, `test_war_deploy`. `failures=0`. Captures (`--shots-at=60,150,200 --out=...`, both looks, zoom 1 and far): two lines in
  contact, a bend, a break; looked at.
- [ ] **Step 5: Gate (base set only, early warning)** `crusade_gate.sh --type=<t> --save=<dir>` for the six types (one `--with-none`), `--judge
  --set=base --bar=2` (the 3/3 bar is Task 11's): report it; a FAIL here is fixed in this task's own numbers (`LEASH_*`, `BEND_*`, `CONTACT_GAP`)
  or noted for Task 11's policies, never Halcyon. Non-crusade references `bad=0`; smoke. Suite. Commit
  `feat: hold the line: our front rank fights, the rear waits and steps up, the line bends or breaks; Halcyon presses as a second line`.

### Task 3a: The wall walk and perched squads, headless (review)

Spec: §5.1, §5.2 (data), CW3-17.

**Files:**
- Create: `src/game/war/war_wall_walk.gd`, `tests/test_war_wall_walk.gd`.
- Modify: `src/game/war/war_squad.gd` (neutral `perched`), `src/game/war/war_tower.gd` (`SLOT_XS`, `WALK_H` read from `WarWallWalk`; values
  unchanged).

**Interfaces (produces):**
- `class_name WarWallWalk extends RefCounted` (pure): `const FRONT_X := 36.2`, `BACK_X := 36.9`, `WALK_H := 72.0`, `DECK_PACE := 0.8`,
  `GIVE_WAY := 2.4`, `DECK_REACH := 1.1`; `static func slots() -> Array[Vector2]` (spec §5.1 order: front rank, nearest the gate first, north and
  south in turn; skip within 0.6 of `WarFieldArt.TOWER_Y`); `static func side_of(y: float) -> int` (-1 north, 1 south); `static func deck_h(y: float)
  -> float` (table, default 72); `static func give_way(taken: Array[Vector2], dock: Vector2) -> Dictionary` (slot -> new slot, nearest free toward
  the gate, back rank when the front is full); `static func on_walk(at: Vector2) -> bool`.
- `WarSquad`: `var perched := false` — a set-down squad (as `stationed`: no dress, no path, no slot sends) whose figures **do** pick foes within
  their own sight from where they stand and shoot (ranged) or strike (`DECK_REACH`) without moving. False = unchanged.

- [ ] **Step 1: Write the failing tests.** Slots: count 16 + 16, order, none within 0.6 of a wall tower, all with `on_walk`; Aldermere's 10 fill
  five a side, the Capital's 13 seven and six; `give_way` with a dock at -9.2 moves every slot within 2.4 to the nearest free slot toward the gate,
  back rank when needed, never onto the load's slots (`WarTower.wall_slot`); `deck_h` default 72. A perched squad of archers set down with
  `WarTower.station` picks a foe in reach and fights without its ground position changing (0.0 drift over 20 s); a perched squad never calls
  `send_to_post`; `perched` false leaves a squad's 30 s checksum unchanged.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_war_tower`, `test_war_squad`. `failures=0`.
- [ ] **Step 5: References** non-crusade rows and `^crusade_night_ruin_play_1$` OK (nothing in the battle uses it yet). Suite. Commit
  `feat: the wall walk's slots and perched squads (headless)`.

### Task 3: Archers on the wall in battle; crossbows, the catapult and the tower against them; HILL's crest; riders (review)

Spec: §5.2-§5.6, CW3-16 to CW3-23. Needs 1, 3a; merged after 2 (rebase on it).

**Files:**
- Modify: `src/game/mission/crusade_director.gd` (`_spawn_ours`: archers perched on `WarWallWalk.slots()` in two squads; `_stand_at` never moves
  them; `_prefer_wall_archer`; give-way on dock; deck melee each look; the stone rota; crossbow split and flank stands at the gate; `_rider_goal`
  and the knights' ford/hill end; `_archer_centre` callers; banner "THE CATAPULT TURNS ON THE WALL"), `src/game/war/war_battalion.gd`
  (`GROUPED` loses `F2:shoot`), `src/game/war/war_deploy.gd` (anchors: `archers` = the wall; HILL crest and perks; `FLANK_SHOT`; `WALL_REACH_BONUS`,
  `WALL_COVER`; `words` per spec §5.3), `src/game/war/war_catapult.gd` (rota: `wall_turn() -> bool`, `WALL_EVERY`), `src/game/ui/crusade_deploy.gd`
  (`ghosts_for`: archers' slots on the wall at every position), `src/game/mission/crusade_info.gd` / `mission_info.gd` (the archers' card line),
  `tools/dev/behaviour_check.gd` (probe spot `wall` for every power on a wall archer and on the landed load).
- Tests: `tests/test_crusade_wall.gd` (new), `tests/test_war_deploy.gd`, `tests/test_war_battalion.gd`, `tests/test_crusade_tools.gd`.

**Interfaces:**
- Consumes: `WarWallWalk`, `WarSquad.perched` (3a); `WarPace` caps (1); `hold_line`, PRESS (2).
- Produces on `CrusadeDirector`: `var wall_archers: Array[WarSquad]` (north, south); `func archers_on_wall() -> int`; the stone rota through
  `_stone_target`; `deploy_options().positions[*].words` from the new `WarDeploy.words`.
- `WarDeploy`: `const HILL_LINE := Vector2(9.0, -12.6)`, `UPHILL_BLOW := 0.75`, `WALL_REACH_BONUS := 3.0`, `WALL_COVER := 0.6`,
  `const FLANK_SHOT: Array[Vector2] = [Vector2(31.5, -12.8), Vector2(31.5, 12.8)]`; `HILL_ARCHERS`, `HILL_REACH`, `UPHILL_BOLT` removed (callers
  updated); `perks("hill")` = `{uphill_blow, uphill_pace}`; `perks(any)` gains `wall_reach`, `wall_cover`.

- [ ] **Step 1: Write the failing tests** (`test_crusade_wall.gd`, headless field, every position, both musters): every F2 figure stands on a wall
  slot from the start at every position and never paths; no archer battalion; the wall archers hit a footman at contact before the gate line
  (reach 10) and a crossbowman at a flank stand; a crossbow bolt at a wall archer lands at 0.6 of its blow; at the gate the crossbow block splits
  and each squad reaches its `FLANK_SHOT` (all 72 layouts: stands clear of tents, the rider lane, farm solids, the line's slots); at FORD/HILL the
  crossbows end 7 before the line as CW2; a docked tower moves north archers within 2.4 before its load lands; a load figure and an archer 1.0 apart
  trade blows, 1.3 apart do not; the stone rota: throw 1 on the wall side with most archers, 2 on the largest block, 3 the wall, and only the block
  once no archer is in reach; riders charge the Prophet first (archers alive on the wall); knights at FORD/HILL end at the line's nearer end; HILL's
  crest slots on walkable hill ground in all 72 layouts and both musters, and a blow at a figure on the hill keeps 0.75; doing nothing at the gate
  (smoke) still loses by the gate (the ram's crew is never shot).
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** Then the power probe (`crusade_probe.sh` with `--probe-spots=wall`) for every type: per-key table into the report; a
  misbehaviour gets a field rule and a ruling, never a new ability.
- [ ] **Step 4: Run** it plus `test_war_deploy`, `test_war_battalion`, `test_crusade_tools`, `test_crusade_director`, `test_war_line`,
  `test_crusade_deploy_ui`. `failures=0`. Captures: the wall lined with archers (both looks, zoom 1), the tower docked among them, a stone on the walk,
  the crossbow stands, the deploy ghosts at the hill; looked at.
- [ ] **Step 5: Gate (base, early warning)** as Task 2 Step 5, plus `--deploy=hill` for the six types (`--judge --set=pos --bar=2`): report.
  Non-crusade references `bad=0`; smoke. Suite. Commit
  `feat: every archer on the wall walk; the tower, the catapult and Halcyon's crossbows answer them; the hill's line holds the crest`.

### Task 4: The textured ground and moving water (code; art placeholder) (review)

Spec: §4.1, CW3-11, CW3-12. Art: G1-G13 (placeholder swatches first).

**Files:**
- Create: `src/game/war/war_field_terrain.gd`, `src/game/war/war_field_terrain.gdshader`, `src/game/war/war_field_water.gd`,
  `src/game/war/war_field_water.gdshader`, `tools/dev/make_warfield_terrain.py`, `assets/pixellab/warfield/terrain/swatches.png` + `.json`
  (placeholder), `tests/test_war_field_terrain.gd`.
- Modify: `src/game/war/war_field_floor.gd` (`zone_map()`, `TerrainPaint` first child, fills only on fallback, `DETAIL_TEXTURED`),
  `src/game/war/war_field_art.gd` (adds `WarFieldWater` above the ground).

**Interfaces (produces):**
- `class_name WarFieldTerrain extends RefCounted`: `const T_MEADOW, T_TRAMPLED, T_FOREST, T_BANK, T_WATER, T_FORD, T_ROAD, T_HILL, T_WHEAT, T_PLOW,
  T_STUBBLE, T_BURNT, T_CAMP, T_COBBLE` (ints, the zone map's R); `const NAMES` (id -> swatch name of spec §13.2); `static func ready() -> bool`
  (`swatches.json` and `.png` load and name every id the map uses; else false = CW2's paint); `static func texture() -> Texture2D`;
  `static func rect(id: int) -> Rect2`; `static func toned(id: int, night: bool) -> Color` (crop ids at NIGHT: `CROP_NIGHT`).
- `WarFieldFloor`: `func zone_map() -> Image` (`FORMAT_RGB8`, one texel per `CELL` over `area()`; pure, headless-safe); `const DETAIL_TEXTURED := 24000`.
- `war_field_terrain.gdshader` uniforms: `zone_map`, `swatches`, `swatch_rects[16]` (vec4), `area_origin`, `cell`, `night`; screen -> ground by the
  inverse of `Iso.BASIS`; 4-neighbour dither by the zone map's B; wear (G) mixes meadow and trampled with a dithered threshold.
- `class_name WarFieldWater extends Node2D`: `func setup(field: WarField) -> WarFieldWater` (one quad per stream piece, one draw); `const WATER_FLOW := 6.0`.
- `make_warfield_terrain.py`: `--placeholder` (from TownFloor's palettes, noise-quantised, 256 x 128 each) or from `terrain/src/g*_*.png` (picks
  each set's pure tile(s) by the PixelLab placement rules saved beside them, lays 32 diamonds on the 64 x 32 lattice by a fixed hash of variants),
  writes `swatches.png` + `swatches.json` (`{"<name>": [x, y, w, h]}`).

- [ ] **Step 1: Write the failing tests.** `zone_map()` is deterministic per layout and covers all 72: every stream cell `T_WATER`, the ford rect
  `T_FORD`, road cells (0.85 from the polyline) `T_ROAD`, hill `T_HILL`, wood `T_FOREST`, east of `COBBLE_X` `T_COBBLE`; the JSON from the tool
  names every id the map can hold; `ready()` false with the files absent (the floor then calls its CW2 fills: a spy counts them); the water node
  builds two quads and no node per piece; headless bakes nothing.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement**, run the tool with `--placeholder` and commit its output.
- [ ] **Step 4: Run** it plus `test_war_field`, `test_war_field_art` (or the art's current tests). `failures=0`. Windowed captures (both looks,
  zoom 1 and far, `--mission=crusade --shots-at=5`): placeholder textures with ragged borders, water moving (two shots 0.5 s apart differ only in
  the stream); bake time from `--bench` logs (add `bake_ms` to the bench line), budget +150 ms.
- [ ] **Step 5: References** non-crusade rows and `^crusade_night_ruin_play_1$` OK (drawing only). Suite. Commit
  `feat: the War Field's ground painted from texture swatches in the one bake; the stream flows`.

### Task 5: The field's dressing (code; art stand-ins) (review)

Spec: §4.2, CW3-13, CW3-14. Needs 4. Art: O1-O22 (stand-ins first).

**Files:**
- Create: `src/game/war/war_field_dressing.gd`, `tests/test_war_field_dressing.gd`.
- Modify: `src/game/war/war_field_floor.gd` (`DecalPaint`, last child, stamps the baked layer), `src/game/war/war_field_art.gd` (`&"litter"` low
  Bulk; one sorted Bulk per tall piece), `src/game/war/war_field_atlas.gd` (stand-in fallback), `src/game/war/war_field_scenery.gd` (new edge
  trees and rocks in the rows; reeds on both banks), `src/game/war/war_field_city.gd` (blockers append `WarFieldDressing.solids()` after the farm's).

**Interfaces (produces):**
- `class_name WarFieldDressing extends RefCounted` (pure): `const BAKED_MAX := 600`, `LOW_MAX := 160`, `TALL_MAX := 24`, `LOW_PX := 12`,
  `LANE_LITTER := 1.6`; `const STAND_IN := {name: existing atlas name}` (every spec §13.3 name); `static func baked(field) -> Array[Dictionary]`,
  `low(field)`, `tall(field)` (`{set, at, flip}`); `static func solids(field) -> Array[Rect2]` (the tall pieces' foot rects); `static func
  clear_of(field) -> Array` (the paths and footprints of spec §4.2, the tests' list: road bends, knight line, squad starts, rider lane
  (`WarRiders.entry`), tool roads (`WarTower.road_for`, the catapult road and `WarCatapult.emplacement` per position), work spots and deploy anchor
  footprints for all three positions and both musters, the wall walk's ground strip, `FLANK_SHOT`).
- `WarFieldAtlas.draw` falls back through `WarFieldDressing.STAND_IN` when a name is missing; `WarFieldAtlas.has_own(name)` tells art from stand-in.

- [ ] **Step 1: Write the failing tests.** For all 72 layouts: counts within the budgets and at least 70% of each budget used (the field is not
  plain); every tall piece >= 0.8 from everything in `clear_of`, `lane() < 0.15`, west of 33, off water, ford, tents and camp; every low piece off the
  road (0.9), the ford and every anchor slot (0.6); baked off water and cobbles; the lane's litter density >= 1.6 x the meadow's; `solids()` match
  the tall pieces; the WalkGrid still connects the camp to the gate along every road and the rider lane (a path exists); every name has a stand-in;
  a layout's lists are identical across calls (no draw). Draw counts: the low layer one node, tall nodes = `tall().size()` <= 24.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** If a spot fails, drop the piece (data) and say which in the report (CW3-13).
- [ ] **Step 4: Run** it plus `test_war_field`, `test_war_farm`, `test_war_deploy`, `test_war_riders`. `failures=0`. Captures with stand-ins (both
  looks, zoom 1 and far); bench pair (draw calls before/after, spec §13.5: <= +4 with the water).
- [ ] **Step 5: References and smoke** (the blockers move the battle): non-crusade `bad=0`; crusade smoke printed. Suite. Commit
  `feat: the War Field dressed: litter baked in, low pieces underfoot, standing wrecks, graves and trees off the lane`.

### Task 6: Named veterans: data, save, settle, names (review)

Spec: §7.1, §7.2 (settle), §7.4 (words), CW3-26, CW3-28 to CW3-30.

**Files:**
- Modify: `src/game/god/god_slot.gd` (`named`, `named_serial`), `src/game/god/conquest.gd` (`name_veterans`, loss clears), `src/game/god/god_night.gd`
  (`_bank_crusade`, `_forfeit_crusade`), `src/game/god/crusade_book.gd` (`veteran_name`, `rank_of`, lists), `src/game/war/crusade_muster.gd` (optional
  `named` argument and var), `src/game/mission/mission_def.gd` (`named`).
- Create: `tests/test_crusade_named.gd`.

**Interfaces (produces):**
- `GodSlot`: `var named := {}` (town -> Array of `{"id", "kills", "battles"}`), `var named_serial := {}` (town -> int); read per CW3-30, write always.
- `CrusadeBook`: `const VET_GIVEN: Array[String]` (24), `VET_EPITHET` (24); `static func veteran_name(seed: int, town: String, id: int, living_names
  := PackedStringArray()) -> String`; `static func rank_of(v: Dictionary) -> int` (1-3); `static func rank_title(rank: int) -> String`;
  `muster_for` passes the town's named list.
- `CrusadeMuster.make(..., p_named := [])`; `var named: Array` (the town's list, clipped to `veterans`).
- `Conquest`: `const NAMED_MAX := 5`, `NAMED_MIN := 3`, `NAME_KILLS := 3`; `static func name_veterans(slot, town, fought: Dictionary) -> Dictionary`
  (consumes outcome keys `crusade.kills` {figure key -> kills, with `named_id` or -1 and `unit`}, `crusade.named_fell` [ids]; returns
  `{"fell": [{id, name, kills, battles}], "new": [...], "promoted": [...], "living": [...]}`); a loss or forfeit returns every named as `lost`
  and clears the town's list.
- `GodNight._bank_crusade`: after `fallen_cost` and `hold` (CW2-R7), `name_veterans`; the result's `crusade` dict gains `named_fell`,
  `named_new`, `named_promoted`, `named_lost`, `named_living` (each a list of `{name, kills, battles, rank}`).

- [ ] **Step 1: Write the failing tests.** Round trip on `user://test_crusade_named.cfg`; old save loads empty; every odd input of Review Focus 10
  dropped or clamped; names: deterministic for (seed, town, id), different across ids, the step rule on a collision; a win with kills {a: 5, b: 3,
  c: 1, d: 0} and 4 veterans kept names a and b and then c (NAMED_MIN 3); a survivor with 3 kills takes a free place; named who fell are in
  `fell` and gone; a promotion at battles 3 or kills 12; a loss: every named in `lost`, the list empty; a forfeit the same; names never exceed
  `veterans[town]`; rank titles.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.** No node, no RNG.
- [ ] **Step 4: Run** it plus `test_crusade_marks`, `test_crusade_levels`, `test_god_slot`, `test_conquest`, `test_god_night`, `test_crusade_muster`.
  `failures=0`.
- [ ] **Step 5: References** non-crusade rows and `^crusade_night_ruin_play_1$` OK (no outcome key is read in battle yet). Suite. Commit
  `feat: named veterans: saved with the town, named from the seed, earned by kills, lost for good`.

### Task 7: Halcyon's commanders: the pick, the words, the screens (review)

Spec: §8.1 (words), §8.2, §8.5, CW3-31 to CW3-33.

**Files:**
- Create: `src/game/war/war_commander.gd`, `tests/test_crusade_commander.gd`.
- Modify: `src/game/god/crusade_book.gd` (`commander_for`, names, words), `src/game/war/crusade_muster.gd` (`commander` var and argument),
  `src/game/ui/world_map.gd` (plate row, heading), `src/game/ui/hub_status.gd`, `src/game/ui/prepare_screen.gd` (row LEADER),
  `src/game/ui/crusade_deploy.gd` ("HALCYON'S COMMANDER"), `src/game/mission/mission_info.gd` (Commander card), `src/game/game.gd` (`--show`
  names `world-crusade-zealot`, `prepare-crusade-hunter`, `crusade-deploy-siege`), `tests/test_crusade_ui.gd`.

**Interfaces (produces):**
- `class_name WarCommander extends RefCounted` (pure): `const IDS := ["marshal", "zealot", "siege", "hunter"]`; `const ZEALOT_EARLY := 14.0`,
  `ZEALOT_PUSH := 10.0`, `SIEGE_SHORT := 9.0`, `SIEGE_WAIT := 30.0`, `ESCORT_OFFSET := 2.5`; `static func words(id) -> Dictionary` (`title`
  "the Zealot", `tell`, `counter`: spec §8.1, verbs only); `static func plan(id: String) -> Dictionary` (the knobs Task 9 reads: `second_wave_at`,
  `halt_short`, `push_after`, `vanguard_first`, `escort` [roles], `siege_hold`, `wall_every`, `crossbow_flanks`, `hunt` [roles]); Marshal's plan
  equals CW2's numbers exactly.
- `CrusadeBook`: `static func commander_for(seed: int, town: String, n: int) -> String`; `static func commander_name(seed, town, n) -> String`;
  `static func commander_of(slot, town) -> Dictionary` (`{id, name}` for the next crusade); `muster_for` passes it.
- `CrusadeMuster.make(..., p_commander := "marshal")`; `var commander := "marshal"`, `var commander_name := ""`.

- [ ] **Step 1: Write the failing tests.** `commander_for`: n 0 Marshal; n 1-20 never equal to n-1, never Marshal after 0, deterministic, differs
  across towns or seeds somewhere in 20; names from the right list; `plan("marshal")` equals CW2's constants (SECOND_WAVE_AT 84, HOST_STANDS_SHORT
  3.5, PUSH_AFTER 20, no escort); words pass the verbs lint; screens: the plate row, the hub line, Prepare's LEADER row, the Deploy block for each
  temperament; a muster with no slot (dev) is the Marshal.
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_world_map`, `test_prepare_screen`, `test_crusade_deploy_ui`, `test_info_panel`, `test_crusade_ui`.
  `failures=0`. Windowed `--show=` captures of the new names at 1280 x 720 and 1920 x 1080 (memory `kak-ui-resolution`), looked at.
- [ ] **Step 5: References** `^(digest|crowd_check)$` OK. Suite. Commit `feat: Halcyon's commanders: a temperament told before every crusade`.

### Task 8: Named veterans in battle and on the screens (review)

Spec: §7.2 (kill credit), §7.3, §7.4, CW3-27, CW3-29. Needs 2, 3, 6.

**Files:**
- Modify: `src/game/war/war_squad.gd` (kill credit: `kills()`, `named_id` per figure), `src/game/mission/crusade_director.gd` (named figures placed
  first in the veterans' squad's front slots or on the wall, `report()` keys `kills`, `named_fell`; the fall banner), `src/game/war/war_marks.gd`
  (pips and pennant in the batched draw), `src/game/ui/hud*.gd` strip (living named), `src/game/ui/crusade_deploy.gd` (YOUR HOST names),
  `src/game/ui/prepare_screen.gd` (row NAMED), `src/game/ui/results_screen.gd` (`_crusade_lines`), `tools/dev/behaviour_check.gd`
  (`--veterans=N --named=K` on the dev muster), `src/game/game.gd` (`--show=results-crusade-named`, `crusade-deploy-named`).
- Tests: `tests/test_crusade_named_battle.gd` (new), `tests/test_crusade_ui.gd`.

**Interfaces:**
- `WarSquad`: `func kills_of(p: Person) -> int`; `func credit_kills()` (inside `_look`: a foe a figure fought at the last look that is dead now
  credits that figure; ties to the lower slot); `var named := {}` (Person -> id).
- `CrusadeDirector.report()` gains `kills` (`{"<squad>:<slot>": {"kills", "named_id", "unit"}}` for our own militia, the turned and the risen
  out) and `named_fell` (ids). Banner `"%s FALLS"` with the name.

- [ ] **Step 1: Write the failing tests.** Headless dev muster with `--veterans=6 --named=3`: the three named stand in the front rank's centre (or on
  the wall for a named archer) with pips; a scripted kill credits the right figure, an arrow kill the archer; two fighters on one foe credit the
  lower slot; a named death raises the banner once and lists the id; the report's keys feed `Conquest.name_veterans` (Task 6) to the Results
  lines of spec §7.4 (won: fell, new, promoted; lost: lost); marks add no node and no draw call (headless count).
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_crusade_named`, `test_war_line`, `test_crusade_wall`, `test_results_screen`, `test_prepare_screen`,
  `test_crusade_deploy_ui`. `failures=0`. Windowed captures: pips in battle, Deploy and Results with names, looked at.
- [ ] **Step 5: References and smoke** (the dev muster has no veterans: the smoke rows must not move from Task 3's; say so). Non-crusade `bad=0`.
  Suite. Commit `feat: named veterans fight under rank pips, earn kills and fall for good, shown on Deploy and Results`.

### Task 9: Commanders in battle (review)

Spec: §8.1, §8.3, §8.4, CW3-31, CW3-34 to CW3-36. Needs 2, 3, 7.

**Files:**
- Modify: `src/game/mission/crusade_director.gd` (reads `WarCommander.plan(muster.commander)`: stage times, halt short, push wait, vanguard
  order, escorts, siege hold, wall rota every throw, crossbow flanks, hunting party targets; tags "EARLY CHARGE %d", "ESCORT", "SIEGE HOLDS %d",
  "HUNTERS"), `src/game/war/war_moments.gd` (the telegraph follows wave 2's time), `tools/dev/behaviour_check.gd` (`--commander=<id>`),
  `src/game/mission/crusade_info.gd` (Commander card spot).
- Tests: `tests/test_crusade_commander_battle.gd` (new).

**Interfaces:**
- Consumes: `WarCommander.plan`, `muster.commander` (7); `named` figures (8 when merged; the Hunter falls back to the Prophet without them).
- Produces: `CrusadeDirector.commander() -> String`; every knob read once at `_begin`; the Marshal path is CW3's (Tasks 1-3) battle bit for bit.

- [ ] **Step 1: Write the failing tests** (headless, dev muster): Marshal: positions checksum equal to no commander at all; Zealot: wave 2 leaves at
  70 s and its horn at 62 s, blocks press with no halt, push after 10 s idle, the EARLY CHARGE tag counts 10..1 before each charge; Siege-master at
  level 5: an escort block guards the ram at its pace and another the tower, the host waits at 9 until the first gate blow / dock / second stone or
  30 s, the SIEGE HOLDS tag counts, every stone at the wall while archers stand, idle <= 45 s with no cast (none run); Hunter at level 4 with three
  named: the knights' and riders' charge points are the Prophet then the named by rank, the guard joins at wave 3, crossbows prefer the Prophet
  and named in reach, the HUNTERS tag names the quarry; a stats checksum of every figure (health, blow, reach, swing, pace) and the morale weights
  equal across all four; none loses under every temperament (seed 1, both looks).
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_crusade_commander`, `test_crusade_director`, `test_crusade_tools`, `test_crusade_wall`, `test_war_line`.
  `failures=0`. Captures of each temperament's tag and move, looked at.
- [ ] **Step 5: Smoke** per temperament (`--commander=<id>`, ruin and dominion seed 1, none seed 1): outcomes printed. Non-crusade `bad=0`.
  Suite. Commit `feat: Halcyon's commanders lead: the Zealot charges early, the Siege-master waits for his engines, the Hunter goes for our leaders`.

### Task 10: The plate and the walk on the deck (review)

Spec: §4.3, §5.7, CW3-15, CW3-24. Needs 3a.

**Files:**
- Modify: `src/game/war/war_field_art.gd` (`_draw_gate`: plate on the lintel, `PLATE_LIFT`), `src/game/crowd/person.gd` (neutral
  `walk_anim_until`), `src/game/war/war_tower.gd` (`_cross_ramp` sets it), the director's deck glide (give-way) sets it (wired in Task 3's code
  if merged first; else a TODO the controller resolves at merge).
- Tests: `tests/test_war_field_art.gd` (plate rect), `tests/test_war_tower.gd` (the walk clip while crossing).

**Interfaces:** `WarFieldArt.PLATE_LIFT := 30.0`, `static func plate_rect() -> Rect2` (screen, relative to the gate node); `Person.walk_anim_until
:= 0.0` (a clock time: the walk clip is chosen while `now < walk_anim_until`).

- [ ] **Step 1: Write the failing tests.** The plate rect lies on the gatehouse (inside the gate sprite's rect) and off the screen rect of every
  rider lane point from y -16 to -9 and +9 to +16 at x 29.4 with a figure's 24 px height; a crossing load figure shows its walk clip; with
  `walk_anim_until` 0 a Person's clip choice is unchanged (non-War checksum).
- [ ] **Step 2: Run.** Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_people_art` (or the clip-choice suite). `failures=0`. Captures: the plate with riders passing and archers above;
  the load crossing the ramp (a short `--write-movie` clip if the walk needs judging); decide A-R2 (re-roll needed or not) and tell the art lane.
- [ ] **Step 5: References** non-crusade rows OK. Suite. Commit `fix: the town's plate on the gatehouse; the load and the archers walk on the deck`.

### Task 11: Routes, Passage, gate sets and references (review)

Spec: §6 (Passage), §9, §10, CW3-25, CW3-37, CW3-38. Needs 5, 8, 9, 10 (every battle change merged).

**Files:**
- Modify: `tools/dev/routes/crusade.gd` (Passage's policy; per-temperament clauses where the gate asks; `deploy_for` cells only by ruling),
  `tools/dev/crusade_gate.sh` (`--commander`, `--veterans`, `--named`, `--works=auto` with `--deploy=gate`; sets `cmd:<id>`, `wall:<N>`; `--bar`
  default 3; `MEDIAN_DRIFT`), `tools/dev/gate.sh` only if a new pass-through is needed, `tools/dev/refs/references.tsv` (101 re-recorded, 35 new),
  `tests/test_crusade_routes.gd`.

**Interfaces:**
- `crusade_gate.sh`: `--commander=<marshal|zealot|siege|hunter>` (default marshal), `--veterans=N --named=K` (hunter set), `--bar=2|3` (default 3);
  saves `crusade.<type>.alt.<deploy>.cmd-<id>.lv<N>.txt` and `crusade.<type>.alt.gate.wall.lv<N>.txt`; `--judge --set=base|pos|works|lv|cmd|wall|all`
  prints `set=cmd:<id> pass=K/6 none_lost=K/3 median=S idle=S PASS|FAIL`, `set=wall:<N> ...`; base adds `drift=<median-177>` and FAILs past +-15.
- Reference rows (seed 1): `crusade_cmd_{zealot,siege,hunter}_{none,<type>_play}_1` (21), `crusade_wall_lv{2,3}_{none,<type>_play}_1` (14).

- [ ] **Step 1: Write the failing test.** `test_crusade_routes.gd`: every policy uses only `GodTree.keys_for(type, 1)`; no filler by effect
  (CW-G1b); Passage never sets a lifted mark down within 3 of our line when our line's span is under 5 or our spirit under 60% (the rule the trace
  confirms; adjust the test to the trace's finding before implementing); `deploy_for` valid and <= 46 Faith.
- [ ] **Step 2: Trace Passage** on the CW3 tree first: `behaviour_check --scenario=crusade --case=play --god=passage:1 --deploy=ford --works=auto
  --seed=1 --look=day --trace` (and hill seed 3, `--deploy=auto --crusade-level=7` seed 1): the casts, our spirit and the line's state at each, in
  the report. Write the fix in the policy (spec §6) from what the trace shows.
- [ ] **Step 3: Run** the test. Expected PASS after the fix.
- [ ] **Step 4: Gate** through the lock, one type and one set per call, each under 10 minutes (`heavy.sh --slots=3 "cw3: gate <set> <type>" -- bash
  tools/dev/crusade_gate.sh --type=<t> ... --save=<dir> [--with-none]`): base (both looks), pos ford/hill, works x3, lv 2-7, cmd zealot/siege/hunter,
  wall 2/3; then `--judge=<dir> --set=all`. Expected: every set PASS at `--bar=3`, none lost everywhere, base median 150-240 and within 15 of 177,
  idle <= 45. A FAIL is fixed in spec §11's order (policy and deploy first), each change and its reason a ruling; a cell stuck at 2/3 after the
  policy and the line's numbers goes to the controller (spec Q5). (About 330 runs.)
- [ ] **Step 5: References** re-record the 101 `crusade_*` rows once (`refs_record.sh --only='^crusade_'`; outcome flips listed in the commit
  message), record the 35 new rows, then `refs_check --only='^crusade_'` `bad=0` and the non-crusade rows `bad=0`. Suite. Commit
  `feat: Crusade War 3 gate: every god 3/3 against every commander and the wall; Passage holds at the ford, the hill and level 7`.

### Task 12: Art import (review; blocked until the art lane delivers)

Spec: §13. Needs 4, 5, 10 and the accepted sheets.

**Files:**
- Modify: `assets/pixellab/warfield/terrain/src/*` (G1-G13) and `swatches.*` (re-run `make_warfield_terrain.py`), `assets/pixellab/warfield/cw3/*.png`
  (O1-O22) and `tools/dev/make_warfield_atlas.py` (`CW3` list, foot anchors) + `assets/pixellab/warfield/atlas.*`, the riders' frames (A-R1) and
  `tools/dev/make_people_atlas.py` re-pack + `assets/pixellab/war/atlas.*`, A-R2 if made; `WarFieldDressing.STAND_IN` keeps its entries (fallback)
  but `has_own` now answers true for each delivered name; the import check refuses key green (CW29) in every new sprite.
- Tests: `test_war_field_terrain` (swatches real, every name), `test_war_field_dressing` (`has_own` for every delivered name), `test_war_atlas`
  (rider cells unchanged in size), `test_war_figures`.

- [ ] **Step 1: Review** every sheet against spec §13.1 at 1x and zoomed, in both looks; record ACCEPTED or WEAK per asset with the reason in
  `.superpowers/sdd/2026-12-18-cw3/art-report.md`; WEAK goes back to the lane (up to 2 re-rolls).
- [ ] **Step 2: Import** and run the tests above. `failures=0`.
- [ ] **Step 3: Captures** (windowed, both looks, zoom 1 and far): the whole field, the lane at contact, the stream and ford (two frames for the
  flow), the dressing near the camp, the bank reeds, riders at the gallop (lances), the load on the ramp; looked at against the bar (figures read on
  every terrain).
- [ ] **Step 4: References** `^crusade_` and the non-crusade rows `bad=0` (art draws only; the bake never runs headless). Suite. Commit
  `feat: Crusade War 3 art: textured ground and water, the field's dressing, couched lances`.

### Task 13: Bench, sounds, launchers, rulings and the milestone gate (review: opus milestone review follows)

Spec: §13.5, §12, §0, §6 (Capital bench). Needs all.

**Files:**
- Modify: `src/game/war/war_sound.gd` (`LINE_BREAKS`, `NAMED_FALLS`, `COMMANDER_HORN` for the Zealot's early wave: existing one-shot cues only;
  `test_war_sound`), `docs/KAK_Crusade_War_Rulings.md` ("Crusade War 3": spec §14 plus every ruling made while building), launchers in
  `Desktop\KAK Test Builds` ("Play - Crusade Line.bat", "Play - Crusade Wall.bat" (level 3), "Play - Crusade Zealot.bat", "Play - Crusade Siege.bat"
  (level 5), "Play - Crusade Hunter.bat" (level 4, veterans), "Play - Crusade Named Results.bat" (`--show=results-crusade-named`), on
  `user://test_play.cfg` / `test_show*.cfg`).

- [ ] **Step 1: Sounds** and their test (each kind an existing non-loop cue). `failures=0`.
- [ ] **Step 2: Bench** on a quiet, plugged-in machine (memory `flow-needs-quiet-machine`: check BatteryStatus, no other Godot) with
  `--always-on-top --disable-vsync --bench-after=185`, three runs a row, median judged (CW2-T12b): Aldermere; crusade level 1 DAY and NIGHT (against
  Task 1's before); the Capital muster level 7 DAY and NIGHT with every work (R1). Pass: CW27 and spec §13.5 (draws <= Aldermere's and <= CW2's + 4;
  bake <= +150 ms). Over budget: profile first (`--bench-prof`), cut per-figure cost before counts.
- [ ] **Step 3: Whole gate** `--judge=<dir> --set=all --bar=3` from Task 11's saved lines re-run on the merged tree (with the art); `refs_check`
  all rows `bad=0`.
- [ ] **Step 4: Rulings** collected; spec §0 table checked line by line in the report; the user's answers to spec §15 copied when they come.
- [ ] **Step 5: Suite.** Commit `feat: Crusade War 3 sounds, bench and launchers`.

## Gate (what "done" means for the milestone)

- All suites green; no non-crusade reference row moved; the 101 `crusade_*` rows re-recorded once (Task 11) and unchanged since (Tasks 12-13
  draw only); the 35 new rows OK: 136 crusade rows.
- `crusade_gate.sh --judge --set=all --bar=3`: base 6/6 types 3/3 in both looks, none 6/6 lost, median 150-240 s and within 15 s of 177; pos:ford,
  pos:hill, lv:2-7, cmd:zealot, cmd:siege, cmd:hunter, wall:2, wall:3 each 6/6 types 3/3 with none lost 3/3; works lost 9/9; idle <= 45 s
  everywhere. Passage 3/3 at pos:ford, pos:hill and lv:7 (R1).
- The speed audit (Task 1) passes at levels 1, 5 and 7 in both looks.
- Bench within CW27 and spec §13.5 at level 1 and the Capital level 7, DAY and NIGHT (three runs, median).
- Captures looked at: two lines in contact, a bend and a break; the wall lined with archers, the tower among them, a stone on the walk, the
  crossbow stands; the textured ground and flowing water; the dressing; the plate clear of riders; named veterans' pips, Deploy and Results with
  names; each commander's tag and move; the World Map, Prepare and Deploy telling the commander at two resolutions.
- Art report: every asset ACCEPTED (or WEAK accepted by the controller with a reason).
- Every `Ruling:` in `docs/KAK_Crusade_War_Rulings.md`; spec §15's answers copied there when they come.

## Self-review

### Spec coverage

| Spec | Task(s) |
|---|---|
| §0 rules table | 11 (gate sets), 13 (line-by-line check) |
| §3.1 pace model and caps | 1 |
| §3.2-§3.4 hold the line, Halcyon's press, flank guard, the break | 2 |
| §4.1 textured bake, water | 4 (code, placeholder), 12 (art) |
| §4.2 dressing | 5 (code, stand-ins), 12 (art) |
| §4.3 plate | 10 |
| §5.1 wall walk | 3a |
| §5.2-§5.6 archers, deploy, tower, catapult, crossbows, riders, knights | 3 |
| §5.7 walk on the deck | 10 (+ A-R2 if needed) |
| §6 leftovers: lances, Passage, Capital bench | 12 (A-R1), 11 (Passage), 13 (bench) |
| §7 named veterans | 6 (data, settle), 8 (battle, screens) |
| §8 commanders | 7 (pick, words, screens), 9 (battle) |
| §9 routes | 11 |
| §10 gate and references | 11 (2 and 3 give early warnings) |
| §11 numbers | Numbers table above; homes per task |
| §12 tests and captures | every task |
| §13 art and frame budget | art lane + 12; 1, 5 (bench pairs), 13 (binding) |
| §14 rulings | each task; collected in 13 |
| §15 questions | the controller asks the user before Task 3 (Q2), Task 7 (Q3, Q4), Task 9 (Q1) merge; defaults stand if unanswered; Q5 at Task 11 |

### Types and names used across tasks (one spelling each)

- `WarPace.lead_speed`, `dress_cap`, `contact_cap`, `crew_cap`, `rout_speed`; `Person.speed_cap` (1); `Person.leash`, `WarSquad.hold_line`,
  `Order.PRESS`, `file_bend`, `place_in_block`; `WarFormation.file_of` (2).
- `WarWallWalk.slots`, `side_of`, `deck_h`, `give_way`, `on_walk`, `FRONT_X`, `BACK_X`, `WALK_H`, `DECK_PACE`, `GIVE_WAY`, `DECK_REACH`;
  `WarSquad.perched` (3a, 3, 10).
- `CrusadeDirector.wall_archers`, `archers_on_wall()`, `CONTACT_GAP`, `FLANK_REACH`, `BANNER_LINE_BREAKS`, `commander()` (2, 3, 9).
- `WarDeploy.HILL_LINE`, `UPHILL_BLOW`, `UPHILL_PACE`, `WALL_REACH_BONUS`, `WALL_COVER`, `FLANK_SHOT` (3, 5).
- `WarCatapult.WALL_EVERY`, `wall_turn()` (3, 9).
- `WarFieldTerrain.T_*`, `NAMES`, `ready()`, `texture()`, `rect()`, `toned()`; `WarFieldFloor.zone_map()`, `DETAIL_TEXTURED`; `WarFieldWater`
  (4, 12).
- `WarFieldDressing.baked`, `low`, `tall`, `solids`, `clear_of`, `STAND_IN`, budgets; `WarFieldAtlas.has_own` (5, 12).
- `WarFieldArt.PLATE_LIFT`, `plate_rect()`; `Person.walk_anim_until` (10).
- `GodSlot.named`, `named_serial`; `CrusadeBook.veteran_name`, `rank_of`, `rank_title`, `VET_GIVEN`, `VET_EPITHET`; `Conquest.name_veterans`,
  `NAMED_MAX`, `NAMED_MIN`, `NAME_KILLS`; `CrusadeMuster.named`; outcome `crusade.kills`, `crusade.named_fell`; bank result `named_fell`, `named_new`,
  `named_promoted`, `named_lost`, `named_living` (6, 8).
- `WarCommander.IDS`, `plan`, `words`; `CrusadeBook.commander_for`, `commander_name`, `commander_of`; `CrusadeMuster.commander`,
  `commander_name` (7, 9, 11).
- Harness: `--commander`, `--veterans`, `--named`, `--works=auto` at the gate; gate sets `cmd:<id>`, `wall:<N>`, `--bar` (8, 9, 11).
