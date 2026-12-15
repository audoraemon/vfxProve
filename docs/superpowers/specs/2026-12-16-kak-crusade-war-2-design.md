# KAK Crusade War 2: design

Date: 2026-12-16. Status: DRAFT for the user's review. Branch `feat/crusade-war-2` (worktree `vfxProve-crusade`, from `ccf4eb42`, the
landed Crusade War with its polish round).
Builds on: `docs/superpowers/specs/2026-12-14-kak-crusade-war-design.md` (called **CW1 spec** below), every ruling in
`docs/KAK_Crusade_War_Rulings.md` (CW1-CW33, CW-P*, CW-T*, CW-U*, CW-W*, CW-G*, CW-B*, CW-C1, CW-F*, CW-L1-L10, CW-M-1-7, CW-PB1-4), the troop
roster `docs/KAK_Crusade_War_Troops.md` and the polish reports `.superpowers/sdd/2026-12-14-crusade/polish-{B,F,M}-report.md`.

## Decisions 2026-12-16 (the user approved four items)

| # | Item | The user's answer |
|---|---|---|
| U1 | Battalion blocks | About 3 squads (about 30 figures) march and fight as one block under one banner, both sides. Keep the slot grids (`WarFormation`, CW-L1-L9). |
| U2 | Deploy phase | About 20 s before the battle, clock stopped, skippable. Pick where the militia stands (ford, hill or gate; each favours other gods and routes) and spend Faith on field works (stakes, oil pots, a barricade). Bots and the gate get a deterministic default and per-god scripted deploys. |
| U3 | Consequences | Survivors return as veterans (capped); each fallen militia figure costs a believer of the town; captured Halcyon banners hang on the town's walls; the Champion's relic goes to the God's Chamber. Saved; tests use `user://test_*`; no hidden losses: Deploy and Results show the numbers. |
| U4 | Escalation | Each crusade at a town brings one new tool: 2nd a siege tower, 3rd a catapult, 4th a cavalry flank from the side, then a mix. The World Map marker and Deploy show what comes; each tool has counterplay and per-god answers. |

Hard rules from the brief: the gate holds (every god wins, doing nothing loses) with new rows per escalation level and per deploy position;
Halcyon's base numbers stay (escalation adds tools, not stats); the frame budget stays (CW27); no march drum and no march loop sound; new art
through PixelLab, under about 250 generations, run by the controller in a parallel lane.

Marks: **(user)** = the user decided it. **(my call)** = the designer's proposal, recorded as a `Ruling:` line in §13. **tune** = a default
number the gate, the bench or the play test may move (all collected in §9).

## 0. Rules every KAK mission design meets (binding; the plan's gate checks each)

| Rule | How Crusade War 2 meets it |
|---|---|
| No waiting: timed waits <= 60 s; doing nothing loses; idle <= 45 s | The deploy is intro time (the clock is stopped, CW-M-1), at most `DEPLOY_SECONDS` 20 s, ends at once on Ready. Doing nothing (default deploy, no works, no cast) loses at every level and every position: the ram still breaks the gate (only powers stop engines, CW-P7 extended to every engine). New gate row `none_works`: every work bought, nothing cast, must lose too. The longest new timed wait is the tower's unbar countdown (20 s). |
| Stages, not timer seals | Every tool is on the field and can be struck from the moment it leaves camp; the riders are tagged at the edge 8 s before they ride in. Nothing new is sealed. |
| Opposition is work | The tower, the catapult and the riders each need their own answer (§6.5). Their crews are spread with their engine, never within one Silent Doom radius (3.2) of a priest or bearer at the start. |
| No luck | Deploy choices, works, battalion grouping, tool schedule and targeting are fixed. No new NightVariety draw: the riders' edge is the side opposite the knights' flank (already drawn), the Champion is the first one this god has not felled. |
| No hidden losses | Deploy shows the host, veterans, the believer cost per fallen figure, what Halcyon brings and how to answer it. Every tool carries an edge-arrowed tag that counts down (tower: "WALL IN", "UNBARRING"; catapult: "NEXT STONE"; riders: "RIDERS"); each stone throws a 2.5 s shadow before it lands. Results show the fallen and the believers they cost, banners taken, the relic, Faith spent on works. |
| Outcome goal, verb-only steps | Goal and the four steps unchanged (CW1 spec §0, CW-F3). Deploy and tool texts use verbs only ("Burn or break the tower before it reaches the wall"), never a power's name (`MissionVerbs` lint). |
| Three routes from 0:00 | Unchanged (ram, spirit, Champion). The positions tilt them (§4.2); the tools add work, never close a route. |
| Every god one proven route | Per god: one scripted deploy per level (§7.1) and a policy that answers each tool (§6.5), proven on seeds 1-3. |
| Playstyle coverage | §7.2. |
| Night-to-night variety | The existing NightVariety draw (road, ford, flank, formation, rear) moves the ford position, the riders' edge and the works' spots; the escalation level varies crusade to crusade, never by luck. |
| Clarity | One banner per battalion reads the army at the far zoom; tool tags with edge arrows; deploy ghosts show where each block and work will stand before the clock. |

## 1. Intent

Crusade War 1 made a held town something to defend. Crusade War 2 makes the defence a campaign: the town's militia **looks like an army**
(battalion blocks), the player **prepares the field** before the clock (deploy), **each battle leaves marks** that carry over (veterans,
fallen believers, banners on the walls, relics in the Chamber), and **Halcyon learns** (one new tool each crusade at that town), always
announced.

Success: at the far zoom the field reads as two armies of blocks under banners; the deploy is a real choice that changes which god route is
easy; a player sees before every battle what is coming and what it will cost; the gate holds for every god at every level and position; the
frame budget holds.

Non-goals: no new god power; no unit orders after the clock starts; no new town; Halcyon's base numbers (C, the shares, H1-H9 rows) untouched.

Anti-goals: works or a position that win the battle without the god; a tool with no answer for some god; a tool or a cost the player did not
see coming; an army that still reads as clumps; a frame-rate drop.

## 2. What exists already (the code this builds on)

- **The battle.** `CrusadeDirector` (`src/game/mission/crusade_director.gd`): `_begin` :200, `_squad` :317 (side settings, `PLATE`, sanctum
  protect, CW-W8 spares), `_spawn_halcyon` :351 (body squads by role line/hold/shoot/vanguard, routes, `_wave`, escorts), `_spawn_ours` :431
  (spears at `LINE_X` 31, archers +1.5, brawlers +2.5, veterans at `LINE_X - VET_FRONT`, Prophet +3), `_make_ram` :479, `_start_wave` :536
  (squads leave `WAVE_STAGGER` 14 s apart), `cast_begin` :636 (`_cast_no`, CW-W1), `_turn` :721 (CW-W9), `report` :1246 (the outcome
  `{"crusade": {won, survivors, reason, town, host, crusaders, ...}}`), `survivors` :1238 (CW-F2). Waves at 0, 84, 168 s (CW-P16).
- **Squads and slots.** `WarSquad` (`src/game/war/war_squad.gd`): `order()` :193, `_advance` :228 (the lead moves at the slowest pace x
  `MARCH_STEP`), `_pick_shape` :360 (COLUMN on the march, LINE within `FORM_RANGE` 16, leave at 21), `_dress` :386, `_slot_world` :484,
  `banner_carrier` :571, `hand_to` :647; rout CW-L5. `WarFormation` (`war_formation.gd`): `STYLES` per unit, `slots()`, `rank_of()`.
  `WarBanners` draws one banner per squad of `BANNER_MIN` (5) or more, one draw.
- **Musters.** `CrusadeMuster` (`src/game/war/crusade_muster.gd`): `make(town, believers, veterans)` :59, `_count` :69 (footmen are the
  remainder of C), `squads(side)` :103 (`_split` into 8-12). Aldermere at 90%: 39 v 117 (Halcyon: 50 line footmen in 6 squads of 8-9, 14 pikes in
  one squad, 16 crossbows in 2, 11 flagellants, 8 knights, 4 priests, 3 bearers, 4 crew, 6 guard, the Champion; ours: 20 spears in 2 squads,
  10 archers, 8 brawlers, the Prophet). The Capital capped: 50 v 150 (68 line footmen in 8 squads, pikes and crossbows 2 squads each).
- **The field.** `WarField` (`src/game/war/war_field.gd`): 80 x 48, stream at x -12 (3 wide), ford 4 wide at y -8 or 8, `HILL`
  Rect2(2, -20, 14, 8), `WOOD` Rect2(-6, 13, 26, 9), `WALL` x 35-40, `GATE_FRONT` (33.5, 0), `OUR_TENTS` near x 26-32 in both corners,
  72 layouts. `WarFarm.solids()` (CW-PB1) are blockers kept clear of the existing lane, line and starts only.
- **Engines.** `WarRam extends DummyEnemy` (`src/game/war/war_ram.gd`): road roll, `RAM_BLOWS` 3 power blows (one per cast, CW-W1),
  `CREW_MIN` 2, `NEW_CREWS` 2 after 20 s, `GATE_BLOWS` 8 every 4 s, `breach_with()` the WalkGrid, a 48 px object sheet (`SHEET_CELL`).
- **Save and settle.** `GodSlot` (`src/game/god/god_slot.gd`): `crusade_at` :112, `veterans` :114, read :287-290, write :334-335; Faith
  is `slot.faith`, spent by `buy(what)` against the `FAITH` rows :40 (prices 25-450) and written at once by `Game._on_faith_action` →
  `_write_god()` (`game.gd:1807`). Faith comes in at 1 per believer banked, `Conquest.CONQUER_FAITH` 5 per conquered town a night, and
  `CrusadeBook.CRUSADE_FAITH` 20 x tier for a held crusade. `Conquest.hold` :172 (veterans = survivors capped at a third of the host),
  `fall` :184. `GodNight._crusade_def` :246, `_bank_crusade` :411, `_forfeit_crusade` :565. `Game._on_clock_started` (`game.gd:1852`)
  writes `in_night` once when the clock starts.
- **Intro time.** `Mission` (`src/game/mission.gd`): `_intro_left` :235, the crusade's opening pan and lines inside the intro :912-933,
  any-key skip :1490 (CW-M-1); scripted runs take no intro, the gate harness sets `_intro_left = 0`.
- **Screens.** World Map `battle_symbol(id)` (`world_map.gd:567`, CW-U3), `crusade_plate_line` :556, `info_lines` :520; `HubStatus.crusade_words`
  :99; Prepare `_crusade_rows` (`prepare_screen.gd:660`, CW-U7); Results `_crusade_lines` (`results_screen.gd:502`, CW-U8); Info Panel
  `MissionInfo.CRUSADE` (`mission_info.gd:130`), `CrusadeInfo.spot()`.
- **Chamber and town.** `ChamberLife.state()` (`src/game/ui/chamber_life.gd:147`) already shows two trophy cups for conquered towns
  (`trophy_gold_0/1` at about (489-549, 77) on the wall layer). `TownDecor` adds the Capital's ship after every other piece so no seed moves
  (`town_decor.gd:96-99`); a piece added after it moves nothing.
- **Fire.** `GroundFire` (`src/game/crowd/ground_fire.gd`) patches burn and kill; on the War Field a power's fire counts as that cast's
  (CW-W1, CW-W1b), crusaders in a ring are spared (CW13, CW-W3), our host is spared (CW-W8).
- **Champions and art.** `WarScenes.CHAMPIONS` (six names, `war_scenes.gd:14`), picked by the field's draw (CW-M-4). `PeopleArt` has the
  war atlas of 48 px cells for the knight and the Champion (CW23); `WarFieldAtlas` packs the field's object sprites.

## 3. Battalion blocks (U1)

### 3.1 Decision: a battalion is a grid of squads, not one bigger grid **(my call)**

A **battalion** (`WarBattalion`) is 1-3 `WarSquad`s of the same unit and the same order, whose leads are pinned to one shared lead and facing
at fixed offsets, so their slot grids join into one block with no seam. Each squad keeps its own `WarFormation` slots, look, fighting, dressing
and rout.

Why a grid of squads and not one 30-figure squad:
1. **The squad stays the unit of every rule built on it.** Dominion turns a bearer's squad (CW-W9) and a ram crew (CW-W9b), Discord counts a
   squad as fled (CW-W4), a squad routs and re-forms (CW-L5), escorts follow a host squad (CW-P9). A 30-figure squad would turn 30 figures
   with one whisper and rout as one: a balance change by stealth. As a grid, one squad turns or breaks and **leaves the battalion**; the rest
   close the gap.
2. **No new slot maths.** `WarFormation.slots()`, `rank_of()`, `_dress()` and their tests stay; the battalion only places whole grids.
3. **Cost.** A squad's look is O(its figures x nearby foes); splitting 30 figures into three 10s costs the same, and the stagger of looks
   (0.25 s) keeps spreading the work.
4. **The seam disappears** because the offset between two member grids is exactly one figure gap (`gap_x` across, `gap_y` back): two 3-file
   squads abreast read as one 6-file block.

### 3.2 How a battalion stands and moves

- **Grouping** (`WarBattalion.group(squads)`, pure, muster order): consecutive squads of one unit, one role and one wave join up to
  `BATTALION_SQUADS` (3, tune). Never grouped: the loose mobs (flagellants H5, brawlers F3), single figures (priests, bearers, the Prophet, the Champion), crews, the guard, the knights' wedge, tool squads. A group of one is a plain
  squad (no battalion object).
  - Halcyon, Aldermere: 50 line footmen in 6 squads → **2 battalions of 3 (26 and 24 figures)**; 16 crossbows → 1 battalion of 2; 14 pikes
    stay one squad (one block). The Capital: 68 line footmen in 8 squads → battalions of 3, 3 and 2; pikes and crossbows one battalion of 2 each.
  - Ours: the spear squads → **the shieldwall battalion** (Aldermere 2 x 10, the Capital 3 x 8-9); the veterans' squad stands one rank in front
    of its centre (CW-L6 kept); archers are one squad at both musters (one loose rank, folded past 10, CW-L1) and would group if they ever split; brawlers stay loose; the Prophet behind the
    shieldwall's centre.
- **Arrangement.** On the march with no foe near (CW-L2's column rule, at battalion level): members **one behind another**, each in its own
  COLUMN, a long column of 3 files under one banner (it fits the 4-wide ford). Formed (any member's foe within `FORM_RANGE`, left at
  `FORM_LEAVE`) or holding or shooting: members **abreast**, each in its LINE, one wide block of 2-4 ranks. The switch wheels about the
  battalion lead at `TURN_RATE`.
- **Movement.** The battalion lead moves as a squad's does today (`_advance`): the slowest member's pace x `MARCH_STEP`, held back to
  `HOLD_BACK` while the mean slot error of its members is over `HOLD_BACK_AT` (CW-L10). Each member's lead is the battalion lead plus its
  rotated offset (`WarSquad.anchor`, a neutral empty Callable; empty = today's own lead). Members keep the battalion's order kind for sight and
  engagement (CW-L2 front-rank rule unchanged).
- **Leaving.** A member that routs (CW-L5), turns (CW-W9, CW-W9b), is handed to a crew (`hand_to`) or is the last of a battalion leaves it:
  its anchor clears and it acts as a plain squad under the order it had. It does not rejoin when it rallies **(my call: no regrouping logic)**.
  The rest close up (offsets are recomputed from the members left, centred).
- **Banner.** One banner per battalion (`WarBanners`), carried by the middle member's `banner_carrier()`, drawn `BATTALION_BANNER_SCALE`
  (1.5, tune) larger; members draw none. Squads outside battalions keep today's rule (`BANNER_MIN`). The Standard Bearers (H7) and their
  escort offsets (CW-P9) are unchanged: they follow their host squad, which is now a member of a block.
- **Waves.** A wave sends **battalions**, not squads, `BATTALION_STAGGER` (28 s, tune) apart (CW-L3 had squads 14 s apart). The goal of
  CW-P16 stands: no more than 30 s with no fight while Halcyon has unbroken squads; tune the stagger and the policies, never Halcyon.

## 4. The deploy phase (U2)

### 4.1 When and how

- After the opening (CW-M-1: pan, herald, Prophet) and before the clock, still intro time: nothing steps, `rules.time_left` does not move.
- The **Deploy panel** (`CrusadeDeploy`, a Control over the field) holds at most `DEPLOY_SECONDS` (20 s, tune) with a visible countdown;
  **Ready** (button, Enter or Space) starts the clock at once; at 0 the current choice stands. The opening's any-key skip never skips the
  deploy **(my call)**: a key pressed to skip the pan must not throw away the deploy. Esc opens the pause menu and holds the countdown;
  leaving before the clock started forfeits nothing (the clock has not started, `game.gd:1852`), spends nothing, and the crusade stays at the
  gates.
- The player picks one **position** and any **works**. Each pick redraws ghost rings of our blocks and outlines of the works on the field
  (one batched layer, `WarMarks`), and the camera may pan freely. Our figures are placed (not walked) at the position when the clock starts,
  so the start is deterministic.
- **Default:** the last deploy this god used at this town (`GodSlot.deploy_last`), else `gate` with no works. The bots and the gate harness
  use `WarDeploy.DEFAULT` (`gate`, no works) or a scripted deploy (§7.1), never `deploy_last`.
- **Faith** for works is paid when the clock starts, in the same file write as `in_night` (`Game._on_clock_started`). A run with no god slot
  (dev, `--play` without a slot, behaviour_check, the bench) pays nothing **(my call: the gate proves the field, not the economy; the
  economy is unit-tested)**. Abandoning after the clock started refunds nothing (the night is lost as any abandoned night).

### 4.2 The three positions

Our blocks stand at the position's anchors (`WarDeploy.anchors(field, at)`: shieldwall centre and facing, archers, brawlers, Prophet,
veterans). Halcyon's host marches to `host_target(field, at, lane)`: the shieldwall's front less `HOST_STANDS_SHORT` (CW-P14), then the
late push (CW-P20) as today. The ram, the tower and the catapult keep their own roads whatever the position: **engines are the god's job
everywhere** (CW-P7 extended).

| Position | Where | What it gives | What it costs | Favours |
|---|---|---|---|---|
| **GATE** (default) | Today's line: shieldwall at x 31 across the road, archers 1.5 behind, veterans before it (CW-P8, CW-L6). | The wall at our back: the tower's landing squad lands within our archers' reach (§6.2); turned squads join the shieldwall where it stands (CW-W9). No number changes from today. | Halcyon has the whole field to march on: the longest time for their waves to form up, the latest first fight. | **Prevention** (ram, tower, gate): Decree, Dominion. |
| **FORD** | Shieldwall on the ford's east bank, centre (`STREAM_X + STREAM_W + FORD_LINE`, `ford_y`) facing west; archers and brawlers behind. | The crossing is 4 wide: Halcyon's blocks cross in column and bunch in the water. In the ford rect Halcyon walks at `WADE_PACE` x0.7 and strikes at `WADE_BLOW` x0.75 (tune). | The gate is 40 units behind: the tower lands unopposed, routed squads run far (CW-L5), crossbows on the west bank shoot across the water. | **Attrition and Destruction** at the choke: Ruin, Passage. |
| **HILL** | Shieldwall at the hill's south foot (`HILL_LINE` (9, -10.5), tune) facing the road; archers on the hill top (`HILL_ARCHERS` (9, -15.5)). | Archers on the hill reach `+HILL_REACH` (2.0, tune); bolts shot at figures on the hill strike at `UPHILL_BOLT` x0.75; Halcyon walks the hill at `UPHILL_PACE` x0.7. Priests and bearers pass beside the hill on the road. | The road to the gate is open beside the line: Halcyon's blocks wheel to assault the hill, the tower lands unopposed, the knights' north flank rides straight at the hill. | **Elimination and Decapitation**: Veil, Death. |

All anchors are tested clear of water, the wood, the camps, `WarFarm.solids()` and every road bend in all 72 layouts; if a farm solid
sits in a position's footprint the **anchor** moves (data), never the farm (a farm move would shift every crusade reference) **(my call)**.

### 4.3 Field works (Faith)

| Work | Price (tune) | Most | Where (`WarDeploy.work_spots(field, at)`) | What it does |
|---|---|---|---|---|
| **Stakes** | `STAKES_FAITH` 10 | 1 row | A row `STAKES_LEN` 6 long, `STAKES_AHEAD` 2.5 before the shieldwall's centre, across its front. | A Halcyon figure inside walks at x0.5. A mounted figure (H4 knight, H10 rider) entering takes `STAKE_HURT` 2.0 (a crusader blow, never a power death) and halts `STAKE_HALT` 1.5 s; the row is spent after `STAKE_USES` 6 mounted hits. The answer to riders and the knights' charge. |
| **Oil pots** | `OIL_FAITH` 8 each | 2 | Two spots on the engines' path in the position's reach (ford: both mouths of the ford; hill: the road below the hill; gate: the road before the line and the tower's dock at the wall). | A god cast whose aim lands within `OIL_LIGHT_R` 1.5 of a pot fires it: a `GroundFire` patch of `OIL_R` 2.5 for `OIL_SECONDS` 10. Its burn is **that cast's** (CW-W1: one ram/tower/catapult blow and one Champion wound per cast however many things burn); a ring spares crusaders in it (CW13); our host is spared (CW-W8). A burning patch under the siege tower counts as fire (two blows, §6.2). The answer to the tower and to bunched blocks; it gives every god a fire, never by itself (only a cast lights it). |
| **Barricade** | `BARRICADE_FAITH` 20 | 1 | Across the road (`BARRICADE_LEN` 5), on the stretch every engine path shares in that position. | Not a WalkGrid blocker (no path changes): figures cross it at x0.5. An engine (ram, tower) that reaches it stops and strikes it: `BARRICADE_STRIKES` 3 strikes at its own strike rate (the ram's 4 s: 12 s held), then rolls on. The answer to the ram's clock and the tower's. |

- Works are drawn in one batched layer (stakes and pots) plus one y-sorted node (barricade); greybox until the art lands (§10).
- Halcyon does not avoid works (no luck, no new pathing).
- The anti-goal is guarded by gate row `none_works`: all four works bought, no cast, at each position: **must lose** 3/3.

## 5. Consequences that carry over (U3)

| Consequence | Rule | Saved as (`GodSlot`) | Shown |
|---|---|---|---|
| **Veterans** | Kept as built (CW6, CW-F2): militia alive at a win, only the town's own, up to a third of the host (`CrusadeMuster.veteran_cap`), fight as Shieldwall Veterans in front of the shieldwall battalion. Lost on a loss (CW7). | `veterans` (exists) | Deploy: "Veterans: N (up to M)". Results: kept (exists). |
| **Fallen cost believers** | On a **won** crusade each militia figure killed (Halcyon's blades, stones, riders; the god's own powers never kill ours, CW-W8) costs `FALLEN_COST` (1, tune) believer of the town, never taking it below `Conquest.FALL_PERCENT` (a win never costs more than a loss would) **(my call)**. On a **lost** crusade nothing extra: the fall to 50% already counts them (no double cost) **(my call)**. Turned Halcyon squads and the risen do not count. The Prophet counts. | `believers` (exists) | Deploy: "Each who falls costs 1 believer of <town> (now P%)". Results: "N fell: -N believers (P% → Q%)". If the cost takes the town under 90%, CW2 calls off the far crusade and Results say "No crusade until <town> passes 90% again". |
| **Captured banners** | On a won crusade every Standard Bearer felled **or turned** (CW-W9) is a banner taken. They hang on the town's walls in the town scene, up to `TROPHY_SHOW` (6, tune) shown; the count keeps rising to `TROPHY_CAP` 99. A lost crusade takes none and takes none back **(my call)**. | `trophies` (town → int) | Results: "N Halcyon banners taken: they hang on <town>'s walls". Deploy: "Banners on your walls: N". |
| **The Champion's relic** | On a won crusade in which the Champion was felled, his relic goes to the God's Chamber. Each crusade's Champion is the first of `WarScenes.CHAMPIONS` this god has not felled (no draw); once all six are taken the field's own pick stands and no new relic comes **(my call)**. | `relics` (Champion ids) | Results: "Relic: <name>'s <relic> rests in your Chamber". Chamber: a relic shelf beside the trophy cups, one piece per relic, its name on hover. |
| **Escalation count** | Every crusade fought at a town (won, lost or abandoned) counts. | `crusades` (town → int) | §6.4. |
| **Last deploy** | The player's last deploy at that town, as the panel's default. | `deploy_last` (town → {at, works}) | Deploy. |

- All new keys load from an old save as empty (a missing key reads its default, like `crusade_at`), unknown towns and non-ints are dropped,
  unknown relic ids dropped, counts clamped (`trophies` 0-99, `crusades` 0-99). No version bump.
- Scripted and windowed runs write `user://test_*` only (memory `windowed-tests-own-save`).
- The town scene reads the count through a neutral `MissionDef.trophies` (0) that `GodNight.def_for()` sets for the played town; 0 draws
  nothing, so no town reference moves. Banners are added after every other decor piece, with no draw from any generator.

## 6. Halcyon escalates (U4)

### 6.1 Levels

- `level = 1 + crusades[town]` (§5). **(my call)** One tool at a time, then a mix of two:

| Level | Brings (the ram always) |
|---|---|
| 1 | nothing new (today's crusade) |
| 2 | **siege tower** |
| 3 | **catapult** |
| 4 | **riders** (cavalry flank from the side) |
| 5, 8, 11 ... | tower + catapult |
| 6, 9, 12 ... | catapult + riders |
| 7, 10, 13 ... | tower + riders |

- Never all three at once (frame budget, and a fourth job at once is too much) **(my call; open question Q2)**.
- **Base numbers stay.** Every tool's figures come out of Halcyon's footmen (H1), as the ram's crew and the guard do (CW-T1e); C, the shares and
  the H1-H9 rows do not change. Engines are not figures and do not count in C (CW-T1e). A tool comes only if at least `TOOL_FOOT_MIN` (16, tune)
  line footmen remain after its figures are taken; otherwise it is not brought, the second of a pair first. `CrusadeMuster` decides, and the
  World Map, Prepare and Deploy read the same answer, so what is shown is what comes. (The 8 v 24 minimum muster brings no tool.)

| Tool | Figures from the footmen |
|---|---|
| Siege tower | crew 4 (H8 row) + the load 8 (H1) |
| Catapult | crew 3 (H8 row) |
| Riders | 6 (new row H10) |

### 6.2 The siege tower

- Leaves camp with wave 2 (84 s) on the ram's road to the last bend, then its own leg to the dock (`TOWER_DOCK` (34.5, -7), tune) on the wall
  north of the gate. Rolls only with `CREW_MIN` 2 beside it; one fresh crew (`TOWER_NEW_CREWS` 1) after 20 s. Unhindered it docks at about
  `TOWER_ARRIVE` 205 s (tune).
- **Blows:** `TOWER_BLOWS` 3 power blows (one per cast, CW-W1); **fire counts two** (burn kind, a burning oil pot under it included) **(my call:
  it is wood)**. Wrecked: Halcyon's morale -`TOWER_WRECKED` (6, tune), it burns out where it stands. Melee never hurts it; the militia never pick
  its crew (CW-P7 extended).
- **Docked:** our morale -`TOWER_SHOCK` (10, tune); after `LAND_SECONDS` 6 its load (8) stands on the wall walk, a place only arrows and powers
  reach. Tag "UNBARRING 20..1" counts while at least `UNBAR_MIN` 3 of the load stand unbroken (a fled or discorded figure does not count); at 0
  the gate loses `UNBAR_BLOWS` 4 and the load climbs down into the town and leaves the field (not dead, not fled). One unbar per docking.
- Tag from leaving camp: "TOWER - WALL IN ~N s" (its ETA, edge-arrowed), then "UNBARRING N".
- **Position:** at the GATE our archers (reach 7, 1.5 behind the line at x 32.5) reach the wall walk and shoot the load; at the FORD and the HILL
  they do not: the tower is the god's.

### 6.3 The catapult

- Rolls from camp with wave 2 to its emplacement: the point on the road `CATAPULT_RANGE` (20, tune) back from our shieldwall's centre, moved
  back along the road until it is off the water and the ford. Crew 3 (`CREW_MIN` 2, one fresh crew after 20 s).
- From emplacement it throws every `CATAPULT_EVERY` (14 s, tune) at our battalion with the most living figures within `CATAPULT_REACH` 26: a
  ground shadow (`WarMarks`) `STONE_WARN` 2.5 s before, then a stone (`WarShots` STONE arc) lands: every figure of ours within `STONE_R` 1.6
  takes `STONE_HURT` 1.5 (a crusader blow: it kills, the god's spares do not apply). A stone on a barricade takes one of its strikes.
- **Blows:** `CATAPULT_BLOWS` 2 power blows wreck it (one per cast); Halcyon's morale -`CATAPULT_WRECKED` (4, tune). Melee never hurts it; the
  militia never pick its crew.
- **Turned crew (Dominion):** a crewman whispered turns the crew (as CW-W9b); a turned crew keeps throwing, **at Halcyon's densest block**
  **(my call: Manipulation's reward)**.
- Tag "CATAPULT - NEXT N" counting to each throw, edge-arrowed.

### 6.4 The riders (cavalry flank)

- `RIDERS` 6 light horse (new unit **H10 Halcyon Rider**: health 4.0, blow 0.8, melee, swing 0.8, pace 1.8; wedge style like H4; tune) ride
  in at `RIDERS_AT` (120 s, tune) from the map edge **opposite the knights' flank** (no new draw), down a lane at `RIDER_ENTRY_X` (22, tune)
  clear of the wood, the hill and our tents in all 72 layouts.
- They ride at our archers, then the Prophet (-25 morale if he falls), then our nearest block.
- One rider is the **captain** (carries the pennant): a whisper on him turns the riders' squad (as CW-W9; defection shock CW-W9c).
- **Telegraph:** 8 s before (`TELEGRAPH`, CW-M-3): horn, a dust plume at the edge, the banner "RIDERS ON THE <NORTH/SOUTH> EDGE" and an
  edge-arrowed tag "RIDERS 8..1" on the entry point.
- **Answers:** stakes (§4.3); the HILL (they ride the hill at `UPHILL_PACE`, the archers outrange); powers at the known entry.

### 6.5 Counterplay: every tool, every god (Tier 1 powers only; proven by the gate's level rows)

| God (Tier 1) | Siege tower | Catapult | Riders |
|---|---|---|---|
| Ruin (Smite, Ember) | Ember it (fire: two blows) then Smite: wrecked in two casts. | Smite it twice. | Ember the entry lane as they come; Smite the wedge once it bunches on stakes. |
| Death (Death Mark, Raise the Dead) | Mark its crew until it stands (no more than one fresh crew); Raise the fallen under the wall to fight the load. | Mark its crew (3). | Mark the captain; Raise the dead in their path. |
| Veil (Silent Doom, Blight) | Blight it (rot: a blow; Blight takes the tower and the catapult as targets as it takes the ram, CW21) and Silent Doom its crew. | Blight it twice, or Doom its crew. | Silent Doom the captain and the leaders; stakes and the HILL do the rest. |
| Passage (Skylift, Windfall) | Windfall oil in its path (a burning line: fire, two blows); lift the load off the wall back to camp. Lifting the tower is refused ("TOO HEAVY TO LIFT", CW21). | Lift the crew to the camp (it stands till they walk back); Windfall oil on it. | Lift the knot back to their edge. |
| Decree (Leaving Is Prohibited, Breathing Is Prohibited) | Hold the tower and its crew in the cell (it cannot roll, CW21), then take their breath. | Cell the crew: held crewmen cannot load (it stops). | Cell them at the entry point (known, tagged). |
| Dominion (Mind Whisper, Discord) | Whisper a crewman: the crew turns (CW-W9b); Discord the load: fled figures do not count for the unbar. | Whisper a crewman: the crew turns and throws at Halcyon. | Whisper the captain: the riders turn (CW-W9). |

Works for every god: oil (tower), stakes (riders), barricade (time). Positions: GATE answers the tower, HILL answers the riders.

### 6.6 What the player sees before (no hidden threat)

| Where | Shows |
|---|---|
| World Map, warned and besieged | Beside the crossed swords (CW-U3): a small glyph per tool (tower, catapult, riders), procedural like the swords. Plate line (short form): "Brings a siege tower" / "Brings a catapult and riders". The heading's full line and the hub: "Crusade marches on <town> in N nights - it brings a siege tower". |
| World Map, held | "Next crusade in N nights - brings a catapult". |
| Prepare (CW-U7) | New row BRINGS: "The ram and a siege tower (Halcyon's 2nd crusade here)". New row COST: "Each who falls costs 1 believer". |
| Deploy | "HALCYON BRINGS" with each tool's picture and its one-line answer in verbs: tower "Burn or break it before it reaches the wall"; catapult "Break it or its crew; watch for the shadow"; riders "They ride in from the <side> edge at 2:00; stakes and the hill blunt them". |
| Info Panel | `MissionInfo.CRUSADE` gains cards for the tower, the catapult, the riders and the works (shown only when present). |

## 7. Routes

### 7.1 Scripted deploys (bots and the gate)

`routes/crusade.gd` gains `deploy_for(type, level) -> Dictionary` (fixed table, no luck) **(tune per gate)**:

| God | Level 1 | Tower in the level | Catapult in the level | Riders in the level |
|---|---|---|---|---|
| Ruin | FORD, oil x2 | + nothing (Ember) | | + stakes |
| Death | HILL, stakes | + oil x1 | | |
| Veil | HILL, barricade | + oil x2 | | |
| Passage | FORD, barricade | | | + stakes |
| Decree | GATE, barricade | | | + stakes |
| Dominion | GATE, stakes | + oil x1 | | |

Cells left empty add nothing. Every deploy costs at most 46 Faith (not charged in the harness, §4.1). The **none** case always uses
`WarDeploy.DEFAULT` (GATE, no works); the **none_works** case buys every work at the forced position.

### 7.2 Playstyle coverage (the GDD's eight, updated)

| Playstyle | On the War Field | Gods proven |
|---|---|---|
| Destruction | Wreck the ram, the tower, the catapult; burn blocks bunched in the ford. | Ruin (FORD), Passage |
| Elimination | Bearers, priests, the Champion, the riders' captain, from the HILL. | Veil (HILL), Death (HILL) |
| Manipulation | Turned squads, ram crews, catapult crews that throw at Halcyon, turned riders. | Dominion (GATE), Passage (lifts) |
| Stealth | **Gap, by design** (CW26): open war has no witnesses. | none (accepted) |
| Sabotage | Rot the engines; oil pots a cast fires. | Veil, any god with oil |
| Containment | Cells on engines and crews at the gate; the barricade; the ford choke. | Decree (GATE), Passage |
| Chaos | Discord the tower's load, a block at the ford. | Dominion |
| Divine Patronage | The god's Faith buys the militia its works; the risen fight for us; the god-kill lift (CW12). | Death, every god through works |

## 8. Powers on the new objects (field rules; no new ability)

The Task-8 audit (`behaviour_check --scenario=crusade --case=probe`) gains targets: the tower (rolling, docked), its load on the wall, the
catapult, its crew, a rider, a lit and an unlit oil pot, the barricade, the stakes. Known rules:

| Power | Rule |
|---|---|
| Any killing power | One blow per cast on the tower (fire: two) and the catapult (CW-W1); never on the barricade or our works (ours). |
| Any cast | Fires an oil pot within `OIL_LIGHT_R` of its aim. |
| Ember, Blight | May take the tower and the catapult as their target (as the ram, CW21); Blight still refused away from an engine. |
| Skylift | Refused on the tower ("TOO HEAVY TO LIFT"); allowed on the catapult's crew and the load on the wall. The catapult itself: refused. |
| Leaving Is Prohibited | Holds the tower; a held crewman cannot load the catapult. |
| Mind Whisper | A crewman of the tower or the catapult turns the crew; the riders' captain turns the riders (CW-W9 pattern, success only, CW-W9d). |
| Discord | Load figures discorded do not count for the unbar. |

## 9. Numbers (every default is **tune**)

| Name | Default | Section |
|---|---|---|
| `BATTALION_SQUADS` | 3 | §3.2 |
| `BATTALION_STAGGER` | 28 s (was `WAVE_STAGGER` 14 per squad) | §3.2 |
| `BATTALION_BANNER_SCALE` | 1.5 | §3.2 |
| `DEPLOY_SECONDS` | 20 | §4.1 |
| `FORD_LINE` | 2.5 east of the stream's east bank | §4.2 |
| `HILL_LINE` / `HILL_ARCHERS` | (9, -10.5) / (9, -15.5) | §4.2 |
| `WADE_PACE` / `WADE_BLOW` | 0.7 / 0.75 | §4.2 |
| `HILL_REACH` / `UPHILL_BOLT` / `UPHILL_PACE` | +2.0 / 0.75 / 0.7 | §4.2 |
| `STAKES_FAITH` / `OIL_FAITH` / `BARRICADE_FAITH` | 10 / 8 each / 20 | §4.3 |
| `STAKES_LEN` / `STAKES_AHEAD` / `STAKE_HURT` / `STAKE_HALT` / `STAKE_USES` | 6 / 2.5 / 2.0 / 1.5 s / 6 | §4.3 |
| `OIL_LIGHT_R` / `OIL_R` / `OIL_SECONDS` | 1.5 / 2.5 / 10 s | §4.3 |
| `BARRICADE_LEN` / `BARRICADE_STRIKES` | 5 / 3 | §4.3 |
| `FALLEN_COST` | 1 believer per fallen militia figure (won crusades) | §5 |
| `TROPHY_SHOW` / `TROPHY_CAP` | 6 / 99 | §5 |
| `TOOL_FOOT_MIN` | 16 line footmen left | §6.1 |
| `TOWER_ARRIVE` / `TOWER_DOCK` / `TOWER_BLOWS` / `TOWER_NEW_CREWS` | 205 s / (34.5, -7) / 3 (fire 2) / 1 | §6.2 |
| `TOWER_SHOCK` / `TOWER_WRECKED` / `LAND_SECONDS` / `UNBAR_SECONDS` / `UNBAR_MIN` / `UNBAR_BLOWS` | 10 / 6 / 6 s / 20 s / 3 / 4 | §6.2 |
| `CATAPULT_RANGE` / `CATAPULT_REACH` / `CATAPULT_EVERY` / `STONE_WARN` | 20 / 26 / 14 s / 2.5 s | §6.3 |
| `STONE_R` / `STONE_HURT` / `CATAPULT_BLOWS` / `CATAPULT_WRECKED` | 1.6 / 1.5 / 2 / 4 | §6.3 |
| `RIDERS` / `RIDERS_AT` / `RIDER_ENTRY_X` | 6 / 120 s / 22 | §6.4 |
| H10 Halcyon Rider | health 4.0, blow 0.8, swing 0.8, pace 1.8, melee | §6.4 |

Tuning order when a gate row fails (memory `kak-mission-design-lessons`): the scripted policy and deploy first; then tool timings
(`*_ARRIVE`, `RIDERS_AT`, `CATAPULT_EVERY`); then tool strengths (`UNBAR_BLOWS`, `STONE_HURT`); then works and positions. Never C, the
shares or an H1-H9 row.

## 10. Art (PixelLab, the controller's parallel lane; budget under about 250 generations)

Quality bar (memory `art-director-quality`), written before any generation: silhouette reads at 1x at zoom 1; Halcyon pieces white and gold
with the gold sun-cross and **no key green** (CW29: the import refuses a Halcyon frame with any); our works plain wood and iron, no key green
either (works are not figures); light from the upper left; one facing drawn, mirrored by code where the ram does (`_faces_left`); clean motion,
no jitter; matches the troops' style: PixelLab standard mode, low top-down, medium shading, single black outline
(`KAK_Crusade_War_Troops.md`). Each sheet is reviewed at 1x and zoomed; weak clips get up to 2 re-rolls; each asset is reported ACCEPTED or
WEAK with the reason. Code never waits for art: every piece has a greybox stand-in first.

| # | Asset | Canvas / cell | Frames | Where it goes | Est. generations |
|---|---|---|---|---|---|
| A1 | Siege tower (white cloth, sun-cross, wheels, drawbridge up) | 64 x 64 object, one facing (east) | roll 6, docked (bridge down) 1, wrecked/burnt 1 | `assets/pixellab/war/` object sheet like the ram's (`WarTower`) | 20 |
| A2 | Catapult (mangonel, sun-cross cloth on the frame) | 48 x 48 object, one facing (east) | idle-loaded 1, throw 6, wrecked 1 | object sheet (`WarCatapult`) | 18 |
| A3 | Halcyon Rider (light horse, white surcoat, lance with a gold pennant) | 48 x 48, the war atlas (CW23) | idle, gallop, charge, death; two diagonals drawn, two mirrored | `make_people_atlas.py` war atlas, design `halcyon_rider` | 30 |
| A4 | Rider captain variant (taller pennant) | 48 x 48 | as A3 (edit of A3) | war atlas, design `halcyon_rider_captain` | 8 |
| A5 | Stakes row segment (sharpened timber) | 32 x 24 object, 2 variants | 1 | `WarFieldAtlas` | 10 |
| A6 | Oil pot (clay jar, rag) | 16 x 16 object | unlit 1, lit 1 (flames are code fire) | `WarFieldAtlas` | 8 |
| A7 | Barricade (carts and timber) | 48 x 32 object | whole 1, broken 1 | `WarFieldAtlas` | 10 |
| A8 | Captured Halcyon banner hung on a wall (torn, upside-down sun-cross) | 16 x 32, town scale, 3 variants (whole, torn, scorched) | 1 | town decor (Aldermere and Capital walls) | 15 |
| A9 | Six Champion relics (Aurelian's sun-helm, Benedict's hammer, Cassian's gilded lance-head, Eudora's white-road shield, Florian's noon gauntlet, Gratia's mercy veil) | 32 x 32 each, style from the Chamber painting's trophy cups (PixelLab style-from-reference) | 1 | `assets/chamber/life/relic_<id>`, the Chamber's wall layer | 30 |
| A10 | Tool glyphs for the World Map (tower, catapult, riders) | procedural first; PixelLab 16 x 16 UI only if the procedural read fails | 1 | World Map top layer | 0 (15 if needed) |
| — | Re-roll reserve (about 25%) | | | | 40 |
| | **Total** | | | | **about 189 (204 with A10 painted)** |

Not new art: crews and the load wear the footman design; battalion banners and stones, shadows, ghost rings are code-drawn; the oil fire is
`GroundFire`'s.

## 11. Frame budget (CW27 unchanged)

- Binding at the bench on a quiet machine with `--always-on-top`: battle median <= 110% of Aldermere's quiet bench on the same build, 1% low
  above 60 fps, draw calls no more than Aldermere's. DAY already reads 59-66 fps 1% low (polish F round 2): the round starts by profiling a DAY
  1% frame (spikes 14-21 ms) before adding anything.
- No new figures: every tool's figures come out of C; the cap stays 200.
- Each new layer's draw-call ceiling: battalion banners fewer than today's squad banners (one per block); works <= 3 draw calls (one batched
  layer + the barricade node); tower and catapult one node each, drawn from one sheet (as the ram); stones in `WarShots`, shadows and ghost rings
  in `WarMarks` (no new node); the deploy panel only exists before the clock.
- Bench rows: level 1 (regression against `ccf4eb42`), and the Capital muster with every work bought at levels 5, 6 and 7 (two tools each),
  `--bench-after=185`, DAY and NIGHT.

## 12. Structure

| Unit | File | Job |
|---|---|---|
| `WarBattalion` (new) | `src/game/war/war_battalion.gd` | Grouping (pure, static `group`), the shared lead and facing, member offsets, leaving. |
| `WarSquad` (extended) | `src/game/war/war_squad.gd` | `anchor`, `face_with` (neutral empty Callables); `in_battalion()`. |
| `WarBanners` (extended) | `src/game/war/war_banners.gd` | One banner per battalion. |
| `WarDeploy` (new, pure) | `src/game/war/war_deploy.gd` | Positions, anchors and host targets per layout, work spots, prices, `DEFAULT`, validation. |
| `WarWorks` (new) | `src/game/war/war_works.gd` | Placed works: stake, wade and uphill rules, oil ignition, barricade holds; one batched draw. |
| `WarTower` (new, `extends WarRam`) | `src/game/war/war_tower.gd` | Road to the dock, fire blows, docking, the load, the unbar. |
| `WarCatapult` (new, `extends DummyEnemy`) | `src/game/war/war_catapult.gd` | Emplacement, crew, throws, shadows, stones, blows, turned crew. |
| `WarUnits`, `WarFormation` (extended) | `war_units.gd`, `war_formation.gd` | H10 row, style, design and stand-in. |
| `CrusadeMuster` (extended) | `src/game/war/crusade_muster.gd` | `level`, `tools`, the footmen carve-out, new roles (`tower_crew`, `tower_load`, `cat_crew`, `riders`), `champion`. |
| `CrusadeBook` (extended) | `src/game/god/crusade_book.gd` | `level_of`, `tools_for`, tool words, relic names. |
| `Conquest`, `GodSlot`, `GodNight` (extended) | `conquest.gd`, `god_slot.gd`, `god_night.gd` | Fallen cost, banners, relics, counts, last deploy, works Faith; bank and forfeit. |
| `CrusadeDirector` (extended) | `crusade_director.gd` | Battalions in the muster, deploy apply, tools in the battle, tags, telegraphs, report fields. |
| `CrusadeDeploy` (new) | `src/game/ui/crusade_deploy.gd` | The deploy panel. |
| `Mission`, `Game` (extended) | `mission.gd`, `game.gd` | The deploy inside intro time; Faith paid at the clock start; `deploy_last` written. |
| Screens (extended) | `world_map.gd`, `hub_status.gd`, `prepare_screen.gd`, `results_screen.gd`, `mission_info.gd`, `crusade_info.gd` | Tool glyphs and words; Prepare rows; Results lines; Info cards. |
| Trophies and relics | `town_decor.gd` (+ `MissionDef.trophies`), `chamber_life.gd`, `god_chamber.gd` | Banners on the walls; the relic shelf. |
| Tools | `tools/dev/routes/crusade.gd`, `tools/dev/crusade_gate.sh`, `tools/dev/behaviour_check.gd` | Deploys, tool answers, `--deploy`, `--works`, `--crusade-level`, gate sets. |

## 13. Rulings (each goes into `docs/KAK_Crusade_War_Rulings.md` under "Crusade War 2")

Ruling: CW2-1 - (user) A battalion is up to three squads of one unit, one role and one wave under one banner, on both sides; Halcyon's line footmen and crossbows and our spears and archers form them.
Ruling: CW2-2 - A battalion is a grid of squads, not one bigger squad: each member keeps its slots, look, rout and turn; a member that routs, turns or is handed to a crew leaves it and does not rejoin.
Ruling: CW2-3 - A marching battalion is a column of its members one behind another; formed, holding or shooting it stands its members abreast; the offset between members is one figure gap.
Ruling: CW2-4 - Waves send battalions BATTALION_STAGGER (28 s) apart; one banner per battalion, members draw none.
Ruling: CW2-5 - (user) The deploy is intro time after the opening, at most 20 s, Ready starts the clock, the opening's any-key skip never skips it; leaving before the clock spends and forfeits nothing.
Ruling: CW2-6 - (user) Three positions, GATE (default, today's numbers), FORD and HILL, with the gains and costs of spec §4.2; engines are the god's job at every position (CW-P7 extended to every engine and crew).
Ruling: CW2-7 - Position anchors move to clear the farm's solids; the farm never moves for a position.
Ruling: CW2-8 - (user) Works are stakes (10 Faith), up to two oil pots (8 each) and a barricade (20), paid when the clock starts in the same write as `in_night`; a run with no god slot pays nothing; abandoning refunds nothing.
Ruling: CW2-9 - An oil pot fires only from a god cast aimed within 1.5; its burn is that cast's (CW-W1); a ring and CW-W8 apply.
Ruling: CW2-10 - The barricade is no WalkGrid blocker: figures cross it slowed, engines stop and strike it three times.
Ruling: CW2-11 - The bots' default deploy is GATE with no works; scripted deploys are the fixed table in `routes/crusade.gd`; the player's default is their last deploy at that town.
Ruling: CW2-12 - (user) Survivors stay veterans as CW6 and CW-F2 say; Deploy shows them.
Ruling: CW2-13 - (user) On a won crusade each militia figure killed costs one believer of the town, never below 50%; a lost crusade costs nothing beyond its fall.
Ruling: CW2-14 - (user) Every Standard Bearer felled or turned in a won crusade is a banner taken; they hang on the town's walls (six shown), added after every other decor piece; a loss takes none and none back.
Ruling: CW2-15 - (user) A won crusade whose Champion fell sends his relic to the God's Chamber; each crusade's Champion is the first of the six this god has not felled.
Ruling: CW2-16 - New `GodSlot` keys `crusades`, `trophies`, `relics`, `deploy_last` load empty from old saves, drop unknown towns and ids, clamp counts; no version bump.
Ruling: CW2-17 - (user) The level is one plus the crusades fought at that town (won, lost or abandoned): 2 tower, 3 catapult, 4 riders, then the pairs tower+catapult, catapult+riders, tower+riders in turn; never all three.
Ruling: CW2-18 - (user) Every tool's figures come from Halcyon's footmen; C, the shares and H1-H9 never change; a tool that would leave fewer than 16 line footmen is not brought, and every screen shows what the muster brings.
Ruling: CW2-19 - The tower takes 3 power blows (fire two), docks to cost our morale 10 and lands 8 on the wall walk, who unbar 4 gate blows after 20 s while 3 stand.
Ruling: CW2-20 - The catapult throws every 14 s at our largest block with a 2.5 s shadow; its stone is a crusader blow; 2 power blows wreck it; a turned crew throws at Halcyon.
Ruling: CW2-21 - The riders (6, H10) ride in at 120 s from the edge opposite the knights' flank, telegraphed 8 s ahead; their captain's turn turns them.
Ruling: CW2-22 - Gate sets: base (level 1, default deploy, both looks), positions (FORD and HILL forced, level 1), none_works (every position), and levels 2-7 (scripted deploys); position and level rows use DAY on odd seeds and NIGHT on even.

## 14. Open questions for the user (choices the user owns; every number above is a tunable default)

- **Q1. One tool per crusade, or cumulative?** Default: the 2nd crusade brings the tower, the 3rd the catapult alone, the 4th the riders alone,
  then pairs. Cumulative would be 2nd tower, 3rd tower + catapult, 4th all three.
- **Q2. The mix: pairs only, or all three from some crusade on?** Default: pairs only, in turn (frame budget and workload).
- **Q3. Does a lost crusade still advance Halcyon's level at that town?** Default: yes (every crusade fought counts). The other way: a loss
  steps it back one, so a struggling player is not pushed harder.
- **Q4. Fallen cost on a win: 1 believer per fallen figure, and may it take the town under 90%** (which calls off the next crusade until the
  town is back at 90%, CW2)? Default: yes to both.
- **Q5. Works last one battle, or stay built** at that town for the next crusade (bought once, kept until a loss)? Default: one battle.

## 15. Tests and proof

- Unit suites: battalion grouping (both musters, every rule of §3.2), battalion movement and leaving (headless), deploy anchors and work spots in
  all 72 layouts, works' rules, tower, catapult and riders headless (roads, docks, blows, fire two, unbar, throws, shadows, entry lanes),
  the muster carve-out and `TOOL_FOOT_MIN`, levels and `tools_for`, save round-trips and old saves for the four keys, fallen cost and its floor,
  banners and relics on bank and forfeit, Faith paid at the clock start (and not for a run with no slot, not before the clock), screens' words
  (verbs-only lint), town banners added last (no town reference moves), the relic shelf.
- Invariants: with the default deploy and level 1, the battle after Task 5 and Task 6 checksums exactly as after Task 2 (every
  `crusade_*` row unchanged by those tasks).
- Gate (`crusade_gate.sh`): base set 6/6 types both looks, none 6/6 lost, pooled median 150-240 s (CW-G2); positions FORD and HILL each 6/6 types
  >= 2/3, none lost 3/3; none_works lost 3/3 at each of the three positions; levels 2-7 each 6/6 types >= 2/3, none lost 3/3; idle <= 45 s
  everywhere; median judged only on the base set, reported for the others.
- References: the 42 base rows re-recorded once (Task 2), plus seed 1 of every new case (59 rows, §13 CW2-22 naming in the plan). No
  non-crusade row moves.
- Bench §11. Play-test launchers "Play - Crusade Deploy.bat" and "Play - Crusade Level N.bat" (memory `test-bat-files`).

## 16. Not in this step

- Orders after the clock starts; a deploy per battalion (the player places the host as a whole).
- Fortifications that persist between crusades (Q5 keeps them per battle unless the user says otherwise).
- Halcyon tools beyond the three; tools at a Tier other than the town's own.
- Per-town gatehouse skins; a painted camp.
- Tuning the Capital's crusade beyond the bench and the report.

## User answers (2026-12-16)

- **Q1, Q2 (escalation):** one tool per crusade (2nd: tower, 3rd: catapult, 4th: riders), then a rotating pair, never all three. As the spec's default.
- **Q3 (a lost crusade):** still raises Halcyon's level at that town. As default.
- **Q4 (fallen cost):** 1 believer per fallen militia figure on a win. It may drop the town under 90%, and the next crusade then waits until the town is back to 90%. As default.
- **Q5 (works):** last one battle only. As default.
