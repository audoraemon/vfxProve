# Tier 2 plan 1 (groundwork + The Three Omens) -- controller rulings

Collected 2026-12-03 from the SDD ledger. Pre-flight findings (B1-B6, S1-S25, F1-F9) are in 2026-12-03-tier2-omens-preflight.md.


## Pre-flight (2026-12-01)
Every ruling in preflight.md §3 (B1-B6, S1-S25, F1-F9) is ADOPTED as written and binds over the plan text.
Read preflight.md §3 lines naming your task (T1..T8). Where a ruling and the plan disagree, the ruling wins.
S24 (Doom vs NIGHT death sight) is deferred: no change in plan 1; open question for the user before plan 2.
## Task 2 (implementer questions)
- Ruling: quiet-cast events count their own subjects (asleep, lured) as witnesses; deaths and loud casts keep the strict filter — B2 "its subjects are the audience"; strict filter makes WONDER unwinnable — cost if wrong: TRANCE/WONDER slightly easy, gate measures it.
- Ruling: tier2_kit.cast calls crowd.on_cast for every power, quiet too — matches Targeting in the real game (beats B4's wording) — cost: none.
- Ruling: event time may read one step (0.05 s) early — log keeps its own clock — cost: none.
## Task 5 (implementer concerns)
- Ruling: WitnessLog judges a Silent Doom death's witnesses without the doom's own dusk (Dusk.patch_at, like Crowd._doom_witness) — matches the user's 2026-12-01 ruling landed in kak-sight-calm — cost: none.
- Ruling: priests are fearless and a free priest keeps his crowd (within 6.0) from panicking — spec "calming radius" — cost: Chaos route harder; Task 8 gate measures.
- Ruling: a held-kind sign pending under a free priest shows no explaining plate; its cue is the cast-time why_not banner (Task 6) — cost: an interrupted held sign becomes an opener silently; user play test judges.
- Doom on a member kills his group of 3 (~2 others see it): left to the Task 8 gate.

## Ledger rulings (in order)
- Ruling: adopt every preflight ruling as written — each sides with the spec or the real code — cost if wrong: rework in the owning task.
- Task 3: implementer DONE_WITH_CONCERNS 4c25deae; refs run queued (scratchpad/refs3.txt). Ruling: review now, refs result checked before Task 3 marked complete — omen kind unused by any existing mission — cost: a late fix round.
- Task 4: implementer DONE_WITH_CONCERNS 6453ec65 (suite owed: heavy lock held by Tier 1 landing). Ruling: review now; the full suite runs once for Tasks 3-5 together when the lock frees — new pure file + run_all line only — cost: a late fix round.
- Ruling: explained() keeps the earlier opener (reviewer right; spec §5.1 "explains each sign on its own") — cost if wrong: pairs slightly easier.
- Ruling: the 30.0 s pair window is inclusive — "within 30 s" — cost: none.
- Ruling: test_board_test_mode 'rite last on DEV tab' becomes 'rite last before the TIER2_NEW tail' — allowed B5 edit — cost: none. Task 5 fix round 1 sent. Task 5 minors (7) in task-5-review.md -> final review.
- Task 6: implementer DONE 945dacc8 (suite owed). Ruling: why_not follows the ledger (peek) — a held natural kind with no opener shows "ONCE IS WEATHER" since it still opens; S9's wording superseded — cost: none, banner matches what happens.
- Ruling: one-power gate needs >=1 successful cast per play run except NEEDS_DEAD {raise, gravecall} (marked uncastable_alone) — B6 forbids vacuous losses; a corpse-only power cannot act without another power — cost: if the user wants those proven too, a scripted death source is needed. Task 7 fix round 1 sent.
- Ruling: Task 8's median miss is parked, not tuned -- the miss is structural (no clock before the 240 s sermon, the start gauge pays a whole route), so fixing it is mission design (chain pacing / low start gauge / longer sign build / lower bar), which the spec does not settle -- cost if wrong: one pacing task after the user's play test.
- Ruling: the user gets the pacing question with S24 at the end of the plan; the play test build ships with the fast pace so the user feels it.
- Task 8: review spec FAIL (1 Important: launcher lacks `--` before --play; game reads get_cmdline_user_args), 5 Minor. Ruling: S21's launcher line was wrong; add `--` -- cost: none. Fix round 1/5 sent to the implementer. Tier 1 launchers (other session) share the defect: tell the user, don't edit.
- Ruling: deferred minors triaged per final-review.md -- plan 2: T5 M1, M6, T8 M3, M5; higher tiers: T5 M2; play-test watch: T5 M3; drop: T5 M5; cosmetic: T5 M7, other T6 minors; after formal gate: T8 M2 (Decree bond stall) -- cost if wrong: a small fix in plan 2.
- Final re-review: I1, I2, tab fixed; new Important -- _in_sight casts a freed member before _alive(). Ruling: fix it now despite the one-wave rule -- it is a play-test error the fix wave itself introduced, a few lines -- cost if wrong: one extra small commit. Sent to the fixer.

## The user's decisions after the play test (2026-12-03)

- Pace: the fast pace is fine. The Tier 2 god gate no longer judges the 180-240 s median (tools/dev/god_gate.sh); it is printed only.
  This binds the four plan 2 missions too.
- S24 (night Doom): The Three Omens always plays by day (MissionBook.DAY_ONLY, read by GodNight.look_for).
- Land The Three Omens on feat/staging now; plan 2 builds on staging.
