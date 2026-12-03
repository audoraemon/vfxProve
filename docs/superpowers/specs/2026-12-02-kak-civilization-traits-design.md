# KAK Civilization Traits — design (step 1: the trait system and the first six traits)

Discord #ideas "New Feature - Civilization Traits" (1577571624755007610). Designed with the user on 2026-12-02.
Branch `feat/civ-traits`, cut from `origin/feat/staging` 0ae9a620. Land through `kak-tools/stage.sh`.

## 0. Intent

The user's words: a trait is "a new obstacle or useful event while descending to do missions", drawn at random for the night
whatever the mission. Their examples: a festival night where most people gather in the city centre and the outskirts are much
quieter; a religious night where Halcyon's priests spread around the city preaching, so a god's power is noticed more easily near
them.

What they settled in the conversation:
- Traits start at **Tier 3** (Wrath). Tiers 1 and 2 never have one.
- A trait is **designed for the player to make use of, or to lose to**. Every trait has a gain and a cost.
- Higher tiers can have **more than one trait** a night, and traits drawn together **never conflict**.
- They approved the first six traits (§5), the build approach (B, §3), and the order of the later steps (§1.2).

Why: nights on the same mission should play differently, and reading the town should be part of the skill. A player who reads the
trait and changes plan wins more; one who ignores it can lose to it.

## 1. Scope

### 1.1 Goals (this step)
1. A trait system built like the wishes: a pool, a seeded draw per board night, filtered by the mission and by what the town can
   give, at most one trait per family.
2. Tier counts: Tier 3 draws 1 trait, Tier 4 draws 2, Tier 5 draws 2.
3. The six traits of §5, each with its gain, its cost, a visible sign in town, and a counter of what it did.
4. The player sees the night's traits on the mission card **before choosing the mission**, and again in the night.
5. The results screen shows what each trait did, gain and cost, and the gain pays a small believer bonus (§6.3).

### 1.2 Later steps (not this step; each is its own design and landing, in this order)
2. Trait wishes (a trait can bring its own wish, e.g. Festival Night "Ruin the festival").
3. Mid-night windows (a trait strikes at a set time for at most 60 s, with a countdown tag).
4. Past nights shape the next trait (memory across nights, second batch of traits: Bread Riot, Mourning Day, …).
5. Foresight chamber upgrade (spend Divine Power to redraw one trait on a card).
6. Tier 5 rumour (the card names two possible traits; the real one shows at the descent).

The remaining traits from the conversation (Tavern Night, Mourning Day, Inquisition, Thick Fog, Garrison in Town, Noble's Visit,
Bread Riot, Tax Day, Quarantine, Blood Moon, Falling Stars, Caravan, Refugees at the Gate, Watchdogs) are not built now. The system
must let each be added as one new script plus one pool entry.

### 1.3 Non-goals
- Tiers 1-2, Hunts (`HuntBook`), God Nights / Endless Night, the dev Tier 1 Capital nights: no traits.
- No new PixelLab art. Signs in town reuse existing effects, tags, music moods and sounds (§5).
- No per-god bot policies for Tiers 3-5 (none exist today; `god_gate.sh` covers Tier 1 only).
- No change to how any mission is won. A trait changes the town, never a mission's objectives or director.

### 1.4 Anti-goals (a failure even if it works)
- A trait that only hurts, or only helps.
- A trait the player could not see coming: every trait is on the card before the mission is chosen.
- A hidden loss: a trait never fails a night by itself, never kills a DO NOT KILL target by itself, never ends a wish by itself.
- Waiting: no trait makes the player sit and wait for its effect (mid-night windows are step 3, not this step).
- Two traits whose effects contradict on one night (e.g. a storm and a dry wind).

## 2. Constraints

- **Same draw everywhere.** The board card, the game and the tests must get the same traits for a night: one static draw function
  fed by `Descent.seed_for(night, id)` (the wishes' seed, `descent.gd:46`), on its own `RandomNumberGenerator` with a fixed salt so
  the wishes' draw does not move. A restart, or a night abandoned and begun again, keeps the traits; a counted night redraws.
- **Town layer, not mission code.** Traits touch the crowd, the profile, fire and suspicion, never a director's own people or
  buildings. They read `MissionDirector` reservations (like wishes) and leave reserved people and places alone. The Mission Rework
  session is rebuilding missions tier by tier; Tier 3-5 missions will change under this feature, so nothing may depend on one
  mission's layout.
- **Any town.** Board missions run in any town with wishes (`Mission.has_descent`, `City.by_id(...).wishes()`); a trait the town
  cannot give (no market square, no bell tower, no cathedral) is not drawn there, like a wish whose targets are missing.
- **Day or night.** Board nights keep the town's CURRENT look (`mission.gd:508`), so a trait must work by day and by night.
- **Exception to Town Suspicion's delay-only rule, approved by the user:** Religious Night and Bell Under Repair can bring the
  bellkeeper sooner than without the trait (their "lose to it" side). No other trait may.
- **Mission design lessons** still bind (`kak-mission-design-lessons`): no luck, no hidden losses, clarity (tagged people, plates
  clear of the HUD stack, strip and slots).
- **References:** no existing reference row may move. `behaviour_check` runs with traits off unless a row asks for one (§7).
- **Heavy runs** through `kak-tools/heavy.sh`; landing through `kak-tools/stage.sh`.

## 3. Approaches (chosen: B)

- **A. Settings only.** A trait is a set of numbers applied at night start (sight, `wary`, `bell_climb`, fire spread, leisure
  weights). Cheapest, but cannot build walking preachers, suspicion that counts only near them, rain in the streets, timed windows
  (step 3), or a counter of what the trait did.
- **B. Traits work like wishes (chosen by the user).** A `TraitBook` pool and draw (same seed, same filter as `WishBook`), and a
  small script per trait with hooks: set up the town, step every frame, react to a cast or a death, count its payoff. A
  settings-only trait stays a few lines; Religious Night gets its own preachers. Every later step plugs into the same hooks.
- **C. Each mission builds its own version of each trait.** Rejected: fifteen missions times six traits, and it collides with the
  Mission Rework.

## 4. The system

### 4.1 Data
- `TraitDef` (like `WishDef`): `id`, `name` (card and plate), `family` (`crowd`, `faith`, `weather`, `watch`), `script`
  (the `CivTrait` subclass), `gain` and `cost` (one short line each, verbs, for the card's detail and the plate), `tags`
  (missions carrying any of them never draw it), `needs` (places the town must have: `square`, `bell_tower`, `cathedral`). `needs`
  reads only the town (`City`), never the loadout, so the card can draw before the loadout is chosen.
- `TraitBook` (like `WishBook`):
  - `pool() -> Array[TraitDef]`: the six traits of §5.
  - `COUNTS := [0, 0, 1, 2, 2]`: traits per tier, Tier 1 first.
  - `NEVER_TOGETHER := [["curfew", "religious_night"]]`: pairs from different families that are never drawn together. Same-family
    pairs are already excluded (one per family).
  - `draw(seed: int, tier: int, mission_id: String, town_places: ...) -> Array[TraitDef]`: shuffles the eligible pool with the
    salted seed and takes the first trait of each family that fits the rules, up to `COUNTS[tier]`. Returns fewer when the pool
    cannot give more (never an error).
- Mission tags (`TierBook.MISSION_TAGS` gains the new ones; the builder audits every Tier 3-5 mission for clashes). Known now:
  `festival` carries `gathers_square` (its director gathers the square itself) and `crowd_needed` (Curfew would empty the crowd
  its objective needs): Festival Night carries `gathers_square`, Curfew carries `crowd_needed`.

### 4.2 The trait at run time
- `CivTrait` base class (`src/game/descend/traits/`), one subclass per trait. Hooks, all virtual, all no-ops in the base:
  - `apply_profile(profile: ResponseProfile)`: before the crowd spawns (bell climb, fire crew, `wary`).
  - `setup(crowd: Crowd, town: Town, director: MissionDirector, rng)`: after the director's setup, so its reservations are known
    (like `Descent.reserve()`/`attach()`).
  - `step(rules: Rules, delta: float)`, `on_cast(key, at)`, `on_killed(person, kind)`.
  - `sign_size(witness: Person, points, look) -> float`: a multiplier `Crowd._sign()` asks every trait for, before
    `Suspicion.sign()` (the witness and the cast points are known there, `crowd.gd:1765-1779`; `Suspicion` itself takes no
    position). Default 1.0.
  - `fire_scale() -> Dictionary`: multipliers `FireManager` reads for spread, growth and reach. Default all 1.0.
  - `report() -> Dictionary`: `{"gain": int, "cost": int}` counters and their lines for the results (§6.3).
  - `music_mood() -> StringName`: "" by default.
- `Descent` owns the night's traits (drawn in `setup()`, kept across The Long Night's acts like the wishes). A multi-act night keeps
  its traits for every act. `Mission` calls the hooks where it calls the wishes'; `Crowd` and `FireManager` ask through one
  `Crowd.traits` list (empty outside board nights, so every other run is unchanged).
- Music: Mission's half-second mood line (`mission.gd:1628`) uses the director's mood when it has one, else the first trait's.

## 5. The six traits

All numbers are first guesses, tuned in the builder's proof (§7). "Gain" counts toward the believer bonus (§6.3).

### 5.1 Festival Night (crowd; needs `square`; excluded by `gathers_square`)
- **Town:** `FESTIVAL_SHARE` 0.6 of the calm lay citizens (not reserved, not responders) go to the market square at night start and
  stay (`FestivalDirector._gather()`/`_send()` pattern, `festival_director.gd:102-139`, as a shared helper, not a copy).
  The outskirts empty out.
- **Use it:** the outskirts are nearly empty; one strike in the packed square hits many.
- **Lose to it:** the square holds hundreds of eyes; anything there is seen.
- **Sign:** festival music mood; the gathered crowd itself.
- **Counts:** gain = deaths outside the square that no one saw; cost = suspicion signs witnessed in the square.

### 5.2 Curfew (crowd; excluded by `crowd_needed`; never with Religious Night)
- **Town:** `CURFEW_INDOORS` 0.5 of eligible lay citizens (NightRules' `eligible()`, `night_rules.gd:37`) stay at home all night,
  by day or night. On a NIGHT look this comes on top of NightRules' 40%. The patrol group gains the yard's spare soldiers:
  `CURFEW_PATROL` x2 beats.
- **Indoors but reachable (the user's pick, 2026-12-02):** a curfewed person is a new indoor state, not NightRules' (which
  removes people from play and stays unchanged, so Endless Night plays as before). A curfewed person is hidden in their home and
  out of reach of anything that hits outdoors only, but dies inside when their home burns down, collapses or is hit by a quake, and
  runs out of the door when their home catches fire (then they are an ordinary citizen in the street, fleeing). The evacuation
  calls them out like everyone else. They witness nothing while inside.
- **Use it:** few witnesses in the streets; homes full of people for whoever brings them down.
- **Lose to it:** twice the patrols; people indoors are out of reach of powers that hit outdoors only.
- **Sign:** a plate line at night start; patrols with lanterns at night (existing soldier look).
- **Counts:** gain = deaths no one saw; cost = signs witnessed by a patrol soldier.

### 5.3 Religious Night (faith; needs `cathedral`; never with Curfew)
- **Town:** up to `PREACHERS` 3 preachers, each one existing CLERGY citizen (no acolytes, no new people, so no count of the living
  changes), taken from clergy no director or wish has reserved, tagged PREACHER. Fewer free clergy: fewer preachers (at least 1;
  with none free the trait is not heard and the plate says so — the builder checks it never happens on Aldermere's Tier 3-5
  missions). They walk loops through the districts' plazas with `VigilRoute`'s walker (`vigil_route.gd:41`, with no acolytes). At
  each stop they preach `PREACH_STOP` 20 s; calm citizens within `PREACH_PULL` 4.0 stop and listen. When the Banishing Rite calls
  clergy, a preacher answers it like any clergy (the rite is never weakened by the trait) and his route ends.
- **Use it:** a power cast in sight of a preaching crowd turns up to `PREACH_TURN` 3 of its listeners into Believers (once per stop).
- **Lose to it:** every suspicion sign whose witness stands within `PREACH_EAR` 3.0 of a preacher counts x2 (`sign_size`).
- **Sign:** PREACHER tags; the rite music mood while a preacher preaches in view (builder's call on how "in view" reads).
- **Counts:** gain = listeners turned; cost = suspicion added by the x2.

### 5.4 Thunderstorm (weather; never with Dry Wind, same family)
- **Town:** rain all night, reusing the Tempest's rain emitter, `sky_rain` loop and storm dim (`tempest.gd:46,143,147,344`), with
  a distant flash now and then (no strike, no death). The crowd does not run for shelter (the Tempest's shelter call is not used).
- **Use it:** a lightning or storm look raises `STORM_LOOK` 0.5 of its suspicion; a sign only heard (not seen) counts nothing in
  the rain (`HEARD` 0.5 becomes 0).
- **Lose to it:** fires drown: building spread x0.25, growth x0.5, ground patches never spread (`fire_scale`).
- **Counts:** gain = suspicion the storm took off; cost = fires that went out unspread (builder defines "went out").

### 5.5 Dry Wind (weather; no need: every town burns)
- **Town:** dust and a wind bed (existing wind sounds; builder picks the visual from existing particles).
- **Use it:** fires spread fast and far: building spread x2, reach 1.5 -> 2.25, ground patches spread x2.
- **Lose to it:** the fire brigade turns out from Concern (`fire_from` = CONCERN) with `fire_crew` +2; fire spreads to places the
  player did not mean to burn. Reserved buildings, wish houses and DO NOT KILL targets get no protection: a fire the player lit that
  the wind carries to them counts as the player's, as it does today without the trait. The user approved this cost in the trait
  table ("Fire can spread to wish houses or DO NOT KILL targets"); it is shown on the card, so it is not a hidden loss. The trait
  itself never starts a fire. The builder lists, in the plan, every Tier 3-5 mission where this can lose the night.
- **Counts:** gain = buildings caught by spread; cost = fires the brigade put out.

### 5.6 Bell Under Repair (watch; needs `bell_tower`)
- **Town:** scaffold on the bell tower; `BELL_CLIMB` x3 (8 s -> 24 s; God-Resistant 5 s -> 15 s). Two WORKER citizens on the
  scaffold, each a far watcher with `SCAFFOLD_SIGHT` 6.0 (the `watch_far` path, `crowd.gd:87,2960`).
- **Use it:** the bellkeeper takes three times as long to climb.
- **Lose to it:** the workers see across the town; killing them is itself a sign.
- **Sign:** SCAFFOLD tag on the tower, WORKER tags.
- **Counts:** gain = seconds the bell rang late (or "the bell never rang"); cost = signs the workers witnessed.

## 6. What the player sees

### 6.1 The mission card (board)
- A Tier 3+ card shows its traits by name ("Festival Night · Thunderstorm"), computed with `TraitBook.draw(Descent.seed_for(
  _state().night, id), …)` (`mission_board.gd:117`). Each trait's gain and cost line shows where the card shows detail today (the
  builder picks hover or the selected card, keeping the card's height rules).

### 6.2 In the night
- At night start a traits plate shows each trait's name, gain and cost for `PLATE_SECONDS` 8 s, placed clear of the HUD stack, the
  strip and the slots; the TAB panel lists them for the whole night.
- People and places a trait adds are tagged (PREACHER, WORKER, SCAFFOLD) like wish targets.

### 6.3 Results
- One line per trait: its name, its gain line and its cost line, from `CivTrait.report()` through `Descent.report()`'s `descend`
  dict (`descent.gd:196-207`, `results_screen.gd:390-405`).
- Believer bonus: each gain event pays 1 believer, at most `TRAIT_BONUS_CAP` 5 per trait, at the tier's multiplier, banked like a
  granted wish's believers (kept on an ascent, lost otherwise: `Descent.earned()`, `lost_text()`). It is shown on the trait's line.
- A gain event is a discrete act, never a quantity: Festival Night and Curfew, one unseen death; Religious Night, one listener
  turned; Thunderstorm, one sign it softened or silenced; Dry Wind, one building caught by spread; Bell Under Repair, one keeper
  climb that ended at least `BELL_LATE` 10 s later than it would have (so at most a few a night).

## 7. Proof

- **Draw tests:** counts per tier; one per family; NEVER_TOGETHER; mission tags and town needs filter; same seed same traits on the
  card and in the game; a counted night redraws; the wishes' draw is unchanged by the traits' (wish ids for a set of seeds equal
  before and after).
- **One focused test per trait:** its gain and its cost each happen, on a small built town, with the trait on and off.
- **No reference row moves:** `behaviour_check` takes `--traits=none` by default and `--traits=<id>[,<id>]` to force traits; all
  existing rows run with none. Each trait gets new rows on two Tier 3-5 missions it touches most (seeds 1-3, the existing play policy),
  recorded with their outcomes.
- **Report, not gate:** there is no per-god Tier 3-5 gate today. The builder reports a table of wins with and without each trait on
  those rows; a trait that turns every row from won to lost is a finding to bring to the user, not to tune away silently.
- **Suite and refs at landing** through `stage.sh`.

## 8. Left to the builder
- File layout under `src/game/descend/traits/`, helper extraction from `FestivalDirector`, the exact UI placement within §6's rules.
- Which existing particles and sounds make Dry Wind's dust and the storm's flashes.
- The audit of every Tier 3-5 mission for trait clashes (new tags), reported in the plan.
- Tuning every number in §5-§6 against §7's report.
