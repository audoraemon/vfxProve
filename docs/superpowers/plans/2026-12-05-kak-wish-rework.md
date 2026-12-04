# Wish Rework (GDD step 3, P0 Wishes) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Process: `.claude/skills/kak-milestone/SKILL.md` (sonnet implementers, no full code in this plan, touched refs per task, everything at landing).

**Goal:** Every wish has one of the GDD's eight types and an outcome-only rule; Tier 1 board nights hear a compatible pair from their own mission's five GDD candidates; wishes go Heard -> Granted / Held / Failed / Unanswered with one payout per wish.

**Architecture:** `WishDef.category` becomes every wish's type (the old `kind` and `needs` go). Four Mind Whisper wishes are rewritten in their runners, keeping their `choose()`. A new `MissionWishes` table holds the 25 Tier 1 candidates; a `MissionWish` base adds `bind(director)`, called in `Descent.attach()` after the director's setup, so a wish can name the director's own people. `Descent` gains a ledger keyed by source id and `close()` at the night's end (held keep wishes granted on an ascent). Mission tasks add read-only director accessors, their runners, and a wish mode to the scripted players that proves each (candidate, god) pair.

**Tech Stack:** Godot 4.7.2, GDScript. Tests `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check(cond, msg)`), registered in `tests/run_all.gd`. Focused run: `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe; $G --headless --path . -s res://tests/run_part.gd -- --only=<stem>`. After any new `class_name` or in a fresh worktree: `timeout 900 $G --headless --editor --path . --import`.

**Spec:** `docs/superpowers/specs/2026-12-05-kak-wish-rework-design.md` (binding; § numbers below are its). Open questions WR-Q1..WR-Q14 are answered by the user before Task WR-4 starts; until then each task builds the spec's recommendation.

## Global Constraints

- R1-R8 of spec §2 bind every task. Above all: no wish checks a power key, cast count or god type to grant or fail; how-lines and tags use verbs only (MissionVerbs; ClarityKit has a case for each verb used).
- `WishBook.pool()` keeps its 18 entries in today's order; every rewritten wish keeps its `choose()` call for call (same people, same RNG draws). `trait_pool()`, `trait_pick()`, `draw_trait()`, `shadows` and the trait card row are untouched.
- Tier 1 candidate RNG: `MissionWishes.pick()` seeds `wish_seed ^ MissionWishes.MISSION_SALT` (new; not `WishBook.TRAIT_SALT` 0x5A17, not `TraitBook.SALT`). People and places inside `choose()`/`bind()` come from `Descent._rng`, never the crowd's RNG.
- Director accessors added for wishes are read-only getters: no flag, no state, no new branch in `step()`. Any change to a director's behaviour for a wish is out of scope (spec WR-Q4, WR-Q7).
- Reference rows: every single-star, Capital, Hunt and non-`--board` row stays exact in every task. Aldermere Tier 1 `--board` rows are expected to move from WR-2 on and are re-recorded only in their mission's task (WR-5..WR-9), once. Tier 2-5 `--board` rows move only as WR-0's audit predicts (WR-2 re-records them with the audit diff as the commit's reason).
- Heavy runs only through `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh --slots=3 "wish-rework: <what>" -- <command>` (3 slots or fewer per task). No full suite per task: focused suites, the touched refs, the touched gate. Full suite, all refs, FLOW alone and the bench are landing work (`tools/dev/land.sh`).
- Never touch `kak_save.cfg`; windowed runs use `user://test_*`. Never a bare `git stash`. Never push. Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Code comments and docs in plain prose, as `src/game/descend/`. Every `Ruling:` line made while building goes into `docs/KAK_Wish_Rework_Rulings.md` (created in WR-1).

## Review Focus

1. **Two-phase hearing** (spec §5.2): wishers reserved before the director's setup; `bind()` after it never moves, holds or reserves the director's people; a failed `bind()` falls back with a plate note and never takes a person the director appointed. Tests `_bind_order`, `_bind_fallback` (WR-4).
2. **Ledger and close** (spec §6.3): a source id pays once across a re-check, a restart, a retry from the results; held keep wishes become granted only on an ascent; caught after the win loses held and granted alike. Tests `_ledger_once`, `_close_ascent`, `_close_caught`, `_save_guard` (WR-3).
3. **Unchanged draws** for Tier 2-5 and trait nights: same seed, same heard list, except where WR-0's audit says. Test `_pool_order` (WR-1), audit diff (WR-2).
4. **Freed bodies**: wishes that hold the director's people (collectors who leave town, a watchman who is killed, an escaped friend) read through `MissionDirector._alive()` and instance ids, as `MercyWish` does.
5. **No free wish at the draw** (R5) and **no keep pair** (R7): `_nothing_free` and `_pairs` tests in each mission task and in WR-4.

## Numbers to tune (first guesses; the play test judges)

| Number | Where | First guess |
|---|---|---|
| Rewards (believers before the multiplier) | each candidate's def | deed 15, keep 10 (spec §8) |
| OUT_HOLD (outside the walls before the runner escapes him) | MercyWish | 1.0 s |
| HOME_REACH (father at his door) | WatchmanWish | 1.0 |
| QUARTER_R (quiet streets ring) | KeepQuarterWish | 4.0 |
| POOR_R (poor house from a granary door) | KeepPlaceWish `poor_house` | 6.0 |
| FOLLOW_GAP / FOLLOW_OUT (the Lamb's friend) | MercyWish `follow` | 1.0 / 3.0 |
| SEE (a wonder for neighbours and the priest) | NeighboursWish | 4.0 (SignWish.REACH) |
| Shared Devotion's believers | CandidateWish `count` | 5 |
| Re-aim period for wish-led walkers | runners | 0.5 s |

---

### Task WR-0: Audit of heard wishes (baseline, before any change)

**Files:**
- Modify: `tools/dev/behaviour_check.gd` (a `--wishes-only` flag: build the night, print the BEHAVIOUR board line, quit before the first step)
- Create: `tools/dev/wish_audit.sh` (for every `--board` row of `tools/dev/refs/*.tsv`, run its args plus `--wishes-only`; write `name<TAB>tier<TAB>wishes` to a TSV)
- Create: `tools/dev/refs/wish_audit_base.tsv` (the output on this branch's tip, committed)

- [ ] `--wishes-only` prints exactly today's `BEHAVIOUR board tier=%d wishes=%s` line and exits 0; on a row with no Descent it prints `wishes=` empty.
- [ ] `wish_audit.sh [--out=<file>] [--only=<regex>]` reads the TSVs (skip `#` lines), keeps rows whose how contains `--board`, runs them (sharded, `--slots` like refs_check), sorts by name.
- [ ] Commit the base TSV. Check: the script's own `--only='warning_b_play_1'` prints the same wishes as a full `behaviour_check` run of that row.

**Refs/gates:** none move (a flag nobody else passes). Run: `bash tools/dev/refs_check.sh --only='warning_b_play_1|digest'`.

---

### Task WR-1: Eight types on every wish (no behaviour change)

**Files:**
- Modify: `src/game/descend/wish_def.gd` (drop `kind`; `make(p_id, p_text, p_category: StringName, p_reward, p_runner, ...)`; `category` required for every def; docs)
- Modify: `src/game/descend/wish_book.gd` (retag the 18 per spec §3.2; trait defs pass their category through `make()`; `for_trait()` no longer sets category)
- Modify: every test that reads `.kind` (`tests/test_wishes.gd`, `test_wish_kinds.gd`, `test_tier1_wishes.gd`, `test_tier2..5_wishes.gd`, trait tests where needed)
- Create: `tests/test_wish_types.gd`; `docs/KAK_Wish_Rework_Rulings.md`

**Interface:** `WishDef.category: StringName` (one of `CATEGORIES`, never empty). `WishDef.type_name() -> String` ("Salvation", ...) for the screens.

**Tests (`test_wish_types.gd`):**
- [ ] `_every_def_typed`: all 18 ordinary and 18 trait defs have a category in `CATEGORIES`; the table of spec §3.2 and §3.3 exactly (id -> category).
- [ ] `_pool_order`: `pool()` ids in today's order; `pool_for(t)` ids for t = 1..5 equal to a recorded list (copy today's before editing).
- [ ] `_type_names`: `type_name()` for each of the eight.
- [ ] Existing suites pass with `.kind` asserts turned into `.category` asserts.

**Checks:** focused suites `test_wish_types|test_wishes|test_wish_kinds|test_tier1_wishes|test_tier2_wishes|test_tier3_wishes|test_tier4_wishes|test_tier5_wishes|test_trait_wishes`. Refs: `refs_check.sh --only='digest|warning_b_play_1|civ_traits_.*_1$'` exact (no behaviour moved).

---

### Task WR-2: Outcome only: drop `needs`, rewrite four wishes

**Files:**
- Modify: `src/game/descend/wish_def.gd` (remove `needs`; `with_how(p_how)` takes one argument; add `routes: Array[PackedStringArray]`, empty by default)
- Modify: `src/game/descend/wish_book.gd` (remove `grantable()` and its use in `take()`; new texts and how-lines for brother, family_out, neighbours, priest per spec §4; add `routable(d, powers) -> bool`: `routes` empty, or `powers` empty, or one set inside `powers`; `take()` skips a def that is not routable, exactly where it skipped by `needs`)
- Modify: `src/game/descend/mercy_wish.gd` (out = escaped, or outside the walls `Walls.outside()` for OUT_HOLD then `Crowd.escape()`; a frightened target is aimed at the nearest of `exits()` every 0.5 s while frightened; a whispered target at a gate escapes as today; count 1 and 3 alike)
- Modify: `src/game/descend/neighbours_wish.gd` (believe on a cast within SEE of the neighbour out of doors, he unhurt after the cast's delay; `NEAR` and the walk test go; `choose()` untouched)
- Modify: `tests/test_wish_kinds.gd` (`_hows`, `_mercy`), `tests/test_tier1_wishes.gd` (`_neighbours`, `_routes`), `tests/test_tier5_wishes.gd` (the priest)
- Modify: `tools/dev/refs/*.tsv` (the Tier 2-5 movers only)

**Interfaces:** `WishBook.routable(d: WishDef, powers: PackedStringArray) -> bool`. `MercyWish.frightened(p) -> bool` (PANIC, FLEE, or SHELTER started by a fright: reuse `FrightWish`'s mind list).

**Tests:**
- [ ] `_no_needs`: no def has a power key anywhere in `how`, `text` or `params` values; `WishDef` has no `needs` property (`"needs" in d` false).
- [ ] `_brother_scared_out`: a stepped world; set the brother PANIC near the Side Gate; he is aimed at a gate and escapes; granted. A brother lifted (set down) outside the walls is out after OUT_HOLD; granted. A whispered brother at a gate: granted (old path). Killed first: failed.
- [ ] `_family_out`: three members, two out and one dead: failed; three out: granted, count text "3 / 3".
- [ ] `_neighbours_wonder`: a cast 3.0 from a neighbour out of doors makes him a believer; a cast that kills him fails the wish; indoors he sees nothing; three seen: granted.
- [ ] `_priest_wonder`: the same, count 1, the same priest chosen as before (pin the chosen person on seed 3 against a value recorded before the edit).
- [ ] `_same_choose`: for brother, family_out, neighbours, priest, on seeds 1-5, `choose()` picks the same instance ids as the pre-edit code (record the ids in the test before editing).

**Checks:** focused suites as WR-1 plus `test_wish_kinds|test_tier5_wishes`. Then `bash tools/dev/wish_audit.sh --out=/tmp/wa.tsv`; diff against `wish_audit_base.tsv`: list every Tier 2-5 row whose wishes changed or include brother/family_out/neighbours/priest. Re-record exactly those rows (`refs_record.sh --only=<list>`), with the diff in the commit body. All other Tier 2-5 `--board` rows: `refs_check.sh --only=<their regex>` exact. Tier 1 board rows: not checked (expected to move; WR-5..9).

---

### Task WR-3: Lifecycle, held, ledger, close (data and logic; no drawing)

**Files:**
- Modify: `src/game/descend/wish.gd` (`held() -> bool` virtual, false; `state_name(s, held)` returns "open", "held", "granted", "failed"; `source_id() -> String`)
- Modify: `src/game/descend/wish_def.gd` (`keep: bool`, `at_win: bool`, `title: String`, `mission_id: String`; `label()` prefers `title`)
- Modify: `src/game/descend/descent.gd` (`ledger: Dictionary` source id -> {state, reward}; written in `step()` on DONE/FAILED and in `close()`; `close(rules)` once: on `rules.ascended` every PENDING keep wish whose `held()` is true becomes DONE and is `grant()`ed; `earned()` and `report()` read the ledger; report rows gain `"type"` and `"state"` values "granted"/"held"/"failed"/"unanswered" plus `"lost"` as today)
- Modify: `src/game/mission.gd` (call `_descent.close(_rules)` once where the night ends, before the report is built; verify the one place both ascend and caught pass through)
- Modify: `src/game/god/descend_state.gd` (or wherever the descend save lives: verify) (`banked_wishes: PackedStringArray`, last 64; saved and loaded)
- Modify: `src/game/god/god_night.gd` and the board's banking path (bank only source ids not in `banked_wishes`; append them)
- Modify: `src/game/ui/results_screen.gd` `descend_rows()` (data only: "unanswered" in place of "open"; held never reaches results because `close()` runs first)
- Create: `tests/test_wish_lifecycle.gd`

**Interfaces:** `Descent.close(rules: Rules) -> void` (idempotent). `Descent.held_count() -> int`. `Wish.source_id()` = `"%d:%s:%s" % [descent.wish_seed, mission id, def.id]` (the Descent passes its seed and mission id at `hear()`).

**Tests (`test_wish_lifecycle.gd`):**
- [ ] `_ledger_once`: a DONE wish re-checked and re-stepped adds one ledger entry; `earned()` counts it once.
- [ ] `_close_ascent`: a stub keep wish held at the ascent becomes granted and pays; one not held stays unanswered and pays nothing.
- [ ] `_close_caught`: caught after the win: held and granted both report `lost`, `kept` 0, `lost_text` as today.
- [ ] `_unanswered`: a deed still PENDING at the end reports "unanswered".
- [ ] `_save_guard`: banking the same source id twice through `DescendState` adds believers and DP once.
- [ ] `_restart_same_ids`: an R restart hears the same source ids; night + 1 hears new ones.
- [ ] Existing `test_wishes._descent` and the results tests pass (update "open" to "unanswered" where they read results rows).

**Checks:** focused `test_wish_lifecycle|test_wishes|test_results*|test_god_night*` (find the exact stems with `ls tests | grep -i -E "result|god_night|descend"`). Refs: none move (no old wish is a keep wish; `close()` changes no deed). `refs_check.sh --only='digest|procession_play_1|civ_traits_.*_2$'`.

---

### Task WR-4: The Tier 1 mission-wish framework and shared runners

**Files:**
- Create: `src/game/descend/mission_wish.gd` (`class_name MissionWish extends Wish`: `bind(director: MissionDirector) -> bool` virtual returning true; `bound: bool`)
- Create: `src/game/descend/mission_wishes.gd` (`class_name MissionWishes`: `MISSION_SALT`, `FAMILIES := ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers"]`, `pool(mission_id) -> Array[WishDef]` (empty lists now; each mission task fills its own `match` branch in its own block), `has(mission_id) -> bool`, `pick(mission_id, seed, powers) -> Array[WishDef]`, `compatible(a, b) -> bool`)
- Create: `src/game/descend/at_win_wish.gd` (`AtWinWish`: params `rule` in `no_toll`, `unseen`, `no_pursuer`; connects `rules.main_won` on its first `step()`; each `rule` is a static check in this file. `no_toll` reads `rules.lantern.tolled` (a null lantern never tolls) and fails at once on a toll; `unseen` reuses UnseenObjective's test, moved into a shared static helper; `no_pursuer` calls the director's `pursuing()` and `seized()` (added in WR-8; until then the rule is untested))
- Create: `src/game/descend/keep_place_wish.gd` (`KeepPlaceWish`: `place` param; `bind()` resolves the building per spec §8 and §11; `held()` = not harmed; fails on first harm), `keep_quarter_wish.gd` (`KeepQuarterWish`: centre from `bind()`, QUARTER_R; listens to `enemy_killed` for lay deaths inside the ring), `keep_alive_wish.gd` (`KeepAliveWish`: group from `bind()`, by instance id, escaped/outside the walls counts alive; `after_win` param)
- Modify: `src/game/descend/wish.gd` (`static func harmed(env: EnvironmentField, crowd: Crowd, s: Structure, blighted: Dictionary) -> bool`: destroyed, `hp < max_hp`, burning (ScaffoldWish's test), or in `blighted`)
- Modify: `src/game/descend/descent.gd` (in `hear()`: Tier 1 and `MissionWishes.has(def.id)` -> `MissionWishes.pick()` then `choose()` each, reserving as today; in `attach()`, once, after the director's setup: `bind()` each MissionWish, falling back down the shuffled compatible list with a FALLBACK_NOTE; `forced_mission_wishes: Array[WishDef]` for tests and `--wishes=`)
- Modify: `src/game/descend/wish_book.gd` (the ten Tier 1 ordinary defs get `min_tier` 2, unless WR-Q1 is answered "keep for the Hunt": then `pool_for(tier, mission_id)` gives the ten only to non-family Tier 1 nights; build what the user answered)
- Modify: `src/game/mission.gd` (`forced_mission_wishes` passed to the Descent like `forced_trait_wishes`)
- Modify: `tools/dev/behaviour_check.gd` (`--wishes=<id>[,<id>]` forces the Tier 1 night's wishes; `--wish-route` sets `ctx.wish_route = true` for the scripted players; `--ascend-after=<s>`: after the main win keep stepping up to s seconds or until no deed wish is open, then ascend (`rules.ascend()` or the path the ASCEND plate uses: verify) and `close()`; with `--wishes=` the result line ends with ` wishes=<id>:<state>,...`. Without these flags nothing in the output changes)
- Create: `tools/dev/wish_gate.sh` (`--only=<mission>`, `--wish=<id>`, `--god=<type>`, `--seeds=1,2,3`: for each candidate and each god type in its claimed routes, run `--scenario=<m> --case=play --board --god=<type>:1 --wishes=<id> --wish-route --ascend-after=60`; pass = main won and wish granted on every seed; prints a table like god_gate)
- Create: `tests/test_mission_wishes.gd`

**Interfaces:**
- `MissionWishes.pick(mission_id: String, seed: int, powers: PackedStringArray) -> Array[WishDef]` (spec §5.3).
- `MissionWishes.compatible(a: WishDef, b: WishDef) -> bool`: different `category`, not both `keep`, neither lists the other in `shadows`.
- `MissionWish.bind(director: MissionDirector) -> bool`.
- Scripted players read `ctx.wish_route` and `ctx.mission.descent().wishes` to pursue a forced wish (each mission task adds its steps).

**Tests (`test_mission_wishes.gd`, with stub defs registered through a test-only `MissionWishes.register_for_test()` or the forced list):**
- [ ] `_pick_stable`: same seed and powers give the same two; night + 1 gives a fresh pick; the card call and the night's call agree.
- [ ] `_pairs`: over 200 seeds, no pair shares a type or is two keep wishes.
- [ ] `_routes_filter`: a def with routes `[["blight"]]` is never picked for powers `["smite","ember"]`, always eligible for `["doom","blight"]` and for empty powers.
- [ ] `_bind_order`: the stub's `choose()` runs before the director's setup (its wisher is in `director.reserved` before setup), `bind()` after (it sees the director's appointed people).
- [ ] `_bind_fallback`: a stub whose `bind()` fails is replaced by the next compatible def; the plate note is set; the replacement's wisher is no director person.
- [ ] `_tier1_no_ordinary`: a Tier 1 family night hears nothing from `pool()`; a Tier 2 night hears exactly what it did (pinned ids, seeds 1-3).
- [ ] `_keep_place`, `_keep_quarter`, `_keep_alive`, `_at_win`: each shared runner in a stepped world: held while safe; failed on damage, fire, blight, a lay death in the ring, a group death; an outside-the-walls member counts alive; at-win granted or failed at `main_won`, failed early on its break (a toll).

**Checks:** focused `test_mission_wishes|test_wishes|test_wish_lifecycle|test_trait_wishes`. Refs: the Tier 2-5 and trait sets exact (`refs_check.sh --only='civ_traits_|routes_t[2-5]|procession_|flame_toll|miras_toll'` through heavy.sh, 3 slots). Tier 1 board rows not checked (they hear nothing until WR-5..9). `god_gate.sh --only=warning` quick sanity on one god (Tier 1 nights with no wishes must still win).

---

### Task WR-4b: Land the groundwork on staging (controller; user decision 2026-12-05)

- [ ] After WR-0..WR-4 pass (and the trait-wishes branch is on feat/staging), rebase or merge onto origin/feat/staging, run
  the focused suites and the touched refs, then land with `kak-tools/stage.sh "wish-rework: groundwork (types, outcome-only,
  ledger, Tier 1 framework)"`. Tier 1 nights must still hear their old wishes at this point (no mission's five is switched on
  until its WR-5..9 task), so no Tier 1 row moves here. Other sessions (Tier 2 plan 2, trait wishes) then build on the types.

---

### Tasks WR-5 to WR-9: one per Tier 1 mission (parallel worktrees off WR-4's tip)

Each mission task has the same shape. They touch disjoint files except one `match` branch each in `mission_wishes.gd` (each in its own block, marked `# --- <mission> ---`, so merges are clean) and their own policy file.

Common steps for each:
- [ ] Add the director's read-only accessors (spec §9) with a short test each.
- [ ] Add the mission's runner(s) and the five defs (title, text, how-line, category, reward, keep/at_win, tags' words, `routes` as the spec's Y/S cells claim, `shadows` where the spec says "never paired").
- [ ] Unit tests in `tests/test_wishes_<mission>.gd`: for each candidate, its grant path(s) forced in a stepped Aldermere board world, each fail case, R5 (nothing free at the draw, e.g. a collector already removed is not chosen), its held/close behaviour if keep, its tag words and edge arrows, and that `bind()` picks the same target for the same seed.
- [ ] Wish steps in the mission's scripted players (`tools/dev/routes/god_t1/<m>.gd`): when `ctx.wish_route` is set and a forced wish is heard, the god's policy pursues it (target the marked man first, spare the guarded building, avoid kills of the protected group, ...). With `wish_route` off the policy is byte-for-byte as today.
- [ ] `wish_gate.sh --only=<mission>` on seeds 1-3 for every (candidate, god) pair the spec marks Y or S, and a try for every "?" pair. A "?" that wins 3/3 joins `routes`; a Y/S that fails is reported to the controller (do not tune the mission; fix the policy first, kak-milestone "common mistakes").
- [ ] Re-record the mission's Aldermere Tier 1 `--board` rows (its `god_t1_<m>.tsv` board rows; for the Warning also `routes_t1.tsv` `warning_b_play_*` and `lantern_herald.tsv` `starfall_toll_*`). Commit body: "new Tier 1 wishes reserve other people" plus the heard pairs per row (from `--wishes-only`).
- [ ] `god_gate.sh --only=<mission>`: 6/6, none lost 3/3, idle as before (the Tier 1 gate's rules). Wishes are heard but not pursued in the gate.
- [ ] Add the mission's rows to `tools/dev/refs/wishes_t1.tsv` (one per candidate: its first proven god, seed 1, `--wishes=<id> --wish-route --ascend-after=60`).
- [ ] Rulings and the proven `routes` table into `docs/KAK_Wish_Rework_Rulings.md` under the mission's heading.

#### Task WR-5: The Warning
**Files:** `src/game/mission/starfall_director.gd` (accessors `watchman(i)`, `at_post(i)`, `star_stopped(i)`, `carrying(p)`, `released(p)`, `post_of(i)`; verify each reads existing WarningDirector state), `src/game/descend/watchman_wish.gd` (modes `home`, `at_post`), defs W1-W5 in `mission_wishes.gd`, `tests/test_wishes_warning.gd`, `tools/dev/routes/god_t1/warning.gd`.
**Specific tests:** `_father_dreams_home` (a confused watchman at his post walks home, granted at HOME_REACH), `_father_relay_pause` (he becomes a relay carrier: the runner lets go until his warning is dead again), `_father_lifted` (set down outside the walls, he walks home through a gate; W1 keeps his warning dead), `_eye_sets_off` (failed the frame he sets off), `_omen_toll` (fails on the toll, granted at the win otherwise), `_temple_struck` (a blow on the Temple fails Sacred Mercy), `_quiet_streets` (a lay death inside QUARTER_R fails it; the watchman's own death does not).
**Policy steps:** Veil blights the FATHER at his post; Passage lifts him out; Dominion confuses him at his post; Ruin, Death, Decree try the keeper route (let him hand it on, then stop the keeper unseen before the toll). Eyes of the Crown: the marked watchman first. Peaceful Streets: Ruin aims its blow on the watchman, not a doorway; Decree checks no lay townsman is in the cell.

#### Task WR-6: The King's Tribute
**Files:** `src/game/mission/tribute_director.gd` (accessors `collected(s)`, `due(s)`, `harmed_lost(s)`, `removed_alive(q)`, `secured_by(q)`), `src/game/descend/debtor_wish.gd`, `collector_wish.gd`, defs T1-T5 (T5 on `KeepAliveWish` after win), `tests/test_wishes_tribute.gd`, `tools/dev/routes/god_t1/tax.gd`.
**Specific tests:** `_poor_shut` (a confused knock at the POOR MAN's door: held), `_poor_handed_over` (his collector dies, the door passes to another: still open, not held), `_poor_burned` (fails), `_corrupt_sick` / `_corrupt_out` (granted) / `_corrupt_killed` (failed), `_authority_empty` (reaches the Treasury empty-handed: granted), `_bloodless_out_alive` (a collector lifted out counts alive), `_merchant_target` (spec §11.2's pick on Aldermere: pin the house).
**Policy steps:** Dominion knocks the POOR MAN's door with a confusion; Veil blights the CORRUPT COLLECTOR; the marked collector first for Broken Authority; Bloodless: Passage and Dominion as their gate route, Veil, Ruin and Decree try coin-denial without a collector death.

#### Task WR-7: The Broken Harvest
**Files:** `src/game/mission/harvest_board_director.gd` (accessors `granaries()`, `secured()`, `attainable()`), `src/game/descend/reserve_wish.gd`, the mill-and-miller variant (a `mill` param on `GoneWish`, or a small `RivalWish extends GoneWish`: choose the smaller), defs H1-H5, `tests/test_wishes_harvest.gd`, `tools/dev/routes/god_t1/harvest.gd`.
**Specific tests:** `_poor_house_pick` (spec §11.3 on every RICH_CHOICES layout), `_miller_gone` and `_mill_struck` (granted either way), `_farmer_rot` (Blight on the farmer's granary fails it), `_starve_secured` (fails on the first secure), `_starve_empty` (granted early at attainable 0), `_famine_alarm` (fails at Local Emergency before the win).
**Policy steps:** every god spares the FARMER'S GRANARY and works the other two; the miller (or the mill) once the main is safe; Crown Shall Starve: stop every granary before its first load arrives.

#### Task WR-8: The Lost Lamb
**Files:** `src/game/mission/lamb_board_director.gd` (accessors `acolyte()`, `hide_spot()`, `hunters()`, `pursuing()`, `seized()`; test that no watcher seizes a non-charge), `MercyWish` `follow` mode (the friend), defs L1-L5, `tests/test_wishes_lamb.gd`, `tools/dev/routes/god_t1/lamb.gd`.
**Specific tests:** `_friend_follows` (stays within reach while the acolyte walks; hides when he hides), `_friend_lifted` (one lift takes both out: granted at the win), `_friend_left` (the acolyte out, the friend 10 away: he walks on to that way and escapes), `_merciful_out` (a warden lifted out counts alive; a patrol killed fails), `_no_pursuer` (granted when the investigator is held at the moment of leaving; failed when he pursues), `_silent` (fails on the toll), `_friend_not_seized`.
**Policy steps:** Passage lifts acolyte and friend together; Merciful God: Passage, Dominion, then Veil (Blight home sick) and Decree (seal) try kill-free; Silent Departure: the killing gods try unseen kills only.

#### Task WR-9: First Prayers
**Files:** `src/game/mission/prayers_board_director.gd` (accessors `believed(p)`, `report_started()`, `shrine()`, and the sign helper's report of who one wonder answered: a signal `signed(people: Array, at: Vector2)` emitted where the helper already marks a doubter answered; emitting a signal moves nobody), `src/game/descend/candidate_wish.gd` (modes `one`, `group`, `count`), defs P1-P5, `tests/test_wishes_prayers.gd`, `tools/dev/routes/god_t1/prayers_board.gd`.
**Specific tests:** `_afraid_marked` (the marked one, not the other, grants), `_lost_doubter_pick` (the farthest doubter on each QUARTERS choice), `_proof_group` (one cast answering two doubters grants; two casts answering one each do not), `_proof_impossible` (failed when fewer than two unsigned doubters remain), `_shared_two_doubters` (not heard on a two-doubter night: `bind()` fails, fallback), `_hidden_report` (a report start fails it).
**Policy steps:** free the marked AFRAID first; a single wonder placed between both doubters for Divine Proof; the farthest doubter first for The Abandoned Soul; Shared Devotion: both afraid before 60/90 s, then the third doubter.

---

### Task WR-10: What the player sees (after WR-4; may run beside WR-5..9)

**Files:**
- Modify: `src/game/ui/mission_board.gd` (Tier 1 card wish row from `MissionWishes.pick()` with the card's powers; "Wishes: Title (Type) · Title (Type)", Wish blue, wrapped like the trait wish row; cached per night like `_wish_cache`)
- Modify: `src/game/ui/hud.gd` (prayers plate rows "Title (Type): text" or "Text (Type)", how-line dim; HELD row mark (hollow tick) and the summary "Wishes: K granted, H held of N"; `wish_rows()` states include "held")
- Modify: `src/game/descend/descent.gd` (banner A WISH IS HELD once when a keep wish first turns held after being open)
- Modify: `src/game/ui/results_screen.gd` (type on each row; "Unanswered" note for unanswered; user decision 2026-12-05: every failed or unanswered wish shows one plain reason line, like the mission why-not banners: "The Temple burned", "Your father did not get home", "No wonder was seen". Each Wish gives it through `why_not() -> String`)
- Modify: `tools/dev/trait_wishes_shots.gd` or create `tools/dev/wish_rework_shots.gd` (a Tier 1 card, a Tier 1 prayers plate, the HUD with a held wish, the results with every state; 1920x1080 and 1280x720)
- Create: `tests/test_wish_rework_ui.gd`

**Tests:** `_card_row` (Tier 1 card shows the pick, Tier 2 card unchanged, Tier 3+ trait row unchanged), `_card_equals_night`, `_plate_lines` (title, type, how; no power name in any line: check against every `PowerBook` key and name), `_held_mark`, `_summary_text`, `_results_states` (granted, held->granted, failed, unanswered, lost), `_fits` (the card block stays inside its rows at 1280x720).
**Checks:** focused `test_wish_rework_ui|test_trait_wishes_ui|test_hud*|test_results*`; captures by the shots tool (look at them; memory "verify with real screen captures"). Refs: none move (drawing only; the banner moves nobody).

---

### Task WR-11: Proof, audit, landing prep (controller)

- [ ] Merge WR-5..WR-10 into `feat/wish-rework` (check-before-every-merge: trial merge with a throwaway commit, API clashes in `mission_wishes.gd`, `behaviour_check.gd`, `descent.gd`).
- [ ] `wish_gate.sh` for all five missions, seeds 1-3, on GitHub (user decision 2026-12-05): add a `run_wish_gates` workflow_dispatch input to `.github/workflows/kak-checks.yml` that shards wish_gate.sh like the mission gate jobs; run it on ci/<branch> via `kak-tools/ci.sh`. Locally only a single (wish, god) pair while debugging. Every (candidate, god) pair listed in `routes` wins 3/3. Write the final `routes` table and every unproven or failed pair into the rulings doc and the report to the user (spec §8.6, WR-Q4/Q7/Q12).
- [ ] Test, for each mission and each of the six starter loadouts, that `pick()` gives two wishes on seeds 1-50 (no starter night hears fewer than two).
- [ ] `wish_audit.sh` again: Tier 2-5 diff equals WR-2's (nothing new moved); Tier 1 rows list their pairs.
- [ ] `trait_wish_audit.gd` on Aldermere: its TSV equal to the trait-wishes branch's (types do not touch the trait draw).
- [ ] `god_gate.sh` for the five Tier 1 missions: 6/6 each.
- [ ] Full suite + all refs on GitHub: `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/ci.sh --seat=<seat> --wait`; then land with `kak-tools/stage.sh` on feat/staging (the promote runs FLOW + rendered rows). Never push Develop-Main.
- [ ] A "Play - Wish Rework.bat" in `Desktop\KAK Test Builds` (memory test-bat-files), opening a Tier 1 board night with `--wishes=` choices the user names.
- [ ] Rulings doc complete; the open questions the user has not answered listed at its end.
