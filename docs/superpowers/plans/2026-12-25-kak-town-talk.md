# Town Talk Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. The project skill `kak-milestone` sets who does what and which checks run when.

**Goal:** Citizens who stand together hold small conversations about what the god just did, past nights, tonight and daily life: a mark from far away, the words close up.

**Architecture:** A display-only layer over the crowd. `TownMemory` records what happened (this night, and the last 3 nights from the god's save). `TownTalk` finds groups, picks a topic and later the words, with its own random numbers. `TalkLayer`, under the HUD, draws marks and bubbles. The words live alone in `TalkText`.

**Tech Stack:** Godot 4.7.2, GDScript, the project's own test runner (`tests/run_part.gd`).

**Spec:** `docs/superpowers/specs/2026-12-25-kak-town-talk-design.md` (approved 2026-12-25). Read it with this plan.

## Global Constraints

- Decoration only: talk never moves a person, never changes a mind, a timer, the bell, Suspicion or a mission, and never draws from the game's own random numbers.
- Talk is off in the reference tools, the test runner, FLOW, scripted runs, benches and captures, unless the run passes `--talk`; off in pockets (the Cube), the War Field, crusade nights and Remembrance.
- Never touch `src/game/war/*`, `src/game/mission/crusade_director.gd`, or the worktrees `vfxProve-crusade`, `vfxProve-cw4-captains`, `vfxProve-cw4-hazards`, `vfxProve-cw4-engines`.
- Every Godot run: `timeout <s> nice -n 19 /c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh ...`, ONE at a time until more than 5 GB of memory are free. Never stop a process this session did not start.
- Full suites and full references run on GitHub only: `kak-tools/ci.sh --seat=town-talk` after `kak-tools/seat.sh claim town-talk ...`.
- Scripted runs use `user://test_*` files, never `kak_save.cfg` or a real `kak_god_<n>.cfg`.
- Freed objects: key by `get_instance_id()`, loop over an untyped array, check `is_instance_valid()` before anything else.
- Marks are placed by `DummyEnemy.tag_top()`, never by a fixed height (bigger people land later).
- Budget: within 1 frame a second of talk off, at most 6 extra draw calls far and 15 near, in Aldermere and the Capital, at zoom 0.5, 0.85 and 1.6.
- Every line is true, fits 42 letters and two rows, and never gives away a mission's secret.
- The repository is public: no private names, no email, no licensed sounds.
- After adding a `class_name`: `--headless --path . --import` once before any headless run.
- Commits end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.

Test command used below as `RUN <name>`:

```bash
timeout 900 nice -n 19 /c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh --headless --path . -s res://tests/run_part.gd -- --only=<name>
```

It passes when the last line reads `failures=0` with `checks=` above 0 (0 checks is a failure).

## Decisions this plan adds to the spec

1. **Words are picked only when a group opens.** A closed group has a topic and a mark; its lines are chosen, and start from the first one, when it opens. Otherwise groups nobody reads would use up the 220 conversations in one night.
2. **Only groups in or near the camera's view talk.** Cheaper, and nobody sees the rest.
3. **The "nothing changed" proof uses the recorded references.** Spec section 7 asked for a new tool. `behaviour_check.gd --talk` is better: whole missions with real powers in both towns must give the checksums already recorded in `tools/dev/refs/*.tsv`.

## Review Focus

1. The player ticks **Town talk** off, or picks a power, while bubbles are open: they close at once and the people are drawn back on their own spot. (Tasks 3, 4, 5)
2. A speaker dies, is lifted, or is freed in the middle of a line: the bubble closes, no error, the other people are released. (Task 3)
3. The window is resized or very wide while a bubble is open near an edge: the whole bubble stays on screen with its tail on the speaker. (Task 4)
4. The mouse rests on a mark while the camera pans or that group ends: the bubble closes, and does not jump to another group before a new rest of 0.25 s. (Task 4)
5. The Long Night's next act, a restart, or pausing in the middle of a talk: no conversation from the old act, no doubled signals, talk stands still under pause and goes on after. (Task 5)

## File structure

| File | Job |
|---|---|
| `src/game/talk/talk_text.gd` (new) | Words only, and which facts a row needs |
| `src/game/talk/town_memory.gd` (new) | What happened: this night, past nights, the save entry |
| `src/game/talk/town_talk.gd` (new) | Groups, topics, timing, shouts |
| `src/game/talk/talk_marks.gd` (new) | The marks' small texture, made in code |
| `src/game/talk/talk_layer.gd` (new) | Draws marks and bubbles; zoom, mouse, keep-clear rules |
| `src/enemies/dummy_enemy.gd`, `src/game/crowd/person.gd` | A drawing offset, a facing and the talk pose |
| `src/game/god/god_slot.gd`, `god_night.gd`, `src/game/game.gd` | The last 3 nights of each town |
| `src/game/mission.gd`, `src/game/ui/hud.gd` | Wiring; the HUD's plates as a list |
| `src/game/settings.gd`, `src/game/ui/options_panel.gd` | The tick box |
| `tests/test_town_talk_text.gd`, `test_town_memory.gd`, `test_town_talk.gd`, `test_talk_layer.gd`, `test_town_talk_mission.gd` (new) | One suite for each part, listed in `tests/run_all.gd` SUITES |
| `tools/dev/talk_shots.gd` (new) | The pictures, far and near |

---

### Task 1: The words' format, with the spec's examples

**Files:**
- Create: `src/game/talk/talk_text.gd`, `tests/test_town_talk_text.gd`
- Modify: `tests/run_all.gd` (SUITES)

**Interfaces (produces):**
- `class_name TalkText extends RefCounted`
- `const TOPICS := [&"now", &"strange", &"past", &"coming", &"tonight", &"faith", &"daily"]` (the order of spec 5.1)
- `const NEEDS := ["event", "look", "fell", "state", "mission", "won", "dead", "bell", "known", "ago", "nights", "role", "light"]`
- `const ROWS: Array` of dictionaries: `topic`, `lines`, any of `NEEDS`, and the optional `solo` (bool) and `by` (who says each line, default `[0, 1, 0, 1]`)
- `const SHOUTS := {}`: a look, or `&"collapse"`, or `&"any"` -> PackedStringArray
- `static func fits(row: Dictionary, facts: Dictionary) -> bool`
- `static func fitting(topic: StringName, facts: Dictionary) -> PackedInt32Array` (indexes in ROWS)
- `static func shout(look: StringName, roll: int) -> String`

**Facts and needs:** a row fits when every need matches: if the fact is a list, the need must be in it; if the need is a list, the fact must be in it; else they are equal. A fact that is missing never matches. `solo` must be equal to the fact `solo` (both false when absent). `max(by)` must be below the fact `people` (default 2).

- [ ] **Step 1: Write the failing tests** in `test_town_talk_text.gd`:

```gdscript
static func _fits(t) -> void:
	var row := {"topic": &"past", "mission": "tax_collector", "won": true, "lines": ["a.", "b."]}
	t.check(TalkText.fits(row, {"mission": "tax_collector", "won": true}), "every need met")
	t.check(not TalkText.fits(row, {"mission": "tax_collector", "won": false}), "one need not met")
	t.check(not TalkText.fits(row, {"mission": "tax_collector"}), "a missing fact never matches")
	t.check(TalkText.fits({"topic": &"daily", "role": 12, "lines": []}, {"role": [3, 12]}), "a need found in a fact's list")
	t.check(not TalkText.fits({"topic": &"daily", "solo": true, "lines": []}, {}), "a lone line is not for a group")
	t.check(not TalkText.fits({"topic": &"daily", "by": [0, 1, 2], "lines": []}, {"people": 2}), "three speakers need three people")
```

`_rows(t)` checks every row of `ROWS`, naming the row in the message:
  - the topic is in `TOPICS`; every other key is in `NEEDS` or is `lines`, `solo`, `by`
  - 2 to 4 lines (`solo`: exactly 1); each line has 1 to 42 letters, is plain ASCII, ends with `.`, `?` or `!`
  - `UiTheme.wrap(line, 118.0, UiTheme.TEXT_S).size() <= 2`
  - no two rows have the same lines
  - a line with "tonight" needs `light` = `&"night"`; with "today", `light` = `&"day"`
  - the word "god" appears only in topics `strange`, `faith`, or rows that need `known` = true or `state` = `&"known"` or `&"uneasy"`
  - a `mission` need is one of the 17 ids of Task 6
- [ ] **Step 2:** `--import`, then `RUN town_talk_text`. Expected: fails to load, `TalkText` not found.
- [ ] **Step 3: Implement `TalkText`** with the 15 example rows of spec 5.4 (their needs filled in, "tonight" lines with a day twin) and these shouts: fire "Fire!", lightning "Lightning!", storm "The wind!", flood "The water!", quake "The ground!", miasma "Don't breathe!", collapse "The roof!", any "Run!" and "Get inside!".
- [ ] **Step 4:** `RUN town_talk_text`. Expected: `failures=0`.
- [ ] **Step 5: Commit** `feat(talk): the words' format, and which facts a line needs`.

---

### Task 2: The town's memory, and the god's save

**Files:**
- Create: `src/game/talk/town_memory.gd`, `tests/test_town_memory.gd`
- Modify: `src/game/god/god_slot.gd` (field, `read`, `write`), `src/game/god/god_night.gd` (`bank` ~348, `forfeit` ~571), `src/game/game.gd` (`_abandon_night` ~1996), `tests/run_all.gd`

**Interfaces (produces):**
- `class_name TownMemory extends RefCounted`; `const NIGHTS := 3`, `LOOKS_MAX := 3`, `FELL_MAX := 2`, `MANY := 12`, `FRESH := 60.0`
- An entry: `{"mission": String, "won": bool, "looks": Array, "dead": "none"|"few"|"many", "fell": Array, "bell": bool, "known": bool}`
- `static func entry(mission: String, won: bool, seen: Dictionary) -> Dictionary` (`seen` = `{}` gives only mission and won, the rest empty or "none")
- `static func add(past: Array, night: Dictionary) -> Array` (newest first, at most NIGHTS)
- `static func clean(raw: Variant) -> Array` (a save's value; whatever is not a valid entry is dropped, lists are cut to their limit)
- `static func word(s: Structure) -> StringName`: `art_tag` when it is one of tavern, smithy, windmill, watermill, cathedral, bell_tower, else `role` when it is one of house, market, temple (= cathedral), dock, barracks, bridge, tower, farm, citadel, else `&""`
- `func setup(mission: String, past: Array, night: bool, crusade_in: int) -> TownMemory`
- `func watch(crowd: Crowd, env: EnvironmentField, field: EnemyField) -> void`, `func unwatch() -> void`
- `func step(delta: float) -> void`
- `func about(topic: StringName, at: Vector2, roll: float) -> Dictionary`: the facts for `TalkText.fits`, or `{}` when the topic is not true there. `light` is always set. `look`, `fell` and `ago` as in the entry; for `past` the night is picked with weights 0.60, 0.28, 0.12
- `func seen() -> Dictionary`: this night so far, as `entry()` takes it
- `GodSlot.town_nights := {}` (town -> Array of entries); `func nights_in(town: String) -> Array`; `func remember_night(town: String, night: Dictionary) -> void`
- `GodNight.forfeit(slot: GodSlot, alive := -1, seen := {}) -> Dictionary`

**What it watches:** `crowd.sign_seen` (looks of this night), `crowd.danger_landed` (an event with `PowerBook.look(key)`; none for `Suspicion.NONE`), `field.enemy_killed` (an event `&"death"`, only for a `Person`), `env.structure_destroyed` (an event `&"collapse"`, only when `word()` is not empty), `crowd.bell.rung`, `crowd.suspicion.became_known`. Two events of one kind within 2 s and 6 units are one. An event is true for a group for FRESH seconds when `at` is within 16 units x `crowd.sight_scale_at(at, point)` of it (death: 10 units).

- [ ] **Step 1: Write the failing tests** in `test_town_memory.gd`:

```gdscript
static func _keeps_three(t) -> void:
	var past: Array = []
	for i in 5:
		past = TownMemory.add(past, TownMemory.entry("m%d" % i, i % 2 == 0, {}))
	t.check(past.size() == 3 and past[0].mission == "m4" and past[2].mission == "m2", "the last three nights, newest first")
	t.check(past[0].won and past[0].dead == "none" and past[0].fell.is_empty(), "a night nobody watched: mission and result only")


static func _bad_save(t) -> void:
	t.check(TownMemory.clean("x") == [] and TownMemory.clean([1, {"won": true}, {"mission": 7}]) == [], "damage reads as no memory")
	var big: Array = []
	for i in 9:
		big.append(TownMemory.entry("warning", true, {"looks": ["fire", "storm", "flood", "quake"], "dead": "lots"}))
	var ok := TownMemory.clean(big)
	t.check(ok.size() == 3 and ok[0].looks.size() == 3 and ok[0].dead == "none", "too long is cut, an unknown word is dropped")
```

  - `_round_trip`: a slot with nights in `aldermere` and `capital` written to `user://test_town_memory.cfg` and read back is equal; a file without the key reads `{}`; an unknown town is dropped
  - `_bank`: `GodNight.bank` with `{"descend": {"main": true}, "town_night": {"dead": "many"}}` adds `{mission, won true, dead "many"}` to `slot.last_town`; a rite adds nothing; a crusade adds mission `"crusade"` with `won` from the banked result
  - `_forfeit`: `forfeit(slot)` with `in_night` = `"warning"` adds `{warning, won false, dead "none"}`; `forfeit(slot, -1, {"dead": "few"})` keeps "few"; a rite adds nothing
  - `_facts` on the `CM._setup()` crowd (as `test_animals.gd`): `about(&"now", at)` is `{}` before anything; after `crowd.danger_landed.emit("ember", [at], 1.0)` it is `event` `&"cast"`, `look` `&"fire"` at that spot, `{}` 40 units away, and `{}` after 61 s of `step`; `about(&"strange", at)` is `{}` while calm and has `state` `&"known"` after `suspicion.know(...)`; `about(&"coming", at)` is `{}` for `crusade_in` -1 and `{"nights": 2, ...}` for 2
  - `_unwatch`: after `unwatch()` no signal of crowd, env or field is connected to the memory
- [ ] **Step 2:** `RUN town_memory`. Expected: fails to load, `TownMemory` not found.
- [ ] **Step 3: Implement** `TownMemory`, the slot field (written beside `believers`, read through `clean()` for known towns only) and the two bank paths. `bank()` reads `outcome.get("town_night", {})`; `won` is `descend.main` (crusade: the banked result's `crusade.won`). In `forfeit()` read `slot.in_night` before it is cleared. `_abandon_night()` passes `_mission.town_night()` once Task 5 adds it; until then `{}`.
- [ ] **Step 4:** `RUN town_memory`, `RUN god_slot`, `RUN god_night`. Expected: `failures=0` each.
- [ ] **Step 5: Commit** `feat(talk): each town remembers the god's last three nights`.

---

### Task 3: Groups, topics and timing

**Files:**
- Create: `src/game/talk/town_talk.gd`, `tests/test_town_talk.gd`
- Modify: `src/enemies/dummy_enemy.gd` (`_sync_position` ~547), `src/game/crowd/person.gd` (`_interact_anim` ~4070), `tests/run_all.gd`, `tests/run_part.gd` (`_reset_world`: `TownTalk.enabled = false`)

**Interfaces:**
- Consumes: `TalkText.fitting`, `TalkText.ROWS`, `TalkText.shout`; `TownMemory.about`
- Produces:
  - `DummyEnemy.draw_shift := Vector2.ZERO`, added to `_draw_origin` in `_sync_position()`
  - `Person.talking := false`; `func talk_on(shift_x: float) -> void`; `func talk_face(toward: Vector2) -> void` (sets `_facing` and `_back` = false, nothing while it strides); `func talk_off() -> void`. `talk_on` and `talk_off` call `_sync_position()` and `queue_redraw()` themselves, so no art signature changes
  - `class_name TownTalk extends Node`; `static var enabled := true`; `static var open_all := false`
  - `const REACH := 1.3`, `BREAK := 2.0`, `GROUP_MAX := 3`, `SIDE := 3.5`, `SCAN_SLICE := 64`, `SCAN_EVERY := 0.5`, `REST := Vector2(6, 14)`, `LINE := Vector2(2.5, 4)`, `SHOUTS_MAX := 4`, `SHOUT_SECONDS := 1.2`, `STEP_DOWN := 0.35`, `QUIET := 3`, `SEED_OFFSET := 73`
  - `class Talk`: `people: Array`, `topic: StringName`, `mark: StringName`, `mood: StringName` (`&"daily"`, `&"worry"`, `&"fear"`, `&"faith"`), `lines: PackedStringArray` (empty until opened), `line: int`, `age: float`, `shout: bool`; `func speaker() -> Variant`; `func text() -> String`; `func before() -> String` (the line before, or "")
  - `var talks: Array`, `var shouts: Array`
  - `func setup(crowd: Crowd, memory: TownMemory, seed_value: int) -> TownTalk`
  - `func attach(rules: Rules) -> void` (called for each act; null in tests)
  - `func step(delta: float) -> void` (called by `_process`), `func open(t: Talk) -> void`, `func clear() -> void`
  - `static func allowed(args: PackedStringArray) -> bool`: `enabled`, and either `--talk` in `args` or none of `--flow-test`, `--mission-test`, `--bench`, `--capture` in `args` and not headless

**Rules a test cannot show alone:**
- Free to talk: valid, alive, not a soldier, not `inside`, `mind == CALM`, no goal, no statuses, `not crowd.held_by_mission(p)`, and not the `who` of any tag of the director, the Lantern, the descent or `crowd.thought_tags()`. The tagged people are collected once each `SCAN_EVERY`, as instance ids.
- In view: `p.position` inside `Person.view.grow(64)`; with no `Person.view` area, everybody.
- The scan reads `SCAN_SLICE` citizens a frame into a list, then groups them by a grid of `REACH`-sized cells, nearest first.
- Topic: walk `TalkText.TOPICS`; skip one that is not true here, has no fitting row left unused, or is already the topic of half the talks or more (from 4 talks up); from the others take it with chance `1 - STEP_DOWN`, else step down; `daily` always holds. `faith` needs a `CitizenProfile.Faith.BELIEVER` in the group; the Faithful count as nobody special.
- `now` and `known` have mood fear when the look is unnatural or the town knows, else worry.
- Marks: lightning, fire, wind (storm), water (flood), crack (quake, collapse), sick (miasma), skull (death, many dead), eye (unnatural, noise, `strange`), bell, sword (`coming`), sun (`tonight`), dots (`daily`, `faith`).
- A line lasts `clampf(1.2 + 0.065 * letters, LINE.x, LINE.y)` seconds. An unopened talk lasts 8 to 14 s.
- A row with a `role` is started by the person of that role. A used row comes again only when no unused row of its topic fits.
- `danger_landed` ends every talk within its radius + 6 units and starts up to `SHOUTS_MAX` shouts from living citizens there, with words from `TalkText.shout`.
- With fewer than `QUIET` talks in view, one person standing alone may start a `solo` row.

- [ ] **Step 1: Write the failing tests** in `test_town_talk.gd`, on `CM._setup()` with two calm citizens put 0.4 units apart in the market:

```gdscript
static func _nothing_moves(t, crowd: Crowd, talk: TownTalk) -> void:
	var before: Array = []
	for p in crowd.citizens:
		before.append([p.ground_pos, p.mind, p.stay_left, p.rng.state])
	var crowd_rng: int = crowd._rng.state
	TownTalk.open_all = true
	for i in 1200:
		talk.step(0.05)
	var same := crowd._rng.state == crowd_rng
	for i in crowd.citizens.size():
		var p: Person = crowd.citizens[i]
		same = same and [p.ground_pos, p.mind, p.stay_left, p.rng.state] == before[i]
	t.check(same, "a minute of talk moves nobody and draws no number of theirs")
```

  - `_pair`: after 3 s of steps one talk holds both; their `draw_shift.x` differ by 7; both `talking`; the two `_facing` are opposite
  - `_ends`: for each of dead, `inside`, frightened (`mind = FLEE`), given a goal, moved 3 units, and freed (`free()` in the middle of a line): the next `step` drops the talk, the others have `draw_shift == Vector2.ZERO` and `talking == false`, and no script error is logged
  - `_held`: a person held by a `mission_holds` hook, and one carrying a tag, are never in a talk in 60 s
  - `_no_repeat`: a pair with 60 s of daily talks never shows one row twice while an unused fitting row is left
  - `_topics`: after `danger_landed.emit("ember", ...)` beside the pair their next talk is `now` with mark `fire`; with ten groups, no topic but `daily` is on more than half of the talks
  - `_lazy`: a talk that was never opened has no `lines` and uses no row; `open()` starts at line 0
  - `_shouts`: a danger among 20 people gives 1 to 4 shouts, gone after 1.3 s
  - `_solo`: one person alone in view gets a `solo` row in the end
  - `_faithful`: a group with a `FAITHFUL` and no believer never has topic `faith`
  - `_allowed`: false for `["--flow-test"]` and when `enabled` is false; true for `["--bench", "--talk"]`
- [ ] **Step 2:** `RUN town_talk`. Expected: fails to load, `TownTalk` not found.
- [ ] **Step 3: Implement** the `Person` and `DummyEnemy` changes, then `TownTalk`.
- [ ] **Step 4:** `RUN town_talk` (this also runs the two suites whose names contain it), `RUN people_art`, `RUN animals`, `RUN fair_life`. Expected: `failures=0` each.
- [ ] **Step 5: Commit** `feat(talk): groups of citizens talk, pick a topic and shout at a danger`.

---

### Task 4: Marks and bubbles on screen

**Files:**
- Create: `src/game/talk/talk_marks.gd`, `src/game/talk/talk_layer.gd`, `tests/test_talk_layer.gd`
- Modify: `src/game/ui/hud.gd` (add `plates()`), `tests/run_all.gd`

**Interfaces:**
- Consumes: `TownTalk.talks`, `.shouts`, `.open()`; `Talk`; `Hud.tag_layer_on()`, `Hud._layout`
- Produces:
  - `Hud.plates() -> Array[Rect2]`: `overlay_rects()`, `events_rect`, `slots_rect`, `stack_rect`, `gaze_rect`, `info_button_rect`, and each shown tag's label and diamond of the last layout; empty ones left out
  - `class_name TalkMarks extends RefCounted`: `const CELL := Vector2i(15, 15)`; `static func atlas() -> Texture2D`; `static func region(mark: StringName, mood: StringName) -> Rect2`; the 12 pictures as rows of text in the file
  - `class_name TalkLayer extends Control`; `const MARKS_MAX := 14`, `OPEN_MAX := 3`, `ZOOM_OPEN := 1.15`, `ZOOM_CLOSE := 1.05`, `HOVER_IN := 0.25`, `HOVER_OUT := 0.4`, `WORDS_W := 118.0`
  - `const FILL := {&"daily": Color("f2e8cf"), &"worry": Color("f0c868"), &"fear": Color("e8604f"), &"faith": Color("b79ae8")}`, `const INK := Color("1a1420")`
  - `func setup(talk: TownTalk, hud: Hud, camera: CameraShake) -> TalkLayer`; `var folded := Callable()` (true while a power is picked); `var shown := Callable()` (false in the intro, under pause, at the end)
  - `static func near_open(was: bool, zoom: float) -> bool`
  - `static func choose(cands: Array, view: Vector2, most: int) -> Array`: cands are `{"at": Vector2, "topic": StringName}`; on screen only, topics other than `daily` and `faith` first, then the nearest to the middle
  - `static func bubble(words: Vector2, tail: Vector2, view: Vector2) -> Rect2`: over the tail, moved sideways or down so that all of it is on screen
  - `func hover(point: Vector2, delta: float) -> void`

**Drawing:** every mark is one `draw_texture_rect_region` from the one atlas, all marks before all bubbles, then all words. A bubble is flat rects in `FILL` with a 1-unit `INK` edge and a small tail; words by `UiTheme.text(..., UiTheme.TEXT_S, INK, 0.0)`. The line before is over its own speaker at half strength. The layer redraws only when its list of [mark, place, line, strength] changes.

- [ ] **Step 1: Write the failing tests** in `test_talk_layer.gd`:

```gdscript
static func _zoom(t) -> void:
	t.check(not TalkLayer.near_open(false, 1.10) and TalkLayer.near_open(false, 1.15), "the words open at 1.15")
	t.check(TalkLayer.near_open(true, 1.10) and not TalkLayer.near_open(true, 1.04), "and close under 1.05")


static func _on_screen(t) -> void:
	for view: Vector2 in [Vector2(640, 360), Vector2(1146, 360), Vector2(640, 480)]:
		for tail: Vector2 in [Vector2(2, 2), Vector2(view.x - 2, 4), Vector2(view.x * 0.5, view.y - 2), Vector2(3, view.y - 3)]:
			var r := TalkLayer.bubble(Vector2(118, 24), tail, view)
			t.check(Rect2(Vector2.ZERO, view).encloses(r), "a bubble at %s stays on a %s screen" % [tail, view])
```

  - `_choose`: 20 cands on screen and 5 off give 14, none off screen; the deeds come before daily talk that is nearer
  - `_hover`: a mark opens after 0.25 s of rest, not after 0.2; it closes 0.4 s after the mouse leaves; when its talk is gone the hover starts again from 0 even if another mark is under the mouse
  - `_folded`: with `folded` true no bubble is drawn, marks stay, and hover opens nothing
  - `_keep_clear`: a bubble that meets a rect of `Hud.plates()` is drawn as its mark; a mark that meets one is not drawn
  - `_atlas`: every mark and mood of `TownTalk` has its own region with at least 12 filled pixels
  - `_still`: two frames with nothing changed ask for one redraw
- [ ] **Step 2:** `RUN talk_layer`. Expected: fails to load, `TalkLayer` not found.
- [ ] **Step 3: Implement** the three parts.
- [ ] **Step 4:** `RUN talk_layer`, `RUN hud`. Expected: `failures=0` each.
- [ ] **Step 5: Commit** `feat(talk): marks from far away, words close up`.

---

### Task 5: Into the game: mission, save, Options, dev switches

**Files:**
- Modify: `src/game/mission.gd` (`_build_act` ~800, `_with_descent` ~1476, `_exit_tree`, `set_pause_hidden`), `src/game/game.gd` (~1570, `_abandon_night`, `_play_begin`), `src/game/settings.gd`, `src/game/ui/options_panel.gd`, `tools/dev/behaviour_check.gd` (~529), `tools/dev/crowd_check.gd`, `tools/dev/stall_probe.gd`, `tests/test_options.gd`, `tests/run_all.gd`
- Create: `tests/test_town_talk_mission.gd`

**Interfaces:**
- Consumes: everything above
- Produces:
  - `Mission.past_nights: Array`, `Mission.crusade_in := -1`, `func town_night() -> Dictionary` (`{}` when talk is not allowed)
  - `Settings.town_talk := true` (section `view`, key `town_talk`, anything but a bool reads true); `static var live_talk := true`, set by `apply()`
  - `TownMemory.demo() -> Array`: three made-up nights (tax_collector won, fire, few; warning lost, bell; feud won, many, tavern)
  - dev argument `--talk-past` with `--play`: the test god starts with `demo()` in its town

**Rules:**
- Talk is made once for each battlefield, after the HUD, when `TownTalk.allowed(args)`, the city is not a pocket and not the War Field, the mission is not a crusade, and `remembrance == ""`. A later act keeps the one memory, clears the talks and attaches the new rules and HUD. The mission id is the plain one (`MissionBook.split_city(id)[0]`).
- `TalkLayer` is in `_bf.hud_layer`, before the HUD. `folded` = `aim_focused()`; `shown` = not in the intro, not ending, not pause-hidden, `Settings.live_talk`.
- With `Settings.live_talk` off, `TownTalk` clears its talks and starts none; `TownMemory` goes on.
- `_with_descent(res)` adds `res["town_night"] = town_night()` only when talk is allowed, so no recorded result changes.
- Game sets `past_nights = god.nights_in(night_town)`, and `crusade_in = Conquest.nights_to_crusade(god, night_town)` only when `Conquest.crusade_state(god, night_town) == "warned"`.
- Options: the row `["town_talk", "Town talk"]` after "Short transitions", in `TOGGLES`; `ROW_GAP` 28 -> 25 so eight rows end above the footer; `toggle()` also calls `_settings.apply()`.
- `behaviour_check.gd` sets `TownTalk.enabled` and `TownTalk.open_all` to `"--talk" in args`; `crowd_check.gd` and `stall_probe.gd` set `enabled` false.

- [ ] **Step 1: Write the failing tests.** In `test_town_talk_mission.gd`, on a real `Mission` in headless with `TownTalk.enabled = true` and a test hook that stands in for `--talk`:
  - `_made`: The Warning has a memory, a talk and a layer before the HUD; the Cube and a crusade have none
  - `_off_by_option`: with three talks running, `Settings.live_talk = false` and one step leaves no talk and every `draw_shift` zero; the memory still records a fallen house
  - `_acts`: after `_build_act` runs again there is one memory, one talk and one layer; no old talk; each watched signal has one connection
  - `_pause`: `set_frozen(true)` and 2 s of frames leave `age` of every talk as it was; `set_pause_hidden(true)` hides the layer
  - `_result`: the night's result has `town_night` with `dead` "few" after one death, and no such key with `enabled` false
  - In `test_options.gd`: the `town_talk` row ticks off, is saved, is read back, `Settings.live_talk` follows at once; the last row's bar ends above the footer
- [ ] **Step 2:** `RUN town_talk_mission`, `RUN options`. Expected: failures on the new checks.
- [ ] **Step 3: Implement** the wiring.
- [ ] **Step 4:** `RUN town_talk`, `RUN options`, `RUN god_night`, `RUN board_nights`. Expected: `failures=0` each.
- [ ] **Step 5: First proof.** For the rows `tax_play_1`, `god_ruin_omens_play_1`, `capital_bishop_play_1` and `capital_armoury_play_1`, run their recorded arguments from `tools/dev/refs/*.tsv` with and without `--talk`:

```bash
timeout 900 nice -n 19 /c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- <the row's arguments> --talk
```

  Expected: both runs print the recorded checksum. The `--talk` run also prints `BEHAVIOUR talks=<n>` with n above 0, so an empty run cannot pass.
- [ ] **Step 6: Commit** `feat(talk): Town Talk in the game, with its Options tick box`.

---

### Task 6: All the words

**Files:**
- Modify: `src/game/talk/talk_text.gd`, `tests/test_town_talk_text.gd`

The controller writes these, not a cheaper model: the tone is the feature.

**How many, at least (227 in all):**

| Topic | Rows | Of these |
|---|---|---|
| daily | 55 | 2 for each common role, 1 for each role only one person has (bellkeeper, watchman, mayor, noble, engineer); 8 `solo` |
| now | 48 | each of the 6 natural looks: 2 calm, 1 uneasy, 1 known; unnatural 3; noise 2; deaths 5; each building word 1 |
| past | 48 | each mission below won and lost (34); each natural look 1; many dead, fell, bell, known, crusade held, crusade lost |
| tonight | 50 | each mission below 2; 10 general; day and night twins |
| strange, coming, faith | 8, 8, 10 | |

**The missions:** warning, tax_collector, spoiled_harvest, lost_lamb, first_prayers, three_omens, feud, mask, usurper, trial, miras_house, broken_lanterns, bell_ringers, market_panic, informer, hide_faithful, silence_witness.

- [ ] **Step 1: Add the failing count test** `_enough(t)`: the numbers above by topic, role, look, building word and mission.
- [ ] **Step 2:** `RUN town_talk_text`. Expected: `_enough` fails.
- [ ] **Step 3: Read each mission's brief, goal and director head** and list what the whole town knows and what is secret. Write its lines only from the first list.
- [ ] **Step 4: Write the words** in the approved tone: plain, dark humour, ordinary worries beside terrible events. Nobody jokes about a hurt child. No real religion. A past night never speaks of a ruin or an empty street that is not there.
- [ ] **Step 5:** `RUN town_talk_text`. Expected: `failures=0`.
- [ ] **Step 6: Secret check** by a fresh reader with only the 17 briefs and the `tonight` and `past` rows: "Does any line tell the player something the mission wants found out, or say something that may be false?" Fix every yes.
- [ ] **Step 7: Commit** `feat(talk): the town's words`.

---

### Task 7: Proof, pictures and frame rate

**Files:**
- Create: `tools/dev/talk_shots.gd`
- Modify: only numbers in `src/game/talk/*` when a picture or a measurement asks for it

- [ ] **Step 1: Pictures.** `talk_shots.gd` (windowed, `user://test_*` files, `--talk --talk-past`) saves Aldermere and the Capital, by day and by night, at zoom 0.5, 0.85 and 1.6, after 25 s of calm, and one 2 s after a fire. Look at every one: marks readable at 0.5, words sharp, tails on heads, nothing over a plate or a tag, two people side by side. Fix and repeat.
- [ ] **Step 2: Sentences in motion.** Read 3 minutes of what opened in each town (a printed log): no repeat, no line that was false at its moment.
- [ ] **Step 3: Frame rate** on a quiet, plugged-in machine, one worktree, `--always-on-top`, off and on in turn, 3 pairs each:

```bash
<godot> --path . --always-on-top -- --mission=warning --bench --bench-zoom=<0.5|0.85|1.6> [--city=capital] [--talk]
```

  Write fps, slowest 1% and draw calls into the table at the end of this plan. Over budget: first fewer marks, then a slower scan.
- [ ] **Step 4: Full proof.** All rows of `tools/dev/refs` for the Tier 1 and Tier 2 missions of seed 1, in both towns, with `--talk`: every checksum as recorded. One at a time, in the background.
- [ ] **Step 5: Commit** `test(talk): pictures, numbers and the proof that nothing moves`.

---

### Task 8: Landing and the play test

- [ ] **Step 1:** `superpowers:requesting-code-review` on the whole branch (opus); one round of fixes.
- [ ] **Step 2:** `seat.sh claim town-talk ...`; `ci.sh --seat=town-talk --wait` (the whole suite and all references on GitHub). Expected: no FAIL, no MISMATCH, no FLIP.
- [ ] **Step 3:** FLOW alone on a quiet machine. Expected: 0 failures.
- [ ] **Step 4:** `stage.sh "town-talk: citizens talk" --tests=town_talk,town_memory,talk_layer,options,god_slot,god_night --refs='^(tax_play_1|god_ruin_omens_play_1)$'`. Then `seat.sh release town-talk`. The promote job moves `feat/Develop-Main`.
- [ ] **Step 5:** `Play - Town Talk.bat` in the desktop folder KAK Test Builds (CRLF): `--play=tax_collector --god=ruin --talk-past`, from this worktree. Run it once.
- [ ] **Step 6:** #visual-changelog post with far and near pictures; the result in the #ideas post; Ledger task, meta and board; a memory note. The post stays PROGRESS until the user has played it and is satisfied, then DONE and closed.

## Measurements

1. Whole runs, on and off in turn (mission.tscn, The Warning at night, 2026-12-25). Three other sessions were at work on the laptop, so a
   single pair differs by up to 11 fps either way, also with talk slower to run than without; the draw calls are exact.

| Town | Zoom | Pairs | Off: fps, slowest 1%, draw calls | On: fps, slowest 1%, draw calls |
|---|---|---|---|---|
| Aldermere | 0.5 | 2 | 86, 44, 1150 | 88, 48, 1152 |
| Aldermere | 0.85 | 1 | 85, 48, 547 | 83, 46, 548 |
| Aldermere | 1.6 | 4 | 110, 58, 284 | 114, 63, 284 |
| Capital | 0.5 | 1 | 54, 30, 808 | 55, 27, 810 |
| Capital | 0.85 | 1 | 66, 33, 436 | 65, 36, 436 |
| Capital | 1.6 | 4 | 82, 46, 270 | 77, 42, 271 |

2. So the talk's own code was timed in the real game too (`tools/dev/talk_shots.gd -- --cost=10`), microseconds a frame, TownTalk and TalkLayer
   together, after the last fixes: about 1.2 % of a frame, which is 1 fps at 85.

| Town | Zoom 0.5 | Zoom 0.85 | Zoom 1.6 |
|---|---|---|---|
| Aldermere | 132 | 132 | 158 |
| Capital | 163 | 211 | 216 |

3. Steps aside (`--hops=30`, the day market): 45 talks began, nobody moved more than 4 px in one frame (a slow one).
