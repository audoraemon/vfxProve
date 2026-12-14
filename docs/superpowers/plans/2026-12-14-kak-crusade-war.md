# KAK Crusade War Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to
> implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Process: `.claude/skills/kak-milestone/SKILL.md`
> (sonnet implementers, dispatch through `implementer.md`, no full code here, touched references per task, everything else at landing).

**Goal:** A town at 90% or more draws Halcyon's crusade after a two-night warning; the next night in that town is a battle on a new War
Field outside its gate, where the town's believer militia (1 per 5 believers, cap 200 figures in all) fights a host three times its size on its own and the god
turns it with powers; a win holds the town (Faith, veterans, the next crusade in 5 nights), a loss drops it to 50%.

**Architecture:** The War Field is a *pocket* `CityDef` (`WarFieldCity`, id `crusade_field`), the Cube's way of playing outside a town
(`City.POCKETS`), built from pure data (`WarField` layout with NightVariety lists, `CrusadeMuster` sizes, `WarUnits` table). A
`CrusadeDirector` runs the battle with `WarSquad` (director-owned Persons on two `side`s, no town duties), `WarMorale`, `WarSanctum`
(Sanctified Ground), `WarRam` (a `DummyEnemy` the powers can hit) and `WarShots` (batched streaks). `Conquest`/`GodSlot` gain the
crusade timer and veterans; `GodNight`/`MissionCards`/`Game` route the besieged town's night to the crusade as the Hunt's is routed;
`WorldMap`/`HubStatus`/`ResultsScreen` show it. Person and the powers gain neutral hooks only the director sets.

**Tech Stack:** Godot 4.7.2 (Forward+), GDScript. Tests `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check(cond, msg)`,
`t.near(a, b, eps, msg)`), registered in `tests/run_all.gd` `SUITES`. Director tests build a headless world as the Cube's
`tests/test_cube_director.gd` does (City.use(pocket), Town.build, WalkGrid, Crowd.setup, Rules.setup, a `rules.caster` stub,
`def.make_director()`).

**Spec:** `docs/superpowers/specs/2026-12-14-kak-crusade-war-design.md` (§ numbers below are its; rulings CW1-CW28 in its §13).

## Global Constraints

- Work only in this worktree (`C:\BURIN_NITRO\Godot\GIT\vfxProve-crusade`, branch `feat/crusade-war`); never push; landing
  (`kak-tools/stage.sh` onto `feat/staging`, full references on GitHub, FLOW at promote) is NOT part of this plan.
- Commands: `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`. After a new `class_name` or test file:
  `timeout 900 $G --headless --editor --path . --import >/dev/null 2>&1` (twice in a fresh worktree, memory `godot-class-cache-import`).
  Focused: `$G --headless --path . -s res://tests/run_part.gd -- --only=<stem>` (expect `failures=0`). Suite before each commit, through
  the lock: `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "crusade: suite" -- bash tools/dev/run_suite_parallel.sh 8` (expect
  `failures=0`; seat `crusade` claimed with `kak-tools/seat.sh`). References: `bash tools/dev/refs_check.sh --only='<regex>'` (expect
  `bad=0`).
- **No existing reference checksum moves.** Every new hook has a neutral default; only the War Field sets it. A pocket guard or a Person
  hook that moves a town row is a bug in the hook.
- No new god power, no new ability (spec §1, §8). Field rules only.
- **Mission rules** (memory `kak-mission-design-lessons`, spec §0): every timed wait <= 60 s; doing nothing loses 3/3; idle <= 45 s per
  play run; the scripted player wins >= 2/3 per god type on seeds 1-3; pooled median of wins 180-240 s (judged, CW25); stages not seals;
  opposition spread more than two night Silent Doom radii (3.2) apart; no luck (fixed squads, spawns, orders, schedule; NightVariety
  at setup only); no hidden losses (warnings, countdown tags, edge arrows); win checks before loss checks (CW11). Tune the scripted
  policy before tuning any opposition number down.
- Exact spec copy: goal `Drive the crusade from <town> before dawn`; steps `Break the ram`, `Break their spirit`, `Fell the Champion`,
  `Hold the gate`; banners and lines as spec §3.2, §6.1-§6.4 give them. Mission text never names a power (`MissionVerbs`,
  `MissionPlaystyles` tests).
- Scripted and windowed runs use `user://test_*` files only, never `kak_save.cfg` / `kak_settings.cfg`.
- Both Might modes keep working (`GodNight.draft`, `--god-draft`; `tests/test_god_draft_switch.gd` green).
- Art: greybox and stand-in designs until Task 12; Task 12 runs only once the PixelLab atlas exists. Sounds: existing cues only.
- No class named `Battlefield` (taken by `src/game/battlefield.gd`); the new map's classes are `War*` (CW18).
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Every `Ruling:` line (spec §13 and any made while
  building) goes into `docs/KAK_Crusade_War_Rulings.md` (created in Task 1).

## Review Focus

Inputs the spec implies that no feature test would hit on its own. Each has its test in the owning task.

1. **Old saves and odd saves:** a file with no `crusade_at`/`veterans` keys; an unknown town in them; a `crusade_at` in the past (a save
   left while besieged); veterans above a third of the host. Load clamps and drops; besieged stays besieged. *Task 1.*
2. **Two towns besieged at once, a Hunt due at the same time, Awaken while besieged.** The Hunt first, the other town normal, Awaken
   unchanged. *Task 2.*
3. **Abandoning the crusade after its clock started**, quitting the game mid-battle and loading: a loss (50%) once, never twice, and
   `in_night` cleared. *Task 2.*
4. **The winning strike lands in the step the gate breaks** (Champion killed by the blow that also lets the 8th ram strike land; the last
   crusader of morale killed as our morale hits 0). Won. *Task 7.*
5. **A town below 50% besieged** (it fell under 90% inside the warning window, then lost believers): a loss leaves it where it is, never
   raises it. *Task 1.*
6. **A power cast whose area straddles a Sanctified ring:** figures outside die, inside are spared, the priest (outside) dies and the
   ring lifts in the same step. *Task 6.*
7. **The ram's crew all killed with no new crew left:** the ram stands for the rest of the battle; the gate tag says so; doing nothing
   now loses by dawn or morale, never silently. *Task 6, Task 7.*
8. **Every reference row unchanged** after Person/PeopleArt/MissionDirector hooks (Tasks 4, 6, 8). *Each task's reference step.*

## Numbers (first guesses from the spec unless marked; tuned only in Task 13, in the order given there)

| Name | Value | Spec |
|---|---|---|
| `CRUSADE_PERCENT` / `WARN_NIGHTS` / `CRUSADE_EVERY` / `FALL_PERCENT` | 90 / 2 / 5 / 50 | §3.1, §4 |
| `BELIEVERS_PER_SOLDIER` / `HOST_MIN` / `ODDS` / `FIGURES_CAP` | 5 / 8 / 3.0 / 200 (host cut to 50) (user, Q1) | §5.1 |
| `CRUSADE_FAITH` | 20 x tier | §4 |
| Veterans kept | survivors, at most floor(H / 3) | §4, §5.3 |
| Halcyon shares | pike 12%, crossbow 14%, knights 7% (>= 2), flagellants 9%, priests 3 (4 at C >= 90), bearers 3, crew 4, Champion 1 + guard 6, footmen the rest | §5.2 |
| Militia shares | spear 50% (veterans taken from it), archer 25%, brawler rest, Prophet 1 | §5.3 |
| Unit health / blow / reach / swing | spec §5.2-§5.3 tables | §5 |
| `DAWN` | 300 s + `GodSlot.extra_clock()` | §6.1 |
| Stage times | brawlers 20 s, bolts 30 s, knights 45 s, second wave 120 s, Champion 150 s or crusade morale <= 50 | §6.1 |
| Crusade morale | per death 60 / C; bearer -12; priest -6; ram wrecked -20; fleeing counts half | §6.2 |
| Our morale | per death 70 / H; Prophet -25; gate blow -3; Champion within 6: -0.5/s; god kill within 10 of our host +0.5 | §6.2 |
| Morale warnings / `LEAVE_MORALE` | 40, 20 (repeat 10 s) / 30 | §6.2, §5.4 |
| Sanctum | `CHANT_GAP` 30 s, `CHANT_SECONDS` 5, `RING_R` 4.0, `RING_AHEAD` 3.0, `RING_SECONDS` 25, heal 0.1/s | §6.3 |
| Ram | `RAM_PACE` set so unhindered it is at the gate at ~200 s; `RAM_BLOWS` 3; crew 4, rolls with >= 2; `NEW_CREW_SECONDS` 20; `NEW_CREWS` 2 | §6.4 |
| Gate | `GATE_BLOWS` 8, `RAM_STRIKE` 4 s (gate falls ~230 s unhindered) | §6.4 |
| Bearer / Prophet aura | r 6; x1.25 / x1.2 blow | §5.2, §5.3 |
| Champion | health 8, blow 1.2, 3 power wounds | §5.2 |
| Field | 80 x 48, pocket `crusade_field`, DAY or NIGHT 50/50 per crusade (user, Q6) | §9 |
| Battle symbol on the World Map | crossed swords, ~1.2 s clash loop while besieged; still during the countdown (user, Q2) | §3.2 |
| Squad look / figure retarget | 0.25 s staggered / Person's 0.6 s | §11 |
| Frame budget | peak median <= 110% of Aldermere's quiet bench; 1% low > 60 fps; draw calls <= Aldermere's | §11 |

## Where the spec and the code differ (read before Tasks 2, 4 and 8)

- `GodNight.def_for()` moves any def whose `city` is not the played town into that town (`god_night.gd:213-214`,
  `MissionBook.in_city()`). The crusade's `city` is the pocket; it must branch before that line, as `_rite_def()` does at :191-192.
- `Person._fight_step()` strikes within the constant `FIGHT_REACH` (`person.gd:196`, :2797). Ranged units need a per-person reach;
  the default must be the constant so no town fight changes.
- `Person` picks its design from `(soldier, role, corps, look)` only (`person.gd:3716-3717`). War units need a named design with
  `STAND_INS` fallback; the default (empty name) keeps today's choice.
- Raise the Dead's risen are Visitors hunting "the nearest living" (`raise_the_dead.gd:6-15`). On the field they must skip our side:
  a director hook asked by the zombie's target pick, neutral `false`.
- `Conquest.bonus()` (`conquest.gd:85`) counts every conquered town; a besieged one must not count (CW4).
- The people atlas cell is 24 px (`make_people_atlas.py` `CELL`); the mounted knight and 32 px Champion need 48 px (CW23, Q7).
- At 1 per 5 (user, Q1) Aldermere at 90% is 39 vs 117 (156); the Capital hits the 200 cap (50 vs 150). Every battle is 150-200 figures, so
  the frame budget is proven at 200 (Task 13), not at Aldermere's size.
- `GodNight.look_for()` (`god_night.gd:67`) rolls DAY at 35% and fixes rites to NIGHT; the crusade needs its own 50/50 branch (Q6).

## Parallel lanes

| Lane | Tasks | Needs |
|---|---|---|
| A (save and night) | 1 -> 2 | none |
| B (map) | 3 | none |
| C (figures) | 4 -> 5 -> 6 | none |
| Join | 7 | 3, 5, 6, 14 (2 not needed: the dev tab and behaviour_check start the battle by id) |
| After 7, in parallel | 8, 10, 11 | 7 (10 also 2) |
| Then | 9 | 8 |
| Side colours (after 5; before 7 merges its HUD bars, or 7 reads its API) | 14 | 4, 5 |
| Any time after 4, when the atlas exists | 12 | 4 |
| Last | 13 | all |

Tasks 1, 3 and 4 can start at once in three worktrees or three implementers on this one (they touch disjoint files except
`tests/run_all.gd`, merged by hand).

---

### Task 1: Crusade timer, veterans and the muster (data and save) (review)

Spec: §3.1, §4, §5.1-§5.3, §13 CW1, CW2, CW4, CW6, CW7, CW9.

**Files:**
- Modify: `src/game/god/conquest.gd`, `src/game/god/god_slot.gd` (fields beside :105-110, read :278-287, write :325-327).
- Create: `src/game/god/crusade_book.gd`, `src/game/war/crusade_muster.gd`, `src/game/war/war_units.gd`,
  `tests/test_crusade_plan.gd`, `tests/test_crusade_muster.gd`, `docs/KAK_Crusade_War_Rulings.md` (spec §13 copied, then appended).

**Interfaces:**
- Produces on `GodSlot`: `var crusade_at := {}` (town String -> the god night it arrives, int), `var veterans := {}` (town -> int).
  Read drops unknown towns and non-ints, clamps veterans to 0..`CrusadeMuster.veteran_cap(town)`; write always writes both. No version bump.
- Produces on `Conquest`: `const CRUSADE_PERCENT := 90`, `WARN_NIGHTS := 2`, `CRUSADE_EVERY := 5`, `FALL_PERCENT := 50`;
  `static func crusade_ready(slot, town) -> bool`; `static func nights_to_crusade(slot, town) -> int` (-1 none planned);
  `static func besieged(slot, town) -> bool` (planned and `<= 0` left); `static func crusade_state(slot, town) -> String`
  (`""`, `"held"`, `"warned"`, `"besieged"`); `static func plan_crusades(slot) -> PackedStringArray` (towns newly planned; CW1, CW2);
  `static func hold(slot, town, survivors: int) -> Dictionary` (CW6: timer = night + CRUSADE_EVERY, veterans kept);
  `static func fall(slot, town) -> Dictionary` (CW7: believers to min(count, floor(pop * 50%)), veterans 0, timer cleared);
  `bonus()` and `conquered_towns()` skip besieged towns (CW4).
- Produces `class_name CrusadeBook` (static): `const ID := "crusade"`, `const FIELD := &"crusade_field"`, `CRUSADE_FAITH := 20`,
  `static func is_crusade(id: String) -> bool`, `static func muster_for(slot: GodSlot, town: String) -> CrusadeMuster`.
- Produces `class_name CrusadeMuster extends RefCounted` (pure): `static func make(town: String, believers: int, veterans: int) -> CrusadeMuster`;
  fields `town, host (H), crusade (C), veterans, units: Dictionary` (unit id -> count, both sides), `static func veteran_cap(town) -> int`,
  `func squads(side: int) -> Array[Dictionary]` (`{"unit", "count", "role"}`, 8-12 each except knights, priests, bearers, champion, crew).
- Produces `class_name WarUnits` (static): unit ids `H1..H9`, `F1..F5` as named constants; `static func stats(unit) -> Dictionary`
  (`health, blow, reach, swing, pace, fearless, aura`), `static func design(unit) -> String` (the roster's design name),
  `static func stand_in(unit) -> String` (an existing design, spec §10).

- [ ] **Step 1: Write the failing tests.**
  `test_crusade_plan.gd`: 90% plans arrival at night + 2, 89% plans nothing; a planned crusade below 90% is called off only beyond the
  warning; `crusade_state` walks held -> warned -> besieged as nights pass (nights played in another town count); `hold` resets to +5 and
  keeps veterans capped; `fall` sets 50% (floor), never raises a town already lower, clears veterans and the timer; opened towns stay
  open after a fall (Capital stays open with Aldermere at 50%); `bonus()` skips a besieged 100% town; a save round-trips both keys; an
  old save (no keys) loads empty; an unknown town and a string count are dropped; veterans over the cap are clamped.
  `test_crusade_muster.gd`: Aldermere 198 believers -> H 39, C 117; Capital 385 -> H 50, C 150 (capped); 30 believers -> H 8 (HOST_MIN),
  C 24; H + C never above 200; the unit counts sum exactly to H
  and C; every squad 8-12 apart from the named singles; priests 3 below C 90, 4 at or above; veterans never more than floor(H/3) and
  taken from the spearmen.
- [ ] **Step 2: Run** both. Expected: FAIL (not declared).
- [ ] **Step 3: Implement.** No node, no RNG anywhere in these files.
- [ ] **Step 4: Run** both plus `test_conquest`, `test_god_slot`. Expected: `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|warning_none_1|lamb_play_1)$'`: all OK. Suite. Commit
  `feat: the crusade timer, veterans and the muster (Crusade War data)`.

Ruling: CW-P1 - The timer is stored as the absolute god night of arrival, so a save left while besieged stays besieged on load.

### Task 2: The besieged town's night is the crusade (night wiring) (review)

Spec: §3.2, §4, CW3-CW8. Needs Task 1.

**Files:**
- Modify: `src/game/god/god_night.gd` (`draw_hosted` :153, `def_for` :190, `bank` :309, `forfeit` :432), `src/game/god/mission_cards.gd`
  (:9), `src/game/game.gd` (`awaken_target` :1701 unchanged in behaviour but tested; `_on_world_action` :1769; `_abandon_night` :1825),
  `src/game/mission/mission_book.gd` (a `crusade()` def frame and a `war_missions()` list beside `rite_missions()` :284; never on the
  board, the campaign or `dev_missions()`; reachable from the DEV tab like the rite).
- Create: `tests/test_crusade_night.gd`.

**Interfaces:**
- Consumes: Task 1's `Conquest.besieged`, `hold`, `fall`, `plan_crusades`, `CrusadeBook`.
- Produces: `GodNight.draw(slot, town)` returns `CrusadeBook.ID` for a besieged town unless a Hunt is due (CW5);
  `MissionCards.cards(slot, town)` gives the crusade card alone for a besieged town (`MissionCard.make(ID, tier, tier, false)` with a
  `crusade` flag the World Map reads); `GodNight.def_for(slot, ID, town)` branches before :213 to `_crusade_def(slot, town)`
  (the muster from Task 1 on the def, `city = CrusadeBook.FIELD`, the god's pool, Might and clock, `lantern = ""`);
  `GodNight.look_for(slot, CrusadeBook.ID)` rolls DAY or NIGHT 50/50 from `hash([slot.seed, slot.night, slot.last_town, "crusade", "look"])`
  (CW17, Q6), consuming no other stream;
  `GodNight.bank()` routes `CrusadeBook.is_crusade(id)` to `_bank_crusade(slot, town, cast, outcome)` returning bank()'s keys plus
  `"crusade": {"town", "won", "faith", "veterans", "percent_before", "percent", "next_in"}`; `forfeit()` routes an open crusade to
  `_forfeit_crusade(slot)` (a loss, same key). Every bank and forfeit ends with `Conquest.plan_crusades(slot)` (all night kinds,
  rites included) and returns `"crusades_planned"`.
- Produces on `MissionDef`: `var muster: CrusadeMuster = null` (neutral; only the crusade sets it).
- Outcome contract the director fills (Task 7): `outcome["crusade"] = {"won": bool, "survivors": int, "reason": String}`.

- [ ] **Step 1: Write the failing test** `test_crusade_night.gd`: a besieged Aldermere draws `crusade` and deals one card; the Capital
  at the same time draws as usual; both besieged give each its own crusade card; a due Hunt draws the Hunt in Aldermere and the
  besieged Capital draws "" (as today); the next night after the Hunt draws the crusade; Awaken's target is unchanged by a siege;
  `def_for(slot, "crusade", "capital")` has `city == &"crusade_field"`, the Capital's muster (H 50, capped), the god's Might and `lantern == ""`;
  bank won: night +1, Faith `20 x tier` + `MAIN_DP x tier` DP + the conquered bonus, Notice unchanged, `last_mission` and bags
  unchanged, town held with next crusade in 5, veterans capped; bank lost: town 50%, veterans 0, no DP; forfeit with `in_night ==
  "crusade"`: the same as lost, once (a second forfeit with `in_night == ""` changes nothing); `plan_crusades` runs after an ordinary
  night that lifts a town to 90%.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.** `Game._on_world_action` needs no change if `map.picked` carries the crusade card; check `night_town` and
  `last_town` are the besieged town so `forfeit()` (`slot.last_town`) and `bank()` read it.
- [ ] **Step 4: Run** it plus `test_god_night`, `test_mission_cards`, `test_hunt*`, `test_god_flow` (or the suites that cover draw,
  bank, forfeit and Awaken; grep `GodNight.bank`), `test_god_draft_switch`. Expected: `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|hide_faithful_none_1|warning_none_1)$'`: OK. Suite. FLOW is not needed
  (no FLOW step changes). Commit `feat: a besieged town's night is the crusade (draw, cards, bank, forfeit)`.

Ruling: CW-P2 - The crusade's card is a `MissionCard` with a `crusade` flag; it shows the town's tier as its tier and no "raised" badge.

### Task 3: The War Field pocket, greybox (review)

Spec: §9, CW17 (DAY/NIGHT, Q6), CW18. Independent.

**Files:**
- Modify: `src/game/town/city.gd` (`POCKETS` :10 gains `&"crusade_field"`; `by_id` :54).
- Create: `src/game/war/war_field.gd`, `src/game/town/cities/war_field_city.gd`, `src/game/war/war_field_art.gd`,
  `tests/test_war_field.gd`.

**Interfaces:**
- Produces `class_name WarField extends RefCounted` (pure data): `map := Rect2(-40, -24, 80, 48)`; vetted lists `ROADS` (3 polylines camp
  -> gate), `FORDS` (2), `KNIGHT_FLANKS` (north, south; each a charge line to the hill), `PRIEST_FORMATIONS` (3: which squad each priest
  and bearer walks with, and its depth), `CHAMPION_REARS` (2); `static func drawn(v: NightVariety) -> WarField` (draws in that fixed
  order) and `static func fixed(picks: Array) -> WarField`; reads `road() -> PackedVector2Array`, `ford() -> Rect2`, `stream() ->
  Array[Rect2]`, `hill() -> Rect2`, `wood() -> Rect2`, `camp() -> Rect2`, `gate_at() -> Vector2`, `gate_front() -> Vector2`, `wall() ->
  Rect2`, `host_line() -> PackedVector2Array` (our spear line), `archer_spots() -> Array[Vector2]`, `squad_starts() -> Array[Vector2]`,
  `champion_start() -> Vector2`, `knight_line() -> PackedVector2Array`, `west_edge() -> float`.
- Produces `class_name WarFieldCity extends CityDef`: `id()` `&"crusade_field"`, `pocket()` true, `fixed_look()` -1 (the look is the night's roll, Q6; check `Mission.pick_look` honours a pocket with no fixed look, the
  Cube always had one), `citizens()` 0,
  `soldiers()` 0, `wishes()` false, `districts()` [], `structures()` [], `town_ambience()` false, `long_steps()` true, `blockers()`
  (stream except the ford, wood edge trees as small rects, the wall, the camp's tents), `roads()` (the drawn road), `look_grade()` and
  `look_lights()` for both looks (NIGHT: moonlight, camp fires, wall torches; DAY: clear, slightly warm; if `CityDef.look_grade()` cannot
  see the look, add a neutral look argument or read the active look, the implementer's choice, recorded as a Ruling), `pocket_art()` -> `WarFieldArt`, `place(name)` (`&"gate"`, `&"ford"`, `&"hill"`,
  `&"camp"`). Because the layout depends on the night's draw, `WarFieldCity.new(field: WarField)`; `City.by_id(&"crusade_field")`
  builds the default (`WarField.fixed([0, 0, 0, 0, 0])`) and the director re-reads the drawn field (Task 7) before the grid is used.
  The implementer checks when `Crowd.setup` reads the city versus when `NightVariety.of(crowd, ...)` is available and picks the clean
  order (the Cube had no variety; Tier 2 directors that vary layouts show the pattern); record the choice as a Ruling.
- Produces `class_name WarFieldArt extends Node2D`: greybox ground (grass, road, stream, ford, hill shading, wood canopy, tents, wall
  and gatehouse with the town's name banner) in at most a handful of batched draws (one `_draw` per layer or a MultiMesh; never one node
  per piece); `set_town(name: String)`; `set_gate(blows_left: int)` (cracks drawn).

- [ ] **Step 1: Write the failing test** `test_war_field.gd`: `City.IDS`, `City.ids()` and `Conquest.towns()` unchanged; `City.has(&"crusade_field")`;
  every `WarField` choice (walk every combination with `fixed`) gives one walkable region (WalkGrid finds the road connected camp ->
  ford -> gate), the hill reachable, the knight line on open ground, squad starts and the Champion start on open ground inside the camp,
  priests and bearers in each formation more than 3.2 apart at their start; `drawn()` with seeds 1-3 gives the same field twice per seed
  and covers at least two different roads over the three seeds; `look_for` for the crusade is stable for one slot and night, and over
  200 nights of a fixture slot lands DAY 40-60% (it is 50/50, not the town's 35%); a headless pocket world on this city has no Citadel, no citizens, no
  soldiers, Suspicion off; the field builds and its grade applies in both DAY and NIGHT; the art node's draw-call count in the whole-field view is at most 12 (count with the rendering server's
  `get_rendering_info` in a short windowless check, or count draw layers if headless cannot measure).
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** it plus `test_cube_pocket`, `test_cube_city`, `test_city`. Expected: `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|cube_t1_none_1)$'`: OK. Suite. Commit
  `feat: the War Field, a pocket ground outside the town's gate (greybox)`.

### Task 4: War figures: named designs, reach, sides, streaks (placeholder sprites) (review)

Spec: §5, §10, §11, CW20, CW22, CW24. Independent.

**Files:**
- Modify: `src/game/crowd/person.gd` (design pick :3716-3717; `_fight_step` :2753 reach; a fight-blow multiplier read in the swing),
  `src/environment/art/people_art.gd` (`STAND_INS` :39 gains the 13 war designs; `design_for` :110 takes a wanted name),
  `src/fx/death/raise_the_dead.gd` or the zombie kit it uses (`DeathParts.zombie`) for the target pick hook,
  `src/game/mission/mission_director.gd` (neutral hooks).
- Create: `src/game/war/war_shots.gd`, `tests/test_war_figures.gd`.

**Interfaces:**
- Produces on `Person`: `var design_wanted := ""` (empty = today's choice; else `PeopleArt.design_named(design_wanted, soldier)`,
  which falls back through `STAND_INS` then the soldier/citizen fallback); `var fight_reach := FIGHT_REACH`; `var blow_scale := 1.0`
  (the aura multiplier, applied where the swing calls `hurt`); `var draw_scale := 1.0` (Champion and knights 1.4 until the big atlas);
  `var shot_layer: WarShots = null` (when set and `fight_reach > 1.0`, each swing adds a streak from self to target). Defaults leave
  every town person byte-for-byte as today.
- Produces on `PeopleArt`: `static func design_named(name: String, soldier: bool) -> String`.
- Produces on `MissionDirector`: `func spares_from_risen(_p: Person) -> bool` (false), `func risen_side() -> int` (0). The zombie's target
  pick skips anyone the director spares (CW20).
- Produces `class_name WarShots extends Node2D`: `add(from: Vector2, to: Vector2, kind: int)` (arrow or bolt), drawn in one `_draw`
  per frame, each streak lives 0.25 s; a ring buffer capped at 64.
- Consumes: `WarUnits.design`, `WarUnits.stand_in` (Task 1) only through data passed in; Task 4 does not depend on Task 1 code (it
  takes the 13 names as strings).

- [ ] **Step 1: Write the failing test** `test_war_figures.gd`: a Person with `design_wanted = "crusader_footman"` wears `escort` while the
  atlas lacks the design, and its own design once a fixture manifest has it (use `PeopleArt` test seam or a fixture manifest path); empty
  `design_wanted` picks exactly today's design for every role and corps; two Persons on sides 1 and 2 with `FightRule.OTHER_SIDE`
  fight, side-0 bystanders are never picked; a fighter with `fight_reach = 7` strikes from 6 units and adds one streak per swing to a
  `WarShots`; `blow_scale = 1.25` hurts by 1.25 x blow; a risen zombie under a director that spares side 1 never targets a side-1
  person while a side-2 one is within reach; `WarShots` never holds more than 64 and draws in one call.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.** No allocation per frame in the Person draw path; no material per Person (CW22; Task 14 gives all war figures one shared material).
- [ ] **Step 4: Run** it plus `test_person*`, `test_people_art*`, `test_raise*` (grep the suites that cover these files). Expected:
  `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|calm|gates|fire|lamb_play_1|capital_tax|hide_faithful_death_play_1|cube_t1_death_play_1)$'`:
  all OK (Person and the risen are shared code). Suite. Commit `feat: war figures: named designs with stand-ins, reach, streaks, sides`.

### Task 5: Squads and morale, headless (review)

Spec: §5.2-§5.4, §6.2, CW12, CW28. Needs Task 4 (and Task 1's data; if Task 1 is not merged yet, build against its interface and merge
before Step 4).

**Files:**
- Create: `src/game/war/war_squad.gd`, `src/game/war/war_morale.gd`, `tests/test_war_squad.gd`, `tests/test_war_morale.gd`.

**Interfaces:**
- Produces `class_name WarMorale extends RefCounted` (pure): `var ours := 100.0`, `var theirs := 100.0`; `setup(host: int, crusade: int)`;
  `crusader_died()`, `militia_died()`, `bearer_fell()`, `priest_fell()`, `prophet_fell()`, `ram_wrecked()`, `gate_struck()`,
  `champion_near(delta: float)`, `god_kill_near_host()`, `fled(n: int)` / `rallied(n: int)` (half a death each way); `routed_theirs() ->
  bool`, `routed_ours() -> bool`; `warning() -> String` ("" / `OUR HOST WAVERS` / `OUR HOST WILL BREAK`).
- Produces `class_name WarSquad extends RefCounted`: `static func make(d: MissionDirector, side: int, spec: Dictionary, at: Vector2,
  index: int) -> WarSquad` (spawns its Persons through `Crowd._add_person` / `add_soldier` as `CubeParty._spawn` does at
  `cube_party.gd:194`: `post_group = -1`, `corps = NONE`, `side`, stats from `WarUnits`, `design_wanted`, `tabard_tint` per side,
  `fearless`); `enum Order { MARCH, HOLD, CHARGE, SHOOT, GUARD, CREW, ROUT }`; `order(o: Order, target: Variant)`; `step(delta: float)`
  (looks every 0.25 s, staggered by index; members take formation slots around the squad's centre and fight `OTHER_SIDE` within
  `engage`); `members() -> Array[Person]`; `alive() -> int`; `centre() -> Vector2`; `fled() -> int`; `aura(p: Person) -> float` (bearer
  or Prophet within 6). No RNG.
- Consumes: Task 4's Person hooks; Task 1's `WarUnits.stats`.

- [ ] **Step 1: Write the failing tests.** `test_war_morale.gd`: every row of the spec §6.2 numbers; 60% of C killed alone routs them;
  70% of H routs us; fled counts half and rallied gives it back; no regeneration over 60 s idle; warnings at 40 and 20.
  `test_war_squad.gd` (headless pocket world on `WarFieldCity`): a squad of 10 spawns in formation, marches the road and holds the
  line; two opposing squads of 10 meet and fight to a result within 60 s with deaths on both sides; a fearless squad does not panic
  under a fear call; a ranged squad halts at its reach and shoots; a squad's figures take no town duty (no `post_group`, no guard job);
  the same seed gives the same deaths twice (no luck).
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** both plus `test_war_figures`, `test_war_field`. Expected: `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check)$'`: OK. Suite. Commit `feat: war squads and morale (headless)`.

### Task 6: The ram, our gate and Sanctified Ground (review)

Spec: §6.3, §6.4, §8, CW13-CW16, CW21. Needs Task 5.

**Files:**
- Create: `src/game/war/war_ram.gd`, `src/game/war/war_sanctum.gd`, `tests/test_war_ram.gd`, `tests/test_war_sanctum.gd`.
- Modify (neutral hooks only if the existing ones do not reach): `src/game/mission/mission_director.gd` (`why_not` :161 already
  exists; `blight_target` :344 / `blight_takes` :350 exist; add `ember_target(at) -> Vector2` (INF) and `lift_refusal(at) -> String`
  ("") only if Ember and Skylift have no director hook today; the implementer greps first).

**Interfaces:**
- Produces `class_name WarRam extends DummyEnemy`: registered in the crowd's `EnemyField` so powers find it; `die(kind, source)`
  overridden to count one blow and stay alive until `RAM_BLOWS` (the `EnemyField.kill` contract at `enemy_field.gd:137`: alive after
  `die` = spared); `crew: Array[Person]`; `step(delta)` rolls along `WarField.road()` while >= 2 crew are beside it; `wrecked() -> bool`;
  `at_gate() -> bool`; `gate_left() -> int`; `new_crew_in() -> float` (-1 when none is coming); signals `blow_taken`, `wrecked`,
  `gate_struck(left)`, `gate_broken`. Held still while inside a Leaving Is Prohibited zone (`Crowd.in_law` or the zone's own query).
- Produces `class_name WarSanctum extends RefCounted`: `add_priest(p: Person, squad: WarSquad)`; `step(delta)` (chant cycle);
  `rings() -> Array[Dictionary]` (`{"at", "r", "left"}`); `in_ring(at: Vector2) -> bool`; `chant_left(p) -> float`;
  `refusal(at: Vector2) -> String` (`SANCTIFIED GROUND - STRIKE ITS PRIEST` or ""); `spares(p: Person, kind: StringName) -> bool`
  (true inside a ring for any kind but `&"frenzy"`), set as each crusader's `deathless` with `deathless_all` false.
- Consumes: Task 5's squads and morale; Task 3's road and gate.

- [ ] **Step 1: Write the failing tests.** `test_war_ram.gd`: unhindered the ram reaches the gate at 200 +- 10 s and breaks it after 8
  strikes 4 s apart; two Smite kills on it leave it rolling, the third wrecks it; a melee blow never hurts it; with crew below 2 it stops
  and a new crew arrives after 20 s, at most twice, then it stands for good; Blight and Ember can take it (through the director hooks);
  Skylift aimed at it is refused with `TOO HEAVY TO LIFT`; inside a Leaving Is Prohibited circle it does not move.
  `test_war_sanctum.gd`: a priest chants 5 s (count visible) then a ring of 4.0 lies 3.0 ahead for 25 s; a cast aimed inside is refused
  before Might is paid and no cooldown starts (`Rules.refusal` path); an area cast straddling the edge kills figures outside, spares
  those inside, kills the priest standing outside, and the ring lifts the same step; melee kills inside a ring; crusaders inside heal
  0.1/s; three priests in every `PRIEST_FORMATIONS` choice are more than 3.2 apart when their rings first fall.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** both plus `test_war_squad`. Expected: `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|lamb_play_1|cube_t1_ruin_play_1)$'`: OK. Suite. Commit
  `feat: the ram, our gate and Sanctified Ground`.

### Task 7: CrusadeDirector: the battle (review)

Spec: §6, §7.1, §0 clarity, CW10, CW11, CW19, CW31, CW32. Needs Tasks 3, 5, 6 and 14.

**Files:**
- Create: `src/game/mission/crusade_director.gd`, `src/game/mission/crusade_objective.gd`, `tests/test_crusade_director.gd`.
- Modify: `src/game/mission/mission_book.gd` (`crusade()` gets `director = CrusadeDirector`, objectives, `camera_at` the field's
  centre with the whole field in view, intro banner `HALCYON'S CRUSADE`); `src/game/mission.gd` (the outcome's `"crusade"` key from the
  director's `report()`; `--bench` calls `CrusadeDirector.bench()` beside the Cube's at :289-291).

**Interfaces:**
- Produces `class_name CrusadeDirector extends MissionDirector`: `enum Phase { BATTLE, WON, LOST }`; `_begin()` draws the field
  (`WarField.drawn(NightVariety.of(crowd, "crusade"))`), musters from `def.muster` (a dev or behaviour_check run with none musters
  Aldermere at 198 believers, CW25), spawns every squad, the ram and the Prophet, wires `WarSanctum`, `WarMorale`, `WarShots`;
  `step(delta)` runs the stage table (spec §6.1) on the battle clock, morale feeds, warnings, then win checks, then loss checks;
  `tags()` (ram with `GATE n` and `NEW CREW n`, Champion, each priest with `SANCTIFYING n`, each bearer, our Prophet; all edge-arrowed);
  `hud_rows()` / `strip_rows()` (both morale bars, gate blows, host counts, `DAWN m:ss`); `why_not(key, at)` (Sanctum refusal, the ram
  lift refusal); `blight_target`, `blight_takes`, `spares_from_risen` (our side), `risen_side`; `lost_reason()` (`gate`, `routed`,
  `dawn`); the morale bars in the side colours and turned/raised figures registered with `WarMarks` (Task 14's API); `report()` adds `{"won", "survivors", "reason"}`; `music_mood()` (`&"battle"`); `bench()` (no win or loss, both hosts
  refilled to peak, the whole field in view).
- Produces `class_name CrusadeObjective extends Objective`: the goal row and the four verb-only steps, ticked as routes complete.

- [ ] **Step 1: Write the failing test** `test_crusade_director.gd` (headless pocket world, seeds 1-3): doing nothing loses on all three
  seeds by `gate` between 210 and 250 s (never by dawn); killing the Champion with a direct `EnemyField.kill` x3 at 0:10 wins at once;
  breaking morale through scripted kills of bearers, priests and 60% of C wins; the Champion rides at 150 s or as soon as crusade
  morale <= 50; the knights' banner names the drawn flank; banners and HUD lines are the spec's exact words; in the step where the
  Champion's third wound and the gate's 8th strike land together the result is won (Review Focus 4); no timed wait in the director
  over 60 s (assert on its constants); every tag with a countdown counts down each second; every moving tag has `edge` true; with the
  crew gone and no new crew the gate tag says the ram stands, and the run still ends (dawn or morale), never hangs; no RNG drawn
  anywhere but the field draw (stub `NightVariety` and assert the crowd's `_rng` state is unchanged by `_begin`).
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.** Director-owned people only; nothing reads the town's duties. Mission text through `MissionVerbs`.
- [ ] **Step 4: Run** it plus Tasks 3-6 suites, `test_mission_verbs`, `test_mission_playstyles`, `test_mission_info` (the Info Panel
  must not error on the new id; its entry is Task 10). Expected: `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check|cube_t1_none_1)$'`: OK. Suite. Commit `feat: the Crusade battle director`.

Ruling: CW-P3 - A run with no muster on its def (DEV tab, behaviour_check) musters Aldermere at 198 believers and 0 veterans.

### Task 8: Every power on the War Field (audit and field rules) (review)

Spec: §8, CW13, CW20, CW21. Needs Task 7. Parallel with Tasks 10 and 11.

**Files:**
- Modify: `tools/dev/behaviour_check.gd` (a `--scenario=crusade --case=probe --god=<type>:<tier>` audit like the Cube's `_cube_probe`
  at :5827: each learned key cast at the ram, a squad in the open, a squad in a ring, a priest, the Champion, our own line; one line per
  cast with what happened), the power files only where the audit shows misbehaviour, through director hooks with neutral defaults.
- Create: `tests/test_crusade_powers.gd`.

**Interfaces:**
- Consumes: the director's hooks from Task 7. Produces only field rules (spec §8 table) and any new neutral hook the audit forces, each
  with a test.

- [ ] **Step 1: Run the probe** for all six types at tier 1 and at the highest tier `GodTree` fills (every key at least once). Save the
  table to the rulings doc. Any power that kills our own militia by its own rules is fine (the god's choice) but must be listed.
- [ ] **Step 2: Write failing tests** for each misbehaviour found and each spec §8 row: the risen ignore side 1; Whisper's attack order
  takes a crusader foe; Discord on a squad counts its figures fled; Leaving Is Prohibited holds the ram; Skylift refuses the ram and
  lifts the Champion; flagellants and the Champion ignore fear; a killing power on the ram counts one blow.
- [ ] **Step 3: Implement** the field rules (hooks, not power rewrites).
- [ ] **Step 4: Run** it plus every suite of a power file touched. Expected: `failures=0`.
- [ ] **Step 5: References**: the rows of every power file touched (for example `cube_t1_.*_play_1|hide_faithful_.*_play_1|lamb_play_1`);
  all OK. Suite. Commit `feat: every power checked on the War Field (field rules)`.

### Task 9: God routes, bot policies, the gate and references (review)

Spec: §0, §7.2, CW25. Needs Task 8.

**Files:**
- Create: `tools/dev/routes/crusade.gd` (no class_name, preloaded like `routes/cube_t1.gd`), `tools/dev/crusade_gate.sh` (the shape of
  `cube_gate.sh`: one type per call, `--judge`), `tests/test_crusade_routes.gd`.
- Modify: `tools/dev/behaviour_check.gd` (scenario `crusade`, cases `none`, `play`, `probe`; `--muster=capital` for the report-only
  capped size; `--look=day|night` as the Tier 2 gate passes it), `tools/dev/refs/references.tsv` (42 new rows: both looks).

**Interfaces:**
- Produces in `routes/crusade.gd`: `const FILLED := ["ruin", "passage", "veil", "decree", "death", "dominion"]`, `static func act(type,
  bc, ctx) -> String`, `static func act_none(bc, ctx) -> String`, `static func state(bc, ctx) -> String`; per-type routes as spec §7.2,
  each working the opposition as a player would (lead moving targets, wait for a priest to leave his ring cover, recast on cooldown, never
  a filler cast to dodge idle).
- Produces gate lines `crusade_gate tier=1 pass=K/6 none_lost=K/3 median=S PASS|FAIL`; PASS iff every type wins >= 2/3 in each look (DAY and NIGHT, Q6) with idle <= 45 s,
  none lost 6/6 (3 seeds x 2 looks), and the pooled median of winning runs is 180-240 s (judged, CW25). `--muster=capital` runs print and are never judged.
- Produces reference rows `crusade_{day,night}_none_{1,2,3}` and `crusade_{day,night}_<type>_play_{1,2,3}` (42) with `--scenario=crusade
  --case=... --seed=N --look=<day|night> --god=<type>:1 --dev-tree`, recorded with `tools/dev/refs_record.sh`, outcome column filled.

- [ ] **Step 1: Write the failing test** `test_crusade_routes.gd`: every type's policy uses only `GodTree.keys_for(type, 1)`; no policy
  keeps a filler cast; `act_none` casts nothing; policies read only what the world shows (no director internals beyond tags and public
  reads).
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement** the policies, the scenario and the gate script.
- [ ] **Step 4: Gate** through the lock, one type per call:
  `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh --slots=3 "crusade: gate <type>" -- bash tools/dev/crusade_gate.sh --type=<type> --save=<dir> [--with-none]`
  then `--judge=<dir>`. Each `--type` call runs both looks (6 play runs; split per look with `--look=` if a call would pass 10
  minutes). Expected PASS. A FAIL is fixed in the policy first; only then a number, in Task 13's order, with the change and the
  reason in the rulings doc.
- [ ] **Step 5: References** record the 42 rows, then `refs_check.sh --only='^crusade_'`: `bad=0`. Suite. Commit
  `feat: Crusade routes for all six gods, the gate and references`.

### Task 10: World Map, hub, Prepare, Info Panel and results (review)

Spec: §3.2, §4, CW3, CW4, CW33 (the battle symbol, user Q2). Needs Tasks 2 and 7. Parallel with Tasks 8 and 11.

**Files:**
- Modify: `src/game/ui/world_map.gd` (`spot_state` :320 gains `"besieged"`; `info_lines` :484 the plate lines of spec §3.2;
  `night_lines` :501 `The crusade: <town>`; `card_text` the crusade card's type `Crusade`, goal and pay line; a red banner over a besieged
  spot; the **crossed-swords battle symbol** beside the spot: `func battle_symbol(id) -> Dictionary` (`{"shown": bool, "animated": bool,
  "phase": float}`), animated (two swords clash in a ~1.2 s loop: apart, strike, spark, settle) while besieged, still while warned, none
  when held or with no crusade; drawn procedurally in the map's layer through the `piece()` art hook (`map/swords` when painted), in
  the 640 x 360 design units, placed so it never covers the spot's name ribbon or the plate), `src/game/ui/hub_status.gd` (`crusade_line()` beside `hunt_line()` :88), `src/game/ui/god_chamber.gd` (the hub shows it),
  `src/game/ui/results_screen.gd` (a crusade plate beside the Hunt's lines :462; ending titles `THE CRUSADE IS BROKEN`, `THE GATE IS
  BROKEN`, `THE HOST BREAKS`, `THE CRUSADE HOLDS THE FIELD`), `src/game/ui/prepare_screen.gd` (briefing from the def; no loadout
  change), `src/game/mission/mission_info.gd` (an entry for `crusade` per the Mission Info Panel's how-to; live pictures of the ram,
  a ring, the Champion), `src/game/game.gd` FLOW (a besieged-town step only if FLOW covers the World Map's Hunt step; else none).
- Create: `tests/test_crusade_ui.gd`.

- [ ] **Step 1: Write the failing test** `test_crusade_ui.gd`: the plate says each line of spec §3.2 at 5, 2, 1 and 0 nights;
  `battle_symbol()` is none when held, still at 2 and 1 nights, animated at 0 (its phase advances with `_process` time and wraps at the
  loop length), shown for each besieged town when two are, never for a sealed or locked spot, and its rect stays inside the frame and
  off the name ribbon at the four window sizes; a besieged
  100% town shows `Besieged: pays no Faith` and no conquered seal; Descend on it opens a fan of one crusade card; the hub line matches;
  the results plate for a win and a loss (percent before and after, veterans, Faith, Divine Power, next crusade); the Info Panel opens
  on the crusade without error; the four window sizes of `test_world_map` hold for the new banner.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement** in the existing UI theme; no new font or layout system.
- [ ] **Step 4: Run** it plus `test_world_map`, `test_hub_status`, `test_god_chamber`, `test_results*`, `test_mission_info*`. Expected:
  `failures=0`.
- [ ] **Step 5: References** `--only='^(digest|crowd_check)$'`: OK. Suite. If FLOW was touched, FLOW alone on a quiet machine (memory
  `flow-needs-quiet-machine`). Commit `feat: the crusade on the World Map, the hub, Prepare, Info and results`.

### Task 11: Sounds from the existing library (no review)

Spec: §2 (cues), §6.1. Needs Task 7. Parallel with Tasks 8 and 10.

**Files:**
- Create: `src/game/war/war_sound.gd`, `tests/test_war_sound.gd`.
- Modify: `src/game/mission/crusade_director.gd` (signals to `WarSound`), `src/audio/level_sound.gd` only if the field needs its
  ambience row (wind, distant camp).

**Interfaces:**
- Produces `class_name WarSound extends Node` (look and listen only, like `CubeSound`): march start `msn_fanfare`; knights' charge
  `msn_knights`; a bearer's fall `msn_standard`; a priest's chant `msn_chant` (positional, quiet); ram strike `msn_knock`; our morale
  warning `msn_dismay`; win `msn_cheer`; the melee bed `msn_mob` scaled by engaged figures (one voice, never one per figure); music
  `&"battle"` with its chase stems while the Champion rides. No new sound file.

- [ ] **Step 1: Write the failing test**: each director signal plays its cue once; voices stay under the mixer's cap with 200 figures
  fighting; no cue on a headless bench.
- [ ] **Step 2-4:** run, implement, run with `test_cube_sound`-style suites. Expected: `failures=0`.
- [ ] **Step 5:** Suite. Commit `feat: the crusade's sounds from the existing library`.

### Task 12: Import the PixelLab war atlas (blocked until the art exists) (review)

Spec: §10, CW22, CW23. Needs Task 4. Runs whenever the PixelLab session delivers.

**Files:**
- Modify: `tools/dev/make_people_atlas.py` (the clip-name map of spec §10: attack/strike/thrust/chop/shoot/flail/cleave/charge -> `swing`,
  gallop/run -> `run`, chant -> `pray`; a `--cell=48 --out=war` mode for the big designs), `src/environment/art/people_art.gd` (a second
  manifest and atlas for 48 px designs; `info()` carries the cell), `src/game/crowd/person.gd` (`draw_scale` back to 1.0 for designs the
  atlases hold), `src/game/war/war_ram.gd` (the ram's object sheet: roll, hit, wrecked), `src/game/war/war_units.gd` (drop stand-ins
  the atlas now holds).
- Create: `assets/pixellab/people/frames/<design>/...` (imported), `assets/pixellab/war/atlas.png` + `manifest.json`,
  `tests/test_war_atlas.gd`.

- [ ] **Step 1:** Read the delivered folders; list per design which clips and directions exist; anything missing keeps its stand-in.
- [ ] **Step 2: Write the failing test**: the key-green check (Task 14, CW29) passes for every Halcyon and militia design; every war design resolves to itself; every clip the director asks for has frames in all four
  facings (mirrors counted); the big atlas's cell is 48; town designs and their frame rects are unchanged (the people manifest's existing
  entries byte-equal).
- [ ] **Step 3:** Pack, implement. **Step 4:** run it plus `test_people_art*`. **Step 5:** `refs_check.sh` on the rendered rows that
  draw people, if any, else `digest|crowd_check`; Suite. Commit `art: the PixelLab war atlas imported`.

### Task 13: Bench, tuning and the play-test launcher (review: opus milestone review follows)

Spec: §11, CW25, CW27. Needs every task.

**Files:**
- Modify: numbers only, in their files; `docs/KAK_Crusade_War_Rulings.md` (every tuned number with its reason).
- Create: `Desktop\KAK Test Builds\Play - Crusade War.bat` (memory `test-bat-files`; a dev slot file under `user://test_*` with
  Aldermere at 90% and the crusade at the gates, so the player lands on the World Map with the crusade card).

- [ ] **Step 1: Bench** on a quiet, plugged-in machine with `--always-on-top`, nothing else running (memory `kak-m1-perf-debt`):
  `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "crusade: bench" -- bash tools/dev/land.sh --bench-only --bench=HEAD
  --pairs="crusade:crusade warning:warning" --extra="--muster=capital"` (the 200-figure cap: 50 vs 150, the binding size since the
  user's 1-per-5 answer, Q1), once with `--look=day` and once with `--look=night` (the grades differ), plus Aldermere's 156 for the
  record. Read median frame, 1% low and draw calls. Expected within CW27 at 200 figures in both looks. Every battle is now 150-200
  figures, so this is the milestone's main risk: if Task 5's squad test already shows Person cost scaling badly, bench early (after
  Task 7) rather than waiting for Task 13. Over budget: profile first (CPU vs draw calls), cut figure cost before figure count, re-bench.
- [ ] **Step 2: Tuning order** (only if the gate or the bench asks): the policy first; then stage times; then morale per death; then ram
  pace and gate blows; then unit blows and health; never the spread of priests and bearers (opposition is work). Each change re-runs the
  gate of the affected types and re-records only the `crusade_*` rows.
- [ ] **Step 3: Full gate** `crusade_gate.sh` all six types + judge: PASS. Report-only Capital runs printed.
- [ ] **Step 4: Launcher** written and opened once to check it reaches the crusade card.
- [ ] **Step 5:** Suite; `refs_check.sh --only='^(crusade_|digest|crowd_check)'`; commit `tune: the crusade's numbers; bench; play-test launcher`.
  The milestone's opus review, one fix wave, then landing through `stage.sh` (outside this plan).

### Task 14: Side colours: the palette-key shader and the side marks (review)

Spec: §10.1, §5.4, §6.2 HUD, CW22, CW29-CW32 (the user's addition, 2026-12-14). Needs Tasks 4 and 5; runs in parallel with Task 6.
Task 7 consumes its API (`WarMarks`, `WarPalette`) for the HUD bars and for turned and raised figures; Task 12 consumes the key-green
check.

**Files:**
- Create: `src/game/war/war_figure.gdshader`, `src/game/war/war_palette.gd`, `src/game/war/war_marks.gd`, `tests/test_war_colours.gd`.
- Modify: `src/game/war/war_squad.gd` (every spawned figure gets the shared material; the squad registers with `WarMarks`),
  `src/game/crowd/person.gd` only if a neutral `var war_side_mark := -1` (none) is needed for the marks to read a figure's current
  allegiance (turned by a whisper); the risen Visitors get the same read through `WarMarks.add_figure()`.
- Modify later (Task 12 owns it): `tools/dev/make_people_atlas.py` gains a `--key-check` that counts key-green pixels per frame and
  fails a Halcyon design with any, and a militia design with none on its idle frame.

**Interfaces:**
- Produces `class_name WarPalette` (static): `const KEY := Color("3cff3c")`, `const KEY_TOLERANCE` (hue and saturation window, *first
  guess* hue +-12 degrees, saturation > 0.7), `const HALCYON_GOLD`, `static func material() -> ShaderMaterial` (one per run, cached),
  `static func set_god_colour(c: Color) -> void` (the one uniform), `static func clashes(c: Color) -> bool` (hue within 25 degrees of
  gold at similar value; CW32), `static func side_colour(side: int) -> Color`.
- Produces `war_figure.gdshader` (canvas_item): pixels within the key window are replaced by the god colour scaled by the key pixel's
  value (light and shade kept); every other pixel unchanged; the alpha untouched so the silhouette overlay still lines up.
- Produces `class_name WarMarks extends Node2D` (one node, one `_draw` per frame, below the figures, above the ground):
  `add_squad(s: WarSquad)`, `add_figure(p: Variant, side_of: Callable)` (`side_of.call() -> int`, read each draw so a whisper's end
  flips the mark back), `remove(x)`; rings and pennants at a fixed screen size (scaled by the inverse camera zoom), gold for side 2,
  the god colour for side 1, the outline and god glyph when `clashes()`.

- [ ] **Step 1: Write the failing test** `test_war_colours.gd`: the shader's key replacement on a fixture texture (key ramp of three
  values -> the god colour's three values in order; a white-and-gold fixture unchanged pixel for pixel; alpha unchanged); every war
  figure from a 10-figure squad on each side holds the same material instance and town Persons hold none; `set_god_colour` changes the
  one uniform; squad marks are gold for Halcyon and the god colour for ours; a whispered crusader's mark is ours during the order and
  gold after it; a risen dead's mark is ours; the Champion, each priest, bearer, the Prophet, the ram and a straggler 7 units from his
  squad have figure rings; the ring's on-screen size is the same at the closest and the farthest zoom (+-1 px); `clashes()` is true for
  a gold-like colour and false for each of the six gods' colours as `WorldMap.GOD_COL` / the god select gives them (if one clashes, the
  outline path is tested on it); `WarMarks` draws in one call with 30 squads and 20 figure rings.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.** No per-figure material, no per-mark node; the marks layer allocates nothing per frame.
- [ ] **Step 4: Run** it plus `test_war_squad`, `test_war_figures`. Expected: `failures=0`. Take one windowed capture of the whole field
  with both hosts engaged (a `user://test_*` run) and look at it: the sides must read apart at the far zoom (memory: capture diffs are
  unreliable, so this is a look, not a diff).
- [ ] **Step 5: References** `--only='^(digest|crowd_check|lamb_play_1)$'`: OK (town people untouched). Suite. Commit
  `feat: the sides told apart: palette-key shader, side rings and pennants`.

Ruling: CW-P4 - The god colour is a uniform on the single shared war material, set once per battle; town people never get the material.

## Gate (what "done" means for the milestone)

- All suites green; no existing reference row moved; 42 `crusade_*` rows (both looks) recorded and OK.
- `crusade_gate.sh --judge`: pass 6/6 in both looks, none_lost 6/6, every type idle <= 45 s, pooled median 180-240 s.
- Bench within CW27 at the 200-figure cap (the Capital's size), in both looks; Aldermere's 156 reported.
- The sides read apart at the far zoom (Task 14's capture, looked at by the reviewer).
- Spec §0 table checked line by line in the milestone review; every `Ruling:` in `docs/KAK_Crusade_War_Rulings.md`.
- The user's Decisions 2026-12-14 (spec top table) copied into the rulings doc; the crossed-swords symbol seen on the World Map.
