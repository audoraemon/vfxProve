# Mission Talk, round 2: the other 16 missions and the other 22 wishes

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. The project skill `kak-milestone` sets who does what and which checks run when.

**Goal:** In every mission of Tier 1 and Tier 2, in the five older Omen missions and in the two Hunts of these tiers, and in all wishes of the pool, the people speak as they do in The Trial.

**Architecture:** Nothing new in the player of scenes. Each mission gets a file of words (`src/game/talk/<name>_scenes.gd`, `const ROWS`), and its director answers `talk_rows()`, `talk_cast(cast)`, `TALK_MOMENTS` and `TALK_ROLES`. The wishes' classes that are still silent fill `talk_cast()`; their words go to `wish_scenes.gd`. A log of a scripted night shows every line said and every moment, for all missions.

**Tech Stack:** Godot 4.7.2, GDScript, the project's own test runner (`tests/run_part.gd`).

**Spec:** `docs/superpowers/specs/2026-12-25-kak-mission-talk-design.md` (approved 2026-12-25; section 4 names this round). `docs/KAK_Mission_Talk_Rulings.md` (M-R1 to M-R38) binds. The Trial passed its play test on 2026-12-26 with its tone and its amount of talk: write and build the same.

## Global Constraints

- Decoration only: `talk_cast()` is read only. It writes nothing but the `TalkCast` it is given, draws no random number, changes no cache of the game. All recorded runs stay the same with the talk on.
- `talk_cast()` is called about 4 times a second: no loop over all citizens, no path finding, no `tags()`, no `strip_rows()`.
- Never touch `src/game/war/*`, `src/game/mission/crusade_director.gd`, or another session's worktree.
- Every Godot run goes through `/c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh` with `timeout` and `nice -n 19`, ONE at a time on this laptop. Never stop a process this session did not start. Full suites and full references run on GitHub only.
- Scripted runs use `user://test_*` files, never `kak_save.cfg` or a real `kak_god_<n>.cfg`.
- Freed objects: key by `get_instance_id()`, loop over an untyped array, check `is_instance_valid()` before anything else.
- Every line is true when it is said, is at most 42 letters and two rows, gives no hint and no secret. Before the town knows of a god only those who pray speak to it or of its deeds. A line that names the hour stands in a row of that hour.
- Main people are serious; dark humour stays with bystanders, guards and officials. No real religion is named. Nobody jokes about a child.
- The files of the words are the controller's. An implementer who finds a line that can never be said, or is untrue at some moment, says so in the report; he does not write new words.
- The repository is public: no private names, no email.
- After adding a `class_name`: `--headless --path . --import` once before any headless run.
- Commits end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.

`RUN <name>` below means:

```bash
timeout 900 nice -n 19 /c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh --headless --path . -s res://tests/run_part.gd -- --only=<name>
```

It passes when the last line reads `failures=0` with `checks=` above 0, and no `SCRIPT ERROR` line stands above it.

`LOG <scenario args>` means a scripted night with its talk printed (made in Task 1):

```bash
timeout 900 nice -n 19 /c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh --headless --fixed-fps 60 --audio-driver Dummy --path . -s tools/dev/behaviour_check.gd -- <scenario args> --talk --talk-log
```

## Review Focus

1. A person of a mission dies, is lifted, goes indoors or is freed between two looks: no error, no line in his name. (each mission's test)
2. A Tier 1 mission at Tier 2 strength has more people (two carriers, three faithful): each role holds all of them, and no line says "he" or "the" where there are two. (each mission's test)
3. A mission in the Capital, or by day where it is usually by night: the same moments, and no line that names a place or an hour that is not there. (each mission's test and log)
4. A line that tells a secret: an Eye among the innocents, where the Informer hides, who will break. (The Mask's and The Informer's tests)
5. A night with only calm people on the screen for long: silence is right, but no moment of the table is without words. (logs)

---

### Task 1: The log of a scripted night, and one text test for all missions

**Files:**
- Create: `tools/dev/talk_watch.gd`
- Modify: `tools/dev/behaviour_check.gd`, `tools/dev/mission_talk_shots.gd`, `tests/test_mission_talk_text.gd`
- Test: `tests/test_mission_talk_text.gd`

**Interfaces:**
- Produces: `class TalkWatch` in `tools/dev/talk_watch.gd` (no `class_name`; both tools preload it): `func _init(mission: Mission)`, `func look() -> void` (puts the camera on whoever speaks, else on the first speaker of the most urgent ready scene, else leaves it; taken out of `mission_talk_shots.gd` `_look()`, whose own cases for the wish nights, `_eye` and `--pan` stay there), `func step(clock: float) -> PackedStringArray` (the lines new since the last call), `func report() -> PackedStringArray` (the end's summary).
- Produces: `behaviour_check.gd --talk-log` (only with `--talk`; without it: `BEHAVIOUR refused --talk-log needs --talk`, exit 1).
- Produces: in `tests/test_mission_talk_text.gd` `const MISSIONS := [[TrialDirector, TrialScenes, STAGES], ...]`: a mission is one line there; every check that is not The Trial's own runs for all of them.

What the log prints, one line each, `m:ss` the night's clock:

```text
MOMENT 1:31 +preach -before          (source 0 only: moments that began or ended since the last look; was_/after_ left out)
MOMENT 0:26 wish child +dragged      (a wish's)
SCENE 1:32 preach accuser: She prayed to a god that is not ours!
SILENCE 2:10 to 2:58                 (each stretch of 40 s or more with no words out loud while the night runs)
UNSAID stage judge_up: Is there proof? / She prays, Your Honour.   (at the end: each row of the mission and of the night's wishes whose `when` was true at some look and that was never said, but the others of its set when one of the set was said)
NEVER fell_twice, deputy_here        (at the end: moments of TALK_MOMENTS that were never true)
```

- [ ] **Step 1:** `talk_watch.gd`, used by `mission_talk_shots.gd` in place of its own `_look()` core and `_line()` text; run `mission_talk_shots.gd -- --talk --story=accuser_early` headless before and after: the `SCENE` lines are the same.
- [ ] **Step 2:** `behaviour_check.gd --talk-log`. The camera is moved each frame; nothing of the night may depend on it. Prove it: `LOG --scenario=trial --case=none --god=ruin:2 --seed=1` prints the same checksum as without `--talk` (504038378).
- [ ] **Step 3:** The text test for a list of missions. `_ends()` asks each mission's own def: for the reasons of its objectives and `lose_titles`. `END_REASONS` stays one list in `SceneText`.
- [ ] **Step 4:** `RUN mission_talk_text`, commit.

---

## The words

They are written and lie in `src/game/talk/`: `omens`, `feud`, `tribute`, `harvest`, `warning`, `ringers`, `witness`, `lamb`, `faithful`, `prayers`, `miras`, `mask`, `usurper`, `lanterns`, `panic`, `informer` `_scenes.gd`, and the 22 wishes at the end of `wish_scenes.gd`. The facts of each mission (who, where, when, which variable, what is secret, which helpers are not read only) are in the workspace's `facts/<name>.md`, read from the code on 2026-12-26: a brief names its sheet, and the sheet is part of the brief. Where sheet and code differ, the code is right.

### Task 2: What all missions share

**Files:**
- Modify: `src/game/talk/scene_text.gd`, `src/game/talk/talk_cast.gd`, `src/game/talk/mission_talk.gd`, `src/game/mission/mission_director.gd`, `src/game/mission/trial_director.gd`, `src/game/descend/wish.gd` (the list of roles), `tools/dev/talk_watch.gd`
- Create (as they lie there): the 16 `src/game/talk/*_scenes.gd` of the list above and the change of `wish_scenes.gd`
- Test: `tests/test_mission_talk.gd`, `tests/test_mission_talk_text.gd`

**Interfaces (produces):**
- `again_<moment>`: a moment of `MissionTalk._read()`, true while `<moment>` is true and has ended at least once before (`was_after_<moment>`); `SceneText` knows the prefix `again_`. A `react` row on it is queued when the moment begins the second time.
- `TalkCast.eye: Vector2` (ground point in the middle of what the player sees; `Vector2.INF` when nobody knows; `clear()` leaves it) and `func voice_near(role: StringName, spots: Array[Vector2]) -> Vector2`: gives `role` a voice at the spot nearest `eye` (the first one when `eye` is INF), returns that spot, INF for an empty list. `MissionTalk` sets `eye` from its `screen` before each `talk_cast()`.
- Quiet marks: at most `CROWD_QUIET` of any one role of a source at a time (today only of `crowd`).
- `MissionDirector._talk_there(v: Variant, outside := false) -> bool` and `_talk_put(cast, role, list, outside := false) -> void`, taken up from `TrialDirector` (which uses them): alive, not `inside`, not `is_leaving`, and not `Walls.outside` unless `outside`.
- `SceneText.END_REASONS` adds: omens, sermon, feud, concord, quota, spoiled, fed, warning, lantern, ringers, word, witnesses, lamb_out, lamb_taken, lamb, faithful_out, faithful_lost, believers, gaze, few, mask, report, usurper, oren, cells, council, drained, relit, fair, market_closed, informer, names, cold.
- `SceneText.ROLE_MOODS` and `ROLE_POSES` add the lists below.
- `Wish.TALK_ROLES` (`src/game/descend/wish.gd`) adds: sergeant, family, zealot, priest, watchman, miller, friend, acolyte, investigator, afraid, doubter. (Only the list; who holds them is Task 15.) The text test's list of wishes becomes the 38 ids that have rows; `NO_FAILED` adds barn and rival_miller.
- `tests/test_mission_talk_text.gd`: for every mission but The Trial, each of its roles and moments is used by at least one row, and `STAGES` may be `{}`. An entry of `MISSIONS` can name its two lists itself: GDScript lets no subclass have a constant of its parent's name, so `SilenceWitnessDirector` calls them `WITNESS_MOMENTS` and `WITNESS_ROLES`.
- `tools/dev/talk_watch.gd`: `NEVER` lists the moments that stand in the rows of the director's own `talk_rows()` (`when`, `needs`, without `was_`, `after_`, `again_` and MissionTalk's own moments), not a constant, so that it is right for a subclass too.

```text
moods  worry: explainer newpriest blamed home debtor lamb hidden halted guided walker watchman teller post lamp doubter afraid mourner suspect idle contact done family
       anger: angrywatch angrywarden brawlwatch brawlwarden captor searcher vey brask outspoken arrested prisoner eye informer sergeant zealot
       faith: priest believer sworn freed herald comer below crier bearer praying kneeler
       fear:  runner caught veyinside
       law:   inquisitor investigator standin
poses  pray:  below praying kneeler comer
       cower: lamb hidden halted afraid
       point: explainer
```

- [ ] **Step 1:** Tests first, in `test_mission_talk.gd`: a `react` row on `again_x` is said the second time `x` begins and not the first; a row on `x` with `not: [was_after_x]` only the first; `voice_near` picks by the eye; with 12 people of one role and four quiet rows of it there are 4 marks. In `test_mission_talk_text.gd`: used roles and moments.
- [ ] **Step 2:** Implement; `RUN talk` (all talk suites) passes; `LOG --scenario=trial --case=none --god=ruin:2 --seed=1` has checksum 504038378.
- [ ] **Step 3:** Commit, with all the files of words.

---

## Every mission's task has this shape

**Files:** Modify the director named. Create `tests/test_<name>_talk.gd` (listed in `tests/run_all.gd` beside `test_trial_talk`). Modify `tests/test_mission_talk_text.gd` (one line in `MISSIONS`). The file of words only where the task says so.

**Interfaces:** the director answers `talk_rows() -> Array` (the file's `ROWS`), `talk_cast(cast: TalkCast) -> void`, `const TALK_MOMENTS: Array[StringName]`, `const TALK_ROLES: Array[StringName]` (both exactly the names of the task's tables, and `&"witness"` where the table has it: `cast.near[&"witness"]`, the place a witness of the end is sought at). `danger`, `known`, `half`, `won`, `night`, `day`, `end_*` come from `MissionTalk` and are never set here; `cast.places` holds the points in the line "danger near".

**In all tables:** "there" means `_talk_there()`; a voice is given with `voice_near()`; a person takes every role that fits him; a role without anybody stays empty. A subclass that is another mission must not inherit the words: where a table says "silent", the subclass overrides `talk_rows()` with `[]` and `talk_cast()` with nothing. If a moment cannot be read from what the director keeps, a field that only the talk reads may note it where the event happens; it changes nothing else.

- [ ] **Step 1: the test.** One case for each moment (brought about with the helpers the fact sheet names) that checks `cast.now` before, during and after; for each role who holds it, and that one who dies, goes indoors, leaves the walls or is freed no longer does; Tier 2's extra people; that `talk_cast()` only reads (`_read_only` of `test_trial_talk.gd`); what subclasses answer. It fails first.
- [ ] **Step 2: the cast.** `RUN <name>_talk`, `RUN mission_talk_text`, and the mission's own suite pass.
- [ ] **Step 3: one log here.** Play the first `LOG` line of the task (the night nobody plays, seed 1) and one played night. The checksum equals the same run's without `--talk` (the recorded rows in `tools/dev/refs/` have it). Read EVERY `SCENE` line against what happens at that second and against the fact sheet's list of secrets and traps. Report each line that is untrue, odd in its place, or cut off; every `UNSAID` and `NEVER` with its reason; every `SILENCE` while the mission's people are on the map. Fix what is wrong in the cast; put what is wrong in the words into the report, with the line and the reason. All other nights (every god type and route, the Capital) are played on GitHub by the controller after your commit; you may get their findings as a second round.
- [ ] **Step 4:** Commit.

### Task 3: The Warning

`StarfallDirector` (`src/game/mission/starfall_director.gd`), words `WarningScenes`, test `test_warning_talk.gd`, sheet `facts/warning.md`. Only the board form speaks. `TutorialNightDirector` is silent: that night belongs to the lesson.

| moment | true when |
|---|---|
| star | the star has fallen (`_omen_done`) |
| post | a watchman there stands at his post (`at_post(i)`), the star has fallen |
| escorted | Tier 2: the escort of such a watchman is there |
| keeper | the town's bellkeeper is there, nobody has told him, the bell has not tolled |
| run | a carrier there is in phase RUN with no relay |
| relay | a carrier there is in phase RUN after a relay |
| told | a star in phase DELIVERED, the bell has not tolled |
| tolled | `rules.lantern.tolled` |
| herald | a Herald is on his way (a star's `herald_open()`, or one of `rules.lantern.heralds` `is_open()`) |
| dreamt | a watchman there whose star was stopped "dreamt" |
| one_stopped | a star is stopped and another watchman still stands at his post |

| role | who |
|---|---|
| watchman | those at their posts after the star |
| escort | their escorts |
| keeper | the bellkeeper, until the toll |
| runner | carriers in phase RUN (not the keeper, not a Herald) |
| teller | the one who told the keeper, while he is there |
| herald | the Heralds' carriers |
| dreamer | see `dreamt` |
| witness | near the Temple's door (`lantern_door()`) |

Danger near: the posts still held, the bell's foot. LOG: `--scenario=warning --god=ruin:1 --case=none --seed=1`, the same with `--case=play` for ruin, dominion and decree, `--scenario=warning_t2 --god=death:2` with none and play.

### Task 4: The Bell-Ringers and Silence the Witness

`BellRingersDirector` with `RingersScenes`, `SilenceWitnessDirector` with `WitnessScenes` (it extends the first: its own rows and cast, and its lists are `WITNESS_MOMENTS` and `WITNESS_ROLES`), tests `test_ringers_talk.gd` and `test_witness_talk.gd`, sheets `facts/warning.md` (section 0), `facts/bell_ringers.md`, `facts/silence_witness.md`.

| Bell-Ringers | true when |
|---|---|
| waiting | a post not stopped still waits |
| set_out | a crew stands at its door (phase STARE, not waiting) |
| run | a carrier there is in phase RUN |
| alone | such a carrier set out with mates, has none with him now, no relay |
| relay | a carrier after a relay is there |
| queue | a carrier stands at the bell's foot while another has the rope |
| climb | a ringer climbs |
| called | the town calls its keeper |
| keeper | the town's own keeper is there, not called, the bell has not tolled |
| tolled, herald | as in Task 3 |
| one_stopped, two_stopped | at least 1 (2) posts stopped, another still waits |

Roles: `post` (voice: the door of a waiting post, `voice_near`), `ringer` (carriers in STARE or RUN), `mate` (living mates of posts not stopped), `keeper`, `herald`, `offduty` (living crew of a stopped post), `witness` (Temple door). Danger near: the waiting posts' doors, the bell's foot.

| Silence the Witness | true when |
|---|---|
| waiting | a house not stopped still waits |
| set_out | a crew at its door (STARE) |
| walk | a first witness (no relay) walks, not sheltering |
| near | a carrier there is within 9 of the Temple's door (straight, no path finding) |
| relay | a mate carries the word on |
| one_stopped | at least one stopped, another house still waits |
| three_stopped | all but one stopped |
| tolled | as in Task 3 |

Roles: `home` (voice: a waiting house's door), `teller` (carriers without a relay, also the one in the Temple's door at the end), `mate`, `runner` (carriers after a relay), `offduty`, `witness` (Temple door). Danger near: the doors of the waiting houses, the carriers. LOG: `--scenario=ringers --case=none --seed=1`, `--case=play --seed=1` and `2`; `--scenario=silence_witness --case=none --seed=1`, `--case=play --seed=1 --god=ruin:2 --dev-tree`, the same for `dominion:2`.

### Task 5: The King's Tribute

`TributeDirector`, `TributeScenes`, `test_tribute_talk.gd`, `facts/tribute.md`.

| moment | true when |
|---|---|
| round | a collector on his round walks |
| escorted | Tier 2: a guard there walks with a collector on his round |
| knock | a collector knocks (`knocking(q)`) at a house that stands |
| carry | a collector on his round has coin in the satchel |
| homeward | one has no door left and walks to the Treasury |
| secured | coin has reached the Treasury |
| one_down | a collector has been removed from his round |
| last_one | exactly one is on his round, one was removed, none is safe in the Treasury |
| murder | the death of one was seen |
| deputy | a deputy is on the round |
| dropped | a satchel was dropped |
| shut, sealed, ruined | a door was lost by confusion, by the law, by its house's ruin |

Roles: `collector` (all on the round who are there), `knocker` and `debtor` (the knock nearest the eye: that collector, and a voice at that door), `homeward`, `escort`, `deputy`, `home` (voice: a door still to come, of a house that stands, does not burn and is not being knocked at), `witness` (the Treasury). Danger near: the collectors on their round. LOG: `--scenario=tax --board --god=ruin:1 --case=none --seed=1`, play for ruin, dominion, decree; `--scenario=tax_t2 --god=death:2` none and play.

### Task 6: The Broken Harvest

`HarvestBoardDirector`, `HarvestScenes`, `test_harvest_talk.gd`, `facts/harvest.md`.

| moment | true when |
|---|---|
| loading | a carter loads at the door of a granary not spoiled |
| watch | two watchmen are on guard at a granary not spoiled |
| haul | a carter is on the road with a load |
| back | a carter walks back empty |
| half_fed | half the quota is secured |
| fire | a granary burns |
| burnt | a granary was spoiled by fire |
| rot | a granary rots |
| spoiled, spoiled_twice | at least 1 (2) granaries spoiled |
| no_carter | a granary not spoiled has no living carter |
| new_carter | a relief carter is there |
| one_keeper | a granary not spoiled has one watchman on guard where there were two |

Roles: `carter` (at a door, loading), `keeper` (on guard), `hauler`, `returner`, `jobless` (watchmen of a spoiled granary), `newcarter`, `witness` (the Citadel's gate). Danger near: the doors of granaries not spoiled. LOG: `--scenario=harvest --board --god=ruin:1 --case=none --seed=1`, play for ruin, veil, passage; `--scenario=harvest_t2 --god=death:2` none and play.

### Task 7: The Lost Lamb and Hide the Faithful

`LambBoardDirector` with `LambScenes`, `HideFaithfulDirector` with `FaithfulScenes`, tests `test_lamb_talk.gd`, `test_faithful_talk.gd`, sheets `facts/lost_lamb.md`, `facts/hide_faithful.md`.

| Lost Lamb | true when (any of the charges) |
|---|---|
| hiding | HIDING, there |
| search | the investigator is there and not on his heels |
| guard | a gate's wardens stand at their posts and look |
| patrol | a patrol is there |
| hunters | Tier 2: the searchers are out |
| walking | SETTING_OUT, there |
| halted, bolting, guided | that state, there |
| doorway | he hides inside a house he was not fetched from |
| pursued | `pursuing()` |
| seized | one is held |
| taken, dead | one was taken back; one died |
| one_out | one is out and the night is not won |
| dreamt | a soldier who forgot the watch is there |

Roles: `lamb` (hiding), `walker` (setting out or bolting), `halted`, `hidden` (voice at that door), `guided`, `captor`, `caught`, `freed` (once held, free now), `other` (any charge free and there), `investigator`, `warden` (gate watch, also outside the walls), `patrol`, `searcher`, `dreamer`, `witness` (where one died, else the Temple's door). Danger near: every free charge.

| Hide the Faithful | true when |
|---|---|
| inside | a household still waits inside |
| search | an inquisitor walks between doors |
| at_door | the search stops at a door |
| watch | two soldiers of a gate or a patrol are there |
| slip_out | a household is out, not done, its lamp within 4 of its own door |
| walking | the same, farther than 4, nobody of it held |
| hurry, trail | `hurrying`; `trail_of() >= 0` |
| seized, taken, dead, one_out | one held; one taken; one died; one out |
| one_inquisitor | exactly one inquisitor is left on the map |
| relief | a relief has come |
| broken | the watch is broken |

Roles: `home` (voice: a waiting household's door), `inquisitor`, `newcomer` (the relief), `guard` (watch and patrols, also outside), `lamp`, `believer` (the others of a household on the way, free), `freed`, `captor`, `caught`, `witness` (the Temple's door). Danger near: the doors of waiting households, the lamps. LOG: `--scenario=lamb --board --god=ruin:1` with play for ruin, passage, dominion and none; `--scenario=lamb_t2 --god=death:2` none and play; `--scenario=hide_faithful --case=none --seed=1`, `--case=play --seed=1 --dev-tree` for `ruin:1`, `veil:1`.

### Task 8: First Prayers and Mira's House

`PrayersBoardDirector` with `PrayersScenes`; `MirasHouseDirector` with `MirasScenes`; `FirstPrayersDirector` (off the board) and `SermonDirector` silent. Tests `test_prayers_talk.gd`, `test_miras_talk.gd`, sheets `facts/first_prayers.md`, `facts/miras_house.md`.

| First Prayers | true when |
|---|---|
| need | a doubter there still needs a sign |
| kept | an afraid one in need and the brother who watches him are there, not on the way to the Temple |
| led | one is led to the Temple |
| taken | one was taken into the Temple |
| guard | Tier 1: two guards watch the door |
| look | a guard or patrol looks away at a wonder |
| dreamt | one who forgot the watch is there |
| patrol | Tier 2: the patrol's two are there |
| raising | Tier 2: the keeper is on the way to the spot or raises the shrine |
| raised, torn | Tier 2: the shrine stands; it was torn down or burned |
| answered | one is on the way to the door (READY) |
| waits | one waits at the ring (WAITING) |
| below | somebody is in the shrine |
| first, second | at least 1 (2) Believers outside |
| report | a report runs |

Roles: `doubter`, `afraid`, `brother` (each in need, or watching), `guard`, `looker`, `dreamer`, `patrol`, `keeper`, `comer` (READY or WAITING), `below` (voice at the door), `believer`, `runner`, `witness` (the shrine's door). Danger near: the shrine's door, the poor in need.

| Mira's House | true when |
|---|---|
| grief | a mourner who has not read is there, the house stands |
| reading | somebody is inside |
| first, second, third | at least 1, 2, 3 Believers outside |
| turned | one was turned away at the door |
| inquisitor | the Inquisitor is there and does not search yet |
| search | the Inquisitor searches, is there |
| crier | the crier cries |
| vigil | the Vigil is on its way, its bearer there |
| report | a report runs |
| fire | the priests burnt the house |
| ruined | it fell before they came (never both) |

Roles: `mourner` (has not read), `believer`, `reader` (voice at the door), `inquisitor`, `crier`, `bearer`, `runner`, `witness` (the door). Danger near: the door. LOG: `--scenario=prayers --board --god=ruin:1` none and play, play for veil, dominion; `--scenario=prayers_t2 --god=death:2` none and play; `--scenario=miras --board --city=capital --case=none --seed=1`, `--case=play --seed=1`, `--case=play --route=b --seed=1`.

### Task 9: The Three Omens

`OmensDirector`, `OmensScenes`, `test_omens_talk.gd`, `facts/three_omens.md`. "Open" is a crowd that does not believe yet; "on guard" is `on_guard(v, i)`.

| moment | true when |
|---|---|
| sermon | an open crowd has its priest on guard, `sermon_left() > 0` |
| late | the same, 45 or less of `sermon_left()` |
| explain | a priest explains a sign |
| first, second | at least 1 (2) crowds believe |
| no_priest | an open crowd has no living priest |
| priest_lost | an open crowd's priest is there, near his post, but not his own master (confused, whispered) |
| coming | a new priest walks to his crowd, out of doors |
| two_priests | an open crowd has two priests on guard |
| alone | a priest on guard, fewer than 4 of his crowd near |
| judged | a crowd has just seen the guard turn on an innocent |
| tolled | `rules.lantern.tolled` |

Roles: `priest` (on guard at an open crowd), `people` (members of open crowds with a priest on guard, at their places), `explainer`, `believer` (members of believing crowds), `beaten` (priests of believing crowds), `flock` (members of an open crowd without a priest on guard), `newpriest`, `lonely`, `shocked` (members of that crowd). A scene's people belong to one crowd: the spots are more than 8 apart, or the cast takes the crowd nearest the eye. Danger near: the open crowds' spots. LOG: `--scenario=omens --god=ruin:2 --case=none --seed=1`, play for ruin, death, veil, passage.

### Task 10: The Feud

`FeudDirector`, `FeudScenes`, `test_feud_talk.gd`, `facts/feud.md`.

| moment | true when |
|---|---|
| truce | a patrol with grudge 0 and no brawl has a man of both sides there |
| hall | both captains stand at the Hall, the Concord is not signed |
| signing_soon | the same, 45 or less of `concord_left()` |
| waiting | the Concord is due and only one captain is at the Hall |
| blame | somebody is blamed (`blamed_plate()`) |
| grudge | a patrol with a grudge and no brawl has a man of both sides there |
| fight | a patrol's man fights outside a brawl |
| shame | a patrol's man of the wardens runs in fright (FLEE or PANIC), a watchman there is calm |
| errand | the captains are on their way to a patrol |
| calming | both captains stand with it |
| brawl | a brawl runs |
| bruised | a brawl is over in some district |
| captain_lost, abbot_lost | the Watch's (the Temple's) captain is lost and nobody has taken the place |
| captain_new, abbot_new | the second one is there |
| tolled | as before |

Roles: `watch`, `warden` (patrols at truce), `accuser` (a man of the victim's side in that patrol), `blamed`, `angrywatch`, `angrywarden`, `brawlwatch`, `brawlwarden` (of the patrols with a grudge; of those that brawl or brawled), `captain`, `abbot`. Danger near: the patrols, the Hall's front. LOG: `--scenario=feud --god=ruin:2 --case=none --seed=1`, play for ruin, dominion, death, decree.

### Task 11: The Mask

`MaskDirector`, `MaskScenes`, `test_mask_talk.gd`, `facts/mask.md`. Its rule is the test's first case: for every plan of Eyes and characters, swapping an Eye and an innocent changes nothing in `now`, `people`, `voices` or `places` as long as no Eye runs and nobody is cleared or unmasked. Nothing here reads `eyes`, `is_eye()`, the plans, `ledger._roles` or a single person's reaction, but for Eyes that run.

| moment | true when |
|---|---|
| chat | a group chats |
| startled | a group reacts |
| tested | a group that chats has seen a sign before |
| cleared | a cleared one is there |
| one_gone | before the walk, one of the suspects is no longer there, whoever and however |
| walk | `departed()` and suspects are on the way |
| running | an Eye runs |

Roles: `suspect` (of groups that chat, after `departed()` all on the way; never cleared, unmasked or running ones), `honest` (cleared), `stranger` (keepers and onlookers), `eye` (running, or at the Temple's door when the report is made), `warden` (their escort), `witness` (the Temple's door). Danger near: nothing. LOG: `--scenario=mask --god=ruin:2 --case=none --seed=1` and `2`, play for ruin, veil, dominion.

### Task 12: The Usurper

`UsurperDirector`, `UsurperScenes`, `test_usurper_talk.gd`, `facts/usurper.md`. "Himself" means the first holder, not a man in his place.

| moment | true when |
|---|---|
| street | Vey himself is there, in command, not shut in |
| yard | Brask himself is there, in command |
| wall | Oren is there, unaccused, before the council |
| market | a councillor not won and not seized is there |
| outspoken | an outspoken one stands free |
| arrest | wardens stand with one of them or march him |
| jailed | one is in the cells |
| friend, three_friends | at least 1 (3) councillors are for Oren |
| vey_out, brask_out | that rival is out of command |
| one_out, both_out | exactly one; both |
| shut | Vey is shut in the Watch House |
| replaced | a sworn man has taken a place and holds it |
| accused | Oren is accused |
| wardens, march | they come for him; they march him |
| council | the council is called |
| gathered | Oren stands at the council |

Roles: `vey`, `veyman`, `sworn` (Vey's), `brask`, `braskman`, `oren`, `councillor` (not won), `stranger`, `outspoken`, `arrested`, `warden`, `prisoner` (voice at the Watch House's door), `friend`, `veyinside` (voice there, while he is inside), `standin`, `witness` (where Oren was last; for the council the Watch House). Danger near: Vey, Brask's yard. LOG: `--scenario=usurper --god=ruin:2 --case=none --seed=1`, play for ruin, death, veil, decree.

### Task 13: Broken Lanterns and Market Panic

`BrokenLanternsDirector` with `LanternsScenes`, `MarketPanicDirector` with `PanicScenes` (`FestivalDirector` stays silent), tests `test_lanterns_talk.gd`, `test_panic_talk.gd`, sheets `facts/broken_lanterns.md`, `facts/market_panic.md`.

| Broken Lanterns | true when |
|---|---|
| round | the bearer walks his round, no shrine is broken |
| broken | a shrine is broken and drains |
| hurry | the bearer is on the way to a broken one |
| relit | one was lit again |
| drained_one | at least one is drained |
| praying | somebody prays at a standing shrine |
| last_light | the kneelers' shrine stands |
| knights, guarding | a Knight lives; one stands at his post |
| passed | an acolyte carries the flame now |
| no_bearer | nobody carries it any more |

Roles: `bearer`, `acolyte`, `praying`, `kneeler`, `knight` (at his post, or just come), `witness` (the kneelers' shrine, else a standing one). Danger near: the standing shrines.

| Market Panic | true when |
|---|---|
| fair | two of one knot have arrived and talk |
| warden | a warden is on guard |
| waiting | goers wait at their source |
| on_way | goers walk to the fair |
| more_come | the second crowd has set out (and it has people) |
| some_ran | at least 4 are broken, the fair is not |
| warden_gone | a first warden is not on guard |
| no_warden | none is |
| relief | a new warden is there |

Roles: `goer` (arrived, not broken), `warden` (on guard), `waiting`, `fairgoer` (on the way), `newwarden`. Danger near: the fair's heart. LOG: `--scenario=lanterns --case=none --seed=1`, `--case=play --seed=1`, `--case=bonus --seed=1`, `--case=play --board --city=capital --seed=1`; `--scenario=panic --case=none --seed=1`, `--case=play --seed=1` and `2`, `--case=none --city=capital --seed=1`.

### Task 14: The Informer

`InformerDirector`, `InformerScenes`, `test_informer_talk.gd`, `facts/informer.md`. Until he is found, nothing in the cast depends on the informer, his lodging or his hiding place (tested: two nights that differ only in them give the same cast).

| moment | true when |
|---|---|
| idle | a contact without word is there |
| word | the contact with word, not turned, is there |
| turned, turned_two | at least 1 (2) have talked |
| found | the informer is found and there |
| hiding | found, he has run indoors |
| tolled | as before |

Roles: `idle` (contacts without word), `pal` (their company), `contact`, `friend` (its company), `done` (those who talked), `donefriend` (company of the last of them, while still at the door), `informer` (found, out of doors), `witness` (the door of a contact lost, else the Temple's door). Danger near: the doors of contacts not turned. LOG: `--scenario=informer --case=none --seed=1`, `--case=play --seed=1` and `2`, `--case=play --city=capital --seed=1`, `--case=play --route=b --board --seed=1`.

### Task 15: The other 22 wishes

**Files:** Modify the wishes' classes under `src/game/descend/`; `tools/dev/mission_talk_shots.gd` (the mission of a wish is loaded; good and bad ends of all 38). Test: `tests/test_wish_talk.gd`. Sheet `facts/wishes.md`; the words are in `wish_scenes.gd`.

The roles that came with Task 2: sergeant, family, zealot, priest, watchman, miller, friend, acolyte, investigator, afraid, doubter. All only while the person is there; after the end only those who still are.

| wish | adds to its cast |
|---|---|
| sergeant, zealot | `target` as `sergeant` / `zealot`, no longer `collector` |
| family_out | `family`: the living not yet out |
| priest | `priest` in place of `neighbour`, also after it is granted |
| eyes_of_the_crown | `watchman` while his star's warning waits at the post |
| fathers_return | `watchman`; `act` while he is released and on his way home |
| poor_fortune, merchant_plea | `act` while a collector knocks at that house; `held` (read only) when none is still to come; danger near: the house |
| corrupt_collector, broken_authority | `collector`: that one, while on his round |
| bloodless_rebellion | `collector` in place of `soldier` (only when the group is the collectors) |
| crown_shall_starve | `act` while a load is on the road; `held` (read only) |
| rival_miller | `miller` |
| lamb_friend | `friend`, `acolyte`; `act` while the friend follows him |
| lamb_fearless | `investigator`; `act` while he is on the acolyte's heels |
| answer_my_prayer, abandoned_soul | `afraid` / `doubter`: that one; `act` while he walks to the door or waits there |
| divine_proof | `doubter`: the living doubters |
| barn, heretic, farmers_prayer, hidden_faith | nothing: as they are |

- [ ] **Step 1:** `test_wish_talk.gd`: for each wish of the table its people, moments and that it only reads, with the worlds the sheet names. **Step 2:** the casts. **Step 3:** `mission_talk_shots.gd -- --talk --wish=<id> --end=good|bad` headless for each of the 22: the opening, the middle and the end are said, and are true. **Step 4:** commit.

### Task 16: Measure, prove, land

- [ ] The cost of a frame with talk on and off in the three busiest: Market Panic (44 goers), The Three Omens (36 people), Broken Lanterns in the Capital: `talk_cast()` and `MissionTalk.step()` in microseconds a frame, and the frame rate on a quiet machine. Not above The Trial's measured cost; else the cast is made cheaper.
- [ ] The controller reads all logs once more, corrects words; the final review (opus) on the whole branch; one wave of fixes.
- [ ] The proof on GitHub: all references and god gates with the talk forced on, FLOW, the full suite.
- [ ] `docs/KAK_Mission_Talk_Rulings.md` gets this round's rulings; land with `stage.sh`; a launcher in the test folder; post, board and notes.
