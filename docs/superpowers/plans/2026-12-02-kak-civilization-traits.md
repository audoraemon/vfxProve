# Civilization Traits (step 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tier 3-5 board nights draw one or two Civilization Traits that change the town both ways, shown on the mission card, in the night and on the results.

**Architecture:** Built like the wishes. `TraitBook` draws `TraitDef`s with the night's salted seed; `Descent` owns one `CivTrait` per drawn def; `Mission`, `Crowd`, `FireManager` and `Suspicion` call the traits' hooks, which are no-ops in the base, so a night with no traits runs exactly as before.

**Tech Stack:** Godot 4.7.2, GDScript. Tests: `tests/test_*.gd` (`static func run(t)`, `t.check(cond, msg)`), registered in `tests/run_all.gd`, run with
`$G --headless --path . -s res://tests/run_part.gd -- --only=<name>` where `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`.

**Spec:** `docs/superpowers/specs/2026-12-02-kak-civilization-traits-design.md` (read it first; section numbers below are its).

## Global Constraints

- Traits only on board nights with a `Descent` and `tier >= 3`. Tiers 1-2, Hunts, God Nights / Endless Night, dev Tier 1 Capital nights: none.
- `TraitBook.COUNTS := [0, 0, 1, 2, 2]`; at most one trait per family; `NEVER_TOGETHER := [["curfew", "religious_night"]]`.
- Same draw on the card, in the game and in tests: `TraitBook.draw()` fed by `Descent.seed_for(night, id)` on its own RNG with a fixed salt; the wishes' draw must not move.
- Traits never touch a director's or a wish's reserved people or places, never start a fire, never change an objective.
- `needs` reads only `City.current()/CityDef.landmark(name)` (non-empty Rect2), never the loadout.
- Every number in spec §5-§6 is a named constant in its trait's script with the spec's value.
- No existing reference row may move: `Mission.traits_mode` defaults to `"none"`; only `Game` sets `"draw"`; `behaviour_check` takes `--traits=<id>[,<id>]`.
- No new PixelLab art. Signs reuse existing effects, tags, moods and sounds.
- Heavy runs (more than ~20 reference rows, suites, gates) through `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "civ-traits: <what>" [--slots=N] -- <cmd>`.
- New `class_name` files: run `$G --headless --path . --import` before headless runs.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Code comments and docs in normal prose.

## Review Focus

1. The Long Night (three acts): traits are set up once, keep their people and counters across acts, and hooks re-attach to each act's Rules without doubling preachers or workers. Test in Task 2.
2. A restarted or abandoned night keeps its traits; a counted night (night + 1) redraws, and the card agrees with the game after the counter moves. Test in Task 1 and Task 4.
3. A town without a landmark a trait needs (a Capital mission, a test town): the trait is never drawn, nothing crashes, the card shows what was drawn. Test in Task 1.
4. A trait's own people die (a preacher struck mid-sermon, a worker burned on the scaffold): counters still read, no freed-object errors, no director or wish takes them later. Tests in Task 6 and Task 8.
5. Runs with no traits (Tier 1-2 board nights, scenario runs, God Nights): `Crowd.traits` is empty and the digest of a fixed run is identical to the base. Test in Task 2.

---

### Task 1: TraitDef, TraitBook draw, CivTrait base

**Files:**
- Create: `src/game/descend/traits/trait_def.gd`, `src/game/descend/traits/trait_book.gd`, `src/game/descend/traits/civ_trait.gd`
- Create (stubs, one line each until their task): `festival_night_trait.gd`, `curfew_trait.gd`, `religious_night_trait.gd`, `thunderstorm_trait.gd`, `dry_wind_trait.gd`, `bell_repair_trait.gd` in the same folder, each `extends CivTrait`
- Modify: `src/game/descend/tier_book.gd` (`MISSION_TAGS["festival"]` gains `"gathers_square"`, `"crowd_needed"`)
- Test: `tests/test_civ_traits.gd` (register in `tests/run_all.gd`)

**Interfaces (Produces):**
- `class_name TraitDef extends RefCounted`: `id: String`, `name: String`, `family: StringName`, `script: GDScript`, `gain: String`, `cost: String`, `tags: PackedStringArray`, `needs: PackedStringArray`; `static func make(id, name, family, script, gain, cost, tags := PackedStringArray(), needs := PackedStringArray()) -> TraitDef`; `func make_trait() -> CivTrait` (new instance of `script`, `def` set).
- `class_name TraitBook extends RefCounted`: `const COUNTS`, `const FAMILIES := [&"crowd", &"faith", &"weather", &"watch"]`, `const NEVER_TOGETHER`, `const SALT := 0x7C1A`; `static func pool() -> Array[TraitDef]`; `static func count(tier: int) -> int`; `static func by_id(id: String) -> TraitDef`; `static func draw(seed: int, tier: int, tags: PackedStringArray, city: CityDef) -> Array[TraitDef]`.
- `class_name CivTrait extends RefCounted`: `var def: TraitDef`, `var gain := 0`, `var cost := 0`, `const BONUS_CAP := 5`; virtual no-ops `apply_profile(profile: ResponseProfile)`, `setup(crowd: Crowd, town: Town, director: MissionDirector, rng: RandomNumberGenerator)`, `step(rules: Rules, delta: float)`, `on_cast(key: String, at: Vector2)`, `on_killed(e: DummyEnemy, kind: StringName)`, `on_fire(event: StringName, s: Structure)` (events `&"spread"`, `&"doused"`, `&"died_alone"`), `sign_scale(witness: Person, points: Array[Vector2], look: StringName, heard: bool) -> float` (1.0), `fire_scale() -> Dictionary` (`{"spread": 1.0, "grow": 1.0, "reach": 1.0, "patch": 1.0}`), `music_mood() -> StringName` (&""), `gain_text() -> String`, `cost_text() -> String`; concrete `bonus() -> int` = `mini(gain, BONUS_CAP)`.

Pool entries (exact copy, spec §5):

| id | name | family | gain | cost | tags | needs |
|---|---|---|---|---|---|---|
| festival_night | Festival Night | crowd | Outskirts empty, the square packed | Hundreds of eyes in the square | gathers_square | market_square |
| curfew | Curfew | crowd | Streets empty, homes full | Twice the patrols | crowd_needed | — |
| religious_night | Religious Night | faith | A sign before a preacher's crowd turns listeners | Signs near a preacher count double | — | temple |
| thunderstorm | Thunderstorm | weather | Lightning and storms pass as weather; rain hides sounds | Rain drowns fires | — | — |
| dry_wind | Dry Wind | weather | Fires spread fast and far | The brigade is ready; fire spreads where it likes | — | — |
| bell_repair | Bell Under Repair | watch | The bell takes three times as long | Workers on the scaffold see the town | — | bell_tower |

- [ ] **Step 1: Write the failing tests** in `tests/test_civ_traits.gd`, `static func run(t)` calling:
  - `_counts`: `TraitBook.count(1) == 0`, `count(2) == 0`, `count(3) == 1`, `count(4) == 2`, `count(5) == 2`; Aldermere (`City.by_id(&"aldermere")`) draws exactly that many for seeds 0-49 on `"bishop"`.
  - `_families`: over seeds 0-199 at tier 5, no draw holds two traits of one family, and none holds both `curfew` and `religious_night`.
  - `_filters`: tier 3 with tags `["gathers_square"]` never returns `festival_night` (seeds 0-199); a `CityDef` stub whose `landmark(&"temple")` is empty never returns `religious_night`; a stub with no landmarks at all returns only traits with empty `needs` and no error.
  - `_stable`: `draw(s, 4, tags, city)` equals itself on a second call for seeds 0-49 (same ids, same order); `draw(Descent.seed_for(0, "bishop"), ...) != draw(Descent.seed_for(1, "bishop"), ...)` for at least one of ten mission ids.
  - `_wishes_unmoved`: for seeds 0-19, the wish ids `Descent.hear()` draws on a built Aldermere crowd are equal with and without `TraitBook.draw()` called first on the same seed (the salt keeps the RNGs apart).
  - `_base_noop`: `CivTrait.new().sign_scale(null, [], &"fire", false) == 1.0`; `fire_scale()` all 1.0; `bonus()` caps at 5 with `gain = 9`.
- [ ] **Step 2: Run, expect FAIL** (`--only=test_civ_traits`: unknown class `TraitBook`).
- [ ] **Step 3: Implement** the three classes and the pool. `draw()`: eligible = pool minus tag clashes minus unmet `needs`; shuffle with an RNG seeded `seed ^ SALT`; walk the shuffled list taking a trait when its family is new and no NEVER_TOGETHER partner is taken, until `count(tier)`.
- [ ] **Step 4: Import, run, expect PASS.**
- [ ] **Step 5: Commit** `feat: Civilization Traits -- the pool, the draw and the trait base`.

### Task 2: Plumbing — Descent, Mission, Crowd, Suspicion, FireManager, music, behaviour_check

**Files:**
- Modify: `src/game/descend/descent.gd`, `src/game/mission.gd` (around `:526` Descent creation, `:541` profile, `:549` spawn, `_build_act()` `:663-670`, mood `:1628`), `src/game/game.gd:1155`, `src/game/crowd/crowd.gd` (`_sign()` `:1765`), `src/game/crowd/suspicion.gd` (`sign()` `:83`), `src/game/crowd/fire_manager.gd`, `tools/dev/behaviour_check.gd`
- Test: `tests/test_civ_traits_wiring.gd`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `Descent.traits: Array[CivTrait]`; `Descent.set_traits(defs: Array[TraitDef]) -> void`; `Descent` calls each trait's `setup()` once in its first `reserve()` (after the wishes are heard, so reserved people are known), forwards `step`, `on_cast`, `on_killed` to traits.
  - `Mission.traits_mode := "none"` (`"draw"`, or comma-separated ids to force); `Mission._trait_defs() -> Array[TraitDef]`.
  - `Crowd.traits: Array[CivTrait] = []`.
  - `Suspicion.sign(look: StringName, size := 1.0, scale := 1.0) -> float`: `scale` multiplies `added` after the size clamp.
  - `FireManager.trait_scale(key: String) -> float` (product of the traits' `fire_scale()[key]`) used on SPREAD, GROW, SPREAD_REACH and the patch spread chance; FireManager calls `Crowd.traits` `on_fire()` with `&"spread"` when a building catches from a neighbour, `&"doused"` when the brigade puts one out, `&"died_alone"` when a fire ends having caught no neighbour (a `caught` count per fire).

- [ ] **Step 1: Write the failing tests:**
  - `_no_traits_same_digest`: a fixed short scenario run (the one `tools/dev/state_digest.gd` uses) gives the same digest with `traits_mode = "none"` as recorded before this task (record the base digest in the test from `origin/feat/staging` first).
  - `_hooks_called`: a test `CivTrait` subclass counting calls, forced on a Tier 3 board mission, sees `apply_profile` once before spawn (it sets `profile.bell_climb = 99.0` and the crowd's bell reads 99), `setup` once, `step` every frame, `on_cast` per cast, `on_killed` per death.
  - `_sign_scale`: with a trait returning 2.0, a fire sign adds twice what it adds with none, including at size 1.5 (scale applies after the clamp); with 0.0 nothing is added and `Suspicion` memory gains no entry.
  - `_long_night`: on `long_night` with one forced counting trait, `setup` runs once across all three acts and `step` keeps counting in act 3.
  - `_off_tiers`: tier 1-2 board missions and a God Night get no traits with `traits_mode = "draw"`.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.** Mission: after `_descent` is made, `_descent.set_traits(_trait_defs())` when `_descent.tier >= 3`; set `_crowd.traits = _descent.traits`; call `apply_profile(_crowd.profile)` on each before `_crowd.spawn()`. Game sets `mission.traits_mode = "draw"` where it sets `wish_seed` for board nights (`game.gd:1155`), not for `GodNight` (`:1162`). `Crowd._sign()`: multiply the traits' `sign_scale(witness, points, look, heard)`; return early when the product is 0. Mood: director's mood when non-empty, else the first non-empty trait mood. `behaviour_check`: `--traits=<ids>` sets `mission.traits_mode` and requires `--board` (prints an error and quits otherwise).
- [ ] **Step 4: Run, expect PASS;** then `bash tools/dev/refs_check.sh --only='digest|crowd_check|calm'` (light) shows no mismatch.
- [ ] **Step 5: Commit** `feat: Civilization Traits -- the hooks through Descent, Mission, Crowd, Suspicion and FireManager`.

### Task 3: Results and the believer bonus

**Files:** Modify `src/game/descend/descent.gd` (`report()` `:196`, `earned()` `:173`), `src/game/ui/results_screen.gd` (`summary_lines()` `:390`). Test: add `_results` to `tests/test_civ_traits_wiring.gd`.

**Interfaces:** Consumes `CivTrait.gain_text()`, `cost_text()`, `bonus()`. Produces `report()["descend"]["traits"]: Array` of `{"name", "gain", "cost", "bonus"}`.

- [ ] **Step 1: Test** `_results`: two forced counting traits with `gain = 3, cost = 1` and `gain = 7, cost = 0` on an ascended night: report lists both in draw order; bonuses 3 and 5 (cap); `earned()` grows by `(3 + 5) * TierBook` multiplier for the tier; on a night not ascended the bonus is lost like wishes' believers (`lost_text()` mentions it). Line format exactly `"%s: %s · %s (+%d believers)"` (name, gain_text, cost_text, bonus), `(+N believers)` left out when the bonus is 0.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS.**
- [ ] **Step 5: Commit** `feat: Civilization Traits -- results lines and the believer bonus`.

### Task 4: What the player sees — card, night plate, TAB panel

**Files:** Modify `src/game/ui/mission_board.gd` (card lines `:302-364`, draw `:690-719`), `src/game/ui/hud.gd` (plates `:1895-1930`, TAB list), `src/game/mission.gd` (intro). Test: `tests/test_civ_traits_ui.gd`.

**Interfaces:** Consumes `TraitBook.draw()`, `Descent.traits`. Produces `MissionBoard.trait_line(id: String) -> String` ("Festival Night · Thunderstorm", "" below Tier 3), `MissionBoard.trait_details(id: String) -> PackedStringArray` (one `"<name>: <gain> / <cost>"` per trait), `Hud.traits_plate_lines() -> PackedStringArray`, `const TRAITS_PLATE_SECONDS := 8.0`.

- [ ] **Step 1: Tests:** `trait_line()` for a Tier 3 card equals the names of `TraitBook.draw(Descent.seed_for(state.night, id), 3, TierBook.mission_tags(id), City.by_id(def.city))` joined by `" · "`; after `state.night += 1` it equals the new draw; Tier 1-2 cards return "". The plate shows `traits_plate_lines()` for 8.0 s from night start and not at 8.1 s; its rect does not overlap the HUD stack, strip or slot rects at 640x360 and 1920x1080 (the existing overlap helpers in `tests/test_hud.gd`); the TAB panel lists every trait all night. The card's height rules in `mission_board.gd:33` still hold with two traits (the existing card-fit test passes).
- [ ] **Step 2: FAIL. Step 3: Implement** (detail lines where the card shows detail today: the selected card; the builder picks within the card rules). **Step 4: PASS;** photograph a Tier 4 card and the night plate at 640x360 and 1920x1080 (memory `kak-ui-resolution`: real captures) and keep the shots under `docs/superpowers/specs/assets/civ-traits/`.
- [ ] **Step 5: Commit** `feat: Civilization Traits -- the card line, the night plate and the TAB list`.

### Task 5: Bell Under Repair and Dry Wind

**Files:** Fill `bell_repair_trait.gd`, `dry_wind_trait.gd`. Test: `tests/test_civ_traits_town.gd` (`_bell`, `_dry_wind`).

**Interfaces:** Consumes Task 2 hooks; `crowd.gd` `witness_reach()` `:2960` and the `watch_far` path for workers.

- Bell: `BELL_CLIMB := 3.0` (multiplies `profile.bell_climb`), `SCAFFOLD_SIGHT := 6.0`, `WORKERS := 2`, `BELL_LATE := 10.0`; two existing unreserved lay citizens stand at `landmark(&"bell_tower")`, tagged WORKER, the tower tagged SCAFFOLD; they witness with reach 6.0. Gain: +1 per keeper climb still unfinished at the base climb time + `BELL_LATE`. Cost: +1 per sign whose witness is a worker. Texts: `"%d bell climbs slowed"`, `"%d signs seen from the scaffold"`.
- Dry Wind: `fire_scale()` = `{"spread": 2.0, "grow": 1.0, "reach": 1.5, "patch": 2.0}`; `apply_profile`: `fire_from = AlarmManager.Stage.CONCERN`, `fire_crew += 2`. Gain: `on_fire(&"spread")`; cost: `on_fire(&"doused")`. Wind bed and dust from existing sounds and particles. Texts: `"%d buildings caught on the wind"`, `"%d fires put out by the brigade"`.

- [ ] **Step 1: Tests:** keeper climb takes 24.0 s on Prepared (8.0 x 3) and 15.0 s God-Resistant; a worker sees a cast 5.5 away (an ordinary citizen at 5.5 does not); killing a worker counts no error and his later witness checks are skipped; with Dry Wind a fixed fire catches its neighbour sooner than without (seeded, same town) and the brigade turns out at Concern with 2 more responders; Dry Wind never lights a building by itself (no cast, 120 s, zero fires).
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS. Step 5: Commit** `feat: Civilization Traits -- Bell Under Repair and Dry Wind`.

### Task 6: Thunderstorm

**Files:** Fill `thunderstorm_trait.gd`. Test: `_storm` in `tests/test_civ_traits_town.gd`.

- `STORM_LOOK := 0.5` (`sign_scale` for `&"lightning"` and `&"storm"` seen), heard-only signs return 0.0 (any look); `fire_scale()` = `{"spread": 0.25, "grow": 0.5, "reach": 1.0, "patch": 0.0}`. Rain all night from the Tempest's emitter, `sky_rain` loop and `STORM_DIM` (`tempest.gd:46,143,147,344`) through a shared helper, not a copy; the shelter call is not used; a distant flash every `FLASH_EVERY := 20.0` s (visual and sound only). Gain: +1 per sign it softened or silenced; cost: `on_fire(&"died_alone")`. Texts: `"%d signs passed as weather"`, `"%d fires drowned"`.
- [ ] **Step 1: Tests:** a seen Smite adds half the suspicion it adds without the storm; a heard-only unnatural noise adds 0; a quake (not lightning/storm) adds the same as without; a fixed building fire spreads to no neighbour within 60 s where it does without; the crowd's shelter count stays 0; the flash kills no one.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS. Step 5: Commit** `feat: Civilization Traits -- Thunderstorm`.

### Task 7: Festival Night

**Files:** Fill `festival_night_trait.gd`; extract `FestivalDirector._gather()`/`_send()` (`festival_director.gd:102-139`) into a static helper both use (Festival mission unchanged: its reference rows must not move). Test: `_festival` in `tests/test_civ_traits_town.gd`.

- `FESTIVAL_SHARE := 0.6` of calm, unreserved lay citizens go to `landmark(&"market_square")` and stay; mood `&"festival"`. Gain: +1 per death outside the square rect that no witness saw (the seen-death test `GazeMeter` uses). Cost: +1 per sign whose witness stands in the square rect (`sign_scale` returns 1.0, only counts). Texts: `"%d deaths unseen in the empty streets"`, `"%d signs seen in the square"`.
- [ ] **Step 1: Tests:** after 30 s, at least 0.55 of the eligible are within the square rect, no reserved person moved; the Festival mission's own digest is unchanged (`refs_check.sh --only='feast|festival'`); a death in an empty outskirt with no one in sight counts gain 1; a sign seen from the square counts cost 1.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS. Step 5: Commit** `feat: Civilization Traits -- Festival Night`.

### Task 8: Curfew (indoors but reachable)

**Files:** Fill `curfew_trait.gd`; Modify `src/game/crowd/person.gd` (a `curfewed` indoor state), `src/game/crowd/crowd.gd` (evacuation call-out, witness skip), `src/game/crowd/fire_manager.gd` and the structure-collapse/quake death path (people inside a home). `NightRules` unchanged. Test: `_curfew` in `tests/test_civ_traits_town.gd`.

- `CURFEW_INDOORS := 0.5` of `NightRules.eligible()` people (unreserved) become `curfewed`: hidden in their home, skipped by outdoor-only hits and by witness checks; die inside when their home burns down, collapses or is hit by a quake; leave by the door when their home catches fire (become ordinary fleeing citizens); come out when the evacuation calls. `CURFEW_PATROL := 2.0`: the patrol group gains the yard's spare soldiers to double its beats. Gain: +1 per death no witness saw; cost: +1 per sign whose witness is a patrol soldier. Texts: `"%d deaths unseen"`, `"%d signs seen by the patrols"`.
- [ ] **Step 1: Tests:** 0.5 (±0.02) of eligible are curfewed by day; on a NIGHT look NightRules' 40% stay removed as before and the curfew takes half of the rest; a Smite on a curfewed person's street does not touch them; burning their home makes them run out; collapsing it kills them inside (counted as a death of that kind); the evacuation brings them out; a curfewed person witnesses nothing; Endless Night with no trait keeps NightRules' behaviour byte-identical (digest).
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS. Step 5: Commit** `feat: Civilization Traits -- Curfew, indoors but reachable`.

### Task 9: Religious Night

**Files:** Fill `religious_night_trait.gd`; use `VigilRoute.setup(points, bearer, [])` (`vigil_route.gd:41`, no acolytes). Test: `_religious` in `tests/test_civ_traits_town.gd`.

- `PREACHERS := 3` existing CLERGY, unreserved by directors and wishes, tagged PREACHER (fewer free: fewer, at least 1; none: the trait is not heard and the plate says `"Religious Night: no preacher could be found"`). Loops through district plazas; `PREACH_STOP := 20.0` s per stop; calm citizens within `PREACH_PULL := 4.0` stop and listen. A cast in sight of a preaching crowd turns up to `PREACH_TURN := 3` listeners to Believers, once per stop. Signs whose witness is within `PREACH_EAR := 3.0` of a preacher: `sign_scale` 2.0. A preacher answers the Banishing Rite like any clergy and leaves his route. Mood `&"rite"` while one preaches on screen. Gain: listeners turned; cost: signs doubled. Texts: `"%d listeners turned"`, `"%d signs heard by preachers"`.
- [ ] **Step 1: Tests:** 3 preachers on Aldermere `bishop`, `sermon`, `vigil_flame`, `heretic_hunt` (none of them reserved); a sign at 2.5 from a preacher adds twice the base, at 3.5 the base; a cast before a crowd of 5 listeners turns exactly 3, and a second cast at the same stop turns 0; the rite calls a preacher and he goes; killing a preacher mid-sermon leaves the trait running with 2 and no errors.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS. Step 5: Commit** `feat: Civilization Traits -- Religious Night`.

### Task 10: Mission audit, trait rows, report, landing

**Files:** Modify `src/game/descend/tier_book.gd` (new tags from the audit); Create `tools/dev/refs/civ_traits.tsv`, `docs/KAK_Civilization_Traits_Rulings.md`.

- [ ] **Step 1: Audit** every Tier 3-5 mission (`TierBook.MISSIONS[2..4]`) against each trait; add tags where a trait would break the mission's own setup; list in the rulings doc every mission where Dry Wind can carry a fire to a DO NOT KILL target or wish house (spec §5.5).
- [ ] **Step 2: Rows:** for each trait, the two Tier 3-5 missions it touches most, `--case=play --board --traits=<id> --seed=1..3` (36 rows), recorded with outcomes (`tools/dev/refs_record.sh`), run under `heavy.sh --slots=4`.
- [ ] **Step 3: Report:** a table in the rulings doc of wins with and without each trait on those rows (the without-runs are the same rows minus `--traits`); flag any trait that turns every row from won to lost, for the user — do not tune it away.
- [ ] **Step 4: Full checks:** `bash tools/dev/run_suite_parallel.sh 8` and `bash tools/dev/refs_check.sh` under `heavy.sh`; no existing row moves.
- [ ] **Step 5: Land:** `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/stage.sh "civ-traits: Civilization Traits step 1" --tests=test_civ_traits,test_civ_traits_wiring,test_civ_traits_ui,test_civ_traits_town,test_hud,test_suspicion --refs='civ_traits|feast|festival|digest|crowd_check' --gate=` ; then Dev Ledger task + board refresh, Discord post 1577571624755007610 stays PROGRESS (steps 2-6 remain), memory note `kak-civ-traits`, and a "Play - Civilization Traits.bat" in Desktop\KAK Test Builds.
