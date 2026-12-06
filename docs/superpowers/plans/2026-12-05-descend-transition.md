# Descend Transition Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Replace the black fade into a night with pull-up vortex, cloud loading screen and split-and-dive (spec below).

**Architecture:** One render-only `DescendTransition` CanvasLayer (layer 101) driven by `Game._faded_into_mission()`. The
dive scales `WorldView.display`. A threaded `MissionPrewarm` starts at the click. Headless keeps the old Fader path.

**Tech Stack:** Godot 4.7.2 GDScript and canvas shaders. Tests: `tests/run_part.gd` suites.

**Spec:** `docs/superpowers/specs/2026-12-05-descend-transition-design.md`. It is binding: read it first.

## Global Constraints

- Render-only. No change to the mission simulation, seed, intro, camera (`CameraShake.zoom_to` only, never `zoom =`),
  references or gates.
- Headless (`DisplayServer.get_name() == "headless"`) never shows the transition and keeps the old Fader path. A static
  `test_force` flag lets tests drive it headless; tests always put it back.
- Timings:
  - pull-up about 0.9 s;
  - clouds at least `MIN_SKY := 1.0` s (0 when short);
  - dive about 1.1 s;
  - fallback `READY_FALLBACK := 20.0` s.
- Palettes, exactly as the spec gives them (NIGHT and DAY hex values).
- Every UI outline or polyline draw call gives its width as a positive literal or an UPPER_CASE constant
  (`test_ui_scale` rule).
- No PixelLab. No licensed library sounds. Cloud layers and the god silhouette are painted (Codex), fitted by
  `tools/dev/descend_art/fit_layers.py` into `assets/descend/`. The vortex is a shader. The dive is a perspective-plane
  shader on `WorldView.display`, removed at the end.
- Scripted windowed runs use `user://test_*` files, never `kak_save.cfg` or `kak_settings.cfg`.
- Stage files by name (never `git commit -a`). Commit trailer: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- A new `class_name` or a fresh worktree needs `--headless --path . --import` before headless runs.
- Godot binaries: console `C:/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe`, windowed `..._win64.exe`.
- Focused tests:
  `"$G" --headless --path . --audio-driver Dummy --script res://tests/run_part.gd -- --part=1 --of=1 --only=<substr>`.

## Review Focus

- Quickly clicking MANIFEST twice, or Restart during the dive: no double transition and no lost queued action
  (`_mission_queued`).
- A window resized mid-transition: the clouds and the vortex fill the new size, and `display` is restored to the new
  layout.
- Hit-stop or time scale: the transition never slows down (it ignores time scale).
- A mission that refuses to start or frees itself while the clouds are up: the fallback lifts the clouds over whatever
  is there, with no stuck screen.
- Short transitions on: no vortex and no dive, and the clouds show only while loading.

---

### Task 0 (controller): painted layers

- [ ] Codex paints `night_sky/far/near`, `day_sky/far/near` and `god_rising` (prompts in the scratchpad
  `descend_art/`).
- [ ] `tools/dev/descend_art/fit_layers.py` fits them: box-downscale to the 640x360 grid (the god to about 120 px tall),
  quantize to at most 48 colours, key `#FF00FF` to alpha with a hard cut. Output goes to `assets/descend/`.
- [ ] Show the user before committing.

### Task 1: `DescendTransition` node + preview + unit suite

**Files:**
- Create `src/game/ui/descend_transition.gd`, `src/game/ui/descend_vortex.gdshader`, `tests/test_descend_transition.gd`.
- Modify `tests/run_all.gd` (register the suite) and `src/game/game.gd` (only the `--transition-preview` hook).

**Produces:**
- `class_name DescendTransition extends CanvasLayer`
- `enum Phase {IDLE, PULL, SKY, DIVE}`
- Methods:
  - `pull_up(info: Dictionary, short := false) -> void` (awaitable)
  - `set_ready() -> void`
  - `dive(display: Control, short := false) -> void` (awaitable)
  - `skip() -> void`
  - `phase() -> Phase`
  - `static func info_line(look: int, tier: int, god_name := "") -> String`
- `static var test_force := false`
- `func advance(dt: float) -> void`: the testable clock. `_process` calls it with real delta.
- Constants: `MIN_SKY`, `READY_FALLBACK`, `PULL_SECONDS`, `DIVE_SECONDS`, `DIVE_FROM_SCALE := 0.55`, and the palettes.

**Steps:**
- [ ] Write the unit suite first: phases, the minimum, short, skip per phase, the fallback, display restore, the headless
  no-op, `info_line`. Run it and watch it fail.
- [ ] Implement the node per the spec: the Chamber cut, the vortex shader with flying chunks and the rising god, the
  painted parallax cloud layers, the title plate, the split, and the tilted-plane dive shader. Run the suite until it
  passes.
- [ ] Add `--transition-preview[=night|day]`, which loops the transition over a stand-in screen, and
  `--capture-descend`, which writes PNG frames (about 12 per beat) to `res://captures/descend/`.
- [ ] Run the capture windowed. Read the frames yourself and compare them with the concepts in
  `C:/Users/dorae/AppData/Local/Temp/claude/b7689555ff9a3849/3b003759-3050-4a07-95f0-5f29d0c7db52/scratchpad/descend_concepts/`.
  Iterate on looks until they read well. Copy the final frames to
  `C:/Users/dorae/AppData/Local/Temp/claude/b7689555ff9a3849/3b003759-3050-4a07-95f0-5f29d0c7db52/scratchpad/descend_caps/t1/`.
- [ ] Run `test_ui_scale` and the new suite. Then commit.

### Task 2: Game wiring + MissionPrewarm + never-green + setting

**Files:**
- Create `src/game/ui/mission_prewarm.gd`.
- Modify `src/game/game.gd`, `src/game/settings.gd`, `src/game/ui/options_panel.gd`, and the relevant tests (settings,
  options, the new suite).

**Consumes:** the Task 1 API.

**Steps:**
- [ ] Rewrite `_faded_into_mission()` per the spec's "Game wiring" steps 1 to 7.
  - Freeze the mission until the split.
  - Keep the headless Fader path byte-for-byte the same behaviour.
  - Log a `descend_build_ms=<n>` line around `go_to(MISSION)`.
- [ ] Add `MissionPrewarm`, modelled on `ChamberPrewarm`.
  - Use threaded requests for `MISSION_SCENE` and the town and crowd textures.
  - It is a no-op headless.
  - Measure `descend_build_ms` with and without it, windowed, and report both.
- [ ] Never-green: set the default clear colour to the night-sky colour before every fader-less `go_to(Screen.MISSION)`.
- [ ] Add `Settings.short_transitions` (`[view]`, default false, round-trips) and the first toggle row in `OptionsPanel`,
  "Short transitions".
- [ ] Add tests: the settings round-trip; the options toggle; game flow with the transition forced (MANIFEST, then the
  mission frozen until the dive, then unfrozen; a queued Restart still runs).
- [ ] Run focused suites (`test_descend_transition`, settings, options, `test_ui_scale`, anything covering `game.gd`
  flow). Then run `bash tools/dev/run_suite_parallel.sh 8` through
  `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "descend-transition: suite" -- ...`. Then commit.

### Task 3: Art-direction pass A (the user's picks 1-5, 2026-12-05)

Files: `src/game/ui/descend_transition.gd`, its shaders, the sound catalog entries, and the unit suite.
- [ ] **Light pillar.** A soft beam of moonlight (NIGHT) or sunlight (DAY) falls through the cloud opening onto the
  landing spot. It is visible from the tear and fades as you touch down. It stands for the god's arrival.
- [ ] **Anticipation.** About 0.25 s before the tear, a thin seam of light cracks down the centre and the cover walls
  bulge slightly. Then they rip.
- [ ] **Tear, not slide.** Split each cover wall into 2-3 pieces at different speeds, inner wisps lagging and curling,
  and shredded cloud puffs flying past the camera.
- [ ] **No flat band.** The far layer no longer crosses the screen as one long strip mid-fall. Break it into separate
  puffs at different depths, so the camera falls between clouds.
- [ ] **Sound.** Wind builds through the fall, a tearing whoosh at the rip, a soft low thump at the landing, town
  ambience fading in. Use repo-made sounds only (sfxr or the existing catalog), never licensed library audio.

### Task 3b: Polish pass (later; the user's picks 6-11)

- Aim the fall at the town's heart, drifting to the intro start in the last part.
- Colour shift with height (cool and pale high, warm low), with more haze at the top of the screen.
- Black hole into the sky: you burst out above the clouds, with no blob reveal.
- A living loading screen: night lightning in the clouds, day birds, an omen or tagline line.
- The HUD fades in staggered after the landing.
- Pixel-snapped layer motion, with no shimmer.

### Task 4: Real-game captures, launcher, FLOW

- [ ] `--capture-descend` through the real path (MANIFEST from a god-flow Prepare, NIGHT and DAY) into
  `C:/Users/dorae/AppData/Local/Temp/claude/b7689555ff9a3849/3b003759-3050-4a07-95f0-5f29d0c7db52/scratchpad/descend_caps/real/`.
- [ ] Write `Play - Descend transition.bat` in the user's `Desktop\KAK Test Builds\`. The desktop is OneDrive-redirected:
  get it with `[Environment]::GetFolderPath('Desktop')`.
- [ ] Run FLOW alone with a seat, through heavy.sh, exclusive.
