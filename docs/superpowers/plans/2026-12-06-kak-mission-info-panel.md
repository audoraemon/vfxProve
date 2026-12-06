# KAK Mission Info Panel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A mid-night panel (key I, a HUD "?" button, a pause-menu row) that pauses the night and explains everything about the mission -- purpose, goal, loss, live picture cards of the people and places that matter, the mission's rules, the current step, the last why-not, the wishes -- for the reworked Tier 1 and Tier 2 missions, with a fallback panel for every other mission.

**Architecture:** A data-only `MissionInfo` book (purpose + cards per mission id) beside MissionHints/MissionSteps; a virtual `MissionDirector.info_spot(key)` that each director answers from the live night; an `InfoPanel` Control built the way `LegendPanel` is (Mission freezes itself while it is open, the panel draws with the HUD's primitives and takes its own keys); card pictures rendered once per open by a SubViewport that shares the world view's `world_2d` with its own Camera2D, the ring drawn by the panel.

**Tech Stack:** Godot 4.7.2 GDScript; tests via `res://tests/run_part.gd -- --only=<suite>`; FLOW via `--flow-test`; captures via `tools/capture.sh --show=<id> --capture`.

**Spec:** docs/superpowers/specs/2026-12-06-kak-mission-info-panel-design.md (sections 1-9, 7a binding).

## Global Constraints

- Verbs only: no card text, purpose or title names a power or a power key (PowerBook names and keys, case-insensitive, whole word). A test enforces it over the whole book.
- No hidden state: a spot answers only with what the map already tags or shows (suspects "?", cleared grey, posts, places). Never "the Eyes" before they are unmasked; never a varied role the game has not shown.
- No change to play: opening/closing the panel uses `Mission.set_frozen()` exactly as the legend does; no director gains state that changes play. Every existing reference row and gate stays as it is (no re-record).
- Keys: `I` toggles (H stays the legend's). Esc closes. Opened from the pause menu, closing returns to the pause menu; opened with I or "?", to play.
- Not before `started()`, not during the intro tour, not in `_ending`. Legend and info panel never open together (opening one closes the other).
- Layout C (spec §3.4): header (name; purpose 2-3 lines; Goal; Lose in red; "Now" step top-right with the last why-not under it), a row of up to 4 picture cards (Left/Right for more), footer (wishes "n of m granted" + open wishes' how-lines; keys).
- Book entries: 3-6 cards; title <= 24 chars; card text <= 120 chars; purpose <= 200 chars. Ids: `warning, tax_collector, spoiled_harvest, lost_lamb, first_prayers, three_omens, feud, mask, usurper, trial`.
- Any resolution: built on the HUD's design frame (`UiScale`), verified with real captures at 1280x720 and 1920x1080 (memory kak-ui-resolution).
- Heavy runs through `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "infopanel: <what>" -- <cmd>`; FLOW only alone on a quiet, **plugged-in** machine; never `run_suite_parallel.sh` or a full `refs_check.sh` locally (CI via `kak-tools/ci.sh --seat=infopanel --wait`).
- Commit trailer: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. A night whose spot person died, went inside or left: the card must show the place or no picture, never a ring on the wrong person or a stale point.
2. Opening the panel on the exact frame a countdown would fire / a banner shows: the clock must not move while open and nothing must be lost on close (test: mission clock and director clock identical before open and after close).
3. Pause menu -> Mission info -> Esc: lands back on the pause menu, night still frozen; Resume then works; and I during the pause menu does nothing.
4. A mission with no book entry and no tour (fallback): header only, no crash, footer still lists wishes.
5. Rapid I presses / I while the legend is open / Restart while open: one panel at most, freeze state always matches what is open.

---

### Task 1: The info book, spots and the last why-not (data + logic, no UI)

**Files:**
- Create: `src/game/mission/mission_info.gd` (class_name MissionInfo, data only)
- Modify: `src/game/mission/mission_director.gd` (virtual `info_spot`)
- Modify: `src/game/ui/hud.gd` (`last_why_not`, cleared when the task step changes)
- Test: `tests/test_mission_info.gd`

**Interfaces:**
- Produces: `MissionInfo.entry(id: String) -> Dictionary` (`{}` when none) of shape `{"purpose": String, "cards": [{"title": String, "text": String, "spot": String}]}`; `MissionInfo.ids() -> PackedStringArray`; `MissionInfo.panel_for(rules: Rules) -> Dictionary` = `{"name","purpose","goal","lose","cards":[{title,text,spot}],"fallback":bool}` -- the book's entry, else the fallback (purpose = brief joined, cards from `director.tour()` stops as `{"title": "", "text": caption, "spot": "@x,y"}`), else header only.
- Produces: `MissionDirector.info_spot(key: String) -> Dictionary` virtual, default: a key `"@x,y"` answers `{"at": Vector2(x,y), "people": [], "color": Color.WHITE}`; anything else `{}`. Shape: `{"at": Vector2, "people": Array[Person], "color": Color}`.
- Produces: `Hud.last_why_not: String` -- set where `_on_cast_why` pushes its banner; cleared to "" when `task_text()` changes.

- [ ] Step 1: tests in `tests/test_mission_info.gd`: `book_shapes` (every id in the Global Constraints list may be absent now but any present entry has 3-6 cards and the length limits), `book_no_powers` (no entry's purpose/title/text contains a PowerBook name or key as a whole word, case-insensitive -- seed it with one bad fake entry through a test hook and assert it is caught), `fallback_from_tour` (a director with a 2-stop tour and no entry gives 2 cards with `@x,y` spots and `fallback=true`), `fallback_header_only` (no entry, no tour: 0 cards, name/goal/lose from MissionDef), `default_spot_point` (`info_spot("@3.5,-2")` gives at (3.5,-2), no people; `info_spot("nope")` gives `{}`), `last_why_not_clears` (set, then task step changes, then ""). Run: `$G --headless --path . --script res://tests/run_part.gd -- --only=test_mission_info`. Expect failures.
- [ ] Step 2: implement; the book starts with no entries (Tasks 3-4 fill it).
- [ ] Step 3: run the suite: failures=0; also `test_mission_steps`, `test_mission_hints`, `test_hud*` touched suites failures=0.
- [ ] Step 4: commit `feat: mission info book, director spots, last why-not (info panel 1)`.

### Task 2: The panel (UI, input, freeze, pictures, pause-menu row, FLOW)

**Files:**
- Create: `src/game/ui/info_panel.gd` (class_name InfoPanel extends Control; pattern: `src/game/ui/legend_panel.gd`)
- Create: `src/game/ui/info_shot.gd` (class_name InfoShot: SubViewport + Camera2D sharing `WorldView.viewport.world_2d`; `frame_for(spot: Dictionary) -> Rect2` pure, `shoot(spot, size) -> Texture2D`)
- Modify: `src/game/mission.gd` (`toggles_info`, `open_info(from_pause := false)`, `info_open()`, `_close_info()`, wired in `_unhandled_input` beside the legend; legend and info exclusive; closed on new act/restart like `_close_legend`)
- Modify: `src/game/ui/hud.gd` (the "?" button rect near the objectives stack; a click asks the mission to open the panel)
- Modify: `src/game/ui/pause_menu.gd` (row `"info"` / "Mission info" in the normal and endless menus, not in `memory`), `src/game/game.gd` (`_on_pause_action("info")`: open the panel over the pause, return to the pause menu on close; FLOW steps)
- Test: `tests/test_info_panel.gd`

**Interfaces:**
- Consumes: Task 1's `MissionInfo.panel_for`, `info_spot`, `Hud.last_why_not`, `Hud.task_text()`, the HUD's wish rows + `how` lines (hud.gd:763-772).
- Produces: `InfoPanel.setup(panel: Dictionary, rules: Rules, from_pause: bool) -> InfoPanel`, `signal closed`, `page` (first card index shown), `cards_shown() -> Array`, `close()`. `InfoShot.frame_for(spot)`: the people's ground bounds padded by 2.0, at least 6x4.5 ground units (4:3), else a 6x4.5 box centred on `at`; `{}` gives an empty Rect2 (no picture).

- [ ] Step 1: tests: `opens_and_freezes` (I on a started night: panel up, `Mission.process_mode` disabled, clock unchanged after 60 process frames, closes on I and on Esc, unfrozen after), `not_in_intro_or_ending`, `legend_exclusive` (H while info is open closes info first and opens the legend; I while the legend is open does the same the other way; never both), `pause_row` (pause menu rows include `info`; choosing it opens the panel; Esc returns to the pause menu with the night still frozen; Resume then unfreezes), `frame_math` (people bounds, single point, empty spot), `dead_spot` (a spot whose person is dead answers no people: the card shows the place only), `restart_closes`. Headless: the shot returns a placeholder texture (no render); framing is tested by math.
- [ ] Step 2: implement the panel (layout C per Global Constraints, HUD colours, `UiScale` design frame, Left/Right pages cards in fours, footer); the "?" button; the pause row; InfoShot.
- [ ] Step 3: FLOW: add `_flow_info(step)` after The Warning starts in `_flow_ascend` (I opens, the clock holds for 30 frames, a card is shown, Esc closes and the clock runs) and one Tier 2 night (Mask or Omens) through the pause-menu row. Run FLOW alone: `bash heavy.sh "infopanel: FLOW" -- bash -c "timeout 900 $G --path . --audio-driver Dummy --scene res://scenes/game.tscn -- --flow-test 2>&1 | grep -a -E 'FLOW result|FAIL'"` (plugged in). Expect failures=0.
- [ ] Step 4: tests failures=0 (`test_info_panel`, `test_legend`, `test_pause*`, `test_mission_info`); commit `feat: the mission info panel -- I, ?, pause row, live pictures (info panel 2)`.

### Task 3: Tier 1 content -- five entries and their spots

**Files:** `src/game/mission/mission_info.gd`; the directors `warning_director.gd`, `tax_collector_director.gd`, the Broken Harvest's director (`MissionBook.SPOILED_HARVEST` -> its director class), `lost_lamb_director.gd`, `first_prayers_director.gd` (each: `info_spot` override only); `tests/test_mission_info.gd`.

**Interfaces:** Consumes Task 1's book shape and `info_spot` contract. Each mission's facts from its design and rulings (`.superpowers/sdd/tier1-rework/` where present, the mission's director header comments, `MissionDef.goal/lose`).

- [ ] Step 1: tests: for each of the five ids, `entry` exists, every card's `spot` is answered by its director on a built night (non-empty for at least one card at 0:00), `book_no_powers` passes, and `spots_hide_nothing` (no spot returns a person the HUD's tags do not mark).
- [ ] Step 2: write the five entries (purpose 2-3 lines: why the night matters; 3-6 cards: people, the signs/rules, places, the clock) and each director's `info_spot` from state it already holds.
- [ ] Step 3: `test_mission_info` failures=0; the five missions' focused suites failures=0; their refs unchanged: `bash tools/dev/refs_check.sh --only='^(god_[a-z]+_(warning|tax_collector|spoiled_harvest|lost_lamb|first_prayers)_|warning_|tax_|harvest_|lamb_|prayers_)' --jobs=2` via heavy.sh --slots=3, bad=0 flips=0.
- [ ] Step 4: captures: `GODOT=$G SCENE=res://scenes/game.tscn bash tools/capture.sh --show=<id> --capture --info` for each (add `--info` to the capture flow: open the panel after the show's stage and save `captures/info_<id>.png`); look at each. Commit `feat: mission info for the Tier 1 board (info panel 3)`.

### Task 4: Tier 2 content -- five entries and their spots

**Files:** `src/game/mission/mission_info.gd`; `omens_director.gd`, `feud_director.gd`, `mask_director.gd`, `usurper_director.gd`, `trial_director.gd` (`info_spot` only); `tests/test_mission_info.gd`.

**Interfaces:** as Task 3. Facts from docs/superpowers/specs/2026-12-01-kak-tier2-missions-design.md and docs/KAK_Tier2_Plan2_Rulings.md (Mask: a test counts only when the whole group sees it, R27/R30; Usurper: an unnamed fall takes the newest sign's kind, R23; Trial: the carpenters build the platform, R24; Omens and Mask and Feud are day-only).

- [ ] Steps 1-4 as Task 3 for `three_omens, feud, mask, usurper, trial`; refs `--only='^god_[a-z]+_(omens|feud|mask|usurper|trial)_'` bad=0 flips=0; the five god gates unchanged only if a director file changed beyond `info_spot` (it must not). Commit `feat: mission info for the Tier 2 board (info panel 4)`.

### Task 5: Records and launcher

- [ ] Launcher `C:/Users/dorae/OneDrive/Desktop/KAK Test Builds/Play - Mission Info Panel.bat` (bare `--` before game args; plays The Mask: `--play=mask`), play-checked once.
- [ ] Ledger task `mission-info-panel` -> done note + a `needs_you` play-test card; #board refresh; Discord #ideas post 1579067297103089735 stays PROGRESS until the user's play test, then DONE + closed.
- [ ] Land via `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/stage.sh "infopanel: mission info panel" --tests=test_mission_info,test_info_panel,test_legend,test_mission_steps,test_mission_hints --refs='<Tasks 3+4 regexes joined>'` after `ci.sh --seat=infopanel --wait` is green and FLOW alone passes.
