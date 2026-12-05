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
