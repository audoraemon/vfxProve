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
