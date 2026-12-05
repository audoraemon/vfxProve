# Civilization Traits step 2: Trait Wishes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every trait a Tier 3+ board night carries brings one of its three wishes, heard in one of the night's wish places, named on the card, the HUD, the prayers plate and the results.

**Architecture:** Trait wishes are ordinary `WishDef`s marked with their trait and GDD type, kept out of `WishBook.pool()` in `WishBook.trait_pool()`. `Descent` hears the ordinary wishes first (fewer on a trait night), lets the traits set up, then picks each trait's wish on its own salted RNG and `choose()`s its targets, falling back through the trait's three and then to one more ordinary wish taken from where the ordinary walk stopped. Six new `Wish` runners; five existing runners gain params; the traits gain small hooks (`claimed()`, `heard()`, Curfew's wish keep and captain, Religious Night's turn count and first stop, Bell's scaffold drop).

**Tech Stack:** Godot 4.7.2, GDScript. Tests `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check(cond, msg)`), registered in `tests/run_all.gd`. Focused run: `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe; $G --headless --path . -s res://tests/run_part.gd -- --only=<stem>`. After any new `class_name`: `timeout 900 $G --headless --editor --path . --import`.

**Spec:** `docs/superpowers/specs/2026-12-04-kak-trait-wishes-design.md` (binding; section numbers below are its). Step 1: `docs/superpowers/plans/2026-12-02-kak-civilization-traits.md`, rulings `docs/KAK_Civilization_Traits_Rulings.md` (§8 R1-R20, §9 parked gaps).

## Global Constraints

- Rule 1: the card names each trait's wish. Rule 2: one wish per trait in a wish place; Tier 3 = 1 trait wish + 2 ordinary, Tier 4-5 = 2 + 1; the night's total stays `TierBook.wishes(tier)` (`WISHES := [2, 2, 3, 3, 3]`). Rule 3: the trait never fails its own wish; an unheard trait brings no wish, a wish whose targets the town cannot give falls back, its place goes to an ordinary wish. Rule 4: same rewards as any wish (`TierBook.believers(base, tier)`, banked on ascent, lost otherwise, wisher believes, wisher's death fails). Rule 5: each carries `WishDef.category`. Rule 6: each of the 18 granted by a test through one route and failed by each fail case. Rule 7: actionable from 0:00 and granted the moment the outcome is reached.
- Non-trait nights hear exactly today's wishes from the same seed: Tier 1-2, God Nights / Endless Night, Hunts, Tier 3+ nights with no trait, every run with `traits_mode = "none"`. `WishBook.pool()`, its order and `pool_for()` do not change.
- Trait wishes: `min_tier = 3`, `needs = ""` (no named power, anti-goal), `trait_id` set, `category` one of `WishDef.CATEGORIES`. Coverage: malice 3, vengeance 3, the other six 2 each.
- Trait-wish RNG: seeded `Descent.trait_seed(night_seed, trait_id) = night_seed ^ WishBook.TRAIT_SALT ^ hash(trait_id)`, `TRAIT_SALT := 0x5A17` (not `TraitBook.SALT` 0x7C1A). The mission's tags filter the trait's three before the pick; the pick is the first `rng.randi_range(0, n - 1)`; the card and the night use the same call.
- Order at the descent: ordinary wishes (count `TierBook.wishes(tier) - traits.size()`) -> their people reserved -> traits `setup()` -> trait wishes in trait order -> the late ordinary wish(es) -> all reserved. Heard once a night, at the first act (Long Night: bound to act 1, reserved on every act's director).
- No two wishes share a person or a building; a trait's own people (preachers, workers, goers) are reachable only by that trait's own wish (`CivTrait.claimed()`), never by another wish, never as a wisher.
- Nothing granted for free: every `choose()` rejects a target whose won-condition holds at the draw.
- Rewards (base, before the multiplier) as spec §5: listed per wish in Task 1's table.
- Step 1's traits are not retuned. The one change: Religious Night's first preacher starts the night at his first stop, preaching.
- No new art: tags, plates, existing sprites and effects. Wish tags use `Wish.COLOR` (soft blue `8fb8ff`).
- Anti-goals (§2.3): no waiting wish; no wish that needs a named power; no trait that fails its own wish by itself; no non-trait night whose wishes change.
- Reference rows: only `civ_traits_*` rows may move (all 36 do). Every other row, including `digest`, `crowd_check`, `calm`, Tier 1-2, God Night, Capital and routes rows, stays exact.
- Per task: focused suite + related suites only, no full suite, no waits on heavy runs; touched reference rows via `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh --slots=3 "civ-traits: <what>" -- bash tools/dev/refs_check.sh --only='<regex>'` (3 slots or fewer).
- Never touch `kak_save.cfg`; windowed runs use `user://test_*` files. Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Code comments and docs in plain prose, as the rest of `src/game/descend/`.

## Review Focus

1. **The Long Night (three acts):** trait wishes heard once at act 1, the same instances in acts 2-3, their people in every act's `director.reserved`. Test `_long_night` in Task 1.
2. **A trait's own list holds freed bodies** (goers who left town, a preacher struck down, a worker killed): no wish reads a freed object, counts stay right. Tests `_scatter_freed` (Task 3), `_listeners_fail` (Task 5), `_workers` (Task 8).
3. **Restart, abandoned night, counted night:** the same trait wishes on a restart, a redraw on night + 1, the card agreeing with the night. Tests `_stable` (Task 1), `_card` and `_card_equals_night` (Task 2).
4. **Two traits on one night** (Tier 4-5, e.g. Festival Night + Bell Under Repair, whose goers and workers come from the same calm lay citizens): no person in two wishes, no wish takes the other trait's people. Test `_two_traits` in Task 8.
5. **A town that cannot give a wish's places** (the Capital's square edge, a row of three houses, a gate the carters can reach): fallback with its plate note, never an error, the count still `TierBook.wishes(tier)` when the ordinary pool allows. Audit and `_capital` in Task 9.

## Calls this plan makes where the spec leaves room (the controller may overrule; each goes in rulings §10.2)

- **The late ordinary wish continues the first ordinary walk** (same shuffled order, same RNG), so a trait night whose traits bring no wish hears what the night without traits would.
- **Shadowed pairs (§4.4)** are the escort and walker wishes with the same runner and goal door: accused -> heretic; curfew-breaker, blamed man, husband -> pressed; storm bailiff -> bailiff. Punish wishes are not shadowed (different people, different tags).
- **PressedWish keeps picking its two men at the draw** (what it does today; §4.5.1's "when engaged" describes it loosely). They are reserved, so Curfew's doubled patrols never take them.
- **Latches:** a scattered goer, a father gone, a frightened worker, a gone target each stay counted once reached.
- **Wishers:** the lovers' wisher is the girl, the husband's the wife; a trait's own people are never a wisher (Ruin the festival's wisher is no goer and stands outside the square).
- **Carters are lay citizens**, not soldiers; their gate is the town gate nearest the bell tower that gives two within BailiffWish's `MIN_WALK` / `MAX_ROUTE`.
- **The scaffold's fall** kills the workers still at their spots (kind collapse) and restores the base climb; only a ScaffoldWish drops it.
- **The captain** is a free soldier picked at the draw whom Curfew's `settle()` puts on a beat in place of a spare.
- **The card** has room for three rows under the band: one trait gives detail + wish row with the hint kept; two traits give two detail rows + one `"Wish: A · Wish: B"` row and the hint gives way.
- **The fallback note** is `"<WishDef.absent>: another prayer is heard"`; the HUD puts the trait's name before the reward.

---

### Task 1: Groundwork — the 18 defs, the draw, the fallback, the late ordinary wish

**Files:**
- Modify: `src/game/descend/wish_def.gd`, `wish.gd`, `wish_book.gd`, `descent.gd`; `src/game/descend/traits/civ_trait.gd`, `festival_night_trait.gd`, `religious_night_trait.gd`; `src/game/mission.gd` (seam only)
- Create (stubs until their task: `extends Wish`, `choose()` returns false, one doc line naming the task): `src/game/descend/crowd_scatter_wish.gd` (CrowdScatterWish), `gone_wish.gd` (GoneWish), `reunion_wish.gd` (ReunionWish), `listeners_wish.gd` (ListenersWish), `row_ruin_wish.gd` (RowRuinWish), `scaffold_wish.gd` (ScaffoldWish)
- Test: `tests/test_trait_wishes.gd` (register in `tests/run_all.gd` after `test_civ_traits_town.gd`)

**Interfaces (Produces):**
- `WishDef`: `const CATEGORIES := [&"salvation", &"vengeance", &"prosperity", &"freedom", &"ambition", &"reunion", &"devotion", &"malice"]`; `var category: StringName = &""`; `var trait_id := ""`; `var shadows := PackedStringArray()` (ordinary ids never heard beside it, §4.4); `var absent := ""` (the plate's fallback words, "the festival master is not in town tonight"); `func for_trait(p_trait_id: String, p_category: StringName, p_absent: String, p_shadows := PackedStringArray()) -> WishDef` (chained like `with_how`, also sets `min_tier = 3`).
- `Wish`: `var from_trait: CivTrait` (set before `choose()`, null for ordinary wishes). Base `choose()`: when `from_trait != null` the wisher is never one of `from_trait.claimed()`; with null it behaves and draws exactly as today.
- `WishBook`: `const TRAIT_SALT := 0x5A17`; `static func trait_pool(trait_id: String) -> Array[WishDef]` (its three in the table's order, [] for an unknown id); `static func trait_options(trait_id: String, tags: PackedStringArray) -> Array[WishDef]` (minus clashes); `static func trait_pick(trait_id: String, seed: int, tags: PackedStringArray) -> WishDef` (null with no option); `static func draw_trait(options: Array[WishDef], first: int, from: CivTrait, crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> Wish` (tries `options[(first + k) % n]`, sets `from_trait`, null if none); `static func shuffled(defs: Array[WishDef], rng: RandomNumberGenerator) -> Array[WishDef]`; `static func take(order: Array[WishDef], count: int, tags: PackedStringArray, crowd: Crowd, town: Town, rng: RandomNumberGenerator, powers := PackedStringArray(), taken := [], skip := PackedStringArray()) -> Array[Wish]` (walks `order` from the front, removing each def it tries; skips ids in `skip`); `draw()` becomes `take(shuffled(defs, rng), ...)` with identical results.
- `Descent`: `const FALLBACK_NOTE := "%s: another prayer is heard"` (filled with the first pick's `absent`); `var notes := PackedStringArray()`; `var forced_trait_wishes := {}` (test/audit seam: trait id -> `Array[WishDef]` used as that trait's options, first pick at index 0); `static func trait_seed(night_seed: int, trait_id: String) -> int`; `func first_picks() -> Array[WishDef]` (each trait's pick, in trait order, from the mission's tags); `func hear_traits(crowd: Crowd, town: Town, powers := PackedStringArray()) -> void`; `func taken_for(tr: CivTrait) -> Array` (every heard wish's people and places, plus every trait's `claimed()` but `tr`'s; `tr` null = all traits). `hear()` keeps its signature; it now draws `TierBook.wishes(tier) - traits.size()` and skips the first picks' `shadows`, keeping the shuffled order and its RNG for the late draw. `wishes` order: ordinary, then trait wishes in trait order, then late ordinary.
- `CivTrait`: `func claimed() -> Array` (default `people()`); `func heard() -> bool` (default true). `FestivalNightTrait.claimed()` = living goers; `ReligiousNightTrait.heard()` = `not _none`.
- `Mission`: `var forced_trait_wishes := {}`, copied onto `_descent` after `set_traits()`.

The 18 defs (`trait_pool()`; kind = the runner's family as in `pool()`; how-lines name the act and the tag, the builder's words):

| id | text | trait | category | reward | runner | params | clashes | shadows |
|---|---|---|---|---|---|---|---|---|
| festival_ruin | Ruin the festival | festival_night | malice | 15 | CrowdScatterWish | label FESTIVAL | | |
| festival_master | Drive the festival master out | festival_night | ambition | 10 | GoneWish | label FESTIVAL MASTER, from goers, edge | | |
| festival_lovers | Let the lovers meet | festival_night | reunion | 15 | ReunionWish | mode guarded | | |
| curfew_breaker | Free the curfew-breaker | curfew | freedom | 15 | PressedWish | son_label CURFEW-BREAKER, guard_label PATROL | unaware_town, razes_barracks | pressed |
| curfew_window | Show me a sign through my window | curfew | devotion | 5 | SignWish | at_home | | |
| curfew_captain | Strike down the curfew captain | curfew | vengeance | 15 | PunishWish | label CAPTAIN, soldier, patrol, edge | | |
| religious_listeners | Let them hear my god | religious_night | devotion | 15 | ListenersWish | | | |
| religious_preacher | Silence the false preacher | religious_night | vengeance | 10 | PunishWish | label FALSE PREACHER, preacher, edge | | |
| religious_accused | Save the accused from the mob | religious_night | salvation | 15 | PressedWish | goal temple, son_label ACCUSED, guard_label TEMPLE GUARD | burns_temple, unaware_town | heretic |
| storm_bailiff | Stop the bailiff seizing our goods | thunderstorm | prosperity | 15 | BailiffWish | label BAILIFF, home_label HOME | | bailiff |
| storm_husband | Bring my husband home through the storm | thunderstorm | reunion | 15 | ReunionWish | mode escort, son_label HUSBAND, guard_label GUARD | unaware_town, razes_barracks | pressed |
| storm_steward | Strike down the steward, unseen | thunderstorm | vengeance | 15 | PunishWish | label STEWARD, unseen, edge | | |
| wind_row | Let the wind take the lord's row | dry_wind | malice | 15 | RowRuinWish | label LORD'S ROW | spares_houses | |
| wind_blamed | Save the man blamed for the fires | dry_wind | salvation | 15 | PressedWish | son_label BLAMED MAN, guard_label GUARD | unaware_town, razes_barracks | pressed |
| wind_warden | Let me be the new fire warden | dry_wind | ambition | 10 | GoneWish | label FIRE WARDEN, from soldier, edge | | |
| bell_scaffold | Bring down the scaffold | bell_repair | malice | 15 | ScaffoldWish | label SCAFFOLD | | |
| bell_workers | Free the workers from the lord's labour | bell_repair | freedom | 10 | FrightWish | count 2, label WORKER, workers | | |
| bell_metal | Save the bell metal | bell_repair | prosperity | 15 | BailiffWish | walkers 2, goal gate, label CARTER, home_label GATE | shuts_gates | |

`hear_traits()` per trait, in order: not `heard()` or no option -> nothing; else seed an RNG with `trait_seed`, `first` = `forced_trait_wishes` (index 0) or the pick, `draw_trait()` with `taken_for(tr)`; a wish other than the first pick, or none, adds `FALLBACK_NOTE % first.absent` to `notes`. Then `take()` continues the ordinary order and RNG for `TierBook.wishes(tier) - wishes.size()` more, `taken_for(null)`, skipping the heard trait wishes' `shadows`. Rewards set as in `hear()`. `reserve()` reserves the ordinary wishes' people before the traits' `setup()` (as today), and every wish's people and places after `hear_traits()`.

- [ ] **Step 1: Write the failing tests** in `tests/test_trait_wishes.gd` (bare world: `test_tier2_groundwork.gd`'s `Kit.world()`; missions: `test_civ_traits_town.gd`'s `_start()` with `m.forced_trait_wishes` set before `start()`; a test runner `class NoTargets extends Wish` whose `choose()` returns false):
  - `_pool`: 18 defs, 3 per `TraitBook.pool()` id; ids unique and none in `WishBook.pool()`; a trait's three have three categories; malice 3, vengeance 3, the other six 2; every def `min_tier == 3`, `needs == ""`, reward as the table; `WishBook.pool()` ids equal today's 18 in order (literal list in the test).
  - `_unchanged`: a Descent with no traits hears the same ids as `WishBook.draw(WishBook.pool_for(tier), TierBook.wishes(tier), tags, crowd, town, rng(seed))` on the same crowd, for seeds 0-199 at Tier 5 and 0-39 at Tiers 1-4.
  - `_take`: `take(shuffled(d, rng), ...)` equals `draw(d, ...)` for seeds 0-49; after `take`, `order` lacks every def it tried and keeps the rest in order.
  - `_pick`: `trait_pick()` equal on two calls (seeds 0-49); over seeds 0-299 each of a trait's three is picked at least once; `trait_options("religious_night", ["burns_temple"])` lacks `religious_accused`; an unknown id gives [] and `trait_pick() == null`.
  - `_fallback`: `draw_trait([no, a, b], 0, tr, ...)` returns `a`'s wish with `from_trait == tr`; `first = 2` with `[a, no, b]` returns `b`; `[no, no, no]` returns null and takes nobody.
  - `_count`: `prisoner` (Tier 3) forced `curfew` with options `[curfew_captain]`: 3 wishes, `wishes[2].def.trait_id == "curfew"`, `notes` empty; `bishop` (Tier 4) forced `curfew, thunderstorm` with `[curfew_captain]`, `[storm_steward]`: 3 wishes, the last two curfew then thunderstorm; every wish's `people()` in `director.reserved`.
  - `_unheard`: a forced trait with no pool (a `TraitDef.make("test_trait", ...)`) on `prisoner`, seeds `Descent.seed_for(0..9, "prisoner")`: the wish ids equal the no-trait night's (the late draw continues the order). The same with a test `CivTrait` subclass carrying the real `curfew` def whose `heard()` returns false: no curfew wish, 3 ordinary, `notes` empty (rule 3).
  - `_fallback_night`: options `[NoTargets def (absent "the test's man is not in town tonight"), curfew_captain]` -> the captain heard, `notes == ["the test's man is not in town tonight: another prayer is heard"]`; options `[NoTargets, NoTargets]` -> 3 ordinary wishes, one note.
  - `_shadow`: `sermon` (Tier 4, no tags) forced `curfew` with options `[curfew_breaker]`, seeds 0-49: no `pressed` ever heard; the same seeds with no trait hear `pressed` at least once.
  - `_stable`: two starts of `prisoner` with forced `curfew` (no forced options) on the same seed hear the same trait wish id and the same target's crowd index; across nights 0-4 of `prisoner`, `bishop`, `exodus` some trait wish id differs.
  - `_long_night`: `long_night` forced `thunderstorm` with `[storm_steward]`: after the next act begins (as `test_civ_traits_wiring._long_night` advances it), `descent.wishes` holds the same instances and the steward is in the new director's `reserved`.
- [ ] **Step 2: Run, expect FAIL** (`--only=test_trait_wishes`: unknown `WishBook.trait_pool`).
- [ ] **Step 3: Implement** the interfaces above; the six stubs; `trait_pool()` with the table (how-lines and `absent` words the builder's).
- [ ] **Step 4: Import, run, expect PASS.** Related: `test_wishes`, `test_wish_kinds`, `test_tier1_wishes` .. `test_tier5_wishes`, `test_civ_traits`, `test_civ_traits_wiring`, `test_civ_traits_town`, `test_tier_board`. Refs (must not move): `heavy.sh --slots=3 "civ-traits: wishes groundwork" -- bash tools/dev/refs_check.sh --only='^(digest|crowd_check|calm)$|_b_play_'`.
- [ ] **Step 5: Commit** `feat: trait wishes -- the 18 defs, the draw, the fallback and the late ordinary wish`.

### Task 2: What the player sees — card, HUD, prayers plate, results

**Files:** Modify `src/game/descend/wish_def.gd`, `wish.gd`, `rescue_wish.gd`, `bailiff_wish.gd` (`hud_text`), `descent.gd` (`report()`), `src/game/ui/mission_board.gd`, `src/game/ui/hud.gd` (`_draw_prayers`), `src/game/ui/results_screen.gd`. Test: `tests/test_trait_wishes_ui.gd`.

**Interfaces:**
- Consumes: Task 1.
- Produces: `WishDef.trait_name() -> String` ("" for ordinary); `WishDef.label() -> String` (`"Ruin the festival (Festival Night)"`, `text` for ordinary); `Wish.trait_tag() -> String` (`" (Festival Night)"` or ""). Every `hud_text()` puts `trait_tag()` right before `" (+N)"`: `"Strike down the curfew captain (Curfew) (+38)"`, `"Stop the bailiff seizing our goods before he reaches the door (Thunderstorm) (+38)"`. `report()` rows gain `"trait"` (name or "") and their `"text"` is `def.label()`. `Hud.prayer_notes() -> PackedStringArray` (= `descent.notes`), drawn on the prayers plate after the wish lines in `UiTheme.COL_DIM`. `MissionBoard.trait_wish_defs(id: String) -> Array[WishDef]` (each `trait_defs(id)`'s `WishBook.trait_pick(tr.id, Descent.trait_seed(Descent.seed_for(night, id), tr.id), def.mission_tags)`, nulls dropped, cached like `trait_defs`); `MissionBoard.trait_wish_row(id: String) -> String` (`"Wish: A"`, two traits `"Wish: A · Wish: B"`, "" below Tier 3); `const WISH_PREFIX := "Wish: "`.
- Card layout (judgement call, the room is fixed): the band under the cards ends at baseline 316 and the screen at 358, three 12 px rows. The selected card's block is its trait detail rows, then the wish row in `Wish.COLOR`. The hint stays at `TRAIT_HINT_Y` when the block is at most 2 rows (Tier 3); with 3 rows (Tier 4-5) the block starts at `TRAIT_HINT_Y` and the hint is not drawn.

- [ ] **Step 1: Tests** in `tests/test_trait_wishes_ui.gd`:
  - `_label`: `festival_ruin.label() == "Ruin the festival (Festival Night)"`; an ordinary def's `label() == text`.
  - `_hud`: a `prisoner` night forced `curfew` `[curfew_captain]`: `Hud.wish_rows()` holds `"Strike down the curfew captain (Curfew) (+%d)" % w.reward`; a forced `thunderstorm` `[storm_bailiff]` row reads `"... before he reaches the door (Thunderstorm) (+%d)"`; ordinary rows unchanged.
  - `_plate`: with a forced fallback (Task 1's NoTargets options) `Hud.prayer_notes()` equals `descent.notes` and the plate's line count is wishes + hows + notes.
  - `_results`: report row `"text" == label()`, `"trait" == "Curfew"`; `ResultsScreen.summary_lines()` holds it; on a night not ascended the granted trait wish is struck as lost like any wish.
  - `_card`: for Tier 3-5 tabs, nights 0-39: `trait_wish_defs(id)` equals the formula above; `trait_wish_row(id)` is built from them; Tier 1-2 give ""; night + 1 changes at least one row; the block's rows (wrapped to 624 px) are at most 3, its first baseline at least `band_end + 11`, its last at most 358, the hint drawn only when the block is at most 2 rows.
  - `_card_equals_night`: five Tier 3-5 missions on Aldermere, night 0, `traits_mode = "draw"`: when `descent.notes` is empty, the heard trait wishes' ids equal `trait_wish_defs(id)`'s, in order.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS;** related `test_civ_traits_ui`, `test_hud`, `test_tier_board`, `test_results*` (whatever `results_screen.gd` is tested by). Photograph a Tier 4 card and the prayers plate at 640x360 and 1920x1080 (real captures, user://test_* save) into `docs/superpowers/specs/assets/trait-wishes/`.
- [ ] **Step 5: Commit** `feat: trait wishes -- the card's wish row, the trait's name on the HUD, plate and results`.

### Task 3: Festival Night — CrowdScatterWish, GoneWish, ReunionWish (guarded)

**Files:** Fill `crowd_scatter_wish.gd`, `gone_wish.gd`, `reunion_wish.gd` (guarded mode; escort mode is Task 6's, `choose()` false for it until then). Test: `tests/test_trait_wishes_festival.gd`.

**Interfaces:**
- Consumes: `FestivalNightTrait.goers`, `FestivalDirector.send_to()`, `FestivalDirector.BROKE_MINDS`, `RescueWish.turned_man()`, `PunishWish.soldiers()`.
- `CrowdScatterWish`: `const SCATTER_SHARE := 0.7`; `var goers: Array` (untyped copy of the trait's list at `choose()`); `static func is_scattered(p: Variant) -> bool` (freed, dead, or mind in `BROKE_MINDS` or `FLEE`); `func scattered() -> int` (latched per instance id: once scattered, counted for the night). `choose()`: false with no goers; the wisher a lay citizen, not a goer, not standing in the square. Granted when `scattered() >= SCATTER_SHARE * goers.size()`; never fails but by the wisher. Tag FESTIVAL on the square (edge).
- `GoneWish`: params `label`, `from` (`"goers"`: a living goer of `from_trait`; `"soldier"`: one of `PunishWish.soldiers(crowd, taken)`), `edge`, `guarding`; `var target: Person`; `static func gone(p: Variant, guarding: bool) -> bool` (freed or dead, `RescueWish.turned_man()`, and with `guarding` also `SHELTER`). `choose()` rejects a target already gone; wisher and target checked before either is taken. Granted the first frame `gone()` (latched); never fails but by the wisher.
- `ReunionWish` guarded: `const MEET_REACH := 1.0`, `LOVER_EDGE := 1.5`, `RETARGET := 0.5`; `var father: Person`, `var lover: Person`, `var meet_at: Vector2`; the wisher is the GIRL. `choose()`: girl and father two goers of one household (`profile.family`), lover a lay citizen not taken and not a goer, sent (`send_to`) to `meet_at`, a walkable point `LOVER_EDGE` outside the square's edge nearest him; rejects a father already gone. Once `GoneWish.gone(father, true)` (latched) the girl is sent to the lover every `RETARGET` while calm; granted when she is within `MEET_REACH` of him; failed when she dies (base) or the lover dies or leaves. Tags GIRL, FATHER (until gone), LOVER.

- [ ] **Step 1: Tests** (bare Aldermere world with a `FestivalNightTrait` set up on it, as `test_civ_traits_town._festival` builds one; every act from the first frame):
  - `_scatter`: open at 0:00 with 0 scattered; panicking 69% of goers leaves it open, 70% grants it that frame; a goer who panics then calms still counts; nothing done for 300 s: still open; the wisher is no goer.
  - `_scatter_freed`: goers removed from the town (`test_tier2_wishes._vanish`) count as scattered, no script error, counts exact; `choose()` with an empty goer list is false.
  - `_master`: target is a goer, label FESTIVAL MASTER; each of killed, panicked, vanished grants it; untouched for 300 s: open, never failed; all goers already panicking -> `choose()` false.
  - `_lovers`: father killed at 0:00 -> she reaches the lover and it is granted within 60 s; father panicked instead -> same; girl killed -> failed; lover killed -> failed; father present and nothing done for 30 s -> she has moved no more than 1.0.
  - `_festival_night`: `relic_run` forced `festival_night` with each of its three as the only option: heard, `notes` empty, wish people reserved, no goer is another wish's person.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS;** related `test_trait_wishes`, `test_civ_traits_town`, `test_tier2_wishes`.
- [ ] **Step 5: Commit** `feat: trait wishes -- Festival Night's three (scatter, the master, the lovers)`.

### Task 4: Curfew — the curfew-breaker, the window sign, the captain

**Files:** Modify `src/game/descend/sign_wish.gd`, `punish_wish.gd`, `src/game/descend/traits/curfew_trait.gd`. Test: `tests/test_trait_wishes_curfew.gd`.

**Interfaces:**
- `SignWish` param `at_home`: `var home: Structure` (the standing, non-walkable HOUSE nearest `wisher.profile.home`, `CurfewTrait._nearest()`, not taken); `places()` returns it; `choose()` sets `(from_trait as CurfewTrait).wish_keep[wisher] = home`. A cast within `REACH` (4.0) of `home.distance_to(at)` grants it while the house stands; once it is down (wisher out alive) the ordinary rule applies. Tag WINDOW on the house.
- `PunishWish` param `patrol`: the target (a `soldiers()` pick) is set as `(from_trait as CurfewTrait).captain`.
- `CurfewTrait`: `var wish_keep := {}` (Person -> Structure) kept first in `settle()` (`keep()`); `var captain: Person`, put on a street beat in `_double_beats()` in the first doubled pair, in place of one spare, when he is alive and not already on a beat.
- `curfew_breaker` needs nothing new (PressedWish labels).

- [ ] **Step 1: Tests** (bare world + `CurfewTrait` set up and settled as `test_civ_traits_town._curfew_day` does):
  - `_breaker`: tags CURFEW-BREAKER and PATROL; engaged by a click at 0:00, both men killed -> granted; the door reached -> failed; the clock (`RescueWish.SECONDS` 45.0) -> failed; the breaker killed -> failed.
  - `_window`: after `settle()` the wisher is curfewed in `home`; a cast 3.9 from the house grants it, one at 4.5 does not; the house destroyed with him inside -> he dies (Curfew's fall) and it fails; `places()` holds the house.
  - `_captain`: after `settle()` the captain walks a street beat (`post_group == CurfewTrait.PATROL_GROUP`); killed -> granted; vanished -> failed; label CAPTAIN.
  - `_curfew_night`: `prisoner` forced `curfew` with each of its three as the only option: heard, `notes` empty, 3 wishes.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS;** related `test_civ_traits_town`, `test_trait_wishes`, `test_wish_kinds`, `test_tier2_wishes`, `test_tier4_wishes`.
- [ ] **Step 5: Commit** `feat: trait wishes -- Curfew's three (the breaker, the window, the captain)`.

### Task 5: Religious Night — the first preacher at his stop, ListenersWish, the false preacher, the accused

**Files:** Fill `listeners_wish.gd`; modify `punish_wish.gd`, `src/game/descend/traits/religious_night_trait.gd`, `tests/test_civ_traits_town.gd` (`_religious_walk`: preacher 0 now begins at his stop). Test: `tests/test_trait_wishes_religious.gd`.

**Interfaces:**
- `ReligiousNightTrait`: `setup()` sets the first preacher down at his first stop and starts it preaching (`left = PREACH_STOP`), the others walk as today; `var most_turned := 0` (the most listeners one cast turned at one stop, updated in `on_cast()`); `func preaching() -> bool` (any route still active).
- `ListenersWish`: `const LISTENERS := 3` (= `ReligiousNightTrait.PREACH_TURN`); `choose()` false unless `from_trait` is a heard Religious Night with `preaching()`; granted when `most_turned >= LISTENERS`; failed when `not preaching()`.
- `PunishWish` param `preacher`: the target is one of `from_trait`'s living, preaching preachers, by `rng`.
- `religious_accused` needs nothing new (PressedWish `goal` temple).

- [ ] **Step 1: Tests** (`test_civ_traits_town._church()` / `_sermons()` world):
  - `_first_stop`: after `setup()` and one frame, `preachers[0]` stands within `VigilRoute.ARRIVE` of his first stop with `left > 0`, and calm citizens within `PREACH_PULL` listen by the first `TICK`; the others are walking.
  - `_listeners`: with 5 calm lay citizens at the first stop, a cast in sight on the first frame they listen grants it the same frame; a stop with only 2 listeners turned leaves it open.
  - `_listeners_fail`: every preacher killed -> failed, no error; every preacher called by the rite -> failed.
  - `_false_preacher`: target is one of the trait's preachers, label FALSE PREACHER; killed -> granted (the trait keeps running with the others); vanished -> failed.
  - `_accused`: tags ACCUSED and TEMPLE GUARD; both guards killed -> granted; the Temple's door, the clock, her death -> failed.
  - `_shadow_heretic`: `sermon` (Tier 4, no tags) forced `religious_night` with `[religious_accused]`, seeds 0-49: `heretic` never heard; without traits it is heard at least once.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS;** related `test_civ_traits_town`, `test_trait_wishes`, `test_tier4_wishes`, `test_tier5_wishes`. Refs: `heavy.sh --slots=3 "civ-traits: religious first stop" -- bash tools/dev/refs_check.sh --only='^civ_traits_religious_night_'` (6 rows, expected to move; list the flips in the report).
- [ ] **Step 5: Commit** `feat: trait wishes -- Religious Night's three, and the first preacher starts at his stop`.

### Task 6: Thunderstorm — the bailiff, the husband (ReunionWish escort), the steward

**Files:** Modify `bailiff_wish.gd` (`label`, `home_label` params), `reunion_wish.gd` (escort mode). Test: `tests/test_trait_wishes_storm.gd`.

**Interfaces:**
- `BailiffWish` params `label` (default BAILIFF), `home_label` (default HOME): ordinary `bailiff` reads exactly as today.
- `ReunionWish` escort: `var stage: PressedWish` (made with `def`, so its params give `son_label`/`guard_label` and the barracks goal); `var husband: Person` (`stage.child`); `var home: Vector2` (the wisher's door, snapped walkable as `BailiffWish.choose()` does); `timed()`, `waiting()`, `engage()`, `on_cast()`, `hud_text()` clock and the guard tags come from the stage while it is open. Stage failed -> failed; stage granted -> the husband is sent home every `RETARGET` (not while `RescueWish.turned_man()`); granted within `BailiffWish.HOME_REACH` (1.0) of `home`; his death on the way fails it. Tags HUSBAND, GUARD, HOME.
- `storm_steward` needs nothing new (PunishWish `unseen`).

- [ ] **Step 1: Tests:**
  - `_storm_bailiff`: tags BAILIFF and HOME; engaged at 0:00 and killed -> granted; reaching the door -> failed.
  - `_husband`: engaged at 0:00, both guards killed -> he walks home and it is granted within 60 s; killed on the way -> failed; the barracks door -> failed; the clock -> failed.
  - `_steward`: an unseen kill -> granted; a seen kill -> failed; vanished -> failed.
  - `_storm_night`: `bishop` forced `thunderstorm` with each of its three as the only option: heard, `notes` empty.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS;** related `test_trait_wishes`, `test_wish_kinds`, `test_tier1_wishes` (ordinary bailiff), `test_tier2_wishes`.
- [ ] **Step 5: Commit** `feat: trait wishes -- Thunderstorm's three (the bailiff, the husband, the steward)`.

### Task 7: Dry Wind — RowRuinWish, the blamed man, the fire warden

**Files:** Fill `row_ruin_wish.gd`. Test: `tests/test_trait_wishes_wind.gd`.

**Interfaces:**
- `RowRuinWish`: `const ROW_COUNT := 3`, `ROW_SPAN := 4.0` (most street between two neighbours' footprints), `ROW_ALIGN := 1.0` (most offset of their centres across the street); the builder measures Aldermere and may tune both, keeping at least 3 rows there; `var row: Array[Structure]`; `static func rows(town: Town, taken: Array) -> Array` (every row of 3 `RuinWish.fits(s, "house")` houses, standing, none taken); `choose()` picks one by `rng`; `places()` = the row; granted when all 3 are destroyed; never fails but by the wisher. Tag LORD'S ROW on each standing house (edge).
- `wind_blamed`, `wind_warden` need nothing new (PressedWish labels; GoneWish `from` soldier).

- [ ] **Step 1: Tests:**
  - `_row`: Aldermere gives at least one row; the chosen three are houses, neighbours within `ROW_SPAN`, aligned within `ROW_ALIGN`; two destroyed -> open, the third -> granted; three LORD'S ROW tags, fewer as they fall; never failed after 300 s untouched.
  - `_blamed`: tags BLAMED MAN and GUARD; both killed -> granted; door, clock, his death -> failed.
  - `_warden`: target a free soldier, label FIRE WARDEN; killed, panicked, vanished each grant it; open after 300 s untouched.
  - `_wind_never_fails`: a `prisoner` night forced `dry_wind` with each wish in turn, 120 s with no cast: the wish is still open.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS;** related `test_trait_wishes`, `test_trait_wishes_festival` (GoneWish), `test_wish_kinds`.
- [ ] **Step 5: Commit** `feat: trait wishes -- Dry Wind's three (the lord's row, the blamed man, the fire warden)`.

### Task 8: Bell Under Repair — ScaffoldWish, the workers, the bell metal

**Files:** Fill `scaffold_wish.gd`; modify `fright_wish.gd` (`count`, `label`, `workers` params), `bailiff_wish.gd` (`walkers`, `goal` params), `src/game/descend/traits/bell_repair_trait.gd`. Test: `tests/test_trait_wishes_bell.gd`.

**Interfaces:**
- `BellRepairTrait`: `const SCAFFOLD_FALL := 1.5`; `var scaffold_down := false`; `func tower() -> Structure` (the `art_tag == &"bell_tower"` structure); `func drop_scaffold() -> void`: the climb goes back to the base (`_bell.climb = _base`), the workers' far watch ends, each worker still within `SCAFFOLD_FALL` of his spot dies (`_crowd._field.kill(p, &"collapse", p.ground_pos)`), the trait's SCAFFOLD tag goes. Without a ScaffoldWish nothing of this happens (step 1 untouched).
- `ScaffoldWish`: `var tower: Structure`; `choose()` false unless the tower stands with `hp == max_hp` and is not burning; on the first frame the tower is hit (`hp < max_hp`), burning or destroyed: `drop_scaffold()` and granted; never fails but by the wisher. Tag SCAFFOLD in wish blue (the trait's own SCAFFOLD tag hidden while the wish is open).
- `FrightWish`: params `count` (1), `label` (BULLY), `workers` (targets = `from_trait.people()`, all of them, `count` needed); `var targets: Array` (`target` stays the first); each target latched once frightened; granted when all are latched; failed when any is hurt (`health < Person.HEALTH_CITIZEN`), dies or leaves before that. With no params it behaves exactly as today.
- `BailiffWish` params `walkers` (1), `goal` (`"home"` | `"gate"`): with `walkers 2, goal gate`, `var crew: Array[Person]` (`bailiff` = the first) are two lay citizens, not taken, at least `MIN_WALK` from the gate with a route of at most `MAX_ROUTE`, nearest the bell tower first; the gate is the `City.current().gate_exits()` point nearest the bell tower that gives two. Engaged by a click or a cast within `ENGAGE_REACH` of a carter or the gate; granted when both are dead or turned, or `SECONDS` (50.0) run out with neither at the gate; failed when one is within `HOME_REACH` of it. `hud_text`: `"%s before they reach the gate%s (+%d)"`.

- [ ] **Step 1: Tests** (bare world + `BellRepairTrait` set up, as `test_civ_traits_town._bell` does):
  - `_scaffold`: 1 point of damage to the tower at 0:00 grants it; afterwards `crowd.bell.climb == 8.0` on Prepared, the workers at their spots are dead, the tower stands; a fire on the tower instead grants it too; a tower already damaged -> `choose()` false.
  - `_workers`: both panicked unhurt -> granted; one panicked -> open; one struck (health below `HEALTH_CITIZEN`) -> failed; one killed -> failed, no error; a trait with one worker -> `choose()` false; the ordinary bully wish still grants and fails as in `test_tier2_wishes`.
  - `_carters`: tags CARTER and GATE; neither carter is a worker; engaged, both killed -> granted; `SECONDS` run out with neither at the gate -> granted; one reaches the gate -> failed; both routes at most `BailiffWish.MAX_ROUTE`.
  - `_two_traits`: `heart_of_faith` (Tier 5) forced `festival_night, bell_repair`, each pair of first picks (9) on seeds 1-2: no person in two wishes' `people()`, no Festival wish takes a worker, no Bell wish takes a goer, 3 wishes.
- [ ] **Step 2: FAIL. Step 3: Implement. Step 4: PASS;** related `test_civ_traits_town`, `test_trait_wishes`, `test_tier1_wishes`, `test_tier2_wishes`, `test_wish_kinds`.
- [ ] **Step 5: Commit** `feat: trait wishes -- Bell Under Repair's three (the scaffold, the workers, the bell metal)`.

### Task 9: Fallback audit on Aldermere and the Capital (§4.3, §4.5.3)

**Files:** Create `tools/dev/trait_wish_audit.gd` (SceneTree script); Modify `docs/KAK_Civilization_Traits_Rulings.md` (new §10 "Step 2: trait wishes"); Test: `_capital` in `tests/test_trait_wishes.gd`.

- `trait_wish_audit.gd -- --out=<file.tsv> [--city=aldermere|capital]`: for every Tier 3-5 board mission (`TierBook.MISSIONS[2..4]`), every trait its tags and the town allow (`TraitBook` filters), every option of `trait_options()`, mission seeds 1-3, wish seed `Descent.seed_for(0, id)`: start the night as behaviour_check does (Capital as `--city=capital` runs), force the trait and `forced_trait_wishes = {trait: [that def]}`, write `city, mission, trait, wish, seed, heard|fallback`.
- [ ] **Step 1: Test `_capital`:** a Capital Tier 4 night with each trait forced (traits the Capital's landmarks allow) runs 5 s with no script error; its wish count is `TierBook.wishes(4)` or, when it is less, the ordinary pool ran short (assert on `notes` and the draw).
- [ ] **Step 2: Run the audit** for both cities: `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh --slots=1 "civ-traits: wish audit" -- $G --headless --path . -s res://tools/dev/trait_wish_audit.gd -- --out=<scratch>/audit_<city>.tsv --city=<city>`.
- [ ] **Step 3: Write §10.1** of the rulings doc: every (city, mission, trait, wish) whose first pick can fall back, with the reason (`absent`); any trait wish heard nowhere on Aldermere is a finding for the user (spec §2.1: every trait wish grantable on Aldermere), not tuned away. §10.2: every `Ruling:` the tasks made.
- [ ] **Step 4: Commit** `docs: trait wishes -- the fallback audit on Aldermere and the Capital`.

### Task 10: Reference rows (proof and the moved rows; re-record is the controller's)

**Files:** Modify `docs/KAK_Civilization_Traits_Rulings.md` (§10.3).

- [ ] **Step 1: Which rows move:** all 36 `civ_traits_*` rows (the ordinary draw drops by one or two and the trait wishes reserve people), the six `civ_traits_religious_night_*` also for the first preacher's stop. No other row carries a trait (`traits_mode` defaults to `"none"`; only `--traits` rows force one), so no other row may move.
- [ ] **Step 2: Prove no other row moves:** `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh --slots=3 "civ-traits: wishes unmoved" -- bash tools/dev/refs_check.sh --only='<regex>' | tee <scratch>/unmoved.txt`, the regex = `^(digest|crowd_check|calm)$` plus every `--board` row of `routes_t3.tsv`, `routes_t4.tsv`, `routes_t5.tsv`, `references.tsv` and `capital_*.tsv`, plus `god_t1_warning_` (built with `grep -h -- '--board' ... | cut -f1`). Expected: `bad=0 flips=0`.
- [ ] **Step 3: Run the moved rows:** `... heavy.sh --slots=3 "civ-traits: wishes rows" -- bash tools/dev/refs_check.sh --only='^civ_traits_' | tee <scratch>/civ_rows.txt`. Write §10.3: each row, MISMATCH or OK, its outcome before and after, every FLIP with the cause read from its run (which trait wish was heard, what the bot did); keep the output file's path in the report.
- [ ] **Step 4: Commit** `docs: trait wishes -- the reference rows that move` and stop. The re-record waits for the user's approval of §10.3.
- [ ] **Step 5 (the controller's, after the user's approval):** `bash tools/dev/refs_record.sh <scratch>/civ_rows.txt --checksums --only='^civ_traits_'`, commit with each moved row's reason in the body; then `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/ci.sh --seat=civ-traits --wait` (full suite + every headless reference on GitHub); then land with `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/stage.sh "civ-traits: trait wishes" --tests=test_trait_wishes,test_trait_wishes_ui,test_trait_wishes_festival,test_trait_wishes_curfew,test_trait_wishes_religious,test_trait_wishes_storm,test_trait_wishes_wind,test_trait_wishes_bell,test_civ_traits,test_civ_traits_wiring,test_civ_traits_ui,test_civ_traits_town,test_wishes,test_wish_kinds,test_tier2_wishes,test_tier4_wishes,test_hud --refs='^civ_traits_|^(digest|crowd_check|calm)$'`. Then the Dev Ledger, the board refresh, Discord #ideas post 1577571624755007610 (stays PROGRESS: steps 3-6 remain), memory `kak-civ-traits`, and a "Play - Trait Wishes.bat" in Desktop\KAK Test Builds.
