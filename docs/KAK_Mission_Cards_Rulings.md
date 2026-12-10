# KAK Mission Cards + Tier 2 scaling: rulings

The design is in `docs/superpowers/specs/2026-12-07-kak-mission-cards-scaling-design.md` and the plan is in
`docs/superpowers/plans/2026-12-07-kak-mission-cards-scaling.md`. This page collects every ruling made while building it. A ruling is binding over the plan text.

The work landed on feat/staging as 2fb96743 (2026-12-11). Numbers are provisional until the user play test.

## Controller rulings (R1-R14)

- **R1, process.** Each task runs its focused suites and the reference rows it touched. The full suite and all references run on GitHub (`ci.sh`) at checkpoints.
- **R2, ScaleBook.PROFILES layout.** PROFILES has one block per family. Each Tier 1 family had a stub line `2: {}` that only its own family task replaced, so the five parallel branches merged cleanly.
- **R3, forced layouts.** `god_t2.force_layout` gets one case per family, added by its family task. Each director has `static var forced_layout := -1`.
- **R4, pay follows the played tier.** A card played at Tier II builds its def at Tier 2, and TierBook scales believers by it (10 -> 15).
- **R5, the god draw.** `GodNight.draw()` returns the seeded pick of the god-tier card (MissionCards), not the first id in bag order. New night, new cards; never-played missions show first.
- **R6, the wish pool.** The wish-pool change stays small. The Shared Wish Pool landed first; see R14.
- **R7, models.** Family tasks ran in parallel worktrees: Tasks 9-11 on sonnet, Tasks 12-13 on opus.
- **R8, FLOW.** FLOW runs only on a quiet machine. It passed 225/0 twice at integration.
- **R9, the pay line.** The pay line reads "Believers ×<multiplier> · Divine Power ×<tier>". Tier 2 reads "Believers ×1.5 · Divine Power ×2", because Divine Power scales linearly with the tier.
- **R10, a Tier 2 version must demand more than Tier 1.** The GDD says harder means a more capable civilization.
  - (a) The new layer is load-bearing: the Tier 1 policies, unchanged, must not win all six gods while ignoring it.
  - (b) The objective share is at least Tier 1's.
  - (c) "Limited replacements" is the Tier II tool. Never immunity or more HP.
- **R11, a scaled family night hears wishes.** A family night played at Tier 2 hears TierBook.wishes(2) wishes, and its director may refuse a wish (`wish_fits`). Since R14 the wishes come from the shared pool.
- **R12, Warning Tier 2: confused watchman.** A watchman confused or dreamt before set-off stays a full stop, and his escort follows him. The once-a-night escort hand-off applies only when the watchman is led or moved out of the walls while his escort is near and clear-headed.
- **R13, Harvest Tier 2 quota.** The quota stays 60 of 135. The night is won by spoiling three granaries, or two granaries plus one lost load (a stopped carter, or lifted or crushed sacks). That denies 56% of the grain against 40% at Tier 1, so R10 holds. Text never claims a third granary is the only way.
- **R14, integration with the Shared Wish Pool (feat/staging cdef6b5e).** The one pool replaces R11's split between family wishes and general wishes: a scaled night draws from it like every night.
  - Kept from R11: the director's `wish_fits` filters the ranked pool before hearing, and again at the bind. The Lost Lamb at Tier 2 therefore never hears its four Lamb-homed wishes.
  - `lamb_silent` is now an alias of the general `unheard_omen`.
  - The old tier board previews wishes at the card's own tier. The card fan never shows wishes.

## Family rulings (from the commits)

### The Warning, Tier 2 (§6.1)
- Escorts are soldiers walking 0.9 tile beside the watchman. A replacement covers only stops that are not kills (a dream, or being moved out of the walls). A kill beside the escort is the seen-kill relay.

### The King's Tribute, Tier 2 (§6.2)
- A tuned quota is a ceiling. The Tier 2 profile sets 65 of 130, and the night lowers it by its QUOTAS draw to 55, 60 or 65, so the player must stop 50-58% (Tier 1 asks 45-55%; R10 b). The QUOTAS draw is always made, so the stream order is unchanged. With no quota tuned, the quota is scaled by coin_total / 100.

### The Broken Harvest, Tier 2 (§6.3)
- The knob is `store_spots`, with `store_names`, not `granaries`, which clashes with `HarvestBoardDirector.granaries()`.
- A farmhouse outside the walls cannot be a granary, because its carters count as "out" at 0:00. The fourth granary is a dwelling inside the north wall.
- The districts stay inside the walls. Each district is tied to its nearest FARM_FIELD, and a test covers this.
- See R13 for the quota.

### The Lost Lamb, Tier 2 (§6.4)
- The knob is `faithful_count`, because `MissionDirector.faithful` is Halcyon's Array[Person].
- `hunt_at` is 60 s (1:00), the earliest that passes 6/6 with the searcher policies. At 45 s, Decree and Dominion lose.
- `--layout=i` plays STARTS/INV_STARTS/BEAT_SETS[i].
- The Lamb's own wishes are refused at Tier 2 (`wish_fits`), not reworded. Their text and binding belong to one acolyte, and WishDef text is not per tier.
- The Decree bot opens the gate first and keeps the seal for the searchers (70300fea).
- In the Capital, every card plays at Tier 1. At Lost Lamb Tier 2, two of three faithful out wins.

### First Prayers, Tier 2 (§6.5)
- At Tier 2 the patrol replaces the two guards posted at the door, because a secret shrine has no known door to post at. The doubters, the afraid and the brothers are Tier 1's.
- A tear-down needs TEAR = 3 s of a watching patrol guard seeing the shrine in use. A guard whose look ends beside the shrine is therefore always announced before it falls.
- The poor do not go down while a watching patrol guard stands within NEAR_R (6) of the door.
- If the keeper dies after a raise, nothing is lost by that alone; the next tear-down is then the last.
- The hint phases and the board's six steps stay Tier 1's. The Tier 2 info cards, card lines and banners describe the shrine stage.

## Known open items
- The Tier 2 medians are printed, never judged. Dominion Harvest is 124 s.
- The prayers patrol bench is owed.
- The `--wishes` forced list skips `wish_fits` before hearing. It is dev-only, and a refused wish is still dropped at the bind.
- Tier 3 family nights are untested (the mechanism is ready).
