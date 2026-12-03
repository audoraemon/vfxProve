# Tier 2 plan 2: The Feud, The Mask, The Usurper, The Trial, and the board switch. Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the last four Tier 2 missions on the groundwork from plan 1, gate each one, then move Tier 2's board slots from the five
old missions to the five new ones.

**Architecture:** Task 1 is groundwork that two or more missions need, plus plan 1's routed minors. After it:
- every new id, text file, test file, policy file and needs row is already registered, so the four mission groups only fill their
  own files and run in parallel worktrees without merge conflicts (the S10 pattern, applied to everything shared);
- WitnessLog also reports factions, subjects, buildings and causes.

Each mission follows the Omens split. A pure rules ledger (`<M>Ledger`: no Node, no rng, no clock of its own) holds the
"two kinds" rule. A world director (`<M>Director`, which also builds the mission's def in `make_def()`) spawns the people and feeds
the ledger from WitnessLog. Task 6 switches the board. It keeps the retired ids buildable for tools and saves, so no existing
reference row moves.

**Tech Stack:** Godot 4.7.2, GDScript; `tests/run_part.gd`, `tests/tier2_kit.gd`, `tools/dev/behaviour_check.gd`, `gate.sh`,
`god_gate.sh`, `refs_check.sh` / `refs_record.sh`; `kak-tools/heavy.sh`, `ci.sh`, `stage.sh`.

**Spec:** `docs/superpowers/specs/2026-12-01-kak-tier2-missions-design.md`. Sections 3, 4, 5.2-5.5, 7 and 8 bind, with these overrides:
- the user's decisions of 2026-12-03 (below);
- plan 1's rulings (`docs/superpowers/rulings/2026-12-03-tier2-omens-rulings.md`) and pre-flight
  (`docs/superpowers/rulings/2026-12-03-tier2-omens-preflight.md`): every ruling there still binds where it applies (B1-B6, S1-S25,
  F1-F9 and the ledger rulings);
- this plan's own rulings, marked **Ruling (plan 2)**. Each is also listed under Pre-flight notes.

The model for format and test style is plan 1: `docs/superpowers/plans/2026-12-01-kak-tier2-omens.md`.

## Global Constraints

- **Branches and worktrees (the user's decision 3).** Plan 2 starts only once The Three Omens has landed on `feat/staging`. Check with
  `git merge-base --is-ancestor a4f3c9e2 origin/feat/staging`.
  - Task 1 and Task 6: worktree `C:/BURIN_NITRO/Godot/GIT/vfxProve-t2p2`, branch `feat/tier2-plan2`, off `origin/feat/staging`.
  - Tasks 2-5: after Task 1 is committed, one worktree each, off `feat/tier2-plan2`: `vfxProve-t2-feud` (`feat/tier2-feud`),
    `vfxProve-t2-mask`, `vfxProve-t2-usurper`, `vfxProve-t2-trial`.
  - A fresh worktree copies `.godot` from `vfxProve-tier2`, then runs the import.
  - Never use a bare `git stash`. Before any merge, follow memory `check-before-every-merge`: a trial merge needs a throwaway commit.
- **The user's decisions of 2026-12-03 (override the spec).**
  1. The god gate never judges the median. Its bars are: wins 3/3, idle ≤ 45 s, and doing nothing loses 3/3. The median is printed
     only. No task tunes for pacing.
  2. `MissionBook.DAY_ONLY` (read by `GodNight.look_for`) may take a mission whose key sign cannot be seen at night. This plan rules:
     - The Feud: DAY_ONLY;
     - The Mask: DAY_ONLY;
     - The Usurper and The Trial play both looks, and their gates also run `--look=night`.
     A night-only gate failure that is a sight failure is fixed by joining DAY_ONLY, not by retuning.
  3. Build on `feat/staging`.
- **Tier 1 and Tier 2 rules (spec 3.1, 3.2) bind every mission.**
  - Verbs-only text (`MissionVerbs`). Every hint line names verbs of 3 or more playstyles (`test_mission_text` checks it).
  - DO NOT KILL tags. Every instant loss is a countdown.
  - The bell never loses: `m.lantern = LanternWatch.KIND_WATCH` (**Ruling (plan 2)**, the usual rule; the spec names it only for the
    Feud).
  - No luck. Every moving target is edge-arrowed.
  - Night variety: pick from vetted LAYOUTS with `NightVariety`. Each director has `static var forced_layout := -1` and
    `var variety: NightVariety = null` (S15).
  - Each power has one sign kind (`SignKinds`). **Each mission's rules need acts of two different kinds.** Its ledger tests pin this.
- **Read-only.** WitnessLog's additions and every director's `why_not()` and public reads change no simulation state
  (`ClarityKit.assert_read_only`). `why_not` never reveals hidden information (the Mask's Eyes).
- **References.** No existing row may move, except the Decree omens rows that Task 1D moves on purpose.
  - New rows go in new files `tools/dev/refs/god_t2_<id>.tsv`, named `god_<type>_<id>_play_<seed>` (6 types x seeds 1-3) and
    `god_ruin_<id>_none_<seed>` (seeds 1-3). That is 21 rows a mission.
  - Record them with `refs_record.sh` from a `refs_check.sh` run.
  - The retired missions' rows stay until the user says otherwise (spec 7 step 4).
- **The gate per mission (spec 4.3, decision 1).** Each must print PASS:
  - `god_gate --tier=2 --only=<id>`: `pass=6/6 none_lost=1/1 PASS`;
  - `--one-power`: `one_power_lost=24/24 PASS`;
  - once per remaining LAYOUTS index (`--layout=<i>`): idle ≤ 45 and wins 3/3;
  - for a mission that is not DAY_ONLY, the same with `--look=night`.

  **A one-power win stops the group.** It goes to the user as a design question, never as a tuning task or a note (spec 4.3).
- **Mission frame.** Each def is built with `MissionBook._tier2(id, name, brief)`:
  - `m.slots = 4` (S19);
  - `m.win_title` (spec section 1's results title, Task 1B);
  - no Unseen mark;
  - objectives in the order main, then deadline, then `ClockObjective(false, "Dawn", "dawn")`, so a win and a loss in the same step
    is a win (S3/F9).
- **Numbers (spec 5.2-5.5; first guesses, tuned only within the spec's intent; never shorten a deadline to pass):**

  | Mission | Setting | Value |
  |---|---|---|
  | Feud | patrols / beats | 3 of 5 vetted beats; 2 watchmen + 2 wardens each; same-side partners 2.6 apart |
  | Feud | grudge per act / brawl at | +50 / 100; same kind twice in a district adds 0 |
  | Feud | captains | walk out at grudge 50; calm to 0 over 8.0 s once there; each replaced once from the Hall |
  | Feud | brawl | counts for good; burns out after 20.0 s |
  | Feud | Concord / dawn | 270.0 s (delayed while a captain is not at the Hall) / 330.0 s |
  | Mask | suspects | 12 in 4 groups of 3 at 4 of 6 vetted places; 2 Eyes; one timid innocent per group (+ one aloof, Ruling M1) |
  | Mask | Eyes leave / walk | 180.0 s / about 40 s; a fear tell runs 4.0 s toward the Temple |
  | Mask | warned run | at least 35 s; escort of 2 wardens closing to 0.6; the two runners kept at least 2.4 apart |
  | Usurper | rivals | Vey + 3 men (Ruling U1) on the north beats; Brask + a drill of 6 in the barracks yard |
  | Usurper | Oren | gold, DO NOT KILL, walks one of 4 vetted wall beats, never within 5.0 of Vey or Brask |
  | Usurper | disgrace / alibi | seen by 3 of his own men / 4 people see Oren 6.0 or more from the death |
  | Usurper | march to the cells | about 45 s (countdown) |
  | Trial | clock | Accuser preaches 90.0; crowd from 120.0; platform done 150.0; Magistrate walks 165.0; Hesta marched 180.0; trial 210.0, runs 20.0 s |
  | Trial | crowd needed / replacements | 15 / one deputy accuser, one second magistrate, one rebuild, one regather |

- **Saves.** Scripted windowed runs use `user://test_*` files, never `kak_save.cfg`.
- **New class names.** After adding a `class_name`, run `$G --headless --path . --import` before headless runs.
- **Commits** end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Commands** (from the worktree root; `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`; `H=/c/BURIN_NITRO/Godot/GIT/kak-tools`):
  - One suite: `$G --headless --path . --script res://tests/run_part.gd -- --only=<suite>`. Expected:
    `part=1/1 suites=N checks=N failures=0`. `--only` is a substring match.
  - Light (no lock): one or two suites, and a handful of reference rows (`bash tools/dev/refs_check.sh --only='<regex>' --jobs=2`).
  - Heavy, through the queue. Every label starts with "tier2":
    - gates and refs over about 20 rows: `bash $H/heavy.sh --slots=N "tier2: <what>" -- <cmd>`;
    - FLOW (exclusive, quiet machine): `bash $H/heavy.sh "tier2: FLOW" -- "$G" --path . --audio-driver Dummy --scene
      res://scenes/game.tscn -- --flow-test`. Expected: `FLOW result ... failures=0`.
  - Full suite and all references: **only on GitHub**, `bash $H/ci.sh --seat=tier2 --wait`. Expected: no real FAIL. Frame-time
    FAILs, MISMATCH and FLIP lines are report-only and are read by hand. Never run `run_suite_parallel.sh` locally.
- **Play launchers.** Each mission gets `C:/Users/dorae/OneDrive/Desktop/KAK Test Builds/Play - <Mission>.bat`:
  ```
  @echo off
  start "" "C:\BURIN_NITRO\Godot\Godot_v4.7.2-stable_win64.exe" --path "<worktree, backslashes>" -- --play=<id>
  ```
  Keep the bare `--`. Godot hands the game only the arguments after it.
- **Records.** At the end of each group and at Task 6:
  - Dev Ledger via ArtifactData (memory `kak-dev-ledger`), then refresh #board;
  - #ideas tags per memory `discord-idea-done-protocol` when an idea is involved.

## Review Focus

1. **One event that reaches two districts, patrols or groups** (a roaming Tornado across two Feud beats; a Scatter seen by two Mask
   groups). Each district or group takes at most one act from one event, with that event's kind. No event is counted twice.
   Tasks 2A and 3A pin it.
2. **`why_not` and the tags never reveal an Eye** before the tests unmask him. The banner after harm ("AN INNOCENT - THE EYES ARE
   RUNNING") is the director's, after the fact. A `why_not` aimed at any suspect returns the same text whether he is an Eye or not.
   Task 3C pins it.
3. **One act that takes both rivals** (a Scatter in the yard while Vey passes). Both fall to one kind: Oren is accused, alibi or
   not. Task 4A pins it at the ledger level, and Task 4B pins it with a real cast.
4. **A break during the trial's 20 s, and the win and the verdict in the same step.** A durable break inside the 20 s stops the
   verdict. Win before loss holds by objective order. Task 5B pins both.
5. **Saves across the board switch.** A save that cleared retired Tier 2 missions keeps its clears, bests and open Wrath tier. A god
   saved mid-night in a retired mission still counts as in a night. Task 6A pins both.

---

## Task 1: Shared plan-2 groundwork and plan 1's routed minors

Tasks 1A-1D run in order on `feat/tier2-plan2`. Each commits on its own. Tasks 2-5 branch only after 1D.

### Task 1A: WitnessLog for plan 2 (factions, subjects, buildings, causes; T5 M1)

**Files:**
- Modify: `src/game/mission/witness_log.gd`
- Modify: `src/game/rules.gd` (add one public read)
- Test: `tests/test_witness_log.gd` (extend)

**Interfaces:**
- Consumes: `EnvironmentField.structure_destroyed(s, kind)`, `structure_blighted(s)`, `structure_removed(s)` (via `crowd._env`);
  `Rules.credited_key`; `Crowd.witnesses_of` / `can_witness`.
- Produces on WitnessLog:
  - `func set_factions(factions: Dictionary) -> void`: StringName -> Array of Person, held by reference, so a director's lists stay
    live.
  - New event keys, always present:
    - `"id"`: int. The log's running count, unique per event. FeudLedger's `spent` rule uses it.
    - `"factions"`: StringName -> Person or null. The nearest living, out-of-doors member of that faction within the event's own
      sight of its point. Victims are excluded.
    - `"subjects"`: Array[Person]. The people a quiet cast took without killing (asleep, lured, whispered, maddened, enthralled), read at
      the log.
    - `"structures"`: Array[Structure]. The buildings or things the sign destroyed, rotted or took away.
  - `const CAUSE_WINDOW := 6.0`.
  - `func cause_of(p: Person, window := CAUSE_WINDOW) -> Dictionary`: the newest event within `window` seconds where `p` is, in
    this order, a victim, a subject, or a witness. `{}` if there is none.
  - `func structure_cause(s: Structure) -> Dictionary`: the newest event whose `structures` holds `s`, or `{}`.
- Building events:
  - A structure destroyed with a credited key joins that key's settling loud event, if there is one. Otherwise it is an event of
    its own: that key's kind, witnesses within the key's sight.
  - `structure_blighted`: a `&"plague"` event, key `"blight"`.
  - `structure_removed` within 6.0 s after a `skylift` cast whose point lies within the lift's radius: a `&"vanishing"` event, key
    `"skylift"`.
- On Rules: `func credit_near(kind: StringName, at: Vector2, reach: float) -> Dictionary`, read-only. It returns the newest cast
  credited with `kind` whose point lies within `reach` of `at`; failing that, what `_credit(kind)` gives. **T5 M1:** WitnessLog's
  OWN_DUSK branch calls `credit_near(kind, body.ground_pos, Crowd._cast_radius("doom") + 0.1)` instead of the private `_credit`.

- [ ] **Step 1: Set up the worktree.** Create it as in Global Constraints. Run the import, then `--only=test_witness_log`.
  Expected: failures=0.
- [ ] **Step 2: Write the failing checks** in `test_witness_log.gd`, with `ClarityKit.world(MissionBook.warning())` and
  `Tier2Kit.cast` / `run`:
  - `"factions: a Smite on a man of side A logs the nearest of side B and of side A; the victim is neither"`. Set factions over two
    fixed lists, standing as in a Feud patrol.
  - `"a faction with no member in the event's sight logs null"`.
  - `"a Slumber's sleepers are its subjects (and its witnesses, B2)"`.
  - `"a stall destroyed by a Smite joins the SKY event's structures: one event"`.
  - `"a blighted stall logs one PLAGUE event holding the stall"`, and `"a lifted stall logs one VANISHING event holding it"`.
  - `"cause_of: the sleeper -> trance; a man who saw a Scatter 3 u off -> earth; nothing within 6 s -> {}"`.
  - `"structure_cause names the event that took the stall"`.
  - `"two Dooms 3 u apart: a death beside the first is judged over the first doom's own patch (credit_near, T5 M1)"`. A man inside the
    first patch, past its kill circle, is among the witnesses.
  - Extend the existing read-only snapshot check with `set_factions` and a structure event.
- [ ] **Step 3: Run them.** Expected: FAIL.
- [ ] **Step 4: Implement.** The log only listens, still draws from no rng, and `teardown()` also disconnects the three environment
  signals.
- [ ] **Step 5: Run** `test_witness_log`, `test_three_omens` and `test_suspicion`. Expected: failures=0.
- [ ] **Step 6: Prove the omens rows do not move.**
  `bash $H/heavy.sh --slots=6 "tier2: 1A omens refs" -- bash tools/dev/refs_check.sh --only='^god_[a-z]+_omens_' --jobs=6`.
  Expected: `bad=0`.
- [ ] **Step 7: Commit.** `feat: WitnessLog factions, subjects, buildings and causes; Doom's own patch read publicly (Tier 2 plan 2)`.

### Task 1B: Register the four missions (stubs), results titles, DAY_ONLY by id (T5 M6)

**Files:**
- Create: `src/game/mission/{feud,mask,usurper,trial}_director.gd`. Each is a stub: class `FeudDirector` / `MaskDirector` /
  `UsurperDirector` / `TrialDirector` extends MissionDirector, with:
  - `const DAY_ONLY := false`;
  - `static var forced_layout := -1`;
  - `static func make_def() -> MissionDef`: a `_tier2` frame, `slots = 4`, `lantern = KIND_WATCH`, and only
    `ClockObjective(false, "Dawn", "dawn")`.
- Create: `tests/test_{feud,mask,usurper,trial}.gd` and `tests/test_{feud,mask,usurper,trial}_rules.gd`, each `static func run(t)`
  with no checks yet. Register all eight in `tests/run_all.gd`.
- Modify: `src/game/mission/mission_book.gd`:
  - consts `FEUD := "feud"`, `MASK := "mask"`, `USURPER := "usurper"`, `TRIAL := "trial"`;
  - `TIER2_NEW` gets all five ids;
  - `static func feud() -> MissionDef: return FeudDirector.make_def()`, and the same for the other three;
  - `tier2_new_missions()` lists all five;
  - `static func day_only(id: String) -> bool`: `DAY_ONLY.has(id)`, or the director's `DAY_ONLY` const for a `TIER2_NEW` id.
- Modify: `src/game/god/god_night.gd` (`look_for` reads `MissionBook.day_only(id)`).
- Modify: `src/game/mission/mission_needs.gd`:
  - four rows, `["temple"]` each, each under its own comment line, so the groups' edits never touch neighbouring lines;
  - **T5 M6:** the `three_omens` row becomes `["temple"]`, since its SPOTS are consts.
- Modify: `src/game/mission/text/{feud,mask,usurper,trial}_text.gd`: one default step and one line each, verbs only, so
  `test_mission_steps` stays green.
- Modify: `src/game/descend/tier_book.gd`: `TYPES` gets `"feud": "Feud"`, `"mask": "Mask"`, `"usurper": "Usurper"` and
  `"trial": "Trial"`.
- Modify: `src/game/mission/mission_def.gd`: `var win_title := ""` and `var lose_titles := {}` (reason -> title).
- Modify: `src/game/ui/results_screen.gd`: `static func title_for(won: bool, reason: String, def: MissionDef = null) -> String`.
  - A won night with a non-empty `def.win_title` shows it.
  - A lost night shows `def.lose_titles[reason]` when the def has that reason.
  - Otherwise it works as before. The caller passes `MissionBook.get_mission(_result.mission)`.
- Modify: `MissionBook.three_omens()`: `win_title = "THE HERALD"`, and `lose_titles = {"sermon": "THE SERMON ENDS"}`. Today an Omens
  loss reads The Sermon's "THE CROWD BELIEVES".
- Tests: `test_mission_needs`, `test_mission_book`, `test_god_night`, `test_unseen_play`, `test_board_test_mode`, and the suites
  that call `title_for` (`grep -l title_for tests/`).

**Interfaces:**
- Produces:
  - the four director classes and `make_def()`;
  - `MissionBook.FEUD/MASK/USURPER/TRIAL` and `day_only(id)`;
  - `MissionDef.win_title` / `lose_titles` and the three-argument `title_for`;
  - the registered test and text files.

  Groups 2-5 fill these and never edit `mission_book.gd`, `mission_text.gd`, `run_all.gd`, `tier_book.gd` or `results_screen.gd`.

- [ ] **Step 1: Write the failing checks.**
  - `test_mission_needs`: the count pin goes from 30 to 34. Add a new reverse check over `TIER2_NEW`:
    `"every need a Tier 2 row lists is read by its director (T5 M6)"`. It reuses `_reads_are_needs`' scan and asserts row ⊆ reads.
  - `test_mission_book`:
    - `"each TIER2_NEW id builds its own def at tier 2 with 4 slots and the watch Lantern (omens: the omen Lantern)"`;
    - `"day_only: three_omens yes; feud/mask/usurper/trial follow their director's DAY_ONLY"`;
    - `"title_for: a won three_omens reads THE HERALD; a lost one by sermon reads THE SERMON ENDS; a def without titles changes
      nothing"`.
  - `test_god_night`: `"look_for: a DAY_ONLY id is always DAY"`. Change it from the const to `day_only()`.
  - `test_unseen_play`: `"play_id accepts every TIER2_NEW id"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement the files above.** Then run the import.
- [ ] **Step 4: Run** `test_mission_needs`, `test_mission_book`, `test_mission_steps`, `test_mission_hints`, `test_mission_text`,
  `test_god_night`, `test_unseen_play`, `test_board_test_mode`, `test_tier_board`, `test_god_rite` and the `title_for` suites.
  Expected: failures=0.
- [ ] **Step 5: Commit.** `feat: register The Feud, The Mask, The Usurper and The Trial (stubs); results titles from the def; DAY_ONLY by id`.

### Task 1C: Gate tooling for five Tier 2 scenarios

**Files:**
- Modify: `tools/dev/routes/god_t2.gd`
- Create: `tools/dev/routes/god_t2/{feud,mask,usurper,trial}.gd` (stubs)
- Modify: `tools/dev/routes/god_t2/omens.gd` (add `one_power_targets`)
- Modify: `tools/dev/behaviour_check.gd`, `tools/dev/gate.sh`, `tools/dev/god_gate.sh`
- Modify: `tests/tier2_kit.gd`, `tests/test_three_omens.gd` (use the moved helper)
- Test: `tests/test_god_routes.gd` (extend)

**Interfaces:**
- Produces on `god_t2.gd`:
  - `const SCENARIOS := ["omens", "feud", "mask", "usurper", "trial"]`;
  - `FILES` for all five;
  - `const MISSION_IDS := {"omens": "three_omens", "feud": "feud", "mask": "mask", "usurper": "usurper", "trial": "trial"}`;
  - `static func force_layout(scenario: String, i: int) -> void`, which sets that director's `forced_layout`;
  - `static func act_only(scenario: String, key: String, bc, ctx: Dictionary) -> String`. It is the B6 bot, now generic: each look
    it casts `key` at the next target of `FILES[scenario].one_power_targets(bc, ctx) -> Array[Dictionary]` in turn. A target is
    `{at: Vector2, who: Person or null, what: String, pool: Array, dir: Vector2}`;
  - `static func extras_for(key, bc, ctx, target: Dictionary) -> Dictionary`. Bound's partner comes from `target.pool`. Windfall's
    direction comes from `target.dir` (else orthogonal to `at - who`).
- Each policy stub has:
  - `const FILLED := []`;
  - `act_<type>` for all six types, returning `""`;
  - `state` returning `""`;
  - `one_power_targets` returning `[]`.
- `omens.gd`'s `one_power_targets` yields exactly today's order: for each unbelieving crowd, its priests, then its middle. So
  Omens' one-power runs are unchanged.
- behaviour_check:
  - `elif scenario in GOD_T2.SCENARIOS: mission.mission_id = GOD_T2.MISSION_IDS[scenario]`;
  - the dispatch `if scenario in GOD_T2.SCENARIOS: await _god_route(...)`. These replace the two omens-only branches;
  - `--layout=<i>` calls `GOD_T2.force_layout(scenario, i)` and is refused off a Tier 2 scenario;
  - `_god_route` passes `scenario` to `act_only`.
- `gate.sh` passes `--look=night` through (XARG).
- `god_gate.sh`:
  - for `--tier=2`, it reads `SCENARIOS` from `god_t2.gd`;
  - it passes `--layout=<i>` and `--look=night` through to every gate.sh call;
  - with `--look=night`, its last line carries ` look=night`.
- `Tier2Kit.walk(s: Dictionary, seconds: float, tick := Callable())`: today's `test_three_omens._run` (with `Person.frame_no` and
  `crowd.step_people`), shared by the four world suites.

- [ ] **Step 1: Write the failing checks** in `test_god_routes.gd`:
  - `"every god_t2 scenario has a FILES entry, a MISSION_IDS id in TIER2_NEW, act_<type> for all six types, state and
    one_power_targets"`;
  - `"GodT2.loadout(type) == keys_for(type, 2) for all six"` (kept);
  - `"omens' one_power_targets lists each unbelieving crowd's priests, then its middle"`, on a Three Omens world.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement.** Then run `test_three_omens` on `Tier2Kit.walk`. Expected: failures=0.
- [ ] **Step 4: Smoke-run the stubs and prove Omens unchanged.**
  - `bash $H/heavy.sh --slots=2 "tier2: 1C smoke" -- bash tools/dev/gate.sh feud --god=ruin:2 --wins=3 --jobs=2`. Expected: a
    verdict line `gate feud route=god:ruin ...`. A loss is fine.
  - `bash $H/heavy.sh --slots=4 "tier2: 1C omens one-power" -- bash tools/dev/god_gate.sh --tier=2 --only=omens --one-power
    --jobs=4`. Expected: `one_power_lost=24/24 ... PASS`.
  - The 1A refs regex again. Expected: `bad=0`.
- [ ] **Step 5: Commit.** `dev: Tier 2 gate for five scenarios -- generic one-power bot, --layout and --look=night pass-through`.

### Task 1D: The Three Omens' routed minors (T8 M3, T8 M5, then T8 M2 and its rows)

**Files:**
- Modify: `src/game/mission/omens_director.gd`, `src/game/mission/omens_ledger.gd`, `src/game/crowd/crowd.gd`
  (`func walk_grid() -> WalkGrid`, a read)
- Modify: `tools/dev/routes/god_t2/omens.gd`
- Modify: `src/game/game.gd` (`static func play_might_tier(play_id: String, play_type: String, in_campaign: bool, in_endless: bool)
  -> int`, 0 = leave the default; `_build_mission` calls it)
- Modify: `tools/dev/refs/god_t2_omens.tsv` (Decree rows only)
- Test: `tests/test_god_routes.gd`, `tests/test_unseen_play.gd`

**Interfaces:**
- Produces:
  - `OmensDirector.opener_of(i: int) -> Dictionary` (a copy);
  - `OmensDirector.on_guard(v: Variant, i: int) -> bool`;
  - `OmensDirector.clock() -> float`;
  - `OmensLedger.opener(i: int) -> Dictionary`;
  - `Crowd.walk_grid()`;
  - `Game.play_might_tier`.

- [ ] **Step 1 (T8 M3): Write the failing check.** `"no god_t2 policy reads a private member of the director, ledger or crowd"`. It is
  a source scan of every `FILES` script for `\b(d|ledger|crowd)\._[a-z]` and `\._grid\b`.
- [ ] **Step 2: Run it.** Expected: FAIL (omens.gd:58, 98-99, 159, 497, `d._clock`).
- [ ] **Step 3: Add the public reads.** Switch omens.gd to them, with no other change.
- [ ] **Step 4: Run** `test_god_routes` and `test_three_omens`, and the omens refs regex (1A step 6). Expected: failures=0 and
  `bad=0`. Every omens row is unchanged.
- [ ] **Step 5 (T8 M5): Write the failing check** in `test_unseen_play`:
  - `"play_might_tier: three_omens as ruin -> 2"`;
  - `"tax_collector -> 1"`;
  - `"no --play type -> 0"`;
  - `"a campaign or endless night -> 0"`.

  Then extract the helper, call it from `_build_mission`, and run `test_unseen_play`. Expected: failures=0.
- [ ] **Step 6 (T8 M2): Fix the Decree bond stall** in `act_decree`.
  - Move the bond block above "Shown".
  - While a bond is pending and `cast_amber` fails, do not `return ""`. Fall through to the other crowds.
  - While a bond is pending, every other cast needs `_might(ctx) - might(key) >= might("noleave") + might("breath")`, so the
    bond's Might stays reserved.
  - A bond older than `BoundFx.SPAN - 2.0` is dropped.
- [ ] **Step 7: Run Decree on every layout.** For each i in 0-9:
  `bash $H/heavy.sh --slots=4 "tier2: 1D decree L<i>" -- bash tools/dev/god_gate.sh --tier=2 --only=omens --type=decree
  --layout=<i> --jobs=4`. Expected: wins 3/3 and idle ≤ 45 on each. Layout 2 had idled 52 s.
- [ ] **Step 8: Re-record the Decree omens rows.**
  - `bash $H/heavy.sh --slots=6 "tier2: 1D omens refs" -- bash tools/dev/refs_check.sh --only='^god_[a-z]+_omens_' --jobs=6 >
    /tmp/omens.txt`. Expected: only `god_decree_omens_*` rows MISMATCH.
  - Then run `bash tools/dev/refs_record.sh /tmp/omens.txt --checksums --only='^god_decree_omens_'`.
  - Re-run the check. Expected: `bad=0`.
- [ ] **Step 9: Full checks for Task 1.** `bash $H/ci.sh --seat=tier2 --wait`. Expected: no real FAIL. Every reference row matches,
  except the Decree rows re-recorded in step 8.
- [ ] **Step 10: Commit** in two commits, M3/M5 first:
  - `fix: Omens policies use public reads; pin the --play Might tier (plan 1 minors T8 M3, M5)`;
  - `fix: Decree's Omens bond no longer stalls the other crowds; its omens rows re-recorded (T8 M2)`. The body lists each moved row.

---

## Task 2: The Feud (spec 5.2): turn the town on itself

Worktree `vfxProve-t2-feud`. Scenario and id: `feud`. **DAY_ONLY: yes.** Blame for a death needs the dead man's same-side
partner, 2.6 away, to see it. Patrol members are on watch (`Person.watch_far`), so they see a death within `WATCH_SIGHT` 4.0 x the
look: 3.0 by day, which reaches 2.6, and 1.8 at night, which does not. (The plain death sight, 1.5 by day, would not reach him
either.)

### Task 2A: FeudLedger, the grudge rules

**Files:** Create `src/game/mission/feud_ledger.gd`. Test `tests/test_feud_rules.gd` (registered in 1B).

**Interfaces:**
- Produces `class_name FeudLedger extends RefCounted` with:
  - `const ACT := 50.0`, `const BRAWL_AT := 100.0`, `const NEED_BRAWLS := 2`;
  - `func setup(districts: int) -> FeudLedger`;
  - `func offer(district: int, act: StringName, kind: StringName, event_id: int) -> StringName`:
    - `act` is `&"blamed"`, `&"attack"` or `&"shame"`;
    - the result is `&"raised"`, `&"brawl"`, `&"same_kind"`, `&"no_kind"`, `&"spent"` (this event has already acted on this
      district), `&"brawled"` or `&"sealed"`;
  - `func calm(district: int, amount: float) -> void`;
  - `func halve_all() -> void`;
  - `func seal() -> void` (the Concord);
  - `func grudge(d: int) -> float`, `func kinds(d: int) -> Array[StringName]`, `func brawled(d: int) -> bool`;
  - `func brawls() -> int`, `func won() -> bool`.
- **Ruling (plan 2) F1:** a district calmed to 0 forgets its kinds, so Recovery is possible. Halving keeps them.

- [ ] **Step 1: Write the failing tests:**
  - `"two acts of different kinds: 100, brawl"`;
  - `"the same kind twice: same_kind, grudge stays 50"`;
  - `"kind &\"\" (cloak): no_kind"`;
  - `"one event offered twice to a district: spent (Review Focus 1)"`;
  - `"one event, two districts: each raised once"`;
  - `"calm to 0 forgets the kinds; the same kind then raises"`;
  - `"halve_all keeps kinds"`;
  - `"a brawled district stays brawled; offers say brawled"`;
  - `"after seal(): sealed, nothing rises"`;
  - `"won() at two brawls"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement it.** Pure logic.
- [ ] **Step 4: Run them.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: FeudLedger, the Feud's grudge rules (two kinds per district)`.

### Task 2B: FeudDirector, the def and the world

**Files:** Modify `src/game/mission/feud_director.gd` (the stub) and the `feud` row of `mission_needs.gd`. Test `tests/test_feud.gd`.

**Interfaces:**
- Consumes:
  - FeudLedger (2A);
  - `WitnessLog.set_factions`, `cause_of`, `structure_cause` (1A);
  - `Person.side` with `fight(null, BRAWL_SECONDS, blow, Person.FightRule.OTHER_SIDE)` for the brawl;
  - `Crowd.suspicion.became_known`.
- Produces on FeudDirector:
  - `const BEATS: Array` (five vetted closed waypoint loops), `const LAYOUTS` (the triples of five), `const CAMERA_AT`;
  - `const DAY_ONLY := true`;
  - `var patrols: Array` (per district `{watch: Array[Person], wardens: Array[Person]}`);
  - `var captains: Array[Person]` (watch, temple);
  - `var ledger: FeudLedger`, `var witness_log: WitnessLog`;
  - `func concord_left() -> float`;
  - `func blamed_plate(p: Person) -> String` (`"BLAMED"` or `""`);
  - overrides `stars_stopped` (= brawls), `stars_total` (2), `tags`, `strip_rows`, `hint_phase(s)` and `why_not`.
- Places:
  - the Watch House is `barracks`;
  - the Temple gate is `lantern_door()`;
  - the Hall is `_house_near(Places.at(&"market_square"))`, tagged HALL.

  The row lists exactly what the director reads.
- How an act is read. One event gives at most one act per district (ledger `spent`). Priority: blamed > attack > shame.
  - **Blamed:** a patrol member of side A is killed, burned, sickened or lifted (`cause_of`). A side-A member is among that event's
    witnesses. The event's `factions[B]` stands nearer to the victim than the nearest living side-A member. **Ruling (plan 2) F2:**
    blame looks only at the two sides' nearest (factions), never at a passer-by, so there is no luck.
  - **Attack:** within `CAUSE_WINDOW` after an event, a side-B member fights a side-A member: whispered, maddened, raised dead of side
    B, or the guard set on him by Redefine. The kind is the event's.
  - **Shame:** a side-A member flees, sleeps or is held, and a side-B member is among the event's witnesses.
  - **A post struck or burning** (the Destruction route; `structure_cause` of the barracks or the Temple): blamed harm to that
    side. The district is the one whose patrol is among the event's witnesses and has a side-A member there. The other side must
    be nearest, as above.
  - An unblamed harm adds nothing. The town's alarm is as usual.
- The town reacts:
  - at grudge 50, both captains walk to that district and calm it to 0 over 8.0 s once there;
  - a lost captain is replaced once from the Hall;
  - on `became_known`, `halve_all()` once, with the banner `"THEY SEE THE GOD'S HAND"`;
  - the Concord happens at 270.0 s if both captains stand at the Hall, else when they are both back. That is an
    `EventObjective("concord", "Concord signed", "concord")`.
- Def: `win_title = "THE PUPPET MASTER"`, `lose_titles = {"concord": "THE CONCORD IS SIGNED"}`. Objectives:
  `[StarsObjective("Two districts brawl", "feud", "Districts brawling"), EventObjective(concord), ClockObjective(dawn)]`.

- [ ] **Step 1: Write the failing world tests** with `ClarityKit.world(MissionBook.feud(), null, before)`, a fixed layout,
  `Tier2Kit.cast` and `Tier2Kit.walk`:
  - `"setup: three patrols of 2+2 on three of five beats, 2.4 u apart; same-side partners 2.6 apart; each member's nearest other-side man nearer than his partner"`;
  - `"every LAYOUTS choice keeps that formation on its whole beat"` (walk `NightVariety.fixed([i])`);
  - `"Doom a warden: his partner sees it, a watchman is nearest: +50, BLAMED plate on the watchman"`;
  - `"a harm with no other-side man nearest: grudge 0"`;
  - `"Smite then Ember in one district: brawl; it burns out by 20 s and still counts"`;
  - `"the same kind twice: 50, the director's banner THEY HAVE SEEN THAT TRICK"`;
  - `"a Tornado across two beats raises each district once (Review Focus 1)"`;
  - `"Ember the Watch House seen by its patrol, a warden nearest: blamed, +50 (fire)"`;
  - `"grudge 50: the captains walk there and calm it to 0 over 8 s; a killed captain is replaced once"`;
  - `"the town knows: every grudge halves once, banner THEY SEE THE GOD'S HAND"`;
  - `"doing nothing: lost at 270 s, reason concord"`;
  - `"a captain held away: the Concord waits"`;
  - `"second brawl and the Concord in one step: won"`;
  - `"a toll turns the watch Lantern as on any watch night"`;
  - `"the director's reads and why_not are read-only"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement the director and `make_def()`.**
  - Patrol members get `watch_far = true` and `side` 1 (watch) or 2 (wardens).
  - Hold them on their beats through an evacuation (`_hold_all`).
  - Factions are set as `{&"watch": [...], &"wardens": [...]}`, kept live.
  - Tags:
    - the patrols blue and red;
    - a district's grudge shown "GRUDGE 50";
    - the captains edge-arrowed;
    - the Concord countdown on the strip.
- [ ] **Step 4: Run** `test_feud`, `test_feud_rules`, `test_mission_needs` and `test_mission_book`. Expected: failures=0.
- [ ] **Step 5: Commit.** `feat: The Feud -- patrols, grudge, captains, the Concord (DEV tab)`.

### Task 2C: The Feud's words

**Files:** Fill `src/game/mission/text/feud_text.gd`. Modify `feud_director.gd` (`why_not`). Test: `test_feud.gd`.

**Interfaces:** `why_not(key, at)` predicts from the current state only (S9):
- `"THEY HAVE SEEN THAT TRICK"`: the kind is already in the district a patrol in reach walks;
- `"NO ONE TO BLAME"`: a harm with no other-side man nearest the likely victim;
- `"THEY SEE THE GOD'S HAND"` stays a director banner;
- `""` if any act could count.

- [ ] **Step 1: Write the failing checks:**
  - `"each why_not fires for its case"`, one real cast each;
  - `"every banner fits the hint plate"`: `UiTheme.wrap(b, Hud.HINT_W, UiTheme.TEXT_S).size() <= Hud.HINT_LINES`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Write the copy.** Steps per phase (`""`, `"one"` = one brawl), in verbs only. For example: "Kill, scare or lead one of
  a patrol so the other side takes the blame; then a different sign in the same street. Hold the captains (gold) from the Hall."
  Then implement `why_not`.
- [ ] **Step 4: Run** `test_feud`, `test_mission_text`, `test_mission_steps`, `test_mission_hints` and `test_mission_verbs`.
  Expected: failures=0.
- [ ] **Step 5: Commit.** `feat: The Feud's steps, hints and why-not banners (verbs only)`.

### Task 2D: The Feud's six god routes, gate, references and launcher

**Files:**
- Modify: `tools/dev/routes/god_t2/feud.gd`
- Create: `tools/dev/refs/god_t2_feud.tsv`
- Create: `C:/Users/dorae/OneDrive/Desktop/KAK Test Builds/Play - The Feud.bat`
  (`... --path "C:\BURIN_NITRO\Godot\GIT\vfxProve-t2-feud" -- --play=feud`)

**Interfaces:** `act_<type>(bc, ctx)` for six types, `FILLED` (all six), `state`, `one_power_targets`. Targets: for each unbrawled
district, its patrol's wardens, then its watchmen, then the patrol's middle; then the captains. Reads use public director reads
only (1D's scan).

- [ ] **Step 1: Write the six policies** from the spec 5.2 sketches.
  - Ruin: Smite, then Ember.
  - Death: Death Mark, then Raise.
  - Veil: Doom, then Slumber.
  - Passage: Hellspark, then Skylift.
  - Decree: Breath, then Redefine.
  - Dominion: Whisper, then Madness.

  Each policy also deals with a captain who walks in.
- [ ] **Step 2: Run the god gate.**
  `bash $H/heavy.sh --slots=4 "tier2: feud gate" -- bash tools/dev/god_gate.sh --tier=2 --only=feud --jobs=4`. Expected:
  `pass=6/6 none_lost=1/1 PASS`. Retune policies first, and the opposition only within the spec.
- [ ] **Step 3: Run the one-power gate** (`--one-power`). Expected: `one_power_lost=24/24 PASS`. Any one-power win: **stop** and
  report to the user.
- [ ] **Step 4: Run per layout.** For each remaining LAYOUTS index i: the god gate with `--layout=<i>`. Expected: PASS each.
- [ ] **Step 5: Record the 21 rows.**
  `bash $H/heavy.sh --slots=6 "tier2: feud refs" -- bash tools/dev/refs_check.sh --only='^god_[a-z]+_feud_' --jobs=6`, then
  `refs_record.sh ... --checksums`, then re-check. Expected: `bad=0`.
- [ ] **Step 6: Run the full checks.** `bash $H/ci.sh --seat=tier2 --wait`. Expected: no real FAIL, and no pre-existing row
  moved.
- [ ] **Step 7: Write the launcher** and play-check it: it opens The Feud as the chosen god, with 4 powers and a `user://test_*`
  save. Then do the Records step.
- [ ] **Step 8: Commit.** `test: The Feud -- six god routes, gate rows, play launcher`.

---

## Task 3: The Mask (spec 5.3): find the hidden agent

Worktree `vfxProve-t2-mask`. Id: `mask`. **DAY_ONLY: yes.** Veil's only wonder test is a Doom body. At night death sight (0.9) is
inside Doom's circle (1.6), the same reason as S24.

**Do not start this group until the user has answered Pre-flight note 1** (the aloof innocent and the Watch tell). It is a
one-power design question (spec 4.3). As written, a single wonder test unmasks the Eye.

### Task 3A: MaskLedger, the tells

**Files:** Create `src/game/mission/mask_ledger.gd`. Test `tests/test_mask_rules.gd`.

**Interfaces:**
- Produces `class_name MaskLedger extends RefCounted` with:
  - `enum Role { PLAIN, TIMID, ALOOF, EYE }`;
  - `const REACT := {PLAIN: [&"home", &"stare"], TIMID: [&"temple", &"stare"], ALOOF: [&"home", &"pass"], EYE: [&"temple",
    &"pass"]}` (fear, wonder);
  - `func setup(groups: Array, roles: Dictionary) -> MaskLedger`. `groups` is 4 arrays of 3 Person; `roles` maps instance id to
    Role;
  - `func test(group: int, test: StringName, kind: StringName, seen: Array[Person]) -> Dictionary`:
    - `test` is `&"fear"` or `&"wonder"`;
    - it returns `{"result": &"tested" | &"same_kind" | &"too_few" | &"no_kind", "reactions": {id: StringName}}`;
  - `func cleared(p: Person) -> bool`, `func unmasked(p: Person) -> bool`, `func candidates(group: int) -> Array[Person]`.
- Rules:
  - A suspect who saw a test reacts per REACT. One who reacts like PLAIN in a test is CLEARED for good.
  - **Ruling (plan 2) M2:** a group reacts once to each sign kind. A later test of a kind it has already seen gets `same_kind` and
    no reactions. So Breath's choking air and Breath's body (DEATH twice) cannot unmask anyone, and the two-kinds rule holds by
    construction.
  - Unmasked = the one suspect left uncleared after a fear test and a wonder test of different kinds.

- [ ] **Step 1: Write the failing tests:**
  - `"fear alone leaves the Eye and the timid one"`;
  - `"wonder alone leaves the Eye and the aloof one"`;
  - `"fear then wonder, two kinds: only the Eye, unmasked"`;
  - `"fear and wonder of one kind: the second is same_kind, nobody unmasked"`;
  - `"a group with no Eye: after both tests, nobody left"`;
  - `"fewer than 2 of a group saw it: too_few"`;
  - `"cloak: no_kind"`;
  - `"one event seen by two groups tests each once (Review Focus 1)"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run them.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: MaskLedger, the Mask's tells (two kinds unmask)`.

### Task 3B: MaskDirector, the def and the world

**Files:** `src/game/mission/mask_director.gd`, the `mask` needs row. Test `tests/test_mask.gd`.

**Interfaces:**
- Consumes: MaskLedger; `WitnessLog.cause_of` and the events.
  - A fear test is an event of a loud key (`not PowerBook.is_quiet(key)`) or of kind MADNESS or UNDERWORLD, seen by the group.
  - A wonder test is a death event (a body), a FIRE event, a WONDER event, or a windfall in goods mode, seen by the group.
- Produces on MaskDirector:
  - `const PLACES` (6 vetted), `const LAYOUTS`, `const EYE_PLANS`, `const ROLE_PLANS`, `const CAMERA_AT`;
  - `const DAY_ONLY := true`;
  - `var groups: Array`, `var eyes: Array[Person]`, `var ledger: MaskLedger`, `var witness_log: WitnessLog`;
  - `func report_left() -> float`;
  - `func warned() -> bool`;
  - `func escort_of(eye: Person) -> Array[Person]`;
  - `func stopped(eye: Person) -> bool`;
  - overrides `stars_stopped` / `stars_total` (2), `tags`, `strip_rows` and `why_not`.
- Rules:
  - Each Eye leaves at 180.0 s for the Temple door.
  - Harm to a suspect who is not an Eye warns both Eyes. Each then runs at once with two wardens, closing to 0.6, by routes at
    least 2.4 apart and at least 35 s long, edge-arrowed. The banner is `"AN INNOCENT - THE EYES ARE RUNNING"`.
  - Harm to a non-suspect warns no one.
  - Stopping an Eye in sight of the other Eye's group (WitnessLog witnesses) warns the other.
  - **Ruling (plan 2) M3, the shield:** while one of his wardens is on guard within 1.0, a warned Eye's single-target holds are
    shaken off within 1 s: sleep, lure, whisper, confusion. A hold counts only if his wardens are held or down too: a wide sleep, a
    wall round all three, a lift, a wide blow.
  - A kill is a kill: a Death Mark still kills him. The one-power gate decides whether that leaks.
  - Stopped = dead, lifted out of the town, or led out of a gate. Win: both stopped.
  - The Recovery route: an Eye cannot enter a Temple door sealed by No Leaving while the seal holds. He waits at it, which is a
    stall, not a stop.
  - Lose: an Eye reaches the Temple door (`EventObjective("report", ..., "report")`), or dawn.
- Def: `win_title = "THE SEER"`, `lose_titles = {"report": "THE EYES REACH THE TEMPLE"}`.
- Tags:
  - every suspect "?" until CLEARED (grey);
  - the unmasked one marked only after the ledger says `unmasked`;
  - the report countdown from 0:00.
- **No Watch tell** (Pre-flight 1), unless the user keeps it.

- [ ] **Step 1: Write the failing world tests:**
  - `"setup: 12 suspects, 4 groups of 3 at 4 of 6 places, 2 Eyes, one timid and one aloof per group; groups 2.4 u or more apart"`;
  - `"every LAYOUTS, EYE_PLANS and ROLE_PLANS choice is fair"` (walk each list with `fixed`, the others at 0);
  - `"a Tornado seen by a group: the plain ones run home, the timid and the Eye run toward the Temple for 4 s then stop"`;
  - `"a body seen by a group: all stare but the aloof one and the Eye"`;
  - `"Doom a timid suspect: both Eyes run escorted, banner AN INNOCENT - THE EYES ARE RUNNING, each run at least 35 s"`;
  - `"Doom a passer-by: no one warned"`;
  - `"a Slumber on an escorted Eye alone: shaken off, he runs on"`;
  - `"a Doom on the Eye and his escort (all within 0.8): stopped"`;
  - `"an Eye stopped in sight of the other's group warns the other; unseen, nobody"`;
  - `"an Eye stopped by the very blast that tests his group: stopped"`;
  - `"No Leaving on the Temple door: an Eye arriving waits there until it lapses"`;
  - `"doing nothing: lost when an Eye reaches the Temple, reason report"`;
  - `"both stopped and an Eye's arrival in one step: won"`;
  - `"read-only, and why_not/tags give the same answer for an Eye and a plain suspect before unmasking (Review Focus 2)"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement the director and `make_def()`.** The suspects are held in place (`_hold_all`). Their reactions are the
  director's moves, driven only by the ledger's reactions.
- [ ] **Step 4: Run** `test_mask`, `test_mask_rules` and `test_mission_needs`. Expected: failures=0.
- [ ] **Step 5: Commit.** `feat: The Mask -- suspects, tells, warned escorted runs (DEV tab)`.

### Task 3C: The Mask's words

As in 2C. `why_not` banners:
- `"THEY HAVE SEEN THAT - TRY ANOTHER SIGN"`: the group in reach has already seen this kind;
- `"TOO FEW SAW IT"`: fewer than 2 of any group in sight.

It never predicts harm to an innocent, since that would name an Eye. Example copy: "Scare a group, then lure them to stare with a
different sign; the one who does neither like the rest is an Eye. Kill or banish him unseen."

- [ ] **Step 1: Write the failing checks:**
  - `"each why_not fires for its case"`;
  - `"why_not aimed at an Eye equals why_not aimed at a plain suspect at the same spot"`;
  - `"banners fit the plate"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Write the copy and `why_not`.**
- [ ] **Step 4: Run** the five text suites (as 2C) and `test_mask`. Expected: failures=0.
- [ ] **Step 5: Commit.** `feat: The Mask's steps, hints and why-not banners (verbs only)`.

### Task 3D: The Mask's routes, gate, references and launcher

As 2D, with id `mask`, file `god_t2/mask.gd`, rows `god_t2_mask.tsv`, and launcher `Play - The Mask.bat` (worktree
`vfxProve-t2-mask`).
- Policies start from the spec 5.3 sketches.
- **Decree's sketch is DEATH twice and fails rule M2.** Build Decree as Breath beside a group (fear, DEATH), then a Bound pair
  (ONE FATE): two bodies, the wonder test. Then No Leaving and Breath on the Eye.
- One-power targets: each untested group's middle, then its uncleared suspects, then the warned runners.
- The strongest one-power bots try "kill every candidate": the gate must show they lose. **Any one-power win: stop and report to
  the user** (spec 5.3: "strengthen the escort or the spread; never weaken the tells").

- [ ] **Steps 1-8 as Task 2D.** The commit is `test: The Mask -- six god routes, gate rows, play launcher`.

---

## Task 4: The Usurper (spec 5.4): arrange who rules

Worktree `vfxProve-t2-usurper`. Id: `usurper`. **DAY_ONLY: no.** Disgrace and alibi use quiet-sign sight (5.0 x the look), which
still reaches 2.25 at night. The night gate proves it. A night-only sight failure joins DAY_ONLY.

### Task 4A: UsurperLedger, command and accusation

**Files:** `src/game/mission/usurper_ledger.gd`. Test `tests/test_usurper_rules.gd`.

**Interfaces:**
- Produces `class_name UsurperLedger extends RefCounted` with:
  - `func fall(rival: StringName, how: StringName, kind: StringName, alibi: bool) -> StringName`:
    - `rival` is `&"vey"` or `&"brask"`;
    - `how` is `&"death"`, `&"vanish"`, `&"disgrace"` or `&"unfit"`;
    - the result is `&"out"`, `&"excused"` (out, a first natural death), `&"accused"` or `&"already_out"`;
  - `func out(rival: StringName) -> bool`, `func first_out() -> StringName`;
  - `func accused() -> bool`, `func accused_why() -> StringName` (`&"same_hand"`, `&"no_alibi"` or `&"no_accident"`);
  - `func freed() -> void`;
  - `func won(oren_alive: bool) -> bool`. It is true when both are out, Oren is alive, and he is not accused.
- Rules (spec):
  - The first death or vanishing of a natural kind (`SignKinds.natural`) is excused. A second natural death is `no_accident`.
  - Any other death or vanishing without an alibi is `no_alibi`.
  - Both rivals out by the same kind, by any means, is `same_hand`, whatever the alibi.
  - Disgrace and unfit bring no accusation of their own.

- [ ] **Step 1: Write the failing tests:**
  - `"Smite Vey: excused; Scatter disgraces Brask (earth): won"`;
  - `"two natural deaths: the second accuses (no_accident)"`;
  - `"a DEATH kill with an alibi: out; without: accused (no_alibi)"`;
  - `"disgrace and sickness of two kinds: won, never accused"`;
  - `"both out by trance (sleep, sleep): accused same_hand despite alibis (Review Focus 3)"`;
  - `"one fall reported twice: already_out"`;
  - `"freed() clears the accusation"`;
  - `"cloak's kind &\"\" never counts as a fall"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run them.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: UsurperLedger, command and accusation (two kinds for two rivals)`.

### Task 4B: UsurperDirector, the def and the world

**Files:** `src/game/mission/usurper_director.gd`, the `usurper` needs row (`barracks`, `barracks_yard`, plus the walls' places it
reads). Test `tests/test_usurper.gd`.

**Interfaces:**
- Produces on UsurperDirector:
  - `const OREN_BEATS` (4 vetted wall loops), `const LAYOUTS`, `const CAMERA_AT`;
  - `const DAY_ONLY := false`;
  - `var vey: Person`, `var brask: Person`, `var oren: Person`;
  - `var men: Dictionary` (rival -> Array[Person]);
  - `var ledger: UsurperLedger`, `var witness_log: WitnessLog`;
  - `func march_left() -> float` (INF unless he is marched);
  - `func alibi_now(at: Vector2) -> bool`: at least 4 `witnesses_of([oren.ground_pos], QUIET_SIGN_SIGHT)` and Oren at least 6.0
    from `at`. It is a read;
  - `keeps_alive(oren)` and `quarry(vey/brask)`, so Blight makes a rival ill (unfit);
  - overrides `stars_stopped` / `stars_total` (2), `tags`, `strip_rows` and `why_not`.
- Rules:
  - **Disgrace:** a rival who flees, sleeps, is held or is in a frenzy, seen by at least 3 of his own men. The kind is that of
    `cause_of(rival)`.
  - **Unfit:** a rival made ill goes home to bed. The kind is PLAGUE.
  - **Death or vanishing:** the kind is that of `cause_of`. The alibi is `alibi_now(body)`, taken at the death.
  - **Accused:** two wardens march Oren from where he stands to the cells (`barracks`). The march is about 45 s, with a
    countdown. Freeing him (both wardens dead, scared or held) calls `freed()`.
  - **Order:**
    - Vey out first: Brask commands, and the patrols round the yard double.
    - Brask out first: Vey stays in the Watch House with his men. **Ruling (plan 2) U2:** he comes to its door every 30 s for 6 s to
      look at the yard (no wait over 60 s; he can be reached there).
  - Lose: Oren dies (`"oren"`, DO NOT KILL tag), Oren reaches the cells (`"cells"`), or dawn.
- Def: `win_title = "THE KINGMAKER"`, `lose_titles = {"oren": "OREN IS DEAD", "cells": "OREN IS TAKEN TO THE CELLS"}`.
  Objectives: `[StarsObjective("Both rivals fall", "usurper", "Rivals out"), EventObjective(oren), EventObjective(cells), dawn]`.

- [ ] **Step 1: Write the failing world tests:**
  - `"setup: Vey and 3 men on the north beats, Brask and 6 at the yard, Oren gold DO NOT KILL on a wall beat never within 5 of either"`;
  - `"every OREN_BEATS choice keeps 5 apart for the whole night"`;
  - `"Slumber Vey before his men: disgraced (trance); before 2 men: not"`;
  - `"Blight Brask's house: ill, home, unfit (plague)"`;
  - `"Doom Brask with 4 seeing Oren far off: out, no accusation"`;
  - `"Doom Brask unalibied: Oren marched; the countdown shows; freed by Doom on his wardens; reaching the cells loses"`;
  - `"one Scatter takes Vey and Brask at once: accused same_hand (Review Focus 3)"`;
  - `"Vey out first: Brask's yard patrols double"`; `"Brask out first: Vey keeps to the Watch House and shows at its door every 30 s"`;
  - `"Oren killed: lost, reason oren"`;
  - `"doing nothing: lost at dawn"`;
  - `"read-only reads and why_not"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run** `test_usurper`, `test_usurper_rules` and `test_mission_needs`. Expected: failures=0.
- [ ] **Step 5: Commit.** `feat: The Usurper -- rivals, disgrace, alibi and the march (DEV tab)`.

### Task 4C: The Usurper's words

As 2C. `why_not`:
- `"THE SAME HAND TWICE - THEY SUSPECT OREN"` (spec): the cast's kind equals the kind that took the first rival;
- `"NO ACCIDENT - THEY SUSPECT OREN"`: a second natural death;
- `"NO ONE SAW OREN ELSEWHERE"`: a kill without an alibi now;
- `"TOO FEW OF HIS MEN SEE IT"`: a disgrace act with fewer than 3 of his men in sight.

Example copy: "Scare, hold or rot each rival before his own men, or kill one while a crowd watches the lieutenant (gold). Never
the same sign twice."

- [ ] **Steps 1-5 as 2C** (suites: the five text suites and `test_usurper`). Commit `feat: The Usurper's steps, hints and why-not
  banners (verbs only)`.

### Task 4D: The Usurper's routes, gate, references and launcher

As 2D, with id `usurper`, `god_t2/usurper.gd`, `god_t2_usurper.tsv` and `Play - The Usurper.bat` (worktree
`vfxProve-t2-usurper`).
- Policies start from spec 5.4.
- One-power targets: Vey, Brask, each rival's men, Oren's surroundings (for an alibi), and the march wardens.
- **Extra gate step (not DAY_ONLY):** the god gate and the per-layout runs also run with `--look=night`. Expected: PASS. A god
  that fails only at night on a sight check moves the mission to DAY_ONLY: set `UsurperDirector.DAY_ONLY := true` and say so in
  the commit.
- [ ] **Steps 1-8 as 2D, plus the night step.** Commit `test: The Usurper -- six god routes, gate rows, play launcher`.

---

## Task 5: The Trial (spec 5.5): break the trial's conditions

Worktree `vfxProve-t2-trial`. Id: `trial`. **DAY_ONLY: no.** No category needs a witness. The night gate proves it.

### Task 5A: TrialLedger, categories and kinds

**Files:** `src/game/mission/trial_ledger.gd`. Test `tests/test_trial_rules.gd`.

**Interfaces:**
- Produces `class_name TrialLedger extends RefCounted` with:
  - `enum Cat { PEOPLE, PLACE, CROWD, ACCUSED }`;
  - `func broke(cat: Cat, kind: StringName, durable: bool) -> StringName`. The result is `&"broken"`, `&"durable"`, `&"no_kind"`
    or `&"already"`;
  - `func restored(cat: Cat) -> void`, called when a replacement arrives or the rebuild finishes;
  - `func durable(cat: Cat) -> bool`, `func kinds(cat: Cat) -> Array[StringName]`;
  - `func won() -> bool`.
- **Ruling (plan 2) T1:** each category keeps the set of kinds of the acts that broke it. `won()` is true when two durably broken
  categories hold kinds a and b with a ≠ b. Both people (Accuser and Magistrate) are one category.

- [ ] **Step 1: Write the failing tests:**
  - `"place by SKY twice and crowd by SKY: no win (spec's example)"`;
  - `"place by SKY then FIRE, crowd by SKY: won"`;
  - `"Accuser and Magistrate both broken: one category"`;
  - `"Hesta out of a gate plus place by another kind: won; Hesta alone: not"`;
  - `"Skylift on Hesta and on the platform: one kind, no win"`;
  - `"a restored category is no longer durable"`;
  - `"cloak: no_kind"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run them.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: TrialLedger, the Trial's conditions (two categories, two kinds)`.

### Task 5B: TrialDirector, the def and the world

**Files:** `src/game/mission/trial_director.gd`, the `trial` needs row (`market_square`, `temple`, `barracks`, `citadel_gate`, and
whatever else it reads). Test `tests/test_trial.gd`.

**Interfaces:**
- Produces on TrialDirector:
  - `const PLATFORM_SPOTS` (3 vetted, in the square), `const ACCUSER_ROUTES` (3), `const LAYOUTS`, `const CAMERA_AT`;
  - `const DAY_ONLY := false`;
  - `var accuser: Person`, `var magistrate: Person`, `var hesta: Person`;
  - `var platform: Structure`: `crowd._env.add_structure(rect, h, Structure.Kind.MARKET_STALL, &"platform")`, as the Prisoner's
    stocks are made. Skylift takes it, Blight rots it (`blight_target`/`blighted`), blows and fire break it;
  - `var carpenters: Array[Person]`, `var gathering: Array[Person]`;
  - `var ledger: TrialLedger`, `var witness_log: WitnessLog`;
  - `func trial_left() -> float` (to 210.0, then the 20 s);
  - `func eta(cat: int) -> float`: when a replacement or rebuild would restore the category, INF if never;
  - overrides `stars_stopped` (durable categories, at most 2) / `stars_total` (2), `blight_target`, `blighted`, `tags`,
    `strip_rows` and `why_not`.
- Rules:
  - **The kind of a break:** a person removed takes `cause_of(p)`; the platform takes `structure_cause(platform)` (and Discord on
    the carpenters gives TRANCE); the crowd takes the `cause_of` of the most of its fleeing members.
  - **Durable:** the one replacement or rebuild is also broken, or `eta` > 210.0. The crowd is durable once it is scattered after
    its one regather, or when fewer than 15 can stand in the square at 210.0.
  - **The trial:** at 210.0 with every condition met, it runs 20.0 s, with a countdown, then the verdict:
    `EventObjective("verdict", ..., "verdict")`. A condition broken inside the 20 s stops it. With one category durably broken the
    trial never starts, and dawn ends the night.
  - **Town reacts:** once the town knows, the wardens round the square double.
  - **Ruling (plan 2) T2:** Hesta is DO NOT KILL. Her death loses (`"hesta"`), with a tag and a plain warning. The spec is silent
    (Pre-flight 8).
- Def: `win_title = "THE ADVOCATE"`, `lose_titles = {"verdict": "THE VERDICT IS GIVEN", "hesta": "HESTA IS DEAD"}`.

- [ ] **Step 1: Write the failing world tests:**
  - `"setup: Accuser and 2 wardens walk from the Temple, the Magistrate in the Hall, carpenters at the platform, Hesta in the cell; all actable pieces 2.4 u apart"`;
  - `"every LAYOUTS choice is fair (walk)"`;
  - `"Smite the platform: broken; the rebuild starts; Smite it again: durable (sky)"`;
  - `"Doom the Accuser: the deputy walks from the Temple; Doom him: people durable (death)"`;
  - `"a deputy who cannot arrive before 210: durable at once"`;
  - `"the crowd scattered twice: crowd durable"`;
  - `"Skylift Hesta out of a gate: accused category"`;
  - `"all conditions at 210: the trial runs 20 s; a durable break at 215 stops it (Review Focus 4)"`;
  - `"second durable category and the verdict in one step: won"`;
  - `"Hesta killed: lost, reason hesta"`;
  - `"doing nothing: lost by the verdict at 230 s"`;
  - `"the town knows: wardens double"`;
  - `"read-only"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run** `test_trial`, `test_trial_rules` and `test_mission_needs`. Expected: failures=0.
- [ ] **Step 5: Commit.** `feat: The Trial -- accuser, magistrate, platform, crowd and Hesta (DEV tab)`.

### Task 5C: The Trial's words

As 2C. `why_not`:
- `"THE SAME SIGN TWICE - BREAK IT ANOTHER WAY"`: the cast's kind would be the only kind of both broken categories;
- `"ANOTHER COMES - STOP HIM TOO"`: a person with his replacement unused.

Example copy: "Kill, lure or seal the accuser or the magistrate; strike, rot or banish the platform; scare the crowd; free the
accused. Two of these, each a different way."

- [ ] **Steps 1-5 as 2C.** Commit `feat: The Trial's steps, hints and why-not banners (verbs only)`.

### Task 5D: The Trial's routes, gate, references and launcher

As 2D, with id `trial`, `god_t2/trial.gd`, `god_t2_trial.tsv` and `Play - The Trial.bat` (worktree `vfxProve-t2-trial`), plus
the night step as 4D.
- Policies start from spec 5.5, but **only categories that can be acted on early**: the platform from 0:00, and the Accuser on his
  walk. That keeps idle ≤ 45 s.
- Decree's sketch (the Hall door at 2:45, then the crowd) idles about 2 minutes. Build Decree on the Accuser (Redefine, JUDGEMENT)
  and the platform (No Leaving round the carpenters, WALL, so it cannot finish in time).
- If a god has no idle-clean route: **stop** and report (Pre-flight 7).
- One-power targets: the platform, the Accuser, his deputy, the carpenters, the crowd's middle (after 120 s), and Hesta's escort.

- [ ] **Steps 1-8 as 2D, plus the night step.** Commit `test: The Trial -- six god routes, gate rows, play launcher`.

---

## Task 6: The board switch (spec 4.4) and the landing

On `feat/tier2-plan2`, after Tasks 2-5. Merge the four branches one at a time, each after a trial merge (memory
`check-before-every-merge`). Run the import.

### Task 6A: The new Omen tab, with the retired missions kept buildable

**Files:**
- Modify: `src/game/descend/tier_book.gd`:
  - `MISSIONS[1] = ["three_omens", "feud", "mask", "usurper", "trial"]`;
  - `const RETIRED := {"miras_house": 2, "broken_lanterns": 2, "bell_ringers": 2, "market_panic": 2, "informer": 2}`;
  - `static func board_tier(id) -> int` (MISSIONS, else RETIRED, else 0);
  - `static func known(id) -> bool` (`has(id) or RETIRED.has(id)`);
  - `board()` builds by `board_tier`.
- Modify: `src/game/mission.gd`. `def_for` and the Descent check (around lines 1180 and 1226) build a board version for
  `board_tier(id) > 0`, so a retired id's `--board` run is as before.
- Modify: `tools/dev/behaviour_check.gd`. `TIER_B[TierBook.board_tier(id) - 1]`.
- Modify: `src/game/mission/mission_book.gd`. `is_dev` no longer counts TIER2_NEW ids (they are board missions now). The DEV tab's
  TIER2_NEW tail is dropped (`mission_board.gd`).
- Modify: `src/game/game.gd`:
  - `play_id` accepts a tier 1 or tier 2 board id;
  - `TIER2_SHOWS` and the `--show` match list the five new ids.
- Modify: `src/game/descend/descend_state.gd` and `src/game/god/god_slot.gd`. Loading keeps ids that are `TierBook.known()`
  (clears, bests, `last_mission`, `in_night`). Progress lines count only the live board.
- Modify, as allowed pin edits:
  - `tests/test_tiers.gd`, `tests/test_tier2_board.gd`, `tests/test_board_test_mode.gd` and `tests/test_tier_board.gd`;
  - `tests/test_routes.gd` (retired ids through `board_tier`);
  - `tests/test_tier2_wishes.gd`.

**Interfaces:** Produces `TierBook.RETIRED`, `board_tier(id)` and `known(id)`.

- [ ] **Step 1: Write the failing checks:**
  - `test_tiers`: `"Omen is three_omens, feud, mask, usurper, trial"`;
  - `test_tier2_board`:
    - `"each new one on the board: tier 2, 5:30, 8 DP, Organized, no unaware_town, no bonuses"`;
    - `"a retired id still builds its board version (board_tier 2) but is not on the board (tier_of 0)"`;
  - `test_god_night`: `"a Tier 2 god draws only the five new ids"`;
  - `"a save with retired Tier 2 clears and bests keeps them and Wrath open"` (Review Focus 5);
  - `"a god saved mid-night in bell_ringers is still in that night"` (Review Focus 5);
  - `"play_id accepts feud; is_dev(feud) is false"`;
  - `"Mira's House and Broken Lanterns still play as campaign nights"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run** the touched suites, plus `test_campaign`, `test_descend`, `test_god_slot`, `test_mission_needs`,
  `test_unseen_play` and `test_hunt_book`. Expected: failures=0.
- [ ] **Step 5: Prove the retired rows do not move.**
  `bash $H/heavy.sh --slots=6 "tier2: 6A retired refs" -- bash tools/dev/refs_check.sh
  --only='^(capital_)?(miras|lanterns|ringers|panic|informer)_' --jobs=6`. Expected: `bad=0`.
- [ ] **Step 6: Commit.** `feat: the board switch -- Omen's tab is the five new Tier 2 missions; the old five kept buildable for tools and saves`.

### Task 6B: The wishes audit, the board's numbers, full checks and the landing

**Files:**
- Modify: `TierBook.MISSION_TAGS`, for any new mission a generic wish clashes with. For example the Trial gathers the square: give it
  `["gathers_square", "crowd_needed"]`, as the Festival has.
- Test: `tests/test_tier2_wishes.gd`.

- [ ] **Step 1: Write the failing check.** `"every wish drawn on a new Tier 2 board night can be met there"`. For each wish of
  `WishBook` over each of the five, its tags filter or its own condition fits the night.
- [ ] **Step 2: Run it.** Expected: FAIL where a wish clashes.
- [ ] **Step 3: Add the tags.** Then run it. Expected: PASS.
- [ ] **Step 4: Board numbers.** `TierBook.board()` gives Tier 2 three slots plus upgrades, while the defs and the gate play four
  (Pre-flight 10). Leave the board's numbers alone unless the user rules otherwise.
  - Run every new mission's god gate once with `--board`:
    `bash $H/heavy.sh --slots=4 "tier2: board gates" -- bash tools/dev/god_gate.sh --tier=2 --board --jobs=4`. This reports
    only.
  - God nights use `slot.slots()`, and those are what the gate proves.
- [ ] **Step 5: Run the full checks.**
  - `bash $H/ci.sh --seat=tier2 --wait`. Expected: no real FAIL, and no pre-existing row moved.
  - Then FLOW alone (exclusive heavy). Expected: `FLOW result ... failures=0`.
- [ ] **Step 6: Re-point the launchers.** The five `Play - <Mission>.bat` files now point at `vfxProve-t2p2`. Play-check one.
- [ ] **Step 7: Commit.** `feat: Tier 2 board nights -- wish tags for the new five`.
- [ ] **Step 8: Land the batch (spec 7 step 5).**
  `bash $H/stage.sh "tier2: plan 2 -- four missions and the board switch" --tests=test_feud,test_mask,test_usurper,test_trial,test_tiers,test_tier2_board
  --refs='^god_[a-z]+_(omens|feud|mask|usurper|trial)_' --gate=omens,feud,mask,usurper,trial`. Then do the Records step, and ask
  the user whether the retired missions' reference rows go.

---

## Pre-flight notes (spec conflicts with the 2026-12-03 decisions or with what plan 1 built)

1. **The Mask can be won with one power as specified** (blocks Task 3; a user question).
   - The timid innocent "stares at a wonder like ordinary folk". So a wonder test alone leaves exactly one uncleared suspect: the
     Eye. Any god with one wonder power (a body, a fire, a light) unmasks and then kills with that same power.
   - The Watch tell ("an Eye never walks within 3 of a watchman") unmasks him with no power at all.
   - Proposed:
     - add one **aloof innocent** per group, who runs home at a fear like ordinary folk but walks on at a wonder like the Eye. Then
       each test alone leaves two candidates, and only both together leave the Eye;
     - drop the Watch tell, or keep it only as a look the timid and aloof ones share;
     - Ruling M2: a group reacts once to each kind.
2. **The Mask: Decree's sketch uses DEATH for both tests** (Breath air, then a Breath body). Under the two-kinds rule it unmasks
   nobody. Task 3D builds Decree on Breath plus Bound (ONE FATE bodies). If Decree has no route, that is a user question.
3. **The Mask's escort shield is undefined for single-target kills.** Ruling M3 shakes off holds but lets a Death Mark kill. This is
   the likeliest one-power leak (a Death Mark-only bot). The gate decides. A leak goes to the user (spec: strengthen the escort or
   the spread).
4. **The Feud: blame for a death cannot be seen as spaced.** Death sight is 2.0 x 0.75 = 1.5 by day, against same-side partners 2.6
   apart. Ruling: patrol members are on watch (`watch_far`: 3.0 by day). At night that is 1.8, so the Feud is DAY_ONLY (decision 2).
   Ruling F2: blame compares the two sides' nearest only (factions), never a passer-by. That is the spec's luck fix, made exact.
5. **The Usurper: Vey walks with two men, but disgrace needs three of his own men.** Ruling U1: Vey walks with three. Ruling U2: a
   Vey shut in the Watch House shows at its door every 30 s, so he is reachable (no wait over 60 s; idle ≤ 45 s).
6. **WitnessLog has no faction, subject, building or cause data yet.** Plan 1 reserved `factions: {}` (F6) but filled nothing.
   Task 1A builds them. They are read-only, and the omens rows prove it.
7. **The Trial breaks rule 3.1.2 ("everything can be acted on from 0:00").** The crowd only exists from 2:00 and Hesta only from 3:00,
   and the Magistrate stays indoors until 2:45. Decree's sketch (the Hall door at 2:45, then the crowd) would idle about 2 minutes
   against the 45 s bar. Task 5D builds every god on the early categories (the platform and the Accuser). If one god cannot do it,
   that is a user question (an earlier gathering, or the Magistrate out of doors).
8. **The Trial: Hesta's death is unspecified.** Ruling T2: DO NOT KILL, and her death loses (`"hesta"`), tagged and warned. The user
   may prefer that it breaks nothing.
9. **Spec 3.3 says to build on `feat/tier1-groundwork`.** Superseded by decision 3: build on `feat/staging`. Plan 1's Task 8 still
   expected a 180-240 s median; this plan never judges it (decision 1).
10. **The board's Tier 2 numbers are 3 slots** (`TierBook.SLOTS[1]`) plus upgrades, while every new def and the gate play 4 (S19).
    God nights use the god's own slots, so the gate covers them. A plain board night gets 3. That is enough for two or three kinds,
    but it is unproven. Task 6B reports it; the user decides.
11. **Retired ids and the references.** `--board` rows of the five old missions (`routes_t2.tsv`, `capital_*_b_play_*`) would move
    if those ids stopped building their board version. Task 6A keeps them buildable (`TierBook.RETIRED`, `board_tier`). Their rows
    go only with the user's word (spec 7 step 4).
12. **Saves.** `DescendState` and `GodSlot` drop ids the board does not know when they load. Without `TierBook.known()`, a player
    would lose their Tier 2 clears and bests, and a god mid-night would lose its night.
13. **The Three Omens' results line is wrong today.** Its lose reason `sermon` shows The Sermon's win title, "THE CROWD BELIEVES".
    Task 1B fixes it through the def's `lose_titles`. The spec's results titles (Herald, Puppet Master, Seer, Kingmaker, Advocate)
    are read as each mission's win line. That is my reading; the user may want them elsewhere.
14. **Places.** The spec's Watch House, Hall, cells and walls are not Places names. The plan maps them:
    - the Watch House and the cells: `barracks`;
    - the Hall: the house nearest `market_square`, tagged;
    - the walls: Oren's vetted beats.

    Each MissionNeeds row lists exactly what its director reads (the T5 M6 check).
15. **The Lantern kind for the Mask, the Usurper and the Trial is unspecified.** Ruling: `KIND_WATCH`, the usual one.
16. Plan 1's deferred minors in this plan:
    - T5 M1: Task 1A;
    - T5 M6: Task 1B;
    - T8 M3, T8 M5 and T8 M2 (the Decree bond stall, with its rows re-recorded): Task 1D.

    T5 M2 waits for higher tiers. T5 M3 is a play-test watch item. T5 M5 is dropped. T5 M7 and the T6 minors are cosmetic.
    The Tier 1 launchers still lack `--`; tell the user, and do not edit them here.

## The user's answers to the pre-flight notes (2026-12-03, bind)

- **Note 1, The Mask:** add one aloof innocent per group (runs home at a fear like ordinary folk, walks on at a wonder like the Eye) and
  DROP the Watch tell. Task 3 builds this; no single test unmasks the Eye.
- **Note 10, Tier 2 slots:** Tier 2 gives **4** slots on the board (`TierBook.SLOTS[1]` = 4, matching the defs and the gate). Task 6B
  sets it and updates the board's tests and rows it moves.
- Notes 4, 5, 7, 8, 13, 14, 15 stand as the plan's rulings (Feud day-only, Vey walks with three, Trial routes on the early categories,
  Hesta DO NOT KILL and her death loses, results titles as win lines, the Places mapping, KIND_WATCH).
