# War terrain, part 1: the ground, the river in its bed, the stone bridge

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to
> implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the War Field's ground is painted in the towns' rich way, its river lies in a bed below the meadow with living water, and a stone
bridge crosses it, with no change to the battle.

**Architecture:** the ground is still baked once into one texture. The field paints its own map of grounds, a pass of its own turns it into
"how grassy, which soil", the towns' `ground_skin.gdshader` paints it unchanged, and a last pass lays on it what a town does not have: slow
rises, crops, the river's bed and banks. The water is one moving layer over the bed. The bridge is modelled with `tools/dev/landmarks/mason.py`
and drawn in two pieces: deck and far side under everyone, the near parapet in front of whoever is on the deck.

**Tech Stack:** Godot 4.7 GDScript and canvas shaders; Python 3.12 with numpy, scipy, PIL for the bridge.

**Spec:** `docs/superpowers/specs/2026-12-29-kak-war-terrain-design.md`

Parts 2, 3 and 4 get plans of their own after the user has seen part 1.

## Global Constraints

- `WarField`, every blocker, every start and every rule stay as they are in this part: all 114 `crusade_` references keep their fingerprint.
- "The water lies below the meadow (about 14 px)"; "The banks wander, but only inward, so no man ever stands on water."
- "Its deck is level with the road", a low parapet each side, "its arches showing over the lower water".
- "The ground under the armies is calmer than the land round it: fewer colours and less contrast in the lane than in the meadow."
- "Pixels keep today's size." No blur, no grain, no PixelLab credits.
- `--terrain=old` draws the old field exactly as today.
- The towns' shaders and `GroundSkin` do not change what a town looks like.
- Headless runs bake and draw nothing.
- At most 10 % slower on screen in the mean and the slowest 1 %; at most 0.5 s longer to build.

## Review Focus

1. A pit or a crack on the crossing: the bridge must look broken, Halcyon's plank bridge must be seen lying over it, and it must mend if the
   hazard ends. (Task 4)
2. The bridge at its other place (road and crossing drawn per night): nothing may be left of the old crossing's stones, and no reed, litter
   or puddle may stand in the bed or on the deck. (Tasks 3, 4)
3. A second battle in the same session, or a resize while the ground is still being painted: no crash, no plain green field. (Task 2)
4. Men at the river's edge at the closest zoom: never on water, never behind the near parapet when they stand on the bank. (Tasks 3, 4)
5. Night: the water and the deck are lit by the torches and never brighter than by day. (Tasks 3, 4)

---

### Task 1: The footstep map

**Files:**
- Create: `tools/dev/refs/war_footsteps.txt` (48 lines of 80 characters, y -24 to 23, x -40 to 39: `.` nobody, `+` under 10 man-seconds, `#` more)
- Test: `tests/test_war_land.gd`

**Interfaces:**
- Consumes: `tools/dev/field_heat.gd` (done), 96 battles on GitHub: 24 seeds, one for each road, crossing, flank and rear; for each seed no god at level 1,
  no god at level 7 with the Capital's muster, and one god's scripted play at each of those.
- Produces: `WarLand.steps() -> PackedStringArray` (the file's lines, empty when it is missing), `WarLand.walked(r: Rect2) -> bool` (any
  cell under `r` that is not `.`)

- [ ] **Step 1:** sum the 96 logs into the file with `heatmap.py`'s reading; print how much was never walked.
- [ ] **Step 2: failing test** `the footstep map`: 48 lines, each 80 long; `WarLand.walked(Rect2(-10, -2, 4, 4))` is true (the road);
  `WarLand.walked(Rect2(-27, 17, 12, 5))` is false (the village's middle). If the last one fails on the full count, the spec's village moves; stop and say so.
- [ ] **Step 3:** write the two functions in `src/game/war/war_land.gd` (Task 2 creates the class; whoever is first creates it).
- [ ] **Step 4:** run `tests/test_war_land.gd`; commit.

### Task 2: The rich ground

**Files:**
- Create: `src/game/war/war_land.gd` (the land's shape, pure data), `src/game/war/war_ground.gd` (`WarGround`, the bake),
  `src/game/war/war_ground_fields.gdshader`, `src/game/war/war_land.gdshader`
- Modify: `src/game/war/war_field_floor.gd` (`_bake()` hands over to `WarGround` unless `WarLand.old()`)
- Test: `tests/test_war_land.gd`

**Interfaces:**
- Produces: `WarLand.old() -> bool` (`--terrain=old` in the user args, read once; a test may set `WarLand.forced_old`),
  `WarLand.rise(f: WarField, g: Vector2) -> float` (0 to 1, how high the ground swells at `g`),
  `WarLand.banks(y: float) -> Vector2` (the water's west and east edge, ground x),
  `WarGround.build(floor: WarFieldFloor, vp: SubViewport, origin: Vector2, over: Array[Node2D]) -> void`,
  `WarGround.map_image(f: WarField) -> Image` (the ids the passes read: R ground, G wear, B crop).

- [ ] **Step 1: failing tests**, over all 72 layouts:
  - `rise()` is 0 at the crossing, at the gate's front, on the river and in Halcyon's camp; over 0.6 at the hill's middle; never moves by more than 0.25 in one ground unit.
  - `map_image()` has the same pixels twice for one layout; the road's cells are road from the camp to the gate; no crop lies on the road, the river or a camp.
  - with `forced_old` the floor's `uses_fills()` and `zone_map()` answer as before.
- [ ] **Step 2:** run them, see them fail.
- [ ] **Step 3:** `map_image()` from what `zone_map()` knows (it stays the one place that says which ground lies where).
- [ ] **Step 4:** the passes, a strip a frame (`GroundSkin.strips()`), plain grass until they are done, freed after. The last pass lays:
  rises as light and shade in flat steps with ragged borders (sun from the upper left); wheat as standing stalks about 8 px high with a dark front
  edge, ploughland as wandering ridges, stubble as rows of ticks, burnt ground; the lane at half the meadow's contrast.
- [ ] **Step 5:** photographs with `tools/dev/field_shots.gd` by day and night, beside today's; look at them; change until the ground sits
  beside a town's without a break in style.
- [ ] **Step 6:** tests green; commit.

### Task 3: The river in its bed

**Files:**
- Create: `src/game/war/war_river.gd`, `src/game/war/war_river.gdshader`
- Modify: `src/game/war/war_land.gdshader` (bed, banks), `src/game/war/war_field_art.gd` (the river in place of `WarFieldWater`; no reeds in the
  bed's middle), `src/game/war/war_field_dressing.gd` only if a baked piece lies in the bed
- Test: `tests/test_war_land.gd`

**Interfaces:**
- Consumes: `WarLand.banks()`.
- Produces: `WarLand.SINK := 15.0` (px the water lies below the meadow), `WarRiver.setup(f: WarField) -> WarRiver`.

- [ ] **Step 1: failing tests**: for every y from -32 to 32 in steps of 0.25, `banks(y)` lies inside `STREAM_X + 0.05 .. STREAM_X + STREAM_W - 0.05`, the
  water is at least 1.9 wide, and neither edge moves by more than 0.12 a step; at both crossings' ends it is the full width less 0.1.
- [ ] **Step 2:** the bed in the bake: far bank's face of earth, stones and roots `SINK` px high with a grass lip, a gravel foot; near bank a grass
  edge that hangs over the water, with reeds and stones; the bed under the water.
- [ ] **Step 3:** the water: the towns' colours, ripples, foam and glints (`town_water.gdshader`'s), flowing south, its edges `banks()`
  moved down by `SINK`. One mesh, two draws.
- [ ] **Step 4:** photographs, day and night; tests green; commit.

### Task 4: The stone bridge

**Files:**
- Create: `tools/dev/landmarks/war_bridge.py`, `assets/pixellab/warfield/bridge/{deck,rail,deck_broken,rail_broken}.png`,
  `assets/pixellab/warfield/bridge/bridge.json` (size and anchor of each)
- Create: `src/game/war/war_stone_bridge.gd`
- Modify: `src/game/war/war_field_art.gd`
- Test: `tests/test_war_land.gd`, `tests/test_war_bridge.gd` stays green

**Interfaces:**
- Consumes: `WarLand.SINK`, `mason.Model`, `mason.draw(model, size, anchor, ramp, seed, …)`.
- Produces: `WarStoneBridge.setup(f: WarField) -> WarStoneBridge`, `.watch(d: CrusadeDirector) -> void`, `.is_broken() -> bool`.
- The bridge lies along x: its walls stand at x -12.6 to -8.4, its deck covers y `ford_y() - 2.0` to `ford_y() + 2.0`, parapets outside that.
  The pictures' anchor is the ground point (-8.4, `ford_y() + 2.2`).

- [ ] **Step 1:** the model: two low arches with a pier and cutwater between, footings on both banks, deck paved with worn slabs and earth trodden
  onto its ends, parapets 8 px high with a coping, end posts. The near parapet is a picture of its own (`rail`), everything else is `deck`.
  Broken: the deck's middle fallen in with ragged stones, a gap in both parapets, blocks in the water.
- [ ] **Step 2: failing tests**: all four pictures load with their sizes and anchors from the JSON; in both crossing places the deck node lies
  under every figure and the rail sorts in front of a man at (-10, ford_y + 1.9) and behind a man at (-8.0, ford_y + 2.6).
- [ ] **Step 3:** `watch()`: broken while a hazard that blocks the way (`WarHazards`' own list) covers any of the crossing, whole again when none does.
  Test it by opening and ending a pit as `tests/test_war_bridge.gd` does.
- [ ] **Step 4:** the road runs onto the deck without a seam; photographs at both places, by day and by night, with men on it, with a pit on it; commit.

### Task 5: Part 1 as a whole

- [ ] **Step 1:** seeing the men: `tools/dev/field_shots.gd --sec=60` with the new and the old ground at the same second, day and night; the
  contrast of each man in view against the ring of ground round him, median and lowest tenth: not lower than on the old ground.
- [ ] **Step 2:** the suite's parts that name the War Field, then the whole suite and all references on GitHub (`ci.sh`): no fingerprint moves.
- [ ] **Step 3:** speed on screen, Capital, level 7, whole battle, new and old in turns; time to build the field.
- [ ] **Step 4:** a fresh reviewer reads the branch's change once.
- [ ] **Step 5:** before and after pictures to the user, day and night; wait for a yes.

## What part 1 found, for parts 2 and 3

- **The full footstep count (102 battles) leaves less untrodden ground than the first six battles did.** Never trodden: 14 % of the map, not 32 %.
  - The village: a few men crossed rows y 17 and 18. Its houses, chapel and well stand inside `Rect2(-33, 19, 15, 4)`; only lanes, yards and gardens
    (nothing solid) may lie north of it.
  - The terraces: the whole strip north of y -16.5 between x -27 and -13 was trodden now and then. A wall there would be a new
    solid on trodden ground, so the steps are built past the map's edge (y below -24) and only drawn, without a solid, inside it.
- **Men wade.** The ranks of a wide line step into the river off the bridge in 55 of 96 battles, a few at a time. They are drawn at the water's height
  (`WarLand.dip()`), and no scorch, body or dropped gear stays on the water.
- **The atlas is added to, not repacked** (`make_warfield_atlas.py`; `--all` repacks). The town's redrawn wall, gate, trees and reeds come into the field
  on purpose, in parts 2 and 3, not by the way.
- **What shows a man is his dark outline**, so darker ground hides him. Measured with the same battle on both grounds, on the men's own pixels.
