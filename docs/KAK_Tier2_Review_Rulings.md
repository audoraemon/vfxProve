# KAK Tier 2 review -- rulings

One line each: what -- why -- cost if wrong. Numbered V1, V2, ... (controller rulings R-T1, R-T2 are in the plan's ledger and are copied in at landing).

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
