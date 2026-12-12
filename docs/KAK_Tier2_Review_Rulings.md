# KAK Tier 2 review -- rulings

One line each: what -- why -- cost if wrong. Numbered V1, V2, ... Rulings the controller made without the user are marked "(controller)" in V10; rulings the user made are marked "(user)".

## V1 -- the collapse audit (Task A, spec §1, 2026-12-07)

The rule (MissionDirector._take_inside(p, s, within) / _on_held_fall()): a person a director holds inside a building dies, kind `collapse`, when that
building is destroyed -- every one (no TRAPPED_SHARE roll, no rescue, and no mask or guise spares him), brought out at the building's door first; a hit
or a fire never throws him out; held in nothing (`s` and `within` null: a rider, a Citadel gate, a safe place) never. -- the user's rule (decisions
2026-12-07, Q7) -- cost if wrong: one base method.

Every `_take_inside` / `_ride_in` site (grep 2026-12-07), what holds the person, the director's own handling of that building's fall, and whether his death
loses:

| Site | Held in | The director's own fall handling | Death loses? |
|---|---|---|---|
| armoury 144 (reserve), 499 (back in reserve) | nothing (Citadel gate) | -- | no |
| armoury 245 (a target's squad before its horn) | its target (north barracks, gate tower, armoury shed) | `_on_razed` brings the squad out at its faces (alive-guarded: the dead are skipped) | no |
| assassinate 546, tribute 430 (the safe place) | nothing | -- (already escaped: the night is lost) | no |
| assassinate 669 `_go_in` (hideout or a stop's house; Tax `_go_in` = super; Expel: a waiting warden at his own first house) | that house | `_indoors` flushes him out in a fright when it falls or burns; Tax `flush_waiting` runs the waiting ones out of a fallen hideout. A fall now kills first (`_on_killed` marks him DEAD, `_indoors` never runs); a fire still flushes | no (his death is the win) |
| informer 165 / 399 (lodging, hideout) | was set by hand (`inside_of`) while the record said hideout: now `_take_inside(target, lodging/hideout)` so only the house he is in kills him | as assassinate | no (win) |
| bishop 166, 182, 340, 387, 534 (the Bishop and his escort Knights) | nothing; the Bishop's refuges are `q.inside_of` only (never `_take_inside` to a building) | his refuge's fall drives him out (DRIVE_OUT) -- unchanged | no |
| crowns_bread 248 (a target's shift) | its target (granary, mill) or the Main Gate's west tower | `_open` / `_on_razed` bring the shift out (alive-guarded) | no |
| exodus 282 (searchers in the Temple), 446 (a taken believer in the Temple) | the Temple | -- (a taken believer is already counted taken) | no |
| exodus 317, face_halcyon 450 / 468, hide_faithful (inherits 317): believers (and FH escorts) waiting in their household's house | that house -- **stone tonight** (damage_filter `_stone`; Erasing Distance skips filtered buildings) so it never falls | -- | a believer's death can lose at the margin, but no fall reaches him: no override |
| face_halcyon 1019 (burned), heart 223 / 588, prisoner 200, procession 100 | nothing | -- | no |
| heart_of_faith 214 (arriving Knights) | their target | `_open` brings them out (alive-guarded); a razed target now kills those still inside | no |
| heretic_hunt 154 / 169 (the captain and his escorts) | the Temple | -- | no (the captain's death is part of the win) |
| lamb_board 802 (the acolyte hiding) | his hiding house | none: he stayed hidden in a ruin | **yes** ("lamb"): `loses_on_death` = the charge; tag "ACOLYTE INSIDE - DO NOT DESTROY"; `why_not` says SOMEONE YOU NEED IS INSIDE while he hides |
| lantern_eye 189 / 440 (wrights) | their tower | `_gone` / the shatter bring them out (alive-guarded) | no |
| mask 1040 (an innocent at the walk-out) | **converted**: hidden at the door, `within` the Temple | -- | no (a cost: Task B) |
| ringer 75 (the ringer and his mates) | the tower | `set_out` brings the living out | no (his death stops the warning) |
| trial 336 (the Magistrate) | the Hall | -- ; his slot reads the felling act's kind (`_kind_of` -> `collapsed_in`) | no (a people break) |
| trial 349 / 355 (Hesta and her two wardens) | **converted**: at the cell, `within` the Watch House | `_step_hesta` now checks her death before the march | **yes** ("hesta"): tag "HESTA INSIDE - DO NOT DESTROY", why-not |
| usurper 646 / 678 (Vey and his men shut in) | **converted**: at the cell door, `within` the Watch House | a fall's kind reads `collapsed_in` before the panic kind | no (a rival death) |
| feud 708, omens 484, relic_run 587, heart 721, trial 723 (`_ride_in`) | nothing (riders) | -- | -- |

Sites whose design leaned on surviving a fall (the rule still applies; for the controller): the AssassinateDirector hideout (a fallen hideout used to
flush the waiting targets out -- one fire "never sets the whole night out at once"; a fall now kills every target waiting in it at once: Tax Collector,
Expel, Informer); the Armoury squad and the Crown's Bread shift waiting indoors ("never bunched at one door where one strike would take them all": a fall
before the horn/stage now kills them together); the Ringers' tower (its fall now kills the ringer before he runs); the Lost Lamb board's hiding house
(was harmless, now loses, warned). The Bishop's refuges are not held (`inside_of` only): his refuge's fall still drives him out.

Also in Task A: the Trial's Hall is now the house nearest the square whose footprint stands at least HALL_APART 8.0 from the Watch House's (it was
the same house on every layout, 4.9 away) -- spec §4, so one blast never both breaks the Magistrate and kills Hesta -- cost if wrong: the Magistrate's
walk (the layouts test still proves every path). test_tax_collector's three "brought down flushes him out alive" checks now pin the collapse rule
(the fallen counting-house kills every collector waiting in it; a debtor's house brought down kills the collector visiting it).

## V2 -- reference rows moved by the collapse rule (Task A)

CI run 47821855496 (commit 2b9f04e0): 29 MISMATCH rows, 0 flips of ours; every one re-run locally with a temporary print in `_on_held_fall`
(the checksums matched CI's):

| Rows | Mission | Cause in that run |
|---|---|---|
| bread_b_play_1-3 (routes_t3.tsv), capital_bread_b_play_1-3 (capital_bread.tsv) | The Crown's Bread, route B | the granary (Aldermere: the farm; Capital: its gpt granary) brought down before its stage: its shift of 3 engineers held inside dies of the collapse (was: brought out alive at the stage) -- re-recorded, outcomes unchanged (won, bread) |
| expel_inquisitor_passage_play_2/3 (references.tsv) | Expel the Inquisitor, Passage | one warden waiting in his own first house dies when it falls (was: flushed out) -- re-recorded, outcomes unchanged (won, expelled) |
| god_*_trial_* (all 21 rows, god_t2_trial.tsv) | The Trial | no collapse death in any of them: the Hall moved to a house >= HALL_APART from the Watch House (V1). Proof: with HALL_APART forced to 0 the rows reproduce their old checksums exactly (none_1, ruin play_1, death play_1). Outcomes unchanged. Re-recorded in their own commit with that reason (Task D re-records them again) |

Not ours: prayers_toll_1/2 FLIP with checksum OK -- their recorded outcome column carries the old refs_record ")" bug ("reason=believers)"); left
for the controller. Hard fails not ours: test_sprite_art "73 converted sets" and test_capital_plots "74 ChatGPT sets (manifest 75, table 75)" --
the count tests predate the art commit 32480edb (the 75th set, gpt_trial_platform). Ours, fixed: test_tier2_groundwork's safe-place words check
brought the counting-house down with two collectors waiting in it (now set alight).

## V3 -- fix round 1 (Task A review)

A building already down holds nobody: `_take_inside` into a destroyed building returns at once and leaves the person out of doors, seen and in the
field (was: hidden for good in a ruin, never brought out); `_building_at` is a footprint hit only; the Usurper reads its Watch House and the Mask its
Temple once at setup, and the Usurper stops shutting Vey's people in (and showing them) once the Watch House is down. `collapse_why` warns for every
power whose effect script hurts, burns or fells a structure (FELL_KEYS now also whisper, skylift, windfall, hellspark, pilgrim, deep, mirror, magnify,
verdict, heavendoor, deaddoors, gravetide), pinned by a source scan of PowerBook's scripts in test_director_helpers -- why: no one hidden and untouchable,
no loss unwarned -- cost if wrong: a why-not banner shown for a cast that only scorches the building.

## V4 -- the Mask's rules (Task B1, spec §2.2-2.5, R-T1)

- V4.1: WARN_NEEDS_SIGHT = true (R-T1): an innocent's death warns the Eyes only when a living member of a group whose Eye is still in the night is
  among its WitnessLog witnesses (the log asked up to CAUSE_WAIT 1.2 s; a collapse reads the building's event, a lift the VANISHING laid over where he
  stood); every innocent killed still moves the walk-out 60 s sooner -- why: the user's answer to open question 1 -- cost if wrong: one constant.
- V4.2: "killed" = dead (a Temple collapse too), sent off the map, set past the walls by a lift (a jump > JUMP landing outside), or past the walls while
  the god holds him (led); fleeing there himself is not (R22) -- why: spec §2.3's "the same acts that stop an Eye" -- cost if wrong: a gate re-run.
- V4.3: every warning adds its sign kinds to the ward of each Eye still in the night, even one already running (an innocent's second death seen, a
  masked Eye stopped while the other runs) -- why: "warded against every act that warned him", and it can only make a single kind weaker (one-power
  gate) -- cost if wrong: a runner shrugs off a second kind a player used on a guess.
- V4.4: a death's sign kinds: the striking cast's, else the Rules' credited key's, else (a death no cast claims) every sign kind whose powers kill with
  that death kind (Rules.POWER_KINDS x SignKinds), plus the hold he died under -- why: spec §2.5's "a death no cast claims of that kind too" (fire,
  plague, hounds) and a whispered Eye walked onto a guard's blade -- cost if wrong: a runner spared a death by another power of a shared death kind
  (stone: Skylift/Windfall; frenzy: Madness/Hound Gate).
- V4.5: one strike never stops both Eyes: an Eye dying in the same frame as the other (who fell masked and is not yet polled) is warded with the other's
  kind first (`_same_breath`) -- why: spec §2.9 -- cost if wrong: none (only a same-frame double kill is affected).
- V4.6: `innocent_risk` (the why-not's HE MAY BE INNOCENT) covers every power that kills (Rules.POWER_KINDS non-empty: kills, Skylift, Windfall),
  measured by its kill reach (a mark: whom it would pick; a Windfall: its segments' crush along its line; else the area's r / KILL_R / roam, a Decree
  circle by its area) -- not its danger radius -- why: a Doom on a stall keeper 0.95 from the group must not warn, and the gate's policies read the
  same rule -- cost if wrong: a why-not shown or missed at a reach's edge.
- V4.7: a stare at a lift (VANISHING) watches from where he stands, and a stare at a power that kills stops at its danger radius + 0.5 -- why: stepping
  up to the sign walked the timid one into the lift's circle before it took, or into a hellmouth still open (innocents killed by a god's own wonder
  test, found by test_mask and the Passage smoke runs) -- cost if wrong: none (looks only).
- V4.8: a suspect is a quarry (Blight makes him ill and he stays with his group) -- why: spec §2.2 "a sick suspect stays with his group" -- cost if
  wrong: a Blight on a suspect sends him home.
- V4.9: a suspect on airless ground (a Breath's NO BREATH law) walks out of it to the nearest edge unless a No Leaving walls him in, and a
  reaction's run or a group's leg never crosses it (the group waits at its stop until the air comes back) -- why: the director keeps its suspects
  steady (fearless), so one who strayed into a Breath circle stood and choked (an innocent killed by Decree's own wonder test in the layout-0 gate);
  now a Breath alone kills no suspect who can leave, and "No Leaving + Breath" (spec §2.8) is Decree's stop -- every suspect alike -- cost if wrong:
  Decree needs two casts to stop an Eye.

## V5 -- the Mask's walks (Task B2, ruling R-T7)

- V5.1 (R-T7): two stalls per place, the group walking there and back between them (a 40 s round: chat 15, walk 5, chat 15, walk 5); five places,
  four drawn a night (LAYOUTS = the five rotations); LOOP_PLANS = which of the two stops group 0 starts at (odd groups start at the other). Three-stall
  loops do not fit Aldermere: a search of every 0.5 u point at 24 facings (stop, slots, keeper, onlooker, stall ground, road 16-26) found at most
  three three-stop loops pairwise >= 6.0 apart. The lane behind the Temple has no second stop: it is dropped; the other places keep their points
  (the south-east plaza moved 0.5 to (12, 8.5), the south-west lane to (-6.5, 9), the north-east corner to (13.5, -11)) and take the facings the
  search found -- cost if wrong: one more search for three-stall loops (smaller legs or a shorter road).
- V5.2: a group's leg starts when its chat ends, every member walking to his own slot at the other stop at a pace from his own road (all arrive
  together); every suspect's pace at a stop and after a reaction is one SUSPECT_PACE (1.0), so no walk tells an Eye -- why: Review Focus 2 -- cost if
  wrong: reactions a little slower/faster than each man's own pace.
- V5.3: after a reaction the group regroups at the stop it was at or walking to and walks on (to the other stop) once all are back or BACK_MAX after
  the last reaction ended -- why: spec §2.1 "walks on within 8 s" -- cost if wrong: a group skips a chat after a test.
- V5.4: the walk-out: groups reach the door in the order of their roads, farthest first, ARRIVE_GAP (6 s) apart (WALK_SECONDS + 6 x rank, each
  member paced from his own road); a group starts late, in whole half seconds, until its middle's way (as it will walk it) keeps APART + WAY_ROOM
  (1.2: its three walk up to 0.75 from their middle) from every group due before it, outside the door's 4 u zone where the arrival gap keeps them
  apart -- why: spec §2.7, planned for every group alike (no tell); a hold-back while walking let a faster group catch a slower one from behind --
  cost if wrong: a doing-nothing loss some seconds later than before.
- V5.5: the warned runs keep the six places of the first design as their waypoints (RUN_VIAS) -- why: with the five group places `_plan_pair` found no
  two clear routes for EYE_PLANS[0] -- cost if wrong: none (the runs are as before R-T7).
- V5.6: on a leg each member's pace is set again whenever it drifts more than 0.05 from what brings him to his slot when the leg ends -- why: paced
  once at the start, the three arrived up to 1.25 s apart (slow ground, a stray chat step) -- cost if wrong: none.
- V5.7: group g's first chat is 5 x g s shorter (STAGGER), so the four groups' rounds are spread over the 20 s and some group is always early in a
  chat -- why: in step the chats all ended together and a cooled power waited up to 15 s for the next (Decree ran out of time) -- cost if wrong:
  none (where a group is in its round tells nothing).

## V6 -- the Mask's gate policies (Task B3)

- V6.1: a policy tests a group only while it chats at a stop with time left for the sign to land and be seen (a Death Mark's MARK_TIME + 2, a
  Breath's T_LAND + CHOKE + 2, a lift's T_TAKE + 1.5, else 3 s) and every member at his slot, or on the walk-out while the three walk within 1.2 of
  their middle; every kill or lift is first asked of the director's innocent_risk (the why-not's HE MAY BE INNOCENT) and dropped when it says yes.
  R31 kept: never a group with one member out of doors.
- V6.2: the routes (spec §2.8, with what fits the walk): Ruin -- ember the stop's stall (the spark on its far side), smite beside, smite the Eye
  aimed off his neighbours; Death -- mark the keeper, a fresh body near the group raised as a spirit (spirits only frighten) else gravecall
  past (its rising point 1.0 clear: wraiths kill no one; Pestilence dropped: its plague spreads into the group and killed innocents in the
  smoke runs; Raise's zombies dropped: they roam 10 u and kill), mark the Eye; Veil -- blight the far onlooker or a house, doom the keeper aimed off the group, doom the Eye aimed
  off his neighbours; Passage -- lift the far onlooker, a windfall of stone beside (a hellspark's fire is not used: its mouth stays open 6 s),
  the Eye lifted out when he stands alone, else crushed alone under a windfall line; Decree -- Breath at its smallest circle (Targeting.AREA_MIN)
  behind the keeper, No Leaving over the group, Breath's smallest circle with the Eye alone inside; Dominion -- wisp, madness, whisper the Eye onto a
  guard or out (unchanged). Spec §2.8's Houndgate fear is not used: its hounds roam and kill.
- V6.3: Decree's stop is No Leaving round the unmasked Eye (its smallest circle) and then Breath's smallest circle with him alone inside (V4.9).
  Once one Eye is stopped the policy stops the last one without looking for the other groups' eyes (no one is left to warn) -- why: on the
  walk-out the groups converge and the unseen stop waited past the idle limit -- cost if wrong: none (the rule warns only an Eye still in the night).
- V6.4: while an unmasked Eye stands unstopped, no test spends the type's stop powers (STOP_KEYS); a test never uses a power of a kind the
  group has already reacted to (it would test nothing, M2); a bolt beside a group lands KILL_R + 1.0 from everyone (a stranger's body under it
  uses the SKY kind up as a wonder); Decree's Breath on a walled Eye keeps the others 0.4 farther than its circle (walled, they shuffle); the
  last Eye may be lifted with those beside him (the lift wins the night at once, a win is judged before a loss) -- why: layout gates 0-4 r1
  (decree, passage and ruin each lost a run to one of these) -- cost if wrong: a slower policy.
- V6.5: Decree stops an unmasked Eye with Bound in Law -- the Eye bound to a stranger (a keeper or an onlooker within the bond's reach whose
  breath can be taken alone), then that stranger's breath (the smallest circle): the Eye dies by the bond (ONE FATE). Replaces V6.3's No Leaving +
  Breath on the Eye, which walled his whole group in and choked the innocents shuffling at the wall (layout 0) -- why: the gate's decree runs
  on layout 0 lost to it -- cost if wrong: none (the spec's §2.8 lists No Leaving + Breath; both are Decree's own powers).
- V4.10: a suspect off airless ground never walks onto it (a walk that would cross it stops short until the air is back) -- why: a walled
  group's members shuffled into the Eye's Breath circle and choked -- cost if wrong: none.
- V4.11: the ward on holds is applied on the director's look (TICK 0.25 s): a warded runner put to sleep, whispered, confused or lured by a kind he
  is warded against is shaken off at the next look, not in the same frame (a death is spared at once, in Person.die()) -- why: a hold is no
  harm by itself, and the look is where the runner's escort shakes holds off already (R4a) -- cost if wrong: a warded runner may be held up to
  one look, about 0.4 u of a whisper's lead.
- V4.12: one lift never stops both Eyes (final review I1): when a lift sets an Eye not unmasked by the ledger down past the walls, every other
  Eye still in the night is warded against VANISHING before the rest of that look's lifts are read, so a second Eye in the same lift is set back
  where he stood and runs at the next look (`_same_breath`'s rule for lifts) -- why: spec §2.9; one Skylift over two adjacent groups on the
  walk-out took both Eyes (a 1-in-6 Passage luck win) -- cost if wrong: none (only a lift taking two Eyes at once is affected).
- V4.13: every death of a suspect asks the Mask (final review I3; user's one-power rule): Person.deathless_all, set by the Mask on its
  suspects, makes Person.die() ask the hook for &"pit", &"gone" and &"rite" too (no other director sets it: Corpse Guise and every other
  mission are as before), so the ward, the escort's shield and `_same_breath` apply to Solaris, Earthshatter, The Gate Below, Door to the
  Deep, Heaven's Door, The Far Gate and The Last Mile. A power with no sign kind of its own (SignKinds covers Tiers 1-2) wards by itself --
  the ward token `unseen:<key>`; a death no cast claims whose death kind no sign kind kills with wards by every such power that kills so --
  and the runner's tag says THE SAME POWER for it (no power name) -- why: spec §2.9 "a single kind can stop at most one Eye" must hold
  wherever the Mask is played (Endless Night deals Tier 1-2 missions to gods with Tier 3+ powers) -- cost if wrong: a Tier 3+ god needs
  two powers for the two Eyes, as every Tier 1-2 god does; a warded runner under a lasting pull (Door to the Deep's maw, Solaris's beam)
  lies spared until it ends.
- V4.14: one compulsion never leads both Eyes out (user chose "Fix, then land" after the compelled-Eye probe): `_hold_kind` gives a
  compulsion (Person.Mind.COMPELLED: Wisp ENTHRALL, The Far Gate, the Dominion's Tier 3-5 commands) the ward token `unseen:compelled`
  (THE SAME POWER on the runner's tag), so an Eye stopped while led out under it wards the other; in the same look, `_poll_stopped` first
  runs `_lead_back`: an Eye past the walls under a hold he is warded against shakes it off and is walked back inside (his run or his stand),
  and `_is_stopped` does not count him until a hold he is not warded against takes him out there -- why: the probe won the Mask with one
  light (level 5 Procession over both Eyes, layout 2) and with one Eye caught before his escort came (stars 2 in 9 of 10 worlds); spec §2.9
  -- cost if wrong: an innocent led out by a compulsion now wards a seeing Eye against it too, and the Dominion's Mask bots need a second
  kind for the second Eye.

## V7 -- the Usurper (Task C, spec §3, R-T1)

- V7.1: Brask's sworn men stand at the yard's west end (-2.15, 0) and south of him (0.6-1.15, 1.85-2.05: SWORN_SIDES), 0.6 or more from his drill
  (SWORN_YARD_CLEAR), not the spec's 1.7 -- why: the Watch House fills the yard's north side and the drill its ends; no point 1.7-2.2 from Brask
  keeps 1.7 from every stand and loop point -- cost if wrong: a night Doom (1.6) on a drill man beside a sworn man takes both.
- V7.2: Vey's sworn men stand at gap angles 30 and 270 degrees round his stand (DOOR_SWORN 30 and 150 at the Watch House door, whose 270 is the
  house); the SWORN_SIDES entries differ mostly in Brask's south point -- why: the 150-degree gap is a wall at both ends of his beat -- cost if
  wrong: less variety between nights.
- V7.3: a rival's death or vanishing is seen by the sworn men who saw him at the last look he stood out of doors within the walls -- in command or
  in the god's hand (whispered, lured, confused), read every look; while he is inside, nobody sees him; a disgrace or illness by those
  who see him now -- why: a sign that kills him frightens them in the same breath, so what they saw is read from before it; and (final review I2)
  a rival held by the god kept the list from before the hold, so "get him alone" by a whisper or a lure still got him replaced while the
  why-not (live sight) said nothing -- cost if wrong: a sworn man the very blow frightened still counts as seeing it (one look, 0.25 s).
- V7.4: sworn men are tagged SWORN MAN (red, not pointed at); a replacement is tagged IN VEY'S PLACE / IN BRASK'S PLACE -- why: they are the rival's
  party, and the player must see who now commands -- cost if wrong: two more tags per rival.
- V7.5: Oren's council walk from the north wall goes to COUNCIL_HOLD (6.0 from Vey's beat) and crosses down to COUNCIL_WAIT only while no
  rival in command can come within OREN_APART of him on the crossing: Vey shut in, out of command, or at the south end of his beat with
  dwell enough left that, setting off north from where he stands when it ends, he cannot reach Oren (_vey_clear(): Oren reckoned at 0.85 of a
  run, Vey at 1.1 of his, 0.25 to spare), Brask and any other rival 8.0 or more from the crossing -- why: every OREN_BEATS beat is on the
  north wall, whose only way down passes 2.37 from Vey's beat (a widest-path search over the walk grid: no road keeps OREN_APART), and the
  coordinator held OREN_APART 5.0 binding on the way to the council. Fix rounds 1-2: the crossing is also watched every look while Oren is on
  it (_watch_crossing()) by the same rule -- a rival within OREN_APART + 0.5 of him (Vey too, once _vey_clear() no longer holds from where
  Oren is) turns him back to COUNCIL_HOLD or keeps him on, whichever road stays farther from that rival and, for Vey keeping his beat, from
  the whole beat; at the hold he waits. -- cost if wrong: Oren crosses only in the first seconds of Vey's south dwell (he may wait a beat
  or more at COUNCIL_HOLD); what is guaranteed is the reckoning above and the turn: a rival faster than reckoned, or one who comes at Oren
  from both ways at once, is not foreseen.
- V7.6: a councillor sees a wonder to the quiet sign's sight (5.0 x the sight scale: 2.25 at night, spec §3.3), as a sworn man sees, besides the
  log's own witnesses -- why: a death's witness reach (2.0 x the scale: 0.9 at night) would leave the stranger's death 2.0 away unseen -- cost if
  wrong: none outside the council (no ledger reads it).
- V7.7: "while not frightened" is read at the last look before the sign landed -- why: a loud wonder (Smite's body, Ember's fire) frightens the
  undecided as it lands, and the spec's Ruin route wins him with one -- cost if wrong: a loud wonder wins an undecided.
- V7.8: supporters walk to stand round Oren's goal -- COUNCIL_WAIT while a rival commands, the council's point once both are out -- not to the
  door while Brask still drills there -- why: the spec's own reason for COUNCIL_WAIT (a blow at a rival never reaches him) holds for them too --
  cost if wrong: after both fall they walk COUNCIL_WAIT's 6.6 s to the door with him.
- V7.9: whenever the council has gathered (Oren at its point with both rivals out, three supporters within COUNCIL_NEAR of him), the vote is
  held VOTE_HOLD (10 s) after it first gathers, once; a failed vote waits for VOTE_AT, where it is
  judged again (and a failure loses) -- why: spec §3.2's early vote, the same whether the call came early or at 3:30; timed from Oren's
  arrival it was held before supporters from the far homes came (the gate's Ruin seed 2 then waited 60 s for 4:00) -- cost if wrong: a vote
  before 4:00 after a 3:30 call.
- V7.10: Brask's guest stands 2.6 from the yard's centre at 120 degrees (BRASK_GUEST (-1.3, 2.25)), past its south edge -- why: 2.6 east is a wall
  (the walk grid snaps it to 1.7 from Brask) -- cost if wrong: none.
- V7.11: the hint phases "sworn", "council" (both out, too few supporters) and "vote" with their steps and lines live in UsurperText (Task C's own
  text); the Mission Info book stays Task E's -- cost if wrong: Task E rewords them.
- V7.12: the strip rows: "The council votes" counts down from 0:00; "Councillors N free - 3 needed" has no clock (NO_CLOCK); each arrest shows "A
  councillor is seized" then "A councillor reaches the cells"; the loss warning names THE COUNCIL NAMES ANOTHER while the vote would fail now, and
  TOO FEW COUNCILLORS while an arrest under way would leave fewer than three -- cost if wrong: words.
- V7.13: a councillor jailed while the Watch House is down stays at its door, jailed and out of the vote -- why: Task A's rule (nobody is hidden in
  a ruin) -- cost if wrong: none.
- V7.14: the outspoken's homes are (-3.25, -7.5), (-7.5, 0.75) and (-3.25, 11.75), each on the walk grid's town-wide network (a road of
  23.7-28.9 to the cells), not the house doors first picked (two stood in closed pockets: no warden could reach them and the arrest never came)
  -- why: an arrest must be able to happen -- cost if wrong: the march takes a few seconds longer (ARREST_SECONDS paces it anyway).
- V7.15: Oren never takes a road out of the town on his way to the council: while the walk grid's road to his next point leaves the walls (a
  fire or a fall has closed the streets) he waits where he is -- why: the gate's Ruin seed 1 burned the yard and the grid sent him round
  through the east gate, which loses him (outside the walls) -- cost if wrong: he waits out a fire instead of walking round it.
- V7.16: a councillor's body may be freed (corpse duty) mid-night: the council's walks, tags and guests skip one that is gone before reading
  anything off it -- why: a freed instance threw on every frame (19651 script errors a run) and stopped the outspoken walking -- cost if
  wrong: none (a freed councillor counts as gone, as a dead one).
- V7.17: UsurperDirector.why_not_sized(key, at, area) asks the why-not about a Decree circle cast smaller ({"area": a}, Targeting.AREA_KEYS);
  why_not() itself is unchanged -- why: Breath at its smallest (1.25) takes a sworn man at the Watch House door without reaching Vey 2.1
  away, but the why-not judged it at full size (2.5) and said HIS SWORN MEN WOULD SEE IT -- cost if wrong: a read only; the game's own banner
  still uses the full circle.
- V7.18 (gate policy): Death takes Vey with Death Mark and Brask with Gravecall then Death Mark; its arrests and march are broken with Death
  Mark only (no Pestilence) -- why: Pestilence's plague walked into the council's places and killed Oren or Vey's sworn witnesses -- cost if
  wrong: the gate does not prove Pestilence in the Usurper (Tier 1 gates still do).
- V7.19 (gate policy): Dominion breaks arrests with Wisp and Whisper only, never Madness, and a warden already off his duty is not cast at
  again -- why: a maddened warden turned on the prisoner and the councillors round him -- cost if wrong: arrests take a little longer.
- V7.20 (gate policy): a key that is a rival's only plan (Decree's Redefine for Vey) is kept from arrests and undecided; while a rival is shut
  in the Watch House the key his sworn men need (SWORN_KEYS) is kept for his door -- why: Redefine and Breath were spent on wardens and Vey
  was never taken before the vote -- cost if wrong: a councillor stays jailed a little longer.
- V7.21 (gate policy): the march is timed in real seconds (march_left() / the Lantern's clock rate) -- why: late in the night the Lantern runs
  the mission clock up to five times faster and the policy freed Oren too late -- cost if wrong: none (the director's clock is unchanged).
- V7.22 (gate policy): Breath takes a sworn man at Targeting.AREA_MIN, aimed SIZED_STEP past him away from his rival; a sworn man farther
  than SWORN_GONE from his rival, or one the crowd says cannot witness, is not cast at -- why: Whisper and Breath were spent again and again
  on sworn men already sent off -- cost if wrong: none (they rejoin and are taken on their return).
- V7.23: the council resists Madness -- user decision 2026-12-10 (Dominion 2/3: the Bloom turned councillors and soldiers killed them) -- cost:
  Madness can't be aimed at a councillor in the Usurper. (How: Person.madness_proof, false by default, set by UsurperDirector on Oren and the six
  councillors; MadnessManager.resists() answers true for it without a roll, so the Bloom's cast, its spread and afflict() all skip them. A madman
  may still strike them. No other mission sets the flag.)
- V7.24: madmen pass over the council -- extends the user's 2026-12-10 'council resists Madness' (Oren killed by frenzied bystanders at
  56-120 s on the layouts) -- cost: a Madness crowd can't be steered onto a councillor. (How: Person._fightable() refuses a madness_proof target
  to a fighter whose fight_kind is &"madness"; casts, fire, plague and soldiers still reach them.)
- V7.25 (gate policy): a sized circle (Decree's Breath) cast at a stranger for an undecided is cast at Targeting.AREA_MIN on him -- why: at its
  full 2.5 it always took the undecided 2.0 away, so Decree never won one and idled 44-76 s after the rivals -- cost if wrong: none.
- V7.26 (gate policy): Decree and Passage take the rivals strictly Vey first, his sworn men before Brask's (IN_ORDER; BRASK_FIRST now empty);
  Decree's plans are Vey [Redefine, Breath], Brask [Breath, Redefine], and KEPT keeps Redefine for Vey and Breath for Brask (replaces V7.20's
  "a rival's only key") -- why: Brask out first shuts Vey in the Watch House, where too few of his men see him for a disgrace -- cost if wrong:
  none (a rival's second key is used only when his first cannot be).
- V7.27 (gate policy): on a NIGHT mission Veil keeps Doom for Vey (no Doom on Brask while Vey commands), takes Brask's sworn men and Brask
  (Blight) before any wonder for the council, and aims the Doom on Brask's sworn men 0.6 past them (Doom strikes 1.6 in the dark) -- why:
  Brask felled by Doom left Vey shut in, unreachable by Blight at night (men see 1-2); a Doom at a sworn man took Brask too -- cost if wrong:
  none in daylight (night only).
- V7.28 (gate policy): Passage counts Hellspark as a wonder for an undecided, breaks arrests after its rival work once SUPPORT_NEED are won
  (ARRESTS_LATE), and no longer casts Hound Gate at Brask -- why: no wonder after the rivals fell (idle 58-59); Hellspark went to arrests
  while Brask stood; the hounds tore three councillors at the council -- cost if wrong: the gate does not prove Hound Gate in the Usurper.
- V7.29 (gate policy): Decree's Redefine breaks a march or an arrest aimed 1.0 past the warden (PICK_R 1.5) -- why: Redefine names the three
  nearest within 1.5, the prisoner among them -- cost if wrong: a warden is cast at a little later.
- V7.30: Oren never leaves the town walls in the Usurper -- user decision 2026-12-11, option (a) (Dominion: with V7.24 nobody struck him, but
  he panicked and ran out of the east gate at 100-187 s) -- cost: a fright can no longer lose the night through Oren's flight. (How:
  UsurperDirector._keep_oren_inside(), each look: a goal of Oren's past the walls, or one whose road leaves them (_road_inside(), his council
  walk's guard), is turned OREN_TURN_IN 2.5 in towards the market; he still panics and runs, never past a gate; a flight for a gate is calmed (Person.reassure(), OREN_CALM 3 s). Usurper only.)
- Round 4 gate policy (amends V7.22, V7.25, V7.26, V7.28; the final bot round, 2026-12-11): Breath at a sworn man is aimed 0.6 past him
  (SIZED_STEP; at 0.35 it took Vey along with his sworn man); a stranger a Breath was cast at who still stands is not tried again, the
  Breath goes to a bystander who has stood still 2 s within 2.2 of a councillor a wonder wins (_win_near; UsurperDirector.wins_by_wonder()
  and sees_sign() are new reads); Passage never lifts Vey (plan Windfall, Hellspark: a Skylift on Vey left Brask to Hellspark alone).

Accepted gate exceptions (the user accepted, 2026-12-11, whatever Decree or Passage still has below 3/3 after the final bot round;
measured at a884e399, tools/dev/god_gate.sh --only=usurper; Dominion is not covered and is not accepted here):
- V7.31 (exception): Decree, layout 0, seed 1 -- it wins (174.2 s), but the last cast leaves 49 s idle to the night's end, over the 45 s
  limit -- accepted by the user 2026-12-11 after the final bot round.
- V7.32 (exception): Decree, layouts 1, 2 and 3, seed 1 (one run: layouts 2 and 3 give the same checksum) -- "council" at the vote (night
  240): Oren stands at the door, but only the two outspoken are for him; no Breath at a stranger or a bystander won an undecided or a
  guest (each walked out of the 3 s circle before it killed) -- accepted by the user 2026-12-11 after the final bot round.
- V7.33 (exception): Decree, layout 1, seed 3 -- "cells" at night 144 (125 s): the accusation's march reached the cells, its wardens
  never broken -- accepted by the user 2026-12-11 after the final bot round.
- V7.34 (exception): Passage, layout 0, seed 3 -- "council" at the vote (night 240): two supporters until about night 220 (four at 232), so
  the council was called late and Oren stood 8.7 from the door at the vote (Vey burned at 40 s, not lifted at the start) -- accepted by the
  user 2026-12-11 after the final bot round.
- V7.35 (exception): Passage, night, seed 2 -- "council" at the vote (night 240): Oren at the door with three supporters, but they stood
  4.1-5.2 from him, past COUNCIL_NEAR 3.0 (two supporters until late; four Hellsparks at arrest wardens, 82-142 s) -- accepted by the
  user 2026-12-11 after the final bot round.
- Round 5 gate policy (Dominion, the final Dominion bot round, 2026-12-11): Dominion lays its Madness Bloom on a rival MADNESS_STEP 1.2 off him, on the
  side where the fewest others stand (he stays inside its circle); once the council is called, a supporter far from where Oren goes, or from
  him at the door, is whispered there; at the door Wisp's ENTHRALL is lit round Oren when three supporters stand within 4.0, and again the
  moment the vote first passes (the director's one early vote comes VOTE_HOLD later); Wisp is kept for the door once the council is called
  with both rivals out (new director read oren_at_council()) -- why: one Bloom on Vey at 9 s grew to 30-35 maddened by 80-190 s and their
  frenzies kept Oren and his supporters running from the door (0-2 of them within COUNCIL_NEAR at the vote); the one early vote fell in a
  frightened moment; nothing was cast after 91-107 s -- cost if wrong: none (policy only; the Bloom still grows to 24-39 maddened).

Accepted Dominion exceptions (the user, 2026-12-11: "one Dominion bot round then accept"; measured at fb64c1df, god_gate.sh --only=usurper;
every Dominion run's idle is now within 45 s, worst 37; no loss is "oren" since V7.30; the Madness Bloom still grows to 24-39 maddened):
- V7.36 (exception): Dominion, layout 0, seed 3 -- "council" at the vote (night 240): Oren at the door with 4-5 supporters won and Wisp's
  ENTHRALL lit at 122 s, but fewer than three stood within COUNCIL_NEAR of him when the vote was judged -- accepted by the user 2026-12-11
  after the final Dominion bot round.
- V7.37 (exception): Dominion, layout 1, seed 1 -- "council" at the vote (night 240): Oren held at the door by ENTHRALL with four
  supporters, but only two within COUNCIL_NEAR of him (the others on the light's outer rings or running from the madmen) -- accepted by the
  user 2026-12-11 after the final Dominion bot round. STRUCK 2026-12-13 (91a2ad88): with the second light kept for the vote's last 24 s
  (V7.41) this seed wins; layout 1 stays 4/6 on V7.38.
- V7.38 (exception): Dominion, layout 1, seed 3 -- "council" at the vote (night 240): four of five supporters within COUNCIL_NEAR of Oren,
  but the ENTHRALL that held them round him had set him on its ring past COUNCIL_R of the door -- accepted by the user 2026-12-11 after the
  final Dominion bot round.
- V7.39 (exception): Dominion, layout 2, seed 3 -- "council" at the vote (night 240): three supporters within COUNCIL_NEAR of Oren, but the
  ENTHRALL had set him on its ring past COUNCIL_R of the door -- accepted by the user 2026-12-11 after the final Dominion bot round.
- V7.40 (exception): Dominion, layout 3, seed 1 -- "council" at the vote (night 240): Oren at the door, but none of his four supporters
  within COUNCIL_NEAR of him (two fleeing the madmen) -- accepted by the user 2026-12-11 after the final Dominion bot round.
- V7.41 (controller, after landing): staging's merge (tier scaling, fire and fight fixes, 3087171b) made Dominion night seed 1 lose
  "council" at 234.7 s -- the bot's second ENTHRALL, lit 75 s after the first, burned out before the vote. Ruling: fix the bot, not
  accept an exception (exceptions are the user's alone). The bot lights a second gathering light only in the final 24 s before VOTE_AT
  (FINAL_LIGHT, tools/dev/routes/god_t2/usurper.gd, 91a2ad88). Night 5/6 again (V7.35 only); default 6/6, layouts 0-3 3/4/4/4 on the
  same seeds except V7.37 now won; one-power 24/24; refs usurper 21/0. Cost if wrong: a bot that times its light by the vote's clock,
  which the player sees as a countdown tag.

## V8 -- the Trial's painted platform and the Magistrate on the deck (Task D, R-T2, R-T3, R-T6)
- V8.1: the platform stays a MARKET_STALL of role `platform` (health 25, PLATFORM_H 10, 1.0 x 0.7) and draws the painted set `gpt_trial_platform`
  (intact / damaged / ruins) through `art_tag`; `SpriteArt.name_for()` reads the tag for role `platform` only -- why: Skylift, fire, Blight and the
  carpenters' rebuild keep working untouched; cost if wrong: one line.
- V8.2 (R-T2): the Magistrate presides from the deck: at his stand, with the platform finished, he climbs (CLIMB_PACE 1.6 u/s) to the platform's
  centre and is drawn DECK_H 10 px up (`Person.deck_h`, `deck_of`; drawn after the platform, tags raised); his slot stand is unchanged (the foot of
  the stair), so presence, walks, the replacement and every timing keep their numbers. Kill / hold / lift aimed at him work as on the ground --
  why: the user's choice; cost if wrong: a later art or anchor pass (DECK_H, the climb).
- V8.3 (R-T2): a platform that falls under him by an act that does not reach him (burned, rotted, lifted, broken by a strike whose kill area misses
  him) throws him down beside the stair, ALIVE, knocked down and stunned DAZE_SECONDS 4, no kind named (a break is an act, and nothing was done
  to him); he then walks back and climbs again once the platform is rebuilt. Why: one strike must never break PEOPLE and PLACE at once; cost if
  wrong: one constant.
- V8.4 (R-T3): a killing strike that reaches him on the deck AND fells the platform does both, one kind: not a win (the ledger needs two categories
  of two different kinds), and an act of another kind on any condition then wins -- the one-power gate is 24/24 with the deck.
- V8.5 (R-T6): test_sprite_art (the showcase list gains gpt_trial_platform) and test_capital_plots (75 sets) updated for the art commit 32480edb.
- V8.6: refs moved: only god_ruin_trial_none_1..3 (doing nothing: the Magistrate now climbs the deck, a different body position in the checksum;
  outcome unchanged, lost by the verdict at 230 s). The 18 play rows did not move. Capture-only switches: `--trial-stage=<deck|damaged|ruins|rebuilt>`
  and `--trial-layout=<i>` (with --capture).

## V9 -- the info panel for the reviewed Mask, Usurper and Trial (Task E)
- V9.1: the book tells the code as built, not spec §5 where they differ: the Mask's wrong-kill card says an innocent killed before an Eye's group sends both Eyes running (R-T1, WARN_NEEDS_SIGHT) and each one killed, seen or not, moves the walk-out a minute (no R19 shield, no "stand"); the Usurper's rivals card drops the order reaction, Oren is not said to leave the walls; the Trial's Magistrate presides from the deck and a platform's fall that misses him leaves him dazed, alive (R-T2, R-T3) -- why: every book line true of the code; cost if wrong: wording.
- V9.2: the Usurper shows THE COUNCIL (place tag at the Watch House door, counting to the vote) from 0:00, not only once it is called -- why: the failed vote is a loss from 0:00 (fix round 1) and the info panel's `watch_house` spot may show only what a tag shows; cost if wrong: one condition.
- V9.3: the Usurper's `lose` reads "... or the 4:00 vote does not name him" -- why: the spec's longer line was cut off in the panel at 1280x720; cost if wrong: one string.
- V9.4: the info spot `sworn` shows one rival's pair (Vey's while he commands, then Brask's), `council` all free councillors, `group:N` follows the walking group (its first live member) -- why: a picture of both rivals' men is the whole town; cost if wrong: one spot.
- V9.5: three cards trimmed to fit their boxes at 1280x720 (Mask "Every one must see": "all the group", Trial Accuser: "leaves the Temple ... A deputy replaces him") -- why: the panel cut a fifth line off; cost: none.

## V10 -- controller rulings, user decisions and the spec's open questions (Task F)

Rulings numbered R-T* were made during the run (the plan ledger); each is built where the V-numbers above say. (controller) = made without the user; (user) = the user's own answer.

- R-T1 (user, 2026-12-07, spec §7 Q1): WARN_NEEDS_SIGHT = true -- only an innocent's death seen by an Eye's group warns the Eyes; every innocent killed still moves the walk-out 60 s sooner (V4.1) -- the other picks of §7 were accepted as written -- cost if wrong: one constant.
- R-T2 (user, 2026-12-07): the Magistrate presides from the platform's deck, thrown down (dazed 4 s, alive) when it falls under him -- one strike must never break PEOPLE and PLACE at once (V8.2, V8.3) -- cost if wrong: a later art/anchor pass.
- R-T3 (user, amends R-T2): a killing strike that reaches him on the deck and fells the platform does both, one kind -- the gate needs two categories of two different kinds (V8.4) -- cost if wrong: none for the gate.
- R-T4 (controller): the collapse rule now lets one felled building kill a whole waiting crew in Tier 1 and old missions (King's Tribute counting-house, Expel, Informer, Armoury squad, Crown's Bread shift, Ringers' tower) -- accepted as built, the user chose "collapse fix everywhere" and Tier 1 has no one-power rule; felling a building is loud -- flagged for the play test -- cost if wrong: one pass per director (stone hideouts, or the crew leaves before a fall).
- R-T5 (controller): the Bishop's refuges place him without _take_inside, so a refuge's fall still drives him out alive -- he is not "held inside" in the user's wording -- cost if wrong: a one-line change in bishop_director.
- R-T6 (controller): test_sprite_art and test_capital_plots were fixed in Task D for the new gpt_trial_platform set (V8.5) -- cost if wrong: none.
- R-T7 (controller, Task B NEEDS_CONTEXT): two stalls per place, five places, four drawn per night, Temple road minimum 16 kept (V5.1) -- three-stall loops do not fit Aldermere -- cost if wrong: a new search (smaller legs or a shorter road).
- V10.1 (controller): the first chat of a group is shorter than CHAT_SECONDS (STAGGER, V5.7) -- it desyncs the groups -- cost: the first stop of some groups is shorter.
- V10.2 (controller): Evernight and Blight pass no longer over suspects (the shield and keeps_alive are gone) -- the user removed the shield; the Veil gate route still passes -- cost: a Veil night may kill innocents the old way spared.
- V10.3 (controller): the _fightable guard c5ff5465 was reverted (3eca5727) -- a pre-existing bug (Usurper checksums are identical without it) and the guard flips expel_inquisitor_dominion_play_2/3 won->lost, so Expel's Dominion route needs its own rework -- fixed on feat/staging by 169ce989, which this branch merged at landing -- cost: none after the merge.
- V10.4 (controller): V7.1 stands (SWORN_YARD_CLEAR 0.6, plan 1.7) -- no point 1.7-2.2 from Brask clears his drill (the Watch House fills the north side) -- cost: a night Doom on a drill man may take a sworn man too (one extra kill, no rule break). V7.5 stands, with the per-look re-check of Oren's crossing added in the fix round.
- V10.5 (controller): the one-power rule's exceptions are the user's alone, so the Mask's deaths no cast claims were fixed, not ruled out (V4.13) -- cost: a shared person.gd path, each moved row explained.
- V10.6 (user, 2026-12-10): the council resists Madness (V7.23); (controller) madmen pass over it (V7.24).
- V10.7 (user, 2026-12-11): Oren never leaves the walls (V7.30); the Decree and Passage losses after one more bot round, and the Dominion losses after one Dominion round, are accepted exceptions V7.31-V7.40.
- V10.8 (user, 2026-12-12): the compelled-Eye hole was fixed before landing (V4.14); the Hunt median rule is dropped for Hunts (the Expel session, staging aff4d260).
- Not ruled, for the play test: an Eye already unmasked and led out by a compulsion wards the other only if the other's group saw it, and a masked Eye who did not see can be stopped by a second compulsion (not probed).

### Spec §7, the questions with the picks built

1. The Mask's second cost (the walk-out 60 s sooner): built as the spec's pick (b), warn only when an Eye's group sees the death (WARN_NEEDS_SIGHT = true) -- the user's answer (R-T1).
2. The two added Mask rules (a stopped masked Eye warns the other; runners warded against the warning kind): kept.
3. Sworn men per rival: 2.
4. The vote: 4:00 into the night (VOTE_AT 240), early when ready.
5. The council meets at the Watch House door, in the open.
6. Fewer than three free councillors loses at once, with DO NOT KILL tags at three.
7. The collapse fix everywhere, with DO NOT DESTROY tags.
