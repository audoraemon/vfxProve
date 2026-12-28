# Crusade War: the climax and the ending. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Halcyon's knights and Champion ride in when the spirit is low and really strike before the battle is decided; a won battle ends with the host running.

**Architecture:** A small pure state machine (`WarLastCharge`) says when the third wave is called, sets out and has struck; `WarMorale` owns the
lock on Halcyon's spirit; `CrusadeDirector` feeds both and moves the bodies. The ending is its own class (`WarRout`), stepped by `Mission` while it
plays the ending, and never by a scripted run.

**Tech stack:** Godot 4.7.2, GDScript, the repo's own test runner (`tests/run_part.gd`).

**Spec:** docs/superpowers/specs/2026-12-28-kak-crusade-climax-design.md (approved by the user, 2026-12-28). It binds; this plan adds files, names and tests.

## Global constraints

- Halcyon's and our sizes, health, blows, commanders and shares do not change. Tunable: 50 %, 16 s, 20 %, 15 s, 60 s, and the scripted players.
- Foot marches at today's pace and charges at 1.2 times it for the last 6 units; mounted men gallop at 1.6 (CW3-1, the user's ruling).
- Frame time, mean and slowest 1 %, at most 10 % above today's, on screen.
- No soldiers' marching sound. No new art.
- Scripted runs end as they do now: the ending changes no recorded battle.
- No unseeded randomness; nothing O(n^2) over all figures in a frame; dictionaries keyed by figures follow the brief's rules.
- Never write the Windows account name into a tracked file. Never push. Full suites and references run on GitHub, by the controller.
- Plain normal prose in code, comments and commits. Every open decision is a `Ruling: CX-<task>-<n>` line in the report.

## Review focus

1. A power kills two thirds of the knights in their camp before the call: the lock stays shut until the rest set out, then opens; if every knight is dead the Champion still comes and the battle can still be won.
2. The spirit is at 20 % when the Champion is felled: his 40 is owed and paid as the lock opens, once; the bar never jumps up.
3. The knights are called while a body of wave 2 stands on the road or in the gateway: nobody overlaps, no body's hour moves, the knights still ride.
4. Our line's end company is broken or dead when the knights arrive: they go for the next living company, then the gate's front; they never stand still.
5. The player skips the ending in its first second, restarts during it, or pauses in it: no frozen time scale, no second result, no freed figure.

---

### Task 1: The lock and the call (lane A)

**Files:** modify `src/game/war/war_morale.gd`; create `src/game/war/war_last_charge.gd`; test `tests/test_war_morale.gd`, create `tests/test_war_last_charge.gd` (add it to `tests/run_all.gd`).

**Produces:**

```gdscript
# WarMorale
const LOCK_FLOOR := 20.0
const LOCK_OPENS_IN := 15.0
var owed := 0.0                   # what the lock held back of the Champion's fall
func lock() -> void               # theirs_floor = LOCK_FLOOR, not opening, nothing owed
func open_lock() -> void          # from now on step() lowers the floor; a second call changes nothing
func locked() -> bool             # theirs_floor > EMPTY
func step(delta: float) -> void   # lowers the floor evenly to 0 in LOCK_OPENS_IN, then takes what is owed down to the floor

# WarLastCharge (RefCounted, pure: no node, no random number)
const CALL_SPIRIT := 50.0
const CALL_AFTER_SECOND := 16.0
const SET_OUT_IN := 3.0
const HORN_BY := 160.0
const OUT_BY := 168.0
const STRIKE_MEN := 3
const STRIKE_NEAR := 2.5
const SPENT_SHARE := 2.0 / 3.0
const OPEN_BY := 60.0
enum State { WAITING, CALLED, RIDING, OPEN }
var state := State.WAITING
var called_at := -1.0
var out_at := -1.0
var open_at := -1.0
var how := ""                     # "strike", "spent" or "late"
func setup(second_at: float) -> WarLastCharge
func earliest() -> float          # second_at + CALL_AFTER_SECOND
func step(elapsed: float, spirit: float) -> StringName        # &"called" and &"out", each returned once; else &""
func look(elapsed: float, touching: int, able: int, all: int) -> bool   # true once, when the lock may open; only in RIDING
```

- [ ] Tests first. Morale: with the lock on, deaths stop at 20.0; `open_lock()` then 7.5 s gives a floor of 10.0 and 15 s gives 0.0; the Champion felled at 45 spirit under the lock leaves 20.0 and `owed` 15.0,
  and after 15 s of opening the spirit is 5.0; `rallied` never raises the floor; `lock()` twice is the same as once; the existing tests that set `theirs_floor` by hand still pass.
- [ ] Tests first. Call: spirit 50.0 at 60 s with the second wave at 84 s is called at 100.0, out at 103.0; spirit 51 all night is called at 160.0, out at 168.0; the Zealot (70 s) is called at 86.0 at the earliest;
  a spirit that falls to 50 at 159 s is out at 162.0; a spirit that climbs back over 50 after the call changes nothing. `look`: 2 touching no, 3 yes, how "strike"; able 23 of 70 yes, how "spent"; 60 s after out with nobody near yes, how
  "late"; before `out` never, even with able 0; once OPEN it returns false.
- [ ] Red, implement, green, commit.

### Task 2: The third wave rides and strikes (lane A)

**Files:** modify `src/game/mission/crusade_director.gd` (`_begin`, `_stages`, `_plan_roads`, `_arrive_step`, `_push`, `_ride_knights`, `_ride_champion`, `_champion_goal`, `_arrive_champion`, the solo let-go near 5495, `_judge`), `war_pace.gd`, `war_squad.gd`,
`war_battalion.gd` where the gallop on the road needs it; test `tests/test_crusade_last_charge.gd` (new, in `run_all.gd`), and the suites that name `KNIGHTS_AT`, `CHAMPION_AT` or `theirs_floor`.

**Consumes:** Task 1. **Produces:** `CrusadeDirector.last_charge: WarLastCharge`, `func third_wave_out() -> bool`, `func strike_in() -> float` (seconds until the knights touch, by road and speed; -1.0 when they do not ride).

- [ ] The root cause first, as a failing test: a battle at level 7 with both spirits held high; the knights' lead has passed the ford's far bank 25 s after they set out, and 3 or more knights touch our line within 50 s (same side) or 60 s (opposite sides). It fails today: `"live": false` in
  `_ride_knights` (since 3a555b3b7) keeps them at the first waypoint.
- [ ] They gallop on the road in their wedge, the men drawn as ranks with them (order MARCH at the gallop's speed; CHARGE only within 10 units of our line: under CHARGE fighters leave for any foe within 60). Tests: on the road no figure is more than 3.0 from its place for longer than 2 s; at the
  strike at least half of the ranks are within 12 units of our front.
- [ ] Their goal, read at each look: the living, unbroken company nearest their flank; none: any living company; none: the gate's front. The Hunter's hunt goal stays. The banner's flank is the one they ride.
- [ ] The Champion: the knights' speed on his own road, to the centre company's front (else the nearest living one), the ram or no ram. His guard and priest follow at the foot's pace and guard him when they arrive; nobody is moved faster to catch up. The ram keeps its crew and escort.
- [ ] The knights stand in the camp, on the ford's side, by `earliest()`. No other body's hour, place or road moves (compare every mover's `hour`, `start` and `_go_at` with the old code in all 72 layouts, at Aldermere level 1 and the Capital level 7). If they are still walking in at the call, they ride from there.
- [ ] `KNIGHTS_AT` as a condition is gone everywhere but the latest hour (`_push`, `_stages`, 5495): ask `third_wave_out()`. `_begin` calls `morale.lock()`; `_look` counts the knights that fight or stand within `STRIKE_NEAR`; `open_lock()` when `look` says so; `_arrive_champion` no longer lifts the floor. `morale.step(delta)` runs in `step()`.
- [ ] Review focus 1 to 4 as tests.
- [ ] Red, implement, green, the suites that read what you changed, commit.

### Task 3: What the player reads (lane A)

**Files:** `crusade_director.gd` (`strip_rows`, `_build_bar`, banners), `src/game/ui/hud.gd` (the war bar), `war_scenes.gd` (the Champion's line), `mission_info.gd` (the spirit bars' card), `campaign_text.gd`/`mission_hints.gd` where they name the third wave; tests `test_crusade_ui.gd`, `test_war_scenes.gd`, `test_crusade_director.gd`.

- [ ] Bar: key `"notch"` (0.5 until the call, else -1.0) drawn as a 1 px gold tick on Halcyon's half; `"locked"` = `morale.locked()`.
- [ ] Strip: before the call `{"in": OUT_BY - elapsed, "label": "The knights and the Champion come (sooner at 50% spirit)"}`; from the call to the strike `{"in": strike_in(), "label": "The knights strike"}`; no row after. The longest label must fit the strip at 1280x720.
- [ ] Banners at the setting out: `BANNER_KNIGHTS`, then one line for the Champion ("SER CASSIAN, THE GILDED LANCE, RIDES"); `BANNER_CHAMPION` alone goes.
- [ ] Card: "Spirit falls with each death and flight; your god's kill near your host lifts yours. Theirs holds at 20% until the knights strike." It must fit its card (the Info panel's own test).
- [ ] Commit.

### Task 4: The ending of a won battle (lane B, its own worktree)

**Files:** create `src/game/war/war_rout.gd`; modify `src/game/mission/mission_director.gd` (virtuals), `src/game/mission.gd` (`_play_ending`, input), `crusade_director.gd` (only `_end`, `ending_seconds` and the new overrides), `war_moments.gd` (`&"win"`); test `tests/test_war_rout.gd` (new, in `run_all.gd`).

**Produces:**

```gdscript
# MissionDirector, virtual; the values here keep every other mission's ending exactly as it is
func ending_slow_seconds() -> float: return -1.0   # real seconds of slow motion before full speed; -1: the whole ending
func ending_skip_after() -> float: return -1.0     # real seconds after which any key or click ends it; -1: never
func ending_step(_delta: float) -> void: pass      # each frame of the ending, game seconds

# WarRout
const CHASE := 4.0
const START_SPREAD := 2.0
func setup(d: CrusadeDirector) -> WarRout
func step(delta: float) -> void
```

- [ ] `CrusadeDirector`: on WON slow 1.2, skip after 1.5, seconds 8.0; on LOST the old 5.5 s in slow motion, no skip, no rout.
- [ ] `_end(WON)` drops the banners still waiting (`Rules` tells the HUD; `drop_banners()` exists) and shows "THE CRUSADE IS BROKEN" at once.
- [ ] Halcyon's men, fighters and drawn ranks, run for the west edge at a panicked man's pace (`Person.PANIC_SPEED` times their own walk), the front first, the last to start 2 s later, each man off his place in the rows, round stakes, barricades and pits, facing the way he runs. Crews leave their engines, priests and bearers run,
  the Champion rides off with his guard if he lives. Turned men stand with us.
- [ ] Our men within 6 units of a foe go after them at the charge pace of CW3-1 for at most `CHASE` units; the rest cheer: the swing's first frame held, a hop of 2 px at each man's own time (seeded by his id), today's cheer effect. The god's banner rises as today.
- [ ] The view: after today's glide to our line it moves slowly toward the fleeing host's middle; a pan key stops it (`war_moments` has the rule).
- [ ] Nothing counts: `report()` and the results before and after the ending are equal; no death, no spirit, no kill. Test it with a full 8 s.
- [ ] `--war-ending` (a dev flag) plays the ending in a scripted windowed run too, for filming. Without it a scripted run ends as today: `bash tools/dev/refs_check.sh --only='^crusade_day_ruin_play_1$'` unchanged.
- [ ] Tests: 3 s into the rout at least 90 % of Halcyon's living men are farther west than at the win, and no man stands in a pit or on a stake; the review focus' point 5; another mission's ending has the same length and time scale as before.
- [ ] Film it at both towns (heavy queue) and look at it: does it read as a rout, does the cheering read as cheering? Say so in the report with the pictures' paths.
- [ ] Commit.

### Task 5: Measuring and balance (controller)

**Files:** `tools/dev/behaviour_check.gd` (the result line), `tools/dev/crusade_gate.sh`/its judge, new `tools/dev/crusade_climax.py`, `tools/dev/refs/references.tsv`.

- [ ] The result line gains `call= out= open= how= wait=` (`wait`: the longest unbroken time at the floor before it opens). `crusade_climax.py <gate folder>` prints the spec's table: share with a strike before the win, strike to win, the wait at the lock, win times, by town and god.
- [ ] Gate of 258 battles on GitHub: every god 3 of 3 in all twelve sets, every battle without a god lost, and the spec's table. If it fails: scripted players first, then this design's own numbers, then the user.
- [ ] Films of the strike: both towns, both flanks, against stakes, with oil; look at every one.
- [ ] Bench on screen, old and new in balanced order, at the strike and in the rout.

### Task 6: Closing (controller)

- [ ] Merge lane B, a fresh review of the whole branch, fixes.
- [ ] Rulings CX-* and the overrides of CW-P14 and CW-P21 in docs/KAK_Crusade_War_Rulings.md.
- [ ] Full suite and all references on GitHub; `crusade_` rows re-recorded once, after the gate passes.
- [ ] Trial merge, land one commit through `stage.sh` on feat/staging, play test launchers, Ledger, Discord, memory.
