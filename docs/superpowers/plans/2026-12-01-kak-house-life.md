# KAK House Life Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show, without numbers, which dwellings and shelters have people inside and how many (windows, smoke, doors), tell each
family's story (dead, fled, frightened, trapped), keep the town alive by day, and let citizens rest indoors.

**Architecture:** One groundwork task builds `HouseRegistry` (who lives where, who is inside, each house's state) and every
seam the later work plugs into: per-structure window fields, per-house smoke levels, and empty stub nodes and test suites
already wired into Town and the test lists. After it, five tracks each fill only their own files, so they run as parallel
sessions in their own worktrees and merge back without conflicts.

**Tech Stack:** Godot 4.7.2, GDScript, one `.gdshader`, Python 3.12 (PIL) for the mask tool.

**Spec:** `docs/superpowers/specs/2026-12-01-kak-house-life-design.md` (read it; section numbers below point into it).

## Global Constraints

- DAY and NIGHT looks only. In CURRENT (`Town.Look.CURRENT`) every house draws and behaves exactly as today: smoke on every house, procedural windows random 35%, sprite masks read on alpha only. Every row of `tools/dev/refs/references.tsv` stays unchanged.
- Switches: `HouseLife.on` (static, default true) and `HouseLife.rest_indoors` (static, default true). With `on` off the DAY/NIGHT houses look as today. With `rest_indoors` off the routine is unchanged in every look. `HouseLife.moving` (static) is false in FLOW, `--capture` and headless runs; captures still show each state at t = 0.
- Buildings: a dwelling is `role == &"house" and kind == Structure.Kind.HOUSE and art_tag in [&"", &"townhouse"]`, or a Capital plot whose `art_tag` is in `CapitalPlots.HOMES`. A shelter is `ShelterManager.is_shelter(s)`. Nothing else is touched.
- Visual-only code never uses the crowd's random numbers: use `ArtKit.hash01(seed, salt)` or a RandomNumberGenerator of its own.
- No draw call per house added. Total cost under 0.3 ms a frame at default zoom.
- Comfort: no light changes faster than 3 times a second.
- Sound sources are only CC0 or synth renders, credited in `assets/audio/CREDITS.md`. Never Sonniss, Stable Audio or ElevenLabs output (the repo is public).
- Heavy Godot runs (the full suite, refs, FLOW, bench) go through `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "<session>: <what>" -- <cmd>`. Focused tests run directly: `"$G" --headless --path . --script res://tests/run_part.gd -- --part=1 --of=1 --only=<suite>`. After a new `class_name` or in a fresh worktree, run `"$G" --headless --path . --import` first.
- Commits: stage files by name, never `git commit -a`. End each message with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Scripted windowed runs use `user://test_*` files, never `kak_save.cfg` or `kak_settings.cfg`.
- Each track touches only the files its task lists. A needed change to another track's file is reported, not made.

## Review Focus

1. A dwelling with no residents (no home point near it) shows as empty and never divides by zero (capacity is at least 1). Pinned in Task 1.
2. A resident freed by `crowd.escape()` or killed: the registry never touches a freed Person (`is_instance_valid`), and the fled and dead states still come out right. Pinned in Task 1.
3. A house destroyed, then restored (`structure_restored`): it returns to its live state. A dead family stays dead. Pinned in Task 4.
4. Town torn down and rebuilt, or the look changed from DAY to CURRENT: no stale Structure refs, and CURRENT draws exactly as before (`house_lit == -1`). Pinned in Tasks 1 and 2.
5. A mission that holds or reserves a citizen: they never rest indoors, and a resting citizen a director later needs comes out. Pinned in Task 3.

---

## Task 1 (groundwork, before every track): HouseRegistry and the seams

**Files:**
- Create: `src/game/town/house_registry.gd`, `src/game/town/house_life.gd` (switches + constants + a Node2D that only calls the registry's `step`), stubs `src/game/town/house_day_life.gd`, `src/game/town/house_dogs.gd`, `src/game/ui/house_hover.gd`, `src/audio/house_sounds.gd` (each `extends Node2D`, `func setup(reg: HouseRegistry, town: Town) -> Self`, empty body).
- Modify:
  - `src/environment/structure.gd`: the window fields below, unused by any drawing yet.
  - `src/game/crowd/person.gd`: `var rest_indoors := false`, declared and unused.
  - `src/game/town/chimney_smoke.gd`: a per-house level read, unused while the level map is empty.
  - `src/game/town/town.gd`: build the registry and add every node in DAY/NIGHT when `HouseLife.on`.
  - `tests/run_all.gd`: register the six suites.
- Test: `tests/test_house_registry.gd`. Also empty stub suites, each `static func run(t) -> void: pass` with a header comment naming its task: `tests/test_house_windows.gd`, `tests/test_rest_indoors.gd`, `tests/test_house_life.gd`, `tests/test_house_day_life.gd`, `tests/test_house_sounds.gd`.

**Interfaces (produced; every track consumes these exact names):**
- `class_name HouseRegistry extends RefCounted`
  - `enum State { EMPTY, FEW, HALF, FULL, DEAD, FLED }`
  - `func setup(env: EnvironmentField, crowd: Crowd) -> HouseRegistry`: builds the dwelling and shelter lists and the residents (spec 3: nearest dwelling to `profile.home` within `HOME_REACH := 2.0`). Computed once, with no random roll.
  - `func houses() -> Array[Structure]` (dwellings + shelters), `func is_dwelling(s) -> bool`, `func is_shelter(s) -> bool`
  - `func residents(s: Structure) -> Array[Person]` (living or not, valid refs only), `func house_of(p: Person) -> Structure` (null if none)
  - `func inside(s: Structure) -> int`: the spec 3 sum. Shelter occupants, plus residents with `night_indoors`, plus residents with `home_sick` at home, plus residents with `rest_indoors`.
  - `func capacity(s: Structure) -> int`: a dwelling's resident count, at least 1; a shelter's `ShelterManager.capacity(s)`.
  - `func state(s: Structure) -> int`: one of State. FEW is 1-2 people or under a third full; HALF is a third or more and below capacity; FULL is `inside >= capacity`. DEAD and FLED are decided first (spec 5.4, 5.5).
  - `func lit(s: Structure, slots: int) -> int`: `0` if inside is 0, else `max(1, ceili(slots * inside / capacity))`, capped at `slots`.
  - `func trapped(s: Structure) -> int`: `crowd.rescue.trapped_at(s)`.
  - `func frightened(s: Structure) -> bool`: any shelter occupant not CALM.
  - `func door_point(s: Structure) -> Vector2`: the front centre, the same point as its residents' home (ground units).
  - `signal went_in(s: Structure, p: Person)` and `signal came_out(s: Structure, p: Person)`, emitted by `step(dt)` when a count changes for that person.
  - `func step(dt: float) -> void`: polls at 4 Hz (`HZ := 4.0`) and records deaths and escapes. Escapes come from `crowd.escaped`; deaths from `is_alive()` or invalid refs. A person who died in this mission is recorded on their house.
- `class_name HouseLife extends Node2D`
  - `static var on := true`, `static var rest_indoors := true`, `static var moving := true`
  - Constants used by later tasks: `REST_INSIDE := 0.6`, `FEAR_REACH := 6.0`, `FEAR_DARK := Vector2(1.5, 3.0)`, `FEAR_CANDLE := 2.0`, `FEAR_RETURN_STEP := 0.5`, `DOOR_OPEN := 0.6`, `DAY_WINDOW := 0.35`, `CATHEDRAL_FULL := 0.75`, `SHADOW_EVERY := Vector2(6.0, 12.0)`, `DUST_EVERY := Vector2(1.5, 2.5)`
  - `var registry: HouseRegistry`
- `Structure` fields (spec 6). The default `-1` means "as today", and CURRENT never sets them:
  - `var house_lit := -1`: windows lit, by slot.
  - `var house_slots := 0`: slot count, set by Track A when it loads a mask.
  - `var house_fear := 0.0`: 0-1 darkening.
  - `var house_shadow := -1.0`: shadow sweep phase 0-1; -1 means off.
  - `var house_boost := 0.0`: the cathedral glow.
  - `var house_fast := false`: frightened flicker.
  - `var house_door := 0`: 0 shut, 1 ajar, 2 wide open, 3 opening now.
  - `var house_day := false`: DAY window strength.
- `ChimneySmoke`: `var levels := {}` (Structure -> int 0-3) and `func level_of(h: Structure) -> int`. A missing entry gives today's plume. 0 means no smoke; 1, 2 and 3 are thin, normal and thick.
- `Crowd`: `var houses: HouseRegistry` (null in CURRENT or when off), set by Town or Battlefield after the crowd exists. The implementer picks the place where both exist and says it in the report.

- [ ] **Step 1: Write `tests/test_house_registry.gd` (failing).** Build an Aldermere town in DAY with its crowd, as other town tests do. Assert:
  - every citizen whose `profile.family` is a house index has `house_of(p) == that house`;
  - farmers have no house;
  - every dwelling with residents has `capacity == residents.size()`;
  - a dwelling given no residents has `capacity == 1`, `inside == 0` and `state == EMPTY`;
  - setting `night_indoors` on 2 of 4 residents gives `inside == 2`, `state == HALF` (2/4 is past a third) and `lit(s, 4) == 2`; 1 of 4 gives FEW and `lit(s, 4) == 1`; 4 of 4 gives FULL and `lit(s, 3) == 3`;
  - a shelter's `inside` equals `crowd.shelters.occupants(s)` after `send_in`;
  - killing every resident gives DEAD; escaping every living resident gives FLED; both work after the Person nodes are freed;
  - the Capital in DAY gives every home anchor a `HOMES` plot;
  - in CURRENT, `crowd.houses == null` and every Structure has `house_lit == -1`.
- [ ] **Step 2: Run it.** `--only=test_house_registry` fails (no class).
- [ ] **Step 3: Implement** the interfaces above, the stubs, the Town wiring and the suite registration.
- [ ] **Step 4: Check.**
  - `--import`, then `--only=test_house_registry` passes, and so does each stub suite.
  - `--only=test_town` and `--only=test_chamber_life` pass.
  - `bash tools/dev/refs_check.sh --only='aldermere_calm'` gives OK (CURRENT untouched).
- [ ] **Step 5: Commit and push** `feat/house-life`. The tracks fork from this commit.

---

The five tracks below need only Task 1. Each runs in its own worktree on its own branch cut from Task 1's commit:
`house/windows`, `house/rest`, `house/life`, `house/day`, `house/sound`.

## Task 2 (Track A): window slots

**Files:** `tools/dev/ref_convert/window_glow.py` (`--slots`), every `assets/pixellab/buildings/*/glow_mask.png` and
`glow_mask_look.png` of a dwelling or shelter set, `src/environment/art/structure_sprite.gdshader`,
`src/environment/art/sprite_view.gd`, `src/environment/art/sprite_art.gd` (slot count), `src/environment/structure.gd`
(`_draw_windows`, `_build_windows`), `src/environment/art/house_art.gd` (window slot index), `tests/test_house_windows.gd`,
`tools/dev/ref_convert/test_window_slots.py`.

**Interfaces:** consumes the Structure `house_*` fields. Produces `SpriteArt.slot_count(sprite) -> int` and sets `s.house_slots` when a sprite loads. Procedural houses set `house_slots` from `_windows`.

- [ ] **Step 1: Write the tests.**
  - `test_window_slots.py`: on a synthetic mask with 3 blobs (two 2 px apart, one far), `--slots` gives 2 slots. The order is bottom-up, then left to right. Red is `(k + 1) * 16`, and alpha is byte-identical to the input. With 16 or more blobs, it caps at 15 slots, and the extra blobs join the nearest slot.
  - `test_house_windows.gd`:
    - every dwelling and shelter set with a mask has `slot_count >= 1`;
    - `house_lit = 0` draws no lit window pixel and `house_lit = house_slots` lights all of them (render one sprite to a SubViewport, or read the material uniforms the view sets);
    - `house_lit == -1` leaves the uniforms unset, so CURRENT is unchanged;
    - procedural houses light exactly `house_lit` windows in DAY/NIGHT and keep their random pattern when it is -1.
- [ ] **Step 2:** Run both; they fail.
- [ ] **Step 3: Implement.**
  - **Tool:** connected components (8-connected), merge groups closer than 2 px, the stable order and the red encoding above.
  - **Assets:** rerun over the sets.
  - **Shader:** uniforms `lit_slots` (int, -1 = old path), `fear_dark`, `shadow_t`, `window_boost`, `fast_flicker` and `day_strength` (DAY 0.35). A pixel is lit when `slot < lit_slots`.
  - **sprite_view:** pushes a uniform only when its value changes.
- [ ] **Step 4: Check.**
  - Both suites pass. `--only=test_town` passes. The refs spot-check `aldermere_calm` and `capital_calm` gives OK.
  - Write a contact sheet of every set's slot numbers (3x, labelled) to the scratchpad and include its path in the report, for the user.
- [ ] **Step 5:** Commit. Push `house/windows`.

## Task 3 (Track B): resting indoors (spec 3a)

**Files:** `src/game/crowd/routine_manager.gd`, `src/game/crowd/person.gd`, `src/game/crowd/crowd.gd` (flush on fright,
alarm and collapse only, if the existing shelter paths cannot be reused), `tests/test_rest_indoors.gd`.

**Interfaces:**
- Consumes `HouseLife.rest_indoors`, `HouseLife.REST_INSIDE`, `crowd.houses.house_of(p)`, `crowd.houses.door_point(s)` and `NightRules.eligible(p, reserved, director)`.
- Produces `Person.rest_indoors` true while resting inside. This sets `inside = true`, `visible = false` and removes the person from the field. It never sets `night_indoors`.
- Add `const REST_COLLAPSE_KILLS := true` in `house_life.gd`. That file belongs to Task 1, so add the constant in this track's own file instead, if needed, and report it.

- [ ] **Step 1: Write `test_rest_indoors.gd`.** In DAY, with a fixed seed:
  - a calm eligible resident who reaches home goes in on a hashed 60% of stays. The same seed gives the same result twice.
  - they come out when the stay ends, through `door_point`.
  - a fright within `ShelterManager.CLEAR_REACH` (8.0) of the house brings everyone inside out at once, with mind FLEE. So does the alarm reaching `AlarmManager.Stage.EVACUATION`, the house burning, or its hp under `ShelterManager.FLUSH_HP` (0.5).
  - a collapse kills or traps them as a shelter's collapse does.
  - a person in a director's `reserved` list, or one the director calls busy, never goes in.
  - a resting person whom a director's charge targets comes out on the next step.
  - in CURRENT, or with `rest_indoors` off, the routine is byte-for-byte as today: the state digest equals the recorded one.
- [ ] **Step 2:** Run; it fails.
- [ ] **Step 3: Implement** in the routine's home arrival, the stay end and the existing shelter flush and collapse paths. Use the same inside rules as `night_indoors`.
- [ ] **Step 4: Check.**
  - `--only=test_rest_indoors,test_routine,test_shelter` pass (use the names of the existing suites that exist).
  - Under the heavy lock, run the mission gates in DAY and NIGHT (`tools/dev` gate scripts for every tier). Report every gate that moves, with its numbers. Do not retune any opposition; fix the rule first.
- [ ] **Step 5:** Commit. Push `house/rest`.

## Task 4 (Track C): HouseLife core

**Files:** `src/game/town/house_life.gd` (the body; keep Task 1's constants and switches as they are),
`src/game/town/chimney_smoke.gd` (draw by `level_of`), `src/game/town/town_pools.gd` (pool alpha follows `lit / slots`,
0 when empty), `tests/test_house_life.gd`.

**Interfaces:** consumes the registry, the Structure `house_*` fields, `crowd.danger_landed(key, points, radius)` and `structure_restored`. It sets the fields every step. It never draws windows itself; Track A does.

- [ ] **Step 1: Write `test_house_life.gd`.** Drive the registry by setting `night_indoors` on residents, then assert after `step`:
  - **Smoke** is level 0 when empty, 1 for FEW, 2 for HALF and 3 for FULL. DEAD and FLED give 0.
  - **Windows:** `house_lit == registry.lit(s, s.house_slots)`.
  - **Shadow:** `house_shadow >= 0` only when FULL, and the gap between sweeps is within `SHADOW_EVERY`.
  - **Door:** `house_door` is 3 for `DOOR_OPEN` (0.6 s) after `went_in` or `came_out`, then 0. DEAD gives 1, FLED gives 2.
  - **Frightened shelter:** `house_fast` is true while `registry.frightened(s)`.
  - **Cathedral:** at 75% of capacity or more, `house_boost > 0` and every slot is lit.
  - **Trapped:** a ruin with `trapped > 0` emits dust at intervals within `DUST_EVERY`, and stops at 0.
  - **Fear at night:**
    - a danger whose radius plus 6.0 reaches a lived-in house gives `house_lit == 0` for a time within `FEAR_DARK`;
    - then `house_lit == 1` for `FEAR_CANDLE`;
    - then it rises by 1 every `FEAR_RETURN_STEP` back to the true count, with no change faster than 3 per second;
    - by day the same timeline thins the smoke one level instead.
  - **Restore:** a destroyed and restored house returns to its live state; a DEAD house stays DEAD.
  - **Pools:** a pool's alpha is 0 for an empty house and scales with `lit / slots`.
  - **CURRENT:** no field is ever set.
- [ ] **Step 2:** Run; it fails.
- [ ] **Step 3: Implement.** Draw the door wedge (night: a light wedge on the street; day: a dark gap) and the dust puffs in this node, in ArtKit palette colours. Timers are hashed per house.
- [ ] **Step 4: Check.**
  - `--only=test_house_life,test_town,test_chimney` pass (use the existing suite names).
  - `"$G" --path . --script res://tests/bench...` is not needed here; the final landing benches.
- [ ] **Step 5:** Commit. Push `house/life`.

## Task 5 (Track D): day life, house dogs and hover

**Files:** `src/game/town/house_day_life.gd`, `src/game/town/house_dogs.gd`, `src/game/ui/house_hover.gd`, `tests/test_house_day_life.gd`.

**Interfaces:**
- Consumes the registry, `battlefield.mouse_ground()`, the targeting state (no hover while a power is aimed), the existing dog breed sprites and the existing building-outline drawing (`town_decor.gd:614`).
- The hover's foot ring uses a ground ellipse drawn in this node, in one colour; no shader is needed.

- [ ] **Step 1: Write `test_house_day_life.gd`.**
  - **Picks:** the washing line goes to 1 in 4 dwellings, window boxes to 1 in 3, a cat to 1 in 6 and a dog to 1 in 3, all by `ArtKit.hash01`. The same seed gives the same picks.
  - **Washing line:** it never stands on a road cell or a footprint.
  - **Birds:** at most 6 on screen.
  - **Day only:** all of it is hidden at NIGHT.
  - **Dead family:** every piece on that house stops.
  - **Fled family:** the washing line and window boxes stay.
  - **Cat:** it leaves when a power lands within `FEAR_REACH` or the house burns.
  - **Dog, family lives there:** it sits at `door_point`.
  - **Dog, resident flees:** it moves toward the first fleeing resident and is gone when they escape.
  - **Dog, family dies:** it is gone.
  - **Dog, power lands near:** it leaves and returns after 20 s.
  - **Hover:** after 0.3 s on a dwelling's footprint, `hovered == s`, and the rings go to exactly its living residents outside. There is none while a power is aimed. It clears when the mouse leaves.
- [ ] **Step 2:** Run; it fails.
- [ ] **Step 3: Implement** with the shapes and periods in spec 7 and 9. Use at most about 40 small shapes on screen.
- [ ] **Step 4: Check.** The suite and `--only=test_town` pass.
- [ ] **Step 5:** Commit. Push `house/day`.

## Task 6 (Track E): house sounds

**Files:** `src/audio/house_sounds.gd`, the new cues in the Sfx catalog file (the one that lists cues and takes), the audio
files under `assets/audio/`, the build entry in `tools/audio/foley.py` if the loop is built there, `assets/audio/CREDITS.md`,
`tests/test_house_sounds.gd`.

**Interfaces:** consumes the registry. Pool model: `FireSounds` (`VOICES := 4`; use 3 here).

- [ ] **Step 1: Write `test_house_sounds.gd`.**
  - The cues `house_voices` (loop) and `rubble_knock` (3 or more takes) are in the catalog.
  - The 3 voices go to the nearest lived-in houses (HALF or FULL) in reach of the screen centre.
  - The volume follows `inside / capacity`; an empty house gets no voice.
  - Voices hush during that house's fear dark.
  - A knock plays with each trapped-dust puff, never the same take twice in a row.
  - Everything is silent in FLOW, `--capture` and headless runs.
- [ ] **Step 2:** Run; it fails.
- [ ] **Step 3: Implement.** Sources must be CC0 library sounds or synth renders. Each source gets a credit line.
- [ ] **Step 4: Check.** The suite passes. Write a listening page or a WAV per cue to the scratchpad for the user.
- [ ] **Step 5:** Commit. Push `house/sound`.

---

## Task 7 (back on `feat/house-life`): merge, captures, landing

- [ ] **Step 1: Merge** `house/windows`, `house/rest`, `house/life`, `house/day` and `house/sound` into `feat/house-life`, one at a time. Run `--import`, then the six house suites, after each merge.
- [ ] **Step 2: Captures for the user**, by day and by night:
  - empty, few, half and full;
  - dead, fled, fear, the frightened shelter, trapped dust and the full cathedral;
  - day life, the dog leaving and the hover;
  - a short animated strip.
  Add the shots to `TOWN_SHOTS` in `src/game/town_debug.gd` and capture with `tools/capture.sh`. Wait for the user's word and tune on it.
- [ ] **Step 3: Landing** (the kak-milestone landing and the memory `check-before-every-merge`).
  1. Add a line to `kak-tools/LANDING_QUEUE.md`.
  2. When it is our turn, run the suite under the lock, every reference unchanged, FLOW alone, and a quiet-machine bench against the last tag.
  3. Fast-forward `feat/Develop-Main` and push.
  4. Remove the queue line.
  5. Update the Ledger and #board, post the change, and tag the Discord idea DONE and close it.
