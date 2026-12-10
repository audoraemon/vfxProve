# KAK Mission Cards + Shared Scaling (Tiers 1-2) — Design

Date: 2026-12-07. Base: feat/Develop-Main d677e84a. Status: approved by the user 2026-12-07.

Sources: the GDD (`vfxProve-warning/.superpowers/sdd/warning/gdd-mission-rework.md`): "Shared scaling after Awakening", each Tier 1 mission's "Tier I–V scaling" line, roadmap item "4 · P0 Scaling". The GPT addendum `KAK_Additional_Design_Recommendations_Illustrated.pdf` p.12, "Meaningful Mission Selection" (Discord #ideas "Additional Design Scope from GPT"). The user's brainstorm answers of 2026-12-07.

Marks: **[user]** = the user decided it in the brainstorm. **[call]** = the designer's call, open to correction. Numbers marked *provisional* are first guesses the gates tune.

## 1. Intent

Today a god draws only its own tier's missions (`GodNight.draw_hosted`, `GodSlot.bag_*`). After Awakening to Tier 2, the five Tier 1 families never return, and each has one fixed version.

The user wants:
- **Older mission families stay in play and scale up.** This is the GDD's "older families scale to the current tier rather than being removed".
- **The player chooses the night.** Each descent shows mission cards. The player picks the purpose, the reward and the risk (the GPT addendum).

Success: a Tier 2 god sees two cards, one Tier 1 family and one Tier 2 mission. With one Faith Altar step bought, the Tier 1 family plays as its own Tier 2 version (harder, better paid). Every Tier 2 version is winnable by each of the six gods.

### Goals
- G1. Mission cards on the World Map: one card per tier the god has reached.
- G2. Faith Altar MISSION DIFFICULTY: steps bought with Faith raise a difficulty floor, and a free dial lowers it.
- G3. Each of the five Tier 1 families (warning, tax_collector, spoiled_harvest, lost_lamb, first_prayers) gets a Tier 2 version, built from data. Each passes a six-god gate.
- G4. A tier-profile mechanism, so adding Tiers 3-5 later is new data plus knobs, not a new system.

### Non-goals (this milestone)
- Tier 3-5 versions of any family. The Tier 2 five (three_omens, feud, mask, usurper, trial) above Tier 2.
- Reworking the old Tier 3-5 board missions.
- Painted card art: a follow-up (§7).
- Rerolls, card upgrades, emergent or opportunity cards (the addendum's P1 extras).
- Capital Tier 2 layouts for the new five (tracked separately as capital-t2-hosting).
- Capital Tier 2 versions of the Tier 1 families [user]: Aldermere only this milestone; a follow-up.

### Anti-goals (a failure even if it works)
- A Tier 1 night that plays differently from today. Every existing Tier 1 reference row must stay byte-identical.
- A scaled version that is only bigger numbers (more HP, immune NPCs). The GDD rule: "a Tier I power remains mechanically valid in Tier V". Higher tiers mean a more capable town, not tougher bodies.
- Waiting. Every scaled version obeys the no-waiting rules (§6.0).
- An altar step that sells a tier no family has content for (the GDD's "no unsupported tier gate").

## 2. Card rules [user]

- **Count:** a god at tier T sees T cards at each ordinary descent, one per tier 1..T.
- **Card k** is the next mission from **tier k's own shuffle bag** that the chosen town hosts.
- **Played tier** = `max(k, floor)`, where `floor` is the Faith Altar dial (§4).
  - Example: a Tier 4 god with 1 step shows T2 · T2 · T3 · T4.
  - At 0 steps it shows T1 · T2 · T3 · T4.
- **Lantern Hunt:** when due, the fan shows one forced Hunt card and nothing else. The Hunt's own rules are unchanged. Rites stay at the Rite Door. [user + addendum]
- **New night, new cards; unplayed first** [user]:
  - Card k is picked from tier k's bag missions not yet played this round (`bag_left(k)`), never the last one played.
  - The pick is seeded by the god's seed, the tier and the night counter. So every night that counts redraws every card, not only the played one.
  - A tier's round ends only when each of its missions has been played. Then a fresh round starts, so a mission never shown waits at most one round.
- **No reroll within a night** [call, from the addendum]:
  - The cards are a pure function of the save. Drawing changes nothing, as today.
  - Leaving and coming back to the map shows the same cards until a night counts (bank or forfeit).
  - Abandoning a night forfeits it as today: it marks that card's mission played.
- **Town support** [user]: a scaled version plays only in a town that has its layout. This milestone that is Aldermere only. Elsewhere (the Capital), a card plays at the highest tier ≤ `max(k, floor)` the family supports in that town. The card shows that tier honestly, with no "raised" tag. ScaleBook rows carry `towns` (default `["aldermere"]`). `MissionCards.cards()` takes the town, and the altar cap (§4) stays per family, not per town.
- **Tier 3+ gods (until those tiers are reworked)** [call, user agreed]: cards 3..5 show that tier's current board missions at their own tier, unchanged. The floor never reaches them (§4 cap).
- **Pay** follows the played tier [call, user agreed]. This is automatic: `TierBook.board(id, state, at_tier)` sets `m.tier = at_tier`, and Descent and `GodNight.divine_power` read `def.tier`. Believers ×`MULTIPLIERS[t]`, Divine Power `80×t + 20×t×wishes kept`, Faith 1:1 from believers. No new numbers.

## 3. Card screen [user: placement B, rich cards]

**Flow:**
1. On the World Map the player picks a town and presses Descend (seal, Enter or click).
2. Instead of going to Prepare, the town's cards fan out over the map.
3. Picking a card (click, or arrows + Enter) goes on to Prepare with that mission at its played tier.
4. Esc folds the fan back to the map.
5. A Tier 1 god sees a single card and still picks it [call: consistent, and it teaches the screen].

**Each card shows:**
- The art: placeholder now (§7).
- The type (`TierBook.TYPES`) and the display name.
- A tier badge: `TIER II`.
- "▲ raised from I" when the floor lifted the card above its own tier.
- The goal line: `MissionInfo` purpose or `def.goal`.
- Two "what this tier adds" lines from the family's tier profile (`card_lines`). At the family's own tier they are its base lines, e.g. "Three unprotected watchmen".
- The pay line: "Believers ×1.5 · Divine Power ×1.5".
- **A trait band** [user]: a reserved strip above the button for the night's Civilization Traits.
  - It holds up to 2 chips (icon + name), as many as `TraitBook.COUNTS` allows.
  - It is filled when the card's played tier ≥ `TraitBook.TIER` (3). Traits follow `Descent.tier`, i.e. the played tier, per ruling R4.
  - **Plan finding:** god nights carry no traits today (`Mission._trait_defs` returns none when `god_night`). So in this milestone the band stays empty on every card. It fills by itself once traits reach god nights (a follow-up), through `MissionCards.trait_defs(card)`, which mirrors `Mission._trait_defs` and returns `[]` while god nights have none.
  - Below Tier 3 the strip stays empty but keeps its height, so every card has the same layout and nothing shifts when traits arrive.
  - The chips must show exactly the traits the night will draw. The builder makes the card's preview call `TraitBook.draw()` with the same seed, played tier, tags and town the night uses.
  - The OPEN idea "Civilization Traits - Foresight Chamber Upgrade" may later gate this preview. If so, the band shows "?" chips until bought.
- A DESCEND button.

**Layout:** cards centred over the lower map, sized so 5 fit at the minimum supported resolution (memory kak-ui-resolution). The Hunt card is drawn in Lantern colours.

The parchment plate's "Tonight: X" lines (`world_map.gd night_lines`) become "Tonight: choose one of N" [call]. On Hunt nights they keep the Hunt line.

Hook point: `WorldMap.press_descend()` (world_map.gd:343) opens the fan instead of emitting `"descend"`. A pick emits `"descend"` with the chosen card on the map (`selected_card`). `game._on_world_action` (game.gd:1760) reads the card instead of `GodNight.draw(...)`.

## 4. Faith Altar: MISSION DIFFICULTY [user]

- **New FAITH row (data):**
  ```
  {"key": "difficulty", "name": "MISSION DIFFICULTY", "step": 200, "limit": 4}
  ```
  The price is *provisional*. The n-th step costs 200×n.
  - Stored in `bought["difficulty"]`. Read and write already loop over FAITH.
- **Cap:** a step to floor f is for sale only when f ≤ the god's tier AND every family below tier f has a profile at f (`ScaleBook.supported(f)`, §5). Today: max floor 2 (Tier 1 families have T2 profiles; nothing has T3). `faith_refusal` gets the reason line, e.g. "No mission yet scales past Tier II".
- **Floor dial:**
  - New saved field `GodSlot.floor` (default 1).
  - Buying a step sets `floor = 1 + bought` (the auto-raise [user]).
  - The row draws ◀ Tier N ▶. The arrows set the floor anywhere in 1..1+bought, for free.
  - Also clamped to the god's tier and to `supported()`.
- `effect_line` gets a `difficulty` case. `test_faith_hub.gd:65` (rows list) is updated.

## 5. Tier profiles (the scaling mechanism) [user picked approach 1]

**ScaleBook** (new, `src/game/descend/scale_book.gd`), pure data plus lookups:

```
PROFILES := { family_id: { tier: { "card_lines": [..], <knob>: <value>, ... } } }
profile(id, tier) -> Dictionary      # {} when none
top_tier(id) -> int                  # highest tier with a profile (own tier at least)
supported(floor) -> bool             # every family below `floor` has a profile at `floor`
```

- Tier 1 families carry a tier 1 row (card lines only: the defaults) and a tier 2 row (the knobs, §6).
- The Tier 2 five carry a tier 2 row with card lines only.

**Plumbing:**
- `TierBook.board(id, state, at_tier)` already builds any board mission at another tier: readiness floor, slots, Might, clock, stretch, Gaze, `m.tier`.
- It now passes `ScaleBook.profile(id, tier)` to the family's hook: `_warning(m, p)`, `TributeBoard.apply(m, p)`, `HarvestBoard.apply(m, p)`, `LambBoard.apply(m, p)`, `PrayersBoard.apply(m, p)`.
- A hook with a non-empty knob set installs `m.tune` (runs after `_init`, before setup: `mission_def.gd:160`). A town's overrides still run after it.

**Tier 1 must stay exact.** At tier 1 the hooks get only card lines, install no tune and change nothing. The proof is every existing Tier 1 reference row unchanged (§8).

**Knob rules:**
- A director field reset in `_begin()` or `_plan()` would erase a tuned value. Such fields become "tuned or default" (e.g. `need` in `first_prayers_director.gd:122`).
- A const used as a count becomes a var initialised from the const.

**Organized side-effects at tier 2** (from `at_tier=2`, `response_profile.gd`): `unaware_town` drops, so more wishes are eligible; responders get one escort each (the Warning's bellkeeper gets one); 4 slots, 8 DP, 330 s dawn, ×1.5 pay. Accepted as part of "Organized escorts" [call]. The Tribute hook forces `stretch = 1.0` at tier 2 like the other four, so its events keep Tier 1 times and only dawn moves [call].

## 6. The five Tier 2 versions [user: GDD lines as written]

### 6.0 Design rules every version keeps
From memory kak-mission-design-lessons and kak-mission-playstyle-intent:
- Actable from 0:00. Every wait ≤ 60 s. Doing nothing loses. Idle ≤ 45 s.
- Opposition is work: new escorts and guards spread so one strike never clears a whole layer.
- No luck. No hidden losses: edge arrows, DO NOT KILL tags, plain warnings.
- The bell never loses outright: the Lantern rules stand.
- Verb-only hints. Every power open. Each family's NightVariety draws stay and extend to new pieces; vetted fair, gate on seeds 1-3.
- Prevention / Interruption / Recovery all stay open.
- Every god has at least one proven route with its Tier 1 + Tier 2 keys (4 slots).

### 6.1 The Warning — "escorted witnesses"
- **Knob:** `escorts_per_watchman` (T1 0, T2 1 *provisional*).
- **Behaviour:** each watchman's escort stands beside him at his post from 0:00 and runs at his heels when he sets off. Reuse the Mask's warned-escorted-run wardens (`mask_director.gd`) or the Assassinate guard pattern. Escorts are not carriers (replacement messengers are Tier 3).
- **What it changes:** a quiet kill of a watchman is seen by his escort unless the escort is dealt with first. The existing rule "a seen kill still relays" makes escorts the new layer.
- **Routes:**
  - Prevention: confuse before set-off; the escort follows a confused watchman.
  - Interruption: separate, lure, or strike both.
  - Destruction: break the bell; it still only buys time.
- **Card lines:** "Each watchman runs with an escort" · "Organized town · dawn 5:30".

### 6.2 The King's Tribute — "more teams and escorts"
- **Knobs:** `teams` (T1 3, T2 4), `guards_per_collector` (T1 0, T2 1), `coin_total` / quota (T1 100/60, T2 130/80 *provisional*).
- **Built on:** the base already supports guards (`_add_quarry` 4th argument). `STARTS`, `TRIBUTE_ROUNDS` and `COINS` need a 4th row. The `QUOTAS` draw scales with `coin_total`.
- **Card lines:** "Four collection teams, each guarded" · "Organized town · dawn 5:30".

### 6.3 The Broken Harvest — "multiple farms and teams"
- **Knobs:** `store_spots` (T1 3 granaries, T2 4 over two districts), `crew_sizes` (one more crew), `quota` (`QUOTA` const becomes a tuned var; *provisional*, scaled with the stock).
- The new granaries are dwellings near a second farm district: `FARM_FIELD` structures, picked and vetted by the builder. `CREW_CHOICES` gets a 4-granary set.
- **Card lines:** "Two farm districts, more carters" · "Organized town · dawn 5:30".

### 6.4 The Lost Lamb — "three faithful and organized searches"
- **Knobs:** `faithful` (T1 1, T2 3), `searchers` (T1 off: L-R4; T2 on, `hunt_at`/`hunt_size` *provisional*).
- **Built on:**
  - `LambBoardDirector` is built for one charge (`charges[0]`, one `charge` accessor). It needs a multi-charge pass; `EscortDirector._appoint_charges` / `out_count` already support many.
  - `EscortObjective.need` gets passed.
  - The searchers reuse `EscortDirector._hunt()`.
- Each faithful starts at a different drawn spot and leaves under the Tier 1 departure rules, per faithful.
- **Win rule** [user]:
  - Two of three out alive wins (`EscortObjective.need = 2`).
  - The night is lost once two can no longer get out (a second death or permanent capture), plainly warned after the first.
  - A third escape is a natural wish ("No One Left Behind").
- **Card lines:** "Three faithful, organized searches" · "Organized town · dawn 5:30".

### 6.5 First Prayers — "establish a secret shrine"
- **Knobs:** `shrine_raised_at_start` (T1 true, T2 false), `shrine_spots` (T2: 3 drawn hidden spots), `shrine_patrol` (T2 2 guards *provisional*).
- **Behaviour:**
  - At 0:00 there is no shrine. A shrine-keeper walks (≤ 30 s) to a hidden spot and raises it (≤ 20 s).
  - Conversions count only at a raised shrine.
  - If a patrol guard sees worship at the shrine, it is torn down. The keeper may raise it once more at another spot (Tier II "limited replacements").
- **No waiting:** the player works on believers' needs from 0:00 while the keeper walks (Prevention route).
- **Routes:**
  - Protect or speed the keeper.
  - Draw the patrol off.
  - Make worship unseen.
- Need stays 3 [call]. `need` becomes tuned-or-default.
- **When the shrine can no longer come back** [call, from "no hidden losses" and the GDD's "too few eligible" failure]:
  - The keeper carries a DO NOT KILL tag.
  - The keeper dying before raising, or a second tear-down, is a plainly warned loss. A banner warns before the patrol reaches a shrine in use.
  - Death and Ruin keep routes that do not touch the keeper: the patrol and the believers' needs.
- `BrokenLanternsDirector.SHRINE_SPOTS` / `SHRINE_SIZE` are reusable.
- **Card lines:** "No shrine yet: raise one in secret" · "Organized town · dawn 5:30".

## 6.6 Shared rules for the scaled versions [call]

- **Wishes:** a Tier 1 family keeps its own five candidate wishes at every tier, so the card stays the same mission. `WishBook.pool_for` (wish_book.gd:50) keys "own five" on the family, not on tier 1. The count heard follows the played tier (`TierBook.WISHES`: 2 at Tier 2).
- **Mission Info Panel:** it must never describe a Tier 1 layout on a Tier 2 night ("no hidden losses").
  - A profile row may carry `info` overrides: per-section text lines replacing `MissionInfo.BOOK` lines.
  - New picture spots are added only for new pieces: escort, shrine spots, searchers.
  - Panel tests cover one scaled family per kind of change.
- **Tier 2 god on a Tier 1 card at Tier 1** (dial at 1): no new gate. The Tier 1 gates prove the Tier 1 keys win, and a Tier 2 god holds those keys plus more.
- **Bests and clears:** kept per mission id as today. A scaled clear counts as a clear of that id [call].

## 7. Card art [call, user agreed]

- **Placeholder this milestone:** the existing descend backdrops (`assets/descend/{day,night}_*`), cropped per card and tinted by mission type. No static mission stills exist (`info_shot.gd` renders only during a live night).
- **Follow-up (own task):** one painting per mission, 10 for now, with the Codex imagegen recipe (memory codex-cli-imagegen).
- The card reads art from `assets/cards/<id>.png` when present, else the placeholder. Paintings drop in with no code change.

## 8. Testing and gates

**Capital:** a test proves that a floor-2 Capital card plays its family at Tier 1 with no "raised" tag. No Capital Tier 2 gate.

**Tier 1 unchanged:**
- Every existing Tier 1 reference row: `god_t1_*.tsv`, `routes_t1`, `wishes_t1`, `references.tsv`, `capital_*`, `lantern_*`.
- Plus the Tier 1 god gate 6/6 per family.

**Tier 2 versions:**
- New scenarios `warning_t2`, `tax_t2`, `harvest_t2`, `lamb_t2`, `prayers_t2` (no digits: `god_gate.sh` greps `"[a-z_]*"`) in `routes/god_t2.gd` (`SCENARIOS`, `FILES`, `MISSION_IDS`). They are played at `at_tier=2` through:
  - a new `SCENARIO_TIERS` map in `routes/god_t2.gd`;
  - a new launch flag `--at-tier=N` in `Mission`/behaviour_check, passing `at_tier` to `TierBook.board` (`mission.gd:1196`).
- Policies go in `routes/god_t2/`.
- Gate: `god_gate.sh --only=<s>`: 6 gods × `--god=<type>:2`, wins 3/3, idle ≤ 45 s, median printed and never judged.
- `--one-power` skips these five [user]. NightVariety: `--layout` forcing as for the Tier 2 five (a `forced_layout` static per director).
- Each scenario gets reference rows in new `tools/dev/refs/god_t2_<s>.tsv` files.

**Unit tests:**
- ScaleBook lookups and `supported()`.
- Per-tier bags: order, rounds, marking a lower tier's card, an old-save migration.
- `MissionCards.cards()`:
  - counts per tier, the floor math, Hunt override, town hosting;
  - no reroll: the same save gives the same cards;
  - a counted night redraws every card;
  - unplayed missions are always shown before any repeat;
  - a card's trait chips equal the traits its night draws (none on god nights today); a Tier 1-2 card's band is empty.
- The Faith row: cap, auto-raise, dial clamp, save round-trip.
- The World Map fan: Enter, click, Esc, a single card, the Hunt card.
- `def_for` at the played tier: pay follows.

**FLOW:** `_flow_world`, `_flow_endless` and `_flow_lantern` (game.gd:3519, 3614, 3997) press Descend then pick a card. Tests asserting `mission_id == GodNight.draw(...)` change to the picked card (`test_capital_god_night._world_action`, `test_world_map` descend cases).

**Landing:** kak-tools/stage.sh with the touched suites, refs and gates; the full suite and references on GitHub (ci.sh). Quiet-machine bench owed as usual.

## 9. Save format [call]

- **GodSlot bags become per tier:**
  - `bags = {tier: {"round": int, "played": PackedStringArray}}`.
  - `bag_order(t, round)` is unchanged.
  - `bag_left(t)` / `bag_mark(id)` mark the bag of `TierBook.tier_of(id)`.
- **Old saves:** an old single bag (`bag_tier`/`bag_round`/`bag_played`) loads into `bags[bag_tier]`. The `floor` field is absent, so it is 1. `bought["difficulty"]` is absent, so it is 0.
- **New `in_night_tier`:** the played tier, saved next to `in_night`. A resumed or forfeited night rebuilds at the same tier. Missing means the mission's own tier.
- **`last_mission`** stays global. `before_hunt` stays global. The no-repeat rule applies within the tier the id belongs to.
- **GodSlot VERSION 1 → 2.** The reader accepts both.

## 10. Approaches considered

1. **Tier profile per family as data, handed to each family's existing board hook, which tunes director knobs (chosen [user]).** Each director is touched, and Tier 1 must stay exact. Tiers 3-5 are new rows plus new knobs only where a tier adds behaviour.
2. **A separate mission per tier** (`warning_t2`). Fully isolated, but code is duplicated per tier. Cards, bags and saves would need an id-to-family map. Tiers 3-5 would mean 15 more missions. Rejected: it works against "support later".
3. **Shared readiness only** (`at_tier` as it is). Nearly free, but cannot deliver the five family lines. Rejected.

The selection side had one sensible shape: per-tier bags, a `MissionCards` module, the World Map fan, the Faith row and dial, and `def_for` at the played tier.

## 11. Left to the builder
- Exact escort, guard, searcher and patrol counts, spots and timings. Tune to the gate within §6.0; Tier 1 never moves.
- New NightVariety choices for the added pieces (vetted fair).
- Card visuals within §3: sizes, fan animation, Hunt card colours.
- Reason lines and `effect_line` text.
- Task order: groundwork (ScaleBook, `at_tier` launch flag, per-tier bags and save) first. Then cards + map + altar, and the five families in parallel worktrees.

## 12. Open questions
None. The Capital and Lost Lamb questions were answered by the user on 2026-12-07.
