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
