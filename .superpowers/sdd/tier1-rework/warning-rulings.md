# The Warning rework: rulings and open questions

Rulings are binding over the plan text. Each one names its tasks. Spec: docs/superpowers/specs/2026-11-26-kak-warning-rework-design.md.

## Spec-time rulings (2026-11-26, the spec writer)

Ruling: W-R1 (§9, all tasks). MissionBook.warning(), the single-star Warning, is kept unchanged.

- **Why.** The campaign's Night 1, FLOW's campaign steps, the shows, the interlude sample, the board def's base, The Omen act and about 20 tests use it, and so do the five `warning_*` references.
- **What changes for it.** Nothing. Every new rule is a WarningDirector flag that defaults off, and only StarfallDirector sets them.

Ruling: W-R2 (§3, T1, T3). W2 (the bell lies) and W3 (the body at the gate, the postern's key) stay as extra routes, unchanged. They are not named in the hints, because the plate has no room and neither is a starter route. W3's window is now the whole post hold.

Ruling: W-R3 (§5, T2). Breaking the bell needs a new pace. Today a blighted idle bell is silenced only when it is called, and the keeper then walks to the Temple with no climb or descent. From the Postern that is 26 s against 45 s for the intact bell, so the player loses time.

- **The rule.** Behind `bell_breaks`, a blighted or fallen tower breaks the bell at once. Every carrier walks to the Temple at BROKEN_PACE 0.25 (first guess), and a test pins a gain of at least 10 s from every post.
- **The banner.** Blight on the tower is computed: IT ONLY BUYS TIME, or HE RUNS SOONER when a carrier near the keeper would get there sooner, or HAS TOLLED.

Ruling: W-R4 (§4, T4). Quiet posts come from the director, not from new spots.

- **The probe** (0a293ea0, seeds 1-3, 70 s): every post has 2-16 POST soldiers within 2.0 from the first frame, and no spot within 6 of any gate is naturally quiet. Counting citizens only, the Main and Side Gate posts are quiet.
- **The rule.** `_quiet_posts()` moves the soldiers and idle citizens anchored within QUIET_R 3.0 and holds them, with the three gates' checkers, while their post is held. `_hush_step()` turns away the rest. The literal spots move only if the quiet test still fails.

Ruling: W-R5 (§13, T7). The per-type gate is binding at wins 3/3 per type on seeds 1-3. That is stricter than gate.sh's 2/3, because the brief says "each must win". `idle_max` is at most 45, `none_lost` is 3/3, and the median is printed and never judged (decision 4).

Ruling: W-R6 (§3.2, T3). TierBook.board() clears every board mission's bonuses. The board Warning sets `make_bonuses = [UnseenObjective]` back in `_warning()`, so the design's "Unseen stays a bonus" holds. It only reports, as everywhere.

Ruling: W-R7 (§12, T7). The design's Discord note has the arithmetic off. Discord (CD 30) cast at 0 s and 30 s does confuse the 20 s and the 40 s watchmen before they set off; it is the 60 s watchman who falls on the cooldown edge. The route is unchanged in substance: Discord twice, and one watchman led out.

Ruling: W-R8 (§10, T6). The rename changes `MissionDef.name` only, along with the intro banner derived from it. It leaves alone the people's tags (TAX COLLECTOR, DEPUTY), the director banners (THE TAX COLLECTOR SETS OUT/HIDES), the wish label, the ids, the scenario names and the historical docs.

Ruling: W-R9 (T3, T7). test_starfall's `_gate_guards` pin (D29) guarded the old Ruin and Death gate-mark policies. The new policies do not use W3, and `_quiet_posts()` moves guards near the posts. The pin is rewritten to pin `_quiet_posts()`'s result, or retired with a line in the report.

Ruling: W-R10 (§12, T7). Decree's route is Leaving Is Prohibited and then Breathing Is Prohibited on every watchman. Breath alone never kills a standing man: BreathFx sends him out of its 2.5 circle in about 1.9 s, against CHOKE 3 s. This differs from the design's wording ("Breath on a watchman standing still") but follows its intent: Decree with its own two powers.

Ruling: W-R11 (§3.1, T1). K2: the postern's watchman, led by a whisper to ground beyond the wall, uses his key (within KEY_WALK 4.0). Without it the Dominion route "out through his own gate" cannot reach the barred postern; today's policy hops round by the Main Gate. D29 and D30 stand.

Ruling: W-R12 (§14, T8). There is no board-Warning reference row today. "Every Warning row moves" therefore means 21 new rows (warning_board_*). The five single-star rows and the ringers_* rows must not move.

Ruling: W-R13 (§2, T3). The set-offs and the omen run on mission seconds, as the old star schedule did, so after a toll the later set-offs come sooner. The tags show mission seconds.

## Open questions (for the user, after the play test)

- **W-Q1.** Should the campaign's Night 1 (the single-star Warning) become the reworked three-post night, or stay the one-watchman first stirring?
- **W-Q2.** The run is short. Veil and Ruin bots clear in about 22-25 s and Death in about 50 s, under decision 4's "about 60-120 s for a good player". Is a 25 s clear fine, or should the set-offs spread (for example 30/60/90), or should a fourth beat be added?
- **W-Q3.** Holding the Side Gate's 10-16 wall guards out of the ring for up to 60 s: acceptable, or move that post instead?
- **W-Q4.** BROKEN_PACE slows the broken-bell walkers to 0.25: does it read right in play? (The alternative is to keep 0.4 and make the bell's breaking add a fixed "he looks for another way" pause.)
- **W-Q5.** W2 and W3 stay as unnamed extra routes. Should they keep living, or be retired with the old schedule?
- **W-Q6.** The rename: do the person tag (TAX COLLECTOR) and the director banners follow the new name in a later pass?

Ruling: W-R14 (controller, T3, T4; from T1's report). In a world where people walk, the Main Gate watchman's run path to the keeper leaves the walls on its first step: y goes from 14.5 to 25 in 0.1 s, and the single-star Warning does the same. With walls_stop on, W1 would stop the warning the moment he runs. T3 must check this in a real stepped world before holding the Main Gate post, and fix it if so: correct the post or the route, or give W1 a grace for his own run path. Pin it with a test.

Ruling: W-R15 (controller, T3; from the T1 re-review of 265aa801). T3 also carries these:
- StarfallDirector sets `dreams_stop` and `lead_key`, beside `rework_reach`.
- warning_director.gd:569: on fold failure, K2 now re-latches every frame and W3 holds him at the wall. Cap the retry, for example one retry, then release him to his whisper goal as before. Add a fold-fail test.
- tests/test_warning_rework.gd:238: the K2 positive case must set "walls_stop": false and assert that the watchman is within KEY_WALK of key_door(), so it proves K2 and not the walls rule.
- tests/test_warning_rework.gd:294: the _omen guard test must also assert `not m.look_up` and `w.phase == Phase.STARE`. Today it passes with the guard removed.

Ruling: W-R16 (controller, T3; from the T2 review of f6c7e6e1, approved). T3 also carries these:
- Set `bell_breaks` on each star. Set `broken_said = true` on two of the three, so THE BELL IS BROKEN shows once. Aggregate `bell_why` over the stars: TOLLED first, then SOONER if any star reports it, else TIME.
- Gate the broken-bell banner in `step()` on the Herald Lantern kind, as `heralding()` is.
- Add an integration test: the bell breaks while the keeper is mid-climb. The carrier must turn to the Temple at BROKEN_PACE, with no toll.
- BROKEN_GAIN is test-only, and the Main Gate clears it by 1.0 s. If T3 moves a post, re-run `_broken_gain`.

- **W-Q7 (from T7).** The reported toll case (`gate.sh warning --case=toll --route=b --board`) wins 1/3. The Death policy waits for the toll (about 43 s), and by then all three watchmen have set off or are about to, so several Heralds run at once against one Death Mark per 20 s. The binding gate (W-R5) passes 6/6 at 3/3. Is a toll that lets three Heralds loose meant to be near-unwinnable? Or should a toll pause the later set-offs, or should the post watchmen forget once the bell has rung? Nothing was tuned. T8 re-records the starfall_toll rows as they are.

## Final review (opus): play-test questions
- **W-Q8.** Decree's margin: its third Breathing Is Prohibited lands at about 54.4 s against the 60 s set-off, so a human can be only about 5 s late in total. Is that fair, or should the Side Gate wait until 65-70 s?
- **W-Q9.** After a toll, the set-off countdowns run at x1.5 (mission seconds, W-R13). Does that read as a bug?
- **W-Q10.** With the step text fixed, does a Passage player find "set him down outside the walls" without help?
- **W-Q11.** Does a Ruin player reach for Ember at a post, and does the burning run that follows feel unfair?

- **W-Q12 (merge 7df96d66):** after the Veil landing, Blight on a watchman sends him home sick (StarfallDirector has no `quarry()`), not just slowed. Veil gate still 3/3. Ask the user at the play test: is "Blight = he goes home" an intended counter?
- **Merge note:** full suite part 6 dies after `test_legend` ("Unreferenced static string", no check failures) under load; every suite passes alone. land.sh on a quiet machine decides whether Develop-Main shares it.
