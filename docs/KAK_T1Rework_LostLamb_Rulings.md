# The Lost Lamb, Tier 1 board rework: rulings

Branch feat/t1-lamb (from the groundwork tip 0f78c252, with god/deathmark-adjust merged for T1-R13). Design: `.superpowers/sdd/tier1-rework/lost-lamb.md` Revision 1, approved together with T1-R1..T1-R13. The rulings below were made while building it. They are binding over the design text, and each gives its reason.

## Structure
- **L-R1. A board-only subclass.** `LambBoardDirector extends LostLambDirector` (src/game/mission/lamb_board_director.gd). `LambBoard.apply(m)` sets it as the board night's director. The only base edit is the defaulted hook `LostLambDirector._bolt_timed()` (true by default). The single-star Lost Lamb, The Prisoner and Exodus are unchanged, and the guard refs prove it.
- **L-R2. Board phases have their own names:** `hidden`, `hidden_safe`, `fleeing`, `pursued`, `guided`, `seized`. Their text lives only in `text/lamb_text.gd`, so the single-star keys `lost_lamb.running`, `.led` and `.caught` and its six steps never move.
- **L-R14. Board steps** are read through the Tribute branch's lookup `MissionSteps.night_steps()` / `board_steps()` (key `"lost_lamb.board"`). It is copied byte-identical into mission_steps.gd, so the batch merge sees one identical change.
- **L-R6. The scripted player keeps the single-star play.** Each `act_<type>` in `tools/dev/routes/god_t1/lamb.gd` dispatches to its board function only when the director is a LambBoardDirector.
- **L-R7. Board refs.** Each god's board play rows are `god_<type>_lamb_board_play_1..3`, and the doing-nothing rows are `god_ruin_lamb_board_none_1..3`, both in `tools/dev/refs/god_t1_lamb.tsv`.

## The night
- **L-R3. The Side Gate is Exodus's:** mouth (14.4, 9.0), way out (17.6, 9.0), with one warden. The West Gate keeps the Lamb's mouth, its exit and its two posts.
- **L-R4. Nothing to wait for on the board.** There is no 1:00 bolt, no watch change and no 2:30 searchers. The investigator replaces the searchers, and the stretch is 1.0.
- **L-R5. The investigator** is a soldier taken from near the Temple door. He seizes on sight like every watcher.
- **L-R8. The east patrol's beat** runs (13.5, -4.0) to (13.5, 7.0). The design's (13.5, 5) is not walkable, and its line never crossed the Side road.
- **L-R9. The outer West post** stands just outside the walls. A watcher is sent off (P4) only when he stands more than POST_STAY 3.0 from his own post.
- **L-R10. At 0:00** the wardens and the investigator are set down at their places, so both gates read WATCHED from the first frame. No patrolman is taken from within 6.5 of the fountain.
- **L-R11. The find** is counted to the investigator coming within BOLT_REACH, when the acolyte bolts. The search doors keep BOLT_REACH + 1 from the fountain.
- **L-R12. Phase priority:** seized, then pursued, then guided, then fleeing, then hidden or hidden_safe.
- **L-R13. A warden set down inside the walls** walks back to his post, and the banner HE WILL FIND HIS WAY BACK says so once.
- **L-R15. The pursuit is the threat.** The investigator walks at 1.5x the acolyte (T1-R9), and he can catch an acolyte who sets out early. A whisper that moves the acolyte less than 2.0 from the fountain does not start the pursuit. Hiding in a doorway for 2 s ends it.
- **L-R16. A banished captor lets go** when he is sent off the map, or set down more than 6.0 from the acolyte. This supersedes L2's interim note that banishing did not free him. A whisper on a held acolyte still says HE IS HELD - FREE HIM FIRST (L-R17-L2), so the seized hint names kill, hold and confuse.
- **L-R17. The Capital.** The board takes the Capital's Side Gate and second beat from its own table keyed by city id, with the values from Exodus's Capital override. `capital_missions/lost_lamb.gd` is not edited, because it also serves the single-star director.
- **L-R18. A sent-off investigator** is no pursuer for the hint, the count or the tag. Once he is gone, `hidden_safe` replaces "Found in N s".
- **L-R19. A watched way is no way out.** Arriving at, or being set down at, a way's out counts only while that way is CLEAR. At a watched way he is seized, and THE GATE IS WATCHED shows. This was the final review's blocker: Passage could win with one lift at 0:00.
- **L-R20. Stalls** (the design's named risk):
  - After STALL 4 s he re-plans: first the other gate, then a road clear of the sights, then a doorway. A stall episode starts again only after he moves 1.5.
  - The walk to a doorway may take its length at his pace plus 8 s.
  - A bolt that cannot move ends after 4 s.
  - With no doorway in reach, he backs off 3 from a soldier closing on him.
  - Indoors, he takes any clear way and stays no more than 20 s.

## The scripted player (gate)
- **L-R21. Order of work.** The investigator first, then the Side warden, then the east patrol. The patrol is worked within 8 u of where his road first meets its beat (B_BEAT_NEAR 4.6, B_LEAD 8.0). While no way is clear, kills land at least 6.8 from him, so they do not make him bolt.
- **L-R22. Death** uses the new Death Mark (2 s cooldown, 4.5 s to death, no leap at level 1).
- **L-R23. Decree** aims its seal plus breath with `GodT1.amber_aim()`. It skips a cell that would kill more than 1 bystander. If the crowd has not passed in 8 s, it accepts up to 3 more (4 in all).
- **L-R24. Decree opens the gate before the far patrols.** While no way is clear, a patrol that meets the start of his road (within 10 u) is sealed first, if it can be sealed then. The warden comes next, and the seal waits for him for up to 20 s. A crowd about the warden is scattered first with Breathing alone. Each bystander runs out of its circle well inside the 3 s choke, so none die (probed). The far patrols are sealed while he walks.
  - Reason: the final gate missed on Decree seed 1 (idle 46 > 45). The warden stood in a crowd of 5-9, so the seal went to the patrols and the way opened last, and his whole walk home counted as idle.
  - Sealing the east patrol once he walks is not possible: the amber's 15 s cell, radius 3, would lie on his road.

## Play-test round (the user's review, 2026-11-30)
- **L-R25. Night-to-night variety (T1-R14, with the user's start ask folded in).**
  - One stream, `NightVariety.of(crowd, "lost_lamb")`, makes three draws at setup in this order. It never moves the crowd's rng.
  - Where he hides (`STARTS`):
    - the north-east fountain (11.4, -10.0);
    - the north lane (9.0, -12.0);
    - the north-east corner (14.0, -12.0).
    - Each lies 23-30 u of road from the Side Gate and 8-18 u from the Temple. He is unseen at 0:00 with both gates WATCHED, and a road joins him to every way out and to the Temple. The first draft's second place, (5.75, -11.25), lay in a walled pocket with no road out: every god but Passage lost there, and the test now checks the road.
  - Where the investigator sets out (`INV_STARTS`):
    - the Temple's door (0.8, -5.0);
    - the market lane (3.75, -2.25);
    - the Temple's west side (-3.25, -6.25).
    - Each lies 5-23 u of road from every hiding place. He plans his three-doorway search from there.
  - The patrol beats (`BEAT_SETS`, three sets of south, market and east lines): every line walks 11 u or more clear of every hiding place, and an east line crosses the Side road.
  - Only Aldermere draws. A town with its own places (the Capital) keeps them. The single-star Lamb is untouched.
  - Text names the drawn places: the tour gives the hiding place and the investigator's start by name. Steps and hints use verbs only.
  - Proof:
    - `tests/test_lost_lamb_rework.gd` walks every choice with `NightVariety.fixed()`, plus a mixed layout and thirty seeds. It also checks that the crowd's rng is untouched.
    - A sweep ran every god and doing nothing on each layout [k,k,k], seeds 1-2.
    - The gate's seeds 1-3 give three layouts per god.
  - Dev runs pin a layout with `--lamb-variety=a,b,c` (default off). The earlier own-seed pick and `--lamb-start` are gone.
- **L-R26. Lifted out of the walls is out.** Set down outside the walls, away from every way's out, and unseen, he escapes, and the night is won at once. Only a lift puts him there.
  - A lift onto a WATCHED way's out still ends in the warden's hands (L-R19). The cast's why-not says THE GATE IS WATCHED.
- **L-R27. No lost-by-himself.** The user saw him "run so fast and get lost by himself". The cause: with both gates watched, a fright or the investigator within BOLT_REACH sent him running for a watched gate. He was seized there and marched off with no count on screen.
  - Now, with no way CLEAR, he runs to a doorway near him instead (banner HE RUNS TO HIDE, tag HIDES), and the investigator must find that door. With no doorway in reach he runs as before. A CLEAR way still gets his bolt.
  - Seized, he is marched back at his own pace: the seizer's pace is held to the acolyte's.
  - The count shows on the seizer's tag (TAKING HIM BACK - AT THE TEMPLE IN m:ss) and in the hint: "He is caught: at the Temple in {n} s. Kill, hold or confuse the soldier taking him (red)."
  - Doing nothing still loses: the investigator finds the door, seizes him and marches him back.
