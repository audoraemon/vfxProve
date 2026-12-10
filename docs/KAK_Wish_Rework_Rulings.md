# KAK Wish Rework: rulings, routes and open questions

Spec: `docs/superpowers/specs/2026-12-05-kak-wish-rework-design.md`. Plan: `docs/superpowers/plans/2026-12-05-kak-wish-rework.md`.
Branch `feat/wish-rework` (WR-0 to WR-10 merged; WR-11 is the proof prep). Each Tier 1 night now hears two of its mission's own five wishes
(all five families switched on in `MissionWishes.ENABLED`) and nothing from the ordinary pool; Tier 2-5 nights hear exactly what they did.

Contents: 1 Final routes table. 2 Unproven or failed pairs. 3 Rulings C1-C16. 4 Groundwork (WR-1 to WR-4). 5 The five missions (WR-5 to WR-9).
6 What the player sees (WR-10). 7 Proof prep (WR-11). 8 Open questions.

## 1. Final routes table (wish x god)

`Y` = proven by `tools/dev/wish_gate.sh` (the mission's board night, the wish forced and pursued with the wish route, the god ascending up to 60 s
after the win, seeds 1-3: the main objective won and the wish granted on 3/3) and claimed in the wish's `routes` (a night whose loadout cannot reach
a claimed set never draws it). `-` = not claimed: either not proven (numbers in section 2) or impossible by design. `Y*` = proven on special seeds.
Source: `tools/dev/wish_claims.gd` (the claims the gate plays) and the task reports WR-5..9. The proof also runs on GitHub (section 7).

| Mission | Wish (id) | Ruin | Death | Veil | Passage | Decree | Dominion |
|---|---|---|---|---|---|---|---|
| Warning | Unheard Omen (`unheard_omen`) | Y | Y | Y | Y | Y | Y |
| Warning | Sacred Mercy (`sacred_mercy`) | Y | Y | Y | Y | Y | Y |
| Warning | A Father's Return (`fathers_return`) | - (2/3) | Y | Y | Y | Y | Y |
| Warning | Eyes of the Crown (`eyes_of_the_crown`) | Y | Y | Y | Y | Y | Y |
| Warning | Peaceful Streets (`peaceful_streets`) | Y | Y | Y | Y | Y | Y |
| Tribute | A Poor Man's Fortune (`poor_fortune`) | Y | Y | Y | Y | Y | Y |
| Tribute | The Corrupt Collector (`corrupt_collector`) | - | - | Y | Y | - | Y |
| Tribute | The Merchant's Plea (`merchant_plea`) | Y | Y | Y | Y | Y | Y |
| Tribute | Broken Authority (`broken_authority`) | Y | Y | Y | Y | Y | Y |
| Tribute | Bloodless Rebellion (`bloodless_rebellion`) | Y | - (no kill-free route) | Y | Y | - (0/3) | Y |
| Harvest | Bread for the Poor (`bread_for_the_poor`) | Y | Y | Y | Y | Y | Y |
| Harvest | The Rival Miller (`rival_miller`) | Y | Y | Y | Y | Y | Y |
| Harvest | The Farmer's Prayer (`farmers_prayer`) | Y | Y | Y | Y | Y | Y |
| Harvest | The Crown Shall Starve (`crown_shall_starve`) | Y | Y | Y | Y | Y | Y |
| Harvest | An Unseen Famine (`unseen_famine`) | - (0/3) | Y | Y | Y | Y | Y |
| Lamb | No One Left Behind (`lamb_friend`) | Y | Y | Y | Y | Y | Y |
| Lamb | A Silent Departure (`lamb_silent`) | - (1/3) | Y | Y | Y | - (1/3) | Y |
| Lamb | Shelter of the Forgotten (`lamb_shelter`) | Y | Y | Y | Y | Y | Y |
| Lamb | The Merciful God (`lamb_merciful`) | - (by design) | - (by design) | Y | Y | - (0/3) | Y |
| Lamb | Freedom from Fear (`lamb_fearless`) | Y | Y | Y | Y | Y | Y |
| Prayers | Answer My Prayer (`answer_my_prayer`) | Y | Y | Y | Y | Y | Y |
| Prayers | The Hidden Faith (`hidden_faith`) | Y | Y | Y | Y | Y | Y |
| Prayers | Divine Proof (`divine_proof`) | Y | Y | Y | Y | Y | - (no wonder power) |
| Prayers | Shared Devotion (`shared_devotion`) | Y* | - (2/3) | - (1/3) | Y* | - (2/3) | Y* |
| Prayers | The Abandoned Soul (`abandoned_soul`) | Y | Y | Y | Y | Y | Y |

Counts: 25 wishes x 6 gods = 150 cells; 134 claimed (Y), 16 not claimed. (Y* = seeds 2, 9, 10, where the night has three doubters; see section 2.)

## 2. Every unproven or failed pair

Not claimed (a night whose loadout leaves only these gods is not drawn the wish; `WishBook.routable`):

| Mission / wish | God | Result | Why, what was tried |
|---|---|---|---|
| Warning / A Father's Return | Ruin | 2/3 (seed 3 lost the night) | the keeper route (stop the keeper, the father hands on) is not stable under Smite/Ember |
| Tribute / The Corrupt Collector | Ruin, Death, Decree | not claimed (the routes list Veil's blight, Passage's skylift and Dominion's whisper only) | a kill fails the wish; Ruin, Death and Decree have no kill-free way to send him off |
| Tribute / Bloodless Rebellion | Death | no kill-free route | Raise's dead kill |
| Tribute / Bloodless Rebellion | Decree | 0/3 | Leaving Is Prohibited laid over each next door: the crown secures its quota before enough doors are sealed (`tax.gd` `_seal_ahead` stays as the try) |
| Harvest / An Unseen Famine | Ruin | 0/3 | Smite is loud: the alarm reaches Local Emergency before the win (the wish is unseen by rule) |
| Lamb / A Silent Departure | Ruin | 1/3 | tried by hand on seeds 1-3 |
| Lamb / A Silent Departure | Decree | 1/3 | tried by hand; no reliable unseen route |
| Lamb / The Merciful God | Ruin, Death | N by design | the god can only kill the hunters; the wish is a no-kill |
| Lamb / The Merciful God | Decree | 0/3 | no seal-only kill-free policy written |
| Prayers / Divine Proof | Dominion | N by design | whisper and discord make no wonder (`PrayersBoardDirector.WONDERS`) |
| Prayers / Shared Devotion | Death | 2/3 | proven on three-doubter seeds 2, 9, 10 only; not tuned |
| Prayers / Shared Devotion | Decree | 2/3 | same |
| Prayers / Shared Devotion | Veil | 1/3 | same |

Proven only off the gate's default seeds: Shared Devotion is never heard on seeds 1 and 3 (two doubters), so its gate runs on seeds 2, 9, 10
(Ruin, Passage, Dominion 3/3) and its `wishes_t1.tsv` row uses seed 2. Each "?" cell in the spec that was tried by hand and passed (Starve and
Famine with Death, Famine with Decree, Peaceful Streets with Decree, L4 with Veil, L2 with Death/Veil, Bloodless with Veil/Ruin) is now `Y`.

## 3. Controller rulings C1-C16 (summary)

- C1: the user accepted every recommendation in spec section 12 (WR-Q1..WR-Q14).
- C2: per-task checks are focused suites and the touched references (through `heavy.sh --slots=3`); the whole suite and every reference run on GitHub at landing.
- C3 (user): land the groundwork (WR-0..WR-4) on staging before the mission tasks; WR-4 keeps every Tier 1 night hearing its old wishes until its mission task switches the five on.
- C4 (user): the Tier 2 plan-2 missions write their candidate wishes in the eight types.
- C5 (user): every failed or unanswered wish shows one plain reason line on the results (`Wish.why_not()`, WR-10).
- C6 (user): the wish proof runs on GitHub (`run_wish_gates` in `kak-checks.yml`, WR-11).
- C7: the audit lives at `tools/dev/wish_audit_base.tsv`, not under `tools/dev/refs/` (the refs tools read every `refs/*.tsv` as references). Later tasks write audit diffs beside it; `wishes_t1.tsv` (real reference rows) stays in `refs/`.
- C8: WR-1 keeps the ten old Tier 1 wishes at `min_tier` 1; WR-4 moves them to 2 as each mission's five switch on (C3); WR-Q1 keeps them for the Tier 1 Hunt.
- C9: Tier 1 board rows that hear brother, family_out, neighbours or priest move in WR-2 as well; every row (any tier) that heard a rewritten wish is re-recorded in WR-2; a sample of 20 Tier 1 rows plus all Tier 2-5 rows stay exact.
- C10: `civ_traits_religious_night_relic_play_1` flipped (won to relic_kept, seed 1) and is accepted: chaotic drift from family_out's gate run, bot out of doom; seeds 2-3 win.
- C11: WR-3 guards wish payouts only; the main objective's reward on a replayed seed is not ledgered (outside this spec).
- C12: after WR-4, one small fix task: 64-id eviction, save round-trip, an old save without `banked_wishes`, results' `descend` block shows the filtered earned/kept, `report()` maps held on a non-ascended night to lost. `DescendState.bank()` has no caller (`bank_test` is used): note only.
- C13: the WR-4 review's fix round: fallback picks re-checked with `compatible()`; `keep_alive` binds a Quarry or a person list; `wish_gate` exits non-zero on 0 claims; anchored id grep; `close()` checks pending deed wishes; Tier 1 ids pinned on seeds 1-3, bind-fails tests.
- C14: every mission task overrides `MissionDirector.appointed()` for its director and tests that it holds every appointed person.
- C15: every wish overrides `Wish.why_not()` with one plain reason line per fail or unanswered case, each tested.
- C16: the board does not know the god (it is chosen after the card), so the Tier 1 card's wish row picks with the mission's allowed powers; a god whose loadout the routes filter narrows may hear a different wish than the card named. The plate's fallback note says so. Accepted for now.

## 4. Groundwork

### WR-1: eight types on every wish (no behaviour change)

- `WishDef.kind` is gone. `WishDef.make(id, text, category, reward, runner, ...)` takes the type, one of `WishDef.CATEGORIES`; every def has one. `for_trait()` takes the trait id, the plate's words and the shadows.
- The 18 ordinary wishes are retagged per spec section 3.2 (moneylender, watchtower, barn: malice; tax_collector, informer, sergeant, zealot: vengeance; child, heretic, family_out: salvation; brother, bully, pressed: freedom; sign, family, neighbours, priest: devotion; bailiff: prosperity). The 18 trait wishes keep the category Trait Wishes gave them.
- `WishDef.type_name()` is the category capitalised ("Salvation") for the screens.
- `min_tier` is not moved here (C8). `pool()` and `pool_for(1..5)` keep their order and lists (`tests/test_wish_types.gd`).

### WR-2: outcome only (needs dropped, four wishes rewritten)

- `WishDef.needs` is gone; `with_how(how)` takes one argument; `WishDef.routes` (array of power-key sets) is empty for every old wish. `WishBook.routable(d, powers)` replaces `grantable()`: no routes, or an empty (unknown) loadout, or one whole set inside `powers`. A Ruin/Death loadout now hears the four former whisper wishes.
- Brother and family_out (MercyWish): a member is out when he escapes (`Crowd.escaped`, or the runner escapes him at a gate while whispered or frightened) or stands outside the walls (`Walls.outside()`) for `OUT_HOLD` 1.0 s. A frightened member (PANIC, SHELTER, FLEE) is aimed at the nearest of `exits()` every `RETARGET` 0.5 s and escapes at once at a gate.
- Neighbours and priest (NeighboursWish): a cast within `SEE` (4.0) of a neighbour out of doors is a wonder he saw; after `SETTLE` 1.5 s he believes if his health is no lower than at the cast (a neighbour hurt earlier by something else can still believe). One who dies fails the wish.
- Pinned in `tests/test_wish_kinds.gd` (`CHOSEN`): the people each of the four chooses on seeds 1-5.

### WR-3: the wish lifecycle

- `Wish.held()`, `state_name()` (open, held, granted, failed), `source_id()` = "seed:mission:wish". `WishDef` gains `keep`, `at_win`, `title`, `mission_id`.
- `Descent.ledger` (source id to state and reward), written on DONE and FAILED, in `close()` and by `_sync()`; `close(rules)` grants held keep wishes on an ascent (idempotent). `Mission._on_over` closes the descent. The results rows gain `type`, `source` and the states granted, held, failed, unanswered.
- Save guard: `DescendState.banked_wishes` and `GodSlot.banked_wishes` (the last 64 ids): a replayed seed pays a wish once (C11: the main reward is not ledgered).

### WR-4: the mission-wish framework

- `MissionWish` (`bind()` after the director's setup), `MissionWishes` (`pool`, `has`, `find`, `ranked`, `pick`, `compatible`, `register_for_test`), the shared runners `AtWinWish` (no_toll, unseen, no_pursuer), `KeepPlaceWish`, `KeepQuarterWish`, `KeepAliveWish`, and `MissionDirector.appointed()`.
- `pick()` is the first of the ranked list (shuffled by `seed ^ MISSION_SALT`) and the first after it compatible with it (a different type, not two keep wishes, no `shadows`). `Descent.hear()` chooses before the director's setup (reserving the wisher) and binds after it; a failed `bind()` falls back down the ranked list with a plate note, never taking a person the director appointed.
- Tooling: `--wishes=<id,..>`, `--wish-route`, `--ascend-after=<s>` in `behaviour_check.gd`; `tools/dev/wish_claims.gd`; `tools/dev/wish_gate.sh`.

## 5. The five missions

All five: ten of the old Tier 1 wishes moved to `min_tier` 2 (C8); each runner has `why_not()` (C15) and each director `appointed()` (C14); each mission's own policy steps run with `ctx.wish_route` only, so no existing route changes.

### WR-5: the Warning (`warning`)

- Wishes: Unheard Omen, Sacred Mercy, A Father's Return, Eyes of the Crown, Peaceful Streets (never both keep wishes). Tests that pinned the old ten on the Warning switch the family off with `register_for_test("warning", [])`.
- `StarfallDirector` accessors (read-only): `watchman(i)`, `star_ready(i)`, `at_post(i)`, `star_stopped(i)`, `star_running(i)`, `carrying(p)`, `released(p)`, `post_of(i)`, `appointed()` (watchmen, messengers, the held keeper; empty until the first step appoints them).
- The watchmen are appointed in the director's first step, after `bind()`: `WatchmanWish.bind()` only draws the star (its own RNG, from stars not yet stopped); the man is read on the first look after the setup. A star the town gave nobody fails the wish.
- A Father's Return: granted when the father is alive, `released(p)` and within `HOME_REACH` of his door. The runner re-aims him every 0.5 s unless a power holds him and lets go while he carries a warning. Some posts lie within 1.5 of the father's door; he is still not released at his post, so nothing is free at the draw.
- Eyes of the Crown: granted if the star is stopped before it ever runs; failed the moment it runs.
- Peaceful Streets: the ring is round the drawn post; Smite on the gate's watchman hits the gate, so Ruin's policy aims off the wall.
- Policy (`warning.gd`): the marked man first; the keeper route with a wait (up to 12 s) while the father is near the keeper; Passage slack.
- No existing Warning reference moved (the 27 `god_t1_warning`, `warning_b_play`, `starfall_toll` rows match with the wishes heard).

### WR-6: The King's Tribute (`tax_collector`)

- Defs: `poor_fortune` A Poor Man's Fortune (Prosperity, keep, 10), `corrupt_collector` (Vengeance, deed, 15), `merchant_plea` (Prosperity, keep, 10), `broken_authority` (Malice, deed, 15), `bloodless_rebellion` (Freedom, keep after the win, 15). Never paired: the three keep wishes; the two prosperity wishes.
- Runners: `DebtorWish` (T1, T3), `CollectorWish` (`abandon`, `stopped`: T2, T4), `KeepAliveWish` with `after_win` and group `collectors` (T5; `held()` reads `rules.main_done` live).
- `TributeDirector` reads: `collected(s)`, `due(s)`, `harmed_lost(s)`, `removed_alive(q)`, `secured_by(q)`, `appointed()` (the three collectors); `_lost_why` and `_secured_by` are records only.
- A Poor Man's Fortune: the house is the last door of a drawn collector's drawn round (never a first door). OPEN while a living collector still has it ahead; HELD when none does; FAILS when its coin enters a satchel or the house is harmed.
- The Merchant's Plea: none of the nine debtor houses has a shop art tag on Aldermere, so the merchant is the richest house (15 coin); between the two 15-coin houses, the one no collector knocks at first. A shop-tagged house would be taken first (`DebtorWish.SHOP_TAGS`).
- The Corrupt Collector: granted when removed alive (out of the walls, sent home sick, body freed); failed when he dies or reaches the Treasury. Broken Authority: granted when the marked collector is removed by any means or reaches the Treasury empty-handed; failed when he secures coin.
- `behaviour_check._deed_open()` also keeps a gate run going while a keep wish is open and not held (a debtor's house still due after the win).
- Policy (`tax.gd`): marked collector first; collectors due at a kept house first; a kept house is never the target of Ember or Blight; Veil blights the corrupt collector (every collector for Bloodless); no kills for Bloodless or the corrupt one; Dominion keeps its Discord for the kept door.
- Proof: 23/23 pairs 3/3. `god_gate --only=tax` 6/6, none lost 1/1, idle max 20 s. 21 `god_*_tax_board` rows re-recorded (flips 0), five wish rows.

### WR-7: The Broken Harvest (`spoiled_harvest`)

- Defs (built once, so the pick, fallbacks and `Descent` compare by identity): Bread for the Poor (Salvation, keep, 10, `KeepPlaceWish` `poor_house`), The Rival Miller (Ambition, deed, 15, `RivalWish`), The Farmer's Prayer (Prosperity, keep, 10, `KeepPlaceWish` `granary`), The Crown Shall Starve (Malice, keep, 15, `ReserveWish`), An Unseen Famine (Malice, at-win, 15, `AtWinWish` `unseen`). The two Malice wishes shadow each other.
- `HarvestBoardDirector`: `granaries()`, `secured()`, `attainable()`, `ruined(s)` (rot begun, or fell, burned or rotted; the Harvest's Blight never blights the building, so `structure_blighted` alone cannot see it), `appointed()`.
- The granaries are houses the director took. The poor house is the nearest dwelling to a granary's door within 6.0 that is no granary; a granary with no free dwelling is skipped; none at all fails the bind (R5).
- The Farmer's Prayer fails on harm to the granary or `ruined()`; a stopped carter, lost sacks or grain stopped by seal, out, fright or sickness leave it held.
- The Rival Miller: `RivalWish extends GoneWish` (`from: "miller"`; `Walls.outside` counts). The mill harmed, or the miller dead, turned or set down beyond the walls, grants it.
- The Crown Shall Starve: held while `secured() == 0`, failed by the first secure, granted at once when `attainable() == 0`; the bind fails when a load is already secured or nothing is attainable. It tags nothing but the wisher.
- Policy (`harvest.gd`): every god spares the farmer's granary and the granary beside the poor house; the miller is pursued once the main is won (Ruin smite or ember, Death mark, Veil blight or doom, Passage skylift led along his road, Decree breath, Dominion whisper or discord); Crown Shall Starve: Veil dooms and Dominion whispers out the carter with a load nearest the Citadel before the granaries get the cooldown; Veil with a granary spared blights the others at once.
- Proof: 29/29. `god_gate --only=harvest --board` 6/6, none lost 1/1, idle max 26 s. Eight moved rows re-recorded.

### WR-8: The Lost Lamb (`lost_lamb`)

- Defs: L1 No One Left Behind (`lamb_friend`, MercyWish `follow`), L2 A Silent Departure (`lamb_silent`, AtWinWish `no_toll`), L3 Shelter of the Forgotten (`lamb_shelter`, KeepPlaceWish `shelter`), L4 The Merciful God (`lamb_merciful`, KeepAliveWish on `pursuers()`), L5 Freedom from Fear (`lamb_fearless`, AtWinWish `no_pursuer`). L1 and L5 (both Freedom) and L3 and L4 (both keep) are never paired.
- `LambBoardDirector`: `acolyte()`, `hide_spot()`, `pursuers()` (the spec's `hunters()` clashes with `EscortDirector.hunters`), `pursuing()`, `seized()`, `appointed()` (the acolyte, wardens, patrolmen, investigator and searchers). `pursuing()` is the investigator set out and still looking (not held, blind, confused, indoors, sent off or dead); searching doorways is not pursuit.
- The friend (any faith) is set down within 1.5 of the hiding place, follows 1.0 behind the acolyte (re-aimed every 0.5 s, standing within 1.6), waits at his door while the acolyte hides indoors (he does not go inside), leaves with him when within 3.0, else walks on to the way out he took. Fails when the friend dies or the acolyte is dead or taken back first.
- `no_toll` reads the town's bell (`alarms.bell_rung`) as well as the Lantern: the Lamb has a bell and no Lantern.
- Policy (`lamb.gd`): friend and shelter sparing; Veil blight-only and Passage seizer-lift for the Merciful God; Passage waits for the friend.
- Proof: 22/22 pairs 3/3. `god_gate --only=lamb` 6/6, none lost 3/3, idle max 42 s (before the routes edit; re-run from the refs rows: ruin, death, veil, passage, decree PASS 3/3). 21 `god_t1_lamb` board rows re-recorded (all 3 none rows lost, 18 play rows won, no flips).

### WR-9: First Prayers (`first_prayers`)

- Defs: `answer_my_prayer` (Salvation), `hidden_faith` (Devotion, keep), `divine_proof` (Ambition), `shared_devotion` (Devotion), `abandoned_soul` (Reunion).
- `PrayersBoardDirector`: read-only `believed(p)`, `report_started()`, `shrine()`, `appointed()` (guards, doubters, afraid, brothers) and the signal `signed(people, at)`, emitted where `_wonder()` marks doubters answered. A death is a wonder (it answers doubters at its body), so one death seen by two doubters at once is "one wonder" for Divine Proof.
- `CandidateWish` modes: `one` (`who` "afraid": one of the two, drawn from the wish's RNG; "lost": the doubter farthest from the door), `group`, `count` (5). Failed: the candidate dead or taken to the Temple (`Need.LOST`); fewer than two doubters still wanting a sign; fewer than five who can still pray. `HiddenFaithWish` is a `KeepPlaceWish` (shrine, report rule) with its own `why_not()`.
- `bind()` of Shared Devotion fails on a two-doubter night (four candidates): the next candidate is heard and the plate says "five of the poor are not in need tonight: another prayer is heard".
- Divine Proof routes: the seven wonder powers of `PrayersBoardDirector.WONDERS`, one set each: never drawn on Dominion's starters. Shared Devotion routes: smite, ember, skylift, windfall, whisper, discord.
- Policy (`prayers_board.gd`): free the marked afraid first; Decree's breath placed beside the brother so the freed man does not walk through it; Divine Proof casts only where two unsigned doubters see it; the lost doubter weighs more; Shared Devotion frees both afraid.
- Proof: P1, P2, P5 6/6 gods; P3 5/5 (not Dominion); P4 on three-doubter seeds. God gate (from the refs rows): board play 6/6 won on seeds 1-3, none lost 3/3, idle max 40 s. 7 prayers rows re-recorded.

## 6. What the player sees (WR-10)

- `Wish.why_not()`: base "The one who prayed died" (wisher gone) or "It was not done" (open) / "It can no longer be done" (failed); every mission wish overrides it (C15). The results show it on a failed or unanswered row (fallback "Unanswered").
- `Descent`: `HELD_BANNER` "A WISH IS HELD", emitted once when a keep wish turns held after being seen not held.
- `MissionBoard`: `mission_wish_defs()` and `mission_wish_row()` on the Tier 1 card, picked with the mission's own powers (C16); `trait_block()` shows it in Wish blue when there is no trait row.
- `Hud`: held state with a hollow tick and HELD; "Title (Type): text (+N)" for mission wishes; `wish_summary()` "Wishes: K granted, H held of N" only when H > 0, so no signature or reference changed.
- `ResultsScreen`: rows `[label, value, mark, note, type]`, the type drawn dim after the label.

## 7. Proof prep (WR-11)

- GitHub: `kak-checks.yml` has the `run_wish_gates` input (boolean, default false) and the `wish_gates` job: one shard per family (warning, tax_collector, spoiled_harvest, lost_lamb, first_prayers), `kak_checks.sh wishgate <family>` runs `tools/dev/wish_gate.sh --only=<family> --seeds=1,2,3`; any pair not granted 3/3, or a family that played nothing, fails the job and so the run. `kak-tools/ci.sh` cannot pass inputs (a push to `ci/<branch>` runs the suite and references only), so start it by hand: `gh workflow run kak-checks.yml --repo audoraemon/vfxProve --ref ci/feat-wish-rework -f run_wish_gates=true` (after `ci.sh` has pushed the branch; the run's concurrency group is per ref, so a dispatch on the same ref cancels a push run that is still going: dispatch it after that one ends, or on its own).
- `tests/test_mission_wishes.gd` `_starters_hear_two`: with each of the six starter loadouts (`GodTree.keys_for(type, 1)`), every family's `pick()` over nights 1-50 gives exactly two compatible wishes.
- The wish audit (`tools/dev/wish_audit.sh`) re-run as `tools/dev/wish_audit_wr11.tsv`; Tier 2-5 rows equal `wish_audit_wr2.tsv`.

## 8. Open questions

1. C16, the card against the god: the card names a pair for the mission's powers; the night hears the pair for the player's loadout, which can differ. Show the row per god, or pick independent of powers?
2. Ruin on An Unseen Famine is 0/3 (Smite is loud). Drop the wish for Ruin starters (as now), or give Ruin a quiet route?
3. Ruin on A Father's Return is 2/3 (seed 3 lost the night). The keeper route is not claimed for Ruin.
4. Decree has no kill-free Merciful route: no seal-only policy was written for The Merciful God (0/3), nor for Bloodless Rebellion (0/3); A Silent Departure (1/3) and The Corrupt Collector have no Decree route either.
5. The Crown Shall Starve tags nothing but the wisher: the player is told no place or person to guard. Add a tag (the carters? the granaries?) or accept?
6. The Merciful God's friend waits at the door: when the acolyte hides indoors, the friend does not go in (L1). Should he follow indoors?
7. HUNTER tags clutter: `KeepAliveWish` tags every hunter "HUNTER" on The Lost Lamb. Tag only the investigator?
8. `pick` ignores `--seed`: a scripted `--board` run uses `Descent.seed_for(descend.night, id)` and `descend.night` is 0, so the scripted rows hear one pair per loadout (seeds only vary the town). The other wishes are heard only forced (`--wishes=`) or on other nights; a play test across nights is the real check.
9. C11: the main objective's reward on a replayed seed is not ledgered; only wish payouts are guarded.
10. Shared Devotion is proven on three-doubter seeds only (seeds 1 and 3 hear two doubters). Death, Decree and Veil failed it (2/3, 2/3, 1/3): tune, or leave them out?
11. The card can name Shared Devotion on a night with two doubters; the night falls back with a plate note (spec 8.5 accepts this).
12. The hollow tick for a held wish is a thin blue tick; a designer may want another glyph.
13. Two `prayers_toll_*` rows print FLIP with matching checksums (a stale outcome column); not touched.

## 9. Shared Wish Pool (SP-1: the merged data)

Spec `docs/superpowers/specs/2026-12-07-kak-shared-wish-pool-design.md`, plan `docs/superpowers/plans/2026-12-07-kak-shared-wish-pool.md`.

- Ruling: the pool is `WishPool.all()` (the 18 ordinary wishes, then each family's remaining defs), 41 wishes: 24 general, 17 mission-bound.
  `lamb_silent` and `bread_for_the_poor` are aliases only (`WishPool.ALIASES`); the Lamb and the Harvest have four wishes of their own.
- Ruling (P1): spec §13 binds: a wish's text is the wisher's own voice, never a win condition; the how-line carries the condition.
- Ruling (P2): each §13 text was checked against its runner's wisher and only the pronoun (and the relation it names) was fixed, so "my" stands
  only where the wisher is the one in need. Every mission wish's wisher is a random lay citizen (`Wish.choose()`), never the director's person
  the wish is about, so these changed: `peaceful_streets` "my street" to "our street"; `lamb_shelter` "my house, it is all I have" to "the
  widow's house, it is all she has"; `poor_fortune`, `merchant_plea`, `farmers_prayer` and `lamb_fearless` "my/me" to our poor neighbour's, the
  merchant's, the farmer's and "him"; `pressed` "my husband" to "my son" (`PressedWish`'s wisher is the parent, the pressed one the son).
  The rest of the §13 table stands as written.
- Ruling: town caps are read from the city's `structures()` with the same tests the runners use (`RuinWish.fits`, `RivalWish.MILLS`, the role
  `temple`), from `CityDef.soldiers()`, `gate_exits()` and, for clergy, `spawn_roles()` or `CitizenProfile.SHARES` (Aldermere deals by shares:
  one function per cap, `WishPool.town_cap()`). The bell is the mission def's `response_profile().bell`. No cap was left out; `test_wish_pool`
  checks each one the city claims against the live Town and Crowd, Aldermere and the Capital.
- Ruling: `WishPool.ranked()` takes an optional last argument `mission_id`, so a test's own list (`register_for_test`) can replace the pool for
  one mission's nights; without it the whole pool is shuffled, as the spec's signature.
- Ruling: `WishBook.pool_for()` no longer returns nothing for a Tier 1 family; the Descent's Tier 1 night still reads `MissionWishes.pool()`
  (the family's four or five) until SP-3, so the Lamb's and the Harvest's `--board` rows may move meanwhile.
- Ruling: until SP-2's runner modes land the new `house` place and the `soldiers` group do not bind, so the family suites drive the shelter,
  the hunters, the silent departure and the poor house through `tests/wish_legacy.gd` (the four old defs); SP-3 retires it.

### SP-3: one draw path in the Descent

- Ruling: `Descent.hear()` is the one path on every tier: `WishPool.ranked(wish_seed, tier, def.mission_tags, powers, caps, skip, def.id)` (caps from
  `WishPool.caps(def.id, def, City.current())`, the city the card reads through `def.city`; `test_wish_pool._caps_agree_card` asserts they agree on
  all 25 board missions), then `WishPool.pick()` for `TierBook.wishes(tier) - traits.size()`, or the forced list. `_mission_rest` became `_rest`;
  `hear_traits()` goes on down `_rest` for the late ordinary wishes, each compatible with every wish heard. `_order`, `_mission_night()` and the
  `pool_for()` calls are gone. On Tier 2-5 a pick the town cannot give is now replaced with a plate note, as on Tier 1 (spec §6.1 step 6).
- Ruling (P4): `_bind_mission()` passes `taken` (the other wishes' people and places, and the traits' claims) to `bind()`; `_bind_replacement()`
  passes its fuller list (wishes, director's reserved, appointed, reserved places).
- Ruling (P4): `KeepPlaceWish.why_not()` has its own `house` line, read from the def's label: "The widow's house was harmed" / "...was not kept
  whole to the end" (any other house label reads the same way; no label reads "the house").
- Ruling: `MissionWishes.ENABLED`, `has()`, `pick()`, `ranked()` and `MISSION_SALT` are removed; `find()`, `compatible()`, `register_for_test()` and
  `clear_test()` stay as forwards. The Tier 1 board card (`mission_wish_defs()`) reads the same `WishPool` draw (Tier 1 only until SP-5).
- Ruling: `--wishes=` resolves through `WishPool.find()` (aliases too) and works on any `--board` night, any tier.
- Ruling: the old pinned draws retire by decision (spec §10): M2's ten, M3's twelve, the older pool before Reckoning's and the trait suite's GOLDEN
  rows. `tests/wish_legacy.gd` is deleted; the Lamb and Harvest suites drive the real defs (`lamb_shelter`, `lamb_merciful`, `lamb_silent` and
  `bread_for_the_poor` through their aliases). Family suites pick through `Wishes.pick_family()` (the family's own list registered), so their
  "two compatible wishes" checks keep their meaning.

### SP-4: clash tags from the audit

- Audit: `tools/dev/wish_clash_audit.sh` over every Aldermere `--board` row of `tools/dev/refs/*.tsv` that the reference expects won, plus
  the five Tier 2 scenarios (their rows gained `--board`, which the probe needs: the probe fires on the held main win), 281 rows run,
  270 won (output: `tools/dev/wish_clash_audit_sp4.tsv`). Rows whose reference is a loss were skipped (they print no probe). The first 103
  rows are SP-0's seed-1 sample (run before SP-3; the probe flag leaves the checksum alone and no wish is heard on these runs, so SP-3
  cannot move them); the rest ran after. The script gained `--won-only` and `--skip=RAW,...`.
- Rule (spec §7.3): a condition broken on every won row, at least 3 won rows, gives the tag.
- Written from data: `bishop` + wakes_town, kills_soldiers (3/3); `heart_of_faith` + wakes_town, kills_soldiers (5/5); `crowns_bread` +
  wakes_town, kills_soldiers (4/4); `prisoner` + wakes_town, kills_soldiers (8/8); `festival` + wakes_town (3/3, alarm at Local Emergency or more).
  `broken_lanterns` also met the rule (wakes_town, kills_soldiers, 3/3) but is retired off the board, so it keeps its tags.
- Written from the goal (fewer than 3 won rows, no row expected won, or the tag is unprobeable): `heretic_hunt` kills_soldiers (the captain),
  `last_judgement` and `long_night` wakes_town + kills_soldiers (spec §7.2 first reading); `three_omens` and `feud` seen_goal (signs and a
  brawl exist to be seen). `trial` is not seen_goal (breaking two conditions of the trial needs no audience), `armoury` takes nothing
  (soldier deaths are likely but no row was won to confirm; the probe says nothing), `lantern_eye`, `mask`, `usurper`, `sermon` take nothing.
- Corrected §7.2 additions: warning, tax_collector, spoiled_harvest, lost_lamb, first_prayers, mask, usurper, trial, vigil_flame, procession,
  armoury, sermon, relic_run, lantern_eye, exodus: none.
- "Two thirds" list (broken on 2/3 or more, untagged, for the user): `feud` alarm 16/18 and soldier 12/18; `mask` alarm 12/18; `festival`
  toll 2/3 and soldier 2/3 (tagged wakes_town by alarm 3/3); `crowns_bread` toll 3/4 (tagged by alarm); `sermon` soldier 2/3 (3 rows only);
  `broken_lanterns` temple 2/3. Under 3 won rows (no tag possible from data): vigil_flame (2).
- No won row at all to probe: `armoury`, `last_judgement`, `long_night`, `heretic_hunt`, `lantern_eye` (their references are lost rows or
  not Aldermere board rows), tagged by goal as above.
- Test: `test_wish_pool._clash_table` holds every board mission's new tags to this table, `sacred_mercy` (burns_temple), `lamb_merciful`
  (kills_soldiers), `unheard_omen` (wakes_town), `unseen_famine` (wakes_town, seen_goal), that no general wish is eligible where its clash
  is carried (all 25 missions), and that no trait's `tags` use the three new words.

### SP-8: the proof table (probe and four confirms)

Runs on GitHub (workflow kak-checks.yml, run_wish_gates): probe 47763684613 (every type, 738 runs), confirms c1 47775347867, c2 47785859504, c3 47791338204, c4 47797454244 (each only the pairs still claimed). Cells are K/3 per run, `-` = not claimed in that run. Ruling P6: a pair stays proven only if it won 3/3 in the probe and in every confirm it took part in; the runs are not exact (hitstop runs on the wall clock), so a pair that flips is not a route to promise. Q6 route sets: a proven type's keys at the home tier (two at Tier 1, four at Tier 2), an old route set inside a proven type's keys kept.

Proven pairs: 83 of 246. UNPROVEN (out of all(), still found by find()/every()): zealot, informer, shared_devotion, sergeant, family, peaceful_streets, unheard_omen, watchtower.

| home | wish | type | probe/c1/c2/c3/c4 | proven |
|---|---|---|---|---|
| feud | barn | death | 0/-/-/-/- | no |
| feud | barn | decree | 0/-/-/-/- | no |
| feud | barn | dominion | 0/-/-/-/- | no |
| feud | barn | passage | 3/3/3/3/3 | yes |
| feud | barn | ruin | 3/2/-/-/- | dropped |
| feud | barn | veil | 0/-/-/-/- | no |
| feud | child | death | 3/1/-/-/- | dropped |
| feud | child | decree | 3/3/2/-/- | dropped |
| feud | child | dominion | 3/3/3/3/3 | yes |
| feud | child | passage | 1/-/-/-/- | no |
| feud | child | ruin | 1/-/-/-/- | no |
| feud | child | veil | 3/2/-/-/- | dropped |
| feud | zealot | death | 1/-/-/-/- | no |
| feud | zealot | decree | 1/-/-/-/- | no |
| feud | zealot | dominion | 0/-/-/-/- | no |
| feud | zealot | passage | 0/-/-/-/- | no |
| feud | zealot | ruin | 2/-/-/-/- | no |
| feud | zealot | veil | 3/2/-/-/- | dropped |
| first_prayers | abandoned_soul | death | 3/3/3/3/3 | yes |
| first_prayers | abandoned_soul | decree | 3/3/3/3/3 | yes |
| first_prayers | abandoned_soul | dominion | 3/3/3/0/- | dropped |
| first_prayers | abandoned_soul | passage | 3/3/3/3/3 | yes |
| first_prayers | abandoned_soul | ruin | 3/2/-/-/- | dropped |
| first_prayers | abandoned_soul | veil | 3/2/-/-/- | dropped |
| first_prayers | answer_my_prayer | death | 3/3/3/3/3 | yes |
| first_prayers | answer_my_prayer | decree | 3/3/3/3/3 | yes |
| first_prayers | answer_my_prayer | dominion | 3/3/3/0/- | dropped |
| first_prayers | answer_my_prayer | passage | 3/2/-/-/- | dropped |
| first_prayers | answer_my_prayer | ruin | 3/3/3/2/- | dropped |
| first_prayers | answer_my_prayer | veil | 3/0/-/-/- | dropped |
| first_prayers | divine_proof | death | 3/3/3/3/3 | yes |
| first_prayers | divine_proof | decree | 3/3/3/3/3 | yes |
| first_prayers | divine_proof | dominion | 0/-/-/-/- | no |
| first_prayers | divine_proof | passage | 2/-/-/-/- | no |
| first_prayers | divine_proof | ruin | 3/3/3/2/- | dropped |
| first_prayers | divine_proof | veil | 3/2/-/-/- | dropped |
| first_prayers | hidden_faith | death | 3/3/3/3/3 | yes |
| first_prayers | hidden_faith | decree | 1/-/-/-/- | no |
| first_prayers | hidden_faith | dominion | 0/-/-/-/- | no |
| first_prayers | hidden_faith | passage | 3/3/3/3/2 | dropped |
| first_prayers | hidden_faith | ruin | 3/3/3/2/- | dropped |
| first_prayers | hidden_faith | veil | 0/-/-/-/- | no |
| first_prayers | informer | death | 0/0/-/-/- | no |
| first_prayers | informer | decree | 1/2/-/-/- | no |
| first_prayers | informer | dominion | 0/0/-/-/- | no |
| first_prayers | informer | passage | 0/1/-/-/- | no |
| first_prayers | informer | ruin | 0/0/-/-/- | no |
| first_prayers | informer | veil | 1/0/-/-/- | no |
| first_prayers | shared_devotion | death | 0/-/-/-/- | no |
| first_prayers | shared_devotion | decree | 1/-/-/-/- | no |
| first_prayers | shared_devotion | dominion | 1/1/-/-/- | no |
| first_prayers | shared_devotion | passage | 1/1/-/-/- | no |
| first_prayers | shared_devotion | ruin | 1/1/-/-/- | no |
| first_prayers | shared_devotion | veil | 0/-/-/-/- | no |
| first_prayers | sign | death | 1/-/-/-/- | no |
| first_prayers | sign | decree | 3/3/3/3/3 | yes |
| first_prayers | sign | dominion | 3/3/3/0/- | dropped |
| first_prayers | sign | passage | 3/2/-/-/- | dropped |
| first_prayers | sign | ruin | 3/2/-/-/- | dropped |
| first_prayers | sign | veil | 3/2/-/-/- | dropped |
| lost_lamb | bailiff | death | 3/3/3/3/3 | yes |
| lost_lamb | bailiff | decree | 3/3/1/-/- | dropped |
| lost_lamb | bailiff | dominion | 3/3/3/3/3 | yes |
| lost_lamb | bailiff | passage | 2/-/-/-/- | no |
| lost_lamb | bailiff | ruin | 3/3/3/3/3 | yes |
| lost_lamb | bailiff | veil | 3/3/3/3/3 | yes |
| lost_lamb | lamb_fearless | death | 3/3/3/3/3 | yes |
| lost_lamb | lamb_fearless | decree | 2/-/-/-/- | no |
| lost_lamb | lamb_fearless | dominion | 3/3/3/3/3 | yes |
| lost_lamb | lamb_fearless | passage | 3/3/3/3/3 | yes |
| lost_lamb | lamb_fearless | ruin | 3/3/3/3/3 | yes |
| lost_lamb | lamb_fearless | veil | 3/3/3/3/3 | yes |
| lost_lamb | lamb_friend | death | 3/3/3/3/3 | yes |
| lost_lamb | lamb_friend | decree | 2/-/-/-/- | no |
| lost_lamb | lamb_friend | dominion | 3/3/3/3/3 | yes |
| lost_lamb | lamb_friend | passage | 3/3/3/2/- | dropped |
| lost_lamb | lamb_friend | ruin | 3/3/3/3/3 | yes |
| lost_lamb | lamb_friend | veil | 3/3/3/3/3 | yes |
| lost_lamb | lamb_merciful | death | 0/-/-/-/- | no |
| lost_lamb | lamb_merciful | decree | 0/-/-/-/- | no |
| lost_lamb | lamb_merciful | dominion | 0/-/-/-/- | no |
| lost_lamb | lamb_merciful | passage | 3/3/3/3/3 | yes |
| lost_lamb | lamb_merciful | ruin | 0/-/-/-/- | no |
| lost_lamb | lamb_merciful | veil | 0/-/-/-/- | no |
| lost_lamb | lamb_shelter | death | 3/3/3/3/3 | yes |
| lost_lamb | lamb_shelter | decree | 3/3/2/-/- | dropped |
| lost_lamb | lamb_shelter | dominion | 3/3/3/3/3 | yes |
| lost_lamb | lamb_shelter | passage | 3/3/3/3/3 | yes |
| lost_lamb | lamb_shelter | ruin | 3/3/3/3/3 | yes |
| lost_lamb | lamb_shelter | veil | 3/3/3/3/3 | yes |
| lost_lamb | tax_collector | death | 3/3/3/3/3 | yes |
| lost_lamb | tax_collector | decree | 3/3/3/3/3 | yes |
| lost_lamb | tax_collector | dominion | 0/-/-/-/- | no |
| lost_lamb | tax_collector | passage | 3/3/3/3/3 | yes |
| lost_lamb | tax_collector | ruin | 3/3/3/3/3 | yes |
| lost_lamb | tax_collector | veil | 3/3/3/3/3 | yes |
| mask | bully | death | 1/-/-/-/- | no |
| mask | bully | decree | 0/-/-/-/- | no |
| mask | bully | dominion | 0/-/-/-/- | no |
| mask | bully | passage | 3/3/3/3/3 | yes |
| mask | bully | ruin | 2/-/-/-/- | no |
| mask | bully | veil | 0/-/-/-/- | no |
| mask | priest | death | 1/-/-/-/- | no |
| mask | priest | decree | 1/-/-/-/- | no |
| mask | priest | dominion | 3/3/3/3/0 | dropped |
| mask | priest | passage | 3/3/3/3/3 | yes |
| mask | priest | ruin | 1/-/-/-/- | no |
| mask | priest | veil | 2/-/-/-/- | no |
| spoiled_harvest | crown_shall_starve | death | 3/3/3/3/3 | yes |
| spoiled_harvest | crown_shall_starve | decree | 3/3/3/3/3 | yes |
| spoiled_harvest | crown_shall_starve | dominion | 3/3/3/3/3 | yes |
| spoiled_harvest | crown_shall_starve | passage | 3/3/0/-/- | dropped |
| spoiled_harvest | crown_shall_starve | ruin | 2/-/-/-/- | no |
| spoiled_harvest | crown_shall_starve | veil | 3/3/3/3/3 | yes |
| spoiled_harvest | farmers_prayer | death | 3/3/3/3/3 | yes |
| spoiled_harvest | farmers_prayer | decree | 3/3/3/3/3 | yes |
| spoiled_harvest | farmers_prayer | dominion | 3/3/3/3/3 | yes |
| spoiled_harvest | farmers_prayer | passage | 3/3/3/3/3 | yes |
| spoiled_harvest | farmers_prayer | ruin | 3/3/2/-/- | dropped |
| spoiled_harvest | farmers_prayer | veil | 1/-/-/-/- | no |
| spoiled_harvest | moneylender | death | 0/-/-/-/- | no |
| spoiled_harvest | moneylender | decree | 0/-/-/-/- | no |
| spoiled_harvest | moneylender | dominion | 0/-/-/-/- | no |
| spoiled_harvest | moneylender | passage | 3/3/3/3/3 | yes |
| spoiled_harvest | moneylender | ruin | 3/2/-/-/- | dropped |
| spoiled_harvest | moneylender | veil | 0/-/-/-/- | no |
| spoiled_harvest | neighbours | death | 0/-/-/-/- | no |
| spoiled_harvest | neighbours | decree | 3/3/3/3/3 | yes |
| spoiled_harvest | neighbours | dominion | 3/3/3/3/3 | yes |
| spoiled_harvest | neighbours | passage | 3/3/3/3/3 | yes |
| spoiled_harvest | neighbours | ruin | 1/-/-/-/- | no |
| spoiled_harvest | neighbours | veil | 0/-/-/-/- | no |
| spoiled_harvest | rival_miller | death | 3/3/3/3/3 | yes |
| spoiled_harvest | rival_miller | decree | 3/3/3/3/3 | yes |
| spoiled_harvest | rival_miller | dominion | 3/1/-/-/- | dropped |
| spoiled_harvest | rival_miller | passage | 3/3/3/3/3 | yes |
| spoiled_harvest | rival_miller | ruin | 3/3/3/0/- | dropped |
| spoiled_harvest | rival_miller | veil | 3/3/3/3/3 | yes |
| spoiled_harvest | unseen_famine | death | 2/-/-/-/- | no |
| spoiled_harvest | unseen_famine | decree | 3/0/-/-/- | dropped |
| spoiled_harvest | unseen_famine | dominion | 3/3/3/3/3 | yes |
| spoiled_harvest | unseen_famine | passage | 3/0/-/-/- | dropped |
| spoiled_harvest | unseen_famine | ruin | 0/-/-/-/- | no |
| spoiled_harvest | unseen_famine | veil | 3/3/3/3/3 | yes |
| tax_collector | bloodless_rebellion | death | 0/-/-/-/- | no |
| tax_collector | bloodless_rebellion | decree | 1/-/-/-/- | no |
| tax_collector | bloodless_rebellion | dominion | 3/3/3/3/3 | yes |
| tax_collector | bloodless_rebellion | passage | 3/3/3/3/3 | yes |
| tax_collector | bloodless_rebellion | ruin | 3/3/2/-/- | dropped |
| tax_collector | bloodless_rebellion | veil | 0/-/-/-/- | no |
| tax_collector | broken_authority | death | 3/3/3/3/3 | yes |
| tax_collector | broken_authority | decree | 3/3/3/3/3 | yes |
| tax_collector | broken_authority | dominion | 3/3/3/3/3 | yes |
| tax_collector | broken_authority | passage | 3/3/3/3/3 | yes |
| tax_collector | broken_authority | ruin | 3/3/0/-/- | dropped |
| tax_collector | broken_authority | veil | 3/3/3/3/3 | yes |
| tax_collector | brother | death | 0/-/-/-/- | no |
| tax_collector | brother | decree | 0/-/-/-/- | no |
| tax_collector | brother | dominion | 3/3/3/3/3 | yes |
| tax_collector | brother | passage | 1/-/-/-/- | no |
| tax_collector | brother | ruin | 3/3/3/3/3 | yes |
| tax_collector | brother | veil | 0/-/-/-/- | no |
| tax_collector | corrupt_collector | death | 0/-/-/-/- | no |
| tax_collector | corrupt_collector | decree | 0/-/-/-/- | no |
| tax_collector | corrupt_collector | dominion | 3/3/3/3/3 | yes |
| tax_collector | corrupt_collector | passage | 3/3/3/3/3 | yes |
| tax_collector | corrupt_collector | ruin | 0/-/-/-/- | no |
| tax_collector | corrupt_collector | veil | 3/3/3/3/3 | yes |
| tax_collector | merchant_plea | death | 3/3/3/3/3 | yes |
| tax_collector | merchant_plea | decree | 3/3/3/3/3 | yes |
| tax_collector | merchant_plea | dominion | 3/3/3/3/3 | yes |
| tax_collector | merchant_plea | passage | 3/3/3/1/- | dropped |
| tax_collector | merchant_plea | ruin | 2/-/-/-/- | no |
| tax_collector | merchant_plea | veil | 3/3/3/3/3 | yes |
| tax_collector | poor_fortune | death | 3/3/3/3/3 | yes |
| tax_collector | poor_fortune | decree | 3/3/3/3/3 | yes |
| tax_collector | poor_fortune | dominion | 3/3/3/3/3 | yes |
| tax_collector | poor_fortune | passage | 3/3/3/3/3 | yes |
| tax_collector | poor_fortune | ruin | 3/2/-/-/- | dropped |
| tax_collector | poor_fortune | veil | 3/3/3/3/3 | yes |
| three_omens | heretic | death | 3/3/3/2/- | dropped |
| three_omens | heretic | decree | 2/-/-/-/- | no |
| three_omens | heretic | dominion | 3/3/3/3/3 | yes |
| three_omens | heretic | passage | 1/-/-/-/- | no |
| three_omens | heretic | ruin | 1/-/-/-/- | no |
| three_omens | heretic | veil | 1/-/-/-/- | no |
| three_omens | sergeant | death | 3/2/-/-/- | dropped |
| three_omens | sergeant | decree | 3/3/1/-/- | dropped |
| three_omens | sergeant | dominion | 2/-/-/-/- | no |
| three_omens | sergeant | passage | 3/3/2/-/- | dropped |
| three_omens | sergeant | ruin | 3/3/1/-/- | dropped |
| three_omens | sergeant | veil | 3/3/3/2/- | dropped |
| trial | family_out | death | 1/-/-/-/- | no |
| trial | family_out | decree | 0/-/-/-/- | no |
| trial | family_out | dominion | 3/3/3/0/- | dropped |
| trial | family_out | passage | 3/3/2/-/- | dropped |
| trial | family_out | ruin | 3/3/3/3/3 | yes |
| trial | family_out | veil | 0/-/-/-/- | no |
| usurper | pressed | death | 2/-/-/-/- | no |
| usurper | pressed | decree | 1/-/-/-/- | no |
| usurper | pressed | dominion | 3/0/-/-/- | dropped |
| usurper | pressed | passage | 1/-/-/-/- | no |
| usurper | pressed | ruin | 3/3/3/3/3 | yes |
| usurper | pressed | veil | 2/-/-/-/- | no |
| warning | eyes_of_the_crown | death | 3/0/-/-/- | dropped |
| warning | eyes_of_the_crown | decree | 3/0/-/-/- | dropped |
| warning | eyes_of_the_crown | dominion | 0/-/-/-/- | no |
| warning | eyes_of_the_crown | passage | 3/3/3/3/3 | yes |
| warning | eyes_of_the_crown | ruin | 2/-/-/-/- | no |
| warning | eyes_of_the_crown | veil | 3/3/0/-/- | dropped |
| warning | family | death | 0/-/-/-/- | no |
| warning | family | decree | 1/-/-/-/- | no |
| warning | family | dominion | 0/-/-/-/- | no |
| warning | family | passage | 2/-/-/-/- | no |
| warning | family | ruin | 1/-/-/-/- | no |
| warning | family | veil | 3/1/-/-/- | dropped |
| warning | fathers_return | death | 2/-/-/-/- | no |
| warning | fathers_return | decree | 3/0/-/-/- | dropped |
| warning | fathers_return | dominion | 0/-/-/-/- | no |
| warning | fathers_return | passage | 3/0/-/-/- | dropped |
| warning | fathers_return | ruin | 2/-/-/-/- | no |
| warning | fathers_return | veil | 3/3/3/3/3 | yes |
| warning | peaceful_streets | death | 0/-/-/-/- | no |
| warning | peaceful_streets | decree | 2/-/-/-/- | no |
| warning | peaceful_streets | dominion | 0/-/-/-/- | no |
| warning | peaceful_streets | passage | 3/0/-/-/- | dropped |
| warning | peaceful_streets | ruin | 2/-/-/-/- | no |
| warning | peaceful_streets | veil | 3/3/2/-/- | dropped |
| warning | sacred_mercy | death | 3/3/3/3/3 | yes |
| warning | sacred_mercy | decree | 3/1/-/-/- | dropped |
| warning | sacred_mercy | dominion | 0/-/-/-/- | no |
| warning | sacred_mercy | passage | 3/0/-/-/- | dropped |
| warning | sacred_mercy | ruin | 2/-/-/-/- | no |
| warning | sacred_mercy | veil | 3/3/3/3/3 | yes |
| warning | unheard_omen | death | 3/3/2/-/- | dropped |
| warning | unheard_omen | decree | 3/0/-/-/- | dropped |
| warning | unheard_omen | dominion | 0/-/-/-/- | no |
| warning | unheard_omen | passage | 2/-/-/-/- | no |
| warning | unheard_omen | ruin | 0/-/-/-/- | no |
| warning | unheard_omen | veil | 3/3/2/-/- | dropped |
| warning | watchtower | death | 0/0/-/-/- | no |
| warning | watchtower | decree | 0/0/-/-/- | no |
| warning | watchtower | dominion | 0/0/-/-/- | no |
| warning | watchtower | passage | 2/3/-/-/- | no |
| warning | watchtower | ruin | 0/0/-/-/- | no |
| warning | watchtower | veil | 0/0/-/-/- | no |

Dropped pairs (3/3 in the probe, lost a seed in a later run):

- barn (feud) x ruin: 3/2/-/-/-
- child (feud) x death: 3/1/-/-/-
- child (feud) x decree: 3/3/2/-/-
- child (feud) x veil: 3/2/-/-/-
- zealot (feud) x veil: 3/2/-/-/-
- abandoned_soul (first_prayers) x dominion: 3/3/3/0/-
- abandoned_soul (first_prayers) x ruin: 3/2/-/-/-
- abandoned_soul (first_prayers) x veil: 3/2/-/-/-
- answer_my_prayer (first_prayers) x dominion: 3/3/3/0/-
- answer_my_prayer (first_prayers) x passage: 3/2/-/-/-
- answer_my_prayer (first_prayers) x ruin: 3/3/3/2/-
- answer_my_prayer (first_prayers) x veil: 3/0/-/-/-
- divine_proof (first_prayers) x ruin: 3/3/3/2/-
- divine_proof (first_prayers) x veil: 3/2/-/-/-
- hidden_faith (first_prayers) x passage: 3/3/3/3/2
- hidden_faith (first_prayers) x ruin: 3/3/3/2/-
- sign (first_prayers) x dominion: 3/3/3/0/-
- sign (first_prayers) x passage: 3/2/-/-/-
- sign (first_prayers) x ruin: 3/2/-/-/-
- sign (first_prayers) x veil: 3/2/-/-/-
- bailiff (lost_lamb) x decree: 3/3/1/-/-
- lamb_friend (lost_lamb) x passage: 3/3/3/2/-
- lamb_shelter (lost_lamb) x decree: 3/3/2/-/-
- priest (mask) x dominion: 3/3/3/3/0
- crown_shall_starve (spoiled_harvest) x passage: 3/3/0/-/-
- farmers_prayer (spoiled_harvest) x ruin: 3/3/2/-/-
- moneylender (spoiled_harvest) x ruin: 3/2/-/-/-
- rival_miller (spoiled_harvest) x dominion: 3/1/-/-/-
- rival_miller (spoiled_harvest) x ruin: 3/3/3/0/-
- unseen_famine (spoiled_harvest) x decree: 3/0/-/-/-
- unseen_famine (spoiled_harvest) x passage: 3/0/-/-/-
- bloodless_rebellion (tax_collector) x ruin: 3/3/2/-/-
- broken_authority (tax_collector) x ruin: 3/3/0/-/-
- merchant_plea (tax_collector) x passage: 3/3/3/1/-
- poor_fortune (tax_collector) x ruin: 3/2/-/-/-
- heretic (three_omens) x death: 3/3/3/2/-
- sergeant (three_omens) x death: 3/2/-/-/-
- sergeant (three_omens) x decree: 3/3/1/-/-
- sergeant (three_omens) x passage: 3/3/2/-/-
- sergeant (three_omens) x ruin: 3/3/1/-/-
- sergeant (three_omens) x veil: 3/3/3/2/-
- family_out (trial) x dominion: 3/3/3/0/-
- family_out (trial) x passage: 3/3/2/-/-
- pressed (usurper) x dominion: 3/0/-/-/-
- eyes_of_the_crown (warning) x death: 3/0/-/-/-
- eyes_of_the_crown (warning) x decree: 3/0/-/-/-
- eyes_of_the_crown (warning) x veil: 3/3/0/-/-
- family (warning) x veil: 3/1/-/-/-
- fathers_return (warning) x decree: 3/0/-/-/-
- fathers_return (warning) x passage: 3/0/-/-/-
- peaceful_streets (warning) x passage: 3/0/-/-/-
- peaceful_streets (warning) x veil: 3/3/2/-/-
- sacred_mercy (warning) x decree: 3/1/-/-/-
- sacred_mercy (warning) x passage: 3/0/-/-/-
- unheard_omen (warning) x death: 3/3/2/-/-
- unheard_omen (warning) x decree: 3/0/-/-/-
- unheard_omen (warning) x veil: 3/3/2/-/-

### SP-8 (P7): the pooled proof table

Ruling P7 replaces P6: a pair is proven when it won >= 80% of every gate run it took part in (probe 47763684613, c1 47775347867, c2 47785859504, c3 47791338204, c4 47797454244). Pooled cells are wins/runs. Pairs kept: 115 of 246 (death 19, decree 14, dominion 17, passage 25, ruin 18, veil 22). UNPROVEN: informer, shared_devotion, family. The pairs are survivor-biased (only 3/3 pairs were re-run), so a pair with 3 runs rests on the probe alone.

| home | wish | death | decree | dominion | passage | ruin | veil | proven types |
|---|---|---|---|---|---|---|---|---|
| feud | barn | 0/3 | 0/3 | 0/3 | 15/15 | 5/6 | 0/3 | passage ruin |
| feud | child | 4/6 | 8/9 | 15/15 | 1/3 | 1/3 | 5/6 | decree dominion veil |
| feud | zealot | 1/3 | 1/3 | 0/3 | 0/3 | 2/3 | 5/6 | veil |
| first_prayers | abandoned_soul | 15/15 | 15/15 | 9/12 | 15/15 | 5/6 | 5/6 | death decree passage ruin veil |
| first_prayers | answer_my_prayer | 15/15 | 15/15 | 9/12 | 5/6 | 11/12 | 3/6 | death decree passage ruin |
| first_prayers | divine_proof | 15/15 | 15/15 | 0/3 | 2/3 | 11/12 | 5/6 | death decree ruin veil |
| first_prayers | hidden_faith | 15/15 | 1/3 | 0/3 | 14/15 | 11/12 | 0/3 | death passage ruin |
| first_prayers | informer | 0/6 | 3/6 | 0/6 | 1/6 | 0/6 | 1/6 | (none) |
| first_prayers | shared_devotion | 0/3 | 1/3 | 2/6 | 2/6 | 2/6 | 0/3 | (none) |
| first_prayers | sign | 1/3 | 15/15 | 9/12 | 5/6 | 5/6 | 5/6 | decree passage ruin veil |
| lost_lamb | bailiff | 15/15 | 7/9 | 15/15 | 2/3 | 15/15 | 15/15 | death dominion ruin veil |
| lost_lamb | lamb_fearless | 15/15 | 2/3 | 15/15 | 15/15 | 15/15 | 15/15 | death dominion passage ruin veil |
| lost_lamb | lamb_friend | 15/15 | 2/3 | 15/15 | 11/12 | 15/15 | 15/15 | death dominion passage ruin veil |
| lost_lamb | lamb_merciful | 0/3 | 0/3 | 0/3 | 15/15 | 0/3 | 0/3 | passage |
| lost_lamb | lamb_shelter | 15/15 | 8/9 | 15/15 | 15/15 | 15/15 | 15/15 | death decree dominion passage ruin veil |
| lost_lamb | tax_collector | 15/15 | 15/15 | 0/3 | 15/15 | 15/15 | 15/15 | death decree passage ruin veil |
| mask | bully | 1/3 | 0/3 | 0/3 | 15/15 | 2/3 | 0/3 | passage |
| mask | priest | 1/3 | 1/3 | 12/15 | 15/15 | 1/3 | 2/3 | dominion passage |
| spoiled_harvest | crown_shall_starve | 15/15 | 15/15 | 15/15 | 6/9 | 2/3 | 15/15 | death decree dominion veil |
| spoiled_harvest | farmers_prayer | 15/15 | 15/15 | 15/15 | 15/15 | 8/9 | 1/3 | death decree dominion passage ruin |
| spoiled_harvest | moneylender | 0/3 | 0/3 | 0/3 | 15/15 | 5/6 | 0/3 | passage ruin |
| spoiled_harvest | neighbours | 0/3 | 15/15 | 15/15 | 15/15 | 1/3 | 0/3 | decree dominion passage |
| spoiled_harvest | rival_miller | 15/15 | 15/15 | 4/6 | 15/15 | 9/12 | 15/15 | death decree passage veil |
| spoiled_harvest | unseen_famine | 2/3 | 3/6 | 15/15 | 3/6 | 0/3 | 15/15 | dominion veil |
| tax_collector | bloodless_rebellion | 0/3 | 1/3 | 15/15 | 15/15 | 8/9 | 0/3 | dominion passage ruin |
| tax_collector | broken_authority | 15/15 | 15/15 | 15/15 | 15/15 | 6/9 | 15/15 | death decree dominion passage veil |
| tax_collector | brother | 0/3 | 0/3 | 15/15 | 1/3 | 15/15 | 0/3 | dominion ruin |
| tax_collector | corrupt_collector | 0/3 | 0/3 | 15/15 | 15/15 | 0/3 | 15/15 | dominion passage veil |
| tax_collector | merchant_plea | 15/15 | 15/15 | 15/15 | 10/12 | 2/3 | 15/15 | death decree dominion passage veil |
| tax_collector | poor_fortune | 15/15 | 15/15 | 15/15 | 15/15 | 5/6 | 15/15 | death decree dominion passage ruin veil |
| three_omens | heretic | 11/12 | 2/3 | 15/15 | 1/3 | 1/3 | 1/3 | death dominion |
| three_omens | sergeant | 5/6 | 7/9 | 2/3 | 8/9 | 7/9 | 11/12 | death passage veil |
| trial | family_out | 1/3 | 0/3 | 9/12 | 8/9 | 15/15 | 0/3 | passage ruin |
| usurper | pressed | 2/3 | 1/3 | 3/6 | 1/3 | 15/15 | 2/3 | ruin |
| warning | eyes_of_the_crown | 3/6 | 3/6 | 0/3 | 15/15 | 2/3 | 6/9 | passage |
| warning | family | 0/3 | 1/3 | 0/3 | 2/3 | 1/3 | 4/6 | (none) |
| warning | fathers_return | 2/3 | 3/6 | 0/3 | 3/6 | 2/3 | 15/15 | veil |
| warning | peaceful_streets | 0/3 | 2/3 | 0/3 | 3/6 | 2/3 | 8/9 | veil |
| warning | sacred_mercy | 15/15 | 4/6 | 0/3 | 3/6 | 2/3 | 15/15 | death veil |
| warning | unheard_omen | 8/9 | 3/6 | 0/3 | 2/3 | 0/3 | 8/9 | death veil |
| warning | watchtower | 0/6 | 0/6 | 0/6 | 5/6 | 0/6 | 0/6 | passage |

### SP-9: board references re-recorded (outcome flips)

Re-recorded from CI run 47821330337 at 3bb457e7 (`refs_record.sh --checksums`): 111 `--board` rows, 13 files; `wish_audit_pool.tsv` re-run final.
- Outcome flips versus the old record: `miras_toll_3` won -> lost (few); `civ_traits_religious_night_relic_play_1` lost -> won; `flame_b_play_3` lost -> won. `prayers_toll_1` (won -> lost) and `prayers_toll_2` (lost -> won) had unchanged checksums: their old outcomes were stale records (stray ")"), not pool effects.
- Ruling: `miras_toll_3` stays lost. Cause: the night now draws `tax_collector,neighbours` (was `pressed,tax_collector`); the reserved neighbours cluster near the Temple door shifts who fills the Faithful, one Faithful stays within sight of the door, the policy's Discord (every 30 s) never opens a whisper window, 0 believers until t=120. No wish reserves a person the policy needs; the order `neighbours,tax_collector` wins in 27 s. Toll case only; seeds 1-2 win.

### SP-11: final-review fixes (ruling P8)

- Peaceful Streets (finding 1): `KeepQuarterWish.bind()` takes `taken` and skips a focus point whose ring holds a structure in `taken`, in the
  director's `reserved_places`, or one the night wants down (`wants_down()`); `MissionDirector.wish_focus()` leaves out other wishes' place centres and
  tag points standing on a building the mission destroys. No `razes_*` clash tag was needed: the mission's targets are told apart by `wants_down()`.
- Retired Tier 2 missions a Capital night hosts (finding 2): `broken_lanterns` wakes_town + kills_soldiers (audit 3/3); `market_panic` wakes_town +
  kills_soldiers and `bell_ringers` kills_soldiers (probe, seeds 1-3: market_panic toll 1/1/1, alarm Evacuation/City Emergency/City Emergency, soldiers
  dead 1/6/9; bell_ringers toll 0/0/0, alarm Concern/Concern/Local Emergency, soldiers dead 5/5/8, so no wakes_town); `miras_house` (spares_houses) and
  `informer` (hunts_informer) keep the tags they had and take nothing more (miras: no alarm or soldier row broken on all rows).
- Hunts (finding 6, one winning probe run each, `HuntBook.TAGS`): all five wakes_town (toll 1 and alarm City Emergency on every run); `expel_inquisitor` also
  kills_soldiers (goal: the captain; 6 and 8 soldiers dead on ruin and passage). `break_hunt` took no kills_soldiers (0 dead on passage); hide_faithful,
  silence_witness and face_halcyon had one row each with soldiers dead, too thin to tag.
- Long Night Act II (finding 9): checked, not real. No Festival, Procession or Judgement director refuses a place by `reserved_places`, and no Warning
  post's quarter ring holds the Citadel.
- Board card god type (finding 4): the Board screen has no god (`go_to` puts it down), so both the card and a night begun from it are unknown ("").
- Ruling (SP-11 follow-up, item 4): a full four-row block is lifted 3 px (`MissionBoard.TRAIT_FULL_LIFT`) so its last row's descender and shadow end at
  360.0. That narrows the gap between the trait-name band's second baseline (310) and the block's first baseline (319) from 11 px to 8 px for full blocks
  only (two-row and three-row blocks keep 11+). Moving the band instead would mean shrinking the cards (`CARD.y`) and the DEV tab's rows; the shot
  (`sp11_card_tier5.png`) shows the band's descenders clear of the first row, so the 8 px floor is kept and `test_trait_wishes_ui` checks `band_end + 11 - TRAIT_FULL_LIFT`.
- Ruling (SP-11 follow-up, item 3): `MissionDirector.focus_clean()` is the one filter behind every `wish_focus()` (the base and the Harvest, Lamb and Warning
  overrides). On those three it only drops a set-aside place's centre or a point standing on a wants_down building, which their points (doors, a hiding
  place, posts) never do, so their lists and the refs are unchanged; the quarter's ring check in `bind()` is what keeps a quarter off their targets.

- Ruling (P9, P7 applied to the gate): the CI wish gate passes at >= 80% won+granted pooled over the run, no pair 0/N. Run 47844045274 at 92111b07 was red on the old every-seed rule (warning 6/8, first_prayers 11/20, spoiled_harvest 19/20, feud 3/6, three_omens 3/5) with about 90% of all runs granted.

- Ruling (P9b): the CI wish gate pools across all homes (user rule: 80% of all runs); per-home pooled % is shown, not gated; a 0/N pair still fails its home. Run 48494437383 at 78ad8c45 was 327/345 (95%) overall. Open for the user to review, nothing tuned: Feud was 14/18 there, and three of its four misses were lost main objectives (barn on passage seed 1, barn on ruin seed 3, child on veil seed 3; the fourth, zealot on veil seed 2, won but the wish stayed unanswered).
