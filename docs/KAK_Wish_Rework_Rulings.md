# KAK Wish Rework: rulings

Spec: `docs/superpowers/specs/2026-12-05-kak-wish-rework-design.md`. Plan: `docs/superpowers/plans/2026-12-05-kak-wish-rework.md`.

## WR-1: eight types on every wish (no behaviour change)

- `WishDef.kind` is gone. `WishDef.make(id, text, category, reward, runner, ...)` takes the type, one of `WishDef.CATEGORIES`;
  every def has one. `for_trait()` no longer sets it: it takes the trait id, the plate's words and the shadows.
- The 18 ordinary wishes are retagged per spec §3.2 (moneylender, watchtower, barn: malice; tax_collector, informer, sergeant,
  zealot: vengeance; child, heretic, family_out: salvation; brother, bully, pressed: freedom; sign, family, neighbours, priest:
  devotion; bailiff: prosperity). The 18 trait wishes keep the category Trait Wishes gave them (spec §3.3).
- `WishDef.type_name()` is the category capitalised ("Salvation") for the screens.
- `min_tier` is NOT moved here: the first ten wishes stay heard from Tier 1 until WR-4, so no night hears anything different.
  `pool()` and `pool_for(1..5)` keep their order and lists (`tests/test_wish_types.gd` records them).

## WR-2: outcome only (needs dropped, four wishes rewritten)

- `WishDef.needs` is gone; `with_how(how)` takes one argument; `WishDef.routes` (array of power-key sets) is empty for every wish.
  `WishBook.routable(d, powers)` replaces `grantable()`: no routes, or an empty (unknown) loadout, or one whole set inside `powers`.
  A Ruin/Death loadout now hears the four former whisper wishes.
- Brother and family_out (MercyWish): a member is out when he escapes (`Crowd.escaped`, or the runner escapes him at a gate while
  whispered or frightened) or stands outside the walls (`Walls.outside()`) for `OUT_HOLD` 1.0 s. A frightened member (PANIC, SHELTER,
  FLEE: `FestivalDirector.BROKE_MINDS` plus FLEE) is aimed at the nearest of `exits()` every `RETARGET` 0.5 s. A frightened member who
  reaches a gate escapes at once, like a whispered one. `choose()` is unchanged (`_ids` of the brother is now also filled).
- Neighbours and priest (NeighboursWish): a cast within `SEE` (FamilyWish's 4.0) of a neighbour out of doors is a wonder he saw; after
  `SETTLE` 1.5 s he believes if his health is no lower than it was at the cast (spec: "health at full" - ruling: a neighbour hurt
  earlier by something else must still be able to believe, so the test is "not hurt by the cast", read as health unchanged). One who
  dies fails the wish as before. `NEAR` and the whisper test are gone; `choose()` and `route` are untouched.
- Pinned in `tests/test_wish_kinds.gd` (`CHOSEN`): the people each of the four chooses on seeds 1-5, recorded before the edit.

## WR-6: The King's Tribute (tax_collector)

Switched on (`MissionWishes.ENABLED["tax_collector"]`). A Tier 1 Tribute night hears two of its own five and nothing from the ordinary pool.

- Defs (`MissionWishes._tribute()`): `poor_fortune` A Poor Man's Fortune (Prosperity, keep, 10), `corrupt_collector` The Corrupt Collector (Vengeance, deed, 15),
  `merchant_plea` The Merchant's Plea (Prosperity, keep, 10), `broken_authority` Broken Authority (Malice, deed, 15), `bloodless_rebellion` Bloodless Rebellion
  (Freedom, keep after the win, 15). Never paired: the three keep wishes (R7); the two prosperity wishes (same type).
- Runners: `DebtorWish` (T1, T3), `CollectorWish` (modes `abandon`, `stopped`: T2, T4), `KeepAliveWish` with `after_win` and group `collectors` (T5).
- `TributeDirector` reads (spec §9): `collected(s)`, `due(s)`, `harmed_lost(s)`, `removed_alive(q)`, `secured_by(q)`, and `appointed()` (C14: the three collectors).
  Two small records were added where the loss and the securing already happen (`_lost_why`, `_secured_by`); nothing reads them to decide anything.
- A Poor Man's Fortune: the house is the last door of a drawn collector's drawn round (only a collector who has not knocked and has two or more doors; never a first
  door). OPEN while a living collector still has it ahead; HELD when none does (all removed and the last's fall loses all coin, a confused knock shuts the door, a sealed
  door); FAILS when its coin enters a satchel or the house is harmed (a blow, fire, fall, rot). Handing the door to another collector keeps it open, not held.
- The Merchant's Plea (spec §11.2, verified on Aldermere): none of the nine debtor houses has a shop art tag (they are `townhouse` or untagged), so the merchant is the
  richest house (15 coin); between the two 15-coin houses, the one no collector knocks at first (the first collector's second door in the design's order). A shop-tagged
  house would be taken first (`DebtorWish.SHOP_TAGS`). Never the other debtor wish's house, and the Corrupt and the marked collector are never the same man.
- The Corrupt Collector: granted when he is removed alive (out of the walls, sent home sick, body freed); failed when he dies or reaches the Treasury.
- Broken Authority: granted when the marked collector is removed by any means, or reaches the Treasury empty-handed; failed when he secures coin there.
- Bloodless Rebellion: `KeepAliveWish.held()` now reads the win live (`rules.main_done`), so a god that ascends in the frame of the win still holds it.
- `why_not()` (C15) on all five: the poor man's door was opened to the collector / the house was harmed / a collector was still due; the corrupt collector died / reached
  the Treasury / was still on his round; the marked collector brought coin to the Treasury / was still on his round; a collector died / the tribute was not denied with all
  three alive.
- `behaviour_check._deed_open()` also keeps a gate run going while a keep wish is open and not yet held (a debtor's house still due after the win): the policy
  stops the remaining collectors before the god ascends. A keep wish held from 0:00 behaves as before.
- Scripted players (`tools/dev/routes/god_t1/tax.gd`, with `ctx.wish_route` only): the marked collector first; the collectors due at a kept house first (play goes on past
  the win until it is held); a kept house is never the target of Ember or Blight; Veil blights the CORRUPT COLLECTOR (and every collector for Bloodless); no kill on the
  corrupt or any collector for Bloodless; Dominion keeps its Discord for the kept door.

Proven `routes` (wish_gate, seeds 1-3, every pair 3/3 granted, 23/23):

| Wish | Veil | Ruin | Death | Passage | Decree | Dominion |
|---|---|---|---|---|---|---|
| poor_fortune | Y | Y | Y | Y | Y | Y |
| corrupt_collector | Y | - | - | Y | - | Y |
| merchant_plea | Y | Y | Y | Y | Y | Y |
| broken_authority | Y | Y | Y | Y | Y | Y |
| bloodless_rebellion | Y | Y | - | Y | - | Y |

Tries (the spec's "?" pairs): Bloodless Rebellion with Veil (Blight every collector home sick) and Ruin (Ember the houses ahead, no Smite) won 3/3 with the wish
granted, so both joined `routes`. Decree (Leaving Is Prohibited laid over each next door so the house is lost, no breath) lost 0/3 (the crown secured its quota)
(too few doors sealed in time), so it stays out; Death has no kill-free route (Raise's dead kill). The Decree step stays in `tax.gd` (`_seal_ahead`) as the try.

## WR-8: The Lost Lamb

- Five candidates (spec §8.4): L1 No One Left Behind (`lamb_friend`, MercyWish `follow`), L2 A Silent Departure (`lamb_silent`, AtWinWish `no_toll`), L3 Shelter of the Forgotten (`lamb_shelter`, KeepPlaceWish `shelter`), L4 The Merciful God (`lamb_merciful`, KeepAliveWish on `pursuers()`), L5 Freedom from Fear (`lamb_fearless`, AtWinWish `no_pursuer`). L1 and L5 (both Freedom) and L3 and L4 (both keep) are never paired.
- `LambBoardDirector.hunters()` of the spec is `pursuers()`: EscortDirector already has a `hunters` variable (the searchers). `appointed()` lists the acolyte, the wardens, the patrolmen, the investigator and the searchers (C14, tested). `pursuing()` is the investigator set out in pursuit and still looking (not held by the god, blind, confused, indoors, sent off or dead); searching doorways is not pursuit.
- The friend (any faith, spec §11.7) is set down within 1.5 of the drawn hiding place at bind(), follows 1.0 behind the acolyte (re-aimed every 0.5 s, standing within 1.6), waits at his door while he hides indoors (he does not go inside), leaves with him when within 3.0 as he leaves, else walks on to the way out he took. Fails when the friend dies or the acolyte is dead or taken back first.
- `no_toll` reads the town's bell (`alarms.bell_rung`) as well as the Lantern: the Lamb has a bell and no Lantern. The Warning (WR-5) should confirm its own use at merge.
- Wish seed: a scripted `--board` run uses `Descent.seed_for(descend.night, mission id)`, so `--seed` never changes the pair heard for a loadout (night 0). Other nights, and forced `--wishes=`, hear the others.
- why_not lines (C15): friend "His friend died" / "The friend was left behind" / "His friend did not get out"; silent "The bell tolled before he was out"; fearless "Someone was hunting him as he left"; both at-win "He did not get out" (unanswered); shelter "The house that sheltered him was harmed"; merciful "A soldier hunting him died".

### Proven routes (wish_gate seeds 1-3, 3/3 granted; "?" tried by hand)

| Wish | Veil | Ruin | Death | Passage | Decree | Dominion | `routes` |
|---|---|---|---|---|---|---|---|
| L1 friend | 3/3 | 3/3 | 3/3 | 3/3 | 3/3 | 3/3 | all |
| L2 silent | 3/3 (?) | 1/3 (?) | 3/3 (?) | 3/3 | 1/3 (?) | 3/3 | skylift, whisper, deathmark, doom |
| L3 shelter | 3/3 | 3/3 | 3/3 | 3/3 | 3/3 | 3/3 | all |
| L4 merciful | 3/3 (?) | N | N | 3/3 | 0/3 (?) | 3/3 | skylift, whisper, blight |
| L5 fearless | 3/3 | 3/3 | 3/3 | 3/3 | 3/3 | 3/3 | all |

Ruin and Decree stay off A Silent Departure's starter nights, and Decree off The Merciful God's (its seal-only kill-free policy was not written; open). Ruin and Death are N for The Merciful God by design.

## WR-9: First Prayers (Answer My Prayer, The Hidden Faith, Divine Proof, Shared Devotion, The Abandoned Soul)

- Switched on in `MissionWishes.ENABLED["first_prayers"]`; a Tier 1 First Prayers night hears two of the five (ids `answer_my_prayer`,
  `hidden_faith`, `divine_proof`, `shared_devotion`, `abandoned_soul`) and none of the old ten (C8).
- `PrayersBoardDirector` gains read-only `believed(p)`, `report_started()`, `shrine()`, `appointed()` (guards, doubters, afraid, brothers: C14)
  and the signal `signed(people, at)`, emitted where `_wonder()` marks doubters answered. A death is a wonder (it answers doubters at its body),
  so one death seen by two doubters at once is "one wonder" for Divine Proof.
- `CandidateWish` modes: `one` (`who` "afraid": one of the two, drawn from the wish's RNG; "lost": the doubter farthest from the door), `group`,
  `count` (5). Failed: the candidate dead or taken to the Temple (`Need.LOST`); fewer than two doubters still wanting a sign; fewer than five who
  can still pray. `bind()` of Shared Devotion fails on a two-doubter night (four candidates): the next candidate is heard, the plate says
  "five of the poor are not in need tonight: another prayer is heard". `HiddenFaithWish` is `KeepPlaceWish` (shrine, report rule) with its own
  `why_not()`. Every wish has `why_not()` (C15).
- Divine Proof routes: the seven wonder powers of `PrayersBoardDirector.WONDERS` (one set each): never drawn on Dominion's starters.
- Policy steps (`tools/dev/routes/god_t1/prayers_board.gd`, only with `ctx.wish_route`): free the marked afraid first (even if another is free);
  Decree frees him with the air placed beside the brother so he does not walk through it; Divine Proof casts a sign only where two unsigned
  doubters see it; the lost doubter weighs more in the sign's spot; Shared Devotion frees both afraid.

## WR-7: The Broken Harvest's five (spoiled_harvest, switched on in `MissionWishes.ENABLED`)

- Defs (`MissionWishes._harvest()`, built once so the pick, fallbacks and Descent compare by identity): Bread for the Poor (`bread_for_the_poor`,
  Salvation, keep, 10, KeepPlaceWish `poor_house`), The Rival Miller (`rival_miller`, Ambition, deed, 15, `RivalWish`), The Farmer's Prayer
  (`farmers_prayer`, Prosperity, keep, 10, KeepPlaceWish `granary`), The Crown Shall Starve (`crown_shall_starve`, Malice, keep, 15,
  `ReserveWish`), An Unseen Famine (`unseen_famine`, Malice, at-win, 15, AtWinWish `unseen`). The two Malice wishes shadow each other.
- Director accessors on `HarvestBoardDirector`: `granaries()`, `secured()`, `attainable()` (spec §9), plus `ruined(s)` (rot begun, or fell, burned
  down or rotted: the Harvest's Blight never blights the building, so `structure_blighted` alone cannot see it) and `appointed()` (C14: every
  carter and watchman of the setup).
- The Harvest's granaries are houses the director took. The poor house is the nearest dwelling to a granary's door within 6.0 that is no granary
  (`KeepPlaceWish._dwelling_near()` skips `granaries()`); a granary with no free dwelling is skipped; none at all fails the bind (R5).
- The Farmer's Prayer fails on harm to the granary (blow, fire, fall, `structure_blighted`) or on `ruined()`; a stopped carter, lost sacks or grain
  stopped by seal, out, fright or sickness leave it held.
- The Rival Miller: `RivalWish extends GoneWish` (GoneWish gained `from: "miller"`: any lay townsman but the wisher, not already beyond the walls).
  The mill (a windmill or watermill, drawn at `choose()`, not reserved) harmed, or the miller dead, turned by the god, or set down beyond the walls
  (`Walls.outside`, which GoneWish alone did not count) grants it.
- The Crown Shall Starve: held while `secured() == 0`, failed by the first secure, granted at once, irreversibly, when `attainable() == 0`; the bind
  fails when a load is already secured or nothing is attainable (R5). It tags nothing but the wisher.
- C15: each runner gives `why_not()` (poor house harmed; farmer's granary rotted or ruined; rival mill still stands; wisher died; a load reached the
  Citadel; the town rose in alarm first or the reserve was not spoiled in time).
- Proven routes (wish_gate, seeds 1-3, 29/29): every candidate wins 3/3 for all six gods except An Unseen Famine for Ruin (0/3: Smite is loud and
  the alarm reaches Local Emergency before the win). `routes` of An Unseen Famine therefore list the five other gods' starter pairs; the others are
  empty (all six). The "?" cells proved: Crown Shall Starve Death 3/3; Unseen Famine Death 3/3, Decree 3/3 (Ruin 0/3).
- Policy (wish route only): every god spares the farmer's granary, and the granary beside the poor house; the miller is pursued once the main is
  won (Ruin smite or ember, Death mark, Veil blight or doom, Passage skylift led along his road, Decree breath, Dominion whisper or discord);
  Crown Shall Starve: Veil dooms and Dominion whispers out the carter with a load nearest the Citadel before the granaries get the cooldown; Veil
  with a granary spared blights the others at once (Blight needs no clearing on the board, T1-R7).

## WR-5: the Warning (five candidates, switched on)

- Switched on (`MissionWishes.ENABLED.warning`): a Tier 1 Warning night hears two of Unheard Omen, Sacred Mercy, A Father's Return, Eyes of the Crown,
  Peaceful Streets (never both keep wishes). Tests that pinned the old ten on the Warning now switch the family off with `register_for_test("warning", [])`.
- `StarfallDirector` accessors (read-only): `watchman(i)`, `star_ready(i)`, `at_post(i)`, `star_stopped(i)`, `star_running(i)` (set off and alive), `carrying(p)`,
  `released(p)`, `post_of(i)`, and `appointed()` (C14: watchmen, messengers, the held keeper; empty until the first step appoints them).
- The watchmen are appointed in the director's FIRST STEP, after `bind()`. So `WatchmanWish.bind()` only draws the star (its own RNG, from stars not yet stopped);
  the man is read on the first look after the set-up. A star the town gave nobody for fails the wish.
- A Father's Return: granted when the father is alive, `released(p)` and within HOME_REACH of his door (`profile.home` snapped to walkable ground). The runner
  re-aims him every 0.5 s unless a power holds him (CONFUSED, WHISPERED, PANIC, FLEE, FIGHT) and lets go while he carries a warning (a relay). A father
  stopped "out" is still in the director's `leaving` list: the runner's `go_duty(home)` (mind DUTY) is not re-sent off the map. Some posts lie within 1.5 of the
  father's door: he is still not released at his post, so nothing is free at the draw.
- Eyes of the Crown: granted if the star is stopped before it ever runs; failed the moment it runs (his own set-off, or a relay's after he fell at his post).
- Peaceful Streets: the ring is round the drawn post; Smite on the gate's watchman hits the gate (preflight M4), so Ruin's policy aims off the wall.
- C15: every runner's `why_not()` gives one plain line (Wish base has none until WR-10).
- Proven `routes` (wish_gate, 3/3 on seeds 1-3): Unheard Omen, Sacred Mercy, Eyes of the Crown, Peaceful Streets: all six starter pairs (Decree for Peaceful
  Streets proved: the "?" is now Y). A Father's Return: Veil, Death, Passage, Decree, Dominion. Ruin's keeper route won 2/3 (seed 3 lost the night): not claimed.
  Veil, Death and Decree use the keeper route (the father hands on; the keeper is stopped), the area gods waiting up to 12 s until the father is 4 away.
- No existing Warning reference moved: the 27 god_t1_warning, `warning_b_play` and `starfall_toll` rows still match with the wishes heard. New rows:
  `tools/dev/refs/wishes_t1.tsv` (five Warning rows).
