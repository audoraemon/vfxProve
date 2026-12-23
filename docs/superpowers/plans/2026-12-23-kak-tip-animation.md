# Tutorial Spotlight Animation (B) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The tutorial's spotlight closes in on its target, lands with a flash, glides between cards and opens out on close (style B).

**Architecture:** All in `TipOverlay` (`src/game/ui/tip_overlay.gd`). A small phase machine (NONE, OPEN, SHOWN, GLIDE, CLOSE)
driven by `advance(dt)` with real time; `_paint` draws from the animated values (`hole_drawn`, `dim_alpha`, card alpha/offset,
ripple, arrow). Public card API and input rules unchanged. Reference only: spike commit `46961b28` on branch `spike/tip-anim`
(worktree `C:/BURIN_NITRO/Godot/GIT/vfxProve-tipanim`), its style `b` path. Do not copy its `--tip-anim`/`--tip-demo` flags,
style `a`/`c` code, typing or sparkles.

**Tech Stack:** Godot 4.7.2 GDScript; tests in `tests/test_tip_overlay.gd` (run by `tests/run_part.gd`).

**Spec:** `docs/superpowers/specs/2026-12-23-kak-tip-animation-design.md` (and the Tutorial spec `2026-12-23-kak-tutorial-design.md`).

## Global Constraints
- Worktree `C:/BURIN_NITRO/Godot/GIT/vfxProve-tutorial`, branch `feat/tutorial` (= origin/feat/staging f7d143cd). Never push by hand.
- `G=/c/BURIN_NITRO/Godot/GIT/kak-tools/godot.sh`; every Godot run goes through `$G`. Focused: `$G --headless --path . --script res://tests/run_part.gd -- --only=test_tip_overlay.gd`
  — pass = `suites=K checks=N failures=0` with K >= 1, N > 0 (checks=0 is a failure).
- Numbers (exact): OPEN_T 0.35 (ease-out cubic), FLASH_T 0.2, RIPPLE 10.0 px, RIPPLE_T 0.3, CARD_IN 0.15, RISE 6.0 px, GLIDE_T 0.3 (ease-in-out),
  OLD_FADE 0.1, CLOSE_T 0.2, HOLD 0.08, arrow bob 3.0 px at 1.5 Hz. Existing DIM 0.6, GROW, OUTLINE, PULSE_* unchanged.
- No new art or sounds; shapes in UiTheme colours; the `ui_notice` chime moves from `show_card` to landing.
- Real time: `_process` computes dt from `Time.get_ticks_usec()` (clamped to 0.1 s), never the scaled delta.
- `is_up()`, `choice_up()`, `has_point()`, card input, Esc, confirm: unchanged and true from the moment `show_card` is called; after
  `hide_card` they are false at once (the close animation is drawing only and takes no input).
- Tips stay off in scripted runs; no reference row may move; FLOW (`--flow-test`, its `_flow_tutorial` path) must still pass.

## Review Focus
- A press (Enter, Space, click on Next) during OPEN or GLIDE: animation snaps to its end, then the press acts as today (no lost or doubled press).
- Chained cards (`hide_card` then `show_card` within HOLD): glide, dim never dips below DIM, the chime plays once per landing.
- Suspend during OPEN/GLIDE, then resume: nothing drawn while suspended; on resume the open replays from the start.
- Window resize or `update_target` mid-OPEN/GLIDE: the animation ends exactly on the live target's hole.
- `show_choice` (the guided-night offer, the skip confirm) over or without a card: drawn as today, not broken by the phase machine.

---

### Task 1: Animated spotlight in TipOverlay

**Files:**
- Modify: `src/game/ui/tip_overlay.gd`
- Test: `tests/test_tip_overlay.gd` (new `_anim(t)` section called from `run`)

**Interfaces:**
- Produces (public, used by tests): `signal landed`; `func advance(dt: float) -> void`; `func animating() -> bool`;
  `func hole_drawn() -> Rect2`; `func dim_alpha() -> float`; `func card_alpha() -> float`; `func arrow_rect() -> Rect2` (empty when none).
- Unchanged: `show_card`, `show_choice`, `update_target`, `suspend`, `hide_card`, `is_up`, `choice_up`, `has_point`, `handle`, signals.

- [ ] **Step 1: Write the failing tests** in `tests/test_tip_overlay.gd` `_anim(t)` (build the overlay as the existing sections do; drive with `advance`, never wall time):
  - open: right after `show_card` from nothing: `dim_alpha() == 0`, `hole_drawn()` = whole area, `card_alpha() == 0`, `animating()`;
    after `advance(0.175)`: hole strictly inside the area and strictly containing the target hole; after a total 0.35: `hole_drawn() == TipOverlay.hole(target)`,
    `dim_alpha() == DIM`, `landed` emitted exactly once; card alpha 0 before landing, 1 after a further 0.15; `animating()` false after 0.35 + RIPPLE_T.
  - glide: `hide_card` then `show_card(new)` within 0.05 s: `dim_alpha()` stays DIM at every 0.05 s step; at +0.15 the hole lies between old and new
    (not equal to either); at +0.3 equals the new hole; `landed` once more.
  - close: `hide_card`, then advance 0.08 + 0.2: `dim_alpha() == 0`, overlay not visible; `is_up()` false immediately after `hide_card`.
  - snap: during OPEN, Enter on an explain card emits `next_pressed` exactly once (as the existing `_input` section expects) and `animating()` is false.
  - suspend: `suspend(true)` mid-OPEN draws nothing; `suspend(false)` restarts OPEN (`dim_alpha() == 0`, `animating()`).
  - moving target: `update_target(other)` mid-OPEN; the open ends exactly on `hole(other)`.
  - arrow: kind `action` → `arrow_rect()` has area, does not intersect the card rect nor the hole; kind `explain` → empty.
- [ ] **Step 2: Run and see them fail.** `$G --headless --path . --script res://tests/run_part.gd -- --only=test_tip_overlay.gd` → failures > 0 (missing methods).
- [ ] **Step 3: Implement** the phase machine and drawing in `tip_overlay.gd` per the spec table. Approach: keep `_hole` as the live target hole;
  animated values are derived each `advance`. HOLD: a `hide_card` starts a 0.08 s wait; a `show_card` inside it becomes a GLIDE from the drawn hole,
  otherwise the CLOSE runs. Input during OPEN/GLIDE: call a `_finish()` that sets the end state (and emits `landed` + chime if not yet) before the
  existing handling. Ripple: second outline grown 0..RIPPLE px, alpha 1..0 over RIPPLE_T after landing; flash: frame alpha 1 for FLASH_T, then the pulse.
  Arrow: chevron beside the hole on the side away from the card, bobbing toward the target.
- [ ] **Step 4: Run the tests and the other tip suites.** `--only=test_tip_overlay.gd`, then `test_tips.gd`, `test_tip_rects.gd`, `test_mission_tip_host.gd`,
  `test_mission_tips.gd`, `test_guided_night.gd` → each `failures=0`, checks > 0.
- [ ] **Step 5: FLOW alone** (no other Godot running): `$G --path . -- --flow-test` as `tools/dev` runs it → same pass count as before (251), 0 failures.
- [ ] **Step 6: Look at it.** Record one short clip with the real game (`--write-movie` PNGs at 30 fps, `-- --tips-test`, see the spike's `--tip-demo`
  recipe only for how; drive by hand-free means or a temporary local flag you do not commit) or capture 4 frames: open mid-way, landed, glide mid-way, action arrow. Read them.
- [ ] **Step 7: Commit** `feat: tutorial spotlight closes in, glides between cards and opens out (style B)`.

### Task 2: Land
- [ ] Privacy grep of the diff for the user's Windows account name: 0 hits.
- [ ] `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/ci.sh --wait --seat=tipanim` on the branch head → all parts green.
- [ ] Claim a seat, `kak-tools/stage.sh` onto `feat/staging` → `PUSHED`; release the seat.
