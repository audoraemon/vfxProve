# KAK Shared Wish Pool -- design

Date: 2026-12-07. Branch `feat/wish-pool` (cut from `origin/feat/staging` 0b045931, which holds the Wish Rework 338bf7aa).
Builds on: `docs/superpowers/specs/2026-12-05-kak-wish-rework-design.md` (its R1-R8 still bind), `docs/KAK_Wish_Rework_Rulings.md`.
Plan: `docs/superpowers/plans/2026-12-07-kak-shared-wish-pool.md`.

## 1. What changes, in one paragraph

Today a Tier 1 family night hears only its own five `MissionWishes` (the early return in `WishBook.pool_for()`, `Descent._mission_night()`
and `_hear_mission()`), and those 25 are heard nowhere else. After this step there is ONE pool for every board night, Tier 1 to 5: the
18 ordinary wishes plus the Tier 1 candidates, 41 wishes after two merges. Every night draws `TierBook.wishes(tier)` from it (trait
slots aside, from Tier 3, as built), filtered by min_tier, the mission's clash tags, the night's powers (routes) and what the mission and
town can give (a declared requirement, checked before the draw). There is no guarantee of an own-mission wish. Types, rewards and the
lifecycle (Heard / Granted / Held / Failed / Unanswered, keep wishes judged at the ascent, one payout per source id, a god-made crisis
pays nothing) do not change.

## 2. Terms

- **General wish**: needs nothing a single mission's director provides; it can be heard on any board night whose town and tags allow it.
- **Mission-bound wish**: needs a capability only one mission's director provides (its watchmen, collectors, debtors, granaries, the
  Citadel reserve, the rival mill, the acolyte, the poor of the old well, the shrine). It stays in the pool and is heard only where that
  capability exists.
- **Capability (cap)**: a word a mission or a town gives (`watchmen`, `temple`, ...). A wish lists the caps it `requires`.
- **Home mission**: the one mission on which a wish is proven with every god (section 8).
- **Focus**: the points that are "in the mission's way" for a keep wish that chooses its own building or quarter (R6); section 6.3.

## 3. The merged pool

### 3.1 Merges (one wish per distinct outcome)

| Merged away | Into (survivor id) | Same outcome | Survivor keeps |
|---|---|---|---|
| `lamb_silent` (A Silent Departure, devotion 15, AtWinWish no_toll) | `unheard_omen` | the night is won before the bell tolls | Malice 15, at-win (Q7) |
| `bread_for_the_poor` (Bread for the Poor, salvation 10, KeepPlaceWish poor_house) | `lamb_shelter` | one named house in the mission's way stays whole | Prosperity 10, keep (Q7) |

Ids are never renamed: every survivor keeps its old id, so ledgers, claims, tests and `--wishes=` keep working. The two merged-away ids
stay findable as aliases (`WishPool.ALIASES`: `lamb_silent -> unheard_omen`, `bread_for_the_poor -> lamb_shelter`), for `--wishes=` and
old test call sites only; a night never hears an alias.

No other pair shares an outcome. Checked and kept apart: `brother` (lead a lay brother out) vs `lamb_friend` (the acolyte's friend
follows him out); `bailiff` (a bailiff reaches a door) vs `poor_fortune` / `merchant_plea` (the Tribute's collectors and coin);
`neighbours` (each neighbour sees a wonder) vs `divine_proof` (two doubters at once); `tax_collector` (kill) vs `corrupt_collector`
(off his round alive); `bloodless_rebellion` (no collector dies) vs `lamb_merciful` (no soldier dies); `farmers_prayer` (a granary,
with the director's rot rule) vs `lamb_shelter` (a dwelling).

### 3.2 The table (41 wishes: 24 general, 17 mission-bound; 2 merged away)

Columns: **G/M** general or mission-bound. **Requires**: caps, `town:` ones read from the city and the mission's response profile,
`mission:` ones from the mission's declared caps (section 5.2). **Clashes**: mission tags; new tags in bold (section 7). **Home**: the
proof mission and the god tier the gate plays (section 8). Text, type, reward and runner are as today unless the Change column says so.

#### The 18 ordinary wishes (all general)

| id | Text (HUD) | Type | Rew | Runner (params) | Requires | Clashes | min | Home (tier) | Change |
|---|---|---|---|---|---|---|---|---|---|
| moneylender | Burn the moneylender's house | malice | 10 | RuinWish (house, MONEYLENDER) | town: house | spares_houses | 1 | spoiled_harvest (1) | requires only |
| watchtower | Bring down the watchtower | malice | 15 | RuinWish (tower, WATCHTOWER) | town: tower | -- | 1 | warning (1) | requires only |
| tax_collector | Strike down the cruel tax collector | vengeance | 10 | PunishWish (TAX COLLECTOR, seen) | -- | hunts_tax_collector | 1 | lost_lamb (1) | -- |
| informer | Kill the informer, unseen | vengeance | 15 | PunishWish (INFORMER, unseen) | -- | hunts_informer | 1 | first_prayers (1) | -- |
| child | Save my child | salvation | 15 | RescueWish | town: soldiers | unaware_town | 1 | feud (2) | requires only |
| brother | Get my brother out of the town | freedom | 10 | MercyWish | town: gates | shuts_gates | 1 | tax_collector (1) | requires only |
| sign | Show me a sign | devotion | 5 | SignWish | -- | -- | 1 | first_prayers (1) | -- |
| family | Show yourself to my family | devotion | 10 | FamilyWish | -- | -- | 1 | warning (1) | -- |
| bailiff | Stop the bailiff | prosperity | 15 | BailiffWish | -- | -- | 1 | lost_lamb (1) | -- |
| neighbours | Let my neighbours believe | devotion | 10 | NeighboursWish | -- | -- | 1 | spoiled_harvest (1) | -- |
| bully | Scare off the bully, unharmed | freedom | 10 | FrightWish | -- | unaware_town | 2 | mask (2) | -- |
| pressed | Free the pressed man | freedom | 15 | PressedWish | town: soldiers | unaware_town, razes_barracks | 2 | usurper (2) | requires only |
| barn | Burn the tithe barn | malice | 10 | RuinWish (barn, TITHE BARN) | town: barn | razes_bread | 3 | feud (2) | requires only |
| sergeant | Strike down the cruel sergeant | vengeance | 15 | PunishWish (SERGEANT, soldier) | town: soldiers | -- | 3 | three_omens (2) | requires; shadows lamb_merciful |
| heretic | Save the heretic from the pyre | salvation | 15 | PressedWish (temple, HERETIC) | town: temple | burns_temple, unaware_town | 4 | three_omens (2) | requires only |
| family_out | Get my family out of the town | salvation | 15 | MercyWish (count 3) | town: gates | shuts_gates | 4 | trial (2) | requires only |
| zealot | Strike down the zealot, unseen | vengeance | 15 | PunishWish (ZEALOT, clergy) | town: clergy | -- | 5 | feud (2) | requires only |
| priest | Turn the doubting priest | devotion | 15 | NeighboursWish (DOUBTING PRIEST, clergy) | town: clergy | -- | 5 | mask (2) | requires only |

#### The Tier 1 candidates made general (6)

| id | Title | New text (HUD) | Type | Rew | Runner (params) | Requires | Clashes | Home (tier) | Change |
|---|---|---|---|---|---|---|---|---|---|
| unheard_omen | Unheard Omen | Win before the bell tolls | malice | 15 | AtWinWish (no_toll) | town: bell | **wakes_town** | warning (1) | text, how, why_not general off the Warning; absorbs lamb_silent |
| sacred_mercy | Sacred Mercy | Keep the temple whole | devotion | 10 | KeepPlaceWish (temple, TEMPLE), keep | town: temple | burns_temple | warning (1) | text only |
| peaceful_streets | Peaceful Streets | Keep the quiet streets in peace | salvation | 10 | KeepQuarterWish (QUIET STREETS), keep | -- (focus at bind) | -- | warning (1) | centre from the focus (6.3), not only post_of() |
| unseen_famine | The Unseen Hand | Win unseen | malice | 15 | AtWinWish (unseen) | -- | **wakes_town**, **seen_goal** | spoiled_harvest (1) | title, text, how, why_not; shadows crown_shall_starve (kept) |
| lamb_shelter | Shelter of the Forgotten | Keep the widow's house whole | prosperity | 10 | KeepPlaceWish (house, WIDOW'S HOUSE), keep | town: house (focus at bind) | -- | lost_lamb (1) | place `house` near the focus; absorbs bread_for_the_poor |
| lamb_merciful | The Merciful God | Let no soldier die | salvation | 10 | KeepAliveWish (group soldiers), keep | town: soldiers | **kills_soldiers** | lost_lamb (1) | group = every soldier of the town, not the director's hunters; shadows sergeant |

How-lines (verbs only, R1): unheard_omen "Win the night before the bell tolls"; sacred_mercy as today; peaceful_streets as today;
unseen_famine "Win the night before the town rises in alarm"; lamb_shelter "Leave the WIDOW'S HOUSE whole: no blow, fire or rot on it";
lamb_merciful "Kill no SOLDIER all night".

Absent lines (the plate's fallback words): unheard_omen "the bell is not to be silenced tonight" (Lamb's, kept); sacred_mercy "the town's
temple is not there to keep"; peaceful_streets "no quiet street lies in the night's way"; unseen_famine "the night cannot be won unseen";
lamb_shelter "no house stands in the night's way"; lamb_merciful "no soldier walks the town tonight".

#### The mission-bound candidates (17, text and runner unchanged)

| id | Title | Text | Type | Rew | Runner | Requires (mission:) | Home (tier) |
|---|---|---|---|---|---|---|---|
| fathers_return | A Father's Return | Bring the watchman home | reunion | 15 | WatchmanWish (home) | watchmen | warning (1) |
| eyes_of_the_crown | Eyes of the Crown | Silence the Crown's eye | vengeance | 15 | WatchmanWish (at_post) | watchmen | warning (1) |
| poor_fortune | A Poor Man's Fortune | Spare the poor man's coin | prosperity | 10 | DebtorWish (poor), keep | debtors | tax_collector (1) |
| corrupt_collector | The Corrupt Collector | Drive the corrupt collector off his round | vengeance | 15 | CollectorWish (abandon) | collectors | tax_collector (1) |
| merchant_plea | The Merchant's Plea | Spare the merchant's goods | prosperity | 10 | DebtorWish (merchant), keep | debtors | tax_collector (1) |
| broken_authority | Broken Authority | Send the marked collector back empty-handed | malice | 15 | CollectorWish (stopped) | collectors | tax_collector (1) |
| bloodless_rebellion | Bloodless Rebellion | Deny the tribute without a collector's death | freedom | 15 | KeepAliveWish (collectors), keep | collectors | tax_collector (1) |
| rival_miller | The Rival Miller | Be rid of the rival miller | ambition | 15 | RivalWish | rival_mill (+ town: mills) | spoiled_harvest (1) |
| farmers_prayer | The Farmer's Prayer | Let the farmer's granary stand | prosperity | 10 | KeepPlaceWish (granary), keep | granaries | spoiled_harvest (1) |
| crown_shall_starve | The Crown Shall Starve | Let no load reach the Citadel | malice | 15 | ReserveWish, keep | reserve | spoiled_harvest (1) |
| lamb_friend | No One Left Behind | Get his friend out of the town with him | freedom | 15 | MercyWish (follow) | charge | lost_lamb (1) |
| lamb_fearless | Freedom from Fear | Let him leave with no one hunting him | freedom | 15 | AtWinWish (no_pursuer) | charge | lost_lamb (1) |
| answer_my_prayer | Answer My Prayer | Let the frightened man pray | salvation | 15 | CandidateWish (one, afraid) | candidates | first_prayers (1) |
| hidden_faith | The Hidden Faith | Keep our old shrine hidden | devotion | 10 | HiddenFaithWish, keep | shrine | first_prayers (1) |
| divine_proof | Divine Proof | Show us one wonder together | ambition | 15 | CandidateWish (group) | candidates | first_prayers (1) |
| shared_devotion | Shared Devotion | Let the poor pray together | devotion | 15 | CandidateWish (count 5) | candidates | first_prayers (1) |
| abandoned_soul | The Abandoned Soul | Bring the lost doubter to pray | reunion | 15 | CandidateWish (one, lost) | candidates | first_prayers (1) |

Their routes stay as proven (Wish Rework rulings) until the shared gate re-runs them (section 8); `shared_devotion`'s late bind failure
(fewer than five candidates) stays a late failure with a fallback, as today. All 17 have min_tier 1 and no clash tag: their caps already
keep them on their own mission.

### 3.3 Type spread after the merge

| Type | General | Mission-bound | All |
|---|---|---|---|
| Salvation | child, heretic, family_out, peaceful_streets, lamb_merciful | answer_my_prayer | 6 |
| Vengeance | tax_collector, informer, sergeant, zealot | eyes_of_the_crown, corrupt_collector | 6 |
| Prosperity | bailiff, lamb_shelter | poor_fortune, merchant_plea, farmers_prayer | 5 |
| Freedom | brother, bully, pressed | bloodless_rebellion, lamb_friend, lamb_fearless | 6 |
| Ambition | -- | rival_miller, divine_proof | 2 |
| Reunion | -- | fathers_return, abandoned_soul | 2 |
| Devotion | sign, family, neighbours, priest, sacred_mercy | hidden_faith, shared_devotion | 7 |
| Malice | moneylender, watchtower, barn, unheard_omen, unseen_famine | broken_authority, crown_shall_starve | 7 |

Ambition and Reunion stay mission-bound only (no general wish of either type exists today; adding one is new content, out of scope).

## 4. Data model

- `WishDef` gains:
  - `requires: PackedStringArray` -- the caps the wish needs (section 5). Not the old power `needs` the Wish Rework removed; a
    different word so nobody confuses the two.
  - `home: String` -- the mission id it is proven on (section 8). Every pool wish has one; trait wishes have none.
  - `func general() -> bool` -- no `requires` entry is a mission cap.
  - `mission_id` keeps meaning "the family it was written for" (titles, tests, the old why_not() lines); nothing filters on it any more.
- New `WishPool` (`src/game/descend/wish_pool.gd`, static, no state but the test hook):
  - `all() -> Array[WishDef]`: `WishBook.pool()` (18, its order) then each family's defs in `MissionWishes.FAMILIES` order, the two
    merged ids left out. Built once; the draw, the fallbacks and the Descent compare defs by identity (ruling C17).
  - `ALIASES`, `find(id)` (an alias resolves to its survivor), `POOL_SALT := 0x7A31` (the old `MissionWishes.MISSION_SALT` value).
  - `MISSION_CAPS` (section 5.2), `caps(mission_id: String, def: MissionDef, city: CityDef) -> PackedStringArray`.
  - `eligible(d, tier, tags, powers, caps, skip) -> bool`, `ranked(seed, tier, tags, powers, caps, skip) -> Array[WishDef]`,
    `pick(ranked, count) -> Array[WishDef]`, `compatible(a, b) -> bool` (moved from `MissionWishes`).
  - `register_for_test(mission_id, defs)` / `clear_test()`: a test's own list for nights of `mission_id` (replaces `all()` there, filters
    still apply); `[]` means "no override".
- `MissionWishes` keeps its builders and becomes data: `pool(mission_id)` returns the defs whose `home` is that mission and that it wrote
  (the Lamb's four, the Harvest's four after the merge), `find()` forwards to `WishPool.find()`, `register_for_test()`/`clear_test()`
  forward to `WishPool`'s. `ENABLED`, `has()`, `ranked()`, `pick()` go (callers migrate); `compatible()` forwards to `WishPool`.
- `WishBook.pool_for()` loses its family early return and stays a plain helper (the 18 by min_tier). The Descent no longer calls it.

## 5. Requirements and caps (decision 4: before the draw)

### 5.1 Town caps (read from the city and the mission def, so the board card can read them too)

| Cap | Given when | Read from |
|---|---|---|
| temple | the city has a temple | `CityDef.structures()` role `temple` (or its landmark) |
| bell | the night has a bell | the board mission's response profile (`ResponseProfile.bell`, `m.response_profile(...)`) |
| soldiers | the city spawns soldiers | `CityDef.soldiers() > 0` |
| gates | the city has gates out of its walls | `CityDef.gate_exits()` not empty |
| house | the city has dwellings | `CityDef.houses()` not empty |
| tower | the city has a watchtower | `CityDef.structures()` role `tower` |
| barn | the city has a barn | `CityDef.barns()` not empty |
| mills | the city has the two mills | `CityDef.structures()` art tags `RivalWish` uses |
| clergy | the city spawns clergy | `CityDef.spawn_roles()` |

The implementer checks each read against the live Town once per city (a test, section 9): a cap the city claims must be one the live
town gives. Where a city cannot say (a cap no CityDef read decides), the cap is left out of the table and the wish's `choose()` decides
late, as today.

### 5.2 Mission caps (declared, like `TierBook.MISSION_TAGS`)

`WishPool.MISSION_CAPS`, keyed by the board mission's base id (`MissionBook.split_city(id)[0]`, so a Capital version gives the same):

| Mission | Caps | The director accessors behind them (read-only, already there) |
|---|---|---|
| warning | watchmen | StarfallDirector: stars_total, star_stopped, watchman, released, post_of |
| tax_collector | collectors, debtors | TributeDirector: quarries, debtor houses |
| spoiled_harvest | granaries, reserve, rival_mill | HarvestBoardDirector: granaries, secured, attainable; Aldermere's mills |
| lost_lamb | charge | LambBoardDirector: acolyte, hide_spot, pursuing, seized |
| first_prayers | candidates, shrine | PrayersBoardDirector: candidates, afraid, doubters, signed, shrine, report_started |

No other mission declares a cap, so the 17 mission-bound wishes are heard only on their own mission (in any town that gives their town
caps). A Hunt, a rite and The Long Night declare none. A test (section 9) holds the table honest: every declared cap's accessors exist on
that mission's director, and every Tier 1 board night of that mission binds each of its mission-bound wishes on seeds 1-3 (or falls back
only where today's rulings already allow: `shared_devotion` on a three-doubter-short night).

## 6. Draw rules

### 6.1 Order

1. `caps = WishPool.caps(def.id, def, city)`; `skip` = the shadows of the night's trait first picks (as today).
2. `ranked = WishPool.ranked(wish_seed, tier, def.mission_tags, powers, caps, skip)`: the whole `all()` shuffled by an RNG seeded
   `wish_seed ^ POOL_SALT`, then filtered. Shuffling before filtering keeps the order the same for every filter, so the card (allowed
   powers) and the night (the loadout) agree whenever the loadout reaches the card's wishes (ruling C17).
3. `eligible(d)`: `d.min_tier <= tier`; no clash with the tags; `routable(d, powers)`; every `requires` cap in `caps`; not in `skip`;
   not a trait wish.
4. `pick(ranked, count)`, count = `TierBook.wishes(tier) - traits.size()`: the first, then each next one compatible with every one
   already picked, until `count`.
5. **Compatible** (Wish Rework R7, now on every tier): another type; not both keep wishes; neither lists the other in `shadows`. People
   and buildings are never shared (`taken`, as today).
6. The night `choose()`s each pick in order (wisher and own targets, before the director's setup). A pick the town cannot give is
   replaced by the next compatible wish down the rest of `ranked`, and the plate says so (`FALLBACK_NOTE % absent`): this is today's
   Tier 1 path, now for every tier (on Tier 2-5 a skip used to be silent; the card now shows the picks, so the plate names a swap).
7. `attach()` binds every `MissionWish` once the director is set up (today's `_bind_mission`); a late bind failure falls back to the next
   compatible wish whose people are lay and none of the director's (today's `_bind_replacement`).
8. Traits (decision 5): unchanged. From Tier 3 each trait's wish takes its own slot after the ordinary picks are heard
   (`hear_traits()`), and the late ordinary wishes go on down the same rest of `ranked` with the same compatibility.
9. `--wishes=<id,...>` (`Mission.forced_mission_wishes`, renamed in code only if the implementer wants; the flag keeps its name) replaces
   the picks on any tier, ignoring every filter, as today on Tier 1. `WishPool.find()` resolves the ids, aliases included.

### 6.2 Seeds (no other draw moves)

- The ranking RNG is its own: `wish_seed ^ POOL_SALT` (0x7A31, the Tier 1 pick's old salt). Not `WishBook.TRAIT_SALT` (0x5A17), not
  `TraitBook.SALT`.
- `choose()`/`bind()` draw from `Descent._rng` seeded `wish_seed`, as today; the crowd's RNG is never touched.
- `Descent.seed_for(night, id)` is unchanged and still ignores `--seed`.
- What moves: the wishes heard on every board night (Tier 1 families now hear the shared pool; Tier 2-5 and Tier 1 Hunts hear six new
  general wishes and a new order). Their reservations move directors' people, so board reference rows move (section 10). No non-board
  row may move.

### 6.3 Keep wishes that choose their own place (R6 kept)

`lamb_shelter` (place `house`) and `peaceful_streets` choose their building or quarter at `bind()`, from the director's focus:

- `MissionDirector.wish_focus() -> Array[Vector2]` (new, read-only virtual). Default: the points of `tags()` then the centres of
  `reserved_places` (what `route_points()` reads today, without changing it). Overrides: StarfallDirector its posts (`post_of(i)`), the
  Lamb its hide spot, the Harvest board its granaries' doors. Those overrides give exactly today's targets on the home missions.
- `house`: the standing dwelling nearest a focus point drawn with the wish's RNG, not reserved by the director, not in `taken`, no
  granary (today's `_dwelling_near` rule), within `KeepPlaceWish.FOCUS_R` (first guess 8.0; the Harvest keeps POOR_R 6.0 through its
  override, the Lamb INF). None: `bind()` fails and the next wish is heard.
- `peaceful_streets`: the ring centre is a focus point drawn with the wish's RNG (params `at` still wins, for tests). None: `bind()` fails.
- `bind()` gains `taken: Array` (the other wishes' people and places, `Descent.taken_for(null)` minus its own), so a quarter or a house is
  never one a ruin wish already took. A Ruin wish heard later avoids the quarter's ring structures because the quarter adds them to its
  `places()`.

Fixed-target general keep wishes (`sacred_mercy` the temple, `lamb_merciful` the soldiers) do not choose; they are general by decision 3
even where the mission never comes near them (Q5).

### 6.4 Runner changes (all small, each with today's behaviour as one mode)

| Runner | Change |
|---|---|
| KeepPlaceWish | place `house` (6.3); `shelter` and `poor_house` stay as aliases of `house` for tests; temple, granary, shrine unchanged |
| KeepQuarterWish | centre from `wish_focus()` when there is no `at`; adds its ring's structures to `places()` after bind |
| KeepAliveWish | group `soldiers`: every living soldier of the crowd at bind, kept by instance id; failed by any soldier's death. No per-soldier map tag (too many); the wisher's WISH tag and the how-line carry it (Q5). `collectors` and `pursuers` unchanged |
| AtWinWish | why_not() keyed by the night's mission (`Wish.heard_as`), not `def.mission_id`: the Warning, the Lamb and the Harvest keep their exact lines; any other night gets the general line ("The bell tolled first" / "The night was not won before the bell"; "The town rose in alarm first" / "The night was not won unseen") |
| MissionWish | `bind(director, taken := [])` |

Existing why_not() lines, the HELD mark and the results' type column stay as they are on every wish's own mission.

## 7. Clash tags (decision 7) and the mission audit

### 7.1 New tags

| Tag | Meaning | Wishes that clash |
|---|---|---|
| wakes_town | the goal cannot be won without the town's alarm reaching Local Emergency or its bell ringing | unheard_omen, unseen_famine |
| seen_goal | the goal is to be seen (signs shown to crowds, a public brawl) | unseen_famine |
| kills_soldiers | the main objective needs a soldier's death | lamb_merciful |

Existing tags keep their wishes: burns_temple now also clashes `sacred_mercy`; spares_houses, hunts_tax_collector, hunts_informer,
razes_bread, razes_barracks, shuts_gates, unaware_town as today. gathers_square and crowd_needed still clash with no ordinary wish.

### 7.2 Every board mission (first reading of the goals; the probe audit, 7.3, confirms or corrects before the tags are written)

| Tier | Mission | Goal, in short | Tags today | Proposed additions |
|---|---|---|---|---|
| 1 | warning | stop three warnings before the Temple | unaware_town | -- |
| 1 | tax_collector | keep the crown short of its quota | hunts_tax_collector, unaware_town | -- |
| 1 | spoiled_harvest | spoil the grain before 60 reach the Citadel | unaware_town | -- |
| 1 | lost_lamb | get the acolyte out by a clear gate | unaware_town | -- |
| 1 | first_prayers | three of the poor pray unseen at the well | unaware_town | -- |
| 2 | three_omens | show three crowds three signs | crowd_needed | seen_goal |
| 2 | feud | make two districts brawl | -- | seen_goal (probe: wakes_town?) |
| 2 | mask | find and stop two Eyes before the Temple | -- | -- |
| 2 | usurper | take Vey and Brask out of command, Oren free | -- | probe: kills_soldiers? (out of command is not death) |
| 2 | trial | break two of the trial's conditions | gathers_square, crowd_needed | probe: seen_goal? |
| 3 | vigil_flame | Wren swaps the flame unseen | -- | -- |
| 3 | festival | break the festival before 4:30 | gathers_square, crowd_needed | probe: wakes_town? |
| 3 | crowns_bread | raze granary, mill, bridge in use | razes_bread | probe: wakes_town? |
| 3 | prisoner | break her out of the stocks, out by the postern | -- | -- |
| 3 | heretic_hunt | break three standards, kill the captain | -- | kills_soldiers (the captain) |
| 4 | procession | kill the Prince before he sails | -- | probe: wakes_town? |
| 4 | bishop | burn the bishop out, then kill him | burns_temple | probe: wakes_town? |
| 4 | armoury | destroy two barracks and the armoury | razes_barracks | probe: kills_soldiers?, wakes_town? |
| 4 | sermon | silence the preacher, lead eight unseen | -- | -- |
| 4 | relic_run | swap the relic, bring it home | -- | -- |
| 5 | last_judgement | destroy the Citadel, break the city | -- | wakes_town, kills_soldiers |
| 5 | long_night | warning, the heart, the Citadel | gathers_square, crowd_needed | wakes_town, kills_soldiers |
| 5 | lantern_eye | shatter three mirrors | -- | -- |
| 5 | exodus | lead ten believers out before the last gate | shuts_gates | -- |
| 5 | heart_of_faith | burn the oil-house and the Great Temple, kill Odran | burns_temple | wakes_town |

The five retired Omen missions keep their tags; their rows are not on the board.

### 7.3 The probe audit (data, so the tags are not guesses)

A `--wish-probe` flag in `tools/dev/behaviour_check.gd` prints one line at the main win and nothing else changes:
`BEHAVIOUR probe toll=<0|1> alarm=<stage> temple=<whole|harmed|none> soldiers_dead=<n>`. A script
`tools/dev/wish_clash_audit.sh` runs every Aldermere `--board` reference row that wins (Tier 1-5, the god gate rows included) with it and
prints per mission: wins, wins with a toll, wins at Local Emergency or above, wins with the temple harmed, wins with a soldier dead.

Rule: a condition broken on every won row of a mission (and at least three rows) gives that mission the tag; broken on two thirds or more
is listed in the plan's report for the user, untagged. The results go into the rulings doc with the table above corrected.

## 8. Proof per wish (decision 6)

- Every pool wish has one home mission (tables above): 32 on the five Tier 1 missions, 9 on Tier 2 missions (Q1). Home counts: warning 7,
  tax_collector 6, spoiled_harvest 6, lost_lamb 6, first_prayers 7, three_omens 2, feud 3, mask 2, usurper 1, trial 1.
- The gate plays the home mission on the board with each of the six god types (`--god=<type>:<home tier>`, that type's own policy,
  `GodTree.keys_for(type, home tier)`), the wish forced and pursued (`--wishes=<id> --wish-route --ascend-after=60`), seeds 1-3. A pair
  passes when the main objective is won and the wish is granted on all three seeds.
- First run: every wish's routes cleared to "all six" (probe run). Then each wish's `routes` is written as one set per proven type
  (the type's keys at the home tier, exactly what was proven, Q6); a wish already proven keeps its single-key sets where the re-run still
  passes them. Second run: the claims (now only the proven types) pass 3/3. A wish no type proves is listed for the user and left out of
  `all()` until one does (a wish nobody can grant is a hidden loss, R4).
- Tooling: `tools/dev/wish_claims.gd` prints `WISHCLAIM <home> <scenario> <tier> <wish> <types...>` for every pool wish and
  `WISHPOOL <home> <count>` per home; `tools/dev/wish_gate.sh` takes `--only=<home mission>` for any home (Tier 1 scenarios warning, tax,
  harvest, lamb, prayers; Tier 2 omens, feud, mask, usurper, trial) and plays the claim's tier; `.github/scripts/kak_checks.sh wishgate F`
  accepts every home mission id (ten).
- Scripted pursuit: today's `--wish-route` steps live in each Tier 1 policy, keyed by the family's own ids. A new
  `tools/dev/routes/wish_pursuit.gd` gives one step per runner kind and god type for the ordinary and general wishes (Ruin, Punish,
  Rescue, Pressed, Mercy, Fright, Bailiff, Sign, Family, Neighbours; and for the general keep and at-win wishes, an "avoid" list the
  policy consults: the temple, the widow's house, the quiet ring, soldiers, the alarm). Each Tier 1 and Tier 2 policy calls it for any open
  wish that is not its own family's. Without `--wish-route` nothing changes a cast.
- Load: 41 wishes x 6 types x 3 seeds = 738 runs a full gate; it runs on GitHub (`kak_checks.sh wishgate <home>`, ten jobs), or locally
  only through `kak-tools/heavy.sh` on seat `wish-pool`.

## 9. The board card (constraint C17 M1: card and night agree)

- `MissionBoard.pool_wish_defs(id)` replaces `mission_wish_defs(id)`: on every tier, for a live board card (not the DEV tab, a town's,
  a rite's or a Hunt's card, as today), it runs the same `WishPool.ranked()` + `pick()` the night runs, with the night's seed
  (`Descent.seed_for(night, id)`), the mission's tags, `def.powers()` (the allowed set), `WishPool.caps(id, def, City.by_id(def.city))`,
  count `TierBook.wishes(tier) - trait_defs(id).size()` and skip = the shadows of `trait_wish_defs(id)`. Cached per night and card.
- The card does not run `choose()` or `bind()` (no town exists on the board). Because every requirement that can be known without a town
  is a cap checked on both sides, the card and the night differ only when the live town cannot give a pick (no lay wisher, a focus with no
  house near it, five candidates missing) or the loadout narrows the powers; the night's plate then names the swap, as C17 allows today.
- Row: Tier 1-2 "Wishes: Title (Type) · Title (Type)" (today's Tier 1 row). Tier 3-5: one row "Wishes: A · B · Wish: trait's" -- the
  ordinary picks then the trait picks, titles only if the block would pass `TRAIT_BLOCK_ROWS` (Q2). The trait row's own words are unchanged.

## 10. What changes in tests, tools and references

Tests (migrate, not delete; each keeps its intent):
- Pinned the old order or the "Tier 1-4 draws do not move" rulings: `test_wish_types` (POOL_IDS stays, TIER_IDS stays for `pool_for`),
  `test_trait_wishes` (TODAY stays for `WishBook.pool()`; its draw checks move to `WishPool`), `test_tier2_wishes`, `test_tier3_wishes`,
  `test_tier4_wishes`, `test_tier5_wishes` (their "the older pool draws exactly as before" checks retire with a note: the shared pool moves
  them by decision; replaced by `test_wish_pool` checks), `test_wishes` (`pool_for(1).size() == 10` stays true; draws via `WishBook.draw`
  stay as a helper test).
- Registered a family's candidates or `[]`: `test_mission_wishes` (has(), pick(), ranked(), pool_for(1, "warning") empty: rewritten on
  `WishPool`), `test_tier1_board`, `test_descend_hud`, `test_wish_rework_ui` (card == night on every tier now), `test_tier2_wishes`,
  `test_tier4_wishes`, `test_trait_wishes`, `test_wishes`. Where `[]` was used to "pin the old pair", the test registers the old ten
  explicitly so its check keeps its meaning.
- Family suites: `test_wishes_warning`, `test_wishes_tribute`, `test_wishes_harvest` (pool is four; `bread_for_the_poor` via the alias),
  `test_wishes_lamb` (pool is four; `lamb_silent`, `lamb_shelter` params), `test_wishes_prayers`: `MissionWishes.pick()` calls become
  `WishPool` calls on a registered list; runner checks stay.
- New `test_wish_pool.gd`: the table (41 ids, types, rewards, homes, requires, clashes, min_tier, every type present), aliases, eligibility,
  caps honesty (5.1, 5.2), no mission-bound wish on another mission (all 25 board missions x seeds 1-20), compatible picks on every tier,
  card == night (all tiers, seeds 1-20), salts (the trait and traits' draws unchanged by the pool draw), forced ids on any tier.

Tools: `behaviour_check.gd` (`--wishes` through `WishPool.find`, any tier; `--wish-probe`), `wish_claims.gd`, `wish_gate.sh`,
`.github/scripts/kak_checks.sh` (wishgate homes), `wish_rework_shots.gd` (register through `WishPool`), new `wish_clash_audit.sh`,
new `tools/dev/routes/wish_pursuit.gd`, hooks in `tools/dev/routes/god_t1/*.gd` and the Tier 2 policies.

References: every `--board` row moves (Aldermere Tier 1-5, Capital board rows, `god_t1_*`, `god_t2_*`, `wishes_t1`, `civ_traits`,
`routes_t*`, Tier 1 Hunt rows); every non-board row stays exact. They are re-recorded once, after the draw, the tags and the routes are
final (plan task SP-9), with `wish_audit.sh` before/after (`tools/dev/wish_audit_pool.tsv`) as the reason for each moved row and an
outcome-flip list (refs_check's FLIP lines): every won -> lost flip is either fixed in the scripted policy (a wish's reservation took a
person the policy relied on) or listed for the user with its cause. The god gates and the Hunt gate are read from the new rows
(`--from-refs`).

## 11. Open questions (each with the recommended answer the plan builds until the user says otherwise)

- **Q1 Homes for wishes Tier 1 cannot hear.** `child`, `bully`, `pressed`, `heretic` clash `unaware_town` (every Tier 1 night) and
  `barn`, `sergeant`, `heretic`, `family_out`, `zealot`, `priest` have min_tier 3-5, where no per-type god policy exists. *Recommended:*
  prove these nine on a Tier 2 home (Organized town, `--god=<type>:2`), forced past min_tier; their routes are Tier 2 key sets. Building
  per-type policies for a Tier 3-5 mission is its own milestone.
- **Q2 The card's row at Tier 3-5.** *Recommended:* one "Wishes:" row with the ordinary picks then the trait picks; types shown when it
  fits in `TRAIT_BLOCK_ROWS` (3), titles only when not. Tier 1-2 keep today's row.
- **Q3 Compatibility on every tier** (another type, not two keep wishes, no shadow pair). *Recommended:* yes; it is the Tier 1 rule (R7)
  and a Tier 3 night with three wishes still has eight types to choose from.
- **Q4 "Win unseen" beside the shared Unseen bonus.** Tier 1 board missions keep an `UnseenObjective` bonus (`TierBook.with_unseen`), so
  `unseen_famine` there pays twice for one quiet night. *Recommended:* allow it, as the Harvest already did with An Unseen Famine.
- **Q5 R6 for the fixed general keep wishes.** The temple and "no soldier dies" may lie far from the mission's work, so on some nights they
  are held for free; "no soldier dies" also carries no per-soldier tag. *Recommended:* accept (decision 3 names them general); the probe
  audit (7.3) lists missions where the temple was never harmed and no soldier died in any reference, for the play test to judge.
- **Q6 Route sets for new proofs.** *Recommended:* one set per proven type: that type's keys at the home tier (two at Tier 1, four at
  Tier 2), exactly what the gate proved. Single keys would claim more than was proven.
- **Q7 Type of each merged wish** (decision 1 keeps types, but a merge must pick one). *Recommended:* `unheard_omen` stays Malice 15
  (`lamb_silent` was Devotion 15); `lamb_shelter` stays Prosperity 10 (`bread_for_the_poor` was Salvation 10).

## 12. Risks

- **Unproven wishes until the gate runs.** The 18 ordinary wishes have no proven routes today; once the pool is shared, Tier 1 nights
  hear them with only two starter powers (e.g. a Dominion night asked to burn a house). Nothing lands before SP-8 writes their routes.
- **Reference churn.** Every board row moves, including Hunts and god gates; the outcome-flip list may be long, and some flips will need
  policy fixes (the tuning rule: fix the scripted policy, never weaken the opposition).
- **Gate load.** 738 gate runs; the T2 homes need `--wish-route` hooks in Tier 2 policies that do not exist yet.
- **Card / night drift.** Town caps read from `CityDef` must match the live Town; a wrong cap shows a wish the night swaps. The caps
  honesty test guards it.
- **Focus at bind.** Some Tier 2-5 directors may have no tags yet when `attach()` binds; then `lamb_shelter` / `peaceful_streets` fail to
  bind and fall back (correct, but they would be heard less there). SP-3's audit counts these.
- **Saves.** Source ids keep the wish id; the two merged ids never reappear, so nothing banks twice.

## 13. User decisions 2026-12-07

**Q1-Q7:** the recommended answers above, as written.

**The wish's voice (binding for every wish, now and later).** A wish is a need of the person who prays, in their own voice, never a
win condition. Two lines:
1. The wish text (`text`, on the card, the HUD and the results): what the wisher asks of the god, often with a reason. Never "win",
   "keep X whole" or a number.
2. The how-line (`how`): the plain act, verbs only (ruling R1), as today; the condition lives here.

The words must fit who the wisher is (the runner's choose(): the person in need, or a neighbour praying for them): "my" only when the
wisher is the one in need, else "his/her/our". The implementer checks each against its runner's wisher and adjusts the pronoun, never the
meaning.

| id | Text before | Wish text (voice) | How-line |
|---|---|---|---|
| unheard_omen | Win before the bell tolls | Let the bell stay silent tonight | Win the night before the bell tolls |
| sacred_mercy | Keep the temple whole | Spare the temple where I was wed | Keep the TEMPLE whole: no blow, fire or rot on it |
| peaceful_streets | Keep the quiet streets in peace | Let my street sleep in peace | Harm no house and kill no townsfolk in the QUIET STREETS |
| unseen_famine | Win unseen | Do it unseen, or they will punish us all | Win the night before the town rises in alarm |
| lamb_shelter | Keep the widow's house whole | Spare my house, it is all I have | Leave the WIDOW'S HOUSE whole: no blow, fire or rot on it |
| lamb_merciful | Let no soldier die | My son serves with the soldiers. Let no soldier die | Kill no SOLDIER all night |
| bailiff | Stop the bailiff | Keep the bailiff from my door | as today |
| pressed | Free the pressed man | Free my husband from the press gang | as today |
| bully | Scare off the bully, unharmed | Scare off the bully, but do not hurt him | as today |
| informer | Kill the informer, unseen | Kill the informer, and let no one see | as today |
| poor_fortune | Spare the poor man's coin | Spare my coin, it is all I have | as today |
| merchant_plea | Spare the merchant's goods | Spare my goods, or my children starve | as today |
| corrupt_collector | Drive the corrupt collector off his round | Drive the cruel collector from our street | as today |
| broken_authority | Send the marked collector back empty-handed | Let not one coin of ours reach the Treasury | as today |
| bloodless_rebellion | Deny the tribute without a collector's death | Keep our coin, but let no man die for it | as today |
| crown_shall_starve | Let no load reach the Citadel | Let the crown go hungry, as we do | as today |
| farmers_prayer | Let the farmer's granary stand | Spare my granary, it feeds my family | as today |
| lamb_fearless | Let him leave with no one hunting him | Let my brother leave without the hounds behind him | as today |

Every other wish already reads as a prayer and keeps its text. Tests that compare wish text compare the new text.
