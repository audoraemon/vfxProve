# KAK Crusade War: design

Date: 2026-12-14. Status: DRAFT for the user's review. Branch `feat/crusade-war` (worktree `vfxProve-crusade`, from
`origin/feat/staging` 373de246).
Source: the user's Discord #ideas post "Crusade War - Halcyon strikes back" (1581901506842726450), the user's decisions of
2026-12-14, and the troop roster `docs/KAK_Crusade_War_Troops.md`.

## Decisions 2026-12-14 (the user's answers to §14's questions)

| Q | Question | Decision |
|---|---|---|
| Q1 | Army size | **1 soldier per 5 believers** (at least 8), Halcyon 3x, **cap 200 figures** in all. Aldermere at 90%: 39 vs 117 = 156 (the user's rounded "38 vs 114 = 152"); the Capital is capped: 50 vs 150 = 200. The frame budget is checked at the 200 cap. |
| Q2 | Timing | The crusade **waits for the player** (CW3 kept). New: while the crusade is at the gates, the World Map shows an **animated crossed-swords symbol** (two swords clashing, looping) beside the attacked town; during the countdown a still version of the symbol and the "marches in N nights" line. |
| Q3 | Dawn | Dawn with no result is **a loss** (CW10 kept). |
| Q4 | Lantern Notice | A lost crusade **does not** raise the Notice (CW8 kept). |
| Q5 | Reward | **20 x tier Faith plus veterans** (CW6 kept). |
| Q6 | Day or night | **50% DAY, 50% NIGHT per crusade**, seeded from the night seed; not always night (CW17 changed). The gate proves every god on both looks. |
| Q7 | Big figures | The art session is drawing the knight and the Champion now; the **48 px second atlas** stays (CW23 kept). |
| Q8 | Backdrop | **One gatehouse backdrop** for both towns, with the town's banner (CW17 kept). |

Marks: **(user)** = the user decided it. **(draft)** = the brief's recommendation, kept. **(my call)** = the designer's proposal,
recorded as a `Ruling:` line in §13. *first guess* = a number to tune in the gate and the play test.

## 0. Rules every KAK mission design meets (binding; the plan's gate checks each)

| Rule | How the Crusade meets it |
|---|---|
| No waiting: every timed wait <= 60 s; doing nothing loses; idle <= 45 s for an acting player | The battle starts moving at 0:00 (no Plan phase). A run that casts nothing loses 3/3: the ram breaks the gate at about 3:50 (§6.4). Every scripted god policy has an idle stretch <= 45 s. The longest timed wait in the battle is a War Priest's chant (5 s) and a fresh ram crew (20 s). |
| Stages, not timer seals | Every target (ram, standard bearers, War Priests, Champion) is on the field and can be struck from 0:00. Stages (§6.1) change what the crusade does, never what the god may hit. |
| Opposition is work | Three War Priests (four on a large field) and three Standard Bearers walk with different squads at different depths, each pair more than two night-time Silent Doom radii apart (2 x 1.6 = 3.2 units; `src/fx/quiet/silent_doom.gd:14`). The ram gets new crews. The scripted policies work them as a player would before any number is tuned down. |
| No luck | Squad make-up, spawn spots, orders, waves and schedule are fixed per field layout. The only drawn values are NightVariety picks at setup (§9). People keep their own rng for pace and look, as everywhere. |
| No hidden losses | Both morale bars are on the HUD at all times; warnings at 40 and 20 of our morale; the ram carries an edge-arrowed tag counting the gate's blows left; dawn is the clock. The winning strike never also loses: win checks run before loss checks in the same step. |
| Outcome goal, verb-only steps | Goal: "Drive the crusade from <town> before dawn". Steps: "Break the ram", "Break their spirit", "Fell the Champion", "Hold the gate". No power is named anywhere in the mission text. |
| Three routes from 0:00 | Break the ram (Prevention), break their morale (Attrition), fell the Champion (Decapitation), all open at 0:00 (§7). |
| Every god has one proven route with its own starters | §7.2: one route per god with `GodTree.keys_for(type, 1)`, proven by a scripted policy per type on seeds 1-3. |
| Playstyle coverage | §7.3 covers the GDD's eight playstyles, gaps flagged. |
| Night-to-night variety | `NightVariety.of(crowd, "crusade")` draws the field's road, ford, knight flank, priest formation and Champion's start from vetted lists (§9), and each crusade rolls DAY or NIGHT. The gate proves every god on seeds 1-3 in both looks. |
| Clarity | Ram, Champion, War Priests, Standard Bearers and our Prophet carry map tags with edge arrows; tags count down (chant, new crew, gate blows). The sides read apart at every zoom by colour and symbol (§10.1: gold sun-cross vs the god's colour, side rings under squads). Median clear 180-240 s is judged by the gate. |

## 1. Intent

When a town passes 90% conquered, Halcyon (the rival faith) sends a crusade host to take it back. The town is ours now, so it
raises its own militia from the believers and marches out to meet the siege. The war is fought **outside the town on a new
battlefield map** **(user)**. Halcyon's host outnumbers ours about three to one **(draft)**, so the god must turn the battle with
powers. Troops fight on their own; the god only casts **(user)**: no orders, no pause.

Success looks like: a held town is something to defend, not a finished number; the battle reads clearly with 150-200 figures on
screen; each god wins its own way; a loss hurts (the town falls to 50%) but never closes a town; the frame rate stays inside the
budget in §11.

Non-goals: no new god powers; no unit orders; no new town; no change to how believers are won on ordinary nights.

Anti-goals (a failure even if it works): a battle the militia wins alone; a battle the god wins with one cast; an unreadable
melee; a loss the player did not see coming; a frame-rate drop the town does not have.

## 2. What exists already (read before designing; the code this builds on)

- **Conquest.** `Conquest` (`src/game/god/conquest.gd`) holds the arithmetic: `percent_of()` (:56), `conquered()` at 100% (:72),
  `bonus()` (:85), `bank()` (:99) which never closes an opened town (:110-114). `GodSlot` (`src/game/god/god_slot.gd:105-110`)
  stores `believers` (town -> count), `opened`, `last_town`; read with clamps at :278-287, written at :325-327; a missing key reads
  as its default, so new keys load in old saves unchanged.
- **Populations.** Aldermere has `Crowd.CITIZENS` = 220 citizens (`src/game/crowd/crowd.gd:30`); the Capital has 427 (the sum of
  `CapitalCity.SPAWN_ROLES`, `src/game/town/cities/capital_city.gd:407-426`). Soldiers are never believers.
- **The night draw.** `GodNight.draw()` (`src/game/god/god_night.gd:148`) and `draw_hosted()` (:153): a due Hunt is the only night
  and other towns draw "". `MissionCards.cards()` (`src/game/god/mission_cards.gd:9`) deals one card per tier; a due Hunt is the only
  card (:12-17). `GodNight.def_for()` (:190) builds the night and moves it into the played town at :213-214 (a pocket must skip
  that, as a rite returns early at :191-192). `bank()` (:309) and `forfeit()` (:432) settle a night; the rite has its own
  `_bank_rite()` (:374) and `_forfeit_rite()` (:476) that leave `last_mission` and the bags alone.
- **Game flow.** The World Map's Descend takes `map.picked` (`src/game/game.gd:1769-1782`) and sets `last_town`, `night_town`,
  `mission_id`. A started clock writes `in_night` (:1835); leaving a started night forfeits it (:1825).
- **World Map.** `WorldMap.spot_state()` (`src/game/ui/world_map.gd:320`), `press_descend()` (:371), `open_fan()` (:389),
  `info_lines()` (:484) and `night_lines()` (:501, which already words "The Hunt: ..."). `HubStatus.hunt_line()`
  (`src/game/ui/hub_status.gd:88`) is the hub's warning line pattern.
- **Pocket maps.** The Cube built the way to play outside a town: `City.POCKETS` (`src/game/town/city.gd:10`), `CityDef.pocket()`
  (`src/game/town/city_def.gd:9`), `CubeCity` (`src/game/town/cities/cube_city.gd`: 0 citizens, 0 soldiers, no wishes, no
  districts, fixed NIGHT look, own grade and lights, `town_ambience()` false, blockers as WalkGrid rects, `pocket_art()`). A pocket
  switches the town off by one flag: no Citadel, woods, decor (`src/game/town/town.gd:136-242`), no Suspicion
  (`crowd.gd:460`), no town duties (`crowd.gd:468`, :599, :3036). The Cube's mission is a `MissionDef` with `city` = the pocket id
  and its own director (`MissionBook.cube_t1()`, `src/game/mission/mission_book.gd:1135`; `rite_missions()` :284).
- **Director-owned people.** `CubeParty._spawn()` (`src/game/cube/cube_party.gd:194`) makes marchers with `Crowd._add_person()`
  (`crowd.gd:911`) and `Crowd.add_soldier()` (:927), sets `post_group = -1`, `corps = NONE`, and drives them itself. Spike lesson
  (cube spec §11): town soldiers as marchers break; a pocket needs its own roles.
- **Fighting.** `Person.fight()` (`src/game/crowd/person.gd:2597`), `_fightable()` (:2720) with `FightRule.OTHER_SIDE` (:209,
  :2746: `p.side != 0 and p.side != side`), `_fight_step()` (:2753) striking within `FIGHT_REACH` 0.45 every `FIGHT_SWING` 0.8 s
  (:196-197), `hurt()` (:2810). Health: citizen 1, soldier 2, knight 6 (:201-204). `Person.side` (:465), `fearless_left` (:462),
  `deathless` hook (:429, used by `die()` :775: a true answer spares a death). `EnemyField.kill()` (`src/enemies/enemy_field.gd:137`)
  is how every power kills.
- **People art.** `PeopleArt` (`src/environment/art/people_art.gd`): one shared atlas of 24 x 24 cells, four diagonal facings,
  designs chosen by `design_for()` (:110) with `STAND_INS` (:39) for designs not generated yet; Person picks its design at
  `person.gd:3716-3717`. Every person draws in one batch (a white silhouette tints it). `tools/dev/make_people_atlas.py` packs
  PixelLab frames (CELL 24, the engine's clip names: idle, walk, run, death, swing, pray, point and others).
- **Powers and refusals.** `Rules.refusal()` (`src/game/rules.gd:457`) asks the director `casts_open()` (:465);
  `MissionDirector.why_not()` (`src/game/mission/mission_director.gd:161`) gives a why-not banner; `blight_target()` /
  `blight_takes()` (:344, :350) let Blight ruin a director's object. Raise the Dead's risen are Visitors that hunt the nearest living
  (`src/fx/death/raise_the_dead.gd:6-15`). Might gauge: `MightPool` (`src/game/might_pool.gd`), set from the slot in
  `GodNight._apply_god()`.
- **Variety, tags, sound.** `NightVariety` (`src/game/mission/night_variety.gd:28`); `MapTag.person()` / `place()` with `edge`
  arrows (`src/game/mission/map_tag.gd:42`, :64); mission cues `msn_fanfare`, `msn_knights`, `msn_standard`, `msn_chant`,
  `msn_knock`, `msn_dismay`, `msn_cheer`, `msn_mob`; music track `&"battle"` (`src/audio/music.gd:82`).
- **Bench.** `Mission` routes `--bench` to a director's `bench()` (`src/game/mission.gd:285-291`; the Cube's at
  `cube_director.gd:219`). `tools/dev/land.sh --bench-only --pairs=...` runs bench pairs.
- **Name clash.** `class_name Battlefield` is taken (`src/game/battlefield.gd`: the shared world node). The new map is the
  **War Field**; no new class may be called Battlefield.

## 3. The trigger and the countdown

### 3.1 When a crusade marches

- A town is **crusade-ready** at `CRUSADE_PERCENT` (90) **(user: "passes 90%")**.
- At the end of every banked or forfeited night (any town, any kind of night), `Conquest.plan_crusades(slot)` looks at each town:
  - A ready town with no crusade planned gets one: it arrives `WARN_NIGHTS` (2) nights from now **(draft)**.
  - After a won crusade, the next arrives `CRUSADE_EVERY` (5) nights from now **(user: N = 5 draft; a win resets the timer)**.
  - A planned crusade more than `WARN_NIGHTS` away is called off if the town has fallen below 90%; once inside the warning window it
    comes whatever the percent does **(my call)**: an announced crusade is never silently withdrawn, and a player cannot dodge it by
    letting believers die.
- Counting is in the god's nights (`GodSlot.night`), so nights played in another town count too.

### 3.2 What the player sees

| Nights left | World Map plate of that town | Hub line |
|---|---|---|
| more than 2 | "Held - the next crusade in N nights" | none |
| 2 or 1 | "Crusade marches on <town> in N nights" (red) | the same line |
| 0 | "Crusade at the gates of <town>" (red, a banner over the spot) and the **animated crossed swords** beside the spot | the same line |

- **The battle symbol (user, Q2):** two crossed swords beside the attacked town's spot. While the crusade is at the gates they clash
  in a loop (about a 1.2 s cycle: swing apart, strike, a small spark, settle), drawn in the World Map's own layer and art hook
  (`ChamberArt`/`WorldMap.piece()` with a procedural stand-in until painted). During the countdown (2 or 1 nights) the symbol shows
  still, beside the red line. A held town shows none.

- At 0 the town is **besieged**. The next night played in that town is the crusade **(draft)**: its card fan holds the crusade card
  alone, as a due Hunt's does today (`mission_cards.gd:12-17`).
- A besieged town counts as not conquered for the Faith bonus and its plate says "Besieged: pays no Faith" **(my call)**. Without
  this a 100% town could be left besieged for ever while paying `CONQUER_FAITH` every night.
- Other towns draw their nights as usual while one is besieged (unlike the Hunt) **(my call)**. Two towns may be besieged at once;
  each waits for its own night.
- A due Lantern Hunt comes first **(my call)**: Hunts are Aldermere's and make other towns draw "" (`god_night.gd:154-157`); the
  crusade waits at the gates until the Hunt is settled.
- Awaken is not affected: the rite is in the Cube, not a town.

## 4. Settling a crusade

| Outcome | Effect |
|---|---|
| **Won** (before dawn: crusade morale broken or Champion killed) | The town is **Held**: next crusade in `CRUSADE_EVERY` nights. Faith `CRUSADE_FAITH x tier` (20 x tier, *first guess*), Divine Power `MAIN_DP x tier` (the ordinary main win). **Veterans**: militia alive at the end, capped at a third of the host, are kept for that town and fight as Shieldwall Veterans next time. Believers unchanged. |
| **Lost** (gate broken, our host routed, or dawn) | The town's believers drop to 50% of its population **(user)**, or stay where they are if already lower. Veterans for that town are lost. No crusade is planned until the town passes 90% again (then a fresh one, 2 nights out). Opened towns stay open **(user)**: `Conquest` never closes a town (`conquest.gd:110-114`). No Faith, no Divine Power. |
| **Abandoned** after the clock started | A loss, as for every night (`game.gd:1825`). |

On both outcomes: the night counts (`night + 1`), a seal ticks, the abilities cast are carried, the conquered towns' Faith bonus
pays as on any ordinary night (the besieged town no longer is), and the Lantern Notice does not move **(my call: open war, not the
Lantern's watch)**. `last_mission` and the shuffle bags are left alone, as for a rite, so the next ordinary night is drawn as if the
crusade had not been played **(my call)**. No believers are won or lost by the battle itself (no Descent, no BelieverRoll): the
militia are believers who walk out and back.

The results screen shows a crusade plate: "THE CRUSADE IS BROKEN - <town> is held" or "<TOWN> FALLS TO 50%", the veterans kept,
Faith and Divine Power, and the next crusade's night.

## 5. The two hosts

### 5.1 Sizes

- **Our host** `H = floor(believers / BELIEVERS_PER_SOLDIER)` with `BELIEVERS_PER_SOLDIER` = 5 **(user, 2026-12-14, Q1)**, at least `HOST_MIN`
  (8) **(my call: a town besieged after falling below 90% still fields a squad)**.
- **Halcyon's host** `C = round(H x ODDS)`, `ODDS` = 3.0 **(draft)**.
- **Ceiling:** `H + C <= FIGURES_CAP` (200; the ram and its crew are extra) **(draft 150-200)**; above it H is cut to `floor(200 / 4)` = 50.
- At 90%: Aldermere (220) -> 198 believers -> H 39, C 117, 156 figures. The Capital (427) -> 385 -> H 77, C 231, over the cap, so
  H 50, C 150, 200 figures. Every town at 90% now fights a 150-200 figure battle **(user, Q1)**.

### 5.2 Halcyon's crusade (roster H1-H9)

Squads of 8-12 **(draft)**, built from fixed shares of C (*first guesses*; rounding goes to footmen so the total is exactly C):

| Unit | Share / count | Health, blow, reach, swing | Behaviour on the field |
|---|---|---|---|
| H1 Crusader Footman | rest of C | 2.0, 0.5, melee, 0.8 s | Line infantry in squads of 10-12; march the road; engage the nearest militia within 6. |
| H2 Pikeman | 12% | 2.0, 0.5, 0.9, 1.0 s | Hold the ford until the ram is across, then follow it. Slow (pace 0.8). |
| H3 Crossbowman | 14% | 1.0, 0.35, 7.0, 2.0 s | Halt 7 units short of our line and shoot. Weak in melee (blow 0.2). |
| H4 Holy Knight (mounted) | 7% (at least 2) | 6.0 (`HEALTH_KNIGHT`), 1.0, melee, 0.8 s | One squad; at 0:45 charges the flank NightVariety drew (§9), at pace 1.6, aiming at our archers. |
| H5 Flagellant Zealot | 9% | 1.0, 0.5, melee, 0.6 s | Run ahead of the vanguard; fearless (ignore fear and morale, `fearless_left`). |
| H6 War Priest | 3 (4 when C >= 90) | 1.0, none | One per squad, behind it; raises Sanctified Ground (§6.3); heals inside it. |
| H7 Standard Bearer | 3 | 2.0, none | One per squad; aura (r 6): allies strike at x1.25; his fall costs crusade morale. |
| H8 Battering Ram + 4 crew | 1 ram, 4 crew (footmen) | ram: blows, not health (§6.4) | Rolls the road to our gate; strikes the gate. |
| H9 Crusade Champion | 1, with a guard of 6 footmen | 8.0 (4 x soldier), 1.2, melee, 0.8 s; three power wounds kill him | At the rear from 0:00; rides to the front in Stage 3 (§6.1). |

Crew, guard, priests, bearers and the Champion count inside C.

### 5.3 Our Faithful Host (roster F1-F5)

| Unit | Share | Health, blow, reach | Behaviour |
|---|---|---|---|
| F1 Militia Spearman | 50% | 2.0, 0.5, 0.9 | Squads hold a line across the road before the gate; engage within 5 of the line. |
| F2 Militia Archer | 25% | 1.0, 0.35, 7.0 (2.0 s swing) | Stand on the hill by the road and shoot. |
| F3 Zealot Brawler | rest | 1.5, 0.6, melee, pace 1.4 | From 0:20 charge the nearest crusade squad on our side of the ford. |
| F4 Shieldwall Veteran | the town's veterans (at most H / 3), taken from the spearmen's share | 3.0, 0.6, melee | Stand at the gate as the last line; strike the ram's crew first. |
| F5 Prophet | 1 | 2.0, none | Stands behind the line with the god's banner; aura (r 6): our host at x1.2; his fall costs our morale. |

### 5.4 God-made units (no new art)

- **Raised dead** (Raise the Dead): on the War Field the risen hunt only Halcyon's people and pass over our host **(my call)**; drawn
  with the ghost tint they already have, and **they take our side mark** (§10.1).
- **Turned** (Mind Whisper's attack order, later Dominion powers): a whispered crusader goes for the target the god gave and wears
  our side mark while the order lasts; a squad that is turned at a higher tier swaps `side` and wears our mark for good. Its sprites
  keep their white and gold (they carry no green key to swap), so the mark is what tells it apart **(user, 2026-12-14)**.
- **Fear-broken**: any figure that panics runs toward its own edge; a crusader who reaches the west edge while crusade morale is
  below `LEAVE_MORALE` (30) leaves the field; above it he comes back once calm.

## 6. How the battle plays

### 6.1 Stages (all on the battle clock; dawn at `DAWN` 300 s plus the Faith clock; chain gaps <= 45 s)

| Time | Stage | What happens | Banner |
|---|---|---|---|
| 0:00 | The host marches | Every squad on the field; vanguard (flagellants, two footman squads, a bearer, a priest) and the ram set out. All tags up. | "HALCYON'S CRUSADE MARCHES ON <TOWN>" |
| 0:20 | Brawlers charge | Our brawlers leave the line. | none |
| 0:30 | Bolts fly | Crossbows halt and shoot. | none |
| 0:45 | The knights charge | The knights ride the drawn flank at our archers. | "THE KNIGHTS CHARGE THE <NORTH/SOUTH> FLANK" |
| ~1:15 | The lines meet | The vanguard reaches our spear line at the ford's far side. | none |
| 2:00 | The second wave | Pikemen and the rear squads cross the ford. | "THE SECOND WAVE CROSSES" |
| 2:30, or crusade morale <= 50 | The Champion rides | The Champion and his guard leave the rear and go for our Prophet, then the gate. | "THE CHAMPION RIDES" |
| ~3:20 | The ram at the gate | If unhindered: 8 blows, one every 4 s. | "THE RAM IS AT THE GATE" |
| 5:00 | Dawn (the battle's deadline in both looks) | The crusade holds the field: lost. | "DAWN - THE CRUSADE HOLDS THE FIELD" |

### 6.2 Morale

- **Crusade morale** starts at 100. Killing a crusader takes `60 / C` (killing 60% of the host breaks it on its own, *first guess*);
  a Standard Bearer's fall -12; a War Priest's -6; the ram wrecked -20; a fleeing (panicked) crusader counts half a death while he runs
  and gives it back if he rallies. **0 = the crusade routs: won.**
- **Our morale** starts at 100. A militia death takes `70 / H`; the Prophet's fall -25; each ram blow on the gate -3; the Champion
  within 6 of our line -0.5 a second. A crusader killed by a god power within 10 of any of our figures gives +0.5 (capped at 100):
  the host sees its god fight beside it (Divine Patronage, §7.3). **0 = our host routs: lost.**
- No morale regenerates on its own **(my call: no waiting game)**.
- HUD: two bars at the top, ours left in the god's colour, Halcyon's right in gold with the sun-cross (the side colours of §10.1), numbers inside. At our 40:
  "OUR HOST WAVERS"; at 20: "OUR HOST WILL BREAK", repeated every 10 s while below **(no hidden losses)**.

### 6.3 Sanctified Ground (War Priests)

- A War Priest walks behind his squad. Every `CHANT_GAP` (30 s) he stops and chants for `CHANT_SECONDS` (5 s); his tag counts
  "SANCTIFYING 5..1". Then a gold ring of `RING_R` (4.0) settles on the ground centred `RING_AHEAD` (3.0) in front of him, over his
  squad, for `RING_SECONDS` (25 s). The ring stays where it fell; he walks on.
- **Inside a ring god powers fizzle:** a cast whose aim point lies in a ring is refused before anything is paid, with the banner
  "SANCTIFIED GROUND - STRIKE ITS PRIEST" (no Might, no cooldown) **(my call: a refused cast, never a paid one that does nothing)**.
  A crusader inside a ring cannot be killed by a power (the `deathless` hook spares any death kind but melee), so an area cast just
  outside does not reach in. Non-lethal effects that reach into a ring (fear, lure, lift) still act (accepted; checked in the power
  audit, §8).
- The priest stands outside his own ring (he chants from behind it), so he is always a legal target; his death lifts his ring at once.
- Inside a ring crusaders heal 0.1 health a second.
- Our militia and raised dead fight inside rings as anywhere (their blows are melee).
- The Champion's priest stays with the Champion at the rear until Stage 3, so the decapitation route at 0:00 is: kill that priest,
  then strike the Champion **(stages, not seals)**.

### 6.4 The ram and our gate

- The ram rolls the road at `RAM_PACE` so that, unhindered, it reaches our gate at about 3:20. It moves only while at least 2 of its
  crew are beside it. With fewer, the nearest footman squad sends 4 new crew after `NEW_CREW_SECONDS` (20 s, tag "NEW CREW 20..1"),
  at most `NEW_CREWS` (2) times.
- **Power blows:** any power cast that kills, burns or rots where the ram is counts one blow; `RAM_BLOWS` (3) wreck it (crusade
  morale -20; it burns out on the road). Ember and Blight may take the ram as their target (Blight through
  `MissionDirector.blight_target()`). Melee cannot hurt the ram: the militia kill its crew.
- **The gate** takes `GATE_BLOWS` (8) ram strikes, one every `RAM_STRIKE` (4 s). The ram's tag reads "RAM - GATE 8" and counts down;
  it is edge-arrowed from 0:00. **The gate broken = lost.**
- The gate is a director object, not a Structure: no power can break our own gate **(my call)**.

### 6.5 Winning and losing, in one step

- Won: crusade morale 0, or the Champion dead.
- Lost: the gate broken, our morale 0, or dawn.
- Win checks run first in the step **(no winning strike also loses)**.

### 6.6 Suspicion, Lantern, Might

- No Town Suspicion: the War Field is a pocket, which switches it off (`crowd.gd:460`) **(draft: open war)**.
- No Lantern: `MissionDef.lantern` is "" (no bell, no watch, no Gaze) **(my call: nobody is left to ring)**.
- The Might gauge applies exactly as on a town night **(draft)**: every learned ability comes along (`GodNight.pool_for()`).

## 7. Routes

### 7.1 The three routes open from 0:00

| Route | Goal reached by | Open at 0:00 because |
|---|---|---|
| **Break the ram** (Prevention) | Wreck the ram or keep it off the gate until morale or the Champion falls. | It rolls from 0:00 with its crew in the open. |
| **Break their spirit** (Attrition) | Bearers, priests and figures until crusade morale reaches 0. | Every bearer and priest is on the field from 0:00, spread. |
| **Fell the Champion** (Decapitation) | Kill his priest, then him (three wounds, or frail then any blow). | He stands at the rear from 0:00 with one priest and a guard. |

Hold the gate (keep our morale up, the Prophet alive) is the defence every route needs.

### 7.2 One proven route per god (its two Tier 1 powers, `GodTree.TABLE` `src/game/god/god_tree.gd:43-50`)

| God | Powers | Proven route (the scripted policy) |
|---|---|---|
| Ruin | Smite, Ember | Break the ram: Ember the ram as it leaves camp, Smite it twice; then Smite the bearers and the knights' squad as they bunch. |
| Death | Death Mark, Raise the Dead | Fell the Champion: Death Mark him at the rear once his priest's ring is not over him; Raise the Dead where the vanguard and our spearmen have fallen so the risen hold the ford; the frail Champion falls to the first blow when he rides. |
| Veil | Silent Doom, Blight | Break their spirit: Silent Doom each War Priest and Standard Bearer in turn (they stand alone behind their squads); Blight the ram between. |
| Passage | Skylift, Windfall | Break the ram, then the Champion: Windfall stone across the road ahead of the ram (it stops, its crew go round); Skylift the Champion out of his guard and drop him in our spear line. |
| Decree | Leaving Is Prohibited, Breathing Is Prohibited | Break the ram: Leaving Is Prohibited on the ram and its crew (it cannot roll out), then Breathing Is Prohibited inside it; the same box on a bearer's squad. |
| Dominion | Mind Whisper, Discord | Break their spirit: Whisper a footman at his own Standard Bearer or War Priest; Discord the squad at the ford so it wanders off the line (its figures count as fled). |

### 7.3 Playstyle coverage (the GDD's eight)

| Playstyle | Route on the War Field | Gods with a proven route |
|---|---|---|
| Destruction | Wreck the ram; burn the squads bunched at the ford. | Ruin (proven), Veil (Blight on the ram) |
| Elimination | Kill the bearers, priests and the Champion. | Veil, Death (proven), Ruin |
| Manipulation | Turn crusaders on their own bearers; lift the Champion into our line. | Dominion, Passage (proven) |
| Stealth | **Gap, by design**: open war has no witnesses (no Suspicion). Silent Doom keeps its quiet kill but earns nothing extra. | none (accepted) |
| Sabotage | Rot the ram; scatter a squad's purpose so it leaves the line. | Veil, Dominion |
| Containment | Pin the ram and its crew; stone the road; hold the ford. | Decree (proven), Passage |
| Chaos | Discord a squad; fear sends crusaders running and costs their morale. | Dominion |
| Divine Patronage | Raise the dead to fight for us; every god kill near our host lifts our morale (§6.2). | Death (proven); thin for others at Tier 1 (no power buffs allies) |

## 8. Powers on the War Field

Like the Cube (cube spec §7.3), every power a god can have must be checked on the field; the builder lists misbehaviour and gives
it a field rule, never a new ability. Known rules:

| Power | Field rule |
|---|---|
| Any killing power | Spared inside a Sanctified ring (§6.3); counts one ram blow when it lands on the ram. |
| Raise the Dead | The risen hunt only Halcyon's side. |
| Mind Whisper | The attack order may name any crusader as the foe; a whispered crusader takes no ram crew job. |
| Ember, Blight | May take the ram as their target. |
| Discord | A discorded crusader stops, leaves his squad and counts as fled (half a death) until it wears off. |
| Leaving Is Prohibited | Holds the ram itself, not only its crew. |
| Skylift | Lifting the ram is refused ("TOO HEAVY TO LIFT"); lifting the Champion is allowed. |
| Fear (any) | Flagellants ignore it; the Champion ignores it. |

## 9. The War Field (map)

- **A pocket city** `crusade_field` (`City.POCKETS`), 80 x 48 world units (*first guess*), with **no fixed look**: each crusade rolls
  DAY or NIGHT at 50% each **(user, Q6)** from a generator of its own seeded with the god's seed, its night and the town
  (`GodNight.look_for()` gains a crusade branch beside the rite's at `god_night.gd:69-70`), so it is stable across a quit and consumes
  no other stream. The field has its own grade for each look: NIGHT is moonlight plus camp fires and wall torches; DAY a clear,
  slightly warm grade. Figures must read in both (§10.1 marks are look-independent). The deadline is called "dawn" in both looks
  (in a DAY battle it reads as "the crusade's last hour"; the HUD clock is the same). No citizens, no soldiers, no districts, no wishes, `town_ambience()` false.
- **Layout (west to east):** Halcyon's camp (tents, fires) on the west edge; the road; a stream crossed at a ford; a low hill beside
  the road on our side (our archers); a wood on one flank; our town's wall and gatehouse on the east edge, drawn as a backdrop strip,
  with the gate as a director object.
- **NightVariety** (`NightVariety.of(crowd, "crusade")`, drawn once at setup in this order), every choice vetted fair:
  `ROADS` (3 road bends), `FORDS` (2 crossings), `KNIGHT_FLANK` (north or south), `PRIEST_FORMATIONS` (3 ways the priests and bearers
  are spread over the squads), `CHAMPION_REAR` (left or right of the camp). It changes where, never whether a god can win.
- **One field for every town (my call):** the gatehouse strip shows the besieged town's name on a banner; Aldermere's and the
  Capital's skins are an art-round choice.
- **Art first as greybox:** floor, road, stream, hill, wood, tents and wall drawn in a handful of batched draws (the Cube found 167
  separate structures cost ~1000 draw calls, cube spec §11). Figures wear existing designs through `PeopleArt.STAND_INS` until the
  PixelLab atlas arrives (§10).

## 10. Art

- **Placeholder first (my call):** new design names (`crusader_footman`, `pikeman`, `crossbowman`, `holy_knight`, `flagellant`,
  `war_priest`, `standard_bearer`, `champion`, `militia_spear`, `militia_archer`, `zealot_brawler`, `shield_veteran`, `prophet`) stand in
  for existing ones (`escort` for Halcyon's white tabards, `clergy` for priests, `farmer`/`laborer`/`resident_*` for the militia), with
  `tabard_tint` giving Halcyon's gold and our god's colour. The Champion and knights are drawn at 1.4x; the ram is a procedural box on
  wheels. Code never waits for art.
- **The PixelLab atlas** (being generated now: 16 px figures on 24 x 24 canvases, four diagonals with two drawn and two mirrored,
  clips idle/walk/attack/death per the roster) is packed by `make_people_atlas.py`. Clip mapping: attack, strike, thrust, chop,
  shoot, flail, cleave and charge -> the engine's `swing`; gallop and run -> `run`; chant -> `pray`. The mounted knight and the 32 px
  Champion do not fit a 24 px cell: they go in a second atlas with 48 px cells (open question Q7). The ram is an object sheet
  (roll, hit, wrecked).
- Tints: see §10.1. Never a material per figure (the people's draw batching is kept).

### 10.1 Telling the sides apart at a glance **(user, 2026-12-14)**

The two hosts must read apart by symbol and colour at every zoom, including the far one that shows the whole field.

**Art rule (sprites):**
- **Halcyon** units are white and gold and carry a **gold sun-cross** (tabard, shield, banner, mitre, the ram's roof cloth).
- **Our Faithful Host** units are peasant browns with one **key colour**: a flat bright green (about `#3cff3c`) on the sash,
  armband, tabard patch and banner cloth. That green appears nowhere else in any troop sprite, in Halcyon's or in the field's art.
  The PixelLab prompts and the import check (Task 12) hold that rule; the import counts key pixels per frame and refuses a Halcyon
  frame that has any.
- **The palette-key shader:** every war figure draws with one shared `ShaderMaterial` (`war_figure.gdshader`) that replaces pixels
  near the key green with the god's colour, keeping their light and shade (the key's value ramp maps onto the god colour's). The god
  colour is one uniform on that single material (or a shader global), set once per battle. One material for all war figures keeps
  them in one batch; town people are untouched (no material). Halcyon sprites pass through unchanged (no key pixels). The silhouette
  tint overlay (char, flash, ice) still draws on top as today.
- Until the atlas arrives, stand-in designs have no key green: the code-side marks below carry side identity, and `tabard_tint`
  gives a rough gold or god-colour tabard.

**Code-side marks (both art and greybox):**
- **Squad mark:** a small flat ring with a short pennant on the ground under each squad's centre, drawn in one batched layer
  (`WarMarks`): **gold for Halcyon, the god's colour for ours**. It follows the squad's centre and fades when the squad is gone. Its
  size is fixed in screen pixels (about 10 px across, pennant 6 px) so it stays readable at the far zoom.
- **Figure mark:** a figure away from its squad's mark (the Champion, a War Priest, a Standard Bearer, the Prophet, the ram, a
  straggler more than 6 units from its squad) gets a small ring of its side's colour at its feet in the same layer.
- **Switching side:** a turned crusader (Dominion) and a raised dead (Death) wear our mark (god colour) at their feet while they fight
  for us; when a whisper ends, the mark goes back to gold. A squad turned for good moves its squad mark to our colour.
- **Morale bars** use the same two colours: ours in the god's colour, Halcyon's in gold with the white sun-cross at its end. Map tags
  keep their own role colours (spec'd in Task 7) but the ring under a tagged figure is still its side's.
- Colour clash: if a god's colour is close to gold (hue within 25 degrees and similar value), our marks and bars add a dark outline
  and a small god glyph in the pennant, so the two never read alike **(my call)**.

## 11. Frame budget

- The game is CPU and draw-call bound; Forward+ runs the town at about 116-124 fps today (memory: KAK frame rate). The battle is
  at most 200 figures plus the ram, fewer than Aldermere's 320 people, but every figure may be fighting.
- With 1 soldier per 5 believers (Q1) every battle is 150-200 figures, so the bench runs at the 200 cap (50 vs 150) in both looks.
- **Budget (binding at the bench, quiet machine, `--always-on-top`):** the War Field at its peak (every squad engaged, whole field in
  view) holds a median frame time no worse than 110% of Aldermere's quiet bench on the same build, and its 1% low stays above 60 fps.
  Draw calls no more than Aldermere's.
- How: squads look at their orders every 0.25 s, staggered; a figure retargets on Person's own 0.6 s; arrows and bolts are streaks in
  one batched layer, never nodes; the field's art is batched; Person's off-screen rate (`offscreen_every`) applies.
- Over budget: profile first (memory), then cut figure cost before figure count.

## 12. Structure

| Unit | File | Job |
|---|---|---|
| `Conquest` (extended) | `src/game/god/conquest.gd` | Crusade thresholds, `plan_crusades()`, `crusade_state()`, `hold()`, `fall()`, besieged-aware `bonus()`. |
| `GodSlot` (extended) | `src/game/god/god_slot.gd` | `crusade_at`, `veterans`; read, write, clamps. |
| `CrusadeBook` (new, static) | `src/game/god/crusade_book.gd` | The mission id, numbers, `muster()`, `is_crusade()`, the def for a slot and town. |
| `CrusadeMuster` (new) | `src/game/war/crusade_muster.gd` | One battle's sizes and composition (H, C, units, veterans, town). Pure. |
| `WarField` (new) | `src/game/war/war_field.gd` | The field's layout as data, with the NightVariety lists. Pure. |
| `WarFieldCity` (new) | `src/game/town/cities/war_field_city.gd` | The pocket `CityDef`. |
| `WarFieldArt` (new) | `src/game/war/war_field_art.gd` | Greybox ground, backdrop, batched; later the art round. |
| `WarUnits` (new, static) | `src/game/war/war_units.gd` | The unit table (§5.2, §5.3) and the stand-in design map. |
| `WarSquad` (new) | `src/game/war/war_squad.gd` | 8-12 Persons, an order, formation slots, its bearer/priest. |
| `WarMorale` (new) | `src/game/war/war_morale.gd` | Both morale bars, the arithmetic of §6.2. Pure. |
| `WarSanctum` (new) | `src/game/war/war_sanctum.gd` | The rings, chant cycle, refusals and the deathless rule. |
| `WarRam` (new, `extends DummyEnemy`) | `src/game/war/war_ram.gd` | The ram, crew, blows, the gate. |
| `WarShots` (new) | `src/game/war/war_shots.gd` | The batched streak layer for arrows and bolts. |
| `WarMarks` (new) | `src/game/war/war_marks.gd` | The batched side marks: squad rings and pennants, figure rings (§10.1). |
| `war_figure.gdshader` (new) | `src/game/war/war_figure.gdshader` | The palette-key shader: key green to the god's colour, one shared material (§10.1). |
| `CrusadeDirector` (new) | `src/game/mission/crusade_director.gd` | Stages, waves, win/lose, warnings, tags, HUD rows, field rules. |
| `CrusadeObjective` (new) | `src/game/mission/crusade_objective.gd` | The goal row and the steps. |
| `WarSound` (new) | `src/game/war/war_sound.gd` | Existing cues and music moods wired to battle events. |
| Existing | `GodNight`, `MissionCards`, `Game`, `WorldMap`, `HubStatus`, `ResultsScreen`, `MissionInfo`, `Person`, `PeopleArt`, `MissionDirector`, `City`, `MissionBook` | Hooks with neutral defaults, the crusade card, lines and plates. |

## 13. Rulings (each goes into `docs/KAK_Crusade_War_Rulings.md`)

Ruling: CW1 - A crusade is planned at the end of a banked or forfeited night for a town at 90% or more with none planned, arriving 2 of the god's nights later.
Ruling: CW2 - After a won crusade the next arrives 5 nights later; a town below 90% has a far-off crusade called off, but never one inside the 2-night warning.
Ruling: CW3 - The crusade is the next night played in the besieged town (its only card); other towns draw as usual.
Ruling: CW4 - A besieged town pays no conquered Faith and says so on its plate.
Ruling: CW5 - A due Lantern Hunt comes before a crusade; Awaken ignores crusades.
Ruling: CW6 - Won: town Held, Faith 20 x tier, Divine Power MAIN_DP x tier, surviving militia up to a third of the host kept as veterans.
Ruling: CW7 - Lost or abandoned: believers to 50% of the population (never raised), veterans lost, no crusade planned until 90% again; opened towns stay open.
Ruling: CW8 - A crusade night counts, ticks a seal, carries cast abilities and pays the conquered-towns bonus; it does not move the Notice, `last_mission` or the bags.
Ruling: CW9 - (user, Q1) Our host is floor(believers / 5), at least 8; Halcyon's is 3 x ours; both together at most 200 (host cut to 50).
Ruling: CW10 - Dawn at 300 s plus the Faith clock is a loss ("the crusade holds the field").
Ruling: CW11 - Win checks run before loss checks in the same step.
Ruling: CW12 - No morale regenerates; a god kill within 10 of our host gives our morale +0.5.
Ruling: CW13 - A cast aimed into Sanctified Ground is refused before payment; crusaders inside a ring are spared power deaths; non-lethal effects still reach in.
Ruling: CW14 - The War Priest stands outside his own ring; his death lifts it.
Ruling: CW15 - The ram takes 3 power blows; melee cannot hurt it; it rolls only with 2 crew; 2 new crews at most, 20 s each.
Ruling: CW16 - Our gate is a director object with 8 ram blows, not a Structure; no power breaks it.
Ruling: CW17 - (user, Q6, Q8) The War Field is one pocket city, `crusade_field`, 80 x 48, one gatehouse backdrop with the town named on its banner; each crusade rolls DAY or NIGHT 50/50, seeded from the god's seed, night and town.
Ruling: CW18 - The new map and its classes are "War Field" / `War*`; `Battlefield` is the existing shared world node.
Ruling: CW19 - No Suspicion (pocket), no Lantern (`lantern = ""`), the Might gauge as on any night.
Ruling: CW20 - Raised dead hunt only Halcyon's side on the War Field.
Ruling: CW21 - Skylift cannot lift the ram; Leaving Is Prohibited holds it; Ember and Blight may target it.
Ruling: CW22 - Placeholder figures are existing designs through `PeopleArt.STAND_INS` plus `tabard_tint`; all war figures share one palette-key material, never a material per figure.
Ruling: CW23 - The mounted knight and the Champion go in a second atlas with 48 px cells.
Ruling: CW24 - Arrows and bolts are streaks in one batched layer; ranged units are Person fighters with a longer reach.
Ruling: CW25 - The gate binds Aldermere's size (H 39, C 117) on seeds 1-3 in both looks (DAY and NIGHT) with the pooled median judged at 180-240 s; the capped size (H 50, C 150) is reported, not judged, and is the bench's size.
Ruling: CW26 - Stealth is a deliberate gap on the War Field; Divine Patronage is the morale lift and the risen.
Ruling: CW27 - Frame budget: peak median frame <= 110% of Aldermere's quiet bench, 1% low above 60 fps, draw calls no more than Aldermere's.
Ruling: CW28 - Fear-broken crusaders leave the field only while crusade morale is below 30; above it they come back calm.
Ruling: CW29 - (user) Halcyon is white and gold with a gold sun-cross; our host is peasant browns with a flat key green (about #3cff3c) that one shared palette-key shader swaps to the god's colour; the key green appears in no other troop or field sprite.
Ruling: CW30 - (user) Every squad has a ground ring and pennant of its side's colour (gold / god colour), fixed screen size, in one batched layer; figures away from their squad (Champion, priests, bearers, Prophet, ram, stragglers over 6 units) carry their own ring.
Ruling: CW31 - (user) Turned crusaders and raised dead wear our mark while they fight for us; a whisper's end gives the gold mark back.
Ruling: CW33 - (user, Q2) While a crusade is at the gates the World Map shows an animated crossed-swords symbol (two swords clashing, looping) beside the town; during the countdown a still symbol and the "marches in N nights" line.
Ruling: CW32 - The morale bars use the side colours; a god colour within 25 degrees of gold gets a dark outline and a god glyph on our marks and bar.

## 14. Open questions for the user

All eight questions were answered on 2026-12-14 (see "Decisions 2026-12-14" at the top). The original questions stay below for the record.

- Q1. Aldermere fields 19 militia against 57 (76 figures); the Capital 38 against 114. Keep 1 per 10, or raise Aldermere's battle
  toward the draft's 150-200 (for example 1 per 5 believers, or a fixed floor of 30)?
- Q2. A besieged town waits for the god and pays no conquered Faith meanwhile (CW3, CW4). Or should the crusade be forced as the
  very next night wherever the god goes?
- Q3. Dawn without a decision is a loss (CW10). Or a draw: nothing changes and the crusade returns next night?
- Q6. Fixed night look (CW17): or let the battle roll DAY/NIGHT like other nights?
- Q4. The crusade leaves the Lantern Notice alone (CW8). Should a lost crusade raise it as a lost night does (+25)?
- Q5. Faith 20 x tier for a win, and veterans up to a third of the host (CW6): right size of reward?
- Q7. The mounted knight and the 32 px Champion need a bigger cell than the people atlas's 24 px: confirm with the PixelLab session
  that they come as 48 x 48 canvases (CW23).
- Q8. Should Aldermere and the Capital get different gatehouse backdrops in the art round, or keep one field?

## 15. Tests and proof

- Unit suites: the trigger and countdown, save round-trips and old saves, the muster table, the card and draw override, bank and
  forfeit, the field's layout and NightVariety lists, squads and morale headless, Sanctified Ground refusals, the ram and gate,
  director stages and win/lose order, field power rules, World Map and hub lines, results plate, stand-in designs, sounds.
- Scripted gate: `behaviour_check --scenario=crusade`, cases none (3 seeds x both looks, must lose 6/6) and play per god type (3 seeds
  x DAY and NIGHT, wins >= 2/3 in each look, idle <= 45 s), pooled median 180-240 s; new reference rows `crusade_*` in `tools/dev/refs/references.tsv`.
- No existing reference row moves.
- Bench against Aldermere's on the same build (§11), and a play-test launcher "Play - Crusade War.bat".

## 16. Not in this step

- Unit orders, formations the player sets, pause.
- Crusades on towns that do not exist yet; Halcyon's own counter-campaign beyond the crusade.
- The art round beyond importing the atlas the PixelLab session delivers (backdrops per town, the camp painted).
- Tuning Capital nights' crusade beyond reporting it.
