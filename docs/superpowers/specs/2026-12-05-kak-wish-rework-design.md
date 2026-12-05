# KAK Wish Rework (GDD roadmap step 3, P0 Wishes): design

Status: approved 2026-12-05; the user accepted all answers in §12.
Branch: `feat/wish-rework`, cut from the trait-wishes branch (`ci/feat-trait-wishes`, not yet landed). Plan:
`docs/superpowers/plans/2026-12-05-kak-wish-rework.md`.
Reads with:
- the user's GDD, text copy `vfxProve-warning/.superpowers/sdd/warning/gdd-mission-rework.md`: "05 / WISH SYSTEM", "06 / WISH RULES",
  each Tier I mission's "Candidate wishes", "Verification matrix", roadmap row "3 · P0 Wishes";
- the Tier 1 missions as built: `.superpowers/sdd/tier1-rework/*.md`, `warning-rulings.md` (W-R1..W-R22),
  `docs/KAK_T1Rework_{Tribute,Harvest,LostLamb,FirstPrayers}_Rulings.md`;
- Trait Wishes: `docs/superpowers/specs/2026-12-04-kak-trait-wishes-design.md` (on this branch).

Words used here:
- **type**: one of the GDD's eight wish categories. In code it is `WishDef.category` (the field Trait Wishes already added).
- **deed** wish: granted the moment its outcome happens, and never undone.
- **keep** wish: protects something. It shows as **held** while the thing is safe, and pays only if it still holds at the ascent.
- **at-win**: judged once, at the main objective's win.
- **starter routes**: what a god can do with only its own two Tier 1 powers (Veil doom + blight, Ruin smite + ember, Death
  deathmark + raise, Passage skylift + windfall, Decree noleave + breath, Dominion whisper + discord).

## 0. Intent

The GDD's step 3 rebuilds wishes as optional, outcome-based mortal requests. A wish names what the mortal wants to happen, never
which power to use. Tier 1 wishes come from the mission being played, so each one sits in the middle of that mission's own world
(its watchmen, collectors, granaries, acolyte or poor) and asks the player to play it a certain way: gently, quietly, precisely, or
cruelly. The exit gate is the GDD's: **no impossible wishes, no duplicate rewards, no forced waits.**

## 1. The user's approved decisions (2026-12-05, binding)

1. **Eight types replace today's kinds:** Salvation, Vengeance, Prosperity, Freedom, Ambition, Reunion, Devotion, Malice. Every wish
   has one: the 18 ordinary wishes are retagged, the 18 trait wishes keep theirs, and the 25 new Tier 1 candidates get one.
2. **Outcome only, never a named power.** `WishDef.needs` is dropped. The four Mind Whisper wishes (brother, family_out,
   neighbours, priest) are rewritten as outcomes any route can reach. The two sign wishes ("Show me a sign", "Show yourself to my
   family") stay, as Devotion: the outcome is that the wisher (or the family) witnesses a wonder, by any power.
3. **Tier 1 nights draw only from their mission's own five GDD candidates** ("mission's 5 only"), two heard per night, a compatible
   pair. Today's ten Tier 1 ordinary wishes leave Tier 1 (`min_tier` 2). Each candidate must be proven grantable by at least one
   route on Aldermere with the night's powers. A candidate that cannot work against the mission as built is said so here, with the
   smallest change, as a question (§12). None is dropped silently.
4. **Lifecycle and ledger:** Heard, then Granted, Failed or Unanswered. Irreversible outcomes grant at once. Keep wishes show as
   held, and pay only if they still hold at the ascent. One payout per wish (a source-id ledger). A crisis the god made pays nothing,
   defined per wish that could be farmed (§6.4).
5. **Rewards unchanged:** 20 x tier Divine Power per banked wish (`GodNight.WISH_DP`) plus the wish's believers at the tier's
   multiplier. A clean ascent banks; caught after the win loses them.
6. **Not in scope:** the player choosing wishes (offered 4, pick 2: P1), emergent prayers, pacts, the Vessel of Prayers. Tiers 2-5
   keep the old pool, retagged and outcome-only.
7. **Trait wishes keep working** and carry their types. Non-trait Tier 2-5 nights may change only where an old wish was rewritten.

## 2. Design rules (from the GDD and the mission lessons; binding on every task)

- **R1 Outcome only.** No wish checks a power key, a cast count or a god type to grant or fail. How-lines use verbs only
  (MissionVerbs), never a power name.
- **R2 Actionable from 0:00.** Every wish's target exists, is tagged and can be acted on from the first second. No wish waits for
  an event to unlock it. (Timed rescues keep their "engage" click: the player starts them.)
- **R3 No luck.** No wish depends on street traffic or a random passer-by. Targets are placed or chosen at the descent.
- **R4 No hidden losses.** Every failure is bannered (A PRAYER GOES UNANSWERED) and named on the plate's how-line.
- **R5 Nothing free at the draw.** `choose()`/`bind()` reject a target whose outcome already holds (Trait Wishes §4.5.5).
- **R6 A keep wish guards something in the mission's way.** Its thing stands where the main objective's work happens (a post, a
  granary, a debtor's door, the acolyte's road), so keeping it costs the player a choice. A thing nothing could reach is not a keep
  wish (this rule is why three candidates change in §8).
- **R7 Compatible pair.** The two Tier 1 wishes of a night are never of the same type, never both keep wishes, never share a
  person or building, and each has a proven route with the night's powers (§5.3).
- **R8 Independent of the win, but paid only with it.** A wish can be worked on whether or not the main objective is done; it pays
  only on an ascent after the main win (`Descent.earned()` already returns 0 without the main).

## 3. The eight types, every wish

### 3.1 The type table

| Type | GDD meaning | Ordinary (Tier 2-5) | Trait (Tier 3+) | Tier 1 candidates |
|---|---|---|---|---|
| Salvation | survive danger or persecution | child, heretic, family_out | religious_accused, wind_blamed | Peaceful Streets, Bread for the Poor, The Merciful God, Answer My Prayer |
| Vengeance | a wrongdoer punished or losing influence | tax_collector, informer, sergeant, zealot | curfew_captain, religious_preacher, storm_steward | Eyes of the Crown, The Corrupt Collector |
| Prosperity | keep livelihood, goods, property | bailiff | storm_bailiff, bell_metal | A Poor Man's Fortune, The Merchant's Plea, The Farmer's Prayer, Shelter of the Forgotten |
| Freedom | escape confinement or an obligation | brother, bully, pressed | curfew_breaker, bell_workers | Bloodless Rebellion, No One Left Behind, Freedom from Fear |
| Ambition | gain a position, influence, opportunity | — (WR-Q2) | festival_master, wind_warden | The Rival Miller, Divine Proof |
| Reunion | reunite separated (living) mortals | — (WR-Q2) | festival_lovers, storm_husband | A Father's Return, The Abandoned Soul |
| Devotion | worship safely, a place of prayer | sign, family, neighbours, priest | curfew_window, religious_listeners | Sacred Mercy, A Silent Departure, The Hidden Faith, Shared Devotion |
| Malice | misfortune to a rival or hostile institution | moneylender, watchtower, barn | festival_ruin, wind_row, bell_scaffold | Unheard Omen, Broken Authority, The Crown Shall Starve, An Unseen Famine |

All eight types exist in the game after this step (Ambition and Reunion through the Tier 1 candidates and the trait wishes). The
ordinary Tier 2-5 pool has no Ambition or Reunion wish; see WR-Q2 for why none is added here.

### 3.2 The 18 ordinary wishes, retagged

| id | Text (HUD) | Type | Tier | Class | Change |
|---|---|---|---|---|---|
| moneylender | Burn the moneylender's house | Malice | 2 (was 1) | deed | type only |
| watchtower | Bring down the watchtower | Malice | 2 (was 1) | deed | type only |
| tax_collector | Strike down the cruel tax collector | Vengeance | 2 (was 1) | deed | type only |
| informer | Kill the informer, unseen | Vengeance | 2 (was 1) | deed | type only |
| child | Save my child | Salvation | 2 (was 1) | deed (timed) | type only |
| brother | **Get my brother out of the town** (was "Lead my brother out") | Freedom | 2 (was 1) | deed | **rewritten (§4)** |
| sign | Show me a sign | Devotion | 2 (was 1) | deed | type only |
| family | Show yourself to my family | Devotion | 2 (was 1) | deed | type only |
| bailiff | Stop the bailiff | Prosperity | 2 (was 1) | deed (timed) | type only |
| neighbours | Let my neighbours believe | Devotion | 2 (was 1) | deed | **rewritten (§4)** |
| bully | Scare off the bully, unharmed | Freedom | 2 | deed | type only |
| pressed | Free the pressed man | Freedom | 2 | deed (timed) | type only |
| barn | Burn the tithe barn | Malice | 3 | deed | type only |
| sergeant | Strike down the cruel sergeant | Vengeance | 3 | deed | type only |
| heretic | Save the heretic from the pyre | Salvation | 4 | deed (timed) | type only |
| family_out | **Get my family out of the town** (was "Lead my family out") | Salvation | 4 | deed | **rewritten (§4)** |
| zealot | Strike down the zealot, unseen | Vengeance | 5 | deed | type only |
| priest | Turn the doubting priest | Devotion | 5 | deed | **rewritten (§4)** |

`pool()` keeps its order and its 18 entries, so `pool_for(2..5)` shuffles exactly as today. Moving the first ten from `min_tier` 1
to 2 changes no Tier 2+ pool (they were already in it).

### 3.3 The 18 trait wishes

Their `category` is kept as Trait Wishes set it; only the old `kind` string goes:
festival_ruin Malice, festival_master Ambition, festival_lovers Reunion; curfew_breaker Freedom, curfew_window Devotion,
curfew_captain Vengeance; religious_listeners Devotion, religious_preacher Vengeance, religious_accused Salvation; storm_bailiff
Prosperity, storm_husband Reunion, storm_steward Vengeance; wind_row Malice, wind_blamed Salvation, wind_warden Ambition;
bell_scaffold Malice, bell_workers Freedom, bell_metal Prosperity. All are deeds (Trait Wishes rule 7). Their draw (`trait_pick`,
`draw_trait`, `shadows`, the card's trait row) is untouched.

## 4. The four rewritten wishes (outcome only)

Each keeps its id, its place in `pool()`, its reward, its clashes and **its `choose()` exactly** (same people, same RNG calls), so a
night that drew it draws the same people. Only what grants it changes.

| id | Outcome (granted when) | Fails when | How-line (verbs only) | Runner change |
|---|---|---|---|---|
| brother | The BROTHER is out of the town alive: he leaves by a gate (`Crowd.escaped`), or stands outside the walls (`Walls.outside()`, the shared out-of-the-walls test) for OUT_HOLD 1.0 s, when the runner escapes him (`Crowd.escape`). | He dies first; the wisher dies first. | "Lead, banish or scare the BROTHER out of the town" | MercyWish: drop the WHISPERED-only test. New: while the brother is frightened (RescueWish.TURNED's PANIC/FLEE, or SHELTER from a fright), the runner aims him at the nearest gate exit, re-aimed every 0.5 s ("ready to run": he takes the fright as his chance). A whispered brother within EXIT_REACH of a gate escapes, as today. |
| family_out | The same for each of the three FAMILY; granted when the last is out. | One dies first. | "Lead, banish or scare each of the FAMILY out of the town" | Same rule per member (count 3). |
| neighbours | Each NEIGHBOUR has seen a wonder: a cast of any power landing within SEE 4.0 of him while he is out of doors, he unhurt by it; he believes at once. Granted at the third. | A neighbour dies before he believes. | "Show each NEIGHBOUR a wonder without hurting him" | NeighboursWish: the believe-step becomes FamilyWish's on_cast() rule plus an unhurt check (health at full after the cast's own delay). `NEAR` and the walk-to-wisher test go. |
| priest | The DOUBTING PRIEST has seen a wonder (as above), unhurt. | He dies first. | "Show the DOUBTING PRIEST a wonder without hurting him" | Same runner, count 1. `route` stays in params, so `choose()` picks the same priest. |

The sign wishes keep their rule ("any power cast near the WISH"): a wonder is any cast, as today. (First Prayers keeps its own
narrower wonder list, `PrayersBoardDirector.WONDERS`, for its main objective; the two are not merged: WR-Q11.)

## 5. Tier 1: the mission's own five

### 5.1 Where they come from

`MissionWishes.pool(mission_id) -> Array[WishDef]` (new file) holds each Tier 1 family's five, in the GDD's order. A Tier 1 board
night of one of the five families (`warning`, `tax_collector`, `spoiled_harvest`, `lost_lamb`, `first_prayers`) hears two of them and
nothing from `pool()`. Any other Tier 1 night (the Tier 1 Lantern Hunt "Hide the faithful", which hears wishes through
`Mission.has_descent`) is WR-Q1.

### 5.2 Two-phase hearing

Most Tier 1 targets are the director's own people (watchmen, collectors, candidates), appointed in the director's `setup()`, after
`Descent.reserve()` hears today's wishes. So a Tier 1 wish is heard in two steps:

1. **`choose()`**, before the director's setup (where wishes are heard today): the wisher, and any lay person or building the wish
   owns itself (the follower, the miller, the mill, the poor house). These are reserved as today, so the director never takes them.
2. **`bind(director) -> bool`** (new, on a `MissionWish` base class), in `Descent.attach()`, once the director is set up: the
   director's people or places the wish names (which watchman, collector, debtor house, granary, candidate, the acolyte's shelter).
   It reads the director through read-only accessors (§9); it never moves, holds or reserves the director's people.

A wish whose `bind()` fails (the town cannot give it) is dropped and the next compatible candidate is heard in its place, its wisher
chosen from lay people the director has not taken; the plate says "<what>: another prayer is heard" (Trait Wishes'
`Descent.FALLBACK_NOTE`, its `absent` words).

### 5.3 The pick (card and night agree)

`MissionWishes.pick(mission_id, seed, powers) -> Array[WishDef]`, defs only, no crowd, so the board card can show it:
1. Keep the candidates whose `routes` the night's `powers` meet (§7.3). An empty `powers` is "not known" and keeps all.
2. Shuffle them with an RNG seeded `seed ^ MISSION_SALT` (new salt, like `WishBook.TRAIT_SALT`), so the pick never moves another draw.
3. Take the first; then the first after it that is compatible with it (R7: other type, not both keep, no listed `shadows`).
4. Return those two (or fewer when no compatible second exists: tested never to happen with all six starter loadouts).

The night runs the same pick with the same seed, then `choose()`/`bind()`; only a town that cannot give a target makes the night
differ from the card (§5.2's fallback, said on the plate).

## 6. Lifecycle, ledger, rewards

### 6.1 States

| State | Means | Shown |
|---|---|---|
| open | heard, not yet decided | open box, the how-line |
| held | a keep wish whose thing is safe now (provisional) | a hollow tick, "HELD" on the plate row |
| granted | a deed done (irreversible), or a held wish confirmed at the ascent | a tick, its believers |
| failed | its outcome can no longer happen | a cross, "Their prayer goes unanswered" |
| unanswered | still open when the night ended | the results only: "Unanswered" (no penalty) |
| lost | granted but the night was not ascended (caught after the win, dawn) | struck through, the reason (today's `lost_text`) |

`Wish.status` stays PENDING / DONE / FAILED. "held" is `Wish.held() -> bool` (virtual; false for every deed), read only while
PENDING. "unanswered" is PENDING at the night's end; "lost" is today's flag.

### 6.2 Classes

- **deed**: `_act()` returns DONE the moment its outcome happens. All 18 ordinary and 18 trait wishes are deeds.
- **at-win deed**: judged once when the main objective is won (`Rules.main_won`): DONE if its condition holds then, else FAILED. It
  can fail earlier, the moment its condition breaks (a toll, a death).
- **keep**: never DONE before the ascent. `held()` is true while its thing is safe; it FAILS the moment the thing is harmed. At the
  ascent `Descent.close()` turns every held keep wish into DONE (granted, then banked) and leaves an unheld one open (unanswered).
- **keep after win**: a keep wish that only holds once the main objective is won (Bloodless Rebellion): open before, held after.

### 6.3 The ledger (one payout per wish)

- Each heard wish gets a **source id**: `"<wish_seed>:<mission id>:<wish id>"`. `wish_seed` already counts the nights
  (`Descent.seed_for(night, id)`, `GodNight.wish_seed`), so a restart or an abandoned night hears the same wishes with the same ids,
  and a counted night has new ones.
- `Descent.earned()` and `report()` read the ledger, not the live wishes: a source id pays once even if a runner is checked again.
- `DescendState` (the save) keeps the last 64 banked source ids (`banked_wishes`). Banking a source id already there banks nothing
  and logs a warning. This closes any path that replays a seed after it banked (a retry from the results, a God Night re-entry).
- `Descent.close(rules)` runs once when the night ends, before `report()`: held keep wishes become DONE on an ascent; everything else
  is left as it stands.

### 6.4 A crisis the god made pays nothing (per wish that could be farmed)

P0 has no wish that pays for undoing the god's own act (no "put out the fire", no "heal him"), so the farm risk is narrow. The
concrete rules:
1. **Timed rescues** (child, bailiff, pressed, heretic, and their trait cousins): the crisis starts only when the player engages it,
   and pays once (status latches, ledger). Unchanged: a target felled before engagement by the god's own cast engages and grants;
   by any other hand, fails with no reward.
2. **Escapes** (brother, family_out, No One Left Behind): out of the town counts however he got there; a fright the god made is a
   push, not a crisis, and pays once.
3. **Freedom from Fear**: a pursuit the god set off (moving the acolyte) still counts; the test is only whether the investigator is
   pursuing at the moment he leaves.
4. **Keep wishes**: harm by the god's own hand fails them exactly like any harm. There is no "repair" that restores a failed keep
   wish (GDD: a failed wish is not restored).
5. **Shared Devotion and Answer My Prayer** count only candidates the mission itself set up at 0:00; no wish counts a believer made by
   the wish's own act twice (the ledger counts the wish once; `BelieversObjective` counts the person once).
6. **Emergent prayers (P1)** are where farming becomes real; the ledger's source ids are built for them.

### 6.5 Rewards (unchanged)

The wish's `reward` (believers before the multiplier: 10 or 15, §8) times `TierBook.multiplier(tier)`, and `WISH_DP` 20 x tier Divine
Power per banked (`kept`) wish. Clean ascent banks; caught after the win loses them (`Descent.lost_text`). Held keep wishes count as
banked only after `close()` grants them on the ascent.

## 7. Data and code shape

### 7.1 WishDef

- `category` (StringName, one of CATEGORIES) is required for every def. `kind` is removed; `make()` takes the type in its place.
- `needs` and `WishBook.grantable()` are removed.
- New: `title` (the GDD name, e.g. "Unheard Omen"; "" for ordinary and trait wishes, whose `text` is their name), `keep` (bool),
  `at_win` (bool), `routes` (Array[PackedStringArray], §7.3), `mission_id` ("" for ordinary/trait wishes).
- `label()` returns `title` when set, else today's text-plus-trait.

### 7.2 New runners (shared) and reused ones

| Runner | Kind of wish | Used by |
|---|---|---|
| `MissionWish` (base, extends Wish) | adds `bind(director)`; `held()` virtual | every Tier 1 candidate |
| `AtWinWish` | at-win deed; param `rule`: `no_toll`, `unseen`, `no_pursuer` | Unheard Omen, An Unseen Famine, A Silent Departure, Freedom from Fear |
| `KeepPlaceWish` | keep: one building never harmed (no damage, fire or rot); param `place`: `temple`, `poor_house`, `granary`, `shelter`, `shrine` | Sacred Mercy, Bread for the Poor, The Farmer's Prayer, Shelter of the Forgotten, The Hidden Faith (with its report rule) |
| `KeepQuarterWish` | keep: in a ring, no building harmed and no lay townsman killed | Peaceful Streets |
| `KeepAliveWish` | keep (optionally after win): a group of the director's people all alive | Bloodless Rebellion, The Merciful God |
| `MercyWish` (rewritten, §4) | deed: out of the town alive | brother, family_out, and No One Left Behind (a `follow` mode) |
| `GoneWish` (trait wishes) | deed: a person gone | The Rival Miller (with its mill) |
| `WatchmanWish` (Warning) | deed: modes `home`, `at_post` | A Father's Return, Eyes of the Crown |
| `DebtorWish` (Tribute) | keep: a debtor house uncollected and whole | A Poor Man's Fortune, The Merchant's Plea |
| `CollectorWish` (Tribute) | deed: modes `abandon`, `stopped` | The Corrupt Collector, Broken Authority |
| `ReserveWish` (Harvest) | keep: no load secured | The Crown Shall Starve |
| `CandidateWish` (Prayers) | deed: modes `one` (a marked candidate believes), `group` (one wonder signs two doubters), `count` (five believers) | Answer My Prayer, The Abandoned Soul, Divine Proof, Shared Devotion |

"Harmed" for a building is one helper, `Wish.harmed(crowd, s) -> bool`: destroyed, hit points below full, burning
(`ScaffoldWish._burning`'s test), or blighted (`EnvironmentField.structure_blighted`, latched by the runner). Hit points are `Structure.hp` against `max_hp`.

### 7.3 Routes (draw-time compatibility, not a grant condition)

`WishDef.routes` lists the power sets with a **proven** route (§8 and the plan's proof task): `[["blight"], ["skylift"],
["whisper"]]` means "drawable on any night whose powers include blight, or skylift, or whisper". Empty means proven for all six starter
pairs, hence drawable on every night (a god always keeps its two starters). It never affects whether the wish is granted (R1). It
replaces `needs` only as the GDD's "avoid selecting wishes that ... require unavailable powers". A route found unprovable in the
proof task is removed from `routes`, and the pair is reported. WR-Q3 asks whether the user accepts this filter.

## 8. The 25 Tier 1 candidates

Feasibility codes per god (Veil, Ruin, Death, Passage, Decree, Dominion), with its starter routes:
- **Y**: the god's gate policy already does it on its way to the win; the proof only forces the wish.
- **S**: one wish step added to the god's policy (the scripted player pursues the wish).
- **?**: believed possible, unproven; the proof decides. Until proven, the god's set stays out of `routes`.
- **N**: no route with that god's two starters; kept off that god's starter nights by `routes`.

Every how-line uses verbs only. Labels in capitals are the map tags (all Wish blue, edge-arrowed when they move).

### 8.1 The Warning (StarfallDirector)

| # | Candidate (type, class, reward) | Outcome predicate (granted) | Fails | How-line | Runner | V R De P Dc Do |
|---|---|---|---|---|---|---|
| W1 | **Unheard Omen** (Malice, at-win, 15) | The main objective is won and the bell never tolled (`rules.lantern.tolled` false at `main_won`). | The bell tolls first. | "Stop every warning before the bell can toll" | AtWinWish `no_toll` | Y Y Y Y Y Y (confirm from the forced runs: no gate route tolls on seeds 1-3) |
| W2 | **Sacred Mercy** (Devotion, keep, 10) | The TEMPLE is never harmed (no blow, fire or rot) through the ascent. | It is harmed. | "Keep the TEMPLE whole: no blow, fire or rot on it" | KeepPlaceWish `temple` | Y Y Y Y Y Y (light: see WR-Q6) |
| W3 | **A Father's Return** (Reunion, deed, 15) | The FATHER (one of the three watchmen, drawn) is alive, his warning no longer his (stopped, dreamt, or handed on), and he reaches his home door (within HOME_REACH 1.0). The runner walks him home once the director lets go of him (`released(p)`), re-aimed every 0.5 s; it pauses while he carries a warning again (a relay). | He dies first. | "Stop the FATHER's warning without killing him: he goes home" | WatchmanWish `home` | S ? ? S ? S |
| W4 | **Eyes of the Crown** (Vengeance, deed, 15) | The CROWN'S EYE (a watchman, drawn) has his warning stopped while he is still at his post (before his countdown ends). | He sets off with it. | "Stop the CROWN'S EYE at his post, before he sets off" | WatchmanWish `at_post` | Y Y Y Y Y Y |
| W5 | **Peaceful Streets** (Salvation, keep, 10) | In the QUIET STREETS (a ring of QUARTER_R 4.0 round a drawn watchman's post) no building is harmed and no lay townsman dies, through the ascent. The mission's own men (watchmen, keeper, soldiers) do not count. | A building there is harmed, or a lay townsman there dies. | "Harm no house and kill no townsfolk in the QUIET STREETS" | KeepQuarterWish | Y S Y Y ? Y |

Notes:
- W3 for Ruin, Death and Decree has one believed route: let the father hand his warning to the keeper, then stop the keeper
  unseen before he tolls (the keeper is a valid target on the board). It is unproven (the keeper's walk to the tower is short); if it
  fails, the alternative is a mission rule (WR-Q7).
- W4 and W5 pick their watchman with the wish's RNG at `bind()`, after the night's variety has placed the posts (W-R17).
- Two keep wishes (W2, W5) are never paired (R7).

### 8.2 The King's Tribute (TributeDirector)

| # | Candidate (type, class, reward) | Outcome predicate | Fails | How-line | Runner | V R De P Dc Do |
|---|---|---|---|---|---|---|
| T1 | **A Poor Man's Fortune** (Prosperity, keep, 10) | The POOR MAN's house (the last door of a drawn collector's drawn round) keeps its coin: open while a living collector is still due to knock there; **held** once none is (all due collectors removed, his door shut by a confused knock, or sealed). | Its coin enters a satchel; the house is harmed. | "Keep the collectors from the POOR MAN's door, and leave his house whole" | DebtorWish | Y Y Y Y Y S |
| T2 | **The Corrupt Collector** (Vengeance, deed, 15) | The CORRUPT COLLECTOR (one of three, drawn) is off his round alive: out of the walls, or sent home sick (TR-5). | He dies; he reaches the Treasury. | "Drive the CORRUPT COLLECTOR off his round alive: banish, lead or sicken him" | CollectorWish `abandon` | S N N Y N Y |
| T3 | **The Merchant's Plea** (Prosperity, keep, 10) | As T1, for the MERCHANT's house (see §11.2, WR-Q8). | As T1. | "Keep the collectors from the MERCHANT's door, and leave his shop whole" | DebtorWish | Y Y Y Y Y S |
| T4 | **Broken Authority** (Malice, deed, 15) | The marked COLLECTOR can no longer bring coin: he is removed (any means) before the Treasury, or reaches it empty-handed. | He secures any coin at the Treasury. | "Stop the marked COLLECTOR before he brings coin to the Treasury" | CollectorWish `stopped` | Y Y Y Y Y S |
| T5 | **Bloodless Rebellion** (Freedom, keep after win, 15) | The main objective is won with all three collectors alive (out of the walls counts as alive: kept by instance id), and none dies before the ascent. | A collector dies. | "Deny the tribute with all three COLLECTORS alive" | KeepAliveWish (after win) | ? ? N Y ? Y |

Notes:
- T1's house is chosen at `bind()` as the last of its collector's drawn round, so a careful player has 60-120 s; it is never the
  house a collector knocks first (R5).
- T2: only alive removals count. Ruin, Death and Decree have no alive removal with their starters (WR-Q4).
- T5: Veil (Blight a collector home sick and Blight houses), Ruin (Ember houses ahead, a Smite beside a carrier so he drops his
  satchel) and Decree (seal doors, Breath beside a carrier) are believed but tight against the first secure at about 64-70 s
  (T-OQ1). Death has no alive route (Raise's zombies kill).

### 8.3 The Broken Harvest (HarvestBoardDirector)

| # | Candidate (type, class, reward) | Outcome predicate | Fails | How-line | Runner | V R De P Dc Do |
|---|---|---|---|---|---|---|
| H1 | **Bread for the Poor** (Salvation, keep, 10) | The POOR HOUSE (a dwelling within 6.0 of a drawn granary's door, not a granary) is never harmed, through the ascent. | It is harmed. | "Spoil the grain, but leave the POOR HOUSE by the granary whole" | KeepPlaceWish `poor_house` | Y S Y Y Y Y |
| H2 | **The Rival Miller** (Ambition, deed, 15) | The RIVAL MILL (Aldermere's windmill or watermill, drawn) is harmed, or its MILLER (a lay townsman tagged at the descent) is gone (`GoneWish.gone`: dead, out of the town, or turned by the god). | The wisher dies (it never fails otherwise, like GoneWish). | "Strike, burn or rot the RIVAL MILL, or be rid of its MILLER" | GoneWish + mill | S S S S S S |
| H3 | **The Farmer's Prayer** (Prosperity, keep, 10) | The FARMER'S GRANARY (one of the three, drawn) is never harmed (no fall, fire or rot) through the ascent. Its carter and its sacks may be stopped. | It is harmed. | "Spoil the crown's grain, but leave the FARMER'S GRANARY standing, unburned and unrotted" | KeepPlaceWish `granary` | S S Y S S S |
| H4 | **The Crown Shall Starve** (Malice, keep, 15) | No load is secured at the Citadel (`ledger.secured` stays 0) through the ascent. Granted early, irreversibly, once nothing is left that could be secured (attainable 0). | A load is secured. | "Let no load reach the Citadel all night" | ReserveWish | S S ? S S S |
| H5 | **An Unseen Famine** (Malice, at-win, 15) | At the main win the Unseen mark is kept (the alarm never reached Local Emergency; the same test as `UnseenObjective`, shared as a static helper). | The alarm reaches Local Emergency first. | "Spoil the reserve before the town rises in alarm" | AtWinWish `unseen` | Y ? ? Y Y Y |

Notes:
- H1 as the GDD wrote it ("preserve a household's food") has nothing in the built mission that takes a household's food; the
  smallest change is the keep wish above (WR-Q9 offers a deed variant).
- H2: the GDD's "Rival Miller" needs a mill, and the board Harvest has none at Tier 1 (T1-R5). Aldermere's two mills stand outside
  the walls, far from the granaries. The smallest change: the wish tags one mill and a lay MILLER in town; harming the mill or being
  rid of the miller grants it. Death and Decree cannot harm a building with their starters, so the miller is their route (WR-Q10).
- H3: the GDD's "keep a farm intact" has no threat (the farms are untouched; the design called it weak). Smallest change: the
  farmer's granary, which is the mission's own target, so keeping it is a real choice. The other two granaries still deny more than
  40 (40 + 30 or 30 + 30).
- H4 and H5 are both Malice and are never paired. H5's Ruin (Smite is loud) and Death (marks are deaths the alarm hears) are
  unproven.

### 8.4 The Lost Lamb (LambBoardDirector)

| # | Candidate (type, class, reward) | Outcome predicate | Fails | How-line | Runner | V R De P Dc Do |
|---|---|---|---|---|---|---|
| L1 | **No One Left Behind** (Freedom, deed, 15) | His FRIEND (a lay believer placed beside the acolyte's hiding place at the descent) is out of the town alive. The friend follows the acolyte (re-aimed to 1.0 behind him every 0.5 s, hiding when he hides); the soldiers never seize the friend. When the acolyte leaves, a friend within FOLLOW_OUT 3.0 leaves with him; otherwise he walks on to that way out. A lift that takes both (Skylift takes all within 2.5) sets both out. | The friend dies; the acolyte is lost (the main objective fails). | "His FRIEND follows him: get them both out alive" | MercyWish `follow` | S S S S S S |
| L2 | **A Silent Departure** (Devotion, at-win, 15) | He is out (the main win) and the bell never tolled before. | The bell tolls first. | "Get him out before the bell tolls" | AtWinWish `no_toll` | ? ? ? Y ? Y |
| L3 | **Shelter of the Forgotten** (Prosperity, keep, 10) | His SHELTER (the house nearest his drawn hiding place) is never harmed, through the ascent. | It is harmed. | "Leave his SHELTER whole: no blow, fire or rot on it" | KeepPlaceWish `shelter` | Y Y Y Y Y Y (light: WR-Q6) |
| L4 | **The Merciful God** (Salvation, keep, 10) | None of the men hunting him (the wardens, the patrolmen, the investigator: `hunters()`) dies, through the ascent. Out of the walls counts as alive. | One dies. | "Get him out with no soldier killed" | KeepAliveWish | ? N N S ? S |
| L5 | **Freedom from Fear** (Freedom, at-win, 15) | At the moment he leaves, no one is pursuing him (the investigator is not in pursuit, and no seizer holds him). | He leaves pursued. | "Have no one hunting him when he leaves" | AtWinWish `no_pursuer` | Y Y Y Y Y Y |

Notes:
- L1 adds the GDD's "another believer" without a second charge in the director: the friend is the wish's own person, so the
  director's planning and stall rules are untouched.
- L2 for the killing gods is unproven: a seen kill calls the bell. L5's gate order (L-R21: the investigator first) makes it Y.
- L1 and L5 are both Freedom and are never paired.

### 8.5 First Prayers (PrayersBoardDirector)

| # | Candidate (type, class, reward) | Outcome predicate | Fails | How-line | Runner | V R De P Dc Do |
|---|---|---|---|---|---|---|
| P1 | **Answer My Prayer** (Salvation, deed, 15) | The marked AFRAID man (one of the two, drawn) comes up a Believer. | He dies, or is taken to the Temple. | "Free the marked AFRAID man so he can pray" | CandidateWish `one` | S S S S S S |
| P2 | **The Hidden Faith** (Devotion, keep, 10) | No report run ever starts (no guard on watch sees a poor man go in) and the SHRINE is never harmed, through the ascent. | A report starts; the shrine is harmed. | "Let no Faithful see anyone go down, and leave the SHRINE whole" | KeepPlaceWish `shrine` + report rule | Y Y Y Y Y Y (light: WR-Q6) |
| P3 | **Divine Proof** (Ambition, deed, 15) | One wonder answers at least two DOUBTERS at once (the director's sign helper reports the people a single cast signed). | Fewer than two doubters can still see one (dead, taken, or already signed apart). | "Show one wonder to two DOUBTERS at once" | CandidateWish `group` | Y Y S Y Y N |
| P4 | **Shared Devotion** (Devotion, deed, 15) | Five of the poor have come up Believers. Heard only on a night with five candidates (three doubters, P-V4). | Fewer than five can still pray. | "Bring five of the poor to pray" | CandidateWish `count` | ? ? ? ? ? ? |
| P5 | **The Abandoned Soul** (Reunion, deed, 15) | The LOST DOUBTER (the doubter farthest from the well) comes up a Believer. | He dies. | "Bring the LOST DOUBTER to pray" | CandidateWish `one` | S S S S S S |

Notes:
- P3: Mind Whisper and Discord are not wonders (`PrayersBoardDirector.WONDERS`), so Dominion's starters cannot show one. Kept off
  Dominion's starter nights by `routes`.
- P4: the GDD's "gain two additional believers" needs five candidates; only a three-doubter night has them. The smallest change is
  the draw rule above (`bind()` fails on a two-doubter night; the next candidate is heard). Every god's proof is open (WR-Q12):
  both afraid must be freed before their 60 s and 90 s shepherding.
- P2 and P4 are both Devotion and are never paired.

### 8.6 Summary of what cannot be met as written

| Candidate | As the GDD wrote it | Smallest change made here | Question |
|---|---|---|---|
| The Merchant's Plea | "preserve a shop and goods": no shop on the rounds | the MERCHANT is one of the nine debtors | WR-Q8 |
| The Farmer's Prayer | "keep a farm intact": no farm is touched | the farmer's granary | WR-Q9 |
| Bread for the Poor | "preserve a household's food": nothing takes it | a keep wish on a house by a granary | WR-Q9 |
| The Rival Miller | "disable a competing mill": no mill at Tier 1 | Aldermere's mill, or its miller | WR-Q10 |
| No One Left Behind | "another believer escapes": one acolyte only | a wish-local friend who follows him | — |
| Shared Devotion | "two additional believers": needs five candidates | heard only on three-doubter nights | WR-Q12 |
| The Corrupt Collector | Ruin, Death, Decree cannot remove a collector alive | `routes` keeps it off their starter nights | WR-Q4 |
| Bloodless Rebellion | Death has no route that spares the collectors | `routes` | WR-Q4 |
| The Merciful God | Ruin and Death have no kill-free route | `routes` | WR-Q4 |
| Divine Proof | Dominion's starters make no wonder | `routes` | WR-Q4 |
| A Father's Return | Ruin, Death, Decree: only the unproven keeper route | `routes` until proven | WR-Q7 |

## 9. Director accessors needed (read-only; no behaviour change)

Each is a plain getter on the board director, added by its mission's task; no flag, no state change, so no main-objective
reference row moves because of it.
- **StarfallDirector**: `watchman(i) -> Person` (star i's post watchman), `at_post(i) -> bool` (not yet set off), `star_stopped(i) ->
  bool`, `carrying(p) -> bool`, `released(p) -> bool` (no longer held at a post and carrying nothing), `post_of(i) -> Vector2`.
- **TributeDirector**: existing `collectors()`, `removed(q)`, `satchel(q)`, `houses_left(q)`, `houses()`, `house_coin(s)`; new
  `collected(s) -> bool`, `due(s) -> bool` (a living collector on his round still has it), `harmed_lost(s) -> bool`,
  `removed_alive(q) -> bool`, `secured_by(q) -> int`.
- **HarvestBoardDirector**: `granaries() -> Array[Structure]`, `secured() -> int`, `attainable() -> int` (both from `ledger`).
- **LambBoardDirector**: `acolyte() -> Person`, `hide_spot() -> Vector2`, `hunters() -> Array[Person]`, `pursuing() -> bool`,
  `seized() -> bool`, and a guarantee (tested) that a watcher never seizes a non-charge.
- **PrayersBoardDirector**: existing `candidates()`, `doubters`, `afraid`; new `believed(p) -> bool`, `signed_by` (a signal or a
  list: the people one wonder answered, with its cast time), `report_started() -> bool`, `shrine() -> Structure`.

## 10. What changes on screen

- **Card (mission board, Tier 1):** under the card's lines, "Wishes: Unheard Omen (Malice) · Peaceful Streets (Salvation)", in
  Wish blue, from `MissionWishes.pick()` (the same rule as the Tier 3+ trait wish row, `MissionBoard.trait_wish_row`). Tier 2+ cards
  are unchanged.
- **Prayers plate ("THE TOWN PRAYS..."):** each wish's row is "Title (Type): text", then its how-line (dim), then the fallback notes.
  Ordinary and trait wishes show "Text (Type)".
- **HUD:** each wish row keeps its text and (+N); a held keep wish draws a hollow tick and the word HELD; the summary row reads
  "Wishes: 1 granted, 1 held of 2". The open wishes' how-line after the main win (MissionHints.wishes_line) is unchanged. Tags as §8.
- **Banners:** A WISH IS GRANTED, A PRAYER GOES UNANSWERED (today's); new: A WISH IS HELD once when a keep wish first holds after
  being open (T1, T5).
- **Results:** each row shows its type; states as §6.1: granted (+N), held then granted on the ascent (+N), failed, unanswered,
  lost (struck, the reason). The caught line is today's.
- No text anywhere names a power (R1).

## 11. Specific rulings for the builder

1. **Which person or place each wish draws** uses the wish's own RNG (`Descent._rng`) inside `choose()`/`bind()`, never the crowd's.
2. **The Merchant** (T3): the debtor house with the highest coin that is not T1's house; if a debtor house has a shop art tag, that
   one first (verify the art tags of the nine houses on Aldermere).
3. **The poor house** (H1): the nearest dwelling (RuinWish.fits "house") to a drawn granary's door within 6.0; a granary with none
   is skipped.
4. **The miller** (H2): a lay townsman chosen at `choose()`, tagged MILLER; the mill tagged RIVAL MILL, pointed at from the edge.
5. **The friend** (L1): a lay townsman set down within 1.5 of the drawn hiding place before the first frame, held hidden until the
   acolyte moves. Never a wisher.
6. **The quiet streets** (W5): QUARTER_R 4.0 round the drawn post, which lies inside that post's quiet ring (QUIET_R 3.0): the
   ring's own hush keeps passers-by out, so the wish does not depend on traffic (R3).
7. **"Lay townsman"** for W5 and L1: `Wish.lay()`'s test without the faith clause.
8. **Tier 1 nights in the Capital** (God Nights only): same pools; a `bind()` that fails falls back (§5.2). The Capital is not
   proven (WR-Q13).

## 12. Open questions (each with a recommendation)

**Answered 2026-12-05: the user accepted every recommendation below (WR-Q1..WR-Q14).**

- **WR-Q1. The Tier 1 Lantern Hunt ("Hide the faithful")** hears Tier 1 wishes today. With the ten leaving Tier 1 it hears none.
  Keep the old ten for Tier 1 nights that are not one of the five families? **Recommend: yes**, so the Hunt night is unchanged
  (no Hunt reference row runs `--board`, so none moves either way).
- **WR-Q2. Ambition and Reunion in the Tier 2-5 ordinary pool.** Adding any wish to `pool()` reshuffles every Tier 2-5 night (the
  draw shuffles the whole pool), which breaks decision 7. The eight types all exist through the Tier 1 candidates and the trait
  wishes. **Recommend: add none now;** step 4 (P0 Scaling) brings the Tier 1 families, and their candidates, to Tiers 2-5.
  Alternative: two new ordinary wishes inserted with a salted RNG so the old order is kept (only nights that hear a new wish move).
- **WR-Q3. The `routes` draw filter** (§7.3): a wish is heard only on a night whose powers include a proven route. It never grants
  or fails anything. **Recommend: accept;** without it a Tier 1 night could hear a wish its god cannot grant.
- **WR-Q4. Wishes some starter pairs cannot grant** (Corrupt Collector: Ruin, Death, Decree; Bloodless Rebellion: Death; Merciful
  God: Ruin, Death; Divine Proof: Dominion). Keep them off those gods' starter nights (`routes`), or change a mission rule (for
  example "a collector frightened twice abandons his round")? **Recommend: `routes`;** no mission rule moves for a wish.
- **WR-Q5. Keep wishes that hold from 0:00.** The GDD's protection wishes pay for restraint. **Recommend: allow them,** with R6 (the
  thing is in the mission's way) and R7 (never two keep wishes in one night).
- **WR-Q6. Light keep wishes** (Sacred Mercy, Shelter of the Forgotten, The Hidden Faith): every gate route keeps them without
  trying. Accept as the "gentle" wish of the pair, or tighten (for example Sacred Mercy also asks that no Herald dies within 4 of
  the Temple door)? **Recommend: accept now, judge at the play test.**
- **WR-Q7. A Father's Return for Ruin, Death, Decree.** If the keeper route does not prove, either leave it off their starter nights,
  or widen the Warning's dreams rule to fright ("a watchman frightened at his post forgets": a mission change, which moves Warning
  rows). **Recommend: leave it off** (`routes`).
- **WR-Q8. The Merchant's Plea target.** A debtor house (§11.2), or new goods (market crates the collector also takes)? **Recommend:
  the debtor house.**
- **WR-Q9. Bread for the Poor and The Farmer's Prayer** as keep wishes on a poor house and the farmer's granary (§8.3)? A deed
  alternative for Bread: "a crown load is dropped or lifted at the POOR HOUSE door" (the load becomes their bread). **Recommend:
  the keep wishes** (no new mechanic).
- **WR-Q10. The Rival Miller** grants on the mill harmed **or** the miller gone (so Death and Decree have a route). Accept?
  **Recommend: yes.**
- **WR-Q11. Two meanings of "wonder".** Sign wishes count any cast; First Prayers' doubters count only WONDERS (no whisper or
  discord). Keep both? **Recommend: keep both** (changing either moves rows; the plate's how-lines say which).
- **WR-Q12. Shared Devotion** may prove for few or no gods (five believers before the 90 s shepherding). If none proves, replace it
  with another Devotion wish ("Let the shrine stand when the guards look away": a third believer comes up while a guard is
  distracted)? **Recommend: try the proof first; replace if fewer than three gods prove.**
- **WR-Q13. The Capital.** Tier 1 wishes are proven on Aldermere only. **Recommend: allow them in the Capital with the fallback**,
  list which fall back, prove later.
- **WR-Q14. Rewards.** Deeds 15, keep wishes 10 (and the at-win deeds 15). **Recommend: keep these first guesses** until the play
  test.

## 13. Reference rows and gates expected to move

- **Must not move:** every single-star row, every Capital row (no Capital night has a Descent outside a God Night), every Hunt row,
  every row without `--board`, and every Tier 2-5 `--board` row whose heard list (the BEHAVIOUR board line) is unchanged and holds no
  rewritten wish.
- **Expected to move, once, in the mission's own task:** every Aldermere Tier 1 `--board` row: `god_t1_warning.tsv`,
  `god_t1_tax.tsv`, `god_t1_harvest.tsv`, `god_t1_lamb.tsv`, `god_t1_prayers.tsv` (their `--board` rows), `routes_t1.tsv`
  `warning_b_play_1..3`, `lantern_herald.tsv` `starfall_toll_1..3`. New wishes reserve other people, so the crowd's digest moves.
- **May move (decided by the audit, plan task WR-0):** Tier 2-5 `--board` rows in `routes_t2..t5.tsv`, `civ_traits.tsv`,
  `lantern_herald.tsv` (`flame_toll_*`, `miras_toll_*`), `references.tsv` (`procession_*`): only those whose night drew past a
  whisper wish (no longer skipped without Mind Whisper) or heard a rewritten one.
- **New rows:** `tools/dev/refs/wishes_t1.tsv`, one row per Tier 1 candidate: its first proven god, seed 1, the wish forced,
  `--wish-route`, outcome `wish=<id>:granted`.
- **Gates:** `god_gate.sh --only=<mission>` for each Tier 1 mission must still pass 6/6 (wishes reserve people the policies may
  meet); the new `wish_gate.sh` (plan) proves each (candidate, god) pair the `routes` claim on seeds 1-3. FLOW at landing (its Tier
  1 step checks 1-2 wishes heard on the first intro).
