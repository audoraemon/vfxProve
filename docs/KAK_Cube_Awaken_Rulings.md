# KAK Cube Awaken: rulings

The Cube: Awaken as a maze rite. Every `Ruling:` line of the plan, and any made while building, is kept here.

## Task 1: pocket cities

- The Cube is a pocket, not a town: `City.IDS`, `City.ids()`, Conquest and the DEV tab's town list never list it.
- The pocket city id equals the chamber id and the mission id (`cube_t1`); later chambers add `cube_t2`... to `City.POCKETS`.
- A pocket switches the town's systems off through `CityDef.pocket()`: no Citadel, no decor, shrubs or border woods in `Town`; no
  guard-board duty (the duty fields stay null, `GuardJobs` stays empty), no Suspicion (`Suspicion.off`), no children, no animals in
  `Crowd`; a death there raises no alarm, sweep or keeper. The bell network and alarm manager stay but nothing feeds them.
- `CityDef.fixed_look()` wins over `--look=` and the override (`Mission.pick_look()`): a pocket is always night.
- Until Task 3 builds `CubeCity`, `City.by_id(&"cube_t1")` reports an error and answers Aldermere so the build compiles.

## Task 6: growth, believers, the Believer Gate, the HUD lines

- Believers are fearless in the Cube (they came to chant) but not immune: the god's own damage kills them, visibly. They are director-owned
  citizens held by an absolute compulsion at their seat (kneeling once there), so a cast's fright does not move them.
- The pace warning uses the seated chanters' rate as if the stone were dark (the lit stone has its own line); shown in Fight only.
- A hopeless rite (no believer, no reserve) runs to dawn as §5.2 says; the HUD says `THE TREE IS NOT GROWING - NO BELIEVER CHANTS` and Abandon
  stays open.
- R5: the Believer Gate switch is G (it cycles) or a click on a Believer Gate; B stays Mission's believer view. Both work in Plan and in the Fight.
- R15: with no Might gauge (the draft mode, `GodNight.draft`) the Believer Gate cannot move in the Fight (`THE BELIEVER GATE MOVES ONLY WHILE YOU
  PLAN`); with a gauge it costs `switch_cost` (10) through `MightPool.can_pay`/`pay`, and a short gauge gives `NOT ENOUGH MIGHT`.
- Replacements: the timer runs only in the Fight and only while a seat is free and the reserve lasts; it resets to 0 when a replacement
  appears, so two deaths at once give arrivals 4.0 s apart. A replacement takes the lowest-numbered free seat. If the open gate has no walk
  route to that seat (a raised gate between), the other gate is used. In Plan the walkers stand still (a zero pace hold) and spawn nobody.
- R7: the HUD shows the director's lines through `MissionDirector.hud_rows()` (empty by default), always, collapsed too; a line `NAME n%` is
  drawn as a bar behind its text (`Hud.bar_fraction`). The dawn clock has no row of its own; `DAWN m:ss` is the first of those lines.
- R4: `CubeDirector.report()` is `{"rite": {"id", "growth", "stage", "parties"}}`.
- R2: `CubeDirector.quiet` (tests only): Begin sends no party once Task 7 lands.
- Growth is ripe at 99.999 (float drift over 2100 steps must not hold back a win); a ripe tree is WON, dawn with it unripe is LOST.
- The Begin plate hides until the intro ends (and with the interface hidden or a panel open) and answers only when the keys would; a world
  click while the mouse is over any HUD control (including the plate) is the HUD's, never a gate's.
