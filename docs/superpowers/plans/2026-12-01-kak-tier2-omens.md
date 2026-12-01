# Tier 2 groundwork + The Three Omens Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the shared Tier 2 groundwork and the first Tier 2 mission, The Three Omens, playable on the DEV tab and through a play
launcher for the user's play test.

**Architecture:** Three new read-only pieces:
- `SignKinds`: one sign kind per power;
- `WitnessLog`: who saw which event;
- the Lantern's `KIND_OMEN`.

The Three Omens splits into a pure rules ledger (`OmensLedger`) and a world director (`OmensDirector`) that spawns the crowds and
priests and feeds the ledger from WitnessLog. The Tier 2 gate extends the Tier 1 gate scripts with `--tier=2` and a one-power mode.

**Tech Stack:** Godot 4.7.2, GDScript; the headless suite (`tests/run_part.gd`), `tools/dev/behaviour_check.gd`, `gate.sh`, `god_gate.sh`,
`refs_check.sh`.

**Spec:** `docs/superpowers/specs/2026-12-01-kak-tier2-missions-design.md`. This plan covers build-order steps 1-2 (§7). The other four
missions, the board switch and the landing get a second plan **after the user play-tests The Three Omens**.

## Global Constraints

- **Branch.** Build on `feat/tier1-groundwork` merged with `origin/feat/Develop-Main`. If the Tier 1 batch has landed, branch from
  `origin/feat/Develop-Main` instead. Work in a new worktree, `C:/BURIN_NITRO/Godot/GIT/vfxProve-tier2`, on branch `feat/tier2-omens`.
- **References.** No existing reference row may move. New rows are added only for the new scenario, `omens`.
- **Copy.** Steps, hints and banners use MissionVerbs verbs only and never name a power. Every board hint line names verbs from at
  least `MissionPlaystyles.MIN_STYLES` (3) playstyles.
- **Read-only.** SignKinds, WitnessLog and every `why_not()` change no simulation state: `ClarityKit.assert_read_only` passes with them
  attached.
- **Gate bars.**
  - The six god bots, each with its own Tier 1 + Tier 2 powers at level 1, win 3/3 on seeds 1-3.
  - Every one-power bot loses 3/3.
  - Doing nothing loses 3/3.
  - The median of wins is 180-240 s. Idle is at most 45 s.
- **Numbers (spec §5.1):**

  | Setting | Value |
  |---|---|
  | crowds | 3 of 5 spots |
  | people per crowd | about 12 |
  | witnesses needed | at least 4 |
  | priest's calming radius | 6.0 |
  | explanation time | 5.0 s |
  | natural-pair window | 30.0 s |
  | priest replacement | once, walking from the Temple |
  | crowd regathers under 4 | within 30.0 s |
  | sermon end | 240.0 s |
  | dawn | 330.0 s |

- **The bell (user ruling).** At the toll, a second priest goes to every crowd that does not yet believe, and a lost priest is
  replaced at once. **The Lantern never turns.**
- **Heavy runs** go through `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "<session>: <what>" -- <command>`.
- **Saves.** Scripted windowed runs use `user://test_*` files, never `kak_save.cfg`.
- **Commits** end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never use a bare `git stash`.
- **New class names.** After adding a `class_name`, run `$G --headless --path . --import` before headless runs.

Test commands (`G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`):
- One suite: `$G --headless --path . --script res://tests/run_part.gd -- --only=<suite_name>`.
  Expected: `<suite>: part=1/1 suites=1 checks=N failures=0`.

## Review Focus

1. **The cast that kills the priest is also the sign.** A priest killed by the very sign his crowd sees cannot explain it, so the sign
   counts. Task 5 pins it.
2. **The victims inside a blast are no witnesses.** A crowd standing wholly inside a blast has fewer than 4 witnesses, so the sign does
   not count, and the crowd regathers. Tasks 2 and 5 pin it.
3. **One event seen by two crowds.** The kind goes to the crowd with more witnesses (ties: the lower crowd index). The other crowd's
   sign does not count, because that kind is now held. Task 4 pins it.
4. **The toll while a replacement priest is still walking.** The walker is replaced at once, and no crowd ends up with three priests.
   Task 5 pins it.
5. **The win and the sermon's end in the same step.** The win is checked first, so success takes precedence (spec §3.1 rule 5,
   decided here). Task 5 pins it.

---

### Task 1: SignKinds, one sign kind per power

**Files:**
- Create: `src/game/mission/sign_kinds.gd`
- Create: `tests/test_sign_kinds.gd`
- Modify: `tests/run_all.gd` (add the suite to `SUITES`)

**Interfaces:**
- Produces:
  - `class_name SignKinds extends RefCounted`;
  - `const KIND_OF: Dictionary` (PowerBook key -> StringName kind);
  - `static func of(key: String) -> StringName` (`&""` for a key with no kind, and for `cloak`);
  - `static func kinds_for(type: String, max_tier: int) -> PackedStringArray` (the distinct non-empty kinds of
    `GodTree.keys_for(type, max_tier)`, in spot order).
- The kinds are `&"sky"`, `&"earth"`, `&"fire"`, `&"death"`, `&"underworld"`, `&"plague"`, `&"trance"`, `&"madness"`, `&"wonder"`,
  `&"vanishing"`, `&"wall"`, `&"one_fate"` and `&"judgement"`.

- [ ] **Step 1: Set up the worktree.** Create the worktree and branch as in Global Constraints. Merge `origin/feat/Develop-Main`. Run
  the import, then run `--only=test_night_variety`. Expected: failures=0.
- [ ] **Step 2: Write the failing test `tests/test_sign_kinds.gd`.**

```gdscript
static func run(t) -> void:
	var want := {"smite": &"sky", "tornado": &"sky", "windfall": &"sky", "scatter": &"earth", "ember": &"fire", "hellspark": &"fire",
		"deathmark": &"death", "doom": &"death", "breath": &"death", "raise": &"underworld", "gravecall": &"underworld",
		"houndgate": &"underworld", "pestilence": &"plague", "blight": &"plague", "slumber": &"trance", "discord": &"trance",
		"whisper": &"trance", "madness": &"madness", "wisp": &"wonder", "skylift": &"vanishing", "noleave": &"wall",
		"bound": &"one_fate", "redefine": &"judgement", "cloak": &""}
	for k in want:
		t.check(SignKinds.of(k) == want[k], "%s is %s" % [k, want[k]])
	for type in GodTree.RING:
		for key in GodTree.keys_for(type, 2):
			t.check(want.has(key), "%s (%s, Tier 1-2) has a row in the table" % [key, type])
		t.check(SignKinds.kinds_for(type, 2).size() >= 3, "%s has at least three kinds at Tier 2" % type)
	t.check(SignKinds.kinds_for("ruin", 2) == PackedStringArray(["sky", "fire", "earth"]), "Ruin: sky, fire, earth (spot order)")
	t.check(SignKinds.of("no_such_power") == &"", "an unknown key has no kind")
```

- [ ] **Step 3: Run it.** `--only=test_sign_kinds`. Expected: FAIL (SignKinds not found).
- [ ] **Step 4: Implement `sign_kinds.gd`** with the table from spec §4.2. `kinds_for` skips `&""` and repeats.
- [ ] **Step 5: Run it.** Expected: PASS, failures=0.
- [ ] **Step 6: Commit.** `feat: SignKinds, one sign kind per power (Tier 2 groundwork)`.

### Task 2: WitnessLog, who saw what

**Files:**
- Modify: `src/game/crowd/crowd.gd`. Add `witnesses_of()` next to `power_witness()`; it reads only.
- Create: `src/game/mission/witness_log.gd`
- Create: `tests/test_witness_log.gd`; register it in `tests/run_all.gd`.

**Interfaces:**
- Consumes: `SignKinds.of()` (Task 1); `Rules.cast_made(slot, key, at)`; `Crowd.danger_landed(key, points, radius)`;
  `Crowd.witness_reach(p, day, at)`.
- Produces:
  - `func witnesses_of(points: Array[Vector2], radius: float) -> Array[Person]` on Crowd. It returns every person who qualifies as
    `power_witness()`'s witness: alive, out of doors, awake, not in the god's hand, not guised, farther than `radius` from every point,
    and within `witness_reach` of one. Sorted by stagger.
  - `class_name WitnessLog extends RefCounted` with:
    - `signal event_logged(e: Dictionary)`;
    - `func setup(rules: Rules, crowd: Crowd) -> WitnessLog`;
    - `func step(delta: float) -> void`;
    - `func events() -> Array[Dictionary]`.
  - An event is `{"kind": StringName, "key": String, "at": Vector2, "time": float, "witnesses": Array[Person], "victims": Array[Person]}`.
- When events are logged:
  - A quiet power logs at `cast_made`. A loud power logs at `danger_landed`. Points come from the cast point or the landed points;
    `radius` is the landed radius, or `PowerBook` REACH for a quiet power.
  - A death logs when a person seen alive at the last step is now dead. Its `key` is the newest logged cast within `CAUSE_SECONDS`
    (6.0) whose points lie within its radius + 0.5 of the body; its `kind` is `SignKinds.of(that key)`, or `&""` with no such cast.
  - Deaths at the same step and from the same cause merge into one event, with every body in `victims`.

- [ ] **Step 1: Write the failing tests in `tests/test_witness_log.gd`.** Use `ClarityKit.world(MissionBook.warning())`,
  `ClarityKit.cast_real` and `Kit.run_for`. Name the checks:
  - `"a Smite kill logs one SKY event, not a DEATH"`: cast `smite` on a citizen and run 2 s. There is exactly one event with
    `kind == &"sky"`, and that citizen is in `victims`.
  - `"a Silent Doom kill logs DEATH"`: kind `&"death"`.
  - `"a Death Mark death logs DEATH when the body falls"`: run 6 s. One death event, logged after 4.5 s.
  - `"no victim is a witness"`: no person appears in both `witnesses` and `victims`.
  - `"a crowd wholly inside the blast has no witnesses there"`: place 5 citizens within the radius and none outside, then cast. The
    event's `witnesses` holds none of the 5.
  - `"WitnessLog is read-only"`: take `ClarityKit.snapshot(s)` of two worlds built the same way, one with the log and one without,
    cast the same power in each and run both 5 s. The snapshots are equal.
- [ ] **Step 2: Run them.** `--only=test_witness_log`. Expected: FAIL.
- [ ] **Step 3: Implement `Crowd.witnesses_of` and `WitnessLog`.** It polls only, and never draws from any rng.
- [ ] **Step 4: Run them.** Expected: PASS. Also run `--only=test_suspicion` and `--only=test_why_not`: failures=0.
- [ ] **Step 5: Run the touched references.**
  `heavy.sh "... : refs" -- bash tools/dev/refs_check.sh --only='^(warning|tax|harvest|lamb|prayers)_' --jobs=6`.
  Expected: `bad=0`. This proves the Crowd addition moves no rows.
- [ ] **Step 6: Commit.** `feat: WitnessLog and Crowd.witnesses_of, who saw what (Tier 2 groundwork)`.

### Task 3: The Lantern's omen kind (the bell ruling)

**Files:**
- Modify: `src/game/mission/lantern_watch.gd`
- Test: `tests/test_lantern_omen.gd`; register it.

**Interfaces:**
- Produces: `const KIND_OMEN := "omen"`. On an omen night, `on_toll()` does three things: it latches `tolled` and `tolled_at`, calls
  the director's `on_toll()`, and **lights no beam, sends no Bearer, adds no Gaze and changes no clock**.

- [ ] **Step 1: Write the failing test.**
  - `"an omen toll calls the director's on_toll once"`: use a stub director counting calls.
  - `"an omen toll leaves the Lantern's stage, clock rate and Bearer untouched"`: compare `stage`, the clock rate and `bearer` before
    and after.
  - `"a watch toll still turns the Lantern"`: the unchanged control.
- [ ] **Step 2: Run it.** Expected: FAIL.
- [ ] **Step 3: Implement.** Branch on `kind == KIND_OMEN` early in `on_toll()`, after the latch. The other kinds are untouched.
- [ ] **Step 4: Run it**, plus `--only=test_lantern_watch` if that suite exists (`grep -l LanternWatch tests/`). Expected: PASS.
- [ ] **Step 5: Commit.** `feat: the Lantern's omen kind -- the toll calls the director, the Lantern never turns`.

### Task 4: OmensLedger, the sign rules

**Files:**
- Create: `src/game/mission/omens_ledger.gd`
- Test: `tests/test_omens_ledger.gd`; register it.

**Interfaces:**
- Consumes: event dictionaries in WitnessLog's shape (Task 2). The ledger needs only `kind`, `time` and `witnesses`.
- Produces:
  - `class_name OmensLedger extends RefCounted`;
  - constants `NEED_WITNESSES := 4`, `PAIR_SECONDS := 30.0` and `NATURAL := [&"sky", &"earth", &"fire"]`;
  - `func setup(crowds: Array) -> OmensLedger`, where `crowds` holds three arrays of Person (each crowd's members);
  - `func offer(e: Dictionary, priest_free: Array[bool]) -> Array[Dictionary]`, which returns one result per crowd that saw it:
    `{"crowd": int, "result": StringName}`. The result is one of `&"believe"`, `&"opened"`, `&"pending"`, `&"held_kind"` or
    `&"too_few"`;
  - `func explained(crowd: int) -> void`, which drops that crowd's pending sign (if it was an opening sign, the pair is cancelled);
  - `func interrupted(crowd: int) -> Dictionary`, which applies the pending sign as if the priest were away. It returns the same
    `{"crowd", "result"}` as `offer`;
  - `func kind_of(crowd: int) -> StringName` (`&""` until the crowd believes);
  - `func believers() -> int`;
  - `func won() -> bool` (three crowds believe).
- The director owns the 5 s explanation. It passes `priest_free[i]` (priest i inside his radius 6.0, alive, awake and not held). A
  `&"pending"` result starts that crowd's 5 s timer:
  - the timer completes: the director calls `explained(i)`;
  - the priest stops being free first: it calls `interrupted(i)`.
- A crowd holds one pending sign at a time. A newer sign replaces it, and the timer restarts.

- [ ] **Step 1: Write the failing tests.** Build fake events with N witnesses drawn from a crowd's members.
  - `"an unnatural sign seen by 4 with the priest away: believe"`.
  - `"3 witnesses: too_few"`.
  - `"priest free: pending; explained() drops it, nothing counts"`: `kind_of` stays `&""`.
  - `"pending then interrupted(): the crowd believes"`.
  - `"a natural sign alone only opens"`, then `"a second sign of a different kind within 30 s: believe, the kind is the second sign's"`.
  - `"a second natural sign after 30 s opens again, no belief"`.
  - `"the same natural kind twice does not close the pair"`.
  - `"the opening sign may be a held kind"`: crowd 0 believes in `&"earth"`. Crowd 1 opens with `&"earth"` and closes with `&"fire"`,
    and believes in `&"fire"`.
  - `"explained() cancels an open pair"`.
  - `"a held kind as the closing sign: held_kind"`.
  - `"one event, two crowds: the larger witness count takes it; tie -> lower index"`. This is Review Focus 3.
  - `"a believing crowd stays believing"`: later events do not change it.
  - `"won() after three different kinds"`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement.** Pure logic: no Node, no rng, no clock of its own (it uses `e.time`).
- [ ] **Step 4: Run them.** Expected: PASS.
- [ ] **Step 5: Commit.** `feat: OmensLedger, the Three Omens' sign rules`.

### Task 5: OmensDirector, the mission def and the objectives

**Files:**
- Create: `src/game/mission/omens_director.gd`
- Modify: `src/game/mission/mission_book.gd`:
  - `const THREE_OMENS := "three_omens"`;
  - `static func three_omens() -> MissionDef`, built with `_tier2()`;
  - add it to `dev_missions()`;
  - `const TIER2_NEW := ["three_omens"]`, read by the play launcher and behaviour_check until the board switch.
- Modify: `src/game/descend/tier_book.gd`: `TYPES["three_omens"] = "Omens"`. `MISSIONS` is not touched (the board switch comes in
  plan 2).
- Test: `tests/test_three_omens.gd`; register it.

**Interfaces:**
- Consumes: `WitnessLog` (Task 2), `OmensLedger` (Task 4), `LanternWatch.KIND_OMEN` (Task 3), `NightVariety` (groundwork).
- Produces: `class_name OmensDirector extends MissionDirector` with:
  - `const SPOTS: Array[Vector2]` (five vetted gathering spots);
  - `const CAMERA_AT: Vector2`;
  - `var crowds: Array` (3 arrays of Person);
  - `var priests: Array[Person]` (index = crowd);
  - `var ledger: OmensLedger`;
  - `var log: WitnessLog`;
  - `func sermon_left() -> float`;
  - `func on_toll() -> void`;
  - overrides of `why_not`, `tags`, `hint_phases`, `strip_rows`, `lost_reason` and `stages_done`.
- The def:
  - `m.lantern = LanternWatch.KIND_OMEN`;
  - `m.clock = 330.0`;
  - `m.goal = "Show three crowds three different signs, before the priests' sermon ends"`;
  - `m.goal_label = "Three crowds believe"`;
  - `m.lose = "The sermon ends with a crowd unconvinced, or dawn comes"`;
  - objectives: a `StarsObjective` over the three crowds (`stars_stopped()` = `ledger.believers()`), an `EventObjective` for the sermon
    end at 240.0 s, and `ClockObjective(false, "Dawn", "dawn")`. There is **no** Unseen mark: Omens wants to be seen, so
    `TierBook.with_unseen` is not called.

- [ ] **Step 1: Write the failing world tests in `tests/test_three_omens.gd`.** Each uses `Kit.world(MissionBook.three_omens())`, a
  `NightVariety.fixed` layout where needed, and `ClarityKit.cast_real`.
  - `"setup: three crowds of 12 at three of the five spots, a priest in each, 2.4 u or more apart"`.
  - `"every NightVariety choice keeps the crowds 2.4 u apart and reachable"`: walk `NightVariety.fixed` over all choices.
  - `"Doom on a crowd's priest: its crowd believes DEATH"`: the priest falls and the crowd sees it. This is Review Focus 1.
  - `"Doom beside a free priest: explained after 5 s, no belief"`.
  - `"the priest slept during his 5 s: the sign counts"`: cast `slumber` on the priest 2 s after the sign.
  - `"a dead priest is replaced once from the Temple; a second loss is not replaced"`.
  - `"the toll: every crowd not yet believing gets a second priest; a walking replacement arrives at once; the Lantern's stage is
    unchanged"`. This is Review Focus 4.
  - `"a crowd under 4 regathers to 12 at its spot within 30 s"`. This is Review Focus 2.
  - `"third belief and the 240 s sermon end in one step: won"`. This is Review Focus 5.
  - `"doing nothing: lost at 240 s with reason sermon"`.
  - `"why_not and the director's reads are read-only"`: `ClarityKit.assert_read_only`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement the director.**
  - Spawn the crowds as talking groups (fair life's group behaviour; reuse its helpers if they are public, else hold them with
    `_hold_all`).
  - Priests are held within their circle of radius 6.0.
  - Each step:
    1. `log.step(delta)`;
    2. offer each new event to the ledger;
    3. run the 5 s explanation timers per crowd, cancelled when that priest stops being free;
    4. regather;
    5. replacements;
    6. win check before lose check.
  - Tags:
    - crowds: "?" while unconvinced, then "THEY BELIEVE: <KIND>";
    - priests: a red "PRIEST" tag with the explanation ring;
    - the sermon countdown on the strip.
- [ ] **Step 4: Run them.** Expected: PASS. Also run `--only=test_mission_book` and `--only=test_board_missions`: failures=0.
- [ ] **Step 5: Commit.** `feat: The Three Omens -- director, def and objectives (DEV tab)`.

### Task 6: The Omens' words: steps, hints, why-not banners

**Files:**
- Create: `src/game/mission/text/omens_text.gd` (STEPS and LINES, in the Tier 1 text files' shape)
- Modify: `src/game/mission/mission_text.gd` (add the file to `FILES`)
- Modify: `src/game/mission/omens_director.gd` (`why_not`)
- Test: extend `tests/test_three_omens.gd`; run `test_mission_hints`, `test_mission_steps` and `test_mission_verbs`.

**Interfaces:**
- Consumes: `OmensLedger` results (Task 4).
- `why_not` returns these exact banners (spec §5.1), or "":
  - `&"held_kind"`: `"THEY HAVE SEEN THAT - SHOW THEM SOMETHING NEW"`;
  - `&"pending"`, or a free priest in reach: `"THE PRIEST EXPLAINS IT AWAY"`;
  - `&"opened"`: `"ONCE IS WEATHER - SHOW THEM ANOTHER SIGN"`;
  - `&"too_few"`: `"TOO FEW SAW IT"`.

- [ ] **Step 1: Write the failing checks.**
  - `"every Omens hint line names verbs of 3+ playstyles and no power"`: use `MissionPlaystyles.in_text` and `PowerBook` names.
  - `"each why_not banner fires for its case"`: one real cast per case.
  - `"banners fit the 3-line plate"`: reuse the plate-fit check from `test_mission_hints`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Write the copy.** Verbs only, for example: "Kill, lure or hold each crowd's priest; then scare, burn, rot or strike
  before the crowd". Per phase: start, one believes, two believe. Then implement `why_not`.
- [ ] **Step 4: Run** the three shared suites and `test_three_omens`. Expected: failures=0.
- [ ] **Step 5: Commit.** `feat: The Three Omens' steps, hints and why-not banners (verbs only)`.

### Task 7: The Tier 2 gate tooling

**Files:**
- Create: `tools/dev/routes/god_t2.gd`, the index (`const SCENARIOS := ["omens"]`, mirroring `god_t1.gd`)
- Create: `tools/dev/routes/god_t2/omens.gd`, an empty policy shell; Task 8 fills it
- Modify: `tools/dev/behaviour_check.gd`:
  - scenario `omens` -> `MissionBook.three_omens()`;
  - `--god=<type>:2` reads `god_t2`;
  - a new `--only-power=<key>`, which limits the policy's casts to that key. The Rules refuse any other key: the bot runs with a loadout
    of `[key]`.
- Modify: `tools/dev/gate.sh` (pass `--only-power=` through; the verdict line reads `route=god:<type>:only:<key>`)
- Modify: `tools/dev/god_gate.sh`:
  - accept `--tier=2` (`SCENARIOS="omens"`, `POL=routes/god_t2`);
  - a new `--one-power` mode: for each type, each key of `GodTree.keys_for(type, 2)`, a gate run that passes when **wins are 0/3**;
  - last line: `god_gate tier=2 one_power_lost=K/24 PASS|FAIL`.
- Test: `tests/test_god_routes.gd` (extend). God T2 index policies use only `GodTree.keys_for(type, 2)`.

- [ ] **Step 1: Write the failing check.** `"every god_t2 policy casts only its type's Tier 1-2 keys"`, the way the god_t1 check does.
- [ ] **Step 2: Run it.** Expected: FAIL (no index).
- [ ] **Step 3: Implement the index, the shell, the flags and the modes.**
- [ ] **Step 4: Smoke-run it.**
  `heavy.sh "... : smoke" -- bash tools/dev/gate.sh omens --god=ruin:2 --only-power=smite --jobs=2`.
  Expected: a verdict line with `route=god:ruin:only:smite`. Losing is fine; the policy is empty.
- [ ] **Step 5: Commit.** `dev: Tier 2 gate -- god_t2 routes, --only-power, god_gate --tier=2 --one-power`.

### Task 8: Six god routes, the gate, the references and the play launcher

**Files:**
- Modify: `tools/dev/routes/god_t2/omens.gd`. Six per-type policies, using spec §5.1's proven-route sketches as the starting routes.
- Modify: `tools/dev/refs/references.tsv`. Add `omens_*` rows only.
- Modify: `src/game/game.gd`. `--play=<id>` also accepts a `MissionBook.TIER2_NEW` id, and the run plays the god type's
  `GodTree.keys_for(type, def.tier)`.
- Create: `C:/Users/dorae/Desktop/KAK Test Builds/Play - The Three Omens.bat`, in the existing launchers' shape:
  `--play=three_omens --god=<type>`, plus a type prompt or six lines.

- [ ] **Step 1: Write each policy.** Ruin's must close each crowd with a natural pair (spec §5.1 sketch).
- [ ] **Step 2: Run the god gate.**
  `heavy.sh "... : omens gate" -- bash tools/dev/god_gate.sh --tier=2 --only=omens --jobs=4`.
  Expected: `pass=6/6 none_lost=1/1 PASS`, with the median 180-240 s and idle ≤ 45 s per pair.
  - Retune the policies first. Retune the opposition (explanation time, regather, priest radius) only within the spec's intent.
  - Never shorten a deadline to pass.
- [ ] **Step 3: Run the one-power gate.**
  `heavy.sh "... : one-power" -- bash tools/dev/god_gate.sh --tier=2 --only=omens --one-power --jobs=4`.
  Expected: `one_power_lost=24/24 PASS`. If any one-power bot wins, **stop**: it is a design question for the user (spec §4.3), not a
  tuning task.
- [ ] **Step 4: Record and check the references.** Record the new `omens` rows (play seeds 1-3 per type, none). Then run all
  references: `heavy.sh "... : refs" -- bash tools/dev/refs_check.sh --jobs=6`. Expected: `bad=0`, with every pre-existing row
  unchanged.
- [ ] **Step 5: Run the full suite and FLOW.**
  - Suite: `heavy.sh "... : suite" -- bash tools/dev/run_suite_parallel.sh 8`. Expected: only the known frame-time checks fail under
    load (Decree cage, Pale horde, Grave Tide).
  - FLOW alone, on a quiet machine. Expected: `FLOW result ... failures=0`.
- [ ] **Step 6: Play-check the launcher.** It opens The Three Omens as the chosen god, with its 4 powers and a `user://test_*` save.
- [ ] **Step 7: Commit.** Push `feat/tier2-omens` as its own branch for the play test, then do the records:
  - Dev Ledger: task `tier2-omens` doing, needs_you "play-test The Three Omens", then refresh #board;
  - a Discord #ideas post if the user wants one.
  - Commit message: `test: The Three Omens -- six god routes, gate rows, play launcher`.

**After this plan:** the user plays The Three Omens. Plan 2 covers:
- the user's findings;
- The Feud, The Mask, The Usurper and The Trial;
- WitnessLog's factions and alibis;
- the results titles (spec §1);
- the board switch. Land both through the landing queue together (spec §7 step 5).
