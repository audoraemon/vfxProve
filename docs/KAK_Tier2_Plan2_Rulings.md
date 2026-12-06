# KAK Tier 2 plan 2 -- rulings (Feud, Mask, Usurper, Trial, board switch)

Collected from the subagent-driven run of docs/superpowers/plans/2026-12-03-kak-tier2-plan2.md (spec docs/superpowers/specs/2026-12-01-kak-tier2-missions-design.md). Landed feat/staging 649d6175, 2026-12-06. Each line: what was decided -- why -- what it costs if wrong. Rulings made without asking the user are marked in the final report: R23, R24, R27, R28, R29, R30, R31.

## Controller rulings (R1-R31)


Source of every finding below: preflight.md (same folder). Each ruling binds over the plan text.

- Ruling R1: B1, B3 and S1-S25 are adopted with the rulings written in preflight.md. Why: each one was checked against the code. Cost if wrong: rework in the task that owns it.
- Ruling R2: Tasks 1A-1D also do S2, S4, S5, S6, S8, S9 (its test) and S24 (see preflight.md section 5). Why: this keeps Tasks 2-5 file-disjoint. Cost if wrong: a merge conflict between the mission worktrees.
- Ruling R3 (the user, 2026-12-04, B2): freeing Oren from a "same hand twice" accusation needs an act of a third kind, one that took neither rival. Other accusations clear as the spec says. Task 4 (4A and 4D) builds it.
- Ruling R4 (the user, 2026-12-04, B4): The Mask takes all three parts of the proposed fix:
  (a) the spec's warden shield: a single-target kill or hold fails while a warden is within 1.0;
  (b) at 3:00 every suspect walks out, the innocents toward the Temple too, so leaving gives nothing away;
  (c) the one-power bot also aims at the departing Eyes.
  Task 3 (3A, 3B and 3D) builds it.
- Ruling R5 (the user, 2026-12-03): The Mask gives each group one aloof innocent and has no Watch tell. Tier 2 gives 4 board slots (6B; S23). The median is never judged.
- Ruling R6: The Mask's and The Usurper's gates (3D, 4D) are no longer blocked. R3 and R4 settle them.
- Ruling R7 (1A review I1, I2): these are consumer notes, not 1A fixes. Briefs 2B, 4B and 5B must:
  - connect both `event_logged` and `building_event_logged`;
  - read `structure_cause` and `cause_of` at step time, never `e.subjects` inside a signal handler (subjects fill up to SUBJECT_WINDOW 3.0 s after the event).
  Cost if wrong: a mission misses quiet-cast subjects and building causes.
- Ruling R9: The Mask is day-only as the plan says (MaskDirector.DAY_ONLY = true, Task 3). Task 1B set only The Feud's. Cost if wrong: The Mask gates by night too.
- Ruling R10: each mission's gate scenario state() must print 'casts=' like Omens' does (2D-5D). Otherwise its one-power runs count zero casts and prove nothing. Cost if wrong: the one-power gate passes vacuously.
- Ruling R18 (the user, 2026-12-04): The Usurper — a rival's fall caused by the town's panic counts as the kind of the cast that started that panic. So a Tornado's panic death is "same hand" with the Tornado's sky.
- Ruling R19 (the user, 2026-12-04): The Mask — a suspect not yet unmasked shrugs off a single-target kill or hold, as if a warden stood beside him (every suspect, so it reveals nothing). Only an unmasked Eye can be killed or held. Guessing never pays.
- Ruling R20 (the user, 2026-12-04): The Mask — each group gets a second bystander about 3 away (outside Skylift's reach, inside sight). Skylifting him is Passage's wonder test. Only The Mask changes; no power changes.
- Ruling R21 (the user, 2026-12-04): The Mask — being walled in by No Leaving counts as a fear test (kind WALL); Breath on the bystander gives the wonder body (DEATH). Decree tests a group in two casts.
- Ruling R22 (controller): The Mask — a suspect who flees past the town walls is not harmed; places and home runs keep suspects inside the walls. Why: 3D found a home run from the east-edge place (12, 8) warns the Eyes on its own. Cost if wrong: none (unforced warnings are a bug).
- Ruling R23 (controller, extends the user's R18): The Usurper — any rival's fall that no sign names takes the kind of the newest sign within 60 s (panic, Madness frenzy, any later indirect chain). Why: 4D found a one-power Madness win (dominion:2 madness seed 1, 140 s): a frenzy death read `unknown`, so no_alibi accused Oren and a second Madness freed him. R18's spirit is "a death your cast caused carries your cast's kind"; widening it closes the whole class, not one chain at a time. Cost if wrong: a fall the god did not cause blocks that kind for the night (harsher, never an easy win); undo = narrow to panic+frenzy.
- Ruling R24 (controller): The Trial — the carpenters gate the platform, as spec 5.5 says ("Dominion: Discord the carpenters until it is too late (place)"; Manipulation = "confuse the carpenters"). Build progress (and the one rebuild) advances only while at least one carpenter is at work in the square; a carpenter who is discorded, maddened, held, walled in, fled or dead stops working. If the finish slips past 3:30 the place is durably broken, credited to the sign kind that stopped the last working carpenter. Why: 5D found the 5B director ignores the carpenters, so Death, Decree and Dominion fill ~60 s with casts that change nothing (mission lesson "no waiting") and the spec's Dominion place route does not exist. Cost if wrong: a new place route per god; the one-power gate must stay 24/24 (a single kind still cannot break two categories).
- Ruling R25 (controller, extends the user's R19): The Mask — a suspect not yet unmasked shrugs off every death and hold the god deals (area deaths included: fire, plague, hounds; lifts, burning), not only single-target ones. Why: if area deaths went through, one wide strike over a group stops its Eye on a guess, which is the one-power win R19 closes. Cost: "AN INNOCENT" can no longer fire in Tier 1-2 play, so a wrong guess costs nothing but the cast; escorted runs start only when an Eye is stopped in sight of the other Eye's group. Flag to the user at the end.
- Ruling R26 (controller, from the Wish Rework session 2026-12-05): Task 6B's "meetable" check must not use WishDef.needs or WishBook.grantable()'s needs test (both go away in the Wish Rework). If 6B lands first: base "meetable" on the clashes/MISSION_TAGS and choose() targets. If the Wish Rework groundwork is on feat/staging first: build on it (draw filters on WishDef.routes = a proven route among the night's powers; brother/family_out = "out of the town alive", neighbours/priest = "sees a wonder"). MISSION_TAGS and test_tier2_wishes.gd keep their names. Carry into the 6B dispatch.
- Ruling R27 (controller, final review I2): The Mask's test counts only when EVERY living member of the group saw it (not 2 of 3); a test some member missed does not count and does not use up that sign kind for the group, and why_not says the group did not all see it. Why: with 2-of-3 a single missed test made the Eye unprovable for Veil/Decree/Dominion (one kind per test each at Tier 2) and, under R19/R25, unstoppable: a silent dead end against "no luck, no hidden losses". This keeps M2 (a group reacts once to each kind) and R12. Cost if wrong: the Mask's gate and 21 rows re-run again; the user may prefer per-suspect used kinds (review option b).
- Ruling R30 (controller, re-review out-of-scope note 2026-12-05): under R27 a group member who is `inside` (an innocent who reached the Temple after LEAVE_AT, or any indoor member) is left out of the group's "living" count in MaskLedger.test() and MaskDirector.why_not(), exactly like a dead one. Why: innocents walk into the Temple after LEAVE_AT and stay alive, so "every living member saw it" could never pass again and an Eye held at a No Leaving door could never be unmasked (a hidden dead end; design lesson "no hidden losses"). Cost if wrong: a late test seen by the Eye alone counts; elimination already tells him apart then (the innocents went in), so nothing is given away.
- Ruling R31 (controller, R30 re-review 2026-12-05): the Mask gate bot (tools/dev/routes/god_t2/mask.gd:331, :347) still never tests a group with one outdoor member; left as is. Why: it is the scripted gate policy, not the game; the game now accepts that test (R30, pinned in test_mask_rules), and every god wins the Mask gate before LEAVE_AT (6/6, layouts 0-3), so the late single-member case never comes up for the bot. The why_not side of R30 is pinned by reading only (parity with the ledger). Cost if wrong: a future gate change that relies on late tests would need the bot path added (one guard + need = outdoor count).

## Pre-flight rulings (S1-S25)

- Ruling: a PLAGUE event seen by the group is a fear test too. Pestilence also becomes one.
  - Trial: two categories broken durably by SKY reach 2/2 and win, which breaks Ruling T1.
- Ruling: `stars_stopped()` returns `stars_total()` only when `ledger.won(...)` is true. Otherwise it returns at most `total - 1`.
- Ruling: Tasks 1 and 6 run in `vfxProve-tier2`. 6B step 6 points the launchers there.
- Ruling:
- Ruling: the god gate's six routes replace route B for the new Tier 2 ids.
- Ruling: in 1C, god_gate.sh picks `--tier=2` when `--only` names a `god_t2.gd` scenario. kak-tools stays untouched, and 1C's test pins it.
- Ruling: 1C drops gravecall from `NEEDS_DEAD`, and `extras_for` gives it `{"to": target.at}` from a mark point off the target.
- Ruling: 1C adds an optional `mode` key to the target dict. `extras_for` reads `target.get("mode", "stone")`.
- Ruling: 2B judges blame for each victim. It takes the nearest living member of each side to that victim, read from the live faction lists and limited to the event's witnesses (read-only). `factions` stays as the read at the event's point.
- Ruling: 1A also listens to `structure_hit(s, amount, kind)`, credited the same way as `structure_destroyed`, so the post joins that event's `structures`. Otherwise 2B's post route reads only destroyed posts, and the plan:466 test changes to match.
- Ruling:
- Ruling: the kind of an attack or frenzy comes from the person's own status first:
- Ruling: count a zombie's or hound's bite or kill as blamed harm (UNDERWORLD) when the other side stands nearest, as in S7. Drop "raised dead of side B" from attack.
- Ruling: do not guard "concord".
- Ruling: pass `[oren]` as `exclude`. Test: "3 people plus Oren: no alibi".
- Ruling: leave `quarry()` false for the rivals, and read Unfit from `send_home_sick`. Blight must click on Brask himself; blighting his house sickens only someone within 0.5. Rename the test to `"Blight Brask: ill, home, unfit (plague)"`.
- Ruling: Oren's beats keep at least 7.0 from Vey and Brask, and from the yard's centre while Brask drills. 4B's test pins 7.0.
- Ruling: at each 6 s showing his 3 men stand in the doorway yard with him, within 2.0, so night quiet sight (2.25) reaches.
- Ruling: unmasked means uncleared, and having seen both a fear test and a wonder test of different kinds and reacted like an Eye to each. 3A adds the test `"a suspect who missed the fear test is not unmasked"`.
- Ruling: harm is death, a wound, a burn, sickness or a lift. A lure, sleep, whisper, fright or test reaction is not harm.
- Ruling: an event that qualifies as a wonder (a body, FIRE, WONDER or goods) is a wonder test. Otherwise it is a fear test, if it qualifies.
- Ruling: each place gets one fixed non-suspect (untagged: a vendor or bystander) standing 1.0-1.3 from two members of its group. 3B's fairness test pins it for every place.
- Ruling: a person is removed when dead, lifted, out of a gate, or seized to the cells. A hold breaks the category only while it holds, and makes it durable only when `eta` (his return to the square) is after 210 s.
- Ruling: Death is exempt from "early only". Its policy times the Accuser kill near 80 s and the deputy's on arrival, then breaks the crowd from 120 s (Gravecall twice, or Raise on the bodies), keeping idle at 45 s or less.
- Ruling: 6B sets `SLOTS[1] = 4` and updates `test_tiers` and `test_tier2_board`.
- Ruling: 1B passes `_def` at `mission.gd:1304` too. `game.gd:3819` may stay as it is.
- Ruling:
## 5. Rulings recorded (bind over the plan text)

## Rulings recorded during the run

- Ruling R8: a fight that a power sets (Hatred, Verdict's judges, Saint's guards, Voice JUDGE, a turned soldier) is not a taking, so those people are never quiet-cast subjects. Why: they keep acting and are not held. Cost if wrong: The Feud or The Usurper misattributes a set fight (re-map in 2B/4B).
- Ruling R11: Tasks 2-5 run as four parallel tracks (worktrees vfxProve-t2-{feud,mask,usurper,trial}, branches feat/tier2-*, off 12dfb1c8); within a track A->B->C->D in order; A, B, D get a sonnet task review, C (words) none (milestone review covers it). Why: plan's S10 file-disjoint design. Cost if wrong: a merge conflict at Task 6 in mission_needs.gd rows.
- Ruling R12: an Eye is unmasked only after it reacted in both a fear test and a wonder test, even when elimination leaves it the last candidate. Why: the spec's reveal is by tells the player saw, never by deduction the town cannot see; it keeps the two-kinds rule. Cost if wrong: one extra test needed in a corner case (3D bot must test the last candidate).
- Ruling R13: 4B concern 1 (alibi nearly free; all OREN_BEATS on the north wall) is not tuned now. 4D's gate decides: if doing nothing or the bots dodge no_alibi too easily, first make the policy act as a player, then count only non-soldier witnesses for the alibi. Why: no gate evidence yet. Cost if wrong: one more 4D round.
- Ruling R14: The Feud keeps 3 LAYOUTS (Aldermere streets fit only four loops), the single-file column and watch_sight 5.0 on patrol men only. Why: street geometry; per-person field, no global change. Cost if wrong: less night variety than other missions (user may ask for more beats in the Capital).
- Ruling R15: C tasks (words) go to the same track's B implementer (resumed): it wrote the placeholder strings and knows the director. Why: cheaper, no review per R11. Cost if wrong: none beyond style drift (milestone review reads words).
- Task 5B review: spec ❌ narrow (3.2.3 spacing only at setup); I1 Hesta 1.58 from Accuser (night Doom 1.6), 1.0 from carpenter B, 0.9 from platform; tests weakened to 1.0; 7 minors (minor 3 taken in fix). Ruling R16: 3.2.3 (key pieces >=2.4 apart) binds every phase of the trial. Fix round 1 sent to a8aa18228bbdbbea9
- Task 4D agent: aeb8645ae4c382006. Ruling R17: per-track D tasks skip ci.sh (step 6); one GitHub full check on the merged branch in 6B. Why: four tracks x ci.sh = hours of shared GitHub/heavy seat. Cost if wrong: a cross-suite break found only at 6B.
- Ruling R18 (the user, 2026-12-04): The Usurper — a rival's fall caused by the town's panic counts as the kind of the cast that started the panic. 4D resumed (aeb8645ae4c382006) to build it and finish.
- Ruling R23 (controller): any unnamed rival fall takes the newest sign's kind within 60 s. 4D resumed (aeb8645ae4c382006) to build it and finish.
- Task 5D: bf4de853 DONE_WITH_CONCERNS — all 6 gods 3/3 on layouts 0-5 day+night, idle ≤40 s, one-power 24/24 lost, 21 refs rows (4-row recheck ok), launcher; director fixes (unnamed loss waits 10 s, crowd cause 14 s back, public reads) + witness_log skips freed witnesses (shared file: merge watch in 6B). Concern: carpenters don't gate the platform -> Ruling R24. Review: sonnet on review-5D-89cb1bf8..bf4de853.diff; fix round 1 = review findings + R24.
- Task 3D redesign (opus): a8f416b0 (5791237b..a8f416b0) DONE — gate 6/6 default + layouts 0,3,4,5; one-power 24/24; 21 refs rows bad=0; launcher windowed; Records done by agent. Area-death shrug -> Ruling R25. witness_log _take_subjects skip freed = same change as Trial (merge once). Review: sonnet on review-3D-3a6d25d2..a8f416b0.diff
- Task 6A review: spec ✅ quality approved; 0 C/0 I/4 minor. ⚠️ refs 100 rows verified by controller: regex hits references.tsv (20) + capital_*.tsv + routes_t2.tsv rows. ⚠️ out-of-list card text: Ruling: card brief edits in feud/mask/three_omens ratified (needed for 7-line cap) -- text only -- reword costs nothing; Mask line "Find them before the Temple." reworded in 6B with stale comments (minor 1-2).
- Final review: ready after fixes; I1 (staging moved to afa64a16 WR-0..4; merge + widen stage.sh lists + one-power on merged tree), I2 Mask dead end -> Ruling R27 (all living members must see a test). Fix wave: I2, M1, M2, M4 (brief fix-wave-brief.md). I1 after staging WR-4 parse fix.
- Ruling R28: accept the Capital Tier 2 fallback (old five as stand-ins) -- the Capital is dev-only (DEV tab) and real hosting needs TOWN_VARS in five directors + Capital overrides + gates: a follow-up plan. Cost if wrong: Capital T2 nights show retired missions until that plan.
- Ruling R29: accept that a save holding only old Tier 2 clears shows Omen 0/3 (tiers it opened stay open). Why: 6A's live-board counting; the old five are retired; dev build, the user is the only player. Cost if wrong: a small save migration (count retired clears toward Omen) -- flag to the user.
Final fix wave: 574dcd64 + 2d2d89fd; re-review clean (fix-wave-rereview.md), 3 Minor nits in god_t2/mask.gd + mask_ledger.gd; out-of-scope "inside" note -> Ruling R30, sent back to the fix-wave implementer.
Fix wave round 2 (R30 + nits): 7f918661; re-review 2 (fix-wave-rereview2.md): R30 + 3 nits ADDRESSED; bot single-outdoor-member path -> Ruling R31 (parked); `short` memo write-only + no why_not inside test: Minor, parked. Final review: complete.
