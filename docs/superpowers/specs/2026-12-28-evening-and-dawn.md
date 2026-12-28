# Evening and dawn

Third batch of the visual direction chosen on 2026-12-28 (the first two: `2026-12-28-sun-and-shade.md`, `2026-12-28-landmarks-redrawn.md`).

## Why

Every day in the game has the same noon light. A golden evening and a gray, misty dawn give the same town two more moods, and long shadows show
the shapes of the buildings.

## What

A day is now a noon, an evening or a dawn (`TownHour`).

- **Noon** is the day as it was: nothing changes.
- **Evening**: a low golden sun from the same side (upper left), walls turned to it gold, walls turned away and all shadows in a deep blue,
  shadows about twice as long, a warm haze at the map's edge.
- **Dawn**: gray and soft, less colour and contrast, pale shadows, thick mist in the woods and over the water, and a thin mist on the ground of
  the streets.
- At both, the street lamps, the houses' lanterns and the lit windows shine softly: NIGHT's light map at a lower strength. A window is still lit
  only when somebody is home: players read it.
- Of ten days about four are noons, three to four evenings and two to three dawns.

## A look, not a rule

`Town.Look` keeps its three values. Every rule asks it "DAY or NIGHT?", and an evening and a dawn answer DAY. The hour only changes colours, the
length of shadows and the mist (`TownLook` asks `TownHour.pick()` and `TownHour.mend()`).

- Mist lies on the ground under everything that stands, so it hides no person, no building and no mark.
- The hour of a night's mission comes from a stream of its own (`GodNight.hour_for()`): the DAY or NIGHT roll, the wishes and every other roll
  stay as they were, and the hour is the same after a quit and a return.
- NIGHT, the pockets (the Cube, the battlefield), a crusade's day and Remembrance have no hour.

## Switches

`--hour=noon|evening|dawn` picks one for a mission or the town test scene. `--hours=off`: every day is a noon.

## Two older faults the long shadows showed

- The fields and the dock were two walls to the sun, one half lit and one half in shade. They lie flat now (`tools/dev/face_maps.py` GROUND).
- A town wall's shadow was saw-toothed and cut off straight at its end, at noon too. Each stretch now takes a slanted piece of the run's one
  shadow, which has what the columns before it throw (`TownShadows.strip_quads()`).

## Frame rate

Aldermere at zoom 0.5, one running game, the town built again at each hour, four times each: noon 10.6 ms, evening 10.1 ms, dawn 10.1 ms a
frame. The differences are noise.
