# Pre-flight conflict scan: Tier 2 plan 1 (groundwork + The Three Omens)

Plan: `docs/superpowers/plans/2026-12-01-kak-tier2-omens.md` (8 tasks). Spec (binding): `docs/superpowers/specs/2026-12-01-kak-tier2-missions-design.md`.
Tree scanned: `feat/tier2-omens` @ 09559099 (read-only; no file but this one changed).

**Totals: 6 blocking, 25 should-rule, 9 fine.** Every ruling below sides with the spec where the plan and spec differ.

---

## 1. Code the plan names, checked against the tree

| Name in the plan | Real code | Verdict |
|---|---|---|
| `Rules.cast_made(slot, key, at)` | `rules.gd:10`, emitted at the end of `Rules.cast()` (`:606`) | OK |
| `Crowd.danger_landed(key, points, radius)` | `crowd.gd:18`, emitted from `_land()` for loud powers only. **`Crowd.on_cast()` is called only by `Targeting._on_cast_made()` (`targeting.gd:1150`)**, which exists only in a real `Mission`. Kit/ClarityKit worlds have no Targeting, so `danger_landed` never fires there unless the test calls `crowd.on_cast()` itself (as `ClarityKit.apply("scare")` does) | **Differs** (B4) |
| `Crowd.witness_reach(p, day, at)` | `crowd.gd:2940`, same signature. Returns `DOOM_WITNESS` = **2.0** (x `NightRules.NIGHT_SIGHT` 0.6 on a NIGHT look = 1.2), or `WATCH_SIGHT` 4.0 for a sweep man | **Differs**: far shorter than any loud power's area (B1) |
| `Crowd.power_witness(points, radius, ...)` | `crowd.gd:2985`. Returns one person. A person within `radius` is "inside" (a victim). Also applies `sight()` (law NO SIGHT) | OK, but its rule cannot carry Omens (B1) |
| `Crowd.nearest_witness` | `crowd.gd:2956`. Uses DOOM_WITNESS and a different eligibility (hidden_from_watch, veil_blind, cordon crew) | OK |
| `PowerBook` REACH "for a quiet power" | `REACH` has **no row for any of the 15 quiet Tier 1-2 powers** (doom, deathmark, ember, pestilence, blight, slumber, cloak, skylift, noleave, redefine, bound, whisper, discord, madness, wisp). The fallback `REACH_DEFAULT[0]` is 7.0 | **Differs** (B2) |
| Death cause | `EnemyField.enemy_killed(enemy, kind)` (`enemy_field.gd:5`) + `Rules.credited_key(kind)` / `POWER_KINDS` (`rules.gd:45`) already name the power behind a kill (doom -> `&"doom"`, deathmark -> `&"deathmark"`, smite -> `&"lightning"`, bound -> `&"bound"`) | The plan reinvents this with a distance test (B3) |
| `DeathMarkFx.MARK_TIME` | 4.5 s (`death_mark.gd:27`). The marked man walks before he falls, so his body is not at the cast point | Breaks the plan's "within radius + 0.5" cause test (B3) |
| `MissionDirector` virtuals `why_not, tags, hint_phases, strip_rows, lost_reason, stages_done, on_toll, stars_stopped` | All exist. `stars_total()` also exists and **StarsObjective needs it > 0** (`stars_objective.gd:21`). `lost_reason`/`stages_done` are read only by `StagesObjective`/`AssassinateObjective`, which the plan does not use. `why_not()` is called by the HUD **at `cast_made`** (`hud.gd:1521`): it predicts, it does not report | S2, S3, S9 |
| `MissionDirector._hold_all` | `static func _hold_all(people, evacuating)` (`mission_director.gd:883`) | OK |
| `FairLife` (fair life's talking groups) | `class_name FairLife` with public `_init(seed, heart, radius, reaches, walkable)`, `form`, `join`, `step`, `groups`, `drop`. **Groups are 2-3 people (`GROUP_MIN/MAX`), 2.0 apart, ring 0.6, stroll every 20-40 s** | Reusable, but a crowd of 12 is 4-6 strolling groups (S25) |
| `LanternWatch` kinds, `on_toll()` | Kinds `herald/watch/gaze`. `on_toll()` latches, sets STIRRING, lights the beam, **emits `TOLL_BANNER` "THE BELL TOLLS - THE LANTERN TURNS"**, adds Gaze, calls `director.on_toll()`, schedules the Bearer and starts Heralds. `Mission` (`mission.gd:762`) skips its own toll banner whenever `rules.lantern != null` | Omen branch needs its own banner (S13) |
| `tests/test_lantern_watch.gd` | Does not exist. LanternWatch tolls are covered by `test_lantern.gd`, `test_herald.gd`, `test_herald_nights.gd` | S14 |
| `MissionBook._tier2(id, name, brief)` | Exists: tier 2, **slots 3**, dp 8, clock 330, tier_floor 2 | slots 3 vs four powers (S19) |
| `MissionBook.dev_missions()` | Returns `[capital_sandbox()]`. **Pinned at size 1 by `test_god_rite.gd:278`**. Its order feeds the DEV tab, and **`test_tier_board.gd:171` slices `missions()[1..6]`**. Every id must have a `MissionNeeds.TABLE` row and `test_mission_needs.gd:36` pins **29 ids**. `test_mission_steps` requires steps for every id | B5 |
| `TierBook.TYPES`, `MISSIONS`, `with_unseen`, `tier_of` | All exist. `TierBook.SLOTS[tier 2]` = 3 | OK |
| `MissionText.FILES` | Exists. Its header says **"This list never grows by a branch"**. **`test_mission_text.gd:17` pins exactly four file names** | S10 |
| `MissionPlaystyles.MIN_STYLES`, `in_text` | Exist (3). **`test_mission_text.gd:59-71` already checks every text-file hint line for 3+ playstyles** | S11 |
| `NightVariety` | Exists. **`fixed()` forces only `pick()`**; `some()` and `order()` ignore it. **No director in `src/` uses NightVariety yet**, so there is no injection pattern to follow | S15 |
| `ClarityKit.world / cast_real / snapshot / assert_read_only` | All exist. `cast_real` appends to `s["_made"]`, **which only `ClarityKit.world` creates (not `Kit.world`)**. `assert_read_only` calls only `why_not()` | S1 |
| `Kit` = `tests/test_tier2_groundwork.gd` (`world`, `run_for`, `done`, `free_body`) | Exist. **`run_for` steps crowd and Rules only, never FxTimelines**: existing tests drive an effect with `fx._process(0.1)` in a loop (`test_clarity_raze.gd:231`) | B4 |
| `game.gd --play` | `play_id()` accepts only `TierBook.tier_of(id) == 1`. `_play_start` loads `keys_for(type, 1)`. `_build_mission` sets **`might_tier = 1`** for every play run. A non-board id falls through to `MissionBook.get_mission()`, which finds `dev_missions()` | S19 |
| `tools/dev/gate.sh` | Has `--god`, `--wins` (default 2), `--idle-max`, `--with-none`. Any unknown `-*` option exits 2. Its verdict FAILs on idle > 45 s, on a missing result line and on wins < N. **For `route=god` the median is printed but not judged** | B6, S17 |
| `tools/dev/god_gate.sh` | **Hard-coded `[ "$TIER" = 1 ] \|\| exit 2`** and `--god=$type:1`, uses `POL=routes/god_t1`, judges wins >= 2/3 (3/3 only with `--board`), and does not judge the median | S17 |
| `behaviour_check.gd` | Has `GOD_T1`, `god_route` (only when `god_tier == 1 and scenario in GOD_T1.SCENARIOS`), `might_tier = god_tier` and `GodTree.outside()` refusal. No `--only-power` | Plan adds these (OK); see B6 |
| `tools/dev/routes/god_t1.gd` | Index: SCENARIOS, FILES, has_policy, filled, act, state, loadout, plus **shared policy helpers** (outside_spot, lift_out, doom_r, cast_amber, plague_aim ...) | S18 |
| `tests/test_god_routes.gd` | Checks dispatch, FILLED and drafts (`_god_draft`). **There is no "policy casts only its type's keys" check**: the restriction is the loadout plus behaviour_check's `GodTree.outside()` | S18 |
| `GodTree.keys_for`, `RING` | Exist. Ruin T1-2 = smite, ember, tornado, scatter, so the test's `["sky","fire","earth"]` is right. There is no `GodTree.TREE`; the constant is `TABLE`, and the plan does not use TREE | OK |
| `tools/dev/refs/references.tsv` | Exists, but **the god rows live in per-scenario files `god_t1_<scenario>.tsv`**, named `god_<type>_<scenario>_<case>_<seed>` | S20 |
| `tests/run_all.gd` SUITES | Paths list. `run_part --only` is a **substring** match (`--only=test_lantern` runs four suites) | Fine (F-note in S14) |
| `Desktop\KAK Test Builds` | **Does not exist.** The real folder is `C:/Users/dorae/OneDrive/Desktop/KAK Test Builds/`. Its launchers are `start "" "<godot>.exe" --path "<worktree>" --play=<id>` | S21 |
| Look (DAY/NIGHT) in gate and --play | `look_override` is -1, so the look is `CURRENT` and `sight_scale` is 1.0. Only Endless Night rolls NIGHT | S24 |

---

## 2. Cross-task table

### 2a. Pairs of tasks that share a file or interface

| Producer -> consumer | Shared file / interface | Finding |
|---|---|---|
| T1 -> T2 | `SignKinds.of()` gives the event `kind` | OK. A death's kind should come from `credited_key` (B3) |
| T1 -> T4 | Natural kinds | T4 defines `NATURAL` itself. It belongs in SignKinds, because the Usurper (plan 2) reuses it (F3) |
| T2 -> T4 | Event dict `{kind, time, witnesses}` | Shape OK. Event content is wrong or contradictory (B1-B3). The ledger also needs live crowd membership (S7) |
| T2 -> T5 | `WitnessLog.setup/step/events`, `event_logged` | No `teardown()`, so signals leak across acts (S22). Director var `log` shadows global `log()` (S22) |
| T3 -> T5 | `KIND_OMEN`, `on_toll()` -> `director.on_toll()` | OK. The toll banner is missing (S13). Kit worlds build no LanternWatch, so T5's toll test must build one |
| T4 -> T5 | `offer(e, priest_free)`, `explained`, `interrupted`, `believers`, `won` | `priest_free: Array[bool]` per crowd vs a second priest (S4). Its definition omits the spec's "crowd pulled away" (S5) |
| T4 -> T6 | Ledger results -> why_not banners | why_not runs **before** the result exists (S9) |
| T5 -> T6 | `omens_director.gd` `why_not`, `tests/test_three_omens.gd` | T5 lists the `why_not` override; T6 implements it. Fine if T5 ships `""`. The test file is extended in T6 |
| T5 -> T6 | `dev_missions()` registration vs steps and hints | Registering in T5 breaks `test_mission_steps` (no steps) until T6 (B5) |
| T5 -> T7 | `MissionBook.three_omens()` used by behaviour_check scenario `omens` | OK |
| T5 -> T8 | `MissionBook.TIER2_NEW` used by `game.gd --play` | `play_id`, `might_tier` and `slots` also need changes (S19) |
| T7 -> T8 | `god_t2.gd` / `god_t2/omens.gd` (shell -> filled), `--only-power`, `god_gate --tier=2 --one-power` | One-power verdict and bot strength (B6). Tier-2 bars are not judged by the tools (S17) |
| T2, T5 (+T6) | Test harness (cast_real + run) | Loud casts never land and effects never step (B4) |
| T1-T6 | `tests/run_all.gd` SUITES | Sequential appends: OK |
| T8 | `references.tsv` | Wrong file and wrong row names (S20) |

### 2b. Each task against itself

| Task | Self-consistent? | Finding |
|---|---|---|
| T1 | Mostly | Step 1 (create the worktree) is already done (F1). The check "has a row in the table" tests the test's own `want` dict, not `SignKinds.KIND_OF` (F2) |
| T2 | **No** | "Quiet logs at cast_made" plus "a death logs an event" gives Doom and Death Mark two DEATH events, and the Smite kill gives two SKY events, against the tests "exactly one" and "one death event" (B3). The quiet radius is undefined (B2). Witness reach makes most loud kinds unwitnessable (B1). The tests cannot land Smite in a Kit world (B4) |
| T3 | Partly | "bearer untouched" is checked right after `on_toll()`, when `bearer` is null for *every* kind (the Bearer is only scheduled), so the check proves nothing. The named suite does not exist. No omen banner (S13, S14) |
| T4 | Partly | The two-crowd rule gives the losing crowd "held_kind" even when the winner's result is pending or opened, so the kind is not held. An unnatural or held-kind *opening* sign is unspecified, though the spec allows any kind to open. Membership is static (S6, S7) |
| T5 | **No** | Uses `Kit.world` + `ClarityKit.cast_real`, which needs `_made` (S1). No `stars_total`, so it can never win (S2). The `lost_reason`/`stages_done` overrides are dead code (S3). Its step 6 says "win check before lose check", but objective order decides that (S3). `priests: Array[Person]` cannot hold two priests (S4). The slumber test contradicts "a newer sign replaces the pending one" (S12). Registration breaks four suites (B5). The NightVariety walk cannot force `some()` (S15) |
| T6 | Partly | Adding to `MissionText.FILES` breaks `test_mission_text` and its own "never grows" rule (S10). The playstyles check duplicates `test_mission_text` (S11). "Reuse the plate-fit check" names a function that does not exist (S11). why_not maps post-hoc results (S9) |
| T7 | **No** | Its test copies "the way the god_t1 check does", but no such check exists (S18). With `--only-power`, the god policy reads `ctx.slots.<other>` and crashes, or idles. gate.sh then FAILs it or prints no result, and the plan counts that as "lost": a one-power gate that asserts nothing (B6). `god_gate` cannot take `--tier=2` (S17) |
| T8 | Partly | Rows go to the wrong file and names (S20). The launcher path does not exist (S21). The `--play` changes are incomplete (S19). The median 180-240 is expected, but no tool judges it (S17) |

---

## 3. Findings and rulings

Format: **finding**. Ruling. Why. Cost if the ruling is wrong.

### Blocking

**B1. The witness rule cannot see most signs (T2; spec §4.1).** `witnesses_of` copies `power_witness`: a witness stands farther than `radius` from every point and within `witness_reach` = 2.0 (1.2 at night). Loud areas from `Crowd._cast_radius` are: scatter 6.5, tornado 3.2+7 roam, houndgate 0.6+8 roam, raise ring+seek, breath 2.5, hellspark 1.5. None of these can have a witness, and hellspark leaves a 0.5 u ring. So EARTH and most of UNDERWORLD are impossible, and Ruin, Death and Passage cannot win. The spec says "the existing sight and earshot rules in Crowd **awareness**".
- *Ruling:* WitnessLog judges sight per event class from existing rules:
  - Loud cast: `PowerBook.REACH[key][0] * sight_scale_at(...)`, the `Crowd._look()` rule.
  - Quiet cast: `Suspicion.QUIET_SIGN_SIGHT` (5.0) x scale, the quiet-sign rule in `on_cast()`.
  - Death: `witness_reach(p, false, at)`, the `nearest_witness` and `_settle_doom` rule.
- Eligibility stays power_witness's: alive, outdoors, awake, not `held_by_god`, not guised, not `LawMark.unseen_by_all`, and `sight()` NO SIGHT applies.
- **"Victims" are the dead** (deaths credited to the event, B3), not everyone inside the panic area. Review Focus 2 becomes "the killed are no witnesses". It is pinned with Smite (KILL_R 0.6), where that is the same thing.
- Signature: `witnesses_of(points, sight, exclude: Array[Person])`.
- *Why:* this is the spec's stated rule, and it is the only one under which every god's sketch is witnessable.
- *Cost if wrong:* sight is wider than intended, so a sign counts from farther away. That is caught as a too-easy gate (median < 180) and fixed by tuning, not redesign.

**B2. Quiet-power radius "PowerBook REACH" is undefined (T2).** No quiet Tier 1-2 power has a REACH row. `REACH_DEFAULT[0]` = 7.0 used as a clear radius would make every nearby crowd member a victim, so Slumber, Wisp, Whisper and others would never be witnessed.
- *Ruling:* a quiet cast event has no clear radius (0.0). Its witnesses are within QUIET_SIGN_SIGHT (B1).
- *Why:* a non-lethal quiet sign harms no one at the cast. Its subjects are the audience.
- *Cost if wrong:* low. A sleeping subject may still count as a witness at the cast instant, which only slightly eases TRANCE.

**B3. Event model contradicts its own tests (T2).**
- Doom and Death Mark log a DEATH event at the cast and another at the death.
- A Smite kill logs a SKY cast event plus a SKY death event, while the test wants "exactly one".
- Death Mark's body walks away from the cast point, so the distance-based cause fails and its kind becomes `&""`.
- *Ruling:*
  - (a) **Kill-quiet powers (doom, deathmark, bound) log only at the death.** Other quiet powers log at `cast_made`.
  - (b) A loud event is held for `SETTLE` (0.5 s) after `danger_landed`. Witnesses are taken at landing. Deaths credited to that key inside the window become its `victims` and are dropped from its witnesses. It is then logged once.
  - (c) A death's cause comes from `EnemyField.enemy_killed(e, kind)` -> `Rules.credited_key(kind)`. A death credited to a key with an event still settling merges into that event. Any other death logs a death event with `kind = SignKinds.of(key)`. Same step and same key merge.
  - (d) Drop `CAUSE_SECONDS` and the "radius + 0.5" test.
- *Why:* this is the existing credit mechanism (`Rules._credit`) and LanternWatch's pattern. One sign gives one event.
- *Cost if wrong:* a kill well after the impact (a burning man dying) logs a second same-kind event. That is harmless, because a same kind never closes a pair or adds belief.

**B4. The test harness cannot land the casts (T2, T5, T6).**
- Kit/ClarityKit worlds have no Targeting, so a loud `cast_real` never reaches `crowd.on_cast()` and `danger_landed` never fires.
- `Kit.run_for` never steps FxTimelines, so Smite, Doom and Death Mark never strike.
- Every "cast X and run N s" test fails for harness reasons.
- *Ruling:* add one shared helper file, `tests/tier2_kit.gd` (preloaded, no class_name), with:
  - `cast(s, key, at, extra)`: `ClarityKit.cast_real`, then `crowd.on_cast(at, ZERO, 0, key)` for a non-quiet key, the Targeting stand-in;
  - `run(s, seconds)`: per DT, `crowd.advance`, `rules.advance` and `_process(DT)` on every live fx in `s._made` / the returned fx.
- Tasks 2, 5 and 6 use it. Plan 2's four missions reuse it.
- *Why:* this is the real game's order (`cast_made` -> Targeting -> `on_cast`), and it is how existing tests drive effects.
- *Cost if wrong:* small. If on_cast arguments differ from Targeting's (lane or grow shapes), there is a test-only difference. No Tier 1-2 power in the sketches uses a lane except windfall; pass its dir/length.

**B5. Registering three_omens in T5 breaks existing suites.**
- `test_mission_needs`: 29 ids pinned, a `MissionNeeds.TABLE` row and `Places.can_host` per id, and the place-read scan of the director.
- `test_god_rite`: `dev_missions().size() == 1`.
- `test_tier_board`: the DEV tab slice `[1..6]` == Capital Tier 1.
- `test_mission_steps`: steps for every id, but steps only arrive in T6.
- The plan runs only `test_mission_book` and `test_board_missions`.
- *Ruling:*
  - Follow the rites precedent (Ruling P3-7): add `MissionBook.tier2_new_missions()` (from `TIER2_NEW`). `get_mission()` and `is_dev()` find it, and `MissionBoard._missions_of(DEV_TIER)` lists it **after the rites**, so no existing slice moves. `dev_missions()` stays untouched.
  - T5 adds the `MissionNeeds.TABLE` row (temple + every place the director reads) and bumps the 29 pin to 30.
  - T5 creates `omens_text.gd` with a minimal default step and line, so `test_mission_steps` stays green. T6 fills the copy.
  - T5 runs `test_mission_needs`, `test_mission_steps`, `test_mission_hints`, `test_mission_text`, `test_god_rite`, `test_tier_board`, `test_hunt_book` and `test_remembrance`.
- *Why:* every commit stays green, and none of the pinned slices move.
- *Cost if wrong:* if the user wants it in `dev_missions()` itself, it is a two-pin edit later.

**B6. The one-power gate would assert nothing (T7, T8; spec §4.3).**
- Limiting the god policy to `[key]` makes it read `ctx.slots.<other key>`: a script error or no result line, or a long idle.
- `gate.sh` turns idle > 45 s, or no result line, into FAIL. A crashed run never prints `won=true`. Counting "wins 0/3" as a pass therefore passes on crashes.
- The spec requires a bot "playing as well as a scripted policy can".
- *Ruling:*
  - One generic one-power policy in `god_t2.gd`, `act_only(key, bc, ctx)`. Each look it casts `key` when ready at the best target in turn: the priest of the first unbelieving crowd, then its crowd's middle, then the next crowd. It uses `GodT1` helpers for aims.
  - `god_gate --one-power` passes a pair only when **all three play runs printed a result line with `won=false`**. It reads `wins=` and the result lines itself and ignores gate.sh's idle verdict. Any missing line or refusal = FAIL.
  - The line is `god_gate tier=2 one_power_lost=K/24 PASS|FAIL`.
- *Why:* the "one kind per power" rule makes a win impossible by construction. The gate must prove the runs really ran.
- *Cost if wrong:* a stronger bot would only lose harder. The cost is about 20 lines.

### Should-rule

- **S1 (T5).** `Kit.world` + `ClarityKit.cast_real` crashes on `_made`. *Ruling:* use `ClarityKit.world` (+ B4's helper). *Cost:* none.
- **S2 (T5).** `StarsObjective` is DONE only if `stars_total() > 0`. *Ruling:* override `stars_total() -> 3`. The objective is `StarsObjective("Three crowds believe", "omens", "Crowds believing")`. *Cost:* none. Without it the mission can never be won.
- **S3 (T5).**
  - `lost_reason`/`stages_done` overrides are dead code with these objectives. *Ruling:* drop them. The reason "sermon" comes from `EventObjective("sermon", ..., "sermon")`.
  - "Win before lose" is the **objective list order** `[Stars, Event(sermon), Clock(dawn)]`, because `Rules._check_end` takes the first DONE/FAILED in order and `director.step` runs before it. Drop director step 6. Keep the Review Focus 5 test.
  - *Cost:* none.
- **S4 (T4/T5).** `priests: Array[Person]` (index = crowd) cannot hold the toll's second priest. *Ruling:*
  - Use `priests: Array` of `Array[Person]` per crowd, at most 2. `priest_free[i]` = any of crowd i's priests is free.
  - The toll's replacement is separate from the once-only walking replacement. It happens once, at the toll, and teleports a walker that is still on his way.
  - A crowd never holds more than 2 priests (Review Focus 4).
  - *Cost:* small. If the user reads "replaced once" as covering the toll too, one flag changes.
- **S5 (T4/T5; spec §5.1).** `priest_free` omits "the crowd is pulled away from him", and the non-calm minds that "lured, carried off" mean. *Ruling:* `priest_free[i]` requires all of these:
  - alive and outdoors;
  - mind CALM or OBSERVE (not ASLEEP, CONFUSED, WHISPERED, LURED, panicked, or enthralled/`held_by_god`);
  - inside his circle (radius 6.0 round the crowd's spot);
  - at least `NEED_WITNESSES` of that sign's crowd witnesses within 6.0 of him.
  - It is re-evaluated each step of the 5 s timer.
  - *Why:* Dominion's Wisp route and the Chaos route depend on it. *Cost:* a little more Interruption than intended; the gate measures it.
- **S6 (T4).** Ledger edge rules. *Ruling:*
  - (a) A multi-crowd event goes to the crowd with the most crowd-member witnesses (at least 4; ties to the lower index). Other crowds that saw it get a new result `&"other_crowd"`, which has no banner and changes nothing. `held_kind` stays reserved for a kind truly held.
  - (b) Any un-explained sign that does not make the crowd believe becomes that crowd's **opener** for 30 s, whatever its kind, even a held one (spec: "the opening sign may be of any kind"). A natural sign makes the crowd believe if an opener of a different kind lies within 30 s before it.
  - (c) A believing crowd is final.
  - Add tests for an unnatural held opener closed by a new natural kind.
  - *Cost:* low.
- **S7 (T4/T5).** The ledger's membership is fixed at setup, but regathering adds townsfolk. *Ruling:* the ledger holds the director's member arrays **by reference** (mutated in place; documented), or `offer()` takes the current membership. *Cost:* none.
- **S8 (T5).** A crowd that panics away keeps 4 or more living members, so it never "regathers" and is stuck. *Ruling:* members are recalled to the spot after a fright (`_recall_to`/`_hold_all`). Regather (recruit to 12) triggers on fewer than 4 **living members within 6.0 of the spot** for 3 s. *Why:* the spec says "no crowd is ever lost for good". *Cost:* low.
- **S9 (T6).** `why_not(key, at)` runs at `cast_made` (the HUD), before witnesses or the ledger exist. *Ruling:* why_not predicts from (key, at, current state) only:
  - "THEY HAVE SEEN THAT" when `SignKinds.of(key)` is held and no opener of another kind is open in that crowd;
  - "THE PRIEST EXPLAINS IT AWAY" when a free priest is in reach and the cast cannot kill or disable him (`_may_kill`, the cast's own verbs);
  - "ONCE IS WEATHER" for a natural kind with no opener;
  - "TOO FEW SAW IT" when fewer than 4 members are within the kind's sight of `at` (B1).
  - It returns `""` if any verb could count.
  - Post-hoc outcomes (explained after 5 s, too few at landing) are shown by the director's own banner and speech plate, as Informer's `SEEN_BANNER` does.
  - Test it through `ClarityKit.attach_hud`.
  - *Cost:* low.
- **S10 (T6).** `MissionText.FILES` "never grows by a branch", `test_mission_text` pins four files, and plan 2 builds four missions in parallel worktrees. *Ruling:* in T5, register **five** Tier 2 text files (`omens_text.gd` plus four empty stubs `feud_text`, `mask_text`, `usurper_text`, `trial_text`). Update the pin once. Plan 2's branches then each fill only their own file. *Cost:* four 7-line stubs, and it avoids four merge conflicts.
- **S11 (T6).** The "3+ playstyles" check duplicates `test_mission_text:59-71`, which already covers every text-file line. The "plate-fit" check is inline code, not a function. *Ruling:* drop the duplicate and run `test_mission_text`. For banner fit, assert `UiTheme.wrap(b, Hud.HINT_W, UiTheme.TEXT_S).size() <= Hud.HINT_LINES` inline in `test_three_omens`. *Cost:* none.
- **S12 (T5).** "Slumber on the priest 2 s after the sign": Slumber is itself a TRANCE sign seen by the crowd, so under "newer replaces pending" the crowd believes TRANCE, not the first kind. *Ruling:* put the priest to sleep directly (as `ClarityKit.apply` does for verbs) to pin the interruption. Add a separate real-cast case that asserts TRANCE replaced the pending sign. *Cost:* none.
- **S13 (T3).** An omen toll would be silent: Mission defers to the Lantern's banner, and the omen branch skips it. `TOLL_BANNER` says the Lantern turns. *Ruling:* add `const OMEN_BANNER := "THE BELL TOLLS - MORE PRIESTS COME"`, emitted once in the omen branch. Pin it in T3's test. *Cost:* the copy may be reworded by the user.
- **S14 (T3).** The "bearer untouched" check is vacuous, because `bearer` is null right after `on_toll()` for every kind. `test_lantern_watch` does not exist. *Ruling:*
  - Compare `stage`, `rate()`, `light.on`, `_bearer_due` (INF) and Gaze. Step the watch past the Bearer's start and assert `bearer == null` only for the omen kind (the watch kind's control must show a scheduled Bearer).
  - Run `test_lantern` and `test_herald` (`--only` is a substring match).
  - *Cost:* none.
- **S15 (T5).** `NightVariety.fixed` cannot force `some(SPOTS, 3)`, and no director yet shows how a test injects a stream. *Ruling:*
  - `const LAYOUTS` = the vetted triples of the 5 spots (up to 10), drawn with `pick(LAYOUTS)`.
  - `var variety: NightVariety = null` is set via `Kit.world`'s `before` callable, else `NightVariety.of(crowd, THREE_OMENS)`.
  - The test walks `fixed([i])` for every i.
  - *Cost:* none.
- **S16 (T5/T8; spec §4.3).** The spec gate walks every NightVariety choice once. The plan proves geometry only, and seeds 1-3 hit at most 3 layouts. *Ruling:*
  - T5's walk asserts, per layout, the preconditions every sketch needs: spots reachable, crowds more than 2.4 apart, and at least 4 members within death sight of the priest and outside Doom's 0.8 (S25).
  - T8 adds one `--layout=<i>` override in behaviour_check, and runs the god gate once per remaining layout (6 pairs x each) before plan 2's landing.
  - *Cost:* about 60 extra runs once.
- **S17 (T7/T8; Global Constraints).** `god_gate.sh` refuses `--tier=2`, hard-codes `:1`, judges wins >= 2/3 and never the median. The Tier 2 bars are 3/3 and median 180-240. *Ruling:* for `--tier=2`, god_gate passes `--god=$type:2 --wins=3`, judges `180 <= median <= 240` per pair from the gate line, and uses `POL=routes/god_t2`. *Cost:* none.
- **S18 (T7).** "The way the god_t1 check does": there is no such check. `god_t1.gd` also carries shared helpers. *Ruling:*
  - `god_t2.gd` preloads `GOD_T1` for helpers. It holds only SCENARIOS, FILES, has_policy, filled, act, state, `loadout(type) = keys_for(type, 2)` and `act_only`.
  - The test mirrors `_dispatch` + `_god_draft`: `loadout(type) == keys_for(type, 2)` for all six, `GodTree.outside(type, 2, loadout(type)).is_empty()`, and stubs return "".
  - *Cost:* none.
- **S19 (T5/T8).** `--play`:
  - `play_id()` rejects tiers other than 1;
  - `_build_mission` sets `might_tier = 1`, while the gate plays the tier-2 gauge;
  - `_tier2` sets `slots = 3` against four powers.
  - *Ruling:* `play_id` accepts `TIER2_NEW`, `_play_start` loads `keys_for(type, def.tier)`, `might_tier = def.tier`, and `three_omens()` sets `m.slots = 4`. *Cost:* none. Otherwise the play test differs from the gate.
- **S20 (T8; Global "References").** Rows belong in a new `tools/dev/refs/god_t2_omens.tsv`, named `god_<type>_omens_<play|none>_<seed>`, as with `god_t1_*`. `references.tsv` stays untouched. *Cost:* none. Wrong naming would only confuse `--only` filters.
- **S21 (T8).** Write the launcher to `C:/Users/dorae/OneDrive/Desktop/KAK Test Builds/Play - The Three Omens.bat`, in the existing shape (`start "" "...\Godot_v4.7.2-stable_win64.exe" --path "C:\BURIN_NITRO\Godot\GIT\vfxProve-tier2" --play=three_omens`). With no `--god`, the god select is the type prompt. *Cost:* none.
- **S22 (T2/T5).**
  - WitnessLog connects to `cast_made`, `danger_landed` and `enemy_killed` but has no `teardown()`. *Ruling:* add `teardown()`, which disconnects all three; the director calls it from `teardown()`.
  - Rename the director var `log` to `witness_log`, because it shadows `@GlobalScope.log()`.
  - *Cost:* none.
- **S23 (T2).** `witnesses_of` would duplicate power_witness's eligibility filter (duplicated logic). *Ruling:* extract `Crowd.can_witness(p) -> bool` (the exact filter power_witness applies) and have power_witness call it. Prove it with the refs check: add `digest|crowd_check` and the `^god_` rows to T2 step 5's `--only`. *Cost:* a refactor of a hot function, guarded by refs.
- **S24 (design note, spec §3.1.9).** On a NIGHT look, Doom's dark radius (1.6) exceeds death sight (2.0 x 0.6 = 1.2), so a Doom kill can never be witnessed. Veil's DEATH route then fails. The gate and `--play` run the CURRENT look (scale 1.0). *Ruling:* no change in plan 1. Record it in progress as an open question for the user before the board switch (plan 2), with the options: death sight = QUIET_SIGN_SIGHT, or a DAY-only Omens. *Cost:* deferred. On the board it would affect only NIGHT rolls.
- **S25 (T5).** FairLife groups are 2-3 people, 2.0 apart, and stroll. A Doom on the priest needs at least 4 members between 0.8 and 2.0 of him. *Ruling:* the priest stands at the crowd's heart among at least 2 groups. Hold the members with `_hold_all` (no stroll) or a FairLife radius of 1.6 or less. T5's layout walk pins "≥4 members within 2.0 and >0.8 of the priest" (S16). *Cost:* tuning only.

### Fine

- **F1 (T1).** Step 1's worktree and branch already exist (progress.md: 09559099). Verify them only: the import and `test_night_variety`.
- **F2 (T1).** Also assert `SignKinds.KIND_OF.has(key)` for every Tier 1-2 key with a kind. The current check tests the test's own dict.
- **F3 (T1/T4).** Move `NATURAL` into `SignKinds`, with `SignKinds.natural(kind)`. The ledger reads it.
- **F4 (T2).** `witnesses_of` alone moves no rows. The refs check is cheap insurance (see S23 for its regex).
- **F5 (T5; spec risks).** Add the speech plate on the explaining priest, and a "?!" thought tag for JUDGEMENT, to the tags.
- **F6 (T2; spec §4.1).** "Fall / vanishing / building lost" events and factions are deferred to plan 2, as the plan's own footer says. Reserve a `"factions": {}` key in the event shape now.
- **F7 (T5).** SPOTS as Aldermere `Vector2` constants is acceptable for a DEV-only mission. Read the five spots through `Places`/landmarks where they exist, so `MissionNeeds` can list them.
- **F8.** Confirmed as the plan assumes: `GodTree.keys_for/RING`, `TierBook.TYPES/MISSIONS/with_unseen`, `MissionBook._tier2`, `ClarityKit.snapshot/assert_read_only`, `MissionPlaystyles.MIN_STYLES/in_text`, `run_all.gd` SUITES, `behaviour_check --god` + `GodTree.outside`, and `heavy.sh` (`/c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh`).
- **F9.** Review Focus 5 holds by objective order (`Rules._check_end`, director stepped first). The T5 test stays as written.
