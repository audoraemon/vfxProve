# Shared Wish Pool Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to
> implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax. Process: `.claude/skills/kak-milestone/SKILL.md` (sonnet
> implementers, no full code here, touched refs per task, everything at landing).

**Goal:** One wish pool for every board night, Tier 1 to 5 (the 18 ordinary wishes plus the Tier 1 candidates, 41 after two merges),
drawn by the night's tier, tags, powers and what the mission and town can give; each wish proven with every god on one home mission.

**Architecture:** A new static `WishPool` owns the merged list, the aliases, the caps table and the draw (`ranked()` + `pick()`, salted
`wish_seed ^ 0x7A31`). `WishDef` gains `requires` and `home`. `Descent` loses its Tier 1 special case: every night picks from the ranked
list, `choose()`s with fallbacks, and binds `MissionWish`es at `attach()` (today's Tier 1 path). Three runners gain a general mode
(`house`, focus-centred quarter, `soldiers`), directors a read-only `wish_focus()`. The board card runs the same `ranked()` + `pick()`.
A probe flag measures the clash tags; a generic pursuit module lets the god policies prove every wish.

**Tech Stack:** Godot 4.7.2, GDScript. Tests `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check(cond, msg)`),
registered in `tests/run_all.gd`. Focused run: `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe; $G --headless --path . -s
res://tests/run_part.gd -- --only=<stem>`. After a new `class_name` or in a fresh worktree: `timeout 900 $G --headless --editor --path .
--import`.

**Spec:** `docs/superpowers/specs/2026-12-07-kak-shared-wish-pool-design.md` (binding; § numbers below are its). Q1-Q7 (§11): each task
builds the recommended answer until the user says otherwise.

## Global Constraints

- `.superpowers/sdd/wish-pool/global-constraints.md` binds every task. Headless only. Never touch `kak_save.cfg`, never a bare `git stash`,
  never push, never stop a process you did not start, never edit `C:/BURIN_NITRO/Godot/GIT/kak-tools/`.
- Heavy runs only through `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh --slots=3 "wish-pool: <what>" -- <command>` (flags before the
  label; seat `wish-pool` is held). No `run_suite_parallel.sh 8` per task: focused suites and the touched refs. Full suite, all refs,
  FLOW alone and the bench run at landing (`tools/dev/land.sh`, GitHub via `kak-tools/ci.sh`).
- Wish ids never change. `WishBook.pool()` keeps its 18 in today's order. Trait wishes (`trait_pool()`, `trait_pick()`, `draw_trait()`,
  their slot from Tier 3, their card row) are untouched except the one shadow in SP-1.
- RNG: the ranking RNG is `wish_seed ^ WishPool.POOL_SALT` (0x7A31) and nothing else uses it; `choose()`/`bind()` draw from
  `Descent._rng` (seeded `wish_seed`); never the crowd's RNG. `Descent.seed_for()` unchanged.
- Director accessors added for wishes (`wish_focus()`) are read-only: no flag, no state, no new branch in `step()`.
- R1-R8 of the Wish Rework spec still bind (outcome only, verbs only in how-lines, nothing free at the draw, compatible picks).
- Reference rows: non-`--board` rows stay exact in every task. `--board` rows are expected to move from SP-1 on (the Lamb's and the
  Harvest's) and SP-3 on (all), and are re-recorded once, in SP-9. Until then a task's ref check is the non-board rows it touches plus the `wish_audit.sh` diff it predicts.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Every `Ruling:` made while building goes into
  `docs/KAK_Wish_Rework_Rulings.md` under a new "Shared Wish Pool" section (created in SP-1).

## Review Focus

1. **Card == night** on every tier (§9): `test_wish_pool._card_is_night` over all 25 board missions, seeds 1-20, with traits.
2. **Mission-bound stays home** (§5.2): `_bound_stays_home` -- no mission-bound wish on any other mission, any tier, seeds 1-20.
3. **No other draw moves** (§6.2): `_salts` -- traits drawn, trait wishes picked and the crowd's first draws are equal with and without
   the pool draw.
4. **Home targets unchanged** (§6.3): on the Warning, Lamb and Harvest the focus overrides give exactly today's quarter centre, shelter
   and poor house (`_focus_home`).
5. **Fallback and bind** as today on Tier 1, now on every tier: `_bind_fallback_any_tier`.

## Numbers to tune (first guesses; the play test judges)

| Number | Where | First guess |
|---|---|---|
| FOCUS_R (a widow's house from a focus point, off the Harvest and the Lamb) | KeepPlaceWish | 8.0 |
| Probe rule: rows a mission needs before a tag is written | wish_clash_audit.sh | 3 won rows, all broken |
| Gate seeds | wish_gate.sh | 1, 2, 3 |

## Parallel map

```
SP-0 (probe + audit tools) ─┐
SP-1 (WishPool data) ───────┼─> SP-3 (Descent one path + test migration) ─┬─> SP-5 (card)
SP-2 (runners + focus) ─────┘                                            ├─> SP-4 (clash tags; needs SP-0's audit run)
                                                                          └─> SP-6 (gate tooling) ─> SP-7a (pursuit dispatcher + hooks)
                                                                                                       ├─> SP-7b deeds ┐
                                                                                                       ├─> SP-7c signs ├─> SP-8 (gate runs, routes)
                                                                                                       └─> SP-7d keep  ┘        └─> SP-9 (refs) ─> SP-10 (landing prep)
```
SP-0, SP-1, SP-2 run in parallel (separate files; SP-1 and SP-2 meet only in `mission_wishes.gd` params, which SP-1 owns -- SP-2 adds
modes and leaves the defs alone). SP-4, SP-5 and SP-6 run in parallel after SP-3. SP-7b/c/d run in parallel (one file each) after SP-7a.

---

### Task SP-0: Probe flag and clash audit (tools only)

**Files:** Modify `tools/dev/behaviour_check.gd` (`--wish-probe`). Create `tools/dev/wish_clash_audit.sh`.

- [ ] `--wish-probe`: at `Rules.main_won` (or the first frame `main_done`), print once
      `BEHAVIOUR probe toll=<0|1> alarm=<AlarmManager stage name> temple=<whole|harmed|none> soldiers_dead=<n>`; `toll` is
      `AtWinWish.broken("no_toll", rules)`, alarm is `crowd.alarms.stage`, temple via `Wish.harmed()` on the town's temple structure
      (latched from the start: listen to Blight like `MissionWish._listen_blight`), soldiers counted from `enemy_killed` with `soldier`.
      Nothing else in the output changes; no checksum reads it.
- [ ] `wish_clash_audit.sh [--only=REGEX] [--slots=N] [--out=FILE]`: every Aldermere `--board` row of `tools/dev/refs/*.tsv` (skip
      `capital_*`, skip `#`), run with `--wish-probe`, keep won runs; print per mission id: `won toll le_or_more temple_harmed soldier_dead`
      and a `suggest=<tags>` column by the §7.3 rule. Mission id from the row's scenario (the god_t1/t2 maps, behaviour_check's scenario
      table).
- [ ] Run it once through heavy.sh on this branch's tip; commit the output as `tools/dev/wish_clash_audit_base.tsv`.

**Checks:** `bash tools/dev/refs_check.sh --only='^(digest|warning_b_play_1)'` stays OK (the flag is off there). Focused: none (tool only).

### Task SP-1: `WishPool` and the merged data (no draw change yet)

**Files:** Create `src/game/descend/wish_pool.gd`, `tests/test_wish_pool.gd` (data half). Modify `wish_def.gd`, `mission_wishes.gd`,
`wish_book.gd` (one shadow, the requires of the 18), `docs/KAK_Wish_Rework_Rulings.md`.

Interfaces (spec §4):
- `WishDef`: `var requires := PackedStringArray()`, `var home := ""`, `func general() -> bool`, chainers `needs_caps(p: PackedStringArray)`
  and `homed(p: String)` (names free; keep `make()`'s signature).
- `WishPool`: `const POOL_SALT := 0x7A31`, `const ALIASES := {"lamb_silent": "unheard_omen", "bread_for_the_poor": "lamb_shelter"}`,
  `const MISSION_CAPS` (§5.2), `const MISSION_CAP_WORDS` (the mission caps, so `general()` can tell them from town caps),
  `static func all() -> Array[WishDef]`, `find(id)`, `caps(mission_id, def: MissionDef, city: CityDef) -> PackedStringArray`,
  `eligible(d, tier, tags, powers, caps, skip) -> bool`, `ranked(seed, tier, tags, powers, caps, skip) -> Array[WishDef]`,
  `pick(ranked, count) -> Array[WishDef]`, `compatible(a, b) -> bool`, `register_for_test(mission_id, defs)`, `clear_test()`,
  `static func for_mission(mission_id) -> Array[WishDef]` (the test override if one, else `all()`).

- [ ] Data exactly as spec §3.2: requires, homes, the six generals' new text / how / title / absent, `lamb_shelter` params
      `{"place": "house", "label": "WIDOW'S HOUSE"}`, `peaceful_streets` unchanged params, `lamb_merciful` `{"group": "soldiers", ...}`,
      `unheard_omen` and `sacred_mercy` texts. `lamb_silent` and `bread_for_the_poor` leave their families' lists (aliases only).
- [ ] Shadows: `sergeant` <-> `lamb_merciful`; `curfew_captain` (trait) lists `lamb_merciful` (Ruling: the only trait data touched).
      `unseen_famine` <-> `crown_shall_starve` kept.
- [ ] `WishBook.pool_for()`: drop the family early return. `MissionWishes`: `pool(mission)` = that family's remaining defs (warning 5,
      tax 5, harvest 4, lamb 4, prayers 5); `find()`, `compatible()`, `register_for_test()`, `clear_test()` forward to `WishPool`; keep
      `ENABLED`/`has()`/`pick()`/`ranked()` for now (SP-3 removes them with their callers).
- [ ] Town caps (§5.1): one function per cap reading `CityDef` and the mission def; a cap no read can decide is left out (Ruling).
- [ ] `test_wish_pool.gd` (data half): 41 ids, 24 general / 17 bound, every type present, ids unique, `find()` on both aliases, the
      table's type/reward/runner/requires/clashes/min_tier/home per row (one table literal in the test), every home is a board mission of
      tier 1 or 2, `MISSION_CAPS` keys are Tier 1 ids, each declared cap's director accessors exist (`has_method` on a fresh director
      instance of `TierBook.board(id).director`), the caps honesty check for town caps (build Aldermere and the Capital town once; every
      cap the city claims, the live Town gives).
- [ ] Register `test_wish_pool` in `tests/run_all.gd`.

**Checks:** focused `--only=test_wish_pool`, `test_wish_types`, `test_trait_wishes`, `test_mission_wishes`, `test_wishes_harvest`,
`test_wishes_lamb` (the last two: update the pool-size and id-list checks to four; route the two merged ids through the alias). Refs:
`bash tools/dev/refs_check.sh --only='^(digest|warning_b_play_1)'` stays OK. The Lamb's and the Harvest's `--board` rows may move here
(their family lists shrink to four and the Tier 1 pick still reads `MissionWishes.pool()` until SP-3); that is expected, not re-recorded
(SP-9), and the commit message names it.

### Task SP-2: General runner modes and the director focus

**Files:** Modify `keep_place_wish.gd`, `keep_quarter_wish.gd`, `keep_alive_wish.gd`, `at_win_wish.gd`, `mission_wish.gd`,
`src/game/mission/mission_director.gd`, `starfall_director.gd`, the Lamb and Harvest board directors. Create `tests/test_wish_general_modes.gd`.

Interfaces (spec §6.3, §6.4):
- `MissionDirector.wish_focus() -> Array[Vector2]` (default: `tags()` points then `reserved_places` centres, read-only); overrides:
  Starfall `post_of(i)` for every star; Lamb `[hide_spot()]`; Harvest board each granary's door (`KeepPlaceWish.door_of`).
- `MissionWish.bind(director, taken := [])`; every override takes and ignores `taken` unless stated.
- `KeepPlaceWish` place `house`: draw a focus point with `rng`, nearest standing dwelling within `focus_r()` (Harvest override
  POOR_R 6.0, Lamb INF, else FOCUS_R 8.0), not in `director.reserved_places`, not in `taken`, no granary; `shelter` and `poor_house` are
  read as `house` (same result on their homes -- test it).
- `KeepQuarterWish`: centre = params `at`, else a focus point drawn with `rng`; after bind `places()` returns the ring's standing
  structures.
- `KeepAliveWish` group `soldiers`: the crowd's living soldiers at bind (`_crowd`), by instance id; `_target_tags()` empty for this group.
- `AtWinWish.why_not()`: key on the night's mission (`_mission` from `heard_as`) not `def.mission_id`; lines for warning / lost_lamb /
  spoiled_harvest exactly as today; general lines per spec §6.4.

- [ ] Tests `_focus_home` (Warning: quarter centre equals today's `post_of` draw for seeds 1-5; Lamb: house equals today's shelter;
      Harvest: house equals today's poor house), `_house_avoids_taken`, `_quarter_places`, `_soldiers_group` (a soldier killed fails it,
      a soldier who leaves the walls does not), `_why_not_by_night` (the three home lines byte-equal; a Tier 3 night gets the general
      line), `_focus_readonly` (calling `wish_focus()` twice changes nothing on the director: same reserved lists, same tags).
- [ ] No def changes here (SP-1 owns `mission_wishes.gd`).

**Checks:** focused `--only=test_wish_general_modes`, `test_wishes_warning`, `test_wishes_lamb`, `test_wishes_harvest`,
`test_wishes_tribute`, `test_wishes_prayers`. Refs: `bash tools/dev/refs_check.sh --only='^(warning|lamb|harvest)_b_'` must stay OK
(the overrides give today's targets; the Lamb's `lamb_merciful` still uses `pursuers` until SP-1's data lands -- if both are merged
first, those rows move in SP-3 instead).

### Task SP-3: One draw path in the Descent; test migration

**Depends:** SP-1, SP-2 merged.
**Files:** Modify `descent.gd`, `src/game/mission.gd`, `tools/dev/behaviour_check.gd` (`--wishes` via `WishPool.find`, any tier),
`mission_wishes.gd` (remove `ENABLED`, `has()`, `pick()`, `ranked()`), `tools/dev/wish_rework_shots.gd`; the tests listed in spec §10.

- [ ] `Descent.hear()`: caps from `WishPool.caps(def.id, def, City.current())` -- the same city the card reads (`def.city`); assert they
      agree in a test. `ranked` + `pick` (count `TierBook.wishes(tier) - traits.size()`, skip = trait first picks' shadows), or the forced
      list; then today's `_hear_mission` loop generalised (choose, fallback with note). `_mission_rest` becomes the night's `_rest`.
      `hear_traits()`: the late ordinary wishes go on down `_rest` with `_next_wish()` (compatible, choose). Remove `_mission_night()`,
      `_order`'s pool shuffle and the `pool_for()` calls.
- [ ] `_bind_mission()` passes `taken` to `bind()` (§6.3); `_bind_replacement()` unchanged otherwise.
- [ ] `--wishes=<ids>` refuses an unknown id as today; aliases resolve. Works on any `--board` night.
- [ ] Migrate the tests of spec §10 (intent kept, as written there). Retired checks get a one-line comment naming this spec.
- [ ] Add to `test_wish_pool.gd`: `_bound_stays_home`, `_compatible_every_tier`, `_salts`, `_bind_fallback_any_tier`,
      `_forced_any_tier`, `_tier1_hears_general` (some Tier 1 seed among 1-20 hears a general and an old ordinary wish on each family).
- [ ] Run `wish_audit.sh` through heavy.sh; commit `tools/dev/wish_audit_pool.tsv` and a short diff summary vs
      `tools/dev/wish_audit_wr12.tsv` in the commit message (rows moved per tier).

**Checks:** focused: every test file the task touched plus `test_descend*`, `test_trait_wishes*`, `test_civ_traits`. Refs: all
non-board rows a Descent change could reach: `bash tools/dev/refs_check.sh --only='^(digest|crowd_check|global_)'` stay OK; board rows
are expected to MISMATCH (not re-recorded here). FLOW: yes, once, alone, on a quiet machine (board and shared Descent changed):
`heavy.sh --slots=1 "wish-pool: FLOW" -- <the FLOW command from land.sh>`.

### Task SP-4: Clash tags from the audit

**Depends:** SP-0's audit file, SP-1. **Parallel with** SP-5, SP-6.
**Files:** `tier_book.gd` (`MISSION_TAGS`), `wish_pool.gd` / `mission_wishes.gd` / `wish_book.gd` (the clashes of §3.2), rulings doc.

- [ ] Re-run `wish_clash_audit.sh` on the SP-3 tip (wishes now reserve people differently); apply the §7.3 rule; write the tags; record
      the corrected §7.2 table and the "two thirds" list in the rulings doc.
- [ ] `test_wish_pool._clash_table`: every mission's tags equal the rulings table; `sacred_mercy` clashes `burns_temple`;
      `lamb_merciful` `kills_soldiers`; `unheard_omen` `wakes_town`; `unseen_famine` `wakes_town` and `seen_goal`; no general wish is
      eligible on a mission that carries its clash (all 25 missions).
- [ ] Traits audit: `TraitDef.tags` do not use the new words (assert).

**Checks:** focused `test_wish_pool`, `test_civ_traits`, `test_tier5_board`. Refs: board rows only (not re-recorded here).

### Task SP-5: The board card on every tier

**Depends:** SP-3. **Parallel with** SP-4, SP-6.
**Files:** `src/game/ui/mission_board.gd`, `tests/test_wish_rework_ui.gd`, `tools/dev/wish_rework_shots.gd` (if it shoots the card).

- [ ] `pool_wish_defs(id)` (spec §9) replaces `mission_wish_defs(id)`; same exclusions; cached per night and card.
- [ ] Row: Tier 1-2 today's "Wishes: Title (Type) · ..."; Tier 3-5 one row, ordinary picks then trait picks, types dropped when the block
      would pass `TRAIT_BLOCK_ROWS` (Q2).
- [ ] Tests: `_card_is_night` (all 25 board ids x nights 0-19: the card's ids equal the night's picks before choose(); build the night
      headless with the card's powers), `_card_rows_fit` (every tier, nights 0-49, block rows <= 3), the old Tier 1 checks kept.
- [ ] One rendered card shot per tier (1, 3, 5) with `wish_rework_shots.gd`-style capture for the user (`--write-movie` not needed; a PNG),
      saved under the scratch folder named in the report, not committed.

**Checks:** focused `test_wish_rework_ui`, `test_mission_board*`. Refs: none (UI). FLOW: yes if the board's layout constants changed.

### Task SP-6: Gate tooling for homes on Tier 1 and Tier 2

**Depends:** SP-1 (homes), SP-3 (forced any tier). **Parallel with** SP-4, SP-5.
**Files:** `tools/dev/wish_claims.gd`, `tools/dev/wish_gate.sh`, `.github/scripts/kak_checks.sh` (wishgate), the workflow file that lists
the wishgate jobs (`.github/workflows/kak-checks.yml`).

- [ ] `wish_claims.gd`: for every `WishPool.all()` wish, `WISHCLAIM <home> <scenario> <tier> <id> <types...>` (types whose
      `GodTree.keys_for(type, tier)` meet a route set; all six for empty routes); `WISHPOOL <home> <n>` per home. Scenario map: warning,
      tax, harvest, lamb, prayers; omens, feud, mask, usurper, trial. A flag `--all-types` prints all six whatever the routes (SP-8's probe
      run).
- [ ] `wish_gate.sh`: reads the tier column and plays `--god=<type>:<tier>`; `--only=<home>` for any of the ten; `--all-types` passed to
      the claims. Output format unchanged otherwise (kak_checks parses it).
- [ ] `kak_checks.sh wishgate F`: accept the ten home ids; the workflow gets ten wishgate jobs (still only when started by hand with
      `run_wish_gates`).
- [ ] Dry check: `bash tools/dev/wish_gate.sh --only=warning --wish=unheard_omen --god=veil --seeds=1` and the same on `feud` with
      `--wish=child --god=ruin` both print a result line (pass or not; the pursuit comes in SP-7).

**Checks:** the two dry runs above (through heavy.sh, `--slots=2`). `bash -n` on both scripts.

### Task SP-7a: Pursuit dispatcher and hooks

**Depends:** SP-6.
**Files:** Create `tools/dev/routes/wish_pursuit.gd` (dispatcher only). Modify the five `tools/dev/routes/god_t1/*.gd` and the five Tier 2
policy files under `tools/dev/routes/` that `god_t2.gd` loads.

- [ ] `WishPursuit.step(bc, ctx, rules, slots) -> String` (a cast description, "" when nothing was cast): for each open wish of
      `ctx.mission.descent().wishes` whose id the policy does not handle itself, call the kind's step from a registry
      `{runner script: callable}` that SP-7b/c/d fill. `WishPursuit.avoid(ctx) -> Dictionary` returns what the policy must not harm
      (structures, people, "no alarm", "no toll"), filled by SP-7d.
- [ ] Hooks: with `ctx.wish_route` only, each policy calls `WishPursuit.step()` where it calls its own wish steps today, and consults
      `avoid()` before a cast that destroys, burns, rots or kills (one helper `WishPursuit.allowed(ctx, key, at, target) -> bool`). Off,
      no cast changes: prove it with the policy refs.
- [ ] Tier 2 policies: add `ctx.wish_route` and `ctx.mission` as the Tier 1 ones have them (behaviour_check builds ctx for both).

**Checks:** refs `bash tools/dev/refs_check.sh --only='^god_t[12]_'` -- with `--wish-route` off these rows must not move from what SP-3
left (compare against a pre-task run of the same rows, kept in the scratch folder, since the board rows are not re-recorded yet).

### Tasks SP-7b, SP-7c, SP-7d: Pursuit kinds (parallel; one file each)

**Depends:** SP-7a. Each creates one file and registers it in the dispatcher's registry (a one-line edit each; merge by hand).

- **SP-7b deeds** `tools/dev/routes/wish_pursuit_deeds.gd`: RuinWish (destroy the target: the type's destroying power, else none),
  PunishWish (kill the target; `unseen` waits until no witness in reach), RescueWish and PressedWish (kill or turn the soldier / guard;
  engage the timed tag), MercyWish (lead out: whisper / lift / scare to a gate; count 3), FrightWish (frighten without harm), BailiffWish
  (kill or turn before the door). Per god type: use only that type's keys (`ctx.slots`); a kind a type has no power for returns "".
- **SP-7c signs** `tools/dev/routes/wish_pursuit_signs.gd`: SignWish, FamilyWish, NeighboursWish (incl. the priest): cast a harmless
  power where the wisher / each member / each neighbour sees it, choosing the type's least harmful key.
- **SP-7d keep and at-win** `tools/dev/routes/wish_pursuit_keep.gd`: fills `avoid()` for KeepPlaceWish (temple, house), KeepQuarterWish
  (the ring), KeepAliveWish soldiers (no killing cast on or near a soldier), AtWinWish no_toll and unseen (no loud cast while the alarm is
  below Local Emergency; the policy's own `_quiet` choices first). These wishes are pursued by not breaking them.

Per kind, a smoke run on its home (spec §3.2) with two types through heavy.sh (`--slots=3`): `wish_gate.sh --only=<home> --wish=<id>
--god=<type> --seeds=1`. No gate verdict is required here (SP-8 judges); a run that crashes or never casts for a type that has a fitting
power is a bug to fix.

**Checks:** the smoke runs; refs as SP-7a (wish-route off: no move).

### Task SP-8: The gate, the routes (controller + one sonnet for the data)

**Depends:** SP-7b/c/d, SP-4.
- [ ] Probe run: `kak_checks.sh wishgate <home>` for the ten homes on GitHub (or `heavy.sh --slots=12 ... wish_gate.sh --all-types`),
      738 runs. Collect each wish x type: K/3.
- [ ] Write routes (Q6): one set per type at 3/3 (the type's keys at the home tier); a wish already proven keeps its single-key sets where
      they still pass. A wish no type proves: leave it out of `all()` (a `WishPool.UNPROVEN` list) and list it for the user (Ruling).
- [ ] Confirm run: the claims now pass 3/3 everywhere (`wish_gate pass=N/N PASS` per home). Record the table in the rulings doc
      (wish x type, home, K/3) and in `test_wish_pool._routes_table` (the routes literal).
- [ ] Re-run `wish_clash_audit.sh` only if SP-7 changed policy behaviour without `--wish-route` (it must not).

**Checks:** the ten gate verdicts; focused `test_wish_pool`.

### Task SP-9: Re-record the board references; outcome flips

**Depends:** SP-8 (draw, tags and routes final).
- [ ] `bash tools/dev/wish_audit.sh --out=tools/dev/wish_audit_pool.tsv` again (final); commit.
- [ ] `bash tools/dev/refs_record.sh` for every `--board` row (through heavy.sh or `kak-tools/ci.sh`), then `refs_check.sh` all: every
      non-board row OK, every board row OK against the new record. List every FLIP from the pre-record check (refs_check's FLIP lines):
      for each won -> lost flip find the cause (which wish reserved whom) and fix the scripted policy where a person it needed was taken;
      what stays is listed in the rulings doc with its cause, for the user.
- [ ] God gates and the Hunt gate from the new rows: `god_gate.sh --from-refs` (Tier 1, Tier 2), `hunt_gate.sh --from-refs --judge`;
      any pair that went red is listed with its flip.
- [ ] FLOW alone on a quiet machine; FAIL alone = real bug.

**Checks:** as listed; this is the task whose commit message carries the flip list.

### Task SP-10: Landing prep (controller; do not land without the user)

- [ ] Opus milestone review of the whole branch (Review Focus above), one fix wave, sonnet re-review.
- [ ] `bash tools/dev/land.sh --bench=<last tag>` (trial merge onto feat/staging, suite, all refs, FLOW alone, bench); it never pushes.
- [ ] Rulings collected; the open questions' answers recorded; Dev Ledger / Discord only when the user lands it.
