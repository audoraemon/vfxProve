# Mission Cards + Shared Scaling (Tiers 1-2) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. KAK runs this through the `kak-milestone` skill: sonnet implementers, focused checks per task, landing via `kak-tools/stage.sh`.

**Goal:** At each descent the World Map fans out one mission card per tier the god has reached. A Faith Altar difficulty floor plays older families at a higher tier. The five Tier 1 families get data-driven Tier 2 versions, each passing a six-god gate.

**Architecture:** A data table, `ScaleBook`, holds per-family tier profiles.
- `TierBook.board(id, state, at_tier)` already builds a board mission at any tier. It now hands the profile to each family's board hook, which tunes the director through `m.tune`.
- `GodSlot` keeps one shuffle bag per tier plus a difficulty floor.
- `MissionCards` turns the save into the night's cards (a pure function).
- The World Map draws the fan. `GodNight.def_for` builds the picked card at its played tier, so pay follows on its own.

**Tech Stack:** Godot 4.7.2, GDScript. Tests are `tests/test_*.gd` suites (`static func run(t)`, `t.check(cond, msg)`), registered in `tests/run_all.gd` `SUITES`. Gates use `tools/dev/god_gate.sh`; references use `tools/dev/refs_check.sh`.

**Spec:** `docs/superpowers/specs/2026-12-07-kak-mission-cards-scaling-design.md`. Read it first; the § numbers below are its sections.

## Global Constraints

- Base: `origin/feat/staging` (start from it, per memory kak-heavy-runs-and-landing-queue). Land with `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/stage.sh`. Never push feat/Develop-Main.
- Godot: `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`. After a new `class_name` or in a fresh worktree, run `"$G" --headless --path . --import` first.
- Focused suite: `"$G" --headless --path . -s res://tests/run_part.gd -- --only=<file stem>`. Output `part=… checks=C failures=0` means pass.
- Heavy runs (gates, more than ~20 reference rows, the full suite) go through `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh --slots=N "<seat>: <what>" -- <cmd>`. Use a seat from `kak-tools/seat.sh`. The full suite and references run on GitHub through `kak-tools/ci.sh --wait --seat=<prefix>`.
- **Tier 1 stays byte-identical.** Every existing Tier 1 reference row (`god_t1_*.tsv`, `routes_t1.tsv`, `wishes_t1.tsv`, `references.tsv`, `capital_*.tsv`, `lantern_*.tsv`) must pass unchanged. No task re-records a Tier 1 row.
- Tier tables are unchanged:
  - `TierBook.MULTIPLIERS [1.0,1.5,2.0,2.5,3.0]`, `DP [6,8,10,13,16]`, `CLOCKS [300,330,360,390,420]`, `SLOTS [3,4,4,5,6]`.
  - Pay: believers × multiplier of the played tier; `divine_power = 80×tier + 20×tier×wishes kept` (existing code).
- Altar row (data): `{"key": "difficulty", "name": "MISSION DIFFICULTY", "step": 200, "limit": 4}`.
- Hints and steps stay verbs only. Every power is open. Doing nothing loses. Every wait ≤ 60 s. Idle ≤ 45 s. The bell never loses (Lantern rules).
- Gate bar for the new Tier 2 versions: `--god=<type>:2`, wins 3/3, idle ≤ 45 s, median printed and never judged. The `--one-power` check skips them.
- Scaled versions run in Aldermere only. Elsewhere a card plays at the highest tier the family supports in that town (§2 "Town support").
- Comment style: `##` doc lines in this repo's voice, rulings cited as `(Mission Cards §n)`.

## Review Focus

1. **Old save with a night in progress** (`in_night` set, no `in_night_tier`): resume and forfeit must rebuild the mission at its own tier with no crash. Test in Task 3.
2. **A Tier 2 god whose floor is 2 descending into the Capital:** the Tier 1 family card plays at Tier 1 with `raised == false`, and the Tier 2 card falls back to the retired Omen five as today. Test in Task 4.
3. **Lowering the dial after buying:** `bought["difficulty"] = 1` with the floor set back to 1 shows T1 · T2. Buying again auto-raises to `1 + bought`. The dial never exceeds `difficulty_cap()`. Test in Task 5.
4. **A Hunt due while the fan is open, or after Esc and re-Descend:** only the Hunt card shows. A town other than Aldermere shows no card and refuses as today. Test in Task 6.
5. **Opening the fan twice in one night** (Esc, then Descend again, or quit and reload): the same cards in the same order, and the same played tiers. Test in Task 4.

---

## File map

| File | Responsibility | Task |
|---|---|---|
| `src/game/descend/scale_book.gd` (new, `class_name ScaleBook`) | per-family tier profiles + lookups | 1 |
| `src/game/descend/tier_book.gd` | pass profile to hooks; `_warning(m, p)` | 1 |
| `src/game/descend/{tribute,harvest,lamb,prayers}_board.gd` | `apply(m, p)` signature | 1 |
| `src/game/mission.gd` | `--at-tier=N` launch flag | 2 |
| `tools/dev/behaviour_check.gd`, `tools/dev/routes/god_t2.gd`, `tools/dev/god_gate.sh` | Tier 2 scenarios of Tier 1 families | 2 |
| `src/game/god/god_slot.gd` | per-tier bags, `difficulty_floor`, `in_night_tier`, VERSION 2 | 3 |
| `src/game/god/mission_card.gd` (new, `class_name MissionCard`) | one card's data | 4 |
| `src/game/god/mission_cards.gd` (new, `class_name MissionCards`) | the night's cards | 4 |
| `src/game/god/god_night.gd` | `def_for(…, at_tier)`, draw by tier, bank/forfeit by card tier | 4 |
| `src/game/descend/wish_book.gd` | family keeps own wishes at any tier | 4 |
| `src/game/ui/faith_screen.gd`, `src/game/ui/hub_status.gd` | difficulty row + dial | 5 |
| `src/game/ui/world_map.gd`, `src/game/game.gd` | card fan, pick, `night_tier` wiring, FLOW | 6 |
| `src/game/ui/mission_card_art.gd` (new) | card art lookup + placeholder | 7 |
| `src/game/mission/mission_info.gd` | per-tier info overrides | 8 |
| family directors + `routes/god_t2/<s>_t2.gd` + `refs/god_t2_<s>_t2.tsv` | the five Tier 2 versions | 9-13 |

Order: Tasks 1-3 are groundwork, in sequence. Tasks 4-8 are sequential on one branch. Tasks 9-13 run in parallel worktrees, each branched after Task 2 lands on the plan branch, and merge back. Task 14 lands everything.

---

### Task 1: ScaleBook and profile plumbing

**Files:**
- Create: `src/game/descend/scale_book.gd`
- Modify: `src/game/descend/tier_book.gd:165-245` (`board()`), `:273` (`_warning`)
- Modify: `src/game/descend/tribute_board.gd:8`, `harvest_board.gd:17`, `lamb_board.gd:8`, `prayers_board.gd:9`
- Test: `tests/test_scale_book.gd` (new; add to `tests/run_all.gd` SUITES)

**Interfaces:**
- Produces:
  ```
  class_name ScaleBook
  const PROFILES := {id: {tier: {"card_lines": PackedStringArray, "towns": [..]?, "info": {}?, <knob>: value}}}
  static func profile(id: String, tier: int) -> Dictionary        # {} when none; a copy
  static func card_lines(id: String, tier: int) -> PackedStringArray
  static func top_tier(id: String, town := "aldermere") -> int    # highest tier with a row whose "towns" (default ["aldermere"]) has town; at least TierBook.board_tier(id)
  static func play_tier(id: String, wanted: int, town := "aldermere") -> int   # min(wanted, top_tier(id, town)), never below board_tier(id)
  static func supported(floor: int) -> bool   # every family on TierBook tiers 1..floor-1 has a row at `floor`
  static func knobs(p: Dictionary) -> Dictionary   # p minus card_lines/towns/info
  ```
  Hook signatures: `TierBook._warning(m: MissionDef, p: Dictionary)`, `TributeBoard.apply(m: MissionDef, p: Dictionary)`, and the same for `HarvestBoard`, `LambBoard`, `PrayersBoard`.
- Rows this task writes:
  - Tier 1 rows for the five Tier 1 families: card lines only, e.g. `warning: {1: {"card_lines": ["Three unprotected watchmen", "Unaware town · dawn 5:00"]}}`.
  - Tier 2 rows for the Tier 2 five (`three_omens`, `feud`, `mask`, `usurper`, `trial`): card lines only.
  - **No Tier 2 rows yet for the Tier 1 families.** Tasks 9-13 add them, so `supported(2)` is false until all five land.

- [ ] **Step 1: Write the failing tests** in `tests/test_scale_book.gd`:
  ```
  t.check(ScaleBook.profile("warning", 1).has("card_lines"), "warning has a tier 1 row")
  t.check(ScaleBook.profile("warning", 3).is_empty(), "no tier 3 row")
  t.check(ScaleBook.top_tier("feud") == 2, "a Tier 2 family's top is its own tier")
  t.check(ScaleBook.play_tier("warning", 2) == 1, "no T2 row yet: warning plays at 1")
  t.check(ScaleBook.play_tier("feud", 1) == 2, "never below own tier")
  t.check(not ScaleBook.supported(2), "floor 2 unsupported until the five T2 rows exist")
  t.check(ScaleBook.supported(1), "floor 1 always supported")
  t.check(ScaleBook.knobs({"card_lines": [], "towns": [], "info": {}, "escorts_per_watchman": 1}) == {"escorts_per_watchman": 1}, "knobs strip the display keys")
  # every TierBook tier 1-2 id has a row at its own tier with exactly 2 card lines
  ```
- [ ] **Step 2: Run** `--only=test_scale_book`. Expected: FAIL (ScaleBook unknown).
- [ ] **Step 3: Implement** `scale_book.gd` as above.
- [ ] **Step 4: Thread the profile through `TierBook.board()`.**
  - Compute `var p := ScaleBook.profile(id, tier)` after the tier is settled.
  - Pass `p` to `_warning` and to each `*Board.apply`.
  - A hook installs `m.tune` only when `ScaleBook.knobs(p)` is non-empty. At tier 1 nothing changes.
  - The Tribute hook forces `m.stretch = 1.0` only when `m.tier >= 2` (§5).
- [ ] **Step 5: Run** `--only=test_scale_book`, `--only=test_tier_book`, `--only=test_god_night`. Expected: all pass.
- [ ] **Step 6: Prove Tier 1 is untouched.** Run `bash tools/dev/refs_check.sh --only='god_t1_warning|god_t1_tax' --jobs=3` under `heavy.sh --slots=3`. Expected: every row `ok`, 0 FLIP.
- [ ] **Step 7: Commit** `feat: ScaleBook tier profiles, handed to the board hooks (Mission Cards §5)`.

### Task 2: Launch at a tier + Tier 2 gate scaffolding for the Tier 1 families

**Files:**
- Modify: `src/game/mission.gd:1185-1197` (`def_for`), `:1250-1256`
- Modify: `tools/dev/behaviour_check.gd:490` (`ROUTE_IDS`), `:689-733` (the `--god` branch)
- Modify: `tools/dev/routes/god_t2.gd` (SCENARIOS, FILES, MISSION_IDS, new `AT_TIERS`, `force_layout`)
- Modify: `tools/dev/god_gate.sh` (the `--one-power` loop skips `AT_TIERS` scenarios)
- Create: `tools/dev/routes/god_t2/{warning_t2,tax_t2,harvest_t2,lamb_t2,prayers_t2}.gd`. These are stub policies: they cast nothing, `FILLED := []`, in the same shape as `god_t2/feud.gd`.
- Test: `tests/test_scale_launch.gd` (new)

**Interfaces:**
- Consumes: `ScaleBook` (Task 1).
- Produces:
  - `Mission.def_for(id: String, on_board: bool, state: DescendState, at_tier := 0) -> MissionDef`, passing `at_tier` to `TierBook.board`.
  - `Mission.wanted_tier(args: PackedStringArray) -> int` reads `--at-tier=N` (0 when absent; implies `--board`).
  - `god_t2.gd`:
    - `const AT_TIERS := {"warning_t2": 2, "tax_t2": 2, "harvest_t2": 2, "lamb_t2": 2, "prayers_t2": 2}`
    - `MISSION_IDS` maps them to `warning`, `tax_collector`, `spoiled_harvest`, `lost_lamb`, `first_prayers`.
  - behaviour_check adds `--at-tier=<AT_TIERS[s]>` when it launches such a scenario.
  - Scenario names carry no digits (god_gate.sh greps `"[a-z_]*"`).

- [ ] **Step 1: Write the failing tests:**
  ```
  t.check(Mission.wanted_tier(PackedStringArray(["--at-tier=2"])) == 2, "flag read")
  t.check(Mission.wanted_tier(PackedStringArray()) == 0, "absent is 0")
  var d := Mission.def_for("warning", true, null, 2)
  t.check(d.tier == 2 and d.slots == 4 and is_equal_approx(d.clock, 330.0), "warning at tier 2: tier, 4 slots, 5:30")
  t.check(Mission.def_for("warning", true, null).tier == 1, "no flag: own tier")
  var GT2 = load("res://tools/dev/routes/god_t2.gd")
  for s in GT2.AT_TIERS: t.check(GT2.SCENARIOS.has(s) and GT2.FILES.has(s) and GT2.MISSION_IDS.has(s), "%s wired" % s)
  ```
- [ ] **Step 2: Run** `--only=test_scale_launch`. Expected: FAIL.
- [ ] **Step 3: Implement** the flag, the `def_for` parameter, the behaviour_check pass-through, the god_t2 entries and stubs, and the `--one-power` skip.
- [ ] **Step 4: Run** `--only=test_scale_launch`, `--only=test_god_t2` (if present), `--only=test_mission`. Expected: pass.
- [ ] **Step 5: Smoke-test the launch.** Run `bash tools/dev/gate.sh warning_t2 --god=ruin:2 --wins=3` once. Expected: it runs, plays a 4-slot, 330 s night, and prints a result line. Losing is fine: the stub casts nothing.
- [ ] **Step 6: Commit** `feat: --at-tier launch and Tier 2 gate scenarios for the Tier 1 families (Mission Cards §8)`.

### Task 3: GodSlot per-tier bags, difficulty floor, night tier, save v2

**Files:**
- Modify: `src/game/god/god_slot.gd`:
  - fields at :75-90;
  - `VERSION` at :15;
  - `bag_left`/`bag_mark` at :115-160;
  - `FAITH` at :40;
  - `read`/`write` at :189-300;
  - `buy` at :616.
- Test: `tests/test_god_slot.gd`, `tests/test_god_night.gd` (`_bag_*` cases at :156-344)

**Interfaces:**
- Produces:
  - `var bags := {}`: `int tier -> {"round": int, "played": PackedStringArray}`.
  - `func bag_left(p_tier := 0) -> PackedStringArray`: 0 means `tier`; unplayed ids of that tier's current round, in `bag_order`.
  - `func bag_mark(id: String) -> void` marks the bag of `TierBook.tier_of(id)`. It ignores Hunts, rites and retired ids, and rolls that tier's round when it is full.
  - `var difficulty_floor := 1`.
  - `func difficulty_cap() -> int`: the largest f ≤ `tier` with `ScaleBook.supported(f)` for every step up to f, and f ≤ 1 + `bought.get("difficulty", 0)`.
  - `func set_floor(f: int) -> int` clamps to 1..`difficulty_cap()` and returns the result.
  - `var in_night_tier := 0`: 0 means the mission's own tier.
  - `const VERSION := 2`.
  - `FAITH` gains the difficulty row (Global Constraints). `buy("difficulty")` sets `difficulty_floor = 1 + bought["difficulty"]`, clamped.
  - `faith_refusal("difficulty")` returns `"No mission yet scales past Tier %s"` when the next step is unsupported, and `"Awaken further first"` when the next floor > `tier`.
- Save keys: `bags` (Dictionary), `difficulty_floor`, `in_night_tier`.
  - An old file's `bag_tier`/`bag_round`/`bag_played` load into `bags[bag_tier]`.
  - The old keys are no longer written.

- [ ] **Step 1: Write the failing tests** in `test_god_slot.gd`:
  - `_bags_round_trip`: write a slot with bags at tiers 1 and 2, read it back, and expect equal dictionaries.
  - `_bags_old_file`: `_read_with("oldbag", {"bag_tier": 1, "bag_round": 2, "bag_played": PackedStringArray(["warning"])})`. Expect `bags[1] == {"round": 2, "played": ["warning"]}`, `difficulty_floor == 1`, `in_night_tier == 0`.
  - `_bag_mark_lower_tier`: a tier-2 slot marks `"warning"`. Expect `bag_left(1)` without warning and `bag_left(2).size() == 5`.
  - `_floor_cap`: a tier-2 slot with `supported(2)` false gives `difficulty_cap() == 1` and `faith_refusal("difficulty")` containing `"scales past"`. Use a test seam: `ScaleBook.force_supported := -1` (a static the test sets to 2, then resets to -1).
  - `_floor_buy_and_dial`: with `force_supported = 2`, a tier-2 slot with Faith 1000 buys a step. Expect `difficulty_floor == 2`; `set_floor(1) == 1`; `set_floor(5) == 2`.
  - `_old_in_night`: `_read_with("oldnight", {"in_night": "warning"})` gives `in_night_tier == 0`.
  - Update `_faith_prices` and the `test_faith_hub.gd:65` rows list to include `"difficulty"`.
- [ ] **Step 2: Run** `--only=test_god_slot`. Expected: FAIL.
- [ ] **Step 3: Implement** the fields, the migration, the row, the cap and the dial. Add `static var force_supported := -1` to ScaleBook, used by `supported()` when ≥ 1.
- [ ] **Step 4: Update the `test_god_night.gd` `_bag_*` cases to the per-tier API:**
  - `_bag_tier_change` now asserts that both tiers' bags are kept.
  - Behaviour asserted elsewhere is unchanged.
- [ ] **Step 5: Run** `--only=test_god_slot`, `--only=test_god_night`, `--only=test_faith_hub`, `--only=test_capital_god_night`. Expected: pass.
- [ ] **Step 6: Commit** `feat: per-tier bags, difficulty floor and night tier in the god's save (Mission Cards §4, §9)`.

### Task 4: MissionCards and GodNight at the played tier

**Files:**
- Create: `src/game/god/mission_card.gd`, `src/game/god/mission_cards.gd`
- Modify: `src/game/god/god_night.gd`:
  - `draw`/`draw_hosted` at :144-177;
  - `def_for` at :210;
  - `bank` at :327-341;
  - `forfeit` at :448-460.
- Modify: `src/game/descend/wish_book.gd:48` (`pool_for`)
- Test: `tests/test_mission_cards.gd` (new), `tests/test_god_night.gd`, `tests/test_capital_god_night.gd`, wish tests

**Interfaces:**
- Consumes: `GodSlot.bag_left(t)`, `difficulty_floor`, `in_night_tier` (Task 3); `ScaleBook.play_tier`, `card_lines` (Task 1).
- Produces:
  - `MissionCard`:
    ```
    class_name MissionCard extends RefCounted
    var id: String; var own_tier: int; var tier: int; var raised: bool; var hunt: bool
    ```
    `raised` is `tier > own_tier`.
  - `MissionCards.cards(slot: GodSlot, town := "aldermere") -> Array[MissionCard]`:
    - A Hunt is due: `[hunt card]` in Aldermere, `[]` elsewhere.
    - Otherwise one card per k in 1..`slot.tier`. Skip a tier the town hosts nothing of.
  - `MissionCards.pick(slot: GodSlot, k: int, hosts: Callable) -> String` chooses among `slot.bag_left(k)` the town hosts and `!= slot.last_mission`. The pick is seeded by `hash([slot.seed, k, slot.night, "card"])`. Fallback chain per tier: today's `draw_hosted` fallbacks (any hosted tier mission but the last), then `retired_hosted(k, …)`.
  - `MissionCards.trait_defs(card: MissionCard, slot: GodSlot) -> Array[TraitDef]` returns `[]` while god nights carry no traits (mirrors `Mission._trait_defs`).
  - `GodNight.def_for(slot, id, town := "aldermere", at_tier := 0) -> MissionDef` passes `at_tier` to `TierBook.board`.
  - `GodNight.draw(slot, town)` keeps its signature and returns the **god-tier card's** id: the last card, or the Hunt. Existing callers and FLOW keep working.
  - `bank()`/`forfeit()` call `slot.bag_mark(id)`, which now finds the id's own tier, and clear `in_night_tier`.
  - `WishBook.pool_for(tier, mission_id)`: a family in `MissionWishes` gets its own five at **any** tier (§6.6).

- [ ] **Step 1: Write the failing tests** in `test_mission_cards.gd`:
  - `_one_per_tier`: tier-1 slot → 1 card, `own_tier == 1`. Tier-2 slot → 2 cards with `own_tier` [1, 2].
  - `_floor_raises`: tier-2 slot, `force_supported = 2`, floor 2 → card 1 has `tier == 2` and `raised == true`. Floor 1 → card 1 `tier == 1`.
  - `_unsupported_floor_ignored`: floor 2 with `force_supported = -1` and no warning T2 row → card 1 `tier == 1`.
  - `_capital_not_raised` (Review Focus 2): tier-2 slot, floor 2, town `"capital"` → card 1 `tier == 1` and `raised == false`. Card 2's id is in `TierBook.RETIRED`.
  - `_same_cards_same_save` (Review Focus 5): `cards()` called twice gives equal ids and tiers. A write/read round-trip of the slot gives equal ids too.
  - `_new_night_redraws`: after `bank` of card 2, `slot.night += 1` and both cards are recomputed. Over 20 nights of banking card 2, card 1 shows ≥ 3 distinct ids.
  - `_unplayed_first`: tier-1 slot, bank 4 distinct missions. The next card is the 5th, never played.
  - `_hunt_only`: notice full → one card with `hunt == true` in Aldermere, `[]` in the Capital.
  - `_def_for_tier`: `GodNight.def_for(slot, "warning", "aldermere", 2).tier == 2`.
  - `_pay_follows`: `TierBook.believers(10, 2) == 15` via a def at tier 2. Use the existing `_banked` helper if present; otherwise check `def.tier`.
  - `_family_wishes_any_tier`: `WishBook.pool_for(2, "warning").is_empty()`, i.e. the family's own wishes are used.
- [ ] **Step 2: Run** `--only=test_mission_cards`. Expected: FAIL.
- [ ] **Step 3: Implement** MissionCard, MissionCards, and the GodNight and WishBook changes.
- [ ] **Step 4: Run** `--only=test_mission_cards`, `--only=test_god_night`, `--only=test_capital_god_night`, `--only=test_wish`. Expected: pass. Update `_draw_tier` (:97) to "the god-tier card is tier-2"; its tier-2 assertion still holds for `draw()`.
- [ ] **Step 5: Commit** `feat: the night's mission cards, drawn per tier and played at the floor (Mission Cards §2)`.

### Task 5: Faith Altar difficulty row and dial

**Files:**
- Modify: `src/game/ui/faith_screen.gd`:
  - `rows` at :42;
  - `row_line` at :67;
  - `click` at :82-106;
  - `effect_line` at :111.
- Modify: `src/game/ui/hub_status.gd:113`
- Test: `tests/test_faith_hub.gd`

**Interfaces:**
- Consumes: `GodSlot.buy`, `set_floor`, `difficulty_cap`, `faith_refusal` (Task 3).
- Produces:
  - The difficulty row draws `◀ TIER N ▶` at its right end once a step is bought.
  - A click on ◀ or ▶ calls `_slot.set_floor(floor ∓ 1)` and emits `"bought"`, so Game saves.
  - Keyboard: on the focused row, Left and Right move the dial.
  - `effect_line("difficulty")` returns `"Missions start at Tier %s"` (roman).
  - `HubStatus.faith_affordable` skips the row when `faith_refusal` is non-empty.

- [ ] **Step 1: Write the failing tests:**
  - `_difficulty_row_present`: rows are `["slot","might","clock","respec","difficulty"]`.
  - `_dial_clicks`: with `force_supported = 2`, a tier-2 slot that bought 1 step: click ◀ → floor 1; ▶ → floor 2; ▶ again → 2.
  - `_dial_hidden_unbought`: no ◀ ▶ rects when `bought` lacks the key.
  - `_refusal_line`: `force_supported = -1` shows the "scales past" line.
- [ ] **Step 2: Run** `--only=test_faith_hub`. Expected: FAIL.
- [ ] **Step 3: Implement** the row, dial rects, input and effect line. It must fit the existing layout: a fifth row fits above Back at y=322 (`ROWS_AT (8,52)`, `ROW_SIZE (624,40)`, `ROW_GAP 8`).
- [ ] **Step 4: Run** `--only=test_faith_hub`, `--only=test_hub_status`. Expected: pass. Take one capture with `tools/capture.sh` of the Faith page at 1920×1080 and check the row is readable.
- [ ] **Step 5: Commit** `feat: Faith Altar MISSION DIFFICULTY row with a free floor dial (Mission Cards §4)`.

### Task 6: World Map card fan and Game wiring

**Files:**
- Modify: `src/game/ui/world_map.gd`:
  - `press_descend` at :343;
  - `click` at :430;
  - `_unhandled_input` at :457;
  - `night_lines` at :387;
  - `_draw_ui` at :738;
  - `busy` at :170.
- Modify: `src/game/game.gd`:
  - `_on_world_action` at :1760;
  - Prepare setup at :968;
  - `def_for` calls at :1316, :1425;
  - `in_night` write at :1825-1831;
  - FLOW `_flow_world` at :3519, `_flow_endless` at :3614/:3691, `_flow_lantern` at :3997/:4045.
- Test: `tests/test_world_map.gd`, `tests/test_capital_god_night.gd` (`_world_action` at :323)

**Interfaces:**
- Consumes: `MissionCards.cards`, `MissionCard` (Task 4); `GodNight.def_for(…, at_tier)`.
- Produces:
  - `WorldMap.cards: Array[MissionCard]`, `WorldMap.fan_open: bool`, `WorldMap.focus: int`, `WorldMap.picked: MissionCard` (null until a pick).
  - `func open_fan() -> void`: `press_descend()` calls it instead of emitting. The existing refusals stay.
  - `func pick_card(i: int) -> void` sets `picked`, closes the fan and emits `action("descend")`.
  - Esc closes the fan, not the map. Arrows move `focus`. Enter picks.
  - `night_lines` reads `"Tonight: choose one of %d"`, or keeps the Hunt line.
  - `Game.night_tier: int` is set from `map.picked.tier` in `_on_world_action`. Every `GodNight.def_for(god, mission_id, night_town)` call for the night passes `night_tier`.
  - `god.in_night_tier = night_tier` is written beside `in_night`. A resume reads it back.
  - FLOW helper `_flow_pick_card(i := -1)`: open the fan and pick card i (−1 = last, the god-tier card, which equals `GodNight.draw`).

- [ ] **Step 1: Write the failing tests** in `test_world_map.gd`:
  - `_descend_opens_fan`: Enter on a selected town → `fan_open`, no `"descend"` emitted.
  - `_pick_emits`: `pick_card(0)` → one `"descend"`, `picked.id == cards[0].id`.
  - `_esc_folds_fan`: Esc with the fan open → `fan_open == false`, no `"back"`.
  - `_single_card_tier1`: a tier-1 god's fan has 1 card. Enter picks it.
  - `_hunt_card` (Review Focus 4): notice full → 1 card with `hunt`. Esc then Descend again → still exactly the Hunt card.
  - `_night_lines_choose`: a tier-2 god's lines have `"Tonight: choose one of 2"`.

  In `test_capital_god_night._world_action`: after a pick, expect `mission_id == map.picked.id`, `night_tier == map.picked.tier`, and the screen is PREPARE.
- [ ] **Step 2: Run** `--only=test_world_map`. Expected: FAIL.
- [ ] **Step 3: Implement the fan:**
  - Cards drawn on the `_top` layer over the lower map, centred, sized so 5 fit at 1280×720 (memory kak-ui-resolution).
  - Each card shows the content from Task 7: until then, the name, tier badge and Descend.
  - The fan input runs inside `busy()` handling.
- [ ] **Step 4: Wire Game** (`night_tier`, `def_for` calls, `in_night_tier`) and FLOW (`_flow_pick_card` in the three flows).
- [ ] **Step 5: Run** `--only=test_world_map`, `--only=test_capital_god_night`, `--only=test_god_night`, `--only=test_game`. Expected: pass.
- [ ] **Step 6: Run FLOW alone** on a quiet, plugged-in machine (memory flow-needs-quiet-machine), under `heavy.sh` exclusive: `"$G" --path . --audio-driver Dummy --scene res://scenes/game.tscn -- --flow-test 2>&1 | grep -a "FLOW result"` (as `land.sh:41`). Expected: a FLOW result line with 0 failures.
- [ ] **Step 7: Commit** `feat: mission cards fan out over the World Map; the night plays the picked card's tier (Mission Cards §3)`.

### Task 7: Card content and placeholder art

**Files:**
- Create: `src/game/ui/mission_card_art.gd` (`class_name MissionCardArt`)
- Modify: `src/game/ui/world_map.gd` (card drawing)
- Test: `tests/test_world_map.gd`

**Interfaces:**
- Consumes: `ScaleBook.card_lines`, `TierBook.TYPES`, `MissionInfo.entry(id)` purpose line (or `def.goal`), `TierBook.multiplier`, `MissionCards.trait_defs`.
- Produces:
  - `MissionCardArt.texture(id: String) -> Texture2D` returns `assets/cards/<id>.png` when it exists. Otherwise it returns a crop of `assets/descend/{day|night}_far.png`, tinted per `TierBook.type_of(id)`, cached.
  - `WorldMap.card_text(card: MissionCard) -> Dictionary` with keys `type`, `name`, `badge` ("TIER II"), `raised` ("▲ raised from I" or ""), `goal`, `lines` (2), `pay` ("Believers ×1.5 · Divine Power ×1.5"), `traits` (Array[TraitDef]).

- [ ] **Step 1: Write the failing tests:**
  - `_card_text_raised`: a tier-2 card for warning with `raised` → badge "TIER II" and raised "▲ raised from I".
  - `_card_text_pay`: a tier-1 card's pay is "Believers ×1 · Divine Power ×1"; a tier-2 card's is "×1.5".
  - `_card_lines_two`: `lines.size() == 2` for every TierBook tier 1-2 id.
  - `_trait_band_empty`: `traits.is_empty()` on a tier-2 card. The band rect keeps its height: `card_rect(i).size.y` is equal across a T1 and a T3 card.
  - `_art_fallback`: `MissionCardArt.texture("warning") != null` with no `assets/cards`.
- [ ] **Step 2: Run** `--only=test_world_map`. Expected: FAIL.
- [ ] **Step 3: Implement** `card_text`, the art lookup, and the card drawing per §3: art, type, name, badge, raised tag, goal, 2 lines, reserved trait band, pay, DESCEND. The Hunt card uses Lantern colours.
- [ ] **Step 4: Run** the tests. Take captures of a tier-1 and a tier-2 god's fan at 1280×720 and 1920×1080, and check by eye that the text fits.
- [ ] **Step 5: Commit** `feat: card content, pay line, trait band and placeholder art (Mission Cards §3, §7)`.

### Task 8: Mission Info Panel per-tier overrides

**Files:**
- Modify: `src/game/mission/mission_info.gd` (`entry` at :134)
- Test: `tests/test_mission_info.gd`, `tests/test_info_panel.gd`

**Interfaces:**
- Consumes: `ScaleBook.profile(id, tier)["info"]`.
- Produces: `MissionInfo.entry(id: String, tier := 0) -> Dictionary`. When the profile has `info`, its per-section lines replace the `BOOK` lines key by key. Callers pass the night's `def.tier`.

- [ ] **Step 1: Write the failing test:** `_tier_override`. Put a temporary profile row in `ScaleBook` through a test seam (`ScaleBook.extra_rows`, a static Dictionary merged over `PROFILES`, reset after). Expect the overridden section text in `entry(id, 2)`, and `entry(id, 1)` unchanged.
- [ ] **Step 2: Run** the panel suite. Expected: FAIL.
- [ ] **Step 3: Implement** the override and pass `def.tier` at the panel's call site.
- [ ] **Step 4: Run** the panel suite. Expected: pass.
- [ ] **Step 5: Commit** `feat: Mission Info Panel reads the tier profile's lines (Mission Cards §6.6)`.

---

### Tasks 9-13: the five Tier 2 versions (parallel worktrees)

Each task follows the same shape.

**Files (per family `<s>` / mission `<id>`):**
- the family's director (below);
- its board hook;
- `ScaleBook.PROFILES[<id>][2]`;
- `tools/dev/routes/god_t2/<s>_t2.gd` (the policy);
- `tools/dev/refs/god_t2_<s>_t2.tsv`;
- a `forced_layout` static plus a case in `god_t2.force_layout`;
- the family's tests.

**Shared steps:**
- [ ] **Step 1: Write the failing tests** (in the family's rework suite: `test_starfall.gd`, `test_tribute_rework.gd`, `test_broken_harvest_rework.gd`, `test_lost_lamb_rework.gd`, `test_first_prayers_rework.gd`):
  - At tier 1 the director's knobs equal today's values.
  - At tier 2 they equal the profile's values.
  - The family-specific behaviour below.
  - Doing nothing loses at tier 2.
- [ ] **Step 2: Run** the family suite. Expected: FAIL.
- [ ] **Step 3: Implement the knobs** as "tuned or default". A field reset in `_begin`/`_plan` must keep a tuned value. A const count becomes a var initialised from the const. Write the profile's Tier 2 row: knobs, `card_lines`, `info`.
- [ ] **Step 4: Prove Tier 1 is untouched.** Run `refs_check.sh --only='<s>'` over every Tier 1 file that names the scenario (`god_t1_<s>`, `routes_t1`, `wishes_t1`, `capital_*`, `lantern_*`). Expected: all `ok`, 0 FLIP.
- [ ] **Step 5: Write the six policies** `act_<type>` in `god_t2/<s>_t2.gd` with the Tier 1 + Tier 2 keys. Start from the Tier 1 policy in `routes/god_t1/<s>.gd` and add work against the new layer.
- [ ] **Step 6: Run the gate:** `heavy.sh --slots=6 "<seat>: <s>_t2 gate" -- bash tools/dev/god_gate.sh --only=<s>_t2 --jobs=6`. Expected: `god_gate tier=2 pass=6/6 none_lost=1/1 PASS`. If a god fails, fix its policy before tuning any number (kak-milestone "Common mistakes"). Tune within §6.0 only.
- [ ] **Step 7: Record the reference rows** for the scenario (seeds 1-3 × 6 gods + none) into `tools/dev/refs/god_t2_<s>_t2.tsv` with `refs_record.sh`.
- [ ] **Step 8: Commit** `feat: <Mission> at Tier 2 — <GDD line> (Mission Cards §6.n)`. Collect any `Ruling:` lines in the commit body.

#### Task 9: The Warning at Tier 2 (§6.1)
- Director: `src/game/mission/starfall_director.gd` (`_begin` :82, `_draw_layout` :108) plus `WarningDirector`.
- Knob: `escorts_per_watchman` (default 0; T2 1). Each escort stands at the watchman's post from 0:00 and follows his run. Reuse the `MaskDirector` warded-run pattern (`mask_director.gd:7,18,74`) or `AssassinateDirector._appoint_guards` (`assassinate_director.gd:257`).
- A watchman's death seen by his escort relays, through the existing seen-kill rule.
- Tests:
  - `_t2_escorts_spawn`: 3 escorts at tier 2, 0 at tier 1.
  - `_t2_escort_follows`: an escort stays within 2.5 tiles during the run.
  - `_t2_escort_sees_kill`: a kill next to a live escort relays.
- Profile row: `{"escorts_per_watchman": 1, "card_lines": ["Each watchman runs with an escort", "Organized town · dawn 5:30"]}`.

#### Task 10: The King's Tribute at Tier 2 (§6.2)
- Director: `src/game/mission/tribute_director.gd` (`_init` :96, `_plan` :100-145).
- Knobs:
  - `teams` (3/4): add a 4th row to `STARTS`, `TRIBUTE_ROUNDS` and `COINS`, vetted walkable.
  - `guards_per_collector` (0/1), via the `_add_quarry` 4th argument.
  - `coin_total` (100/130) and `quota` (60/80), with the `QUOTAS` draw scaled by `coin_total / 100`.
- Tests:
  - `_t2_four_teams`.
  - `_t2_guards`: 1 guard per collector.
  - `_t2_quota`: 80 of 130.
  - `_t1_stretch_unchanged`: tier-1 stretch stays as today.
- Profile row: `{"teams": 4, "guards_per_collector": 1, "coin_total": 130, "quota": 80, "card_lines": ["Four collection teams, each guarded", "Organized town · dawn 5:30"]}`.

#### Task 11: The Broken Harvest at Tier 2 (§6.3)
- Director: `src/game/mission/harvest_board_director.gd` (`_begin` :90-98), `harvest_director.gd:110-168`.
- Knobs:
  - `granaries` (3/4): a 4th granary near a second farm district; pick `FARM_FIELD` dwellings and vet them.
  - `crew_choices` gains a 4-granary set.
  - `quota`: the `QUOTA` const becomes a var, scaled with the stock.
- Tests:
  - `_t2_four_granaries_two_districts`: two granaries are ≥ 12 tiles from the other two.
  - `_t2_quota_scaled`.
- Profile row: `{"granaries": 4, "card_lines": ["Two farm districts, more carters", "Organized town · dawn 5:30"]}` plus the tuned `quota`.

#### Task 12: The Lost Lamb at Tier 2 (§6.4)
- Director: `src/game/mission/lamb_board_director.gd`: a multi-charge pass replacing `charges[0]` and the single `charge` accessor (:967, :1014, :1038). Reuse `EscortDirector._appoint_charges` (:222) and `out_count` (:270). Searchers come from `EscortDirector._hunt()` (:179, :749).
- Knobs: `faithful` (1/3), `need` (1/2), `searchers` (false/true), `hunt_at`, `hunt_size`.
- Each faithful draws its own start from `STARTS` with no two the same, and uses the Tier 1 departure rules.
- Win and loss: `EscortObjective.need = 2`. The night is lost once two can no longer get out. A banner warns after the first death or permanent capture.
- Tests:
  - `_t2_three_faithful_distinct_starts`.
  - `_t2_two_out_wins`.
  - `_t2_two_dead_loses`.
  - `_t2_warning_after_first_loss`.
  - `_t2_searchers_on`.
  - `_t1_single_charge_unchanged`.
- Profile row: `{"faithful": 3, "need": 2, "searchers": true, "card_lines": ["Three faithful, organized searches", "Organized town · dawn 5:30"]}`.

#### Task 13: First Prayers at Tier 2 (§6.5)
- Director: `src/game/mission/prayers_board_director.gd`, `first_prayers_director.gd` (`_begin` :122, shrine raised :181-187).
- Knobs:
  - `shrine_raised_at_start` (true/false).
  - `shrine_spots` (3 drawn hidden spots; vet from `BrokenLanternsDirector.SHRINE_SPOTS`).
  - `shrine_patrol` (0/2).
  - `rebuilds` (0/1).
  - `need` becomes tuned-or-default (3).
- Behaviour:
  - A shrine-keeper, tagged DO NOT KILL, walks ≤ 30 s to a drawn spot and raises the shrine in ≤ 20 s.
  - Worship counts only at a raised shrine.
  - A patrol guard who sees worship tears the shrine down. The keeper raises it once more at another spot.
  - The keeper's death before raising, or a second tear-down, is a loss.
  - A banner warns before a patrol reaches a shrine in use.
- Tests:
  - `_t2_no_shrine_at_start`.
  - `_t2_keeper_raises_within_50s`.
  - `_t2_seen_worship_tears_down`.
  - `_t2_one_rebuild`.
  - `_t2_second_teardown_loses_warned`.
  - `_t2_keeper_death_loses_warned`.
  - `_t1_shrine_unchanged`.
- Profile row: `{"shrine_raised_at_start": false, "shrine_patrol": 2, "rebuilds": 1, "card_lines": ["No shrine yet: raise one in secret", "Organized town · dawn 5:30"]}`.

---

### Task 14: Integration and landing

- [ ] **Step 1: Merge** the five family branches into the plan branch, one at a time, running each family's focused suite after its merge.
- [ ] **Step 2: Check support is now real.** With all five Tier 2 rows present, `ScaleBook.supported(2)` is true without the test seam. Add `_supported_two` to `test_scale_book.gd`, run it, and expect a pass.
- [ ] **Step 3: Run the full suite and every reference on GitHub:** `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/ci.sh --wait --seat=<prefix>`. Expected: 0 FAIL, 0 MISMATCH. The only new rows are the five `god_t2_*_t2.tsv` files.
- [ ] **Step 4: Run FLOW alone** on a quiet, plugged-in machine. Expected: 0 failures.
- [ ] **Step 5: Land:**
  ```
  bash /c/BURIN_NITRO/Godot/GIT/kak-tools/stage.sh "<seat>: mission cards + T2 scaling" --tests=scale_book,scale_launch,god_slot,god_night,mission_cards,capital_god_night,faith_hub,world_map,mission_info,<family suites> --refs='god_t2_.*_t2|god_t1_' --gate=warning_t2,tax_t2,harvest_t2,lamb_t2,prayers_t2
  ```
- [ ] **Step 6: Write the after-landing records:**
  - The Dev Ledger: tasks, idea, release (memory kak-dev-ledger).
  - The #ideas post "Additional Design Scope from GPT": add a note that Mission Selection is done (keep the post OPEN; the rest of the addendum is not built).
  - A rulings doc `docs/KAK_Mission_Cards_Rulings.md` collecting every `Ruling:` line.
  - A play launcher `Desktop\KAK Test Builds\Play - Mission Cards.bat` (memory test-bat-files).
- [ ] **Step 7: Report** the follow-ups: painted card art (10 paintings, Codex imagegen); Capital Tier 2 layouts of the Tier 1 families; traits on god nights so the card band fills; a quiet-machine bench.
