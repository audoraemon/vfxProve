# KAK Civilization Traits step 2: Trait Wishes (design)

Status: design, written 2026-12-04 from the conversation with the user; waiting for the user's approval.
Builds on: Civilization Traits step 1 (`docs/superpowers/specs/2026-12-02-kak-civilization-traits-design.md`, landed
Develop-Main; rulings and parked gaps in `docs/KAK_Civilization_Traits_Rulings.md`).
Reads with: the user's Mission Rework GDD, `KAK_Systemic_Mission_and_Wish_Redesign_GDD.docx` (Discord #ideas "Mission Rework";
text copy in `vfxProve-warning/.superpowers/sdd/warning/gdd-mission-rework.md`), sections "What mortals desire" and
"Fulfillment, choice and rewards".

## 0. Intent

Step 1 gave every Tier 3+ board night one or two traits, each with a gain and a cost, so the player can "make use of it or get
lose with it" (the user, 2026-12-02). Step 2 gives each trait wishes of its own: a reason to lean into the trait, or to beat its
cost, with a reward. Festival Night's "Ruin the festival" is the first example.

The user asked (2026-12-04):
- A trait's wish **takes one of the night's wish places** (option B); it does not add a wish on top.
- **At least three wishes per trait**, one drawn at random per night.
- The wishes should **cover every wish type** the GDD names.
- **Every wish can be acted on from the start of the descent.**
- "Find my daughter in the crowd" was replaced by "Let the lovers meet".

## 1. Does this clash with the Mission and Wish Redesign GDD?

No direct clash: the GDD never mentions traits. It overlaps in two places, and this design follows the GDD there.

1. **The GDD's wish rebuild** is not built yet: eight wish types (Salvation, Vengeance, Prosperity, Freedom, Ambition, Reunion,
   Devotion, Malice); three channels (Heard Wishes, Emergent Prayers, Divine Pacts); outcome-based wishes that never need a
   named power; a payout ledger; no reward for a crisis the god made. Today's wishes are still v0.11's pool of 18 (`WishBook.pool()`,
   kinds ruin/punish/rescue/mercy/sign/faith/fright), heard 2/2/3/3/3 per tier (`TierBook.WISHES`).
   Trait wishes are written to the GDD's wish rules now, so the rebuild adopts them unchanged as one more source of Heard Wishes.
2. **The GDD's Divine Opportunities** (P1: ceremonies, weather, funeral procession) cover the same ground as Festival Night,
   Thunderstorm and step 4's Mourning Day. They touch step 3 (mid-night windows), not this step.

## 2. Scope

### 2.1 Goals
- 18 trait wishes, three per step-1 trait, each a different GDD type within its trait; across the 18, every one of the eight
  types appears at least twice (Malice 3, Vengeance 3, the other six 2 each).
- A night with traits hears one wish per trait in place of one ordinary wish.
- The card, the HUD, the prayers plate and the results show which trait a wish came from.
- Every trait wish proven grantable by at least one route on Aldermere (the GDD's feasibility rule).

### 2.2 Non-goals
- The GDD's wish rebuild itself: the eight types on the 18 ordinary wishes, prayer selection, the Vessel of Prayers, emergent
  prayers, pacts, a payout ledger beyond today's.
- Remembering which trait wish a town heard last (that is step 4, past nights).
- New art. Tags, plates and existing sprites only.
- Retuning step 1's traits (except the one change in §5.3).

### 2.3 Anti-goals (a failure even if it works)
- A wish that only pays out at dawn or ascent, with nothing to do before (a waiting wish).
- A wish that needs a named power (Mind Whisper, or any one key).
- A trait that fails its own wish by itself (step 1's no-hidden-loss rule).
- A non-trait night whose wishes change (Tier 1-2 nights, God Nights, Tier 3+ nights that drew no trait hear exactly what they
  hear today, from the same seed).

## 3. Rules (all seven are binding)

1. **The card names each trait's wish** under the trait's line, so the player plans before the descent.
2. **One wish per trait, in a wish place.** Tier 3 (one trait): 1 trait wish + 2 ordinary. Tier 4-5 (two traits): 2 trait
   wishes + 1 ordinary. The night's total stays `TierBook.wishes(tier)`.
3. **The trait never fails its own wish.** A trait that is not heard (Religious Night with no free cleric) brings no wish; a
   trait wish whose targets the town cannot give falls back (§4.3); its place goes to an ordinary wish.
4. **Same reward rules as any wish**: believers at the tier's multiplier, banked on an ascent, lost on a night not ascended
   (`Descent.earned()`, `lost_text()`); the wisher believes when granted; the wisher's death fails it.
5. **Each trait wish carries its GDD type** (`WishDef.category`), so the later wish rebuild needs no rewrite.
6. **Proof:** each of the 18 is granted by a test through at least one route, and failed by each of its fail cases.
7. **Actionable from 0:00, granted at once.** Every trait wish can be worked on from the first second of the descent, and is
   granted the moment its outcome is reached, never by waiting for dawn, an event or an ascent.

## 4. Approach and data (approach: trait wishes live in the wish system)

Approaches weighed: (a) trait wishes as `WishDef`s in the wish system, marked with their trait (chosen, the controller's call
the user did not object to: no new system, no new screen, the HUD/plate/results already show wishes); (b) each `CivTrait` runs its
own mini-objective (duplicates the wish lifecycle, banking and HUD); (c) a player pick before the descent (needs the GDD's prayer
selection screen, not built; rejected with option C of the user's choice).

### 4.1 Data
- `WishDef` gains `category` (StringName: one of the eight GDD types; "" for today's 18) and `trait_id` ("" for ordinary
  wishes). The 18 trait wishes are made with `min_tier` 3.
- The trait wishes do **not** go into `WishBook.pool()`: the ordinary pool, its order and `pool_for()` stay exactly as today, so an
  ordinary draw from the same seed is unchanged. `WishBook.trait_pool(trait_id) -> Array[WishDef]` gives a trait's three, in a
  fixed order.

### 4.2 The draw (order matters)
Today `Descent.hear()` draws the wishes and reserves their people, then the traits set up (so a trait never takes a wish's
person). Trait wishes target trait people (PREACHER, WORKER) and the trait's places, so they are drawn after the traits set up:

1. Ordinary wishes: `WishBook.draw(pool_for(tier), TierBook.wishes(tier) - n, ...)`, where `n` = the number of traits the night
   carries. Same seed and RNG as today; only the count is smaller on a trait night.
2. Their people are reserved; the traits set up (unchanged).
3. Trait wishes: for each trait, in the night's trait order, pick one of its three with its own RNG (seed
   `Descent.seed_for(night, id)` xor a new salt, like `TraitBook.SALT`), then `choose()` its targets, none in the taken list.
4. Their people are reserved like any wish's.

A restart, or a night abandoned and begun again, hears the same trait wishes; a counted night redraws.

### 4.3 Fallback
If the picked wish's `choose()` finds no targets, the next of the trait's three is tried (fixed order, wrapping); if none can be
heard, the place goes to one more ordinary wish (drawn after the others, same RNG). The card shows the first pick (§6.1);
the builder proves on Aldermere and the Capital, for every Tier 3-5 board mission, which first picks can fall back, and lists them.
A fallback is shown on the prayers plate ("the festival master is not in town tonight: another prayer is heard").

### 4.4 No two wishes share a target
`WishBook.draw()`'s rule (no two share a person or a building) covers trait wishes too. A trait wish and an ordinary wish built on
the same runner and goal (for example the Tier 4 heretic wish and "Save the accused") are never heard on the same night: the
ordinary one is skipped.

### 4.5 Calls made after the builder check (the controller's, 2026-12-04)
1. **Who exists at the draw.** Trait wishes `choose()` after the traits' `setup()` (§4.2). People a trait forms later (Curfew's
   doubled patrols in `settle()`) are not needed at the draw: the escort wishes take their two men when engaged, as PressedWish
   does today ("the two free soldiers nearest him"); the PATROL tag is put on them then. The curfew captain, steward, bailiff,
   fire warden, carters, girl, father and lover are picked by the wish's own `choose()` from people not taken, as today's wishes
   pick theirs, and reserved at once; a trait that later forms its groups (Curfew's `settle()`) skips reserved people, except that
   Curfew puts its own wish's captain on a patrol beat. The festival master is picked from Festival Night's goers.
2. **Mission tags.** Trait wishes carry `clashes` like any wish, and the mission's tags filter them **before** the seeded pick,
   so the card and the night pick from the same list.
3. **The card.** The card runs the pick over the tag-filtered list (rule 1). Only a `choose()` failure at the descent can differ
   from the card; it is told on the prayers plate, and the builder lists every Aldermere/Capital Tier 3-5 mission where it can.
4. **Multi-act nights.** Trait wishes are heard once, at the first act, and bound to it, exactly as ordinary wishes are.
5. **Nothing granted for free.** `choose()` rejects a target whose won-condition already holds at the draw (dead, turned, out of
   the town, indoors for a wish that needs them outdoors); every trait wish starts open.
6. **Trait people as targets.** A trait wish may target its own trait's people (preachers, workers, goers); they are already
   reserved by the trait and are not reserved twice. They stay out of every other wish's reach.
7. **A late ordinary wish** (a trait not heard, or a fallback) obeys every ordinary rule: `pool_for(tier)`, the mission's tags,
   no shared person or building with any wish already heard.

## 5. The 18 wishes

Rewards are first guesses (today's wishes pay 5-15 before the multiplier); the builder tunes only if a test shows a wish is free.
"Engaged" means what it means for today's timed wishes (`PressedWish`, `BailiffWish`): its people do nothing until the player
clicks one of their tags or casts a power within reach of them, which the player can do at 0:00.

### 5.1 Festival Night (crowd)
| Wish | Type | Reward | Won when | Fails when | Built from |
|---|---|---|---|---|---|
| Ruin the festival | Malice | 15 | 70% of the festival goers are scattered: dead, panicked, sheltering or fled | never (open until the night ends) | **new: CrowdScatterWish** |
| Drive the festival master out | Ambition | 10 | the FESTIVAL MASTER (a citizen in the square) is dead, turned or out of the town | never | **new: GoneWish** |
| Let the lovers meet | Reunion | 15 | the GIRL's FATHER is gone from her side (dead, turned, frightened off or out of town), she walks to her LOVER at the square's edge and they meet | she dies, or the lover dies | **new: ReunionWish** |

The goers are counted from the trait's own list (step 1's gathered citizens), not from who stands in the square, so goers still
walking in at 0:00 do not count as scattered.

### 5.2 Curfew (crowd)
| Wish | Type | Reward | Won when | Fails when | Built from |
|---|---|---|---|---|---|
| Free the curfew-breaker | Freedom | 15 | engaged, the two PATROL men marching him to the barracks' door are killed or turned in time | the door, the clock, his death | PressedWish (labels) |
| Show me a sign through my window | Devotion | 5 | any power is cast within reach of the wisher's shut house | the house burns down with the wisher | SignWish, new param `at_home` (the curfewed wisher sees nothing outdoors) |
| Strike down the curfew captain | Vengeance | 15 | the CAPTAIN (a soldier of the patrol) dies | he leaves the town alive | PunishWish (`soldier`, label) |

### 5.3 Religious Night (faith)
| Wish | Type | Reward | Won when | Fails when | Built from |
|---|---|---|---|---|---|
| Let them hear my god | Devotion | 15 | 3 listeners turn into Believers at one preacher's stop | every preacher dies or leaves his route | **new: ListenersWish** (counts step 1's PREACH_TURN) |
| Silence the false preacher | Vengeance | 10 | that PREACHER (one of the trait's) dies | he leaves the town alive | PunishWish (target from the trait's preachers) |
| Save the accused from the mob | Salvation | 15 | engaged, the two TEMPLE GUARDs marching her to the Temple's door are killed or turned in time | the door, the clock, her death | PressedWish (`goal` temple, labels) |

**Change to step 1 (rule 7):** the first preacher starts the night at his first stop, preaching, instead of walking to it, so
"Let them hear my god" can be worked at 0:00. This moves the Religious Night reference rows (§8).

### 5.4 Thunderstorm (weather)
| Wish | Type | Reward | Won when | Fails when | Built from |
|---|---|---|---|---|---|
| Stop the bailiff seizing our goods | Prosperity | 15 | engaged, the BAILIFF is killed, turned or kept from the door until the clock runs out | he reaches the door | BailiffWish (labels) |
| Bring my husband home through the storm | Reunion | 15 | engaged, his two guards marching him to the barracks are killed or turned; freed, he walks home and reaches the wisher's door | his death, the barracks door, the clock | **new: ReunionWish** (escort mode) |
| Strike down the steward, unseen | Vengeance | 15 | the STEWARD dies with no living witness | a seen kill; he leaves the town alive | PunishWish (`unseen`) |

The storm helps the unseen kill: a sign only heard counts nothing in the rain (step 1). The wish's own "unseen" judgement is the
PunishWish one (no living witness), unchanged by the storm.

### 5.5 Dry Wind (weather)
| Wish | Type | Reward | Won when | Fails when | Built from |
|---|---|---|---|---|---|
| Let the wind take the lord's row | Malice | 15 | all 3 marked LORD'S ROW houses (neighbours on one street) are destroyed | never | **new: RowRuinWish** (RuinWish with a count) |
| Save the man blamed for the fires | Salvation | 15 | engaged, his two guards marching him to the barracks are killed or turned in time | the door, the clock, his death | PressedWish (labels) |
| Let me be the new fire warden | Ambition | 10 | the FIRE WARDEN (a free soldier) is dead, turned or out of the town | never | **new: GoneWish** |

### 5.6 Bell Under Repair (watch)
| Wish | Type | Reward | Won when | Fails when | Built from |
|---|---|---|---|---|---|
| Bring down the scaffold | Malice | 15 | the SCAFFOLD falls: the bell tower takes damage or catches fire (the tower itself may stand); the bell climb goes back to normal (step 1's x3 ends) and workers on it fall | never | **new: ScaffoldWish** |
| Free the workers from the lord's labour | Freedom | 10 | both WORKERS are frightened off the scaffold, unharmed | a worker is hurt or dies | FrightWish (count 2, the trait's workers) |
| Save the bell metal | Prosperity | 15 | engaged, the two CARTERS walking the old bell metal to a town gate are killed, turned or kept from it until the clock runs out | a carter reaches the gate | BailiffWish (two walkers, goal a gate) |

The workers wish and the scaffold wish give the player a choice the trait already poses: the workers see across the town; scare
them off (paid, no death sign) or bring the scaffold down (paid, the slow bell lost, falling workers are a sign).

### 5.7 Coverage
| Type | Wishes |
|---|---|
| Malice | Ruin the festival; Let the wind take the lord's row; Bring down the scaffold |
| Vengeance | Strike down the curfew captain; Silence the false preacher; Strike down the steward, unseen |
| Salvation | Save the accused from the mob; Save the man blamed for the fires |
| Prosperity | Stop the bailiff seizing our goods; Save the bell metal |
| Freedom | Free the curfew-breaker; Free the workers from the lord's labour |
| Ambition | Drive the festival master out; Let me be the new fire warden |
| Reunion | Let the lovers meet; Bring my husband home through the storm |
| Devotion | Show me a sign through my window; Let them hear my god |

## 6. What the player sees

### 6.1 The mission card (board)
Under each trait's line: `Wish: <text>` in the wishes' soft blue. The card runs the same seeded pick (§4.2 step 3) without the
town's targets; a fallback at the descent is told on the prayers plate (§4.3).

### 6.2 In the night
- The wish is an ordinary wish on the HUD and the prayers plate, with the trait's name after it: `Ruin the festival (Festival
  Night)`. Its `how` line names the act and the tag, as today's wishes do (Discord "Wish not clear").
- Its people carry their tags (FESTIVAL MASTER, GIRL, FATHER, LOVER, PATROL, CAPTAIN, FALSE PREACHER, TEMPLE GUARD, BAILIFF,
  STEWARD, LORD'S ROW, FIRE WARDEN, SCAFFOLD, WORKER, CARTER, ...), with the wish banners A WISH IS GRANTED / failed as today.

### 6.3 Results
The wish's line as today, with the trait's name; the trait's own line (step 1) is unchanged.

## 7. New mechanics (6) and reused ones (12)

New, each a `Wish` subclass with its own test:
1. **CrowdScatterWish**: reads a trait's goer list; a goer is scattered when dead, in a broken mind (panic), sheltering, or out of
   the town; granted at `SCATTER_SHARE` 0.7.
2. **ListenersWish**: listens to Religious Night's turn events; granted when one stop's turned count reaches 3.
3. **RowRuinWish**: 3 neighbouring houses on one street (`ROW_SPAN` builder's call), all destroyed.
4. **ScaffoldWish**: the bell tower's first damage or fire drops the scaffold (step 1's `BellRepairTrait` ends its x3 climb and its
   far watchers' perch); the tower is not destroyed by the wish.
5. **GoneWish**: target dead, turned (`RescueWish.TURNED`) or out of the town; never fails (a target who leaves the town is gone, as
   the wisher wants). Optional `guarding`: the target is also gone when frightened off (panic, shelter), used by ReunionWish.
6. **ReunionWish**: two modes. *Guarded* (lovers): a GoneWish on the guard, then the freed person walks to the other one.
   *Escort* (husband): a PressedWish escort; stopped, the freed person walks home. Granted on arrival; the freed person's death on
   the way fails it.

Reused with new params or labels: PressedWish (3: curfew-breaker, accused, blamed man), PunishWish (3: captain, false preacher,
steward), BailiffWish (2: bailiff, carters), FrightWish (1: workers, count 2), SignWish (1: at home).

## 8. Proof and checks
- One test file per trait's three wishes (or one file for all 18, builder's call): each wish granted by one route and failed by
  each fail case listed in §5, from 0:00 (no step waits for an event before the first act).
- Draw tests: a trait night hears `TierBook.wishes(tier)` wishes, `n` of them trait wishes; a non-trait night's wish ids for 200
  seeds are identical to today's; the card's pick equals the night's when no fallback happens; a restart keeps them.
- References: rows that run Tier 3+ board nights with traits (`civ_traits`, and any Tier 3-5 board row whose draw holds a trait)
  move, because the ordinary draw count drops and trait wishes reserve people. They are re-recorded with the user's approval, with
  every outcome FLIP listed. No other row may move (`digest`, `crowd_check`, Tier 1-2 rows, God Night rows).
- The full suite and references on GitHub (`ci.sh`), landed with `stage.sh` (heavy seat needed).

## 9. Left to the builder
- Exact tags' words, `how` lines, positions (lovers' meeting spot, row choice, carters' gate), `ROW_SPAN`, clocks for the timed
  wishes (start from today's: PressedWish's and BailiffWish's).
- Whether the girl, father, lover, captain, steward, warden and master are existing citizens tagged (preferred, as step 1: no new
  people) or new ones.
- Which "turned" counts for GoneWish (`RescueWish.TURNED` as today's rescue wishes).
- The new salt's value.
- How the scaffold's fall looks (existing rubble/dust effects).

## 10. Decisions made in the conversation (2026-12-04)
- Option B: a trait's wish takes a wish place (the user).
- Three wishes per trait, one drawn per night, seeded (the user; "never repeat" is step 4).
- Every GDD type covered; each trait's three are three types (the user asked; the controller's list).
- Rule 7, actionable at 0:00 (the user); "Spare my street" and "Bring the workers home alive" were dropped as waiting wishes.
- "Let the lovers meet" replaces "Find my daughter in the crowd" (the user), so no wish depends on where frightened people run.
- Approach (a), trait wishes in the wish system (the controller's call, not objected to).
