# Siege engines look: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (native: one session builds it, one fresh reviewer at the end). The look
> is judged by eye after every task, so the tasks are not split over agents.

**Goal:** The ram, catapult and siege tower twice as large and detailed, with bigger crews, stuck arrows, burning wrecks, new stakes and barricades.

**Architecture:** A maker in Python (`tools/dev/engines/`) models each engine from solids and writes one sheet per engine and direction, with a
table `engines.json`: a still base, small patches for the wheels and the moving part, the wreck's frames, a ground shadow, and named points. In the
game `WarEngineArt` loads the table and draws a pose; `WarEngineBody` hangs vertical slices under the engine, each sorted at its own ground line.
The engines' rules stay in `war_ram.gd`, `war_tower.gd`, `war_catapult.gd`; those files only tell the body which pose to show.

**Tech stack:** Godot 4.7.2 GDScript, Python 3 with numpy, scipy and Pillow (ComfyUI's environment).

**Spec:** docs/superpowers/specs/2026-12-31-kak-siege-engines-look-design.md

## Global constraints

- Battle rules unchanged: speed, blows, ranges, stopping places, crew sizes (ram 4, tower 4, catapult 3). `CREW_NEAR` 2.5 and lanes 1.4 stay.
- Pixels keep the world's size: a man is 15 px, engines are drawn 1:1, 7 px to a metre across and 8.58 px up.
- Frame time over the whole Capital battle at most 10 % above today's; no sheet over 2048 px; the engines' sheets under 3 MB together.
- `--engines=old` shows today's engines. No PixelLab credits. No new random draw from the battle's generators (look code seeds its own).
- No name of a Windows account in any file.

## Review focus

1. A man beside a long engine must not flicker in front of and behind it (slices, Task 2).
2. An engine that falls into a pit, freezes or flashes must show the new outline, not the old one (Task 2).
3. A wreck at the wall, on the bridge or over an open hole: it must not hang in the air or block a man (Task 6).
4. The catapult's stone must leave the cup where the cup is drawn (Task 3), and the tower's men must step off its bridge, not out of the air (Task 4).
5. `--engines=old` and a run without a screen must still work, with the same battle (Tasks 2 and 5).

## Tasks

### Task 1: the maker and the sheets

**Files:** create `tools/dev/engines/{wright,ram,catapult,tower,build}.py`, `assets/pixellab/war/engines/*.png`, `engines.json`; test
`tests/test_war_engine_art.gd`.

**Produces:** `engines.json`: `{name: {side: {png, base: [x,y,w,h,dx,dy], wheels: [frames], part: [frames], wreck: [frames], shadow: frame,
ground: [[dx, y]...], points: {head|cup|dock|rope|top: [x,y]}, crew: {push|haul|load: [[x,y]...]}, arrows: [[x,y]...], fires: [[x,y]...]}}}`,
all in px from the engine's foot. A frame is `[sheet x, sheet y, w, h, dx, dy]`.

- [ ] Test first: every frame lies inside its sheet, wheel frames 8, part frames (ram 8, catapult 19, tower 6), wreck frames 6, the sheets' size
      together under 3 MB; the ram's head within 3 px of `RAM_HEAD`; no crew point inside the engine's ground outline.
- [ ] Build, look at both directions at 6x, compare with the written bar, commit.

### Task 2: the ram in the game

**Files:** create `src/game/war/war_engine_art.gd`, `src/game/war/war_engine_body.gd`; modify `war_ram.gd`.

**Produces:** `WarEngineArt.on() -> bool`, `.engine(name, side) -> Dictionary`, `.point(name, side, key) -> Vector2`, `.frames(e, pose) -> Array`,
`WarEngineBody.setup(engine, name) -> WarEngineBody`, `.show(side, pose, over)`, `.wreck()`.

- [ ] Tests: slices tile the picture (every column once); a man in front of the near side sorts after its slice and one behind the far side before
      it, all along the engine; flash, ice and falling use the new picture; `--engines=old` gives today's drawing.
- [ ] Photographs: rolling, at the gate, striking; on and off at the same second.

### Task 3: the catapult

- [ ] Tests: `cup_px(0)` equals the table's cup; the arm is empty while it rolls and winds, loaded from `LOAD_END` to the release; the loader's
      stone path ends in the cup.

### Task 4: the tower

- [ ] Tests: the hinge lies at the wall's front within 3 px when docked; the men's first place on the bridge lies on it.

### Task 5: the crews

- [ ] Crew points from the table; up to six drawn helpers (`WarEngineBody.helpers()`), `round(6 * crew beside / crew size)`, none when it stands
      without a crew, clip by the engine's roll. A helper leaves by falling as the ranks do.
- [ ] Tests: every crew point within `CREW_NEAR - 0.3`; the helpers' number; the battle's 258 outcomes later on GitHub.

### Task 6: arrows, fire, wreck

- [ ] `WarEngineBody.stick(from)` at most 14; the wreck node outlives the engine, burns `BURNS` seconds, collapses over 1.6 s and stays.
- [ ] Tests: the wreck stays after the engine is freed, is no blocker, goes when its ground falls.

### Task 7: stakes and barricade

- [ ] New pictures for `stakes_a`, `stakes_b`, `barricade_whole`, `barricade_broken` and a half-built one, same feet and lengths.

### Task 8: proof and landing

- [ ] Suite and all references on GitHub, crusade gate 258 battles, speed pairs, film to the user, review, `stage.sh`.
