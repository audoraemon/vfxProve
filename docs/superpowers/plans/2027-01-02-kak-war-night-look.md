# The night (battle visuals, round 4) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. This one is built natively, in the session that wrote it, with one fresh reviewer at the end.

**Goal:** A night battle in which one man in ten carries a burning torch, arrows burn, and everything near a fire is lit by it, without a change to the battle.

**Architecture:** One node, `WarTorches`, keeps every small fire of the field in a single MultiMesh: torches in the hands of ranks and fighters, torches that fell, arrows that burn in the ground, fire bowls, lanterns. The same MultiMesh is drawn a second time into `TownPools.buffer`, the towns' light map, by another shader, and that is all the light there is. Places are told once a block (a uniform array of anchors), and the men's offsets only when a block is laid anew. `WarFire` (33 flames, 3 smokes, embers) becomes one MultiMesh that a shader moves, which pays for it.

**Tech Stack:** Godot 4.7.2, GDScript, canvas_item shaders, the project's own test runner (`tests/run_all.gd`).

**Spec:** docs/superpowers/specs/2027-01-02-kak-war-night-look-design.md

## Global Constraints

- Looks only: no rule reads anything of this round, and nothing takes from the battle's dice. Look-only code never calls `sync_geometry()`, `rank_world()`, `_ranks.refresh()`, `world_of()`, `WarSquad.centre()`, and never sets `_geom_dirty`, `_force` or `_pending`.
- No light of the round is registered in `LightField`.
- Night only: by day no torch, no burning arrow, no bowl. `--night=old` shows today's night.
- One man in ten (the user's choice), by his own number (`WarRanks.look`, `Person.war_look`), 0..239.
- The night battle's frame time at most 1 % above today's over the whole Capital battle, by day not above it. At most 20 MB more video memory.
- Men's pixels are 0.65 world pixels wide; a torch in a man's hand has the same. World filter NEAREST; the light alone is soft.
- No PixelLab credits. Nothing of the towns' nights changes.
- Bolts never burn. A burning arrow burns about 4 s in the ground. A burning arrow sets nothing on fire.

## Review Focus

- A block struck down at once (a power): every bearer's torch falls where he stood, and no more than the cap burn. → Task 3
- A bearer who crosses the river, dies in it, or comes on from beyond the edge behind the veil: no torch before its man, none burning on water. → Tasks 2, 3
- A torch behind an engine, the gatehouse or a farm must not be drawn across it. → Task 2
- A battle left and begun again, and a field without a town or without a light map (tests, headless, day): nothing of the old one stays, nothing errors. → Task 2
- A dark power of Veil over half a block: those inside go out, those outside burn, all burn again when it ends. → Task 4

---

### Task 1: The field's fires as one batch

**Files:** Modify `src/game/war/war_fire.gd`; Create `src/game/war/war_fire.gdshader`; Test `tests/test_war_night.gd` (new, listed in `tests/run_all.gd` after `test_war_fight.gd`)

**Interfaces:**
- Produces: `WarFire.setup(field, is_night)`, `set_gate(blows_left)`, `set_posts(lit)`, `counts()` as before; `static func flame_sheet() -> ImageTexture` (cells of a flame: 12 pictures x 4 seeds, in the sizes SIZES = [0.55, 1.0, 1.3, 2.1]), `static func flame_cell(size: float) -> Rect2i` (first cell of the nearest size); `static func flame(...)` and `smoke(...)` stay for the engines' wrecks.

- [ ] Test `_fires`: `counts()` gives 33 flames, 3 smokes, 39 puffs at night on the Capital's field; after `set_posts([false, ...])` the posts' flames are out of it and come back; after `set_gate(0)` the gate's are gone; the node has no `_draw` cost (`redraws` stays 1 over 100 steps of 1/60 s).
- [ ] See it fail, then build: the flame's pictures are painted once by today's `flame()` rule into an Image (so the look is today's), a slot each for flame, puff and ember; INSTANCE_CUSTOM = (kind and size, seed, phase, lit), moved by a clock uniform.
- [ ] Photograph camp, posts, farm by night and by day beside today's; they must read the same.
- [ ] Measure: microseconds a frame before and after (`photo_night.gd` prints today's 1137 us a draw at 15 Hz).
- [ ] Commit.

### Task 2: Torches in the hands of the ranks

**Files:** Create `src/game/war/war_night.gd`, `src/game/war/war_torches.gd`, `src/game/war/war_torches.gdshader`; Modify `src/game/war/war_rank_layer.gd` (one call at the end of a record), `src/game/mission/crusade_director.gd` (made beside `dust`, freed in the same list)

**Interfaces:**
- Produces:
  - `WarNight.on: bool` (not `--night=old`), `WarNight.bears(look: int) -> bool` (24 of the 240 numbers, spread over the headgear), `WarNight.side(design: String, facing: int) -> float` (-1 or 1: the hand that is free), `WarNight.hand(design: String) -> Vector2` (world px off his feet, for the right side; riders higher), `WarNight.arrow_burns(serial: int) -> bool` (every third).
  - `WarTorches.setup(d: CrusadeDirector, pools: TownPools) -> WarTorches`; `layer_laid(layer: WarRankLayer) -> void`; `layer_gone(layer)`; `step(delta)`; `counts() -> Dictionary {"carried", "fallen", "stuck", "bowls", "lanterns"}`; `static var here: WarTorches` (null when there is none).
- Consumes: `layer.position`, `layer._rel`, `layer._ranks.look`, `layer._ranks.is_living(i)`, `layer.face_of(i)`, `layer._fade`.

- [ ] Test `_bearers`: exactly 24 of 0..239 bear; every `look % 5` and `look % 4` has one among them; `bears(-1)` is false.
- [ ] Test `_ranks_carry`: a night field with one block of 150 ranks: `counts().carried` equals the living bearers; the block's move changes its anchor and no instance; a man behind the veil (`_fade` 0) has none; by day 0; with `--night=old` (`WarNight.on = false`) no node.
- [ ] Test `_again`: two directors one after the other: `here` is the second's, and null after it is torn down; a director without a town makes none and steps without an error.
- [ ] Build. Torch picture: shaft, hand and flame in cells of 14 x 30 at 0.65, 8 flame pictures; the shader picks the picture by clock and phase, bobs it by a pixel while the block walks, and hides it where its foot lies behind one of at most 16 boxes (engines, gatehouse, farms: box in world px and the y of its foot).
- [ ] Six crusade references as before (fingerprints), photographs. Commit.

### Task 3: Fighters, riders, crews, helpers, and the fallen

**Files:** Modify `src/game/war/war_torches.gd`, `src/game/war/war_host.gd` (wake), `src/game/war/war_squad.gd` (rest), `src/game/war/war_strays.gd` (lantern)

**Interfaces:**
- Consumes: Task 2. Produces: `WarTorches.take(p: Person)` (a fighter with a bearing number, called where `war_look` is set or found by the half-second look over the squads), `drop(at: Vector2, side: int)` (ground point; burns FALLEN = 6 s, at most FALLEN_MOST = 48), `lantern(id: int, at: Vector2)` and `lantern_gone(id: int)`.

- [ ] Test `_same_man`: a bearer woken out of the ranks carries on in the same frame; back at rest he carries in the ranks; never two torches for one man, never none for more than one frame.
- [ ] Test `_falls`: a bearer killed in the ranks and one killed as a fighter each leave one on the ground; 60 killed at once leave at most FALLEN_MOST; one who dies in the river leaves none; it is over after FALLEN seconds; a man who leaves the field leaves none.
- [ ] Build, photograph the melee and a struck block. Commit.

### Task 4: The light

**Files:** Create `src/game/war/war_torch_light.gdshader`; Modify `src/game/war/war_torches.gd`, `src/game/town/town_pools.gd` (`add_light(n: CanvasItem)`: a child of the buffer under the water's shade; `static func dims() -> Dictionary`)

**Interfaces:**
- Produces: `TownPools.add_light(n: CanvasItem) -> void`, `TownPools.dims() -> Dictionary` (who: [at, radius, amount]), `WarTorches.strength_at(g: Vector2) -> float` (1 without a dark power; the flame is out below 0.35).

- [ ] Test `_light`: `d.crowd._field.lights` has the same number of lights with the torches as without; the light node is in the buffer, under `Wet`; with a dim of amount 1 over half a block `strength_at` is 0 in its middle and 1 outside, and after `undim` 1 everywhere.
- [ ] Build: a pool on the ground and a weaker one up the men, in one quad a torch; sizes by kind (torch 54 px, fallen 40, stuck arrow 26, bowl 60, lantern 34); the buffer is drawn again at most 30 times a second for torches that move.
- [ ] Photographs of the same second with and without: contrast of men against the ground (meter of round 2) not lower; the distance in colour and lightness between the two armies' men beside a torch not smaller than away from it. Tune the strength until both hold. Commit.

### Task 5: Arrows that burn, and the bowls on the wall

**Files:** Modify `src/game/war/war_volley.gd`, `src/game/war/war_volley.gdshader`, `src/game/war/war_arrows.gd` (`land()` returns where it stands, `Vector2.INF` when it is not found), `src/game/war/war_moments.gd` (`_arrow_landed`), `src/game/war/war_torches.gd`

**Interfaces:**
- Produces: `WarVolley.burning: bool` (set at night), INSTANCE_CUSTOM.w = 2 for one that burns; `landed` gets the kind as before, and `WarVolley.last_burnt: bool` while it is called; `WarTorches.stuck(at: Vector2, up := 0.0)` (STUCK = 4 s, then 3 s of smoke, at most 40).

- [ ] Test `_arrows_burn`: of 90 arrows by night 30 burn, of 90 bolts none, by day none; one that is found in the ground burns there STUCK seconds; one that struck its man does not; `d.works` has no fire more after 200 burning arrows.
- [ ] Build: flame and sparks by a third drawing of the volley's MultiMesh, its weak light by a fourth in the buffer. Bowls: 6 on the wall walk between the archers' places, by night.
- [ ] Photographs; the volley at the oil beside an ordinary burning arrow. Commit.

### Task 6: What is too bright

**Files:** Modify `src/game/war/war_fx.gd` (dust takes the night's colour, as WarDust's does, in round-3 puffs instead of discs), `src/game/town/town_grade.gdshader` (`uniform vec2 ember_from = vec2(0.6, 0.9)`), `src/game/war/war_air.gd` (sets it for the field by night)

- [ ] Test `_gold_is_cloth`: `TownGrade`'s ember rule in GDScript (the shader's numbers) gives the flags' gold less than 0.1 with the field's numbers and WarFire's three colours more than 0.8; the default is unchanged.
- [ ] Build, photograph flags, flowers, plume; powers' fires on the field as before. Commit.

### Task 7: Proof, film, landing

- [ ] `test_war_night`, `test_war_fight`, `test_war_looks`, `test_war_fire`-like suites, `test_crusade_director`, all crusade references, 258 battles, full suite on GitHub.
- [ ] Speed: an even number of pairs over the whole Capital battle by night, new against `--night=old`, half in each order; one pair by day. Over 1 %: make the buffer's rate or the blocks' records cheaper before anything is taken out of the picture.
- [ ] One fresh reviewer for the whole branch; fix what holds.
- [ ] Film for the user's approval. Then landing by `stage.sh`, launchers, the What's new video, Discord, Ledger, memory. `--fight=old` and the launchers' last question go when round 3's play test has passed.
