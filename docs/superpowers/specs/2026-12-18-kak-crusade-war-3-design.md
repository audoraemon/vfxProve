# KAK Crusade War 3: design

Date: 2026-12-18. Status: DRAFT for the controller's read. Branch `feat/crusade-war-3` (worktree `vfxProve-crusade`, from `origin/feat/staging`
`38f20bc9`: Crusade War 1, its polish round and Crusade War 2 with its review fixes).
Builds on: `docs/superpowers/specs/2026-12-16-kak-crusade-war-2-design.md` (**CW2 spec**), every ruling in `docs/KAK_Crusade_War_Rulings.md`
(CW1-CW33, CW-P*, CW-T*, CW-U*, CW-W*, CW-G*, CW-B*, CW-C1, CW-F*, CW-L1-L10, CW-M-1-7, CW-PB1-4, CW2-1-22, CW2-T*, CW2-R1-R10).

## Decisions 2026-12-18 (the user's words, verbatim as relayed by the controller; all final)

The user's play-test review of CW2 (their words, lightly edited):

1. "Some enemies' marching speed is too fast." I found charging squads run at Person.PANIC_SPEED (1.6x) on top of march pace (war_squad.gd ~line 260, war_battalion.gd ~line 206).
2. "Our troops are scattered and not in a war formation." When lines meet, each of our figures leaves its slot to chase its own foe.
3. "Improve the textures of all fields and water to higher detail, and add more detail objects so the field is not too plain." Today the ground is procedural palette painting baked once (war_field_floor.gd).
4. "We only have soldiers in front of the gate but none on the wall. Add archers on the wall: you wouldn't form archers in front of the gate."

The user's decisions (all final):

- Speed: foot squads march at a steady pace and charge at only about 1.2x for the last stretch. Riders keep a real gallop (they are cavalry). Check that nothing else (the Champion, crews, footmen catching up, figures dressing into slots) visibly outruns the block.
- Formation: "hold the line". Our host forms a shield line before the gate. The front rank fights; rear ranks wait in their slots and step up to fill gaps. Nobody chases. The line only bends or breaks (a broken line is a visible event). Design how Halcyon's side meets it so contact reads as two lines, not a brawl.
- Archers: ALL our archers (militia archers F2 and any of our ranged) stand on the wall walk above and beside the gate. Footmen hold the line below. Halcyon's siege tower, catapult and crossbows now matter against the wall archers (e.g. the catapult can hit the wall walk, the tower lands men on it, Halcyon crossbows shoot at the wall). The wall walk is already drawn about 72 px up for the tower's load (see war_tower.gd); reuse that. Decide what the deploy phase (war_deploy.gd, ford/hill positions) now does with archers.
- Field art: higher-detail ground and water textures, and many more detail objects on the field. Art source is PixelLab, art-directed (the user approved spending PixelLab credits). Specify the asset list (tiles/textures for meadow, trampled earth, road, forest floor, stream/ford water with animation if cheap, wet banks; objects such as rocks, bushes, broken carts, fences, graves, abandoned shields, siege debris, tents, haystacks, trees, reeds), sizes in the existing style (people are PixelLab size 16 on a 24 px canvas; large units use the 48 px war atlas in assets/pixellab/war), and how they plug into WarFieldFloor/WarFieldScenery without breaking the bake-once approach or the frame budget (Aldermere is the bench reference; crusade rows run at 57-79% of Aldermere frame time, draws 294-391). The art itself is produced by me (the controller) separately; your plan gives the art task an exact list, sizes, file paths and a written quality bar, and gives the code tasks placeholders so they don't wait for art.
- Plus my recommendations 1-3 (4-6 are a later round and out of scope: field conditions, aftermath scene, two fronts):
  - R1 Leftovers polish: lower the riders' lances (art); a walk cycle for the tower's load (art); move the town name plate (ALDERMERE plate) so it does not overlap riders; lift Passage's bot from 2/3 to 3/3 at the ford, hill and level 7 by fixing its scripted policy, not by tuning numbers; a quiet-machine bench of Capital level 7 DAY (1% low was 56.1 once).
  - R2 Named veterans: the best 3-5 veterans get a name, a rank pip and a kill count; they show in the deploy screen and the results, fight in the battle (visible marker), and can die for good. They are saved with the town's carry-over (see CW2's veterans in GodSlot / crusade marks). Deterministic names (seeded), no luck-based hidden losses (memory rule: no hidden losses; show deaths in results).
  - R3 Halcyon's commanders: each crusade's leader has a temperament told on the World Map before the battle and in the prepare/deploy screen. At least: Zealot (charges early), Siege-master (waits for his tools), Hunter (goes for War Priests and Standard Bearers). It changes Halcyon's tactics, not hidden numbers. Decide how the temperament is picked (deterministic per crusade, no repeat twice in a row) and how it combines with the CW2 tool-per-level rule.

Hard rules carried from the brief: the gate (`tools/dev/crusade_gate.sh`) keeps every god **3/3 in every set** (raised from CW2's 2/3 bar), doing
nothing loses everywhere, medians near today's 172-182 s; new gate rows for the commanders (each temperament x 6 gods) and for the wall archers; the
frame budget (CW27) holds; Halcyon's base numbers (C, the shares, H1-H10 rows, morale weights) never change; no march drum, no march loop.

Marks: **(user)** = the user decided it. **(my call)** = the designer's proposal, recorded as a `Ruling:` line in §14. **tune** = a default number
the gate, the bench or the play test may move (all collected in §11). **overrides X** = this ruling replaces ruling X (§14 lists them all).

## 0. Rules every KAK mission design meets (binding; the plan's gate checks each)

| Rule | How Crusade War 3 meets it |
|---|---|
| No waiting: timed waits <= 60 s; doing nothing loses; idle <= 45 s | No new timed wait. The Siege-master's hold (§8.3) ends at the first engine strike or after `SIEGE_WAIT` 30 s, whichever first, so the CW-P20 push still fires inside the 45 s idle bound. Doing nothing loses in every set, every commander: the ram still breaks the gate (engine crews stay power-only, CW-P7). |
| Stages, not timer seals | Nothing new is sealed. The commander's early charge, escort and hunt are on the field from the moment they start and tagged. |
| Opposition is work | Each temperament adds a different job (stop the early charge, break the escorted engines, guard the Prophet and the named veterans). Halcyon's crossbows now split to the two flanks at the gate (§5.5): two places to work, never one knot. |
| No luck | Speed caps, hold-the-line, wall slots, kill credit, veteran names, the commander's pick and every tactic are fixed functions of the field, the slot's seed and the town's crusade count. No new NightVariety draw. |
| No hidden losses | A broken line raises a banner and a cue (§3.4). A named veteran's fall raises a banner with his name; Results list every named veteran who fell and every new name and promotion (§7). The commander and what he will do are told on the World Map, Prepare and Deploy before the clock (§8.5). |
| Countdown tags | New tags: "EARLY CHARGE n" (Zealot), "ESCORT" on an escorted engine's guard block, "SIEGE HOLDS n" (Siege-master's wait), "HUNTERS" on the hunting party, edge-arrowed like CW2's tool tags. |
| Outcome goal, verb-only steps | Goal and the four steps unchanged (CW-F3). Commander and veteran words pass the `MissionVerbs` lint (no power named). |
| Three routes from 0:00 | Unchanged (ram, spirit, Champion). |
| Every god one proven route | Per god and per temperament, 3/3 on seeds 1-3 in every gate set (§10; the bar rises from CW2's 2/3). |
| Playstyle coverage | §9.2. |
| Clarity | Two lines that meet and hold; archers on the wall above the gate; one banner per block; named veterans carry rank pips. |

## 1. Intent

Crusade War 2 made the defence a campaign. Crusade War 3 makes the battle **look and behave like a battle**: blocks march at a steady pace and
close at a short charge; our host **holds a shield line** that bends or breaks but never dissolves into a brawl; our **archers shoot from the wall**,
where Halcyon's tower, catapult and crossbows can reach them; the field is **painted in real textures** and dressed with the litter of war; the
town's best veterans **earn names** that the player watches live or die; and each crusade is **led by a commander** whose temperament the player
reads before the battle and plays against.

Success: at zoom 1 two lines meet and hold, nobody runs faster than his block, archers line the wall, and the ground reads as a painted field;
every god wins against every temperament; the frame budget holds.

Non-goals: no new god power; no orders after the clock; no new Halcyon unit or stat; no field conditions, aftermath scene or second front
(R4-R6, a later round).

Anti-goals: a line that still scatters; a commander whose temperament is a hidden stat; a veteran who vanishes unseen; textures that tile in a
visible grid or cost frame time after load; archers that make doing nothing win.

## 2. What exists already (the code this builds on)

- **Speeds.** `DummyEnemy.WALK_SPEED` 0.6 u/s; `Person.PANIC_SPEED` 1.6, `FLEE_SPEED` 1.2 are speeds x `pace` (`Person._base_speed`, person.gd:1011):
  FIGHT runs at `FLEE_SPEED * pace`, a hurried POST at `PANIC_SPEED * pace`, a plain POST at `WALK_SPEED * pace`. Halcyon's body squads get
  `pace *= WAVE_PACE * 1.25` (wave 1, 2.5) or `WAVE_PACE` (wave 2, 2.0) at spawn (`crusade_director.gd:472`). A squad's lead
  (`WarSquad._advance` :246, `WarBattalion.step` :177) moves at `WALK_SPEED * slowest pace * MARCH_STEP (0.8)` on MARCH and
  `* PANIC_SPEED (1.6)` on CHARGE. Measured consequence for a wave-1 footman (pace 2.5): block march 1.2 u/s, block charge **2.4 u/s**, a figure
  fighting **3.0 u/s**, a figure hurrying to its slot (`CATCH_UP` 0.8 off) **4.0 u/s**. Ours (pace 1.0): march 0.48, hurry 1.6.
- **Slots.** `WarFormation` (styles, `slots`, `rank_of`, `BLOCK_GAP_X/Y`); `WarSquad._may_engage` (:507: front `engage` ranks fight, a foe within
  1.6 of a rear figure draws him out, CW-L2), `_dress` (:436: holes filled by the highest slot taking the nearest free slot), `_lock` (:273: a
  block figure within `LOCK_REACH` 1.0 of its slot is pulled onto it except in melee).
- **Blocks.** `WarBattalion` (CW2-1-4); `GROUPED` includes `F2:shoot` (our archers block).
- **Our host.** `CrusadeDirector._spawn_ours` (:602) places rows by `WarDeploy.anchors/place` (line, archers 1.5 behind, brawlers 2.5 behind,
  veterans `VET_FRONT` 1.8 before, Prophet 3 behind). Brawlers run out at 20 s at any squad within `BRAWL_REACH` 26 (`_stages`, `_nearest_squad_of`).
- **The wall walk.** `WarTower`: `SLOT_XS` [36.2, 36.9] (ground x), `WALK_H` 72 px (`Person.deck_h`), `DOCKED_Z` 1, `station()` (wrap_to +
  hold_ground + pace hold 0). `CrusadeDirector._on_wall` (x >= 35, |y - dock.y| <= 3.5). `WarSquad.stationed` (reap and count only).
- **Engines.** Catapult target `_stone_target` (largest block within 26), riders `_rider_goal` (archers, Prophet, nearest block), knights
  `_ride_knights` (gate: flank end; ford/hill: the archers' spot, CW2-T5c).
- **The ground.** `WarFieldFloor` bakes once into a SubViewport (`UPDATE_ONCE`): `paint_ground` (iso basis, 0.25-unit cells of palette colour:
  meadow, forest, hill, farmland, strips, lane, camps, road, stream, town cobbles) then `paint_detail` (screen pixels: crops, ~76 000 tufts,
  pebbles, flowers). One quad at runtime. Iso: one ground unit = 32 x 16 screen px (`Iso.BASIS`); the baked texture is about 5120 x 2560 px.
- **Props.** `WarFieldAtlas` (one 512 x 662 texture, 67 sprites, `tools/dev/make_warfield_atlas.py`); `WarFieldArt` draws batched `Bulk` layers
  (back, front, camp, wood, reeds, farm, dress) plus one sorted node per steading, haystack and tall dressing piece; `WarFieldScenery` (pure edge
  props), `WarFarm` (fields, strips, `solids()` blockers kept 0.8 clear of roads, starts, ford, gate, line; CW-PB1).
- **The plate.** `WarFieldArt._draw_gate` draws the town name 104 x 22 at `WALL_H + 62` px above the gate (war_field_art.gd:306).
- **Veterans.** `GodSlot.veterans` (town -> int), `Conquest.hold` (cap a third of the host), F4 squad role `gate` at `anchors.veterans`.
- **Gate.** `crusade_gate.sh` sets base, pos, works, lv (CW2-T10b-d); the last judge (task-12-judge.txt): base median 182, pos 172/175, lv
  175-179; Passage 2/3 at pos:ford (seed 1 routed 57 s), pos:hill (seed 3 routed 147 s), lv:7 (seed 1 routed 149 s): **all three losses are our
  host routing**, not the gate.

## 3. Speed and the line

### 3.1 One pace model **(user; numbers my call)**

A new pure `WarPace` holds every speed the War Field uses, in units a second, and `WarSquad`/`WarBattalion` read it. The march speeds of today
stay (they set the battle's clock and the 172-182 s medians); the charge and every figure's catch-up come down.

| Who | Today | CW3 | Rule |
|---|---|---|---|
| Block / squad lead on MARCH | `0.6 x pace x 0.8` | unchanged | the steady pace |
| Lead on CHARGE (foot) | `0.6 x pace x 1.6`, the whole way | march speed until within `CHARGE_STRETCH` 6 of the charge point, then x `CHARGE_MULT` **1.2** | (user) |
| Lead on CHARGE (mounted: H4 knights, H9 Champion, H10 riders) | x1.6 | x `GALLOP_MULT` 1.6 (unchanged), the whole way | (user) cavalry gallop |
| A figure going to its slot (any foot squad) | walk, or `PANIC_SPEED x pace` past 0.8 | at most `DRESS_CAP` 1.15 x its lead's current speed (never under `DRESS_MIN` 0.5 u/s, so a standing block still dresses) | nobody outruns the block |
| A figure fighting (foot) | `FLEE_SPEED x pace` (wave 1: 3.0) | at most `CONTACT_CAP` 1.0 x its squad's march speed | contact is a step, not a sprint |
| A crew to its engine | `PANIC_SPEED x pace` | at most `CREW_CAP` 1.25 x the engine's road speed, or the crew's own walk when farther than 3 | crews walk with the ram |
| A routed squad's figures | `PANIC_SPEED x pace` | `ROUT_MULT` 1.3 x the squad's march speed | a visible run, not a sprint |
| Fear from a power (PANIC, FLEE minds set by powers) | as the power says | unchanged | the god's effect, not the block's |

- Mechanism **(my call)**: a neutral `Person.speed_cap` (units a second, `INF` default) applied last in `Person._mind_speed()`; the War Field sets it
  per figure each look through `WarSquad` (the only writer). `INF` everywhere else: no non-crusade reference moves.
- Tested by an audit (§12): over a full headless battle at levels 1, 5 and 7, every living foot figure of a block never exceeds `1.2 x` its lead's
  speed over any 1 s window, except while routed (`<= ROUT_MULT x march`) or in a power's panic; mounted figures `<= GALLOP_MULT x` theirs; the
  Champion and crews checked the same way.

### 3.2 Hold the line: ours **(user; mechanism my call)**

Our footmen (spears F1, veterans F4) stand as **one shield line**: the veterans' squad is the centre of the front rank (CW-L6's "a rank before"
becomes "the front rank's centre", **overrides CW-L6**), the spear block's two ranks behind and beside it.

- **The front rank fights; the rear waits.** A new squad flag `hold_line` (ours: true for the line block and the veterans): rank 0 fights; rank 1
  of the spears strikes **from its slot** at a foe within its own reach (0.9: spears over the shoulder) and never steps out; every rank behind only
  waits. The CW-L2 clause "a foe at a rear figure's own blade still draws him out" no longer applies to a `hold_line` squad (**overrides CW-L2 for
  our line**).
- **Nobody chases.** A neutral `Person.leash` (`{at, r}`; none by default): a leashed fighter strikes only foes within his reach from a point within
  `r` of `at`, never paths farther, and returns to `at` when his foe leaves. Ours: `LEASH_OURS` 0.5 round the slot.
- **Step up.** A hole in the front rank is filled **by the figure behind it in the same file** first, then by the nearest rear figure (`_dress`
  gains a file-major fill for `hold_line`), walking at `DRESS_CAP`. With no rear left the line shortens from its ends (centre-out slots), which is
  the "close up" a player sees.
- **Bend.** A front file whose figure faces `BEND_PRESS` 2 or more foes within reach steps its file back `BEND_STEP` 0.3 a look, at most `BEND_MAX`
  1.2; it eases forward again 0.3 a look when the pressure goes. The line visibly bows where it is pushed. Bend is drawing and slots only: no
  number of the fight changes.
- **Break (a visible event).** A member squad breaks as CW-L5 says (half its living fled). New: the director raises `BANNER_LINE_BREAKS`
  "THE LINE BREAKS ON THE LEFT / IN THE CENTRE / ON THE RIGHT" (from the member's place in the block), cues `WarSound.LINE_BREAKS` (an existing
  one-shot), shakes the view as a ram blow does (CW-M-5 rules: real play only, CW-M-2), and the block closes up centred (CW2-2). A rallied member
  returns to the line as a plain squad behind the block's end (no rejoin, CW2-2). Our morale is untouched by the event itself (the flight already
  counts, CW-W4).

### 3.3 Hold the line: how Halcyon meets it **(my call)**

Contact must read as **two lines**:

- Halcyon's foot blocks (H1, H2) and plain squads end every march and charge **in LINE facing our front**, their lead set so their front rank
  stands `CONTACT_GAP` 0.9 (one reach) before our front rank (`_front_point` gains the gap; today a charge aims 2.0 inside our line). Arrived,
  they take the new order **PRESS**: hold that spot formed, front rank fights from its slot, rear waits (Halcyon's `hold_line` with `LEASH_THEIRS`
  0.8: an attacker leans in a little more). Pikes (engage 2) strike two deep from their slots.
- The late push (CW-P20) and every route keep their triggers; only their end point (contact, not inside) and the PRESS order are new
  (**overrides the CW-P20 end point**).
- **Loose units stay loose but do not mix.** Flagellants (H5, all fight, fearless) charge as a mob and stop at contact on a loose front (leash 1.2);
  our brawlers (F3) become the **flank guard**: they stand behind each end of our line in two halves and go out only at a foe within
  `FLANK_REACH` 5 of their post (a block turning our end, a knight wedge, riders), then return. The 20 s run-out at anything within 26 is gone
  (**overrides CW-P10's brawler stage and CW-P14's `BRAWL_REACH` rule**).
- Knights and riders (wedges) charge at their target and fight as a wedge (`engage` 2); they are mounted, so the gallop stays.
- Turned squads (CW-W9) stand as a block at the line's end they are nearest, `hold_line` true, facing the foe.

### 3.4 What the player sees

Two lines a reach apart, the front ranks trading blows, the ranks behind still, a file stepping up where a man falls, the line bowing where a
block presses, and, when it goes, a banner naming where it broke. Dust and banners as today.

## 4. The ground and the field's dressing (art in §13)

### 4.1 Textures baked once **(user; mechanism my call)**

The bake stays one render (`SubViewport` `UPDATE_ONCE`), one quad at runtime. Inside it, the palette cells give way to textures:

1. **Zone map (CPU, once).** `WarFieldFloor.zone_map() -> Image` at one texel per 0.25-unit cell over `area()` (416 x 256 texels): R = terrain id
   (`WarFieldTerrain.T_*`, from today's `zone()`, plus HILL, BANK and ROAD which `zone()` folds), G = wear (`lane()`), B = edge noise. Pure and
   deterministic per layout: a headless test reads it.
2. **Terrain quad (GPU, once).** A `TerrainPaint` node, first child of the bake viewport, draws one screen-space quad with
   `war_field_terrain.gdshader`: for each pixel it maps screen to ground (inverse `Iso.BASIS`), reads the zone map at the cell and its neighbours
   with a dither from B (ragged edges as today's noise), and samples that terrain's **swatch** at the screen position modulo the swatch size. Wear
   mixes meadow and trampled earth by a dithered threshold (the lane fades as today). NIGHT tones the crop swatches by `CROP_NIGHT` as today.
3. **Strokes (iso, as today).** `GroundPaint` keeps only what a texture cannot place: the road's ruts, the stream's bank lines and pebbles, the
   ford's stepping stones, the fires' scorch, the field verges. The full-cell palette fills (`_meadow`, `_forest_floor`, `_hill`, `_farmland`,
   `_strips`, `_lane`, `_camps` fill, `_road_paint` fill) run only when `WarFieldTerrain.ready()` is false (no swatch file): the CW2 look is the
   fallback, byte for byte.
4. **Detail (screen pixels).** `paint_detail` keeps crops' stalks and thins the tufts (`DETAIL_COUNT` 76 000 -> `DETAIL_TEXTURED` 24 000, tune):
   the textures carry the grass now.
5. **Baked decals.** A new `DecalPaint` (screen pixels, last child) stamps the flat dressing (§4.3 "baked") from `WarFieldAtlas` into the bake.

- **Swatches.** Each terrain's swatch is a screen-space periodic rectangle, `SWATCH` 256 x 128 px, assembled offline from PixelLab 64 x 32
  isometric floor tiles (2 x 2 ground units each) laid on the iso lattice: the lattice's period is 64 x 32, so a 256 x 128 rectangle holds 32
  diamonds whose variants are picked by a fixed hash, and repeats seamlessly. One atlas `assets/pixellab/warfield/terrain/swatches.png`
  (+ `swatches.json`: terrain -> rect), packed by `tools/dev/make_warfield_terrain.py`. Placeholder swatches come from the same tool's
  `--placeholder` mode (today's palettes noise-quantised), so the code path runs from day one and the art replaces files of the same names.
- **Water moves, cheaply.** The stream (both halves, not the ford) gets one overlay node above the ground quad: `WarFieldWater`, one quad per stream
  piece in one draw, `war_field_water.gdshader` scrolling the water swatch `WATER_FLOW` 6 px a second along the stream and adding two sparse glint
  rows. The baked water under it is the still fallback. Off in headless; on `Impact`-independent (drawing only). One draw call.
- **Load time.** The bake adds one quad and the zone map; measured in the bench task, budget `+150 ms` at load (tune).

### 4.2 Many more things on the field **(user; placement my call)**

`WarFieldDressing` (new, pure, like `WarFieldScenery` and `WarFarm`): every piece is `{set, at, layer}`, a function of the field only (hashes of the
place; no draw). Three layers:

| Layer | What | Drawn | Walk | Budget |
|---|---|---|---|---|
| **baked** | flat things lying on the ground: abandoned shields, dropped spears and arrows, helmets, old bones, puddles and mud, scorched patches, cart tracks, grass clumps, small stones, flower patches | into the bake (DecalPaint) | walked over | `BAKED_MAX` 600 stamps; zero runtime cost |
| **low** | short standing things, at most `LOW_PX` 12 px above their foot: stumps, small rocks, reed clumps on the banks, grave mounds, broken fence rails lying down, a dropped standard pole | one `Bulk` layer under every figure (`BACK_Z`) | walked over (no blocker) | `LOW_MAX` 160 sprites, one draw |
| **tall** | broken carts, standing fences, boulders, big bushes, ruined tents, haystacks, lone and dead trees, grave-marker clusters, siege debris (a broken ladder stack, a wrecked old engine) | one sorted `Bulk` node each, from the one atlas | **WalkGrid blockers** (`WarFieldDressing.solids()` appended to `WarFieldCity.blockers()` after `WarFarm.solids()`) | `TALL_MAX` 24 nodes |

- **Where (binding, tested in all 72 layouts):** baked anywhere off water and cobbles (the lane gets the war litter: shields, spears, bones, with
  `LANE_LITTER` 1.6 x the meadow's density); low off the road (0.9), the ford and the deploy anchors' slot footprints (0.6); tall pieces off the
  battle lane (`lane() < 0.15`), at least 0.8 clear of every road bend, knight line, squad start, rider lane, tool road, catapult emplacement, work
  spot, deploy anchor footprint (all three positions, both musters), the stream and ford, our tents and the camp, and never east of
  `WarFieldScenery.EAST_LIMIT` (33). If a spot fails, the piece is dropped (data), never the road or a layout moved **(my call, as CW2-7)**.
- **What it reads as:** an old battlefield and a working countryside: graves by the hill and the wood's edge, a wrecked cart by the road's bend,
  broken fences along the fields, abandoned and torn tents near our camps, a siege-debris heap by Halcyon's camp, lone trees and boulders in the
  meadows away from the lane.
- The edge (`WarFieldScenery`) gains the new trees and rocks in its rows (data only) and the banks gain reed clumps on **both** edges of the stream
  (today only the west), each on solid water or the bank's first 0.3 (no walkable cell blocked).
- **Stand-ins.** Until the art lands, every new set name maps to an existing atlas sprite (`WarFieldDressing.STAND_IN`, e.g. `cart_broken` ->
  `cart_1`, `boulder_*` -> `rock_3`, `tent_ruined_*` -> `militia_tent_b`, `shield_*` -> `debris_*`, `grave_*` -> `signpost`); `WarFieldAtlas.draw`
  falls back through it, so the layout, the blockers and the draw counts are right before the art exists.

### 4.3 The town's name plate (R1) **(my call)**

The plate moves from 62 px above the wall's top onto the **gatehouse lintel**: `PLATE_LIFT` 30 px above the gate's foot, 76 x 14, font 10, in the
gate node (it sorts with the gate, so a rider or a figure in front of the gate draws over it). Measured in a capture against the riders' lane and
the wall archers; if it still overlaps the wall archers above the gate the archers' slots above the gate step 0.4 outward (data).

## 5. Archers on the wall (user)

### 5.1 The wall walk

`WarWallWalk` (new, pure): the wall walk as a strip of slots on the curtain beside and above the gate, ground x `FRONT_X` 36.2 and `BACK_X` 36.9
(the tower load's numbers, `WarTower.SLOT_XS`), drawn `deck_h` = `WALK_H` 72 px up (the tower's number) at `z_index` 1 like the load.

- Slots: y = +-3.0 to +-11.0 in steps of 1.0 on both sides of the gate, a front and a back rank, skipping any slot within 0.6 of a wall tower's
  front corner (`WarFieldArt.TOWER_Y` -4.4, 6.8): 16 front slots and 16 back. Filled front rank first, nearest the gate first, north and south in
  turn (Aldermere's 10 archers: five a side; the Capital's 12-13 likewise).
- A slot's `deck_h` may differ per span (the gatehouse is taller than the curtain): `WarWallWalk.deck_h(y)` is a table measured against the art in
  the task's captures (default 72 everywhere).
- Figures on the walk are set down (`WarTower.station` pattern: `wrap_to`, `hold_ground`, pace held 0); the wall stays solid in the WalkGrid; no
  path is ever planned on it. Moves along the walk (giving way, §5.4) are the director's (`ground_pos` glide at `DECK_PACE` 0.8 u/s), with the walk
  clip shown (§5.7).

### 5.2 Our archers

- Every F2 figure (and any of our ranged, now only F2) is placed on the wall walk at the start, **at every deploy position** **(my call)**. The
  archers are no longer a block: `F2:shoot` leaves `WarBattalion.GROUPED` (**overrides CW2-1 for our archers, CW-P5, CW-P8's archer rank and
  CW-L9's "one loose line"**). They form two `perched` squads, north and south.
- `WarSquad.perched` (new, neutral false): a stationed squad that **does pick foes** within its figures' reach and shoots without moving; it never
  dresses by path.
- Reach from the wall: `WALL_REACH_BONUS` +3.0 (reach 10 from x 36.2: the contact in front of the gate line at x ~28.5 and the flanks; tune).
- Who they shoot, in order (`_prefer_wall_archer`): a landed tower load figure, a crossbowman, a rider or knight within reach, then the nearest
  foe in contact with our line. Engine crews stay skipped (CW-P7, CW2-T6d unchanged).
- Bolts and stones that reach them (§5.4, §5.5) hurt them; their deaths count for our morale as any militia death.

### 5.3 The deploy and the archers **(my call)**

The deploy positions now place **the footmen only**; the archers are always on the wall.

| Position | What changes |
|---|---|
| **GATE** | The wall archers shoot over the line into the contact: the line's best support. Words: "Archers shoot from the wall over your line." |
| **FORD** | Unchanged perks (wade). Cost line gains: "Your archers stay on the wall, far behind the line." |
| **HILL** | The archers no longer stand on the hill top (HILL_ARCHERS and `HILL_REACH` are gone). The **line stands on the hill's south crest** (`HILL_LINE` moves from (9, -10.5) to (9, -12.6), inside `WarField.HILL`'s south edge) facing the road; **every** Halcyon blow at a figure on the hill keeps `UPHILL_BLOW` 0.75 (was bolts only) and climbing keeps `UPHILL_PACE` 0.7. Words: gives "Hold the crest: foes climb slowly and strike weaker uphill"; costs "Your archers stay on the wall, far behind the line" (**overrides CW2-6's hill row and CW2 §4.2 HILL numbers**). |

Ghosts (CW2-T7e) draw the archers' slots on the wall at every position. The bots' scripted deploys (`deploy_for`) keep their table; the gate proves
them again (§10).

### 5.4 What Halcyon does to the wall archers (user)

- **The tower lands men on it.** When the tower docks (dock y -9.2), archers on north slots within `GIVE_WAY` 2.4 of the dock move along the walk
  toward the gate to the nearest free slots (back rank if the front is full) before the load lands. The landed load stands on its slots as CW2
  (and unbars, CW2-19). New **deck melee**: each look, a load figure and an archer on the walk within `DECK_REACH` 1.1 of each other trade blows
  (the director calls `hurt` with the unit's blow at its swing rate; no path, no Person fight). The archers' first target is the load
  (§5.2). So the tower costs the north archers' fire at the line, kills the ones next to it, and still unbars.
- **The catapult hits the wall walk.** The stone rota (**overrides CW2-20's target and CW2-T6h**): while archers stand on the walk within
  `CATAPULT_REACH`, every second throw (`WALL_EVERY` 2, the first throw included) falls on the wall side with the most living archers, aimed at the
  archer nearest that side's middle; the other throws keep CW2's largest block. A stone on the walk hurts deck figures within `STONE_R` as on the
  ground (both sides' deck figures: a stone among the landed load hurts them too). Banner the first time: "THE CATAPULT TURNS ON THE WALL".
- **Crossbows shoot the wall.** At the GATE position Halcyon's crossbow block splits at its last waypoint into its squads; they stand at the two
  `FLANK_SHOT` points (31.5, +-12.8) (beside the line's ends, clear of our tents, the rider lane and the farm; tested in 72 layouts) and prefer the
  wall archers (then the line's end figures). A bolt at a figure on the walk keeps `WALL_COVER` 0.6 (the merlons). At the FORD and the HILL the
  crossbows shoot our line from 7 as in CW2. The flank guard (§3.3) answers a crossbow stand within its reach.
- **Riders and knights.** The archers are out of their reach, so the riders ride at **our Prophet**, then the rear rank of our line's nearer end,
  then our nearest block (**overrides CW2-21's "ride at our archers"**). The knights' charge at the ford and the hill ends at the line's nearer end
  instead of the archers' spot (**overrides CW2-T5c's knights clause**); at the gate as today.
- **The ram** at the gate stands under the archers, but its crew stays skipped (CW-P7): only powers stop engines, so doing nothing still loses.

### 5.5 Numbers that do not move

No Halcyon number changes (C, shares, H1-H10, morale weights). The archers' unit row (F2) is unchanged; their reach bonus and the wall's cover are
position perks like the ford's and the hill's (CW2-6 pattern).

### 5.6 Frame budget

The archers were already figures; perched squads look less often than dressing squads (no dress pass). Deck figures keep one draw each as today.

### 5.7 The load's and the archers' walk on the deck (R1) **(my call)**

A figure moved by the director's glide (the tower's ramp, the wall walk) shows its walk clip: a neutral `Person.walk_anim_until` (seconds; 0
default) that `Person` reads before choosing idle. The art lane only re-rolls if the footman's and archer's existing walk clips read wrong at deck
height (asset A-R2, optional).

## 6. Leftovers (R1)

| Item | Design |
|---|---|
| Riders' lances | Art: the riders' gallop and charge clips with the lance couched, point forward and down (about 20 degrees below level) instead of upright (A-R1). Code: none (same sheet names and cells). |
| Tower load walk cycle | §5.7 (code); art optional (A-R2). |
| Name plate | §4.3. |
| Passage to 3/3 at pos:ford, pos:hill, lv:7 | All three CW2 losses are our host routing (57 s at the ford, 147 s on the hill, 149 s at level 7). Fix the **scripted policy only** (`routes/crusade.gd act_passage/tools_passage`), on the CW3 tree (hold-the-line and the wall archers change these fights): trace the three runs, then (expected, to confirm by trace) (a) never set lifted marks down "into our spears" when our line is narrow (ford span 3.6) or our spirit is under 60%: set them down in the stream or back at their camp; (b) when our spirit falls under 50% spend Windfall oil on the knot pressing our line, before waiting for the knights (the CW-L9 knights window yields to a breaking line). No Halcyon number, no deploy cell changed unless the trace shows the deploy is the cause (then a ruling). |
| Capital level 7 DAY bench | Quiet machine, plugged in, `--always-on-top`, three runs, median judged (CW2-T12b); profile first if the 1% low stays under 60 fps. |

## 7. Named veterans (R2)

### 7.1 Data **(my call)**

- `GodSlot.named` (new key): town -> Array of `{"id": int, "kills": int, "battles": int}`, at most `NAMED_MAX` 5 per town, never more than
  `veterans[town]`; `GodSlot.named_serial` (town -> int, the next id). Loaded empty from old saves; unknown towns dropped; ids unique; kills clamped
  0-999, battles 0-99; a list longer than the town's veterans is cut from the end. No version bump (CW2-16 pattern).
- **Names are never stored**: `CrusadeBook.veteran_name(seed, town, id)` builds "<given> <epithet>" from two fixed lists (`VET_GIVEN` 24,
  `VET_EPITHET` 24) by `hash([seed, town, id, "vet"])`, stepping to the next given name while it equals a living named veteran's in that town.
- **Rank** is derived: pips = 1 + (battles >= 3) + (kills >= 12); titles "Sworn" (1), "Sergeant" (2), "Captain" (3).

### 7.2 Who earns a name **(my call)**

- Kill credit: each look a `WarSquad` notes which foe each fighting figure of ours is on; a foe that dies between two looks credits a kill to the
  figure that was on him (if two were, the lower slot). Arrows count for archers the same way. Deterministic (no draw), headless-testable.
- At a **won** crusade (after the fallen's cost and the veterans' cap, CW2-R7): named veterans who survived get `battles + 1` and their kills
  added; then free places (up to `NAMED_MAX`) go to the surviving militia of this town (the turned and the risen never) with at least
  `NAME_KILLS` 3 kills, most kills first, then lower slot; if that leaves fewer than `NAMED_MIN` 3 named and the town keeps at least 3 veterans, the
  next best survivors by kills fill to 3. New names come out of the veteran count, not on top of it.
- Archers can be named (the wall's best shots); in battle a named archer stands on the wall, a named footman in the front rank.

### 7.3 In battle

- Named veterans fight as **F4 veterans** in the front rank's centre (a named archer as an F2 on the wall). `muster.named` (ids) rides on the
  muster; the director gives those figures `named_id`.
- **Marker:** gold rank pips (1-3) over the head and a thin god-colour pennant, drawn in `WarMarks`' batched layer (no node, no draw call); the
  HUD's strip names the living named veterans under OUR PROPHET ("Aldric the Stubborn, Sergeant, 9").
- **Death:** a banner "<NAME> FALLS" and the `town_horn` low cue (existing). Gone for good: removed at the bank.
- The Hunter (§8.3) hunts them.

### 7.4 Shown (no hidden losses)

| Where | Shows |
|---|---|
| Deploy "YOUR HOST" | Up to five lines: pips, name, rank title, kills, battles. "Named veterans fight in the front rank." |
| Prepare (CW-U7) | Row NAMED: "Aldric the Stubborn, Maud Ironhand (+1 more)". |
| Results (won) | "Fell: Aldric the Stubborn (9 kills, 3 battles)" per named death; "Named: Joss Greyhand (4 kills)" per new name; "Rises to Sergeant: Maud Ironhand" per promotion; kills this battle beside each survivor. |
| Results (lost / abandoned) | "Lost with the veterans: <names>" (CW7: veterans are lost). |

## 8. Halcyon's commanders (R3)

### 8.1 Temperaments **(user: three named; a fourth, the Marshal, my call)**

| Temperament | Tells the player (verbs only) | Tactics (orders and timings only; no number of any figure changes) | Tag |
|---|---|---|---|
| **Marshal** | "He fights by the book." | CW2's battle as it is. The first crusade at every town is the Marshal's. | none |
| **Zealot** | "He charges early: stakes and a held line blunt him." | Wave 2 leaves `ZEALOT_EARLY` 14 s sooner (70 s; its telegraph moves with it); his blocks do not halt short (`HOST_STANDS_SHORT` 3.5 -> contact) and take PRESS at once; the flagellants lead each wave; the late push waits `ZEALOT_PUSH` 10 s, not 20. | "EARLY CHARGE n" on each block 10 s before it charges |
| **Siege-master** | "He waits for his engines: break them and his host stands idle." | The first footman block of wave 1 escorts the ram (GUARD at its pace, `ESCORT_OFFSET` 2.5 beside it) and the first of wave 2 the tower (or the catapult); his other blocks halt at `SIEGE_SHORT` 9 before our line until an engine strikes (a ram blow on the gate, the tower docking, the catapult's second stone) or `SIEGE_WAIT` 30 s pass, then push; the catapult throws at the wall on every throw while archers stand there; his crossbows always take the flank stands. | "ESCORT" on escort blocks; "SIEGE HOLDS n" while his host waits |
| **Hunter** | "He hunts your leaders: guard the Prophet and your named veterans." | The knights, the riders and the vanguard (flagellants) are the hunting party: their charge points are the Prophet, then the named veterans by rank, then CW2's targets; his crossbows prefer the Prophet and named veterans in reach; the guard leaves the Champion to join the hunt at wave 3 (the Champion still has his priest). | "HUNTERS" on the party, with the target's name |

- The temperament changes **orders, targets and stage times**, never health, blows, reach, paces, counts or morale weights (user: "not hidden
  numbers"). The Zealot's earlier wave 2 and the Siege-master's wait are stage times, shown in tags before they happen.
- **"Goes for War Priests and Standard Bearers"**: those are Halcyon's own officers. Read as "goes for **our** leaders" (the Prophet and the named
  veterans, our side's officers). Flagged for the user (§15).

### 8.2 How the temperament is picked **(my call)**

- `CrusadeBook.commander_for(seed, town, n)` with `n = crusades[town]` (the count before this crusade): `n == 0` -> Marshal; otherwise the
  temperaments other than crusade `n - 1`'s, in a fixed order, indexed by `hash([seed, town, n, "commander"]) % 3`. Computed by walking `n` up from
  0, so it needs no saved key and never repeats twice in a row. A commander's **name** comes from a per-temperament list of four by the same hash.
- Dev runs, the bench and the base gate use the Marshal; the harness's `--commander=<id>` forces one.

### 8.3 How it combines with the tool-per-level rule **(my call)**

The level still decides **what** Halcyon brings (CW2-17, CW2-18: tower, catapult, riders, then pairs; tools carved out of the footmen). The
temperament decides **how** it is used: the Siege-master escorts his engines and aims every stone at the wall; the Hunter adds his riders to the
hunting party; the Zealot sends his tools with his earlier wave 2. A level with no tool (level 1) still shows the temperament through the host. No
tool is added or removed by a temperament.

### 8.4 Counterplay (Tier 1 powers; proven by the gate)

| God | Zealot | Siege-master | Hunter |
|---|---|---|---|
| Ruin | Ember the stakes' row as he piles on it; Smite the ram first (his ram has no escort). | Smite the escorted ram twice through its guard; Ember the halted blocks. | Ember the knights' lane; Smite the wedge on the stakes. |
| Death | Mark the bearers as his blocks run in early. | Mark the crew through the escort; Raise the fallen escort against the ram. | Mark the knights' and riders' leaders; Raise the dead before the Prophet. |
| Veil | Doom the bearers in the early wave; Blight the ram. | Blight the escorted ram (the escort does not stop rot). | Doom the hunting party's leaders. |
| Passage | Lift his front block back to camp as it charges. | Lift the escort off the ram, then Windfall the ram. | Lift the hunting party back to its edge. |
| Decree | Cell the first block at the stakes. | Cell the escort and the crew together. | Cell the wedge before the line. |
| Dominion | Whisper a bearer: the early block turns on the next. | Whisper a crewman: the escort's ram stands. | Whisper the riders' captain: the hunt turns. |

### 8.5 Told before the battle

| Where | Shows |
|---|---|
| World Map plate (CW2-T8a rows) | "Led by <name>, the <Temperament>" (short) and on the heading "... - he <tell>". |
| Hub (`HubStatus.crusade_words`) | "... - led by <name>, the <Temperament>". |
| Prepare | Row LEADER: "<name>, the <Temperament>: <tell>". |
| Deploy | "HALCYON'S COMMANDER" above HALCYON BRINGS: name, temperament, the tell line. |
| Info Panel | `MissionInfo.CRUSADE` gains a "Commander" card (the tell and the counter in verbs). |

## 9. Routes

### 9.1 Scripted deploys and policies

`deploy_for` keeps CW2's table (CW2-T10a); the gate decides whether the hill's new perk or the archers' move asks a cell to change (each change a
ruling). Each `act_<type>` gains one clause per temperament only where the gate needs it (escort first for the Siege-master, the hunting party for
the Hunter), always Tier 1 keys, no filler (CW-G1b).

### 9.2 Playstyle coverage

Unchanged from CW2 §7.2, plus: Elimination gains the Hunter's party (kill the hunters first), Containment gains the Zealot's charge into works,
Destruction gains the Siege-master's escorted engines.

## 10. Gate (`crusade_gate.sh`)

| Set | Runs | Judged |
|---|---|---|
| base | level 1, default deploy (GATE), Marshal, DAY and NIGHT, seeds 1-3, + none | every type 3/3 each look, none lost 6/6, pooled median 150-240 s (CW-G2) **and within `MEDIAN_DRIFT` +-15 s of 177** (today's 172-182) |
| pos:ford, pos:hill | as CW2-T10b | every type 3/3, none lost 3/3, idle <= 45 |
| works | as CW2 | lost 9/9 |
| lv:2 .. lv:7 | as CW2 (Marshal) | every type 3/3, none lost 3/3, idle <= 45 |
| **cmd:zealot** | `--deploy=auto --level=1 --commander=zealot` | every type 3/3, none lost 3/3, idle <= 45 |
| **cmd:siege** | `--deploy=auto --level=5 --commander=siege` (tower + catapult: his engines) | same |
| **cmd:hunter** | `--deploy=auto --level=4 --commander=hunter --veterans=6 --named=3` (riders and named veterans to hunt) | same |
| **wall:2**, **wall:3** | `--deploy=gate --works=auto --level=N` (Marshal): every god at the gate with its own works against the tower (2) and the catapult (3) on the wall | same |

- DAY on odd seeds, NIGHT on even for every set but base (CW2-22).
- The bar is 3/3 for every type in every set (the brief); `crusade_gate.sh --judge` gains `--bar=3` (default 3 for CW3; `--bar=2` reproduces CW2's judge).
  Passage's three CW2 2/3 cells (R1) are the known gap.
- New runs: cmd 3 x 6 x 3 + 3 x 3 none = 63; wall 2 x 6 x 3 + 2 x 3 none = 42.
- **References:** all **101** `crusade_*` rows move (speed, line, wall archers, crossbows, the new blockers all change the battle) and are
  re-recorded **once**, after the last battle-changing task; plus seed 1 of each new case: `crusade_cmd_{zealot,siege,hunter}_{none,<type>_play}_1`
  (21) and `crusade_wall_lv{2,3}_{none,<type>_play}_1` (14): **136** crusade rows after CW3. No non-crusade row moves.

## 11. Numbers (every default is **tune**)

| Name | Default | Section |
|---|---|---|
| `CHARGE_STRETCH` / `CHARGE_MULT` / `GALLOP_MULT` | 6 / 1.2 / 1.6 | §3.1 |
| `DRESS_CAP` / `DRESS_MIN` / `CONTACT_CAP` / `CREW_CAP` / `ROUT_MULT` | 1.15 / 0.5 u/s / 1.0 / 1.25 / 1.3 | §3.1 |
| `LEASH_OURS` / `LEASH_THEIRS` / loose leash | 0.5 / 0.8 / 1.2 | §3.2, §3.3 |
| `BEND_PRESS` / `BEND_STEP` / `BEND_MAX` | 2 / 0.3 / 1.2 | §3.2 |
| `CONTACT_GAP` / `FLANK_REACH` | 0.9 / 5 | §3.3 |
| `DETAIL_TEXTURED` / `SWATCH` / `WATER_FLOW` | 24 000 / 256 x 128 px / 6 px/s | §4.1 |
| `BAKED_MAX` / `LOW_MAX` / `TALL_MAX` / `LOW_PX` / `LANE_LITTER` | 600 / 160 / 24 / 12 px / 1.6 | §4.2 |
| `PLATE_LIFT` | 30 px | §4.3 |
| `FRONT_X` / `BACK_X` / slots / `DECK_PACE` | 36.2 / 36.9 / y +-3..+-11 step 1 / 0.8 u/s | §5.1 |
| `WALL_REACH_BONUS` / `WALL_COVER` | +3.0 / 0.6 | §5.2, §5.4 |
| `HILL_LINE` / `UPHILL_BLOW` / `UPHILL_PACE` | (9, -12.6) / 0.75 / 0.7 | §5.3 |
| `GIVE_WAY` / `DECK_REACH` / `WALL_EVERY` / `FLANK_SHOT` | 2.4 / 1.1 / 2 / (31.5, +-12.8) | §5.4 |
| `NAMED_MAX` / `NAMED_MIN` / `NAME_KILLS` | 5 / 3 / 3 | §7 |
| `ZEALOT_EARLY` / `ZEALOT_PUSH` | 14 s / 10 s | §8.1 |
| `SIEGE_SHORT` / `SIEGE_WAIT` / `ESCORT_OFFSET` | 9 / 30 s / 2.5 | §8.1 |
| `MEDIAN_DRIFT` | +-15 s round 177 | §10 |

Tuning order when a gate row fails (memory `kak-mission-design-lessons`, CW2 §9): the scripted policy and deploy first; then the line's own
numbers (`LEASH_*`, `BEND_*`, `CONTACT_GAP`); then the wall's (`WALL_REACH_BONUS`, `WALL_COVER`, `WALL_EVERY`); then the temperament's stage times
(`ZEALOT_EARLY`, `SIEGE_WAIT`); then the speeds (`CHARGE_*`). Never C, the shares or an H/F row.

## 12. Tests and proof

- Unit: `WarPace` table and the speed audit (§3.1) at levels 1, 5, 7, both looks; `hold_line` (front fights, rear waits, file-major step-up,
  leash, bend, break banner) on the headless rig; Halcyon PRESS at `CONTACT_GAP`; the flank guard; the zone map (deterministic, all 72 layouts:
  every water cell water, every road cell road); swatches JSON valid and the fallback when absent; `WarFieldDressing` in 72 layouts x 3 positions x 2
  musters (§4.2 clearances) and its counts under the budgets; the plate rect off the rider lane; `WarWallWalk` slots and order, give-way, deck melee,
  the stone rota, the crossbow flank stands (72 layouts), riders' new target; HILL's new numbers; the named veterans' save round-trip, old saves,
  clamps, names (deterministic, no duplicate among the living), kill credit, earning, promotion, death, loss; the commander pick (Marshal first, no
  repeat, deterministic) and each temperament's orders (no stat changed: a checksum of every figure's health, blow, reach, swing, pace and the
  morale weights is equal with and without a temperament); words lint.
- Invariant: with `Person.speed_cap`, `leash`, `walk_anim_until` and `WarSquad.perched` at their defaults, every non-crusade reference row is
  unchanged.
- Gate §10; references §10; bench §13.1 rows.
- Captures (windowed, both looks, zoom 1 and far): two lines in contact; a break; archers on the wall with the tower docked; the stone on the walk;
  the crossbow stands; the textured ground and water; the dressing; the plate; named veterans' pips; the deploy panel and Results with names and the
  commander.

## 13. Art (PixelLab, the controller's lane; estimated about 420 generations with reserve)

### 13.1 Quality bar (written before any generation; memory `art-director-quality`)

1. **Style match.** PixelLab low top-down, medium shading, single dark outline on props (not on ground tiles), light from the upper left; it sits
   beside the existing field (TownFloor greens 8aab4c-507030, earth b09468-8a704c, water 3a82b4-225f93) and the town decor without a seam in
   value or saturation. Ground is **less** contrasty than figures: figures must read on it at zoom 1 in both looks (check a footman, an archer
   and a knight standing on every terrain).
2. **No visible grid.** A swatch repeated over 20 x 20 ground units shows no diamond grid, no repeating blotch at 1x and at the far zoom
   (`outline_mode` segmentation; reject tiles with a rim).
3. **Scale.** A person is a 16-size figure on a 24 px canvas (~16 px tall); one ground unit is 32 x 16 px. Grass blades 1-2 px, stones 2-4 px,
   a shield lying flat 8-10 px, a cart 40-48 px wide. Nothing reads larger than its real size against a figure.
4. **No key green** (#3cff3c family) anywhere (CW29); Halcyon litter is white and gold with the sun-cross, ours peasant brown and iron.
5. **Readable at 1x**: silhouettes clear at zoom 1; flat litter must not read as standing objects; tall props have a clean foot line for sorting.
6. **Night.** Look at each sheet under the NIGHT grade (the town grade's moon-grey) before accepting: no colour turns to mud.
7. Each asset is reviewed at 1x and zoomed, reported ACCEPTED or WEAK with the reason; weak ones get up to 2 re-rolls; the lane writes
   `.superpowers/sdd/2026-12-18-cw3/art/00_quality_bar.md` first and a review sheet per batch.

Delivery: accepted and rejected sheets to `C:\BURIN_NITRO\Godot\art_archive\crusade_2026-12-18\`; imported files at the paths below.

### 13.2 Ground tiles (`create_tiles_pro`, isometric, `tile_size` 64, `tile_view_angle` 30, `tile_depth_ratio` 0, `outline_mode` segmentation, `tile_feature` "tileset" so the pure tile joins itself; later sets `keep_terrain_from` the meadow so every meadow is the same)

| # | Set (first -> second) | Terrain ids used | Path | Est. gens |
|---|---|---|---|---|
| G1 | meadow -> trampled earth | `meadow`, `trampled` | `assets/pixellab/warfield/terrain/src/g1_*.png` | 10 |
| G2 | meadow (kept) -> forest floor (leaf litter, moss) | `forest` | `.../src/g2_*.png` | 10 |
| G3 | meadow (kept) -> wet bank mud (dark, reed stubs) | `bank` | `.../src/g3_*.png` | 10 |
| G4 | wet bank mud (kept) -> stream water (deep blue, flow lines) | `water` | `.../src/g4_*.png` | 10 |
| G5 | stream water (kept) -> ford gravel under shallow water | `ford` | `.../src/g5_*.png` | 10 |
| G6 | trampled earth (kept) -> packed road dirt (cart ruts along one axis) | `road` | `.../src/g6_*.png` | 10 |
| G7 | meadow (kept) -> sunlit hill grass (lighter, short) | `hill` | `.../src/g7_*.png` | 10 |
| G8 | meadow (kept) -> ripe wheat (gold, furrow rows) | `wheat` | `.../src/g8_*.png` | 10 |
| G9 | meadow (kept) -> ploughed earth ridges | `plow` | `.../src/g9_*.png` | 10 |
| G10 | meadow (kept) -> stubble | `stubble` | `.../src/g10_*.png` | 10 |
| G11 | meadow (kept) -> burnt field ash | `burnt` | `.../src/g11_*.png` | 10 |
| G12 | trampled earth (kept) -> camp ground (ash, straw, bootprints) | `camp` | `.../src/g12_*.png` | 10 |
| G13 | second seeds of meadow and trampled earth (variants for the swatch hash) | `meadow`, `trampled` | `.../src/g13_*.png` | 20 |

Assembled by `tools/dev/make_warfield_terrain.py` into `assets/pixellab/warfield/terrain/swatches.png` + `swatches.json` (13 swatches of
256 x 128). The town cobbles keep TownFloor's paving (behind the wall, barely seen).

### 13.3 Objects (`create_map_object`, 1 generation each, canvas 32-96, style-matched; trimmed and anchored at the foot by `make_warfield_atlas.py`'s new `CW3` list from `assets/pixellab/warfield/cw3/<name>.png`)

| # | Name(s) | Layer | Drawn size (px, w x h) | Variants | Est. gens (x3 rolls) |
|---|---|---|---|---|---|
| O1 | `tuft_1..4` (grass clumps) | baked | 10 x 8 | 4 | 12 |
| O2 | `stones_1..3` (pebble clusters) | baked | 10 x 6 | 3 | 9 |
| O3 | `shield_halcyon_1..2`, `shield_ours_1..2` (lying flat) | baked | 10 x 8 | 4 | 12 |
| O4 | `spears_1..3` (broken spears and arrows in the earth) | baked | 14 x 10 | 3 | 9 |
| O5 | `helm_1..2` (dropped helmets) | baked | 6 x 5 | 2 | 6 |
| O6 | `bones_1..2` (old bones, a skull) | baked | 10 x 6 | 2 | 6 |
| O7 | `puddle_1..2`, `mud_1` | baked | 22 x 10 | 3 | 9 |
| O8 | `stump_1..2` | low | 12 x 10 | 2 | 6 |
| O9 | `rock_small_1..2` | low | 12 x 9 | 2 | 6 |
| O10 | `reeds_bank_1..3` (both banks) | low | 14 x 12 | 3 | 9 |
| O11 | `grave_mound_1..2` | low | 16 x 8 | 2 | 6 |
| O12 | `fence_down_1..2` (rails lying) | low | 24 x 8 | 2 | 6 |
| O13 | `cart_broken`, `cart_overturned` | tall | 44 x 34 | 2 | 6 |
| O14 | `fence_broken_1..3` (standing, gaps) | tall | 28 x 20 | 3 | 9 |
| O15 | `boulder_1..3` | tall | 26 x 22 | 3 | 9 |
| O16 | `bush_big_1..3` | tall | 22 x 20 | 3 | 9 |
| O17 | `tent_ruined_ours`, `tent_torn_halcyon` | tall | 40 x 34 | 2 | 6 |
| O18 | `haystack_2..3` | tall | 30 x 30 | 2 | 6 |
| O19 | `tree_lone_oak`, `tree_dead`, `tree_birch`, `tree_lone_pine` | tall | 44 x 60 | 4 | 12 |
| O20 | `graves_1..3` (crosses and stones clusters) | tall | 30 x 24 | 3 | 9 |
| O21 | `siege_debris_1..4` (broken ladders, a wheel and beam, timber pile, a wrecked old mangonel) | tall | 34 x 28 | 4 | 12 |
| O22 | `stump_burnt_1..2` | tall | 18 x 18 | 2 | 6 |

About 61 objects, about 196 generations with three rolls each (most will take one).

### 13.4 Leftovers

| # | Asset | How | Path | Est. gens |
|---|---|---|---|---|
| A-R1 | Riders' lances lowered: `halcyon_rider` and `halcyon_rider_captain` gallop and charge clips (9 frames, the two drawn diagonals; the other two mirrored by code) | edit the existing frames (`edit_animation` / inpaint the lance), the lance couched about 20 degrees below level, pennant trailing | `assets/pixellab/war/frames/halcyon_rider*/...`, re-packed by `make_people_atlas.py` | 30 |
| A-R2 | (optional) footman and archer walk on the deck | only if §5.7's code-driven walk reads wrong in the capture | `assets/pixellab/people/...` | 0 (20 if needed) |

Reserve about 25%: 60. **Total about 160 (ground) + 196 (objects) + 30 + 60 = about 446**, most likely about 320 (first rolls accepted).

### 13.5 Frame budget (CW27 unchanged; binding)

Bench on a quiet machine with `--always-on-top`: battle median <= 110% of Aldermere's, 1% low above 60 fps, draw calls no more than Aldermere's,
and **no more than CW2's draws + 4** on the same row (the water overlay, the low layer and the bulk of the tall nodes; the tall nodes batch from the
one atlas). Rows: Aldermere; crusade level 1 DAY and NIGHT; the Capital muster level 7 DAY and NIGHT with every work (the R1 row). Load-time bake
budget +150 ms.

## 14. Rulings (each goes into `docs/KAK_Crusade_War_Rulings.md` under "Crusade War 3")

Ruling: CW3-1 - (user) Foot squads march at the steady pace of today and charge at 1.2x only for the last 6 units; mounted figures (knights, the Champion, riders) gallop at 1.6x; overrides the charge pace in CW-P20 and CW-P16's push.
Ruling: CW3-2 - Every War Field figure's speed is capped through a neutral Person.speed_cap set by its squad: dressing at 1.15x its lead, fighting at its squad's march speed, crews at 1.25x their engine, a rout at 1.3x the march; a power's panic is not capped.
Ruling: CW3-3 - (user) Our footmen hold one shield line: the front rank fights, the spears' second rank strikes from its slots, every rank behind waits; overrides CW-L2's "a foe at a rear figure's blade draws him out" for our line.
Ruling: CW3-4 - A fighter on the War Field is leashed to his slot (ours 0.5, Halcyon's 0.8, loose units 1.2) and never chases beyond it.
Ruling: CW3-5 - A hole in the front rank is filled by the man behind it in the same file first; with no rear left the line shortens from its ends.
Ruling: CW3-6 - A pressed front file bends back up to 1.2 and eases forward when the pressure goes; bend moves slots only, no fight number.
Ruling: CW3-7 - (user) A broken line is a visible event: a member squad that breaks (CW-L5) raises "THE LINE BREAKS ON THE LEFT/IN THE CENTRE/ON THE RIGHT", a cue and a shake; the block closes up; a rallied member stands behind the block's end and does not rejoin.
Ruling: CW3-8 - Halcyon's foot ends every march and charge in line with its front rank 0.9 before ours and holds there under PRESS; overrides the CW-P20 push's end point (it no longer aims inside our line).
Ruling: CW3-9 - Our veterans are the centre of the front rank; overrides CW-L6's "a shield rank before the spear line".
Ruling: CW3-10 - Our brawlers are the line's flank guard, two halves behind its ends, going out only at a foe within 5 of their post; overrides CW-P10's brawler stage and CW-P14's BRAWL_REACH run-out.
Ruling: CW3-11 - (user) The ground is textured from PixelLab isometric floor tiles assembled into seamless screen-space swatches and painted in the one bake by a shader over a CPU zone map; the CW2 palette painting is the fallback when no swatch file exists.
Ruling: CW3-12 - The stream's water scrolls in one overlay quad (one draw); the ford and the baked water under it stay still.
Ruling: CW3-13 - (user) The field's dressing is baked (flat litter), low (one layer under every figure, no blocker) or tall (sorted, a WalkGrid blocker off the battle lane), within the budgets 600 / 160 / 24; a piece that fails a clearance is dropped, never a road or a layout moved.
Ruling: CW3-14 - New dressing set names draw through stand-ins from the existing atlas until their art lands.
Ruling: CW3-15 - The town's name plate sits on the gatehouse lintel (30 px up, 76 x 14), sorted with the gate.
Ruling: CW3-16 - (user) Every archer of ours stands on the wall walk beside and above the gate at every deploy position; archers form no block; overrides CW2-1 for our archers, CW-P5, CW-P8's archer rank and CW-L9's archer line.
Ruling: CW3-17 - The wall walk is WarWallWalk's slots (x 36.2 and 36.9, y +-3 to +-11 step 1, clear of the wall towers), drawn 72 px up; its figures are set down, never pathed; moves along it are the director's glide.
Ruling: CW3-18 - Wall archers reach 3.0 farther and shoot a landed load, crossbows, riders and knights before the line's contact; engine crews stay skipped (CW-P7, CW2-T6d).
Ruling: CW3-19 - (my call) Deploy positions place the footmen only; HILL's line stands on the hill's south crest at (9, -12.6) where every Halcyon blow at a figure on the hill keeps 0.75 and climbing keeps 0.7; HILL_ARCHERS and HILL_REACH are gone; overrides CW2-6's hill row.
Ruling: CW3-20 - (user) A docked tower makes the archers near its dock give way along the walk; its landed load and the archers next to it trade blows on the walk (director-run, reach 1.1).
Ruling: CW3-21 - (user) While archers stand on the walk in its reach, every second stone (the first included) falls on the wall side with the most archers; overrides CW2-20's target and CW2-T6h.
Ruling: CW3-22 - (user) At the gate Halcyon's crossbows split to two flank stands at (31.5, +-12.8) and shoot the wall archers first; a bolt at a figure on the walk keeps 0.6.
Ruling: CW3-23 - The riders ride at our Prophet, then the rear of our line's nearer end, then our nearest block; the knights at the ford and the hill charge the line's nearer end; overrides CW2-21's archer target and CW2-T5c's knights clause.
Ruling: CW3-24 - A figure moved by a director's glide (the ramp, the wall walk) shows its walk clip through a neutral Person.walk_anim_until.
Ruling: CW3-25 - Passage reaches 3/3 at the ford, the hill and level 7 through its scripted policy only (no number, no deploy cell unless the trace names the deploy).
Ruling: CW3-26 - (user) Up to five veterans of a town are named; names are derived from the slot's seed, the town and an id, never stored; rank pips come from battles and kills.
Ruling: CW3-27 - A kill is credited to the figure of ours that was on the foe at the last look before he fell (the lower slot if two were); arrows count the same.
Ruling: CW3-28 - A survivor with 3 or more kills earns a free name at a won crusade, most kills first; at least three are named when the town keeps three veterans; new names come out of the veteran count.
Ruling: CW3-29 - (user) A named veteran who falls is gone for good: a banner names him in battle and Results list him; a lost or abandoned crusade loses every named veteran with the veterans and Results name them.
Ruling: CW3-30 - New GodSlot keys `named` and `named_serial` load empty from old saves, drop unknown towns, keep ids unique, clamp kills and battles, and never hold more named than veterans; no version bump.
Ruling: CW3-31 - (user, extended) Halcyon's commander is a Marshal (CW2's battle), a Zealot, a Siege-master or a Hunter; a temperament changes orders, targets and stage times only, never a figure's numbers or a morale weight.
Ruling: CW3-32 - The first crusade at a town is led by a Marshal; each later one by one of the three temperaments other than the last, picked by a fixed hash of the seed, the town and the crusade count; never twice in a row; no saved key.
Ruling: CW3-33 - The level still decides what Halcyon brings (CW2-17, CW2-18); the temperament decides how it is used and never adds or removes a tool.
Ruling: CW3-34 - The Hunter hunts our leaders (the Prophet, then the named veterans by rank) with his knights, riders and vanguard, and his guard joins the hunt at wave 3.
Ruling: CW3-35 - The Siege-master's host waits at 9 before our line until an engine strikes or 30 s pass, then pushes as CW-P20 says; his escorts walk with the ram and the tower.
Ruling: CW3-36 - The Zealot's wave 2 leaves 14 s early (its telegraph with it), his blocks do not halt short, his push waits 10 s.
Ruling: CW3-37 - Gate sets add cmd:zealot (level 1), cmd:siege (level 5), cmd:hunter (level 4, six veterans, three named) on the type's scripted deploy, and wall:2, wall:3 (the gate with the type's works); every type must win 3/3 in every set (raised from 2/3); the base set's median must also stay within 15 s of 177.
Ruling: CW3-38 - All 101 crusade reference rows are re-recorded once after the last battle-changing task; 35 new rows (seed 1 of each new case) make 136.

## 15. What the user must decide (I could not)

- **Q1. The Hunter's quarry.** The brief says he "goes for War Priests and Standard Bearers", which are Halcyon's own officers. I read it as **our**
  leaders (the Prophet and the named veterans). If the user meant something else (for example that the Hunter's War Priests and Standard Bearers
  march in front of his blocks, so the god's hunters can reach them sooner), §8.1's Hunter row changes; nothing else does.
- **Q2. Archers at the ford and the hill.** The user said ALL archers stand on the wall. At the ford and the hill that leaves the line without
  archers (the positions' cost line says so). The alternative is archers on the hill top at the HILL (as CW2). Default: on the wall everywhere.
- **Q3. A fourth temperament (the Marshal) for the first crusade.** Default yes (the player learns the plain battle first). The other way: the
  first crusade already draws one of the three.
- **Q4. Names for named veterans.** Default lists are plain medieval given names and epithets ("Aldric the Stubborn", "Maud Ironhand"); the user
  may want the god's flavour in them.
- **Q5. The 3/3 bar.** The brief asks every god 3/3 in every set (CW2 passed at 2/3, with Passage at 2/3 in three cells). The plan fixes failures by
  policy first (§11's order). If a cell stays at 2/3 after the policy and the line's own numbers are exhausted, the controller brings that cell to
  the user rather than touching a temperament or Halcyon's numbers.

## 16. Not in this step

Field conditions (mud, rain, fog), the aftermath scene, two fronts (R4-R6); orders after the clock; per-battalion deploy; new Halcyon units.
