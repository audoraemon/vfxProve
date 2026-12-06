# Descend Transition — design

Date: 2026-12-05. Branch `feat/descend-transition` (worktree `vfxProve-descendfx`), lands via `stage.sh` on `feat/staging`.
Discord idea: "Descend Transition - Black Hole, Cloud Loading Screen, Dive Into Town" (#ideas, PROGRESS).
Concepts (Codex, mood only, not game art): scratchpad `descend_concepts/concept_1_blackhole.png`, `concept_2_clouds.png`,
`concept_3_dive.png`.

## Intent

Entering a night today is a black fade (0.25 s out), a frozen screen while the town builds, the shader prewarm, then a
0.35 s fade in. On some paths (no Fader) the bare green clear colour (`#6e8230`) shows. The user wants the wait to be a
moment of the fiction: the god is pulled up through a black hole into the sky, the sky full of clouds is the loading
screen, and when the town is ready the clouds split from the centre and the view dives down onto the town.

The user handed the how to Claude ("design it and start building"), then decided three things after seeing the concepts
(2026-12-05), marked **[user]** below:
- **[user, review of v2, 2026-12-06] The clouds move aside, nothing at the centre.** Overrides the round-2 line below where they differ.
  **No touchdown gust** (no leaves, no dust ring, no camera overshoot or dip): the camera eases smoothly onto the intro zoom, the wind
  fades into the town's ambience, then the HUD appears. **No tear:** each cover wall stays whole and slides off its own side like a
  curtain drawn back, as 2-3 depth layers of its own art (front faster, back slower: parallax), easing in then accelerating out and
  growing slightly as the camera passes; the soft painted inner edges lead, with a few lagging wisps; no cut lines, no torn pieces, no
  shreds. **A** is a gentle outward breath just before they move. **Falling mist:** 2-3 thin translucent wisps of the cloud art drift
  past the camera in the fall; the far puffs stay at their depths. **C** stays, lighter at NIGHT. **Sound:** the rip is replaced by a
  soft wide whoosh of air panning out to both sides as the clouds part (procedural); the wind and the landing whump stay.
- **[user, review of art pass A, 2026-12-05] No added light.** The seam of light (it read as lightning) and the light pillar with its
  ground circle are removed: the look stays physical (clouds, wind, shadow). Instead: **A** the cover walls swell and roll in toward the
  centre (billowing, the torn edge stirring) for ~0.25 s while the wind rises, then tear as before; **C** the clouds' shadows lie on the
  town and slide off the screen's edges during the fall, the town brightening into its own light by touchdown; **D** a touchdown gust
  rings out from the landing spot (leaves and dust flying outward, gone by touchdown) with a small camera settle. None of A/C/D in the
  short transition or after a skip. **Natural sounds:** the wind, the rip and the landing are procedural recordings of air (noise and
  oscillators, `tools/audio/procedural/`), not sfxr; set a little under the battle music; the wind fades into the town's ambience.
- **[user] Painted cloud layers**, as close to concept 2 as possible, not procedural code clouds.
- **[user] Tilted real town dive.** The real isometric town drawn on a tilted plane that flattens into the normal view as
  you land. Not a painted aerial view, and not a plain zoom.
- **[user] Higher-detail painted clouds**, approved and committed 07e18320 (1056x594 per layer, 96 colours).
- **[user] A real fall from the sky** down to just above the town (see Split + tilted dive).
- **[user, review of the first build] No god figure in the vortex.** The painted figure did not read as a god.
- **[user, review of the first build] No tilted captured town.** It looked unnatural and showed empty space round the
  picture. The dive uses the real world camera instead: the frozen mission's camera zooms from `DIVE_FROM_ZOOM` 0.35 to
  the intro's 0.85 at the intro start point, through `clamp_view`, with a public, render-only `Mission.dive_camera()`.
  The height comes from the cloud tear, the cloud layers falling past, haze and speed lines. This supersedes "Split +
  tilted dive" and the display scaling below.
- **[user, art-direction review] Full transition only for MANIFEST/DESCEND and Remembrance.** Restart and Again always
  use the short version.
- **[user, art-direction review] Pass A now:** light pillar, anticipation seam, a tear (not a slide), no flat far band,
  and sound. Pass B later (plan Task 3b).
- **[user] Cut to the Chamber first.** In the god flow the vortex tears open in the God's Chamber room, as in concept 1.
Every other call is Claude's.

## Goals

- Replace the black fade on every entry into a night through `Game._faded_into_mission()`. That covers
  `prepare:manifest` (MANIFEST / DESCEND), `results:replay` (Again), `pause:restart` and `tree:remember`.
- Three beats:
  1. **Pull-up (about 0.9 s).** A vortex over the current screen.
  2. **Clouds.** Shown while loading, at least 1.0 s once fully shown.
  3. **Split + dive (about 1.1 s).**
- The cloud screen shows the night: mission name, Night or Day, and tier. A God Night also shows the god's name.
- Moonlit blue clouds for a NIGHT look, warm gold clouds for DAY (and for CURRENT).
- No bare green frame is ever visible on these paths.
- The town's heavy resources start loading on other threads the moment the player commits, so the frozen part of the
  build is shorter.
- A "Short transitions" option in Options. It skips the pull-up and the dive; the clouds stay only while loading
  (no minimum).
- A click skips ahead:
  - during the pull-up, it jumps to the clouds;
  - during the dive, it lands at once;
  - the clouds still wait for the town.

## Non-goals

- `_continue_night()` (BEGIN between acts) keeps its black fade: the same town carries on, nothing loads.
- Results, interlude and pause keep what they do.
- No reverse transition (leaving a night) in this pass. It is noted for later.
- No change to the simulation, the mission intro, camera rules, references or gates.
- No PixelLab art. Painted layers come from Codex CLI on the user's plan, fitted to the pixel grid.

## Anti-goals (a failure even if it works)

- The transition changes a mission's outcome, seed or timing. References must not move.
- A black or green flash between beats.
- The night's clock, the crowd or the intro running under the clouds. The mission stays frozen until the split.
- A cloud screen that never leaves because a signal was missed. The ready check must be robust, with a hard fallback.
- Licensed-library sounds (Sonniss etc.) in the public repo.

## Constraints

- Godot 4.7.2, GDScript.
- The world draws in `WorldView`'s SubViewport, shown by a `TextureRect` (`display`) at the root origin. The UI is in the
  root. `Fader` is a `CanvasLayer` at layer 100.
- `Mission` emits `prewarmed` after `FxParts.prewarm` (about 81 frames). `Game` already awaits it, plus 2 frames, before
  the fade-in.
- The camera API is `CameraShake.zoom_to()`; nothing writes `zoom` directly (a lint test enforces this). This design does
  not touch the camera.
- Headless runs (suite, refs, gates) never show the transition: the node does nothing when
  `DisplayServer.get_name() == "headless"`. The old Fader path is kept as the headless and fallback path.
- FLOW (windowed) goes through the real transition. It must still pass alone on a quiet machine.
- Settings live in `user://kak_settings.cfg` (`Settings`). Scripted windowed runs use `user://test_*` files only.

## Approaches considered

1. **Overlay node plus fake dive by scaling the world's display (chosen).** A `DescendTransition` CanvasLayer above
   everything draws the vortex (a shader on a screenshot of the current screen), the clouds and the title. The dive
   scales the `WorldView.display` rect from about 0.55 to 1.0 about the screen centre, while cloud masses rush outward
   and speed lines streak. A dark sky backdrop sits behind the shrunk display.
   - Pro: render-only. The camera, intro and sim are untouched, so references cannot move.
   - Con: the town is briefly drawn below 1:1, so pixels are uneven for about 1 s. This is acceptable in motion.
2. **Real camera dive.** Zoom the battlefield camera from the player's zoom-out limit to the intro zoom.
   - Rejected. It fights the mission intro's own 2 s sweep (`INTRO_FROM_ZOOM`, `_tour`). Below the zoom limit, void can
     show (`TownFloor.keep_in_view` only guarantees the player's range). It would touch `sim_zoom` and risk references.
3. **Separate loading scene with a background-thread town build.** Build the whole Mission off the main thread.
   - Rejected. Godot scene-tree work is not thread-safe, so it is a large refactor of `Town.build` and `Mission.start`.
     Threaded resource loading (below) gets most of the gain for a fraction of the risk.

## Design

### `DescendTransition` (new, `src/game/ui/descend_transition.gd`)

A CanvasLayer at layer 101 (above the Fader), process mode ALWAYS, and ignoring time scale. One per Game, made next to
the Fader.

API (awaitable):

- `pull_up(info: Dictionary, short := false) -> void`
  - Captures the current root viewport image into an `ImageTexture`.
  - Plays the vortex over it (skipped when `short`).
  - Ends with the cloud sky fully covering the screen.
  - `info`: `{title: String, line: String, look: int}`. `line` is e.g. "Night · Tier 2" or "Day · Tier 1 · <god name>".
    `look` is `Town.Look`.
- `set_ready() -> void`: the town is built, prewarmed and drawn twice. The clouds may now leave once the minimum
  (1.0 s, or 0 when short) has passed.
- `dive(display: Control, short := false) -> void`
  - Awaits ready and the minimum.
  - Plays the split and the dive (skipped when `short`, then it is a 0.2 s cloud fade).
  - Restores `display` exactly: scale 1, `pivot_offset` and position as found.
  - Hides itself.
- `skip()`, also on any mouse click or key press while visible:
  - during the pull-up, jumps to the full sky;
  - during the dive, jumps to the end.
- `phase() -> int`: IDLE, PULL, SKY, DIVE.
- Fallback: if `set_ready()` has not come 20 s after `pull_up` ended, the transition calls `push_warning` and
  `set_ready()` itself, so the screen never sticks.

Drawing (fitted to the 640x360 art grid, shown with nearest filtering):

- **Chamber cut [user] (god flow only).**
  - When the night is entered from the god flow (`_in_endless`), the pull-up first shows the God's Chamber room for about
    0.4 s: its existing layer art (`assets/chamber/*.png`, laid out as `ChamberLayout` / `GodChamber` lay it out).
  - Then it tears into the vortex.
  - Every other entry (board MANIFEST, results Again, pause Restart, Remembrance) swirls a screenshot of the current
    screen instead.
- **Vortex.** A canvas shader on the source texture (the Chamber or the screenshot).
  - It swirls (angle grows toward the centre, over time) and pinches the image into the centre.
  - A dark core grows, with a thin violet-and-gold ring at its edge.
  - Spiral light streaks, violet `#8a5cff` and gold `#ffd27a`.
  - A few chunks of the source fly in (cut rects of the texture spiralling into the core).
  - **God rising:** the painted gold god silhouette (`god_rising.png`) is pulled up from the lower centre into the core,
    shrinking and spinning slightly.
  - It ends fully dark, then the sky fades up from the core outward over the last 0.2 s.
  - Quantize the shader output to the art grid.
- **Clouds [user: painted].** Painted Codex layers for NIGHT and DAY (CURRENT uses DAY), fitted to the grid:
  - `<look>_sky.png` is the opaque backdrop: sky gradient, moon or sun, stars, faint town glow.
  - `<look>_far.png` is a far cloud band, keyed to transparent.
  - `<look>_near.png` holds the near cloud masses left and right, keyed to transparent, with the centre open.
  - The layers drift sideways slowly at different speeds (parallax; far slow, near faster). They are drawn a little larger
    than the screen, so the drift never shows an edge for the 20 s fallback.
  - A gentle vertical bob on the near layer.
  - Art pipeline:
    - Codex paints at about 1672x941.
    - A fit script (`tools/dev/descend_art/fit_layers.py`) box-downscales to the art grid, quantizes to at most 48 colours
      per layer, and keys the magenta (`#FF00FF`) background to alpha with a hard cut.
    - Its output goes to `assets/descend/`.
    - The user sees the fitted layers before they are committed.
- **Title plate.**
  - Mission name in the game's existing pixel title font, cream on a dark plate with a thin frame (concept 2's plate
    shape).
  - The `line` under it, smaller.
  - Three slow-pulsing amber dots under that while not ready. When ready they stop and the clouds leave.
- **Fall through the sky [user, 2026-12-05].** This replaces a flat split. The camera falls forward through depth:
  - Each cloud layer has a depth: sky, far band, near masses, plus a thin mist or wisp layer.
  - Layer scale is `1/(z_layer - z_cam)` about the screen centre, so the near clouds swell and blow past the edges
    first, then the far band, then the mist.
  - Each layer fades as it passes the camera, with a slight left/right split bias so the centre clears first.
  - The real town appears far below as a tiny, steeply tilted plane under the sky's haze (about 70% at the start,
    fading to 0).
  - It grows from `DIVE_FROM_SCALE` about 0.15 to 1 and flattens into the iso view. It falls fast through the middle and
    brakes in the last 25%, pulling up just above the rooftops.
  - Radial speed lines and a vignette are strongest mid-dive.
  - A tiny landing settle (1.03 to 1.0 over 0.12 s), with no shake.
  - `DIVE_SECONDS` is about 1.8.
- **Split + tilted dive [user] (superseded in part by the fall above).**
  - The far and near layers split at the screen centre into left and right halves. These slide outward, accelerating,
    and grow, as if rushing past.
  - A widening clear ellipse opens from the centre. Short additive speed lines radiate from the centre.
  - The real town shows through. `WorldView.display` is drawn through a perspective-plane shader (a projective warp done
    in the fragment shader):
    - It starts as a far, steeply tilted plane: the town small, its top edge receding toward a horizon, seen from high
      above, like concept 3.
    - It flattens into the normal isometric view (identity warp) while its scale eases from `DIVE_FROM_SCALE` to 1, both
      ease-in-out cubic, over the dive.
    - At the end, the shader material is removed, so the display is exactly as before.
  - A sky backdrop (the look's `_sky.png`, layer -1, under the world) fills what the warped town does not cover, so no
    green.

### Game wiring (`src/game/game.gd`)

`_faded_into_mission()` becomes:

1. Start a threaded prewarm of the mission's heavy resources: `MissionPrewarm.start()`, modelled on `ChamberPrewarm`.
   Its paths: `MISSION_SCENE`, the sprite art, decor and people textures that `Town.build` and `Crowd` load, and
   `PrepareScreen` is not needed. Headless is a no-op.
2. `await _transition.pull_up(info, short)`. `info` comes from the def `go_to(MISSION)` is about to use:
   - mission name, tier, look (`GodNight.look_for` in the god flow, else the mission's look);
   - the god's name in the god flow.
3. Music as today: mood cleared, `battle`, the start sting. These play behind the clouds.
4. `go_to(Screen.MISSION)`. This is the synchronous build, a frozen cloud frame for its length.
5. Freeze the new mission at once: `set_frozen(true)`. Await `prewarmed` and two frames, then `_transition.set_ready()`.
6. `_mission.set_frozen(false)` as the split begins, so the intro plays under the dive.
   `await _transition.dive(world display, short)`.
7. Queued MANIFEST or Restart handling stays as it is (`_mission_queued`).

Headless, or when the transition is unavailable, keeps the old Fader path unchanged.

Every `go_to(Screen.MISSION)` reached without a Fader (`_play_start`, Remembrance, the `--show` and test setups,
`_flow_tour`) gets the sky backdrop shown before the build, instead of bare green. The cheap fix is to set the default
clear colour to the night sky colour `#141a33` during a build. `Mission._ready` sets `CLEAR` (green) again later, which
is fine once the town draws over it. This is the "never green" rule for paths outside the transition.

### Setting

- `Settings.short_transitions: bool` (default false), saved under `[view]`.
- `OptionsPanel` gets its first toggle row, "Short transitions", drawn in the panel's style: a box that is ticked or not,
  toggled by a click or Enter.

### Sound

Optional in this pass. Only sounds already in the repo's SFX catalog, or new sfxr-made sounds (the repo's own sfxr
pipeline), may be used: a low rising hum on the pull-up, soft wind in the clouds, a whoosh on the split. No licensed
library sounds.

### Dev tools

- `--transition-preview[=night|day]` on `game.tscn`: plays the transition alone over a stand-in screen and a stand-in
  town capture. It loops, for looking at it.
- `--capture-descend`: writes PNG frames at fixed fps to `res://captures/descend/` (pull, sky, dive). These are the
  review captures and the user's proof.
- A launcher: `Desktop\KAK Test Builds\Play - Descend transition.bat` (the user's rule: every test request comes with a
  .bat). It runs the game normally from the branch's worktree.

## Testing

- Headless unit suite `test_descend_transition`, registered in `tests/run_all.gd`:
  - The phase machine with a fake clock: pull, then sky, then dive, then idle.
  - The 1.0 s minimum and the short mode's 0.
  - `skip()` in each phase.
  - The 20 s fallback.
  - `dive()` restores the display's scale, pivot and position exactly.
  - It does nothing headless when not forced.
  - The info line text for NIGHT, DAY and God Night.
- `test_settings` (or the existing settings test): `short_transitions` round-trips through the cfg.
- Existing suites that cover `game.gd` flow and options must stay green.
- FLOW alone (heavy, exclusive, seat) on a quiet machine before landing.
- References: none should move. Land with `--refs` on the touched area only if anything in `mission.gd` changes. The
  design touches no mission sim, so the expected answer is none.

## Left to the builder

- Exact easing curves, drift speeds, the tilt angle, and the streak count. Match the concepts' mood.
- Which textures `MissionPrewarm` lists. Measure the frozen build time before and after with
  `Time.get_ticks_msec()` around `go_to(MISSION)`, and report both numbers.
- Where `--transition-preview` hooks into `game.gd`'s existing `--show` handling.
