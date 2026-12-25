# Mission Talk Implementation Plan (round 1: The Trial and its 16 wishes)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. The project skill `kak-milestone` sets who does what and which checks run when.

**Goal:** The people of The Trial and of the wishes heard in it speak out loud at normal zoom, in short scenes that follow the mission and react to what the player does.

**Architecture:** A display-only scene player, `MissionTalk`, beside `TownTalk`. The mission's director and each wish fill a `TalkCast` (who is who, what is true now) when asked; `MissionTalk` compares it with the scenes' needs, plays one scene out loud at a time, and leaves marks between scenes. `TalkLayer` draws it all. The words live alone in `TrialScenes` and `WishScenes`.

**Tech Stack:** Godot 4.7.2, GDScript, the project's own test runner (`tests/run_part.gd`).

**Spec:** `docs/superpowers/specs/2026-12-25-kak-mission-talk-design.md` (approved 2026-12-25). Read it with this plan. Town Talk's rulings still hold: `docs/KAK_Town_Talk_Rulings.md`.

## Global Constraints

- Decoration only: talk never moves a person, never changes a mind, a timer, the bell, Suspicion, a wish or a mission, and never draws from the game's own random numbers. `talk_cast()` is read only: it writes nothing but the `TalkCast` it is given.
- Talk is off in the reference tools, the test runner, FLOW, scripted runs, benches and captures, unless the run passes `--talk` (`TownTalk.allowed()` decides for both kinds); off in pockets, the War Field, crusade nights and Remembrance. `Settings.live_talk` off silences both.
- Never touch `src/game/war/*`, `src/game/mission/crusade_director.gd`, or another worktree.
- Every Godot run: `timeout <s> nice -n 19 /c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh ...`, ONE at a time until more than 5 GB of memory are free. Never stop a process this session did not start.
- Full suites and full references run on GitHub only.
- Scripted runs use `user://test_*` files, never `kak_save.cfg` or a real `kak_god_<n>.cfg`.
- Freed objects: key by `get_instance_id()`, loop over an untyped array, check `is_instance_valid()` before anything else.
- At most 2 bubbles out loud at once. No bubble on a tag, a countdown, a banner or the slot bar.
- Budget for Town Talk and Mission Talk together: within 1.5 frames a second of talk off, at most 4 extra draw calls. `MissionTalk` never calls `tags()` of a director or a wish.
- Every line is true when it is said, is at most 42 letters and two rows, gives no hint and no secret.
- The repository is public: no private names, no email, no licensed sounds.
- After adding a `class_name`: `--headless --path . --import` once before any headless run.
- Commits end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.

Test command used below as `RUN <name>`:

```bash
timeout 900 nice -n 19 /c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh --headless --path . -s res://tests/run_part.gd -- --only=<name>
```

It passes when the last line reads `failures=0` with `checks=` above 0, and no `SCRIPT ERROR` line stands above it.

## Decisions this plan adds to the spec

1. **One scene out loud at a time.** Its present line is one bubble; the line before stays, fainter, over its own speaker until the present line ends. So there are never more than 2 bubbles, and an answer reads as an answer.
2. **A more urgent scene cuts a less urgent one** at the end of its present line; the trial's own scene cuts at once. Between two scenes that nobody hurries there are 4 seconds of silence.
3. **A scene begins only where it can be read:** its first speaker on the screen, zoom at 0.70 or more (it stays readable down to 0.65), no power aimed.
4. **After the win** a row of the mission is said only if it asks for `won` or carries `"won": true`.
5. **`was_x` and `after_x`:** the player of scenes remembers what has been true, so a director reports only the present.

## Review Focus

1. Restart, the next act, pause, or the night's end in the middle of a scene: nothing from the old night stands or speaks, no pose stays on a person, talk stands still under pause and goes on after. (Tasks 1, 5)
2. A speaker dies, is lifted, goes indoors, or is freed in the middle of a line: the scene ends, no error, the reaction comes. (Task 1)
3. The player looks elsewhere, or aims for ten seconds, while the trial runs: on return the lines that still fit are said, and Hesta's prayer comes last. (Task 1)
4. The zoom moves round 0.70, or the camera pans, while a bubble is open: no flicker, no jumping from place to place. (Task 4)
5. A small window, or a speaker right under the HUD's left stack or the clock: the bubble moves up or aside, or becomes a mark; it is never cut off and never covers a plate. (Task 4)

## File structure

| File | Job |
|---|---|
| `src/game/talk/talk_cast.gd` (new) | `TalkCast`: who is who, what is true now |
| `src/game/talk/scene_text.gd` (new) | `SceneText`: the row format, which row fits, what is wrong with a row |
| `src/game/talk/mission_talk.gd` (new) | `MissionTalk`: watches, picks scenes, keeps their time and order |
| `src/game/talk/trial_scenes.gd`, `wish_scenes.gd` (new) | Words only: `TrialScenes.ROWS`, `WishScenes.ROWS` |
| `src/game/talk/talk_place.gd` (new) | `TalkPlace`: where an out-loud bubble or an edge mark stands (static, testable) |
| `src/game/talk/talk_layer.gd`, `talk_marks.gd`, `town_talk.gd` | Drawing out loud; 5 pictures, 3 colours; lending a person to a scene |
| `src/game/crowd/person.gd` | A drawn move while speaking |
| `src/game/ui/hud.gd` | Where a person's or a place's own tag stands |
| `src/game/mission/mission_director.gd`, `trial_director.gd` | `talk_cast()`; Hesta's and the Magistrate's clothes |
| `src/game/descend/wish.gd` and 9 of its kinds | `talk_cast()` |
| `src/game/mission.gd`, `tools/dev/behaviour_check.gd` | Wiring, the last line, the proof |
| `tests/test_mission_talk.gd`, `test_mission_talk_text.gd`, `test_trial_talk.gd`, `test_wish_talk.gd`, `test_talk_loud.gd`, `test_mission_talk_night.gd` (new) | One suite for each part, listed in `tests/run_all.gd` SUITES |
| `tools/dev/mission_talk_shots.gd` (new) | The story log and the pictures |

## The row format (Tasks 1, 2, 3 and 6 share it)

```gdscript
{"when": &"preach", "kind": &"stage", "needs": [&"night"], "not": [&"deputy"],
	"say": [[&"accuser", "She prayed to a god that is not ours!"], [&"bystander", "Who did?"], [&"accuser", "Hesta."], [&"bystander", "She mended my coat."]]}
```

- `when`: the moment it belongs to. `needs` / `not`: further moments that must (not) be true. All are asked again before every line.
- `say`: `[role, words]` or `[role, words, {"mood": .., "pose": ..}]`. A role with a digit at its end (`crowd2`) is another person of the same role.
- `wish`: the wish's id; only in `WishScenes`.
- `won`: true when a row of the mission may also be said after the win.
- `kind`:

| kind | When it is said | Urgency |
|---|---|---|
| `run` | while its moment holds; fits itself to `TalkCast.left`; `keep`: the places in `say` in the order they are given up last (the first is never dropped and always comes last in time) | 5 |
| `react` | once, when its moment becomes true; dropped after 12 s of waiting | 4 |
| `stage` | once, while its moment holds; one of the rows with the same `when` and `wish`, chosen by the talk's own random numbers | 3 |
| `quiet` | a mark between scenes; its words only close up or under the mouse, as Town Talk's | 1 |
| `last` | in the ending's slow motion, one line | - |

A row of `WishScenes` of kind `react` or `stage` has urgency 2.

**Moods and marks by role**, unless a line says otherwise: `hesta` sorrow, `accuser` anger, `magistrate` law, `crowd` anger, `guard` and `carpenter` and `bystander` daily, `wisher` faith, every other role of a wish daily. Marks: sorrow `tear`, anger `angry`, law `gavel`, faith `pray`, daily `dots`, worry and fear `dots`, and `thanks` for a line with mood faith said on `granted`.

**Poses** (`&"pray"`, `&"cower"`, `&"point"`, `&"talk"`), unless a line says otherwise: `hesta` and `wisher` pray, `accuser` point, all others talk.

## The moments of The Trial (Task 2 reports them, Task 6 uses them)

| Moment | True while |
|---|---|
| `before` | the clock is under 1:30 and the first Accuser stands at the Temple with a warden near |
| `cell` | Hesta sits in the Watch House, alive, the march not begun |
| `building` | the first platform stands unfinished and a carpenter works |
| `preach` | from 1:30, the man in the Accuser's post stands at his place (`_who()` PRESENT) |
| `crowd` | the crowd was called and at least 6 of it stand in the square |
| `built` | the first platform is finished and has never fallen |
| `judge_walks` | the Magistrate (or the second) is out of doors and neither at his place nor on the deck |
| `judge_up` | he is on the deck |
| `marched` | Hesta is out, held by her guards, more than `PRESENT_R` from her place |
| `square` | Hesta is out, held, at her place, the trial not running |
| `trial` | the trial runs |
| `stuck` | from 3:30, one condition is broken for good, the night not won |
| `free` | no guard holds Hesta, she is alive and not out of a gate |
| `out` | Hesta is out of a gate |
| `accuser_dead` / `accuser_gone` | the first Accuser is dead / lost alive (`Who.GONE`) |
| `deputy_here` | the deputy stands at his place |
| `second_here` | the second Magistrate stands at his place or on the deck |
| `thrown` | the man in the Magistrate's post is dazed |
| `fell` | the platform is down for the first time and will be raised again |
| `raised` | the second platform is up |
| `wrecked` | the platform is down after one fall and will not be raised again |
| `fell_twice` | the platform has fallen twice |
| `crowd_back` | the crowd was called again and at least 6 of it stand in the square |
| `hesta_dead` | she is dead |

`MissionTalk` adds to every cast: `night` or `day`, `known` (the town knows a god is here), `won`, `half` (half of the night's time is gone), `was_x`, `after_x`, and in the ending `end_<reason>` (`end_verdict`, `end_hesta`) and `ascended`.

Roles of The Trial: `accuser`, `magistrate`, `hesta` (a voice at the cell door while `cell`), `guard` (her two), `warden` (the Accuser's two), `carpenter`, `crowd`. `MissionTalk` finds `bystander` itself: the nearest free grown citizen within 5 units of the scene's first other speaker, or of `TalkCast.near[role]` (`witness`: near the cell door).

---

### Task 1: The scene player

**Files:**
- Create: `src/game/talk/talk_cast.gd`, `src/game/talk/scene_text.gd`, `src/game/talk/mission_talk.gd`, `tests/test_mission_talk.gd`
- Modify: `src/game/talk/town_talk.gd` (`lend()`, `take_back()`, `seconds()`), `src/game/mission/mission_director.gd` and `src/game/descend/wish.gd` (the empty `talk_cast()`), `tests/run_all.gd`

**Interfaces (produces):**
- `class_name TalkCast extends RefCounted`: `people: Dictionary` (role -> untyped Array of persons, any may be freed), `voices: Dictionary` (role -> ground `Vector2`: he speaks from a place, no body), `near: Dictionary` (role -> ground `Vector2` a bystander is sought at), `places: Array[Vector2]` (what a danger near is feared for), `now: Dictionary` (moment -> true), `left := INF` (real seconds the `run` scene has), `func clear() -> void`, `func put(role: StringName, who: Variant) -> void` (null and freed are left out)
- `MissionDirector.talk_cast(_cast: TalkCast) -> void` and `Wish.talk_cast(_cast: TalkCast) -> void`, both virtual, both empty here
- `class_name SceneText extends RefCounted`: `static func fits(row: Dictionary, now: Dictionary) -> bool`, `static func problems(row: Dictionary, roles: Array, moments: Array) -> PackedStringArray`, `static func mood(row, i) -> StringName`, `static func mark(row, i) -> StringName`, `static func pose(row, i) -> int` (a `PeopleArt.ANIMS` index), `static func urgency(row) -> int`
- `class_name MissionTalk extends Node`:
  - `class Scene extends TownTalk.Talk`: adds `row: Dictionary`, `source: int`, `voice: Vector2` (INF: a body) for the present line, `func voice_before() -> Vector2`, `func mood_at(i: int) -> StringName`
  - `func setup(town: TownTalk, crowd: Crowd, seed_value: int) -> MissionTalk`; `func attach(rules: Rules) -> void` (null lets go); `func clear() -> void`; `func finish(reason: String, ascended: bool) -> void`
  - `var loud: Scene` (null: nobody speaks out loud), `var quiet: Array` (of `Scene`, marks between), `func calling() -> Array` (scenes ready to be said whose first speaker is off the screen: `{"who": Variant, "voice": Vector2, "mark": StringName, "mood": StringName}`), `func open(s: Scene) -> void` (gives a quiet one its words)
  - set by the layer: `var screen: Rect2` (world pixels; no area: everything is seen), `var readable := true` (zoom), `var folded := false` (aiming)
  - `var rows: Array` (a test sets its own; `TrialScenes.ROWS` for `trial`, else empty, plus `WishScenes.ROWS`), `var played := 0` (scenes out loud since setup), `var log: Array` (only while `keep_log`: `[clock, when, role, words]`)
  - `const LOOK_EVERY := 0.25`, `REACT_WAIT := 12.0`, `GAP := 4.0`, `REST := Vector2(12, 20)`, `APART := 8.0` (the farthest two speakers of a scene stand), `BYSTANDER_REACH := 5.0`, `DANGER_REACH := 6.0`, `FIRST_WORDS := 5.0` (seconds after the night begins)
- `TownTalk.lend(p: Person) -> void` (ends his talk, keeps him out of every search) and `TownTalk.take_back(id: int) -> void`; `static func seconds(line: String) -> float` (today's `_seconds`)
- `Person` gains nothing here; poses are set in Task 4 through `MissionTalk._pose(p, anim)`, which is one empty line until then.

**Rules to build (each has a test):**
- [ ] **Step 1: Write the failing tests** in `tests/test_mission_talk.gd`, with a town and a crowd as `tests/test_town_talk.gd` builds them, a stub director whose `talk_cast()` copies a cast the test holds, and rows of the test's own:

```gdscript
_order(t)        # a react that comes during a stage scene is said after the stage's present line, not after its last
_gap(t)          # after a scene, no stage scene for GAP seconds; a react needs no gap
_once(t)         # a stage scene is said once a night; of three rows with one `when` exactly one is said
_needs(t)        # a need that turns false between two lines ends the scene before the next line
_speaker(t)      # a speaker killed, freed (queue_free + frame), lifted or taken indoors in mid-line ends the scene; no error; `loud` is null
_far(t)          # two speakers more than APART apart: the scene does not begin
_old(t)          # a react whose speaker stays off `screen` for 12.1 s is never said; at 11.9 s it is
_seen(t)         # a stage scene waits while its first speaker is off `screen`, is in calling() with its mark, and begins when he is on it
_fold(t)         # `folded` for 5 s in mid-line: `loud` keeps its line, `waited` does not grow; it goes on after
_run_fits(t)     # `left` 20: all six lines, the last begins with at least its own seconds left and ends within 1.5 s of the end
_run_short(t)    # `left` 10 (the clock at x2): the `keep` order decides who is dropped; the first of `keep` is said last
_run_late(t)     # folded from 18 to 6 seconds left: on return only lines that fit, the prayer last
_was_after(t)    # was_x stays true; after_x is true once x ends, false while x holds
_won(t)          # after `won` a mission row without `won` is not said; one with "won": true is
_wish(t)         # two wishes, each with its own cast and rows; a wish waits while a mission scene is ready or open
_quiet(t)        # each main person not speaking gets one quiet scene; at most 4 of the crowd's; none for a person in `loud`
_bystander(t)    # the bystander is lent from Town Talk while the scene lasts and given back after
_clear(t)        # clear() and leaving in mid-scene: nobody lent, nothing loud, a second attach() starts fresh; what was said stays said within a night
_off(t)          # Settings.live_talk off: clears at once and stays silent; on again: goes on
_still(t)        # the crowd's checksum fields (position, mind, goal, rng state of 20 people and of the crowd) are equal after 60 s with and without it
```

- [ ] **Step 2:** `RUN test_mission_talk`: fails (no class).
- [ ] **Step 3: Build it.** Look at the casts every `LOOK_EVERY`, in turn, one source a frame. A speaker can speak when he is alive, out of doors (or has a voice), not parked, on his feet, not asleep, not held by the god, not in panic or flight, and not burning. Read only.
- [ ] **Step 4:** `RUN test_mission_talk`, `RUN test_town_talk` pass.
- [ ] **Step 5: Commit** `feat(talk): the scene player of Mission Talk`.

### Task 2: The Trial tells who is who

**Files:** Modify `src/game/mission/trial_director.gd`; create `tests/test_trial_talk.gd`; `tests/run_all.gd`.

**Interfaces:** Consumes `TalkCast`. Produces `TrialDirector.talk_cast(cast)`, `const TALK_MOMENTS: Array[StringName]`, `const TALK_ROLES: Array[StringName]` (both exactly the tables above).

- [ ] **Step 1: Failing tests**, on `tests/test_trial.gd`'s world (`_world()`, `_to()`, `_ready()`, `_kill()`): every moment of the table true when it should be and false right before; roles hold the right people (the deputy after the first Accuser dies, the second Magistrate); `voices.hesta` is the cell door while `cell` and absent after; `left` is `trial_left() / rules.clock_rate` while the trial runs; a freed Accuser gives no error; **read only**: `report()`, `tags()` texts and every `_`-variable of the director are equal before and after 200 calls (as `_read_only()` in `tests/test_trial.gd` does it).
- [ ] **Step 2: Clothes.** `const HESTA_LOOK := "resident_b"`, `const MAGISTRATE_LOOK := "merchant_b"`, set as `design_wanted` in `_setup_hesta()`, `_setup_magistrate()` and, for the second Magistrate, `_call_replacement()`. Tests: with a man nearest the cell (`profile.role` FARMER) `_design()` gives `resident_b`; the person chosen is the same as before; a person's role and profile are unchanged.
- [ ] **Step 3:** `RUN test_trial_talk`, `RUN test_trial` pass. Commit `feat(talk): The Trial names its people and its moments`.

### Task 3: The wishes tell who is who

**Files:** Modify `src/game/descend/wish.gd`, `rescue_wish.gd`, `pressed_wish.gd`, `bailiff_wish.gd`, `neighbours_wish.gd`, `fright_wish.gd`, `punish_wish.gd`, `mercy_wish.gd`, `keep_alive_wish.gd`, `keep_place_wish.gd`, `keep_quarter_wish.gd`; create `tests/test_wish_talk.gd`; `tests/run_all.gd`.

**Interfaces:** Produces `Wish.talk_cast(cast)`: role `wisher`; moments `open`, `granted`, `failed`, `held`. The kinds call `super` and add:

| Kind | Roles | Moments, places |
|---|---|---|
| Rescue | `child`, `soldier` | `act` once engaged, `dragged` while dragging |
| Pressed | `son` (its `child`), `soldier` (both men) | `act` |
| Bailiff | `bailiff` | `act` |
| Neighbours | `neighbour` (all three) | - |
| Fright | `bully` | - |
| Punish | `collector` | - |
| Mercy | `brother` (its `target`, for the wish `brother` only) | - |
| KeepAlive | `soldier` (its group) | - |
| KeepPlace | - | `places`: the target's centre |
| KeepQuarter | - | `places`: the quarter's centre |

`MissionTalk` adds `danger` (latched for 12 s) when `Crowd.danger_landed` strikes within `radius + DANGER_REACH` of one of `places`, and `half`.

- [ ] **Step 1: Failing tests:** for each of the 16 wishes: built by its own `choose()`/`bind()` in a Trial world (as `tests/test_wish_kinds.gd` and `tests/test_mission_wishes.gd` do), its roles hold living people, `open` at the start; granted and failed are reported once `status` says so; a dead or freed wisher or target gives no error; read only (status, people, seconds_left equal after 200 calls); a danger 3 units from the temple gives `danger`, one 20 units away does not. The 16 ids: `moneylender watchtower tax_collector child brother sign bailiff neighbours bully pressed lamb_shelter lamb_merciful unheard_omen sacred_mercy peaceful_streets unseen_famine`.
- [ ] **Step 2:** Build; `RUN test_wish_talk`, `RUN test_wish_kinds`, `RUN test_mission_wishes` pass. Commit `feat(talk): the wishes name their people`.

### Task 4: Out loud on the screen

**Files:** Create `src/game/talk/talk_place.gd`, `tests/test_talk_loud.gd`; modify `talk_layer.gd`, `talk_marks.gd`, `mission_talk.gd` (`_pose()`), `src/game/crowd/person.gd`, `src/game/ui/hud.gd`, `tests/run_all.gd`.

**Interfaces:**
- `TalkLayer.setup(talk: TownTalk, hud: Hud, camera: CameraShake, mission: MissionTalk = null) -> TalkLayer`; `const LOUD_ZOOM := 0.70`, `const LOUD_ZOOM_CLOSE := 0.65`
- `TalkMarks.PICTURES` gains `tear`, `angry`, `gavel`, `pray`, `thanks` (each at most 11 wide and 9 high inside the box); `MOODS` gains `sorrow`, `anger`, `law`; `TalkLayer.FILL`: sorrow `9cc4e8`, anger `f0924a`, law `d8dce4`
- `Hud.tag_of(who: Object) -> Dictionary` and `Hud.tag_at(ground: Vector2) -> Dictionary`: the entry of the last layout for that person, or for a place tag within 0.1 units; `{}` when there is none
- `TalkPlace`: `static func tip(entry: Dictionary, head: Vector2) -> Vector2` (over the tag's label and diamond when it is on the map, else `head`); `static func loud(words: Vector2, tip: Vector2, view: Vector2, plates: Array[Rect2], taken: Array[Rect2], last := Vector2.INF) -> Dictionary` (`{"box": Rect2, "stem": float, "at": Vector2(slide, lift)}`, `{}` when nothing is free; `last` is tried first); `static func edge(entry: Dictionary, view: Vector2, plates: Array[Rect2]) -> Rect2` (a mark's box beside the arrow, no area when none is free); `const LIFTS := [0.0, 14.0, 28.0, 42.0, 56.0]`
- `Person.act_on(anim: int) -> void`, `Person.act_off() -> void`, `var acting := -1`

- [ ] **Step 1: Failing tests** (`tests/test_talk_layer.gd` shows how to set a layer up):

```gdscript
_two_at_most(t)   # a scene of four lines: never more than 2 items of kind BUBBLE or BEFORE from it, the line before over its own speaker at 0.75
_above_tag(t)     # with a tag on the speaker the bubble's tail ends above the tag's label; box and stem's box meet no plate
_stacked(t)       # MAGISTRATE over PLATFORM and VERDICT IN: the bubble stands higher with a stem, not a mark
_no_room(t)       # plates all round: a mark, or nothing, and the bubble comes as soon as a plate goes
_holds_place(t)   # a plate that moves by 1 unit does not move the bubble to another slide or lift while its own is free
_voice(t)         # Hesta in the cell: the bubble over the tag of the cell door; the door off the screen: a tear beside its arrow
_zoom(t)          # opens at 0.70, stays at 0.66, a mark at 0.64
_fold(t)          # aiming: no bubble; after it the same line again
_town_gives_way(t) # a Town Talk bubble or mark never meets a loud one
_corner(t)        # 640x360 and 2560x1080 views, the speaker at each corner and under the left stack: inside the screen or a mark
_follows(t)       # a walking speaker: the bubble follows every frame with his tag, in whole pixels
_atlas(t)         # every picture and mood has its own region; WHITE is white; no two regions meet
_pose(t)          # act_on(9) on a person on DUTY standing: the pray from its first frame; while he strides: his walk; act_off: as before; dead, held, frozen or fleeing: never
_no_art(t)        # a guard asked to pray talks; no error
```

- [ ] **Step 2:** Build. The loud ones are placed first, then Town Talk's. The stem is as wide as the tail's tip (1 unit of fill between two of edge) and is drawn under the HUD, as the whole layer. `_pose()` calls `act_on()` at a line's start, on that line's speaker, and `act_off()` on everyone of the scene at its end; the speakers turn to each other with `talk_face()`.
- [ ] **Step 3:** `RUN test_talk_loud`, `RUN test_talk_layer`, `RUN test_town_talk`, `RUN test_mission_talk` pass. Commit `feat(talk): words out loud, over the tags`.

### Task 5: In the game

**Files:** Modify `src/game/mission.gd`, `tools/dev/behaviour_check.gd`; create `tests/test_mission_talk_night.gd`; `tests/run_all.gd`.

**Interfaces:** Produces `Mission._mission_talk: MissionTalk` (null where Town Talk is not made); `behaviour_check.gd --talk` prints `BEHAVIOUR scenes=<n>` beside `talks=`.

- [ ] **Step 1: Failing tests:** made with Town Talk and only then, a sibling node after it; every act: `attach()` with that act's rules, `clear()` before the act's people go; restart, leaving, pause (stands still, hidden, goes on); options box off in mid-scene; Remembrance and the War Field have none. **The ending:** a lost Trial (`verdict`): one bubble "Guilty." over the Magistrate while `_ending`, no marks, no other bubble; with the Magistrate off the screen: nothing; an ascent with a granted keep wish: its `last` row; the banner's plate is never met; after the ending nothing is left.
- [ ] **Step 2:** Build. `_play_ending()` calls `finish()` before `_ending = true`; the layer shows only `loud` while the mission ends. The last line stands for the whole slow motion.
- [ ] **Step 3:** `RUN test_mission_talk_night`, `RUN test_town_talk_mission` pass; one recorded scenario of The Trial with and without `--talk` gives the same checksum and `scenes=` above 0. Commit `feat(talk): Mission Talk in the mission`.

### Task 6: The words

**Files:** Create `src/game/talk/trial_scenes.gd`, `src/game/talk/wish_scenes.gd`, `tests/test_mission_talk_text.gd`; `tests/run_all.gd`. Written by the controller, read by a fresh reader.

- [ ] **Step 1: Tests:** `SceneText.problems()` is empty for every row (known roles and moments, 1 to 4 lines, `run` up to 6, `last` 1, at most 42 letters, two rows of `TalkLayer.WORDS_W`, no line twice in the two files); every moment of spec section 7 has a row; each stage has at least 2 rows; each of the 16 wishes has `open`, `granted` and `failed`, and nothing for any other id; day and night both have a row wherever a row needs one of them.
- [ ] **Step 2:** Write them. Spec sections 6, 7 and 8 bind.
- [ ] **Step 3:** `RUN test_mission_talk_text` passes. Commit `feat(talk): the words of The Trial and its wishes`.

### Task 7: The story log and the pictures

**Files:** Create `tools/dev/mission_talk_shots.gd`.

- [ ] **Step 1:** `--story=<name>` plays The Trial on a real Mission with `--talk`, the camera kept on the present speaker, a fixed list of acts by the clock, and prints `SCENE <m:ss> <when> <role>: <words>`; with `--out=<path>` it also saves a picture at each line. Stories: `nothing` (the verdict), `accuser_early` (dead at 0:40), `accuser_late` (dead at 1:50), `accuser_gone`, `platform` (falls at 1:20, again at 2:50), `thrown` (falls under the Magistrate at 3:00), `scatter`, `freed` (guards gone at 3:06), `stopped` (broken at 3:38), `won_cell` (two broken before 3:00), `won_square`, `hesta_dead`, `cell_falls`, `known`, and `wish:<id>` for each of the 16, with `:granted` or `:failed`.
- [ ] **Step 2:** Run every story headless and read each line against what was true. Then pictures of each story at zoom 0.85, and three at 640x360. Faults go back to the task that owns them.

### Task 8: Proof and landing (controller)

- [ ] References: all recorded runs on GitHub with talk forced on give the recorded checksums; the full suite, references and FLOW green on GitHub with nothing re-recorded.
- [ ] Frame rate: `tools/dev/talk_shots.gd -- --cost=10 --id=trial` with and without a scene out loud; draw calls counted; inside the budget; numbers in `docs/`.
- [ ] Whole-branch review; one fix wave; landing through `kak-tools/stage.sh`; "Play - Mission Talk (The Trial).bat"; the #ideas post, the Ledger, the board and the memory note.
