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
