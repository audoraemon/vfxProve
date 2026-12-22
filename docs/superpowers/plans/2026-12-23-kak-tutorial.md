# KAK Tutorial Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to
> implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Process: `.claude/skills/kak-milestone/SKILL.md` (sonnet
> implementers through `implementer.md`, no full code here, touched references per task, everything else at landing; its land.sh/Develop-Main
> landing is superseded by kak-tools `LANDING_QUEUE.md`: stage.sh onto feat/staging).

**Goal:** Every important feature gets a spotlight card (dim, outlined cut-out, a two-line card) the first time a player meets it, and a new god's
first night can be a fixed, safe, guided Warning that teaches the HUD and the god type's own way to stop the watchman.

**Architecture:** `TipBook` (pure) is the card table. `Tips` (a Node Game makes only in a real, non-scripted run; every static call is a no-op
without it) decides what shows when, saves what was seen, and drives an overlay. `TipOverlay` (CanvasLayer 15) draws the dim, hole, pulsing outline
and card and filters input. Each screen is a *host*: `tip_rect(target)`, `tip_canvas()` and a `Tips.screen_ready(self, key)` call; the mission adds
`MissionTips`, an edge-detecting poller that raises first-time events. `TutorialNight` (pure) holds the guided night's id, seed, states and counting
rules; `TutorialNightDirector extends StarfallDirector` plays one watchman, holds the night until `m_cast` shows, then starts his countdown.

**Tech Stack:** Godot 4.7.2 (Forward+), GDScript. Tests `tests/test_*.gd` (`extends RefCounted`, `static func run(t)`, `t.check`, `t.near`),
registered in `tests/run_all.gd` `SUITES`. Headless Warning worlds are built as `tests/test_starfall.gd` `_world()` does. Bots in
`tools/dev/behaviour_check.gd` + `tools/dev/routes/god_t1/warning.gd`.

**Spec:** `docs/superpowers/specs/2026-12-23-kak-tutorial-design.md` (§ numbers below are its). Rulings made here are `TUT-n`; all go into
`docs/KAK_Tutorial_Rulings.md` at landing.

## Global Constraints

- Worktree `C:/BURIN_NITRO/Godot/GIT/vfxProve-tutorial`, branch `feat/tutorial` (origin/feat/staging + spec d0a48fea). Never push by hand; landing is
  Task 12 (`kak-tools/stage.sh` onto `feat/staging`), never a push to Develop-Main.
- Commands. `G=/c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh` (memory guard; `export G` so tools/dev scripts use it), `H=/c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh`.
  Every Godot run goes through `$G` or `$H`. After a new `class_name`, a new test file or in a fresh worktree: `timeout 900 $G --headless --path . --import >/dev/null 2>&1`
  (twice if a class is still unknown). Focused: `$G --headless --path . --script res://tests/run_part.gd -- --only=<stem>.gd` — pass = `part=1/1 suites=K checks=N failures=0`
  with K >= 1 and N > 0 (**checks=0 is a failure**; give the `.gd` suffix: `--only` matches substrings, `test_tips` also hits `test_tips_*`; never a filter
  starting with `/`). Touched rows: `bash $H --slots=3 "tutorial: refs" -- bash tools/dev/refs_check.sh --only='<regex>' --jobs=3` — pass = `bad=0`.
  Only focused suites and touched rows run on the laptop; the full suite and all references run on GitHub (`bash /c/BURIN_NITRO/Godot/GIT/kak-tools/ci.sh --wait --seat=tutorial`, Task 12).
- **REFS_T** (every task that touches mission, HUD, Rules, GodSlot, GodNight or Game code): `^(digest|crowd_check|warning_.*|starfall_.*|god_[a-z]+_warning_.*|wish_warning_.*)$` must stay `bad=0`.
  **No existing reference row moves, ever.** One new row only (`tutorial_death_play`, Task 11).
- **Tips are off in every scripted run**: tests, `--flow-test` (except its own tutorial path, Task 11), `--play`, `--capture`, `--show`, refs, gates,
  benches, behaviour_check. Mechanism (TUT-1): `Tips` exists only when `Tips.allowed(args, headless)` is true; with no instance every static call
  returns at once, so a scripted run never shows, marks or saves a tip. Scripted runs that turn tips on use only `user://test_*` files, through the one allowed flag `--tips-test` (Task 2, F22).
- Card copy (§5.2, §8): verbs (MissionVerbs words), keys and screen names only, never a PowerBook key or name; title <= 24 chars, text <= 120 chars and
  <= 2 lines at `TipBook.TEXT_W`; second person, present tense, no `!`; keys as the HUD writes them (Ctrl, Z, X, TAB, H, I, B, 1-0).
- No new art, no PixelLab: outline and card are drawn shapes in `UiTheme` colours; the chime is the existing `UiSound` cue `&"ui_notice"` (no new sound).
- No rule, number, timing or checksum changes outside the guided night; every new hook has a neutral default (GodSlot `tutorial_night` defaults to
  `done`, `Settings.tips` to `true` but unused without a Tips node, `TutorialNightDirector` only on the guided def).
- Freed people (memory `godot-freed-dictionary-keys`): targets that read a Person take a Variant and check `is_instance_valid` + `is_alive()`.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. No Windows account name or user-profile paths in any committed file.

## Review Focus

Inputs the spec implies that no feature test would hit by itself; each line's test is in the named task.

1. **Click-through and held keys.** The click on Next, or the Enter that closes a card, must never reach the screen or the town under it (no cast, no
   station opened); an echoed Enter or Space advances one card only. *Task 3 (`passes()` + close-frame swallow), Task 6 (a cast never fires on the frame a card closes).*
2. **The target goes away mid-card.** The bar closes, the watchman dies or is freed, the fan folds, the ascend plate leaves, the screen is freed: the
   card re-centres or waits (no error, no stale hole); an action card whose target is gone stays up centred until its condition is met. *Task 2 (host freed), Task 6 (freed watchman).*
3. **Leaving the tips mid-guided-night.** Esc → "Turn tips off? Yes", Options → Tips Off from pause, or a card skipped: the night is released at once
   and plays as a normal one-watchman Warning; an explain card's freeze is undone unless pause, Mission Info or the legend still hold the night. *Task 9.*
4. **Leaving the guided night by every door.** Prepare's Back, the map's Back, Pause → Abandon, the window closed mid-night, a loss: the state ends
   right (`guided` kept before the clock starts and the offer is not asked again; Abandon/quit = forfeit = `done`; win or loss = `done`), never
   `last_mission`, a bag mark or a best. *Task 9.*
5. **Window size.** At 640x360, 960x540 and 1920x1080 (UiScale test areas) the hole matches the target and the card is inside the area and off the
   hole, on design-frame screens and on the area-anchored HUD. *Task 3, Task 4.*

## Numbers (defaults; *tune* marks a number the guided-night play test may move)

| Constant | Value | Home |
|---|---|---|
| `TITLE_MAX`, `TEXT_MAX`, `LINES_MAX`, `TEXT_W` | 24, 120, 2, 264.0 u (at `UiTheme.TEXT_S`) | `TipBook` |
| `EVENT_CAP`, `EVENT_GAP`, `STALE`, `CLOCK_GUARD` | 3 a night, 20 s, 20 s, 15 s | `Tips` |
| `LAYER`, `DIM`, `GROW`, `OUTLINE`, `PULSE_MIN`, `PULSE_PERIOD`, `CARD_W`, `PAD`, `GAP` | 15, 0.6, 4 u, 2 u, 0.55, 1.2 s, 280 u, 8 u, 6 u | `TipOverlay` |
| `CAM_PAN` | 3.0 ground units *tune* | `Mission` (tip conditions) |
| `ID`, `SEED`, `CLOCK_MULT`, states | `"tutorial_warning"`, 1, 1.5 *tune* (450 s), `pending` `guided` `done` `skipped` | `TutorialNight` |
| `POST`, `SET_OFF_AFTER`, `HELD_TAG`, `REFUSED` | 1 (StarfallDirector.STARS[1], the Main Gate), 40.0 mission s *tune*, <= 60 (waits rule), `"WATCHMAN - AT HIS POST"`, `"FIRST, FOLLOW THE CARD"` | `TutorialNightDirector` |
| `PANEL`, `BAR_TOP` | `Rect2(120, 42, 400, 276)`, 92.0 | `OptionsPanel` |

## Where the spec and the code differ (read before Tasks 1, 8 and 9)

- **TUT-2, the stop comes before the set-off.** Spec §7 sets the watchman off when `m_cast` shows. Every proven own-starters route of the Warning gate
  (`tools/dev/routes/god_t1/warning.gd`, the `_posted()` branch of each `act_<type>`) works the watchman **at his post**: Ruin Smite with nobody within
  2.9 (unseen), Death Death Mark >= MARK_TIME + 0.5 s before his set-off, Veil Silent Doom on a clean cluster aim, Passage Skylift him and set him down
  beyond the wall (two clicks), Decree Leaving Is Prohibited round him then Breathing Is Prohibited (two casts, 3 Might), Dominion Discord (he dreamt
  it). So `m_cast` starts his countdown (`SET_OFF_AFTER`, shown on his tag) instead: the danger, the clock and Might start at `m_cast`, the routes stay
  the proven ones, and nothing can lose before `m_cast` (casts are closed until then).
- **TUT-3, no lie route.** The spec's examples ("the lie", "the bell") predate the trees: The Bell Lies left Decree's tree; no Tier 1 route acts on the
  bell. All six `m_cast` targets are the watchman (Passage's also takes the ground outside his gate).
- **TUT-4, no Gaze at Tier 1.** §7 puts `m_gaze` in the guided sequence "the bar is on screen", but `StarfallDirector` keeps no `GazeMeter` and
  `Hud.gaze_bar_shown()` is false on The Warning. `m_gaze` leaves the guided sequence and stays an event card (first Gaze rise, any night).
- **TUT-5, `m_cast` is guided-only.** Its text is the Warning route; on a normal night it never shows. `m_arm` on a normal night uses its generic text.
- **TUT-6, a fourth state.** "Yes sets the next card" and "asks once" need a state between pending and done: `guided` (Yes taken, night not resolved).
  The offer shows only when `Tips.on()`, `tutorial_night == pending` and `night == 0`; any banked or forfeited night sets pending/guided to `done`.
- **TUT-7, the def keeps the id `warning`.** A new mission id is unknown to `TierBook.known`, `GodSlot.read` (drops `in_night`), `GodNight.def_for`
  (null) and every id-keyed table (Mission Info, hints, sounds, wishes). The guided def is The Warning's board def re-dressed (`def.id == "warning"`);
  Game, the card, the save (`in_night`) and `bank()` use `TutorialNight.ID`. Mission Info's Warning entry says "three watchmen", so the guided night
  reads its own entry (Task 9).
- **TUT-8, holds_time is not enough.** Under `holds_time()` Rules still calls `director.step()`, and `StarfallDirector._clock` advances by
  `mission_delta()` (not held); `holds_time()` does not close casts. The director gates the set-off itself (`star_falls[0][0] = INF` until release)
  and `casts_open()` is false until release.
- **TUT-9, fixed night.** A director whose `star_falls` differs from `_plain_falls` draws no NightVariety layout (`_draw_layout` returns early), so the
  one-star night is the default layout with no stream. The crowd seed is `Time.get_ticks_usec()` in `Game._build_mission`, the look is a 35 % DAY roll
  in `GodNight.look_for`, and the wish/believer seeds come from the god's seed: all four are fixed for `TutorialNight.ID` (crowd/wish/believer seed
  from `TutorialNight.SEED`, look NIGHT).
- **TUT-10, no "father" wish.** A Father's Return (`WatchmanWish` mode `home`) asks the player to let the one warning go by; the guided director's
  `wish_fits()` refuses it (Eyes of the Crown, mode `at_post`, agrees with the lesson and stays).
- **TUT-11, the map's cards.** The cards are on screen only once the fan opens (`WorldMap.open_fan`), so `wm_card`'s trigger is the `fan_open` event;
  a card shows no wishes, only its pay line ("Believers ×n"), so `wm_wishes` spotlights that line (`card_pay_rect`).
- **TUT-12, screens are design frames.** Menus draw in `UiScale.design_frame()` children on CanvasLayer 10; the HUD draws in the area on layer 6.
  The overlay maps a host's rect through `tip_canvas().get_global_transform_with_canvas()`, so both work; layer 15 is above every screen (10) and
  the loss warning (7), below pause (20), ChamberPageFade (50), Fader (100) and DescendTransition (101).
- **TUT-13, Options.** The panel's five rows end at y 232 inside `PANEL` (ends 290); two rows need the panel grown (Numbers) and a third row kind
  (an action row with a confirm). `Settings.save_to()` rebuilds the whole file, so the new keys are written there or lost on a volume change.
- **TUT-14, per-type wins are a gate, not a suite.** §9 lists them in `test_tutorial_night`; six full nights are a gate run (`gate.sh tutorial
  --god=<t>:1 --wins=3`, Task 8), and the suite checks the route table against the trees (Task 1 asserts it once; Task 8 asserts that each
  `act_<type>` of `warning.gd` casts that key).
- **TUT-15, the guided night loses as The Warning does.** Spec §7 and §9 call a warning that reaches the bellkeeper a loss. In the code the keeper
  only tolls the bell; the Herald objective loses only when a Herald reaches the Temple (reason `lantern`), or dawn comes with the warning alive.
  The guided night follows the code: **a toll alone is not a loss**. Task 8's `lose` text and test say so.

## Parallel lanes

| Wave | Tasks | Needs |
|---|---|---|
| 1 | 1 TipBook | none |
| 2 | 2 Tips; 3 TipOverlay | 1 |
| 3 | 4 screens A; 5 screens B; 6 mission hooks; 8 TutorialNightDirector (own worktree `../vfxProve-tut-night`, branch `feat/tut-night`); 10 Options + Info replay | 2, 3 (10 needs 2 only; 8 needs 1 and 2: it edits `tutorial_night.gd`, which Task 2 creates, and uses `TutorialNight.ID`) |
| 4 | 7 events | 6 |
| 5 | 9 guided night wiring | 7, 8 |
| 6 | 11 FLOW + reference row; then the opus milestone review | 9, 10 |
| 7 | 12 landing | all |

Shared files merged by hand: `tests/run_all.gd` (most tasks), `src/game/game.gd` (4, 9, 10, 11), `src/game/mission.gd` (6, 7, 9, 10),
`src/game/ui/hud.gd` (6, 7), `src/game/god/god_slot.gd` (2, 9), `src/game/god/tutorial_night.gd` (2, 8, 9), `src/game/god/god_night.gd` (8, 9),
`tools/dev/behaviour_check.gd` (8).

---

### Task 1: TipBook, the card table (sonnet, task review)

Spec §5.2, §6, §8.

**Files:**
- Create: `src/game/tips/tip_book.gd`, `tests/test_tip_book.gd`.
- Modify: `tests/run_all.gd` (SUITES); `src/game/power_book.gd` (F3: `static func named_in(text: String) -> String` and `_escape(word)` move here from the
  test, so game code never preloads a tests/ file); `tests/test_mission_info.gd` (`_names_power`/`_escape` become one-line calls to `PowerBook.named_in`: one copy).

**Interfaces (produces):**
- `class_name TipBook extends RefCounted` (pure). Consts: Numbers' four; `SCREENS := [&"title", &"slots", &"god_select", &"chamber", &"world", &"prepare",
  &"mission", &"results", &"tree", &"faith", &"cube"]`; `GLOBAL := [&"slots_new", &"god_ring", &"god_type"]`; `GUIDED := [&"m_goal", &"m_task", &"m_clock",
  &"m_wishes", &"m_keys", &"m_tags", &"m_camera", &"m_bar", &"m_arm", &"m_cast", &"m_ascend"]`; `RELEASE_ON := &"m_cast"`; `EVENTS` (every trigger name
  other than `&"enter"` and `&"guided"`, the list below).
- `const CARDS: Array` of `{"id", "screen", "trigger", "target", "title", "text", "kind", "order", "after", "until", "allow", "keys", "types"}`: StringNames for
  id/screen/trigger/target/kind/after/until/allow; `keys` (F4) an `Array` of Key codes (`[]` by default) that an action card lets through to the screen; `target &""` = a centred card; `kind` `&"explain"`|`&"action"`; `until` (action only) a condition
  name the host answers; `allow` (action only) `&"target"` (only the hole and the card's `keys` reach the screen) or `&"all"`; `types` (m_arm, m_cast
  only) `{god type: {"target", "text", "until"}}`.
- `static func card(id: StringName) -> Dictionary` ({} unknown); `ids() -> Array[StringName]`; `for_screen(screen: StringName) -> Array[Dictionary]`
  (by order); `for_event(event: StringName) -> Array[Dictionary]`; `resolved(id: StringName, god_type: String) -> Dictionary` (the type's
  target/text/until folded in; a type without a variant keeps the card's own); `is_global(id: StringName) -> bool`;
  `violations(cards: Array) -> PackedStringArray` (one line per breach of every rule below; it requires a non-empty `keys` on `m_bar` and `m_arm`
  and calls `PowerBook.named_in`).

The rows are spec §6's, wording as drafted there except the corrections below, with these decisions:
- Triggers: `slots_new`, `god_ring`, `ch_room`, `ch_bar`, `ch_table`, `pr_brief`, `pr_go`, `rs_gain`, `tr_points`, `fa_buy` are `enter`; `after` chains
  as §6 (`god_type` after `god_ring`, `wm_wishes` after `wm_card`, ...). Events: `first_point` (ch_tree), `first_faith` (ch_faith), `awaken_ready`
  (ch_door), `notice_half` (ch_notice), `fan_open` (wm_card, TUT-11), `first_tier2_card` (wm_tier), `gauge_night` (pr_might), `first_sealed`
  (pr_sealed), `intro_done` (m_goal; m_task, m_clock chain after it), `first_tag` (m_tags; m_camera, m_bar, m_arm chain after it), `first_cast`
  (m_cooldown, m_keys), `first_why_not`, `first_gaze`, `keeper_sent` (m_bell), `first_suspicion`, `first_wish` (m_wishes), `first_traits`,
  `threat_cleared` (m_threat), `ascend_shown` (m_ascend), `cube_plan` (cu_plan; cu_gate, cu_tree chain), `first_day`, `first_tier2_night`, `first_hunt`,
  `wish_failed`. `m_cast` has trigger `&"guided"` (TUT-5).
- Targets (the host keys; Tasks 4-6 resolve them): `new_slot`; `ring`, `detail`; `bar`, `station:descend|tree|faith|awaken`, `notice`; `first_card`,
  `card_pay` (TUT-11), `tier_mark`; `briefing`, `might`, `sealed`, `manifest`; `objectives`, `task`, `clock`, `nearest_tag`, `bar`, `tile:<key>`,
  `cast_tile`, `first_tile` (the bar's first tile: m_arm's own target, F5), `watchman`, `watchman_out`, `banner`, `gaze`, `keeper`, `suspicion`, `wishes`,
  `traits`, `ascend`, `rule_plate`, `struck_wish`; `maze`,
  `gate_spot`, `tree`; `gain`, `wish_rows`; `points`, `learned`; `first_row`.
- Actions: `m_tags` until `camera_moved` allow all; `m_camera` until `watchman_seen` allow all; `m_bar` target `bar` until `bar_open` allow target,
  `keys` [KEY_CTRL]; `m_arm` own target `first_tile` and own until `armed` (any slot picked: F5, so a normal night resolves too) allow target, `keys`
  [KEY_1..KEY_0, KEY_Z, KEY_X]; `m_cast` until `main_done` allow all; `cu_gate` until `gate_set` allow target.
- **Copy corrections (F1; the sweep is unchanged, spec §10 leaves the final wording to the builder).** Four spec rows name a power by a whole word
  (`raise` Death's key, `unseen` Veil's, `sealed` Decree's), so the plan words them: `ch_tree` text "Spend ability points here to learn powers and
  level them up."; `tr_points` text "Each level gives a point. Spend it to learn a power or level one up."; `m_gaze` text "Deaths seen by the town draw
  the Lantern's eye. Act where no one sees."; `pr_sealed` title "Barred", text "The Lantern has barred one of your powers for this night." No
  other row changes. Generic `m_arm` text (F2): "Ready it: press its number or click it. Aim with the mouse."; `m_cast` has no generic text (TUT-5).
- Per-type rows (copy shortened so every line fits 2 lines, F2; `violations()` measured in Godot decides, and the builder may trim further; the route is TUT-2's):

| type | m_arm target / until | m_arm text | m_cast target | m_cast text |
|---|---|---|---|---|
| ruin | `tile:smite` / `armed:smite` | (generic) | `watchman` | Kill the watchman where no one sees. A seen death passes it on. |
| death | `tile:deathmark` / `armed:deathmark` | (generic) | `watchman` | Kill the watchman at his post. The mark takes time, so cast it early. |
| veil | `tile:doom` / `armed:doom` | (generic) | `watchman` | (as ruin) |
| passage | `tile:skylift` / `armed:skylift` | Ready it to banish: press its number or click it. | `watchman_out` | Banish the watchman: click him, then ground outside the walls. |
| decree | `tile:noleave` / `armed:noleave` | Ready it to seal: press its number or click it. | `watchman` | Seal the ground round the watchman, then kill him there. |
| dominion | `tile:discord` / `armed:discord` | Ready it to confuse: press its number or click it. | `watchman` | Confuse the watchman at his post. He wakes sure he dreamt the star. |

- [ ] **Step 1: Write the failing test** `tests/test_tip_book.gd`:
  ```
  t.check(TipBook.violations(TipBook.CARDS).is_empty(), "the table keeps every rule: %s" % [TipBook.violations(TipBook.CARDS)])
  # violations() covers: unique ids; screen in SCREENS; trigger "enter"|"guided"|in EVENTS; every `after` exists on the same screen; kind in KINDS;
  # action cards have until + allow; title <= 24 and UiTheme.width(title, UiTheme.TEXT_L) <= TEXT_W; text <= 120 and
  # UiTheme.wrap(text, TEXT_W, UiTheme.TEXT_S).size() <= 2; no "!"; no PowerBook key or name as a whole word, case-insensitive
  # (PowerBook.named_in(text) == ""), in titles, texts and every variant text; `keys` present on every card, non-empty on m_bar and m_arm.
  t.check(TipBook.violations([{bad: title 25 chars, text naming "Smite", kind &"explain", after &"nope"}]).size() >= 3, "a bad row is caught three ways")
  for id in TipBook.GUIDED: t.check(TipBook.card(id).screen == &"mission", ...)
  for type in GodTree.RING: for id in [&"m_arm", &"m_cast"]: t.check(TipBook.card(id).types.has(type))
  # the route is honest (asserted here once; Task 8 does not repeat it): the armed key is a Tier 1 starter, and the text's verb is one that key does
  var key := String(TipBook.resolved(&"m_arm", type).until).trim_prefix("armed:")
  t.check(GodTree.keys_for(type, 1).has(key))
  var does := <union of MissionVerbs.verbs_of(k) for k in GodTree.keys_for(type, 1)>
  t.check(MissionVerbs.named_in(TipBook.resolved(&"m_cast", type).text).any(func(v): return does.has(v)), "m_cast names a verb the starters do")
  t.check(TipBook.resolved(&"m_arm", "nobody").text == TipBook.card(&"m_arm").text, "an unknown type keeps the generic text")
  t.check(TipBook.card(&"m_arm").target == &"first_tile" and TipBook.card(&"m_arm").until == &"armed" and TipBook.card(&"m_arm").keys.has(KEY_Z), "F5, F4")
  t.check(PowerBook.named_in("Spend a point to raise it") == "raise" and PowerBook.named_in(TipBook.card(&"pr_sealed").text) == "", "F1, F3: one sweep")
  t.check(TipBook.card(&"m_gaze").trigger == &"first_gaze" and not TipBook.GUIDED.has(&"m_gaze"), "TUT-4")
  t.check(TipBook.card(&"wm_card").trigger == &"fan_open" and TipBook.card(&"wm_wishes").target == &"card_pay", "TUT-11")
  t.check(TipBook.for_screen(&"chamber")[0].id == &"ch_room", "a screen's cards come in order")
  ```
- [ ] **Step 2: Run** `$G --headless --path . --import`, then `--only=test_tip_book.gd`. Expected FAIL (TipBook missing).
- [ ] **Step 3: Implement** `tip_book.gd`. `violations()` is the one place the rules live; the test calls it on the real and the seeded table.
- [ ] **Step 4: Run** `--only=test_tip_book.gd` and `--only=test_mission_info.gd`: `failures=0`, checks > 0 (the second proves the shared `PowerBook.named_in`).
- [ ] **Step 5: Commit** `feat: TipBook, the tutorial's card table and its copy rules`.

### Task 2: Tips, saving and settings (sonnet, task review)

Spec §5.4, §5.5, §9. Needs 1.

**Files:**
- Create: `src/game/tips/tips.gd`, `src/game/god/tutorial_night.gd` (states only here; Task 8/9 add the rest), `tests/test_tips.gd`.
- Modify: `src/game/settings.gd` (`tips`, `tips_seen`), `src/game/god/god_slot.gd` (`tips_seen`, `tutorial_night` in vars, `make`, `read`, `write`),
  `src/game/game.gd` (F22: `file_branch()` gives `--tips-test` its own branch `tips`: the `user://test_tips_play_*` save, settings and god files, removed
  at start, opening on the slot screen), `tests/run_all.gd` (SUITES, and its own `_reset_world()` at line 573 calls `Tips.reset()`, F25) and
  `tests/run_part.gd` (its `_reset_world()` calls `Tips.reset()` too).

**Interfaces (produces):**
- `class_name TutorialNight extends RefCounted`: `const ID := "tutorial_warning"`, `PENDING := "pending"`, `GUIDED := "guided"`, `DONE := "done"`,
  `SKIPPED := "skipped"`, `STATES`; `static func is_id(id: String) -> bool`.
- `Settings`: `var tips := true` (`[view] tips`, a non-bool reads true), `var tips_seen := PackedStringArray()` (`[tips] seen`, non-strings dropped);
  both written by `save_to()`.
- `GodSlot`: `var tips_seen := PackedStringArray()`, `var tutorial_night := TutorialNight.DONE`; `make()` sets `PENDING`; `read()`: a missing or
  unknown value is `DONE` (an old god is never sent back), `tips_seen` non-strings dropped; `write()` writes both.
- `class_name Tips extends Node` (PROCESS_MODE_ALWAYS), Numbers' four consts, `const NO_TIPS_ARGS := ["--capture", "--bench", "--mission"]` (prefix
  match, `=` forms too; the other scripted runs are already classified by `Game.file_branch()` and `DescendPreview.wanted()`, F23).
  - `static func allowed(args: PackedStringArray, headless: bool) -> bool` = `not headless and Game.file_branch(args) in ["", "tips"] and not
    DescendPreview.wanted(args)` and no arg of `NO_TIPS_ARGS`: one classifier, not a second list. `--tips-test` (branch `tips`) is the only scripted
    run that gets tips (F22).
  - `func setup(s: Settings, settings_path: String, overlay: CanvasLayer = null) -> Tips` (F9: typed `CanvasLayer`, duck-typed `show_card`/`update_target`/
    `hide_card`/`is_up`, because `TipOverlay` is made in Task 3, which tightens the type; overlay null in tests: a stub records what would show);
    `_enter_tree` makes it the live one, `_exit_tree` clears it. `static func live() -> Tips`, `static func on() -> bool` (live and `settings.tips`).
  - `static func set_god(slot: GodSlot, write: Callable) -> void` (`write()` saves the god; null slot = no god open).
  - `static func screen_ready(host: Node, key: StringName) -> void`; `static func screen_gone(host: Node) -> void`; `static func event(name: StringName) -> void`.
  - `static func seen(id: StringName) -> bool`; `static func current() -> StringName`; `static func history() -> Array[StringName]` (shown this session, in order).
  - `static func next() -> void` (the card's Next/Got it); `static func turn_off() -> void`; `static func show_again(slot: GodSlot) -> void`;
    `static func replay(screen: StringName) -> void` (re-queues that screen's cards for this visit, seen or not); `static func reset() -> void`.
  - `static var global_block := Callable()` (Game: pause open, fader not clear, page fade busy, descend transition busy) and
    `static var game_paused := Callable()`.
  - **Host contract** (duck-typed; optional methods checked with `has_method`): `tip_rect(target: StringName) -> Rect2` in `tip_canvas()`'s
    coordinates (Rect2() = not on screen now); `tip_canvas() -> CanvasItem`; `tip_done(cond: StringName) -> bool`; `tips_blocked() -> bool`;
    `tip_clock() -> float` (INF off a clock); `tip_sequence() -> Array[StringName]` (non-empty on the guided night only); `tip_god_type() -> String`;
    `tip_freeze(on: bool, paused: bool) -> void`; `tip_shown(id: StringName) -> void`; `tips_off() -> void`.
  - Rules (§5.4, TUT-6): one card at a time, a screen's cards in order, `after` honoured across visits; a targeted card shows only while its target
    has area; nothing while `global_block` or `tips_blocked()` or `tip_clock() < CLOCK_GUARD`; an **event card** waiting more than `STALE`
    is dropped for this visit, unmarked (spec §5.4: STALE drops event cards only, F7); a `tip_sequence()` card is never dropped and shows centred
    while its target has no area, so `release()` always runs (Review Focus 2); mission event cards at most `EVENT_CAP` a night, `EVENT_GAP` apart, both waived while `tip_sequence()` is
    non-empty; a sequence host shows `tip_sequence()` in its order and calls `tip_shown(id)` as each shows; an explain card calls
    `tip_freeze(true, false)` on show and `tip_freeze(false, game_paused.call())` on close; an action card closes itself when `tip_done(until)` is
    true; seen ids go to the god's `tips_seen` (written at once) or, for `GLOBAL`, to `settings.tips_seen` (saved at once); tips off: nothing shows, nothing is marked.

- [ ] **Step 1: Write the failing test** `tests/test_tips.gd` (a stub host Node implementing the contract; `user://test_tips_settings.cfg`, `user://test_tips_god.cfg`):
  ```
  t.check(not Tips.allowed([], true) and not Tips.allowed(["--flow-test"], false) and not Tips.allowed(["--play=warning"], false)
      and not Tips.allowed(["--capture-descend-real=x"], false) and not Tips.allowed(["--capture"], false) and Tips.allowed(["--dev"], false)
      and Tips.allowed(["--tips-test"], false), "scripted runs never get tips; --tips-test does (F22, F23)")
  # no instance: event(), screen_ready(), seen() return quietly; history() is []
  # chamber host: ch_room, ch_bar, ch_table come one at a time, in order; Next marks each; a second visit shows none
  # after: god_type never before god_ring is seen; GLOBAL ids land in settings.tips_seen (reload the file: there), not in the god
  # two gods: god B made after A has seen ch_room sees ch_room; neither sees slots_new twice
  # blocked: tips_blocked() true for 10 s -> the card waits, then shows; an event blocked 21 s is dropped and not marked; next visit it shows
  # targeted card with Rect2() target: not shown; target appears within STALE: shown
  # STALE drops event cards only (F7): a tip_sequence() card with Rect2() target for 30 s still shows (centred), is never dropped, tip_shown(id) is called
  # clock: tip_clock() 14.9 -> nothing; 15.1 -> shows
  # cap: 5 mission events at t=0,5,10,30,60 -> shown at 0, 30, 60 only (EVENT_GAP, EVENT_CAP); with tip_sequence() non-empty all 5 show
  # explain: tip_freeze(true,false) on show, (false, paused) on close; action: closes when tip_done(until) turns true
  # host freed mid-card (Review Focus 2): next frame current() == &"", no error
  # off: settings.tips = false -> nothing shows, nothing marked; turn_off() saves [view] tips=false and calls host.tips_off()
  # show_again(slot): clears settings.tips_seen and slot.tips_seen (both files rewritten)
  # replay(&"mission"): seen mission cards queue again for this visit
  # saves: GodSlot.make(...).tutorial_night == "pending"; a written-then-read god keeps tips_seen and tutorial_night; a file without the keys reads
  #        tips_seen [] and "done"; tutorial_night "bogus" reads "done"; Settings without [view] tips reads true; tips "yes" (a string) reads true;
  #        a volume change (save_to) keeps [tips] seen
  ```
- [ ] **Step 2: Run** import, `--only=test_tips.gd`. Expected FAIL.
- [ ] **Step 3: Implement** `tips.gd`, `tutorial_night.gd`, the Settings and GodSlot keys. The queue logic in small pure statics where it helps the test;
  `_process` polls the current host (target rect, `tip_done`, blockers) and feeds the overlay `update_target()` each frame; no allocation per frame
  while nothing changes.
- [ ] **Step 4: Run** `--only=test_tips.gd`, `test_god_slot.gd`, `test_options.gd`, `test_slot_screens.gd`: `failures=0`. REFS_T `bad=0`.
- [ ] **Step 5: Commit** `feat: Tips, the tutorial's runner: what shows when, what was seen, per god and once ever`.

### Task 3: TipOverlay, the spotlight (sonnet, task review)

Spec §5.3. Needs 1 (2 for wiring; the overlay itself is standalone).

**Files:**
- Create: `src/game/ui/tip_overlay.gd`, `tests/test_tip_overlay.gd`.
- Modify: `src/game/tips/tips.gd` (drives the overlay), `tests/run_all.gd`.

**Interfaces (produces):**
- `class_name TipOverlay extends CanvasLayer`, Numbers' consts (`layer = LAYER`), PROCESS_MODE_ALWAYS; one full-area Control child that draws and
  takes input. Signals `next_pressed`, `skip_confirmed`, `answered(yes: bool)`.
- `func show_card(card: Dictionary, target: Rect2, last: bool) -> void` (target in overlay coordinates; plays `UiSound.play(&"ui_notice")`);
  `func show_choice(title: String, text: String, yes: String, no: String) -> void` (two buttons, Enter = yes, Esc = no; no target);
  `func update_target(target: Rect2) -> void`; `func hide_card() -> void`; `func is_up() -> bool`.
- Statics: `hole(target: Rect2) -> Rect2` (grown `GROW`; empty stays empty); `card_size(card: Dictionary) -> Vector2`; `card_rect(hole: Rect2,
  size: Vector2, area: Vector2) -> Rect2` (try below, above, right, left, `GAP` from the hole; the first wholly inside the area wins; none fits: the
  side with most room, clamped inside the area; empty hole: centred); `pulse(t: float) -> float` (0.55..1.0, period 1.2); `passes(card: Dictionary,
  hole: Rect2, event: InputEvent) -> bool` (explain: never; action `target`: a mouse event inside the hole, and the keys in `card.keys` (F4);
  action `all`: every event but Enter, Space and Esc; an echoed key never).
- `static func to_overlay(r: Rect2, from: CanvasItem, overlay: Control) -> Rect2` (TUT-12: `overlay.get_global_transform_with_canvas().affine_inverse()
  * from.get_global_transform_with_canvas() * r`).
- Input: `_input` handles Enter/Space (Next, not echo), Esc (show "Turn tips off? Yes / No"; Yes emits `skip_confirmed`), and swallows what
  `passes()` refuses; the Control's `_has_point` (F10) is true only on the card plate for `all`, everywhere but the hole for `target`, and everywhere for explain, so
  an `all` card's drags, wheel and clicks reach `Mission._unhandled_input` (m_tags, m_camera, Passage's ground) and a `target` card lets clicks
  through in its hole only. **Action cards have no Next**: Enter and Space do nothing on them (Skip tips and Esc stay); only an explain card
  closes on Enter/Space/Next. The frame a card closes swallows the closing click/key (Review Focus 1). `answered(yes)` serves both `show_choice`
  and the Esc confirm: the overlay tells them apart by what it last showed.
- Look: dim `Color(0, 0, 0, DIM)` everywhere but the hole; a `OUTLINE` px `UiTheme.COL_GOLD` frame on the hole at `pulse()` alpha; the card a
  `UiTheme.COL_PANEL`-style plate, title at `TEXT_L` over text at `TEXT_S` (wrapped to `TipBook.TEXT_W`), a notch toward the hole, buttons
  "Next" / "Got it" (last) and "Skip tips".

- [ ] **Step 1: Write the failing test** `tests/test_tip_overlay.gd`:
  ```
  t.check(TipOverlay.hole(Rect2(10,10,20,20)) == Rect2(6,6,28,28) and TipOverlay.hole(Rect2()) == Rect2(), "grown 4, empty stays empty")
  for area in [Vector2(640,360), Vector2(960,540), Vector2(1920,1080)]:   # UiScale.set_test_area / clear_test_area
      for target in [corners, edge midpoints, centre, Rect2 of 0.6 x area width at the top]:
          var c := TipOverlay.card_rect(TipOverlay.hole(target), size, area)
          t.check(Rect2(Vector2.ZERO, area).encloses(c) and not c.intersects(TipOverlay.hole(target)))
  t.check(TipOverlay.card_rect(Rect2(), size, area).get_center().distance_to(area * 0.5) < 1.0, "no target: centred")
  t.check(TipOverlay.pulse(0.0) >= 0.55 and range over 0..1.2 s spans 0.55..1.0 and pulse(t) == pulse(t + 1.2))
  # passes(): explain refuses a click inside the hole; action/target lets it through and refuses one outside; action/all lets a drag and the wheel through;
  # an echoed Enter is refused; Enter on an explain card emits next_pressed once for two frames of echo (Review Focus 1)
  # F10: on an `all` card a drag and a wheel event outside the plate pass (`_has_point` false there); Enter and Space on an action card emit nothing
  # card with keys [KEY_1, KEY_Z]: passes() lets those through and refuses KEY_Q
  t.check(TipOverlay.LAYER > ThreatAlert.LAYER and TipOverlay.LAYER < 20 and TipOverlay.LAYER < ChamberPageFade.LAYER)
  # to_overlay(): a rect on a design-frame Control at 960x540 maps by frame_scale() and design_offset()
  ```
- [ ] **Step 2: Run** import, `--only=test_tip_overlay.gd`. Expected FAIL.
- [ ] **Step 3: Implement** the overlay; tighten `Tips.setup`'s `overlay` parameter to `TipOverlay` (F9); wire Tips to it (show/hide/update each frame, `next_pressed` → `Tips.next()`, `skip_confirmed` → `Tips.turn_off()`).
- [ ] **Step 4: Run** `--only=test_tip_overlay.gd`, `test_tips.gd`: `failures=0`.
- [ ] **Step 5: Commit** `feat: the tutorial's spotlight overlay: dim, outlined hole, card, input by card kind`.

### Task 4: Screen hooks A: Game, slots, god select, Chamber, World Map, Prepare (sonnet, no review)

Spec §5.1, §6 (first three tables). Needs 2, 3.

**Files:**
- Create: `tests/test_tip_rects.gd`.
- Modify: `src/game/game.gd` (`_make_tips()`, `Tips.set_god` wherever `god` changes, `Tips.global_block`/`game_paused`), `src/game/ui/descend_transition.gd`
  (`func busy() -> bool`: `_phase != Phase.IDLE`), `src/game/ui/slot_screen.gd`, `god_select_screen.gd`, `god_chamber.gd`, `world_map.gd` (`card_pay_rect`,
  `card_badge_rect`, `Tips.event(&"fan_open")` in `open_fan()`), `prepare_screen.gd`, `tests/run_all.gd`.

**Interfaces:**
- Consumes: Task 2's host contract; TipBook target keys.
- Produces: on each screen `func tip_rect(target: StringName) -> Rect2`, `func tip_canvas() -> CanvasItem` (the design-frame Control it draws on),
  and `Tips.screen_ready(self, &"<key>")` once its layout exists (end of `setup()` or first `_ready`), `Tips.screen_gone(self)` in `_exit_tree`.
  Targets: SlotScreen `new_slot` = `button_rect(first empty, "new")`; GodSelectScreen `ring` = union of `ring_rect(0..5)`, `detail` = `INFO_RECT`;
  GodChamber `bar` = `bar_rect()`, `station:<k>` = `menu_rect(k)`, `notice` = `bar_parts().notice`, events at `screen_ready` (F29: the real receivers):
  `first_point` (`_slot.points > 0`), `first_faith` (`status.faith_affordable()`), `awaken_ready` (`status.awaken_shown() and not status.awaken_dim()`,
  HubStatus), `notice_half` (`_slot.notice > 50`);
  WorldMap `first_card` = `card_rect(0, n)` while `fan_open`, `card_pay` = `card_pay_rect(0, n)`, `tier_mark` = `card_badge_rect(i, n)` of the first
  card with `tier >= 2`, events `fan_open`, `first_tier2_card`; PrepareScreen `briefing` = `PANEL`, `might` = `LOADOUT_BAR` (gauge nights),
  `sealed` = `cell_rect` of `god.sealed`'s card, `manifest` = `MANIFEST_RECT`, events `gauge_night` (`mission.gauge()`: PrepareScreen's def is `mission`), `first_sealed`.
- Game: `_make_tips()` in `_ready()` when `Tips.allowed(args, DisplayServer.get_name() == "headless")`: a `TipOverlay` and a `Tips` (Game's
  `settings`, `settings_path`) as Game's children, never under a Mission.

- [ ] **Step 1: Write the failing test** `tests/test_tip_rects.gd`: for every TipBook card on these five screens, build the screen in the state its trigger
  needs (an empty slot; a god with a point, Faith, a ready door, Notice 60; the fan open with a Tier 2 card dealt; a gauge night with a sealed key) and
  check `tip_rect(card.target)` has area and lies inside `Rect2(Vector2.ZERO, UiScale.DESIGN)`; `first_card` is `Rect2()` with the fan shut; at a
  960x540 test area `TipOverlay.to_overlay(rect, host.tip_canvas(), ...)` is the rect scaled by `UiScale.frame_scale()` and moved by `design_offset()`.
  `Tips.allowed` is false here (headless), so a Game built headless has no `Tips` child and no `TipOverlay` child (F16: a real check; an empty
  `Tips.history()` would be true with no node at all).
- [ ] **Step 2: Run** import, `--only=test_tip_rects.gd`. Expected FAIL.
- [ ] **Step 3: Implement** the hooks and Game's wiring.
- [ ] **Step 4: Run** `--only=` `test_tip_rects.gd`, `test_slot_screens.gd`, `test_god_chamber.gd`, `test_chamber_layout.gd`, `test_world_map.gd`, `test_god_select_art.gd`: `failures=0`. REFS_T `bad=0`.
- [ ] **Step 5: Commit** `feat: tutorial hooks on the slot select, god select, Chamber, World Map and Prepare`.

### Task 5: Screen hooks B: Results, Ability Tree, Faith Altar (sonnet, no review)

Spec §6 (results table). Needs 2, 3.

**Files:**
- Modify: `src/game/ui/results_screen.gd` (`row_rect(kind: StringName) -> Rect2` from `_draw_night()`'s layout), `skill_tree_screen.gd`, `faith_screen.gd`, `tests/test_tip_rects.gd`.

**Interfaces (produces):** ResultsScreen (`&"results"`) `gain` = the Divine Power line, `wish_rows` = the wishes rows (Rect2() when the night had none);
SkillTreeScreen (`&"tree"`) `points` = `points_rect()`, `learned` = the node of the first learned key on the shown column; FaithScreen (`&"faith"`)
`first_row` = `row_rect(0)`. Same `tip_canvas()` / `screen_ready` / `screen_gone` pattern as Task 4.

- [ ] **Step 1: Extend** `tests/test_tip_rects.gd`: a won god night's results (with two wishes) give `gain` and `wish_rows` with area, inside the design
  frame, `gain` above `wish_rows`; with no wishes `wish_rows` is Rect2(); the tree of a fresh god gives `points` and `learned` with area; Faith gives `first_row`.
- [ ] **Step 2: Run** `--only=test_tip_rects.gd`. Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `--only=` `test_tip_rects.gd`, `test_results.gd`, the skill tree and Faith suites (`grep -l "SkillTreeScreen\|FaithScreen" tests/*.gd`): `failures=0`.
- [ ] **Step 5: Commit** `feat: tutorial hooks on the Results, the Ability Tree and the Faith Altar`.

### Task 6: Mission hooks: HUD targets, conditions, blockers, the freeze (sonnet, task review)

Spec §5.3 (freeze), §5.4, §6 (mission and cube targets). Needs 2, 3.

**Files:**
- Modify: `src/game/mission.gd` (host contract), `src/game/ui/hud.gd` (`mark_rect`, `world_rect`, `gaze_rect`, `nearest_tag_rect`), `tests/test_tip_rects.gd`,
  `tests/run_all.gd` (SUITES: F17, `--only` of an unregistered suite gives suites=0 checks=0, a failure).
- Create: `tests/test_mission_tip_host.gd`.

**Interfaces (produces):**
- `Hud.mark_rect(p: Variant) -> Rect2` (a person's on-screen mark, Rect2() for null, freed, dead or off screen); `Hud.world_rect(ground: Rect2) -> Rect2`
  (a ground rect's screen box); `Hud.gaze_rect() -> Rect2` (Rect2() while `gaze_bar_shown()` is false); `Hud.nearest_tag_rect() -> Rect2` (the
  on-screen tag nearest the view's centre in this frame's `_layout`).
- `Mission`: host key `&"mission"`, or `&"cube"` while `_director is CubeDirector`; registered as a host only on a god night (`god_night`) that is not
  `CrusadeBook.is_crusade(mission_id)` (F19: Crusade War, the DEV board, Sandbox and the test Board get no tips); `Tips.screen_ready(self, key)` when
  the intro ends (with `Tips.event(&"intro_done")`), `screen_gone` on teardown; `tip_canvas()` = `_hud`; `tip_rect()` resolves each target explicitly
  (F11): `objectives` = `objective_rect()`, `task` = `task_rect()`, `clock` = `clock_rect(<HUD width>)`, `suspicion` = `suspicion_plate()` (spec §3),
  `traits` = `traits_plate_rect()`, `banner` = `banner_rect(<HUD width>)`, `wishes` = `wishes_rect()`, `ascend` = `ascend_rect()`, `rule_plate` =
  `status_rect()`, `struck_wish` = `wishes_rect()`, `bar` = `bar.rect(view)`, `tile:<key>` = that key's `tile_rect(i, view)` when the bar is open,
  else the strip, `first_tile` = `tile_rect(0, view)` (else the strip), `cast_tile` = `bar.armed_rect(<the HUD's picked slot>, view)`, `gaze`,
  `nearest_tag`, `keeper` (`mark_rect(_crowd.bell.keeper)`), `watchman` (`mark_rect` of the director's `watchman(0)` while at his post, else of the live carrier
  `running().messenger`; Variant reads), cube `maze`, `gate_spot` (the first free gate's cells), `tree` (`maze.tree_at()`).
- `tip_done(cond)`: `camera_moved` (camera moved >= `CAM_PAN` ground units since the card showed), `watchman_seen` (F6: the zoom changed since the card
  showed and the watchman, on a Starfall night, or else the nearest tag, lies inside the view, so m_camera closes on every night), `bar_open`, `armed`
  (any slot is the HUD's picked slot, m_arm's own condition on a normal night, F5), `armed:<key>` (that key's slot is the HUD's picked slot), `main_done` (`_rules.main_done`),
  `gate_set` (`CubeDirector.stones_free()` fell since the card showed).
- `tips_blocked()`: ThreatAlert `card_shown()`, `in_intro()`, `info_open()`, `legend_open()`, `_ending`, `_hud.banner_up()`, the deploy panel up;
  `tip_clock()`: `_rules.time_left`, INF with no clock or `free_play`; `tip_god_type()`: the god's type ("" off a god night; defined here once, Task 9 only consumes it).
- `tip_freeze(on: bool, paused: bool)`: on → `set_frozen(true)`; off → `set_frozen(false)` only if not `paused`, `info_open()` or `legend_open()`
  (the `_on_info_closed` rule); `_on_info_closed` and `_on_legend_closed` in turn keep the night frozen while an explain card is up (`Tips.current()`
  is an explain card).

- [ ] **Step 1: Write the failing tests.** `tests/test_tip_rects.gd`: a headless Warning world with a Hud (as `tests/test_hud*.gd` build one) gives
  `objectives`, `task`, `clock`, `bar`, `tile:<first key>` and `watchman` with area inside the area at 640x360 and 1920x1080; `gaze` is Rect2() on
  The Warning (TUT-4). The loop (F18, spec §9): for every `TipBook.for_screen(&"mission")` and `&"cube"` card the test builds the state its trigger
  needs (a cube world as the cube tests build one) and checks the card's resolved target has area and lies inside the area, so wishes, suspicion,
  traits, ascend, banner, rule_plate, struck_wish, keeper, nearest_tag, cast_tile, first_tile and the cube `maze`, `gate_spot` and `tree` are all covered.
  `m_arm` resolves `first_tile`/`armed` on a night of no god type; `watchman_seen` closes on a non-Warning night (zoom, nearest tag).
  A Crusade night and a non-god night register no host (F19). `tests/test_mission_tip_host.gd`: `mark_rect` of a freed person and of `null` is Rect2() with no error (Review Focus 2); the
  `watchman` target follows the relay's carrier after a seen kill; `tip_freeze(false, true)` leaves the night frozen, `(false, false)` with the legend
  open leaves it frozen, `(false, false)` alone unfreezes; closing Mission Info while an explain card is up keeps the night frozen; `tip_clock()` reads
  `time_left`; `tips_blocked()` true while the intro runs and while a banner is up; on the frame an explain card closes a left click is not cast
  (`rules.cast_made` not emitted, Review Focus 1).
- [ ] **Step 2: Run** `--only=test_tip_rects.gd`, `--only=test_mission_tip_host.gd`. Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** both (registered in `run_all.gd`), plus `test_info_panel.gd`, `test_freeze.gd`, `test_intro_tour.gd`, `test_ui_resolution` suites (`grep -l "set_test_area" tests/*.gd`): `failures=0`. REFS_T `bad=0`.
- [ ] **Step 5: Commit** `feat: tutorial hooks in the mission: HUD targets, action conditions, blockers and the freeze rule`.

### Task 7: First-time events (sonnet, no review)

Spec §5.2 (events), §6 (mission and later-firsts tables). Needs 6.

**Files:**
- Create: `src/game/mission/mission_tips.gd`, `tests/test_mission_tips.gd`.
- Modify: `src/game/mission.gd` (builds a `MissionTips` only when `Tips.on()` on a god night (`god_night`) that is not `CrusadeBook.is_crusade(mission_id)`, F19; steps it in `_process` after the HUD), `src/game/ui/hud.gd` (`var why_count := 0`,
  +1 when a why-not banner shows, hud.gd:1642), `tests/run_all.gd`.

**Interfaces (produces):** `class_name MissionTips extends RefCounted`; `func setup(m: Mission) -> MissionTips` (F30: typed; the test builds a headless
Warning world with a Hud as Task 6 does, no stub; connects `rules.cast_made`);
`func step() -> PackedStringArray` (the events that became true this frame, each once a night, also passed to `Tips.event()`): `first_tag` (any tag
on screen), `first_cast`, `first_why_not` (`why_count` rose), `first_gaze` (gaze fraction > 0), `keeper_sent` (the bell's keeper carries a warning or
the bell is called), `first_suspicion` (suspicion > 0), `first_wish` (`wishes_rect()` has area), `first_traits` (traits plate shown),
`threat_cleared` (ThreatAlert `card_shown()` went true then false), `ascend_shown` (`ascend_shown()`), `cube_plan` (a CubeDirector in PLAN), and at
the first step `first_day` (DAY look), `first_tier2_night` (`def.tier >= 2`), `first_hunt` (`GodNight.is_hunt`); `wish_failed` when a wish row turns
failed. No allocation per frame when nothing changed.

- [ ] **Step 1: Write the failing test** `tests/test_mission_tips.gd` on a headless Warning world with a Hud (F30): each event fires once on its edge and
  never twice in a night; `threat_cleared` needs the up-then-down edge; with `Tips.on()` false the Mission builds no `MissionTips` (`_mission_tips ==
  null`); nor on a Crusade War id or a non-god night (F19).
- [ ] **Step 2: Run** import, `--only=test_mission_tips.gd`. Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `--only=test_mission_tips.gd`, `test_tips.gd`: `failures=0`. REFS_T `bad=0`.
- [ ] **Step 5: Commit** `feat: the mission raises the tutorial's first-time events`.

### Task 8: TutorialNightDirector, the guided Warning (opus, task review)

Spec §7, TUT-2, TUT-3, TUT-8, TUT-9, TUT-10, TUT-14, TUT-15. Needs 1 and 2 (F13: `TutorialNight.ID` and `tutorial_night.gd` come from Task 2). Own worktree (Parallel lanes).

**Files:**
- Create: `src/game/mission/tutorial_night_director.gd`, `tests/test_tutorial_night.gd`.
- Modify: `src/game/god/tutorial_night.gd` (`SEED`, `CLOCK_MULT`, `dress()`), `src/game/god/god_night.gd` (`def_for` branch), `tools/dev/behaviour_check.gd`
  (`--scenario=tutorial`, F12: its god-route condition at line 723, the loadout and the act dispatch special-case `scenario == "tutorial"` and call
  `GOD_T1.act("warning", type, ...)`), `tests/run_all.gd`. `tools/dev/routes/god_t1.gd` is **not** edited: `SCENARIOS` and `FILES` stay as they are
  (`test_god_routes.gd:89` and `test_hunt_tools.gd:68` assert it).

**Interfaces (produces):**
- `TutorialNight.SEED := 1`, `CLOCK_MULT := 1.5`; `static func dress(def: MissionDef, slot: GodSlot) -> MissionDef`: The Warning's board def as the
  god plays it, with `director = TutorialNightDirector`, `clock = TierBook.clock(1) * CLOCK_MULT + slot.extra_clock()`, `brief = ["One star falls over
  the town.", "One watchman saw it. He will run to wake the bell."]`, `goal = "Stop the warning before it reaches the Temple"`, `goal_label = "The
  warning dies"`, `lose = "The warning reaches the Temple, or dawn comes with it alive"` (TUT-15: a toll alone is not a loss); `def.id` stays `"warning"` (TUT-7).
- `GodNight.def_for(slot, TutorialNight.ID, ...)` = `TutorialNight.dress(<the "warning" def built as today>, slot)`.
- `class_name TutorialNightDirector extends StarfallDirector`: Numbers' consts; `_init()` sets `star_falls = [[INF, STARS[POST][1], STARS[POST][2]]]`
  (one watchman, no layout drawn, TUT-9); `var guided := false` (set by Mission before the first step, Task 9); `var released := false`;
  `func release() -> void` (once: `star_falls[0][0] = _clock + SET_OFF_AFTER`); first step with `guided == false` releases at once;
  `holds_time() -> bool` = `not released`; `casts_open() -> bool` = `released`; `refused_words(slot, reason)` = `REFUSED` while held;
  `_omen()` overridden with the base body and only the banner words changed to "STOP THE WARNING" (F27: one watchman); `tags()` labels the watchman `HELD_TAG` while held (then the base's countdown tag); `step_seconds()` 0 while held; `tour()` three stops (his post:
  "The watchman at the Main Gate saw the star. He waits at his post for now.", the bellkeeper, the Temple), no clock text while held;
  `wish_fits(def)` false for A Father's Return (TUT-10); `func out_spot() -> Vector2` (walkable ground outside the walls nearest his post, for
  Passage's target, Task 9).
- behaviour_check `--scenario=tutorial --case=none|play --god=<type>:1 --seed=N`: Aldermere, the fresh god's def (`GodNight.def_for(GodSlot.make(1, type,
  N), TutorialNight.ID)`), not guided (released at the first step), the type's `warning.gd` `act_<type>`; result line as the Warning's
  (`won=.. reason=..`).

- [ ] **Step 1: Write the failing test** `tests/test_tutorial_night.gd` (world as `test_starfall._world()`, with `TutorialNight.dress` on a fresh slot's def):
  ```
  t.check(def.id == "warning" and def.director == TutorialNightDirector and is_equal_approx(def.clock, 450.0))
  t.check(d.stars_total() == 1 and d.layout.is_empty() and d.post_of(0).distance_to(StarfallDirector.STARS[1][1]) < 1.0)
  # guided, never released, 120 s: at_post(0), time_left == 450, every cooldown and Might unchanged, not finished, threats() empty,
  #   casts_open() false, the watchman's tag is HELD_TAG, tour() has 3 stops and no "inf" in any text
  d.release(); t.near(d.sets_off_in(0), 40.0, 0.1); d.release(); t.near(d.sets_off_in(0), 40.0, 0.1)   # once
  # after release, nothing done: he sets off by 41 s, and the night is lost (finished, not won, reason lantern) before the clock ends
  # not guided: released on the first step (sets_off_in(0) ~ 40 at t ~ 0)
  # a seen kill relays: his death with a citizen beside him (as test_starfall.gd's `relays == 1` cases, near lines 175 and 572-590, F15) -> warning alive, relays == 1
  # TUT-15: the bellkeeper reached and the bell tolled, the Temple not reached -> not finished, not lost; lost only when a Herald reaches the Temple (reason lantern) or at dawn
  t.check(not d.wish_fits(<fathers_return def>) and d.wish_fits(<eyes_of_the_crown def>))
  t.check(Walls.outside(d.out_spot()) and d.out_spot().distance_to(d.post_of(0)) < 10.0)
  # TUT-14 (F14, the key-in-tree check stays in Task 1): for each type, tools/dev/routes/god_t1/warning.gd's act_<type> casts the key TipBook.resolved(&"m_arm", type) arms
  ```
- [ ] **Step 2: Run** import, `--only=test_tutorial_night.gd`. Expected FAIL.
- [ ] **Step 3: Implement** the director, `dress()`, the `def_for` branch and the behaviour_check scenario. Do not change `StarfallDirector` or
  `WarningDirector` behaviour (only overrides here); if a base method must become overridable, keep its body identical.
- [ ] **Step 4: Run** `--only=` `test_tutorial_night.gd`, `test_starfall.gd`, `test_warning_rework.gd`, `test_warning_variety.gd`, `test_wishes_warning.gd`, `test_god_routes.gd`, `test_hunt_tools.gd` (SCENARIOS unchanged): `failures=0`. REFS_T `bad=0`.
- [ ] **Step 5: The gate** (TUT-14): `bash $H --slots=6 "tutorial: gate" -- bash -c 'for t in ruin death veil passage decree dominion; do bash tools/dev/gate.sh
  tutorial --god=$t:1 --wins=3 --jobs=3 $([ $t = ruin ] && echo --with-none); done'` — six lines `gate tutorial route=god:<t> ... PASS` (wins 3/3,
  idle <= 45, ruin's `none_lost=3/3`). A failing type: fix the director first (never the opposition, never the policy's thresholds); report any change to
  `SET_OFF_AFTER`. Paste the six lines into the report.
- [ ] **Step 6: Commit** `feat: the guided first night: one watchman, held until the card that teaches the stop`.

### Task 9: The guided night in the game: offer, card, counting, sequence (sonnet, task review)

Spec §7, TUT-5, TUT-6, TUT-7, TUT-9. Needs 7, 8.

**Files:**
- Create: `tests/test_guided_night.gd`.
- Modify: `src/game/god/tutorial_night.gd` (`offer_due`, `accept`, `skip`, `resolve`, `card`), `src/game/god/mission_cards.gd` (`cards()`), `src/game/god/god_night.gd`
  (`look_for`, `wish_seed`, `believer_seed`, `_bank_night`, `_forfeit_night`), `src/game/god/god_slot.gd` (`read` keeps `in_night == TutorialNight.ID`),
  `src/game/game.gd` (`_on_hub_action("descend")` asks first; `_build_mission` fixed crowd seed; Mission gets `guided`), `src/game/mission.gd`
  (`tip_sequence()`, `tip_shown()`, `tips_off()`, `watchman_out` target, sets `director.guided`), `src/game/ui/world_map.gd` (card type "Guided night"),
  `src/game/ui/mission_card_art.gd`, `src/game/descend/scale_book.gd`, `src/game/descend/tier_book.gd` (F26: the card's art, `card_lines` and `type_of` map
  `TutorialNight.ID` to `"warning"`, no new art; only the files that need it are touched),
  `src/game/mission/mission_info.gd` (`TutorialNight.ID` joins `MissionInfo.IDS`; entry `TutorialNight.ID`; `panel_for` reads it when the director is a TutorialNightDirector), `tests/run_all.gd`.

**Interfaces (produces):**
- `TutorialNight.offer_due(slot) -> bool` (`tutorial_night == PENDING and night == 0 and in_night == ""`); `accept(slot)` → `GUIDED`; `skip(slot)` →
  `SKIPPED`; `resolve(slot)` (`PENDING`/`GUIDED` → `DONE`); `card() -> MissionCard` (`MissionCard.make(ID, 1, 1)`).
- `MissionCards.cards(slot, town)`: `[TutorialNight.card()]` alone while `tutorial_night == GUIDED` and `town == Conquest.HOME`; unchanged otherwise.
- `GodNight`: `look_for(slot, ID)` = `Town.Look.NIGHT`; `wish_seed`/`believer_seed` for `ID` from `TutorialNight.SEED` alone; `_bank_night` and
  `_forfeit_night` with `ID` skip `last_mission`, `bag_mark` and `_keep_bests` (night, Divine Power, believers, Faith and Notice as any Tier 1 night)
  and every bank/forfeit calls `TutorialNight.resolve(slot)`.
- Game: Descend at the Chamber with `Tips.on() and TutorialNight.offer_due(god)` shows `show_choice("A guided first night?", "One easy night on The
  Warning that shows you every part of the screen.", "Yes", "Skip")`; Yes → `accept`, No → `skip`; write the god; then `hub:descend`. Crowd seed
  `TutorialNight.SEED` when `TutorialNight.is_id(mission_id)`.
- Mission on a TutorialNightDirector: `director.guided = Tips.on()` before the first step; `tip_sequence()` = `TipBook.GUIDED` (`m_wishes` left out
  when `wishes_rect()` is empty); `tip_shown(TipBook.RELEASE_ON)` → `director.release()`; `tips_off()` → `director.release()` (Review Focus 3);
  `tip_god_type()` (Task 6) feeds the per-type m_arm/m_cast; `watchman_out` = `mark_rect(watchman)` merged with `world_rect` round `director.out_spot()`.

- [ ] **Step 1: Write the failing test** `tests/test_guided_night.gd`:
  ```
  # states: make -> offer_due; accept -> GUIDED, offer_due false; skip -> SKIPPED; a banked normal night on PENDING -> DONE, SKIPPED stays SKIPPED
  t.check(MissionCards.cards(guided).size() == 1 and MissionCards.cards(guided)[0].id == TutorialNight.ID)
  t.check(MissionCards.cards(guided, "capital") == <today's>, and for seeds 1-5 cards(pending) == cards(<same slot, state done>))
  # bank(slot, ID, cast, won outcome): night 1, last_mission "", bag_left(1) unchanged, bests empty, DONE; dp equal to bank(twin, "warning", same outcome)
  # forfeit with in_night == ID: last_mission "", bag unchanged, DONE, Notice +NOTICE_LOST; a lost night (main false) banks DONE too
  # GodSlot write/read keeps in_night == ID (a reopened game forfeits it: Game.load_god path)
  # look_for(slot, ID) == NIGHT for 20 seeds; wish_seed(a, ID) == wish_seed(b, ID) for two gods of different seeds
  # Back from Prepare or the map keeps GUIDED and offer_due stays false (Review Focus 4)
  # sequence: a Tips node + a Mission-like host on a tutorial world shows exactly TipBook.GUIDED in order (action cards closed by setting their
  #   conditions), release() called exactly when m_cast shows; Tips.turn_off() at m_bar -> released, sets_off_in(0) ~ 40, night unfrozen (Review Focus 3)
  # F7: with the watchman off screen for 30 s m_cast still shows (centred) and release() runs; the night is never held for good
  # F8: Options -> Tips Off from pause calls Tips.turn_off(): host tips_off(), director.release(), night unfrozen (as Esc -> Yes)
  # F26: the guided card's art, card_lines and type_of resolve (placeholders are not used); `TutorialNight.ID` is in MissionInfo.IDS
  # passage's m_cast target watchman_out encloses the watchman's mark; ruin's is the watchman's mark
  # MissionInfo.panel_for(tutorial rules): purpose and cards from entry(ID), test_mission_info._violations([ID]) empty
  ```
- [ ] **Step 2: Run** import, `--only=test_guided_night.gd`. Expected FAIL.
- [ ] **Step 3: Implement.** Mission Info entry copy: one watchman, the bellkeeper, the Temple, the clock (3-4 cards, verbs only).
- [ ] **Step 4: Run** `--only=` `test_guided_night.gd`, `test_tutorial_night.gd`, `test_tips.gd`, `test_mission_cards` (`grep -l MissionCards tests/*.gd`), `test_god_slot.gd`,
  `test_mission_info.gd`, `test_world_map.gd`: `failures=0`. REFS_T `bad=0`.
- [ ] **Step 5: Commit** `feat: the Chamber offers a guided first night; it counts as a Tier 1 night and leaves the rotation alone`.

### Task 10: Options rows and the Mission Info replay (sonnet, no review)

Spec §5.5. Needs 2.

**Files:**
- Modify: `src/game/ui/options_panel.gd`, `src/game/ui/pause_menu.gd` and `title_screen.gd` (pass the reset), `src/game/game.gd` (F21: it holds the open
  god, so it builds the reset Callable `Tips.show_again(god)` for `PauseMenu.setup` and `TitleScreen.setup`), `src/game/ui/info_panel.gd` (replay line),
  `src/game/mission.gd` (`replay_asked` → `Tips.replay(&"mission")`), `tests/test_options.gd`, `tests/test_info_panel.gd`.

**Interfaces (produces):** `OptionsPanel.ROWS` gains `["tips", "Tips"]` (in `TOGGLES`) and `["tips_reset", "Show tips again"]` (new
`ACTIONS := ["tips_reset"]`: Enter or a click asks "Show every tip again? Yes / No"); `PANEL`/`BAR_TOP` per Numbers; `setup(s, path, reset :=
Callable())` (Yes calls `reset`; Title's clears the global seen, Pause's also the open god's: both through `Tips.show_again`). Setting the Tips toggle to Off
calls `Tips.turn_off()` (F8: host `tips_off()` and `director.release()` run, the guided night is not left held); On just sets the flag. `InfoPanel`:
`signal replay_asked`, `func replay_rect() -> Rect2` (a short "Replay tips" line in the footer, shown only when `Tips.on()`), a click on it emits.

- [ ] **Step 1: Extend the tests.** `test_options.gd`: 7 rows; every `bar_rect`/`box_rect` inside `PANEL`; `PANEL` inside 640x360; the footer inside
  `PANEL`; ticking Tips off writes `[view] tips=false` to the test file and calls `Tips.turn_off()` (a stub host sees `tips_off()`); the reset row calls `reset` only after Yes, never on No or Esc.
  `test_info_panel.gd`: no replay line with no Tips node; with one, a click on `replay_rect()` emits `replay_asked` once.
- [ ] **Step 2: Run** `--only=test_options.gd`, `--only=test_info_panel.gd`. Expected FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** both plus `test_tips.gd`: `failures=0`. REFS_T `bad=0` (F20: `mission.gd` is touched).
- [ ] **Step 5: Commit** `feat: Options turn tips on or off and show them again; Mission Info replays the night's tips`.

### Task 11: FLOW's guided path and the reference row (sonnet, no review)

Spec §9. Needs 9, 10.

**Files:**
- Modify: `src/game/game.gd` (`_flow_tutorial(step)` after `_flow_endless` in `_flow_test()`), `tools/dev/refs/references.tsv` (one row).

**Interfaces:** consumes `Tips.history()`, `Tips.next()`, TipOverlay's choice, `TutorialNight`, the Mission host conditions.
- `_flow_tutorial`: makes a Tips node on `FLOW_TEST_SETTINGS` with `tips = true`, frees it at the end; slot 3 (removed at the end); god **death**;
  every explain card through `Tips.next()`; action cards met as a player would (camera moved `CAM_PAN` + 1 and a zoom step, `bar.toggle()`, the
  Death Mark slot picked, cast through `rules.cast` on the watchman's ground). Steps (one FLOW line each): the offer shows on Descend and Yes deals the
  one guided card; Chamber, World, Prepare cards in TipBook order; the mission's `Tips.history()` slice equals `TipBook.GUIDED` (less `m_wishes` with
  no wishes); the watchman holds his post until `m_cast` (`sets_off_in(0)` INF before, ~40 after); the night is won within 30 s of the cast and
  `m_ascend` shows; Results show `rs_gain` and `rs_wishes`; Continue opens the Chamber; the god file reads `tutorial_night == done`, `night == 1`,
  `last_mission == ""`, bag unchanged.
- Reference row (references.tsv, after the `warning_*` rows): `tutorial_death_play	--scenario=tutorial --case=play --god=death:1 --seed=1	<checksum>	won=true reason=warning`.

- [ ] **Step 1: Write** `_flow_tutorial` and the row with checksum `0`.
- [ ] **Step 2: FLOW alone** (quiet, plugged-in machine; memory `flow-needs-quiet-machine`): `bash $H "tutorial: flow" -- bash -c 'timeout 900 $G --path .
  --audio-driver Dummy --scene res://scenes/game.tscn -- --flow-test 2>&1 | grep -a "FLOW "'`. Expected `FLOW result checks=N failures=0`, the new lines `ok`.
- [ ] **Step 3: Record** (F28, every run through `$H`): `bash $H --slots=3 "tutorial: refs" -- bash -c "bash tools/dev/refs_check.sh --only='^tutorial_' > /tmp/tut_refs.txt;
  bash tools/dev/refs_record.sh /tmp/tut_refs.txt --checksums --only='^tutorial_'"`, then `bash $H --slots=3 "tutorial: refs" -- bash tools/dev/refs_check.sh --only='^tutorial_'`
  twice: `bad=0` both (stable), result `won=true reason=warning`. REFS_T (through `$H`) `bad=0`.
- [ ] **Step 4: Commit** `test: FLOW walks the guided first night; one reference row for it`.

**Milestone review** (after Task 11, before Task 12): opus, the whole branch against the spec and this plan; one fix wave, sonnet re-review (kak-milestone §2).

### Task 12: Landing (controller or sonnet, no review)

**Files:**
- Create: `docs/KAK_Tutorial_Rulings.md` (TUT-1 to TUT-15 and every `Ruling:` line made while building; the open items: the play test of G1, wording review
  of every card, `SET_OFF_AFTER` and `CLOCK_MULT` after the play test, §11's follow-ups).
- Create: `Desktop\KAK Test Builds\Play - Guided first night.bat` outside the repo (memory `test-bat-files`): runs `--tips-test` (Task 2, F22: its own
  `user://test_tips_play_*` save, settings and god files, removed at start, opening on the slot screen), tips on; no flag in `Tips.allowed`'s old list.

- [ ] **Step 1: Seat** `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/seat.sh status`; `seat.sh claim tutorial "Tutorial" "spotlight cards + guided night"` (wait for a free seat).
- [ ] **Step 2: GitHub checks** `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/ci.sh --wait --seat=tutorial` — every suite part and reference shard passes, no
  MISMATCH or FLIP on an existing row (frame-time FAILs are report-only). A real FAIL: fix, commit, run again.
- [ ] **Step 3: Rulings doc** written and committed: `docs: Tutorial rulings`.
- [ ] **Step 4: Stage** `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/stage.sh "tutorial: spotlight cards + guided first night" --tests=test_tip_book.gd,test_tips.gd,
  test_tip_overlay.gd,test_tip_rects.gd,test_mission_tip_host.gd,test_mission_tips.gd,test_tutorial_night.gd,test_guided_night.gd,test_options.gd,test_info_panel.gd
  --refs='^(tutorial_.*|digest|crowd_check|warning_.*|starfall_.*|god_[a-z]+_warning_.*|wish_warning_.*)$'` (no `--gate`: the tutorial gate is not a god_gate scenario; re-run
  Task 8 Step 5 first if staging moved mission code). Expected `stage.sh: PUSHED feat/staging = <sha>`. A mismatch on any existing row: STOP, never `--rerecord`.
- [ ] **Step 5: Release the seat** `seat.sh release tutorial`; the controller updates the Dev Ledger (`i-you-tutorial`) and the #ideas post's tag (PROGRESS
  stays until the play test passes; memory `discord-idea-done-protocol`).

---

## Self-review

- **Spec coverage.** §5.1 pieces: Tasks 1, 2, 3, 8, 4-6. §5.2 card shape: Task 1. §5.3 look/input/freeze/sound: Tasks 3, 6. §5.4 timing rules: Task 2
  (and blockers in 4, 6). §5.5 saved state, Options, Mission Info replay: Tasks 2, 10. §6 every table: Task 1 rows, Tasks 4-7 targets and events.
  §7 offer, def, one watchman, fixed pick/seed, danger held, per-type wording, event cards not forced, win/lose, counting: Tasks 8, 9 (TUT-2..10).
  §8: Task 1 `violations()`. §9 suites (`test_tip_book`, `test_tips`, `test_tip_overlay`, `test_tutorial_night`, the per-screen rect test), FLOW path,
  one reference row, landing: Tasks 1-11, 12. G4 skip/off/again: Tasks 2, 3, 9, 10. Placed differently: per-type wins (gate, TUT-14), `m_gaze` (event
  only, TUT-4), `m_cast` guided-only (TUT-5). Not placeable in code: G1 (a first-time player finishes unaided) is the play test owed at landing.
- **Step scan.** Every code step names its file, signatures and the spec's values; bodies are left to the implementer except the route table and copy,
  which the spec leaves to the plan.
- **Type consistency.** `TipBook.GUIDED`/`RELEASE_ON` (T1) used in T8, T9, T11; the host contract (T2) implemented in T4-T6, T9; `TutorialNight` states (T2)
  and `ID`/`SEED`/`dress` (T8) and `offer_due`/`accept`/`resolve`/`card` (T9); `TutorialNightDirector.release`/`guided`/`out_spot` (T8) used in T9; `Hud.mark_rect`
  (T6) used in T9; `TipOverlay.show_choice` (T3) used in T9 only (T10 confirms through OptionsPanel's own confirm, F21).
- **Review Focus.** Five lines, each with its test in the owning task (T3, T2, T6, T9, T4).
- **Proportion.** The plan carries interfaces, tests, copy and numbers; no function bodies.
