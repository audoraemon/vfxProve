# Town Talk: rulings (2026-12-25)

Decisions made while Town Talk was built, kept for whoever changes it next. They bind over the plan
(`docs/superpowers/plans/2026-12-25-kak-town-talk.md`) where the two differ. "This folder" in T-R8 and T-R14 was the build's own
workspace, now gone: the marks live in `src/game/talk/talk_marks.gd`, the bubbles in `src/game/talk/talk_layer.gd`.

- Ruling T-R1 (Task 1): `TalkText.MISSIONS` is a PackedStringArray const with the 17 ids: warning, tax_collector, spoiled_harvest, lost_lamb,
  first_prayers, three_omens, feud, mask, usurper, trial, miras_house, broken_lanterns, bell_ringers, market_panic, informer, hide_faithful,
  silence_witness. Plus "crusade" is allowed as a `mission` need in topic `past` only.
- Ruling T-R2 (Tasks 2, 3): `TownMemory.about()` returns the facts by their NEED names (`look`, `fell`, ... ; for `past`, `look` and `fell` are the
  entry's lists). It always sets `light` (&"day"/&"night") and `state` (&"calm"/&"uneasy"/&"known", the crowd's Suspicion state). `daily`, `faith` and
  `tonight` are never `{}` (tonight also sets `mission`). TownTalk adds `role` (Array of the group's CitizenProfile.Role ints), `people` (int) and `solo` (bool).
- Ruling T-R3 (Tasks 3, 5): `static var forced := false` on TownTalk: `allowed()` is true when `enabled and forced`. Only tests and dev tools set it. The
  test runners' `_reset_world()` puts `enabled`, `forced` and `open_all` back to false, and `Settings.live_talk` to true (Task 5 adds that one).
- Ruling T-R4 (all): NO run_suite_parallel.sh and no full suite on this laptop. Focused suites only, one Godot process at a time, always through
  godot.sh (see global-constraints.md). The full suite runs on GitHub at landing.
- Ruling T-R5 (all): commit only the files your task names. `tests/test_cube_awakening.gd.uid` is untracked and not ours: leave it. New .gd files need
  their `.gd.uid` committed beside them (made by --import), as the repo does.
- Ruling T-R6 (Task 2): the death of a child (`profile.role == CitizenProfile.Role.CHILD`) is no `death` event and is not counted in `dead`: the spec says nobody
  jokes about a hurt child.
- Ruling T-R7 (Tasks 1, 3): speaker 0 is the person whose trade the row's `role` names; `by` says who says each line, so `"by": [1, 0]` lets the other one speak
  first. The other fields never change who is speaker 0. For `now` rows about a fallen building, `fell` is that event's building word (one StringName); for
  `past` rows it is the entry's list. `ago` is 1 for the latest night, 2, 3.
- Ruling T-R8 (Task 4): the marks' art is settled: `marks.py` in this folder draws them (picture: marks_sheet.png, the look the user picked). Copy its pictures
  (`P`), its fills (= the brief's FILL), its ink on red, its box, its cut corners and its tail exactly. So `CELL` is Vector2i(15, 16) instead of (15, 15); the
  tail's tip is the bottom middle of the cell, and the tip stands over the speaker's head. A bubble has the same edge, cut corners and stepped tail.
- Ruling T-R9 (Task 4): the marks keep whole device pixels: one unit of the picture is one UiScale unit (k device px), and a mark's place is rounded to whole units.
- Ruling T-R10 (Task 2): the spec's topic 1 is "the group saw a power", quiet powers too (Ember, a light in the sky). So `crowd.sign_seen` also makes a `cast`
  event with its look, at the witness's place, unless a `cast` event of the same look is already there from the last 2 s within 16 units (so one storm seen by
  forty people stays one event). A heard NOISE makes one too (look `noise`), though it is not kept as a remembered look.
- Ruling T-R11 (Task 2): a death is news only when the town could know of it, by the rules Crowd._on_killed() already uses (crowd.gd:3085): never for kind `gone`,
  `grave`, `borrowed` or a SILENT_KINDS kind, never for a veiled place (is_veiled) or while is_hushed(). A `doom` or `dreamless` death waits for the next
  step() (its cast's other victims have fallen by then) and is news only if somebody living stood near enough to witness it, by the crowd's own witness search
  (read only). `dead` (the night's count) leaves out `gone` and SILENT_KINDS. Reason: missions are won by an unseen kill; people two houses away must not
  speak of a body the game calls unseen.
- Ruling T-R12 (Task 3): one step of TownTalk may never cost a visible slice of a frame. With the real 240 rows, in the Capital with everybody in view, p99 stays
  under 0.5 ms and the worst under 1 ms on a quiet run: rows are looked up by topic (an index made once), at most ONE new talk starts a frame, and whatever
  else a profile of the step shows.
- Ruling T-R13 (Task 3): a falling building makes people shout too (spec 4.3, "The roof!"). `attach(rules: Rules, env: EnvironmentField)` listens to
  `env.structure_destroyed` (and leaves the old env); only buildings TownMemory.word() knows; the words of `&"collapse"`, mark `crack`, round the footprint.
- Ruling T-R14 (Task 4): the approved look is look_near.png (words) and look_far.png, right half (marks), in this folder. Match them: flat fill, one-unit dark
  edge, cut corners, small stepped tail, dark words, 4 units of padding at the sides.
- Ruling T-R15 (Task 4): two talkers are drawn only 7 pixels apart, so two bubbles side by side would lie on each other. The line before is therefore a faded
  bubble without a tail, right above the present one, moved 12 units to the side its own speaker stands on (kept on screen). When it would cover a plate, a tag
  or another group's bubble, or leave the top of the screen, it is left out; the present line stays.
- Ruling T-R16 (Task 4): two marks, or two bubbles, never lie on each other: choose() leaves out a candidate whose mark would overlap a chosen one, and a
  bubble that would overlap a bubble already placed is drawn as its mark. A mark under a bubble is not drawn. choose()'s cands get the mark's size from the
  caller or the constant; the signature stays.
- Ruling T-R17 (Task 4): fading. A bubble or mark appears over 0.12 s and leaves over 0.2 s; the redraw rule (only on change) counts the strength in steps of 1/8.
- Ruling T-R18 (Task 5): a --play night has no god slot (`god` is null), so `--talk-past` gives the mission itself `TownMemory.demo()` as its past nights and
  `crusade_in` 2, so a play test and the pictures can show every topic. It also works for a mission started on its own (--mission=<id>, the bench).
- Ruling T-R19 (Task 5): `attach(rules, env)` is called for each act with that act's rules and environment, and `watch()` with that act's crowd, env and field.
  `clear()` before an act's people go. In a war (WarField, crusade ids) nothing is made at all.
- Ruling T-R20 (Task 5): also close Task 2's deferred points: GodSlot.nights_in() gives deep copies; tests for a Hunt night banked and given up, and for a
  `town_nights` that is not a Dictionary.
- Ruling T-R21 (Task 5): under pause the layer hides itself: Mission.set_pause_hidden() (and whatever else hides the HUD without stopping it) sets the layer's
  own `visible`, because set_frozen() may stop its _process and leave the last picture standing. A test looks at the layer after both calls, in both orders.
- Ruling T-R22 (Task 5): one layer per battlefield, as `_outlines` is (mission.gd:810): a later act hands it the new Hud and the same TownTalk. It must be drawn
  under the HUD (move_child when the act's new Hud is added) and must run after the world's camera has moved (process_priority), or the marks trail a panning
  camera by a frame. It is made last in _build_act() and draws nothing from any shared random generator, so the node order that feeds the staggers stays.
- Ruling T-R23 (after Task 5): the budget is 1 frame a second, about 70 us of a frame at 120 fps; the layer's 300 us and the step's 230 us are over it. The
  layer thinks (candidates, plates, choose, what opens) ten times a second and at once when the zoom, the fold or the shown state changes; in between a frame
  only moves what is shown with the camera and the fades, and does nothing at all when neither changed. The step runs every third frame with the time of all
  three. Measured in the real game before and after.
- Ruling T-R24 (Task 5 fix): one rule in TownTalk.allowed() instead of a line in every tool: without `--talk` there is no talk when the run's main loop is a
  script (`-s <tool>`: Engine.get_main_loop().get_script() != null), nor with any argument that starts with --capture, --show or --shots. Tests go on with
  `forced`, behaviour_check with --talk.
