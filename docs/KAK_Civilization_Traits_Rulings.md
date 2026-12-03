# KAK Civilization Traits (step 1): mission audit, trait rows and win table

Task 10 of the step 1 plan. The spec (`docs/superpowers/specs/2026-12-02-kak-civilization-traits-design.md`) asks for three things:

- an audit of every Tier 3-5 board mission against the six traits, with new mission tags where a trait would break a mission's own
  setup (§4.1, §8);
- the list of Tier 3-5 missions where Dry Wind can carry the player's fire to a DO NOT KILL target or a wish house (§5.5);
- trait reference rows and a table of wins with and without each trait (§7). A trait that turns every row from won to lost is a
  finding for the user, not something to tune away.

Short answer:

- **One new tag pair:** The Long Night declares `gathers_square` and `crowd_needed`, the Festival's two tags.
- **One trait fix, not a tag:** Religious Night no longer takes, as listeners, people a director holds in place: a calm citizen whose
  stay is over 200 s, which a director's 1000 s hold stays above for longer than any board night (§3.2).
- **Nothing else clashes.** Every other trait-mission pair changes how hard the night is, but leaves its setup and objective as they
  were.

## 1. How the audit was made

The 15 missions are `TierBook.MISSIONS[2..4]`:

- **Tier 3:** vigil_flame, festival, crowns_bread, prisoner, heretic_hunt.
- **Tier 4:** procession, bishop, armoury, sermon, relic_run.
- **Tier 5:** last_judgement, long_night, lantern_eye, exodus, heart_of_faith.

Each director was read for what it sets up: whom it appoints and when, whom it holds and how, which buildings it needs standing or
wants down, and what wins and loses. Each was then checked against what every trait does to the town. A scratch probe (not committed)
measured the numbers quoted below on Aldermere board nights started as the tests start them (wish seed `Descent.seed_for(0, id)`,
mission seed 7).

The audit rests on these facts from the code:

1. **When a trait sets up.**
   - `Descent.reserve()` runs each trait's `setup()` once a night (`descent.gd:93-99`). That is before the first director's `setup()`
     (`mission.gd` `_build_act`) and after the wishes' people are reserved.
   - The traits' own people (the Bell workers and the preachers) then go into every act's `director.reserved` (ruling R13,
     `descent.gd:100-105`). A director's picks skip `reserved`, so a director never takes a trait's man.
   - Festival Night sends its goers once and never sends them again (`festival_night_trait.gd`). A director that later appoints a goer
     gives him its own orders.
2. **Whom Curfew takes.**
   - Curfew takes only people `NightRules.eligible()` allows, after every director's setup (`night_rules.gd`, `CurfewTrait.settle`).
   - That means a calm citizen with no faith, no role a mission or the town gives (`Wish.NOT_LAY`), no goal and no status, who is
     not reserved, not `busy()`, and not held in place (`stay_left >= NightRules.HOLD_STAY`, the marker that
     `MissionDirector._set_down`, `FestivalDirector.send_to` and `ProcessionDirector._place` leave).
   - So Curfew never takes a director's own people: watchmen, Faithful, the GRIEVING listeners, a believer, or anyone set down or
     placed.
3. **Where the preachers go.** Religious Night's preachers stop only at the town's plaza anchors. Aldermere has three: the market
   square (0.75, 2.25), the fountain plaza (11.25, -9.25) and the east gate plaza (12.4, 12.65). The trait reads the Temple only
   through its `needs`, the town's landmark rectangle, at the draw.
4. **Where the Bell workers stand.** Bell Under Repair's workers stand at (5.25, 2.75) and (9.0, 2.8), at the foot of the bell tower.
   Each is a far watcher with 6.0 sight.
5. **What Thunderstorm touches.**
   - The trait scales only two things: `Crowd._sign()` (`crowd.gd:1807-1826`) and FireManager's spread, growth, reach and patch
     factors.
   - The only listener of `sign_seen` is the crowd's own thought tag (`crowd.gd:1841`).
   - The directors' own ears hear casts on `Rules.cast_made`: Lantern's Eye's Searchlight (`lantern_eye_director.gd:194`) and The
     Vigil Flame's (`vigil_flame_director.gd:583`). The Bishop's target sign goes straight to `suspicion.add`
     (`assassinate_director.gd:581`).
6. **What a fire can harm.**
   - A building fire damages only its own building (`FireManager._burn`).
   - Burning ground, which scorches people out of doors, is laid only by a power. Dry Wind's `patch` factor only raises a patch's
     chance to set a touching building alight.
   - A shelter that catches fire is no longer usable, so its people are let out in a fright (`ShelterManager`). The exception is a
     hallowed house, or one whose doors the god has shut or barred (Every Door SHUT, Decree's NO DOORS).
   - People a director takes indoors (`MissionDirector._take_inside`) are out of the field.
   - A collapse raises the alarm and sends the bellkeeper (`crowd.gd:2924-2934`).

## 2. The audit, mission by mission

"OK" means the trait changes how hard the night is, both ways as designed, but not its setup or objective. The distances and counts are
the probe's.

| Mission | Festival Night | Curfew | Religious Night | Thunderstorm | Dry Wind | Bell Under Repair |
|---|---|---|---|---|---|---|
| vigil_flame (T3) | OK: Wren is the nearest lay citizen out of doors at 0:50; a goer can be him, and his duty replaces the stay | OK: Wren is picked from those out of doors; the Faithful have a faith, so Curfew never takes them | OK: the Vigil's clergy are picked after the preachers and skip them (Task 9 test) | OK: no fire in its win | Wren (his death loses) is always out of doors; Mira's shrine is a point, not a building | OK: the toll comes later |
| festival (T3) | excluded (`gathers_square`) | excluded (`crowd_needed`) | the first preacher's first stop is the packed market square. **Fixed in the trait:** goers are held, so never listeners | OK: the bonfires are light only (`bonfire_fx.gd:3-6`) | no DO NOT KILL | OK |
| crowns_bread (T3) | OK | OK: engineers have a role | OK | OK: fires drown (the cost); a fall still razes | OK: the wind spreads to neighbours; the brigade (+2, from Concern) is the cost | OK |
| prisoner (T3) | OK | OK: her watchers are watchmen; the doubled beats walk the town's streets | OK | OK | PRISONER - DO NOT KILL stands bound beside the stocks, a burnable stall; a carried fire frees her and never burns her (§4) | OK |
| heretic_hunt (T3) | OK: the outskirts of the cellar empty out | OK: the captain searches doors; curfewed people inside change nothing | OK | OK | the cellar is stone; the Temple, which it needs standing, can burn, and the captain inside it is out of the field (§4) | OK |
| procession (T4) | OK: the blessing's onlookers come from the packed square (the cost) | OK: fewer onlookers (the gain); attendants are held, so never curfewed | the Prince's road passes 0.02 from the market stop, and the Prince is calm and held (stay 1000). **Fixed in the trait:** held people are never listeners (§3.2) | OK | no DO NOT KILL | OK |
| bishop (T4) | OK: his walk from the Temple's door skirts the square; his death wins seen or not | OK | OK with the Temple burned down (3 preachers walking, 3 tags, plate unchanged) | OK: DRIVE_OUT counts seconds burning, so slower fires do not block it (row: won in 208.2 s, against 207.8 s without) | OK: a refuge he is not yet in is stone | OK |
| armoury (T4) | OK | OK: armed men have a role | OK | OK: as crowns_bread | OK: as crowns_bread | OK: a worker stands 1.7 from the armoury's own footprint (its third target), so the workers see that fight (the cost) |
| sermon (T4) | OK: listeners are set down at their sources | OK: the GRIEVING, the sentries and the Faithful are never eligible | accepted: Faithful 19 -> 16, Faithful clergy 9 -> 6 (§3.3 a) | OK | the god's house is kept from fire (`sermon_director.gd:492`); its readers are safe | OK: the toll comes later |
| relic_run (T4) | OK: Pip waits at the square's east edge; the cart's route rings the square | OK | accepted: Faithful 27 -> 24, Faithful clergy 9 -> 6; the fountain-plaza stop is 3.0 from the drop | OK | PIP - DO NOT KILL is out of doors or hidden aboard; the drop house can burn, but its door point stays (§4) | OK: Pip's spot is 1.1 from a worker |
| last_judgement (T5) | OK: one strike in the packed square hits many | OK: curfewed people are reachable and evacuated | OK | OK: fires drown (the cost) | OK: the city falls faster; collapses call the keeper | OK: the alarm comes later |
| long_night (T5) | **TAG** `gathers_square` | **TAG** `crowd_needed` | OK: Act III's rite takes preachers like any cleric | OK | no DO NOT KILL | OK: Act I's keeper climbs three times as long (the gain) |
| lantern_eye (T5) | OK | OK: fewer onlookers | OK | OK: Smite's lightning look softened (the gain) | the Temple, which it needs standing, can burn; the director reads it only for the countdown tag's height | OK: never a mirror tower; the scaffold is 7.2 or more from every mirror tower, beyond sight |
| exodus (T5) | OK: the east household lives by the square | OK: believers and watchers are never eligible; the beats are doubled | OK | OK | LAMP - DO NOT KILL and the believers are indoors only in stone houses (§4) | OK: the east household's door is 2.0 from a worker |
| heart_of_faith (T5) | OK: Odran rekindles at the Temple's steps, 1.5 from the packed square (FURY on a seen death) | OK | OK with the Temple burned down (as bishop) | OK: as bishop | OK: its targets are meant to burn; the Knights seal them | OK |

## 3. Rulings

### 3.1 The Long Night declares the Festival's two tags

- **Ruling:** `TierBook.MISSION_TAGS["long_night"] = ["gathers_square", "crowd_needed"]`.
- **Why:** The Long Night's Act II may be the Festival, at the player's choice after Act I. That act is the same director
  (FestivalDirector gathers the square) and the same objective (break NEED of its crowd) for which the spec tagged the festival. The
  traits are drawn on the card, before the act is chosen, and kept for every act. So the night carries the act's tags.
- **What it costs:** The Long Night (Tier 5, two traits) draws from the faith, weather and watch families only. No wish clashes with
  either tag, so its wishes are what they were. The tests that pinned "The Long Night declares no tags" (`test_tier5_board`,
  `test_tier1_groundwork`) now pin the two tags and that no wish clashes with them.
- **Cost if wrong:** one line. If the act's own gathering and Festival Night could live together, the tag only takes away a crowd
  trait the night could have had.

### 3.2 Religious Night never takes a held person as a listener

- **Ruling:** `ReligiousNightTrait._may_listen()` refuses a calm citizen whose stay is over `HELD_STAY` (200 s).
  - A director holds a calm person in place with a stay of 1000 s (`MissionDirector._set_down`, `FestivalDirector.send_to`,
    `ProcessionDirector._place`).
  - The routine counts every calm citizen's stay down one second each second (`RoutineManager.visit`). So the hold stays over 200 s for
    800 s of play, longer than any Tier 3-5 board night. The longest is The Long Night, 720 s even with every act counted.
  - The routine's own stays are 90 s at the most (`RoutineManager.STAY`, a home stay at NIGHT 1.5 times as long). So 200 s separates
    the two cleanly.
  - Fix round 1: the first version keyed on NightRules' 999 s marker (`stay_left >= NightRules.HOLD_STAY`). That marker holds only for
    the first second of the routine. It serves NightRules and Curfew, which read it once at setup, but not a preacher who stops tens of
    seconds in (review, Important 1).
- **Why:** The audit found the gap. A preacher pulled every calm lay citizen within 4.0 who was not `reserved` and not `busy()`.
  Directors keep their own appointed people out of `reserved`: most put them on duty (no longer calm), but the ones they keep calm
  they mark held instead, with a stay of 1000 s. That left open:
  - the Procession's Prince, whose road passes 0.02 from the market stop;
  - his six attendants;
  - the Festival's goers (the board's Festival, and the Long Night's Act II), in the square that is the first preacher's first stop.

  A preacher preaching as the Prince passed could take his anchor and stay, and at the stop's end send him back to where he had been
  pulled from. A goer the Festival re-anchored during a stop (the bonfire's pack) would keep the preacher's short stay and could wander
  off. Both read from the code; neither was seen in a run.
- **Why a fix, not a tag:** The clash is in the trait's filter, not in one mission. Any director that holds a calm person in place
  would meet it. The Global Constraint ("traits never touch a director's people") is what the fix restores.
- **What it costs:** It is one condition and one constant. Nothing changes on a night without Religious Night. Nobody is reserved or
  moved.
- **The tests** are in `test_civ_traits_town`:
  - `_religious_turn`: a held citizen 2.1 from the preaching preacher is not a listener.
  - `_religious_held`: 30 s of the routine bring a held citizen's stay to 970 s, past the 999 s marker. The preacher's stop then takes
    the citizen beside him, who is on an ordinary stay, and never the held one, whose anchor and stay are untouched. Every Tier 3-5
    board night is shorter than the 800 s a hold stays over `HELD_STAY`.
- **Cost if wrong:**
  - A night longer than 800 s, or a director that holds a calm person with a stay under 200 s, would let its people be pulled again.
    The test's last check fails on the first.
  - If the user wants preachers to draw a director's held people, remove the condition. The Prince and the goers then need a tag
    instead.

### 3.3 The audit leads (controller's ruling R16)

**(a) Religious Night and the Faithful clergy: accepted, no tag.**

- The three preachers are reserved (R13). The Sermon and the Relic Run make every free cleric Faithful (`_choose_people`), so each
  loses exactly three Faithful clergy:
  - The Sermon: Faithful 19 -> 16, Faithful clergy 9 -> 6.
  - The Relic Run: Faithful 27 -> 24, Faithful clergy 9 -> 6.
- The missions' own people are untouched: the Sermon's preacher, two acolytes, twelve listeners and two sentries, and the Relic Run's
  Pip, carter, escorts and four wardens. The objectives are untouched too.
- The town watches the god's house door and the cart a little less (the gain side). The preachers' x2 ear sits at the plazas (the
  cost side).
- The proof is the rows `civ_traits_religious_night_sermon_*` and `civ_traits_religious_night_relic_*` against their twins (§6).
  - They win 6 of 6, as their twins do, with up to three clergy held as preachers.
  - The rows prove the outcome, not the counts: 19 -> 16 and 27 -> 24 stay the probe's numbers.
  - Gain and cost are 0 on all six rows: the scripted play never turns a listener, nor leaves a sign by a preacher.
- "Long Night's First Taste": The First Taste is the god's Awaken rite (`MissionBook.first_taste`, Tier 1, RiteBook). It is not a
  board night, has no Descent and never draws a trait.
  - The Long Night's own clergy muster is Act III's Banishing Rite ("The clergy gather", `judgement_director.gd:36`).
  - It calls preachers like any calm cleric (`BanishingRite._recruit` with `Crowd.answers_rite`, Task 9), so the rite loses nobody.

**(b) The Bishop and the Heart (`burns_temple`) under Religious Night: no clash.**

- The preachers' stops are the plazas, never the Temple.
- The trait reads the Temple only in `needs`, at the draw.
- The plate reads the trait's counters, or its no-preacher note.
- The probe destroyed the Temple on both nights and stepped the trait 60 s. Three preachers were still walking, with three PREACHER
  tags, the same plate line and no note.

**(c) Dry Wind: see §4.**

**(d) Curfew and missions that need people in the streets: no clash beyond the Long Night.**

- Every person a Tier 3-5 objective needs in the streets is a director's own, and never `NightRules.eligible`:
  - the escorted charges (the Prisoner, Exodus's believers);
  - the hunters (heretic_hunt's watchmen);
  - the Sermon's listeners;
  - the Procession's Prince and attendants.
- The Procession's onlookers are only witnesses, so fewer of them is the gain.
- Last Judgement's Population part counts the curfewed, who die when their homes fall and come out when the town evacuates.
- The festival is already tagged, and the Long Night now is too (§3.1).

**(e) Bell Under Repair and missions built on the bell or its keeper: no clash.**

- Lantern's Eye never hangs a mirror on the bell tower (`_tower_near`, Decision 214). The scaffold is 7.2 or more from every mirror
  tower, beyond the workers' 6.0 sight.
- Last Judgement and the Long Night's Act III gain a later alarm.
- The Long Night's Act I (The Omen, The Warning's director) still has its messenger run to the keeper, who still climbs and rings.
  The climb takes three times as long, which is the trait's stated gain.
- The board's Warning is Tier 1 and carries no trait.

**(f) Thunderstorm and wins that need heard-only signs: none.**

- No Tier 3-5 objective reads suspicion through `Crowd._sign` or `sign_seen` (§1, fact 5).
- The Searchlights hear casts on their own signal, so a heard cast in the rain still draws a beam. The rain silences only the town's
  suspicion.

## 4. Dry Wind: where a carried fire reaches a DO NOT KILL target or a wish house (spec §5.5)

Under today's rules, a carried building fire kills only people inside a building that falls while they cannot get out (§1, fact 6).
That means a shelter the god has hallowed, or whose doors he has shut or barred, or a Curfew home with its doors barred. No Tier 3-5
DO NOT KILL target is ever there.

So **Dry Wind loses no Tier 3-5 night by killing a protected person by itself.** On a Gaze night it can still cost Gaze: every
building it brings down sends the keeper (`crowd.gd:2924-2934`), and the toll adds `LanternWatch.GAZE_TOLL`. Where it reaches:

| Mission | Who or what | What a carried fire does there |
|---|---|---|
| prisoner | PRISONER - DO NOT KILL, bound 1.0 south of the stocks (a 25-hp stall the director wants down) | The wind can carry a neighbour's fire to the stocks: they fall and free her, perhaps before the player is ready, and the watchers may then seize her. She is out of doors and never burned. |
| relic_run | PIP - DO NOT KILL; the believers' house (the drop) | Pip is out of doors, or hidden aboard the cart. The drop house is an ordinary dwelling the wind can burn down. The run ends at its door point, fixed at setup (`relic_run_director.gd:143-145`), so it still ends there. |
| exodus | LAMP - DO NOT KILL, the twelve believers | They are indoors only in their houses, which are stone tonight (`exodus_director.gd:285, 793`: no damage, never fall). After that they are out of doors. |
| vigil_flame | Wren (his death loses, not tagged) | Always out of doors. Mira's shrine is a point outside the wall. |
| sermon | the listeners and the readers | The listeners are out of doors. The readers are inside the god's house, which the director keeps from fire (`sermon_director.gd:492`). |
| heretic_hunt, lantern_eye | the Temple, which the director needs standing (`needs_standing`) | It is burnable (200 hp), and the wind can carry a fire to it. Heretic Hunt's captain and escort wait inside it, out of the field. Lantern's Eye reads it only for its countdown tag's height. The cellar is stone. |
| every mission | the wishes | The ruin wishes' targets (the moneylender's house, the watchtower, the tithe barn) are granted when the wind brings them down. The bailiff's HOME is a door point. A wisher is reserved, never kept indoors by NightRules or Curfew, and when frightened shelters like anyone: he is let out when the shelter catches, unless the god has barred its doors. |

## 5. The trait rows

`tools/dev/refs/civ_traits.tsv` holds 36 rows: for each trait, the two Tier 3-5 missions it touches most, seeds 1-3. Each row is
`--case=play --board --traits=<id>`, played by the scenario's own policy on the board, and named
`civ_traits_<trait>_<scenario>_play_<seed>`. Each row is a night the draw could give: the mission's tags do not exclude the trait, and
Aldermere has the places it needs. `test_civ_traits` `_rows` checks this.

| Trait | Missions | Why these |
|---|---|---|
| festival_night | relic_run, heart_of_faith | Pip waits at the packed square's east edge, and the cart's route rings it. The Heart's Odran rekindles at the Temple's steps, 1.5 from the square, on a Gaze night where a seen death adds FURY. Their quiet yards and outskirts empty. |
| curfew | prisoner, exodus | The two escort nights through the streets: empty streets (the gain) against doubled beats (the cost). |
| religious_night | sermon, relic_run | Lead (a): the two nights that lose three Faithful clergy to the preachers. The Relic Run's drop lies 3.0 from the fountain-plaza stop. |
| thunderstorm | bishop, heart_of_faith | The two nights whose goal says to burn (fires drown; The Crown's Bread and The Armoury may also burn, or fell), on loadouts with Smite, the one power whose look (lightning) the storm softens. |
| dry_wind | prisoner, crowns_bread | The DO NOT KILL target beside a burnable stall (§4). The raze-by-fire night among houses, with engineers and the brigade from Concern +2. |
| bell_repair | relic_run, exodus | Pip's spot is 1.1 from a worker, and the east household's door 2.0. Both are Gaze nights at God-Resistant readiness: the keeper climbs in 15 s, not 5. (The Armoury's third target, 1.7 from a worker, is as close, but it is not a Gaze night.) |

Each row's checksum and outcome were recorded from the batch (§6) with
`bash tools/dev/refs_record.sh <out>/rows.txt --checksums --only='^civ_traits_'`.

## 6. The win table

The table comes from `bash tools/dev/civ_traits_table.sh --out=<dir> --jobs=4`, run under `heavy.sh --slots=4`.

- It plays the 36 rows and their twins. A twin is the same row minus `--traits`, and is played once for each mission and seed, so the
  36 rows take 21 twins: 57 runs in all.
- It writes `<dir>/table.md` and `<dir>/summary.txt`.
- "Gain" and "cost" are the trait's own counters at the end of the run (`BEHAVIOUR trait=<id> gain=<n> cost=<n>`).
  - A sign counts toward a trait's gain or cost only when it added suspicion (`CivTrait.on_sign()`, ruling R18). The one exception is
    a sign the Thunderstorm silenced, such as one only heard in the rain, while the town did not already know. That sign is the storm's
    own gain, and it counts for no other trait (ruling R18a). Any other sign that added nothing counts for no trait: one another trait
    silenced, and every sign once the town knows.
  - Thunderstorm's gain is therefore the seen lightning and storm signs it halved, plus the heard signs it silenced.
  - Thunderstorm's "fires drowned" are fires that went out without catching a neighbour while their building still stood. A building
    that burned to the ground is not counted (ruling R20).
- "Change" is how the outcome moved with the trait against its twin.

The batch ran 57 runs on HEAD b781addc, with none unplayed. All references in the same pass gave ok=691, bad=36, flips=0: the 36 bad
were these rows, still unrecorded then. No existing row moved.

| Trait | Mission | Seed | With the trait | Without | Change | Gain | Cost |
|---|---|---|---|---|---|---|---|
| festival_night | relic | 1 | won=false reason=relic_kept | won=true reason=relic | won->lost | 4 | 0 |
| festival_night | relic | 2 | won=true reason=relic | won=true reason=relic | same | 5 | 0 |
| festival_night | relic | 3 | won=true reason=relic | won=true reason=relic | same | 5 | 0 |
| festival_night | heart | 1 | won=true reason=heart | won=true reason=heart | same | 23 | 0 |
| festival_night | heart | 2 | won=true reason=heart | won=true reason=heart | same | 20 | 0 |
| festival_night | heart | 3 | won=true reason=heart | won=true reason=heart | same | 22 | 0 |
| curfew | prisoner | 1 | won=true reason=prisoner_out | won=true reason=prisoner_out | same | 6 | 0 |
| curfew | prisoner | 2 | won=true reason=prisoner_out | won=true reason=prisoner_out | same | 4 | 0 |
| curfew | prisoner | 3 | won=true reason=prisoner_out | won=true reason=prisoner_out | same | 12 | 1 |
| curfew | exodus | 1 | won=true reason=exodus | won=true reason=exodus | same | 10 | 0 |
| curfew | exodus | 2 | won=true reason=exodus | won=true reason=exodus | same | 11 | 0 |
| curfew | exodus | 3 | won=true reason=exodus | won=false reason=gates_shut | lost->won | 14 | 0 |
| religious_night | sermon | 1 | won=true reason=sermon | won=true reason=sermon | same | 0 | 0 |
| religious_night | sermon | 2 | won=true reason=sermon | won=true reason=sermon | same | 0 | 0 |
| religious_night | sermon | 3 | won=true reason=sermon | won=true reason=sermon | same | 0 | 0 |
| religious_night | relic | 1 | won=true reason=relic | won=true reason=relic | same | 0 | 0 |
| religious_night | relic | 2 | won=true reason=relic | won=true reason=relic | same | 0 | 0 |
| religious_night | relic | 3 | won=true reason=relic | won=true reason=relic | same | 0 | 0 |
| thunderstorm | bishop | 1 | won=true reason=bishop | won=true reason=bishop | same | 2 | 1 |
| thunderstorm | bishop | 2 | won=true reason=bishop | won=true reason=bishop | same | 1 | 2 |
| thunderstorm | bishop | 3 | won=true reason=bishop | won=true reason=bishop | same | 2 | 1 |
| thunderstorm | heart | 1 | won=true reason=heart | won=true reason=heart | same | 4 | 0 |
| thunderstorm | heart | 2 | won=true reason=heart | won=true reason=heart | same | 1 | 1 |
| thunderstorm | heart | 3 | won=true reason=heart | won=true reason=heart | same | 3 | 0 |
| dry_wind | prisoner | 1 | won=true reason=prisoner_out | won=true reason=prisoner_out | same | 1 | 0 |
| dry_wind | prisoner | 2 | won=true reason=prisoner_out | won=true reason=prisoner_out | same | 6 | 0 |
| dry_wind | prisoner | 3 | won=true reason=prisoner_out | won=true reason=prisoner_out | same | 1 | 0 |
| dry_wind | bread | 1 | won=true reason=bread | won=true reason=bread | same | 0 | 0 |
| dry_wind | bread | 2 | won=true reason=bread | won=true reason=bread | same | 1 | 0 |
| dry_wind | bread | 3 | won=true reason=bread | won=true reason=bread | same | 0 | 0 |
| bell_repair | relic | 1 | won=true reason=relic | won=true reason=relic | same | 0 | 0 |
| bell_repair | relic | 2 | won=true reason=relic | won=true reason=relic | same | 0 | 0 |
| bell_repair | relic | 3 | won=true reason=relic | won=true reason=relic | same | 0 | 0 |
| bell_repair | exodus | 1 | won=true reason=exodus | won=true reason=exodus | same | 0 | 0 |
| bell_repair | exodus | 2 | won=true reason=exodus | won=true reason=exodus | same | 0 | 0 |
| bell_repair | exodus | 3 | won=true reason=exodus | won=false reason=gates_shut | lost->won | 0 | 0 |

| Trait | Rows | Wins with | Wins without | Won -> lost | Lost -> won |
|---|---|---|---|---|---|
| festival_night | 6 | 5 | 6 | 1 | 0 |
| curfew | 6 | 6 | 5 | 0 | 1 |
| religious_night | 6 | 6 | 6 | 0 | 0 |
| thunderstorm | 6 | 6 | 6 | 0 | 0 |
| dry_wind | 6 | 6 | 6 | 0 | 0 |
| bell_repair | 6 | 6 | 5 | 0 | 1 |

What the table shows:

- **No trait turns every row it won without into a loss.** Nothing is flagged.
- **Festival Night loses one row: relic, seed 1.** The relic reached the Citadel at 210.4 s (relic_kept, gain 4, cost 0); its twin won
  at 180.5 s. The batch keeps only each run's result and trait line, so the cause is unexamined.
- **Exodus seed 3 is a fragile row.** Its twin loses (gates_shut at 300.0 s). It wins with Curfew (195.0 s) and with Bell Under Repair
  (213.9 s), and Bell Under Repair counted nothing on that run (gain 0, cost 0). A trait's presence alone moves this run enough to flip
  it, so those two lost -> won are not proof of a gain.
- **Religious Night and Bell Under Repair show gain 0 and cost 0 on all six rows each.** The scripted play never acts on listeners or on
  the bell: no listener was turned, no counted sign fell by a preacher or a worker, and no keeper's climb ran late. These rows prove the
  outcomes only (neither trait breaks these missions), not either trait's pro or con.
- Costs are 0 on 31 of the 36 rows. The non-zero costs are Curfew's prisoner seed 3, Thunderstorm's three bishop rows and its heart
  seed 2. Festival Night's heart rows count the most gain: 20 to 23 unseen deaths outside the square.

## 7. For the user

- No trait turns every row it won without into a loss, so nothing is flagged (spec §7).
- Festival Night loses one of its six rows (relic, seed 1), and its cause is unexamined (§6). Nothing was tuned.
- The Long Night's two tags and Religious Night's held-person rule (§3.1, §3.2) are the audit's only changes. Either can be reversed
  in one line if the user reads the act or the preachers differently.
