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
