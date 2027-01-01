# The fight (battle visuals, round 3): plan

**Goal:** blows one can read, arrows one can follow, wounded men, horses without riders; the battle itself stays as it is.

**Spec:** `docs/superpowers/specs/2027-01-01-kak-war-fight-look-design.md` (approved by the user, 2027-01-01).

**Architecture:** what is only for show reads the battle and is read by nothing in it. Short-lived things (streaks, sparks, splinters, flying arrows,
stains) are instances in MultiMeshes: written once when they are born, moved by a shader's clock, one draw each. Moves of men are rows of the sheets
that exist or offsets where a man is drawn. Stretchers and loose horses are nodes of their own in the sorted world, at most sixteen.

## Rules for every task

- No rule, no dice: nothing in `src/` outside drawing may read a new field; no `rng` of the battle, no `Person.rng`.
- Never `sync_geometry()`, `_ranks.refresh()`, `_geom_dirty`, `_force`, `_pending` from looks.
- World pictures nearest, no soft edges. No PixelLab. `--fight=old` shows today's fight until the play test.
- After each task: its own tests, `war_looks`, `war_figures`, `war_scenes`, one fingerprint of the scripted battle with and without.

## Tasks

- [ ] **1. Switches.** `src/game/war/war_fight.gd` (`class_name WarFight`, static): `on` (`not "--fight=old"`), `BLADE_DOWN := 0.20`, `REEL := 0.28`. Out:
  `--men=old` in `PeopleArt.war_looks`, its tests, the question in the two Crusade Men launchers. Test: `WarFight.on` by default.
- [ ] **2. Streaks and sparks.** `src/game/war/war_sparks.gd` + `war_sparks.gdshader` (`class_name WarSparks extends MultiMeshInstance2D`): kinds STREAK, THRUST,
  GLINT, SPARK, CHIP, each with its birth on the clock; `blow(by, at, kind)` writes them. `WarMoments._on_struck` calls it for every blow in the view, and
  `WarFx.clash`/`arrow_hit` stay for `--fight=old`. Dust and clods through `WarDust`. What was hit comes of the two designs: blade on shield or blade
  sparks, on a shaft splinters. Tests: one blow gives one streak and its sparks `BLADE_DOWN` later; a full buffer overwrites the oldest; nothing from
  the battle's dice.
- [ ] **3. Who is struck.** `Person.war_fight` (set in `CrusadeDirector._dress_figure`): `hurt()` calls `reel(by)` in place of `flash()`. From `BLADE_DOWN` on for `REEL` seconds he
  shows his guard frame (GUARD by design), is drawn up to 3 px back, and lighter for 0.05 s. A dead man begins to fall at `BLADE_DOWN`. Tests: his ground
  point is the same as with `--fight=old`; never flat white on the field, still white in the town.
- [ ] **4. Arrows.** `WarShots`: ARROW and BOLT become instances with an arc by distance (arrow up to 64 px, bolt up to 14 px), 32 drawn directions, a shadow on
  the ground layer, flight `clamp(distance / speed, 0.25, 0.9)`. `Person._fight_step` and `WarSquad._rank_shots` tell `loose_early()` once the time to the next
  blow is the flight; the blow then adds nothing. `landed` is called when the flight is over. The bow is drawn before. Tests: lands within one frame of its
  blow; a shot with no time flies 0.25 s; one whose man is gone goes into the ground; stones and fire arrows as before.
- [ ] **5. The wounded.** Row `limp` in the looks sheet (`make_looks.py`), shown in place of `walk` by figures and ranks at half health or less; spots on the cloth;
  `WarStains` under the fallen (MultiMesh, 900 of them, none on water or over a hole); one in four of the fallen moves (`getup` frames 0-2) for 4 to 9 s.
  Tests: same ground in the same time; the ledger's remains untouched.
- [ ] **6. Horses and stretchers.** Art by `tools/dev/men/make_strays.py` from the riders' own frames into `assets/pixellab/people_hd/strays.png`. `WarStrays` (one node, its
  children in the sorted world): a horse for every second rider who falls by a blade or an arrow, its rider lying alone; two stretchers a side.
  Ways by `WarRout`'s rule of looking ahead; nobody is pushed. All gone when the battle ends. Tests: in none of the lists the battle reads; at most the
  numbers said; take no remain of the ledger.
- [ ] **7. Riders into a line.** `Person.strike_by` and a charge's first blows: earth, and a stronger reel (6 px). 
- [ ] **8. Proof and landing.** Fingerprint new and old; speed in pairs, day and night (limit 1 %); fresh review; film to the user; full suite and references on
  GitHub; 258 battles; land; launchers; video; changelog; Ledger; memory.

## Most likely to go wrong

1. An arrow that lands on a man who has walked on: it must go into the ground, not hang in the air.
2. A man who dies, is raised by Death or turned by Dominion while he reels or limps: the look must end with the state it belongs to.
3. The Champion, priests, crews and riders have no guard frame: they must only be pushed back, not show a wrong picture.
4. Time slowed by a power or a stop: looks run on the battle's clock, so that arrows and blows stay together.
5. The ending (`WarRout`) takes over the figures: arrows in flight, stretchers and horses must not stay hanging.
