# KAK Tier 2 Review Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Apply the user's play-test decisions of 2026-12-07 to The Mask (walking groups, no mask shield, wrong-kill costs), The Usurper (sworn men, supporters, the 4:00 council vote) and The Trial (new platform art), plus one shared rule for every mission: anyone a director holds inside a building dies when it collapses.

**Architecture:** The collapse rule lives once in `MissionDirector` (a held-in map, a `structure_destroyed` listener unhooked from `Rules.teardown()`, a base `inside_tags()` read the HUD appends). Each mission keeps its ledger/director split: rules that judge go in the pure ledgers (`MaskLedger`, `UsurperLedger`), the world side in the directors; the gate policies in `tools/dev/routes/god_t2/` play the new rules as a player would.

**Tech Stack:** Godot 4.7.2 GDScript; suites via `res://tests/run_part.gd -- --only=<suite>`; gates via `tools/dev/god_gate.sh`; refs via `tools/dev/refs_check.sh` / `refs_record.sh`; `kak-tools/heavy.sh`, `ci.sh`, `stage.sh`.

**Spec:** docs/superpowers/specs/2026-12-07-kak-tier2-review-design.md (sections 0-6 binding; section 7's open questions are built with the spec's picks/defaults until the user answers).

## Global Constraints

- Work in `C:/BURIN_NITRO/Godot/GIT/vfxProve-t2review` (branch `feat/tier2-review`). Another agent edits art files here (`assets/pixellab/buildings/`, `concepts/GPT/`, `src/game/town/building_types.gd`, `src/game/town/cities/capital_plots.gd`, `tools/dev/ref_convert/`): never stage them; `git add` by name only.
- Commands (from the worktree root): `G=/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`; `H=/c/BURIN_NITRO/Godot/GIT/kak-tools`.
  - One suite: `$G --headless --path . --script res://tests/run_part.gd -- --only=<suite>` -> `failures=0`.
  - After a new `class_name`: `$G --headless --path . --import`.
  - Heavy (gates, refs > 4 rows): `bash $H/heavy.sh [--slots=N] "t2review: <what>" -- <cmd>`.
  - Full suite + all refs: only `bash $H/ci.sh --seat=t2review --wait`. Never `run_suite_parallel.sh` or a full `refs_check.sh` locally.
  - FLOW: alone, plugged in, quiet: `bash $H/heavy.sh "t2review: FLOW" -- "$G" --path . --audio-driver Dummy --scene res://scenes/game.tscn -- --flow-test` -> `FLOW result ... failures=0`.
- Collapse: every held person dies (`&"collapse"`), no TRAPPED_SHARE roll, no flush on a hit or fire; riders (`within == null`) never.
- Mask numbers: LOOP_STOPS 3 per place; legs 3.0-4.5 u; stops of different places >= 6.0 apart; CHAT_SECONDS 15; LEG_SECONDS 5; BACK_MAX 8; RING 0.95, FAR 3.75 per stop; stall 0.9 x 0.7 at 1.1 behind the stop centre, role `&"mask_stall"`; LEAVE_AT 180 (fixed start), LEAVE_STEP 60, LEAVE_WARN 10; ARRIVE_GAP 6; kept: WALK_SECONDS 40, MIN_RUN 35, RUN_PACE 0.625, ESCORT 2, ESCORT_PACE 1.5, CLOSE 0.4, APART 2.4, SHIELD_R 1.0, FEAR_RUN 4; WARN_NEEDS_SIGHT = false (open question 1).
- Usurper numbers: SWORN 2 per rival, 1.7-2.2 from the rival, >= 3.3 apart, >= 1.7 from his men/stands/loop points, inside 2.25 of him; COUNCILLORS 6 (2 undecided, 2 guests, 2 outspoken); SUPPORT_NEED 3; undecided's stranger 2.0 away; GUEST_OFF 2.6, GUEST_TURN 4.0; ARREST_AT [60, 120], ARREST_SECONDS 45; CALL_AT 210, VOTE_AT 240, VOTE_HOLD 10, COUNCIL_R 1.5, supporters within 3.0 of Oren; COUNCIL_WAIT >= 5.0 from the yard, Vey's beat and the door, <= 8 s walk from the door; kept: OREN_APART 5.0, ALIBI_SEEN 4, ALIBI_FAR 6.0, MARCH_SECONDS 45, DISGRACE_SEEN 3, DOOR_EVERY 30, DOOR_SHOW 6.
- Trial: platform kind MARKET_STALL, role `&"platform"`, PLATFORM_SIZE 1.0 x 0.7, PLATFORM_H 10 unchanged; art via `art_tag = &"gpt_trial_platform"`.
- Words: verbs only (MissionVerbs; no power name or key in hints, steps, why-nots, banners or the info book). Info book: card text <= 120, title <= 24, purpose <= 200, 3-6 cards.
- Gates per mission: `god_gate.sh --only=<m>` `pass=6/6 none_lost=1/1 PASS`; every `--layout=<i>`; Usurper and Trial also `--look=night`; `--one-power` `one_power_lost=24/24 PASS`. A one-power win **stops the task**: report to the user, never ship with a note.
- Refs re-recorded only for the rows the task changes on purpose, reason in the commit: "t2review: the rules changed on purpose (decisions 2026-12-07)". Any other moved row is a bug until explained.
- Launchers in `C:/Users/dorae/OneDrive/Desktop/KAK Test Builds/` (bare `--` before game args): `@echo off` / `start "" "C:\BURIN_NITRO\Godot\Godot_v4.7.2-stable_win64.exe" --path "C:\BURIN_NITRO\Godot\GIT\vfxProve-t2review" -- --play=<id>`. Scripted windowed runs use `user://test_*` saves only.
- Rulings go in `docs/KAK_Tier2_Review_Rulings.md` (new, one line each: what -- why -- cost if wrong; numbered V1, V2, ...).
- Commit trailer: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **Collapse double handling.** A building destroyed while its director's own destroyed-handling also runs (Crown's Bread, Armoury, Heart of Faith, Lost Lamb, Assassinate family): no double kill, no kill of someone already brought out, no person left `inside` and invisible after the building is gone; `_unhook_collapse()` leaves no connection after teardown or restart.
2. **Nothing reveals an Eye early.** `HE MAY BE INNOCENT - THE EYES WOULD RUN` is identical for every masked suspect; tags, info spots and the walking loops (formation, pace, reaction regroup) never differ between an Eye and an innocent; the ward shows only on a running Eye.
3. **One strike never holds both Eyes.** On loops, the walk-out (ARRIVE_GAP) and the runs the two Eyes stay >= APART; a masked Eye stopped always warns the other; a warded kind does nothing to a runner (death spared, hold shaken off, lift undone) -- including deaths no cast claims (fire, plague, hounds) of a warded kind.
4. **Usurper ledger order.** A fall seen by a sworn man never reaches `UsurperLedger.fall` (no accusation, no kind, no natural excuse used); the replacement's fall is judged with the full rules; the vote is judged once at VOTE_AT; an early vote that fails never loses; Oren never stands within OREN_APART of a rival in command on his way to the council.
5. **Every new loss warned.** Hesta in a falling Watch House (building tag + why-not), too few councillors (DO NOT KILL tags at three free), the failed vote (countdown + strip row from 0:00); the Trial platform keeps MARKET_STALL gameplay (Skylift takes it, it burns and rots, health 25).

---

### Task A: The shared collapse fix

**Files:**
- Modify: `src/game/mission/mission_director.gd` (`_take_inside`, `_bring_out`, `_held`, `_collapsed`, listener, `_unhook_collapse`, `held_in`, `collapsed_in`, `loses_on_death`, `inside_tags`, `collapse_why`)
- Modify: `src/game/rules.gd` (`teardown()`: `director._unhook_collapse()` before `director.teardown()`), `src/game/mission.gd` (the same before both `_director.teardown()` calls, 486 and 917), `src/game/ui/hud.gd` (append `director.inside_tags()` after hud.gd:861)
- Modify callers: `trial_director.gd` (`_setup_hesta`: Hesta and escorts `within` the barracks structure; `loses_on_death` = Hesta; `why_not` adds `collapse_why`; the Magistrate's slot kind reads `collapsed_in`), `mask_director.gd` (`_walk_out`: innocents `within` the Temple structure), `usurper_director.gd` (646, 678: `within` the barracks structure; a fall's kind reads `collapsed_in`); every other `_take_inside` site only if the audit says its person's death loses (`loses_on_death` override)
- Test: `tests/test_director_helpers.gd` (`_collapse(t)`), `tests/test_trial.gd`, `tests/test_mask.gd`, `tests/test_usurper.gd`

**Interfaces:**
- Produces: `MissionDirector._take_inside(p: Person, s: Structure, within: Structure = null) -> void`; `held_in(p: Person) -> Structure`; `collapsed_in(p: Variant) -> Structure` (by instance id, works on a freed body); `loses_on_death(p: Person) -> bool` (virtual, default false); `inside_tags() -> Array[MapTag]` (read; red place tag "`<NAME>` INSIDE - DO NOT DESTROY"); `collapse_why(key: String, at: Vector2) -> String` ("SOMEONE YOU NEED IS INSIDE" or ""); `_unhook_collapse() -> void`.
- Consumes: `EnvironmentField.structure_destroyed(s, kind)`, `EnemyField.kill(p, &"collapse", s.center())`, `WitnessLog.structure_cause(s)`.

- [ ] Step 1: **Audit** every `_take_inside` / `_ride_in` site (`grep -n "_take_inside(\|_ride_in(" src/game/mission/*.gd`, about 40 call sites): for each, the building (or none), the director's own destroyed handling, and whether the held person's death loses. Write the table into `docs/KAK_Tier2_Review_Rulings.md` (Ruling V1). A site whose design depended on surviving a collapse: list it in the report to the controller (the user's rule still applies).
- [ ] Step 2: failing tests in `test_director_helpers._collapse`: "a man taken inside a house dies when it falls (kind collapse)"; "every held man dies: no trapped share, no rescue"; "a rider held in nothing is untouched"; "within: hidden at a point, held in the barracks, dies with the barracks"; "brought out before the fall, he lives"; "a hit under half health or a fire does not throw a held man out"; "collapsed_in names the building, and structure_cause gives the felling act's kind"; "inside_tags: a building holding a loses_on_death man is tagged; untagged once he leaves"; "teardown: no connection left on structure_destroyed". Run `--only=test_director_helpers`: failures.
- [ ] Step 3: implement; convert the Trial, Mask and Usurper calls; add the audit's `loses_on_death` overrides.
- [ ] Step 4: mission tests: test_trial "the Hall's fall kills the Magistrate: people broken, kind of the act that felled it"; "the Watch House's fall kills Hesta: lost 'hesta'; the house carried Hesta's tag before"; "a cast that would fell the Watch House says SOMEONE YOU NEED IS INSIDE"; "the Hall stands >= 8 from the Watch House on every layout"; test_mask "a Temple fall kills the innocents inside"; test_usurper "Vey shut in the Watch House dies with it, a death of the felling kind". Run each suite plus `test_shelter`, `test_witness_log`, `test_info_panel`, `test_mission_info`: failures=0.
- [ ] Step 5: commit `feat: anyone a director holds inside dies when the building falls (t2review A)`; then `bash $H/ci.sh --seat=t2review --wait`. Every MISMATCH/FLIP row: open its run log, confirm a held person's `collapse` death; list row, mission and cause in Ruling V2; re-record those rows only (`bash tools/dev/refs_record.sh <log> --checksums --only='<row regex>'`), commit with the reason "t2review A: collapse kills the held (decision 2026-12-07)". Rows likely to move: references.tsv, capital_*.tsv, routes_t1-t5.tsv and god_t1_*.tsv rows of armoury, bishop, expel, informer, tax, bread, exodus, face_halcyon, hide_faithful, heart, hunt, lamb, eye, ringers, witness; god_t2 rows of mask, usurper, trial (these three are re-recorded in B/C/D anyway). An unexplained move is a bug: fix, do not record.

### Task B: The Mask

**Files:**
- Modify: `src/game/mission/mask_director.gd`, `src/game/mission/mask_ledger.gd` (unmasked/masked reads kept; a ward record if the ledger owns it), `tools/dev/routes/god_t2/mask.gd`
- Create: `src/game/mission/sign_tests.gd` (class_name SignTests: the static wonder/fear classifier moved out of `MaskDirector.test_of`, shared with the Usurper's councillors)
- Test: `tests/test_mask.gd`, `tests/test_mask_rules.gd`

**Interfaces:**
- Produces: `SignTests.test_of(e: Dictionary, rules: Rules) -> StringName` (`&"wonder"`, `&"fear"` or `&""`; MaskDirector delegates, behaviour unchanged, R20/R21 included); `MaskDirector.LOOP_STOPS: Array` (6 x 3 Vector2), `LOOP_FACES`, `LOOP_PLANS` (6 x [start, dir]); `stop_of(g) -> int`, `stops_of(g) -> Array[Vector2]`, `stall_of(g, k) -> Structure`, `keeper_of(g, k) -> Person`, `onlooker_of(g, k) -> Person`; `innocents_killed() -> int`; `leave_at() -> float`; `warded(eye) -> Array[StringName]`.
- Removes: R19/R25 (`_shield`'s masked branch, `_shrug`, `keeps_alive`, MASK_BANNER). Keeps R4a, R5, R12, R20-R22, R27, R30.

- [ ] Step 1 (B1, rules): failing tests in `test_mask_rules`: "a masked suspect can be killed (no shrug)"; "an innocent's death warns both Eyes once, banner AN INNOCENT"; "each innocent killed moves LEAVE_AT 60 s sooner, never sooner than now + 10"; "a wound, a burn, sickness or a hold on an innocent costs nothing"; "an innocent lifted out of the walls counts as killed"; "a masked Eye stopped warns the other, seen or not"; "an unmasked Eye stopped unseen warns no one"; "a warned Eye is warded against the warning kind: death spared, hold shaken, lift undone, and a death no cast claims of that kind too"; "a warded runner falls to another kind through his escort"; "why_not HE MAY BE INNOCENT is the same for an Eye and an innocent"; "WARN_NEEDS_SIGHT=true: an unseen innocent's death costs only the minute". Implement. Suite failures=0. Commit `feat: the Mask -- no mask shield, wrong-kill costs, the ward (t2review B1)`.
- [ ] Step 2 (B2, walking): failing tests in `test_mask`: "every stop vetted: walkable, wall room, 16-26 u road to the Temple"; "legs 3.0-4.5"; "stops of different places >= 6.0 apart"; "at every stop: keeper 0.95 from each member, far onlooker out of a lift's reach and in day sight of all three" (S20/R20 per stop); "a loop is 60 s: chat 15, walk 5"; "the three walk at most 1.0 apart and arrive together"; "after a reaction the group regroups at its stop and walks on within 8 s"; "every LOOP_PLANS entry walked once with NightVariety.fixed"; "the Eyes stay >= 2.4 apart on loops, the walk-out and runs, and reach the door >= 6 s apart"; "an Eye and an innocent walk alike (same pace, same formation slot rules)". Implement (raise stalls in `_begin`, keepers/onlookers held with `_hold_all`). Run `test_mask`, `test_mask_rules`, `test_clarity*`: failures=0. Commit `feat: the Mask -- groups walk between stalls (t2review B2)`.
- [ ] Step 3 (B3, gate): update `god_t2/mask.gd`: test a group while it chats (the policy waits for the stop, never more than 15 s), from out of harm's reach (no masked suspect in reach: obey `why_not`), stop each unmasked Eye unseen; keep R31's note. Gate: `bash $H/heavy.sh --slots=4 "t2review: mask gate" -- bash tools/dev/god_gate.sh --only=mask --jobs=4` -> `pass=6/6 none_lost=1/1 PASS`; for each i in 0-5 `--layout=<i>` -> PASS.
- [ ] Step 4: one-power: `... god_gate.sh --only=mask --one-power --jobs=4` -> `one_power_lost=24/24 PASS`. Any win: stop and report.
- [ ] Step 5: refs: `bash $H/heavy.sh --slots=6 "t2review: mask refs" -- bash tools/dev/refs_check.sh --only='^god_[a-z]+_mask_' --jobs=6 > /tmp/t2r_mask.txt`; `bash tools/dev/refs_record.sh /tmp/t2r_mask.txt --checksums --only='^god_[a-z]+_mask_'`; re-check `bad=0`. Commit the 21 rows with the reason.
- [ ] Step 6: launcher `Play - T2 Review - The Mask.bat` (`--play=mask`), play-checked once (a group walks, a test reads, the walk-out countdown shows).

### Task C: The Usurper

**Files:**
- Modify: `src/game/mission/usurper_director.gd`, `src/game/mission/usurper_ledger.gd`, `tools/dev/routes/god_t2/usurper.gd`
- Test: `tests/test_usurper.gd`, `tests/test_usurper_rules.gd`

**Interfaces:**
- Produces: `UsurperLedger.ready(oren_alive: bool) -> bool` (the old `won`), `won(oren_alive: bool, seated: bool) -> bool`; `UsurperDirector.sworn: Dictionary` (rival -> Array[Person]), `holder_of(rival) -> Person` (the rival or his replacement), `replaced(rival) -> bool`, `councillors: Array[Person]`, `kind_of_councillor(p) -> StringName` (`&"undecided"`, `&"guest"`, `&"outspoken"`), `supporters() -> Array[Person]`, `free_councillors() -> int`, `jailed(p) -> bool`, `council_called() -> bool`, `vote_left() -> float`, `seated() -> bool`; constants per Global Constraints; NightVariety lists COUNCIL_PLANS, SWORN_SIDES (drawn after LAYOUTS so the beat draw does not shift).
- MissionDef: stars 3; `lose_titles` adds `"council": "THE COUNCIL NAMES ANOTHER"`; goal/goal_label/lose per spec §5.

- [ ] Step 1 (C1, sworn men): failing tests: "sworn placement: 1.7-2.2 from the rival, >= 3.3 apart, >= 1.7 from his men, inside 2.25, every SWORN_SIDES entry, day and night"; "a rival killed in a sworn man's sight is replaced: no ledger fall, no accusation"; "the replacement walks the beat / drills the yard and carries the tag"; "the replacement's death asks the alibi and same-hand as a rival's"; "one replacement per rival"; "a rival killed with his sworn men asleep, frightened, lured or dead is out for good"; "a disgrace seen by a sworn man is a replacement"; "why_not HIS SWORN MEN WOULD SEE IT". Implement. Suites failures=0. Commit `feat: the Usurper -- sworn men (t2review C1)`.
- [ ] Step 2 (C2, council): failing tests: "six councillors: two undecided at vetted spots >= 2.4 apart with a stranger 2.0 away (outside night Doom, inside night sight)"; "an undecided who sees a wonder is FOR OREN; a fear does not"; "a guest frightened within 4.0 of his rival's party turns when his fear ends"; "a guest whose rival is out is won by a wonder"; "arrests at 60 and 120: a countdown tag; broken with him alive -> FOR OREN; reached -> jailed, held in the Watch House"; "fewer than three free councillors loses at once; at three free their tags read DO NOT KILL"; "early call: both out + three supporters -> Oren walks; vote 10 s after he arrives -> win"; "an early vote that fails waits for 4:00"; "4:00 with a rival in command loses 'council'"; "Oren waits at COUNCIL_WAIT, >= 5.0 from any rival in command, until both are out"; "an accused or marched Oren is not seated"; "doing nothing loses at 4:00"; "stars stay below 3 until the vote passes". Implement. Suites failures=0. Commit `feat: the Usurper -- supporters and the council vote (t2review C2)`.
- [ ] Step 3 (C3, gate): update `god_t2/usurper.gd` per spec §3.7 (sworn men first, three supporters, rivals by two kinds, then walk to the council; idle <= 45 s; obey `why_not`); keep ACCEPTS_ACCUSATION where the Recovery route is the god's way. Gate default -> `pass=6/6 none_lost=1/1 PASS`; `--layout=0..3` each PASS; `--look=night` PASS.
- [ ] Step 4: one-power `--only=usurper --one-power` -> `one_power_lost=24/24 PASS` (stop and report on any win).
- [ ] Step 5: refs `^god_[a-z]+_usurper_` (21 rows, and the `god_t2_usurper.tsv` file's rows) checked, re-recorded with the reason, re-checked `bad=0`. Commit.
- [ ] Step 6: launcher `Play - T2 Review - The Usurper.bat` (`--play=usurper`), play-checked once (sworn men tagged, a councillor turns, the council countdown shows).

### Task D: The Trial's platform art (and its gate after Task A)

**Files:**
- Modify: `src/game/mission/trial_director.gd` (`_raise_platform`: pass `&"gpt_trial_platform"` as the tag; nothing else), `src/environment/art/sprite_art.gd` (`name_for`: a structure of role `TrialDirector.PLATFORM_ROLE` whose `art_tag` begins with `gpt_` draws that set, guarded by `_have`), and only if the art needs it `PLATFORM_SIZE` (<= 1.3x).
- Do not touch: `building_types.gd`, `capital_plots.gd`, the manifest (the art agent's files). Wait for the art agent's `gpt_trial_platform` set (intact/damaged/ruins) to be committed before Step 2.
- Test: `tests/test_trial.gd`

**Interfaces:**
- Consumes: the art set `gpt_trial_platform` (manifest footprint 1.0 x 0.7, height 24).
- Keeps: kind MARKET_STALL, role `&"platform"`, PLATFORM_H 10, health 25.

- [ ] Step 1: failing tests: "the platform is a MARKET_STALL of role platform with tag gpt_trial_platform"; "SpriteArt draws gpt_trial_platform for it, and its damaged/ruins stills when hit/destroyed"; "Skylift still takes it; fire and Blight still reach it"; "it is no dwelling (HouseRegistry, _house_near skip it)".
- [ ] Step 2: implement; captures (intact, damaged, destroyed, rebuilt) with `GODOT=$G SCENE=res://scenes/game.tscn bash tools/capture.sh --show=trial --capture` and look at each by day and night. Fix the anchor only through the drawing branch, not the art.
- [ ] Step 3: gate (Task A changed the Trial): `--only=trial` -> `pass=6/6 none_lost=1/1 PASS`; `--layout=0..5` and `--look=night` PASS; `--one-power` -> `24/24`.
- [ ] Step 4: refs `^god_[a-z]+_trial_` checked; re-record only rows moved by the collapse rule (reason "t2review: collapse kills the held"); the art alone must move no headless row. Commit `feat: the Trial's painted platform (t2review D)`.
- [ ] Step 5: launcher `Play - T2 Review - The Trial.bat` (`--play=trial`), play-checked once.

### Task E: The info panel for all three

**Files:** `src/game/mission/mission_info.gd`; `mask_director.gd`, `usurper_director.gd` (`info_spot` only: Usurper adds `sworn`, `council`, `watch_house`; Mask's `group:N` follows the walking group); `tests/test_mission_info.gd`.

**Interfaces:** the book entries of spec §5 word for word (tune wording only to fit the limits, keeping every rule true on every night); `info_spot(key)` answers only what the tags show (P3: a spot's people stand within 0.5 of a tag).

- [ ] Step 1: tests: the three entries present and within limits; `book_no_powers`; every new spot answered on a built night (`sworn`, `council`, `watch_house` non-empty at 0:00; `group:N` within 0.5 of the group's tags while walking); `spots_hide_nothing` for all three; the Mask's `eye` spot answers `{}` until an Eye is unmasked or running.
- [ ] Step 2: implement; `test_mission_info`, `test_info_panel` failures=0.
- [ ] Step 3: captures `bash tools/capture.sh --show=<id> --capture --info` for mask, usurper (day and `--look=night`), trial at 1280x720 and one at 1920x1080; look at each (P11: no overlap, no black boxes). Commit `feat: info panel text for the reviewed Mask, Usurper and Trial (t2review E)`.

### Task F: Records and landing

- [ ] Step 1: Rulings doc complete (V1 audit, V2 moved rows, every ruling made during the run; mark rulings made without the user); spec §7 questions listed in the final report with the picks built.
- [ ] Step 2: `bash $H/ci.sh --seat=t2review --wait`: no real FAIL; every MISMATCH/FLIP is one of the rows recorded in A-D.
- [ ] Step 3: FLOW alone (Global Constraints), `failures=0`.
- [ ] Step 4: land: `bash $H/stage.sh "t2review: Mask, Usurper, Trial review + collapse fix" --tests=test_director_helpers,test_mask,test_mask_rules,test_usurper,test_usurper_rules,test_trial,test_trial_rules,test_mission_info,test_info_panel,test_shelter,test_witness_log --refs='^god_[a-z]+_(mask|usurper|trial)_' --gate=mask,usurper,trial` (claim a heavy seat first, memory `kak-heavy-runs-and-landing-queue`).
- [ ] Step 5: Dev Ledger via ArtifactData (task done + a `needs_you` play-test card for the three missions and the open questions), refresh #board; Discord #changelog follows the push; the user's play test decides the open questions.
