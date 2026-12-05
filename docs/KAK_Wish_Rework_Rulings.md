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
