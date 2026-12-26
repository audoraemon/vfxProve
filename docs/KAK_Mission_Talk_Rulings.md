# Mission Talk: rulings (2026-12-25)

Decisions made while Mission Talk was built (the people of a mission and its wishes speak: The Trial first), kept for whoever writes the
next mission's words. They bind over the plan (`docs/superpowers/plans/2026-12-25-kak-mission-talk.md`) where the two differ; the design
is `docs/superpowers/specs/2026-12-25-kak-mission-talk-design.md`. "Task N" is a task of that plan. "The controller" is the session that
led the build. "The story log" is `tools/dev/mission_talk_shots.gd`: it plays whole nights and prints each line with what was true when it
was said. M-R23 to M-R31 were found that way or by looking at its pictures: play it for every new mission's words.

- Ruling M-R1 (Tasks 1, 3, 6): Task 1 creates `trial_scenes.gd` and `wish_scenes.gd` with `const ROWS: Array = []` and their class docs only, so that the engine
  compiles. The controller writes the rows in Task 6. Do not invent words for them.
- Ruling M-R2 (Tasks 1, 3): `danger` (from `Crowd.danger_landed` and `TalkCast.places`) and `half` are built and tested in Task 1, with a stub cast. Task 3 only
  gives the places and tests the real wishes with them.
- Ruling M-R3 (Task 1): `known`, `night`/`day`, `won`, `half`, `was_x`, `after_x` are put into every cast by MissionTalk, never by a director or a wish.
- Ruling M-R4 (all): no full suite on this laptop. Focused suites only, one Godot process at a time, always through godot.sh. Under 2 GB of free memory
  godot.sh waits or refuses: wait and try again, never kill another session's process.
- Ruling M-R5 (all): commit only the files your task names. `tests/test_cube_awakening.gd.uid` is untracked and not ours: leave it. New .gd files need their
  `.gd.uid` committed beside them (made by --import), as the repo does.
- Ruling M-R6 (Tasks 1, 6): a `stage` or `run` row may carry `"set": &"pity"` (any StringName; none = `&""`). "One of the rows with the same `when` and `wish`" is counted for each
  set apart: from each set one row is said a night. Among the rows of a set the talk's own random numbers choose from those that fit AND whose speakers can be found now; the set is spent
  once one was begun. `problems()` knows `set`.
- Ruling M-R7 (Tasks 1, 6): a row of WishScenes with `"wish": "any"` belongs to every wish that has at least one row of its own id; a wish with no row of its own stays silent.
- Ruling M-R8 (Tasks 2, 6): one more moment of The Trial: `wrecked`, true while the platform is down after ONE fall and will not be raised again (sealed: too late, or no carpenter).
  `fell` is only the fall that will be built up again; `fell_twice` the second fall.
- Ruling M-R9 (Task 1): a `run` row that was begun is spent; when the trial starts again another fitting `run` row is taken (or none: silence).
- Ruling M-R10 (Task 1): the same speaker may say two or more lines in a row, and a scene may have one speaker only. The line before stays on screen only when another one said it.
- Ruling M-R11 (Tasks 1, 6): `last` rows: `finish()` takes the first fitting row whose speaker is on the screen, the mission's before the wishes'; a wish's `last` row has `when` `granted`.
- Ruling M-R12 (Task 1): one row a night also counts for `react`: of the `react` rows with the same `when`, `wish` and `set`, ONE is said, chosen by the talk's own random numbers among those that fit
  and whose speakers can be found. The others of that set are spent with it. (Without this three deputies' scenes would follow each other and contradict each other.)
- Ruling M-R13 (Task 3): the role `neighbour` holds, while the wish is open, only the living neighbours who do not believe yet (not in `believing`, not being shown just now); once granted, every living one.
- Ruling M-R14 (Tasks 1, 2, 6): `end_dawn` is a third reason of a lost night (`ClockObjective ... "dawn"`), beside `end_verdict` and `end_hesta`.
- Ruling M-R15 (Task 1): a wish row's `react` on `act`, `dragged` and the like asks for `open` itself (`needs`): a god's kill engages and grants a wish in the same moment.
- Ruling M-R16 (Task 1, given after it was built: open work for its fix round): a `run` scene is not cast whole. A line whose speaker cannot be found, or can no longer speak, is given up like
  the lines out of `keep`; for a role of many (`crowd`) another person of the role takes the line if one can speak. The scene begins, and goes on, as long as the speaker of `keep[0]` (Hesta, her prayer)
  can speak and the row's needs hold. Spec 7: "her last prayer always comes".
- Ruling M-R17 (Task 1's fix round): the frame time is tight, so a look does little work. A row's key is made once (when `rows` is set), not hashed at each look; whether a wish has rows of its own is looked up,
  not searched; the ids of all casts are gathered once a look; and for a set whose choice is made, only the chosen row is cast, the others only when that one cannot be. The most a source's look may cost with
  the real rows (140 of The Trial, 115 of the wishes) and 400 citizens is 0.4 ms on this laptop; the test prints the number, the final measure is Task 7's.
- Ruling M-R18 (Task 4): design sections 5.1 to 5.6 bind what is seen. A quiet scene shows ONE mark, over its first speaker, and its words open as a Town Talk group's do (close zoom, or the mouse on it), through
  `MissionTalk.open()`. Marks of quiet scenes count in Town Talk's 14 marks and 3 open groups; the main people's come before Town Talk's.
- Ruling M-R19 (Task 4): bubbles, marks and stems of both talks go through the same batches: no new texture, no new draw call for a stem, a mood or a picture.
- Ruling M-R20 (Task 4): the edge mark (`calling()`) is drawn only beside an arrow that the HUD draws now for that same person or place (`tag_of()`/`tag_at()` mode "arrow"); without such an arrow there is no mark.
- Ruling M-R21 (Task 5): `src/game/talk/talk_layer.gd` and `tests/test_talk_loud.gd` belong to Task 5's files too: the layer needs a state "the night ends: draw only `MissionTalk.loud`" (no marks, no quiet words, no edge
  marks, no Town Talk, and MissionTalk stays readable), beside today's `shown`.
- Ruling M-R22 (Task 5): in the ending the camera or the zoom may move and the time is slowed (0.3): the last line is judged on the screen of the moment `finish()` is called and stands in real time until the ending
  lets go; if its speaker leaves the screen it goes away. A night left from the pause menu, or an abandoned one, has no last line.
- Ruling M-R23 (Task 1's code, found by the story log): one `run` row for one run. When a `run` row has ended and its moment still holds, no other `run` row begins until the moment has been false; and the
  last line (`keep[0]`) stands until the moment ends, however many seconds are left.
- Ruling M-R24 (Task 1's code, found by the story log): of two ready scenes of the same urgency and the same source, the one whose moment (`when`) began LAST goes first. The judge's walk lasts 7 s and was lost behind
  an older scene of the finished platform. The older ones stay ready and fill the quiet time after.
- Ruling M-R25 (Task 2's code): the first Accuser or Magistrate who leaves the town alive by any way is `lost_alive`: also when `Crowd.escaped` tells it (a gate, the river boat), not only when a step saw him outside.
- Ruling M-R26 (Task 1's code, found by the story log): `was_after_x` is true once x has been true and has ended, and stays true when x begins again. The trial's rows for a second start (`needs: was_after_trial`) could
  never be said: the memory held only moments a cast reports, not the `after_` ones made from it. No `after_after_x`, no `was_was_x`.
- Ruling M-R27 (Tasks 2 and 6, found by the story log): The Trial has a place where a near blow is felt too: once the crowd has gathered, `cast.places` holds the platform's place. While it is felt (12 s) the crowd's
  calm talk waits; the crowd and Hesta have their own words for it. Before: nine people died in the square and the next line was "She sat with my mother all winter."
- Ruling M-R28 (Task 1's code, found by the story log; the plan's table was wrong against spec 5.4 point 1 and section 8 "Granted: at once"): a wish's `react` is a reaction too. It goes after the mission's `react` and before
  the mission's `stage`. Order: run, mission react, wish react, mission stage, wish stage, quiet. A wish's scene waits only while a scene of the mission that goes BEFORE it in this order is out loud or could be begun now.
  Before: in The Trial's first minute, full of stage scenes, a granted wish was never answered.
- Ruling M-R29 (Task 1's code, found by the story log): for a `last` row, someone sought near a place (`witness`) may be any living adult out of doors within 8 of it who is not asleep, frozen, held or down: also a soldier,
  also one who is frightened or runs. After a building has fallen nobody near it is calm, so "She was still in there." was never said.
- Ruling M-R30 (Task 4's code, seen in the pictures): words of two rows are broken where both rows are about as long: the narrowest width that still gives the same number of rows ("Will no one / speak for her?", not
  "Will no one speak for / her?"). For both talks; measured once for a text, not each frame.
- Ruling M-R31 (after the re-review of M-R27; one rule of the player of scenes instead of `not: danger` in seventy rows, and good for the other missions too): while a source's `danger` holds, its `stage` and `quiet` rows
  with two or more different speakers wait; one that is out loud ends after its present line. A lone voice (Hesta's plea, the Accuser's sermon) goes on, and so do `react`, `run` and `last` rows, and a row that has
  `danger` in `when` or `needs`.
- Ruling M-R32 (Task 7's measure): both talks together cost 0.63 ms a frame in The Trial's square (93 -> 88 frames a second, other work on the laptop at the time; mission 262 us, picture 301 us, town 100 us in the
  mean; +6.7 draw calls). Over the budget of design section 9 (1.5 frames a second, 4 draw calls). What repeats each frame and need not: `_best()` over all ready scenes while a line stands or nobody speaks (after a look, or
  when a line ends, is enough), and a whole `_think()` in each frame in which the camera moves while a bubble is up (the bubble and the tags move with the camera; only the fixed plates and the screen's edge do not).
- Ruling M-R33 (Task 9, after its first round): the budget of design section 9 stands, it was approved by the user and is not loosened here. The mission's talk steps every third frame with the time of all three, as Town Talk
  does (T-R23), one frame apart from it; the picture thinks every 0.15 s instead of 0.1 s. A scene may so end or begin two frames later. src/game/talk/town_talk.gd and `Hud.fixed_plates()` may be changed too as long as what they
  give back is the same. If the gap is still over the budget after this round, the numbers go to the user as they are.
- Ruling M-R34 (Task 9, after its second round): no third round. All talk together costs 266 us a frame by the timers (526 before the task), +2 draw calls; that is about 2.5 to 3 frames a second at 105, over the 1.5 of design
  section 9. Two comparisons of whole frames gave 0.04 +-0.14 ms and 0.32 +-0.23 ms on a laptop with other games running: too rough to say. The user gets the numbers and decides. What is left: the thought (530 us, seven a
  second), `Hud.fixed_plates()` (330 us, in `stack_rect()`), Town Talk's own step (74 us a frame, there before).
- Ruling M-R35 (Task 9's review): while the camera pans a bubble may lie over an edge arrow's tag for up to 0.15 s; to keep it off would cost 27 us in every such frame.
- Ruling M-R36 (final review): wishes speak in every mission that hears them, Tier 3 to 5 too. "No words for Tier 3 to 5" in design section 2 means those missions' own words; the wishes are one pool for every tier.
- Ruling M-R37 (final review): a scene out loud that is hidden (a power aimed, the camera far out, F1) ends at the look that finds its moment over. A line the player is reading is still finished.
- Ruling M-R38 (final review): who answers must be near enough (8) at each next line and when a quiet scene opens, not only while the scene waits. "Maybe something doesn't want this." needs `known`: before that only those who
  pray speak of a god's deeds.

## Round 2: the other missions and wishes (2026-12-26)

"Task N" is from here on a task of `docs/superpowers/plans/2026-12-26-kak-mission-talk-round2.md`. The nights were played on GitHub with `behaviour_check.gd --talk --talk-log`,
the wishes' nights also with the story log.

- Ruling M-R39 (Tasks 3 to 14): a row whose speakers are bystanders only is sought at `cast.near[&"bystander"]`; without that place it is never said. The director sets it wherever such a row's moment can be
  true (also `won`, `known`): a street where people stand, near the event, and of several such places the one nearest the eye. The Temple's door is good (four people or more), a gate's mouth is bad (none to two).
- Ruling M-R40 (Tasks 3 to 14): a moment that is an event (someone fell, a sign was explained) is true wherever the player looks, for all of the mission's people; only the people who speak of it are those nearest
  the eye. A moment that is a place (one crowd, one door of several) may change as the player looks around. The Mask's `tested` and the marches of The Usurper follow the eye on purpose: their words
  belong to that group's mouths only.
- Ruling M-R41 (Tasks 3 to 14): "untrue" also means said of one when there are three. A mission with more people at Tier 2 gives a moment `many` when its words ask for it (The Lost Lamb).
- Ruling M-R42 (Task 2b): a `stage` row is said once in a night, but its set may speak again with a row not said yet after 30 s in which nobody spoke (`SET_AGAIN`). Without it a long quiet mission has said
  everything after 100 s. So each row of a set has to hold as the second or third thing said, not only as the first.
- Ruling M-R43 (Task 2c): of `stage` scenes that are equal in every way, one is drawn by lot with the talk's own generator; before, the first in the file always won, and every night of a mission opened the same way.
- Ruling M-R44 (Task 2c): a lost night gets its last word wherever the player looks. When no `last` row can be said at its place, a row marked `"anywhere": true` is sought once more at the eye. Only for the
  `witness`, and only for words that hold from any street.
- Ruling M-R45 (Task 11): in The Mask a spy and an honest man say the same words at the same moments. A suspect may lie or deny; no row and no silence tells which he is. The test of it was proven against two leaks made on purpose.
- Ruling M-R46 (Task 14): nobody in The Informer says where the informer hides. One who has turned speaks of it only when the god's power has let go of him.
- Ruling M-R47 (Task 15): a wish's `act` holds from the deed to its end, also through the steps between (waiting, praying, indoors, below): when it fell away for a moment, the wish's first words came back though their time had passed.
- Ruling M-R48 (Task 15): the sergeant speaks at his post outside the walls: the wish finds him there. All others of a wish speak only inside them.
- Ruling M-R49 (Task 3): the guided first night stays silent: its cards do the talking.
- Ruling M-R50 (Tasks 4, 8, 13, 14): Mira's House, Broken Lanterns, The Bell-Ringers, Market Panic and The Informer are off the World Map (`TierBook.RETIRED`) and are met in the Capital's god nights only. They speak
  all the same. Their words after the win are proven by unit tests, not by a played night: such a night ends at the win when no god is playing it.
- Ruling M-R51 (Tasks 4, 12): silences of 42 to 53 s are left where the town is indoors, or where the danger is felt, or after the win.
- Ruling M-R52 (Task 6): in The Harvest each event has a role of its own (the sooty watch, the watch in the smoke, the watch and the carter at rotten grain, the lonely watchman, the one who waits for a cart). One shared `keeper` role that followed the newest news
  put "Fire!" into the mouth of a watch whose granary did not burn.
- Ruling M-R53 (Task 6): nobody in The Harvest names a cart, because none is drawn: the carters carry sacks.
- Ruling M-R54 (Task 13): "Knights. For a lamp." may be said away from the Knights (they came through the town), and in Market Panic the dead count among those who ran: "Where did they all go?" is a question.
- Ruling M-R55 (final review): every ending that has last words, The Trial's too, has a witness's marked `anywhere`, so that no lost night ends silent; a test asks for it. Some of these endings are hardly met
  (in The Three Omens, The Feud and The Mask another event decides the night before its clock runs out): their row costs nothing.
- Ruling M-R56 (Task 16): the talk of the sixteen missions costs a frame no more than The Trial's. Microseconds a frame, mean: the mission's own talk / the town's / the picture (headless, 30 frames a second, the camera on whoever speaks): The Trial 139 / 104 / 183 and
  147 / 110 / 194, The Three Omens 144 / 101 / 181, Market Panic 138 / 55 / 225, Broken Lanterns in the Capital 45 / 78 / 141.
- Ruling M-R57 (Task 16): proof that the talk changes nothing: every recorded reference run (1141) with the talk forced on has its recorded checksum; 527 of them spoke, 3242 scenes. `TownTalk.forced` has to be set as well as `enabled`: round 1's proof missed it and
  ran without talk, so this one stands for The Trial and its wishes too.
- Ruling M-R58: `--play=<id> --hidden` starts the five retired missions and the Hunts, for play tests only; without the flag they are refused as before.
- Ruling M-R59 (Task 16, from photos of played nights): in The Usurper an undecided councillor chats only with the stranger beside him (within 3.0), as the roles `undecided` and `asker`; before, he could be paired with the other councillor's
  stranger across the market.
- Ruling M-R60 (Task 16): the speakers of a scene stand within 4.5 units of each other when it begins (was 8), and one who has walked since still answers within 6. In 228 recorded nights 13 percent of the answers came from farther off than 4, a third of
  the screen's width. A row marked `"wide": true` keeps 8: The Trial's carpenters, who call to each other across the platform they build. The same nights played again:
  3894 lines said instead of 3931, every checksum the same.
- Ruling M-R61 (Task 16): a line whose words find no place free of the name tags shows its mark only. Counted over the first 75 seconds of sixteen missions, that is 8 of 289 lines, spread over the whole time.
