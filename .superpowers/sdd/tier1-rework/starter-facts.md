# Facts on origin/feat/Develop-Main (2026-11-26, an Explore agent; verify before relying on them)
Path keys: wd = src/game/mission/warning_director.gd, pb = src/game/power_book.gd, mv = src/game/mission/mission_verbs.gd.

## Two Warnings
- MissionBook.warning() (mission_book.gd:689-713) is the single-star mission: 120 s clock, 3 slots, 6 DP, an unaware town, a Herald lantern night.
- The board's TierBook._warning() (tier_book.gd:164, ~235-245) uses StarfallDirector instead:
  - three stars, at 10 s (Postern), 90 s (Main Gate) and 180 s (Side Gate);
  - each next star falls no more than 30 s after the previous warning is stopped;
  - all three must be stopped (starfall_director.gd:11-21);
  - board clocks run 300-420 s by tier (tier_book.gd:21).

## Current rules
- The star falls at 2 s over the Main Gate (OMEN_AT). The watchman stares 4 s (STARE), then runs to the bellkeeper, re-aimed every 0.5 s (wd:21-23, 182-192). He tells the keeper at 0.8 (wd:28).
- The keeper carries the warning and climbs to ring (wd:358-369). If the keeper is dead, the messenger climbs himself (wd:372).
- The watchman is the citizen nearest the gate, never clergy, an engineer, the bellkeeper, a child or someone reserved (wd:111-134).
- **Win:** WarningObjective, when warning_dead and no Herald is running or heard (warning_objective.gd:11-15).
- **Lose:** a Herald reaches the Temple (HeraldObjective, herald_objective.gd:16), or dawn comes with the warning alive.
- **What stops it, single-star:** only an unseen kill of the carrier (wd:503-511). Unseen means no living citizen or soldier out of doors (not a child) within witness_reach, base Crowd.DOOM_WITNESS 2.0 (crowd.gd:75).
- **What stops it, board only** (starfall_director.gd:40-42, wd:51-59):
  - W1: the carrier is outside the walls (wd:386);
  - W2: the carrier reaches the keeper while The Bell Lies says ALL IS WELL (wd:400-422);
  - W3: a death just outside the gate, within 4, draws the staring watchman out, and the postern watchman flees out through it when frightened (wd:445-497).
- **Relays.**
  - A seen kill passes the warning to the nearest witness (wd:512-522).
  - A frightened, confused or whispered carrier drops the errand and resumes in CALM, RECOVER, OBSERVE or REGROUP (wd:35, 250).
  - A new relay ignores fright, but a CONFUSED or WHISPERED witness is left alone until that wears off (wd:37, 236).
- **Toll.**
  - The toll turns the Lantern: dawn comes x1.5.
  - The keeper comes down for 5 s, then walks to the Temple door at 0.4 pace (lantern_watch.gd:37-38; wd:286-292, 325-345).
  - A silenced (cracked) bell also starts a Herald (wd:257-260).
  - The Herald within 1.0 of the door (temple_report.gd:14) loses the night.
- **Hints and steps:** mission_hints.gd:8-10, 21-26, 201-202 and mission_steps.gd:39-46. They are kill-centred: "Kill the messenger (gold) with no one near (red)…".
- **why_not:** one banner, "HE STOPS, BUT KEEPS THE WARNING" (wd:633), for a scare, confuse, lead or lure on the carrier. A kill is MAYBE; a banish is MAYBE only when walls_stop is on; a calm is MAYBE (wd:636-662).

## The 12 starters
| Key | Name, verbs | Effect | DP/CD | Loud? look | Stops a runner? |
|---|---|---|---|---|---|
| smite | Smite; kill, strike | Bolt at 0.35 s; kills within 0.6; 45 dmg to a building within 0.7 | 1/10 | loud, "lightning" | yes, a kill |
| ember | Ember; burn | Sets a person within 0.6 alight; he runs burning and dies after 4 s (burning.gd:18); else lights a building within 1.0 | 1/15 | quiet, look "fire" | yes, delayed; where he dies decides the witnesses |
| deathmark | Death Mark; kill, lure, hold | The nearest within 1.0 is frail at 0.6 pace for 10 s, then dies; up to 8 gawkers within 4 come to the body | 1/20 | quiet, no look | yes, unless he gets indoors |
| raise | Raise the Dead; kill | Needs bodies within 3; up to 8 zombies for 30 s hunt within 10; a bite kills and chains up to 2; SPIRIT mode makes all within 4 flee | 1/25 | loud, unnatural | zombies attack; a zombie kill counts; zombies are Visitors, not witnesses (wd:531) |
| doom | Silent Doom; kill | All within 0.8 die after 0.45 s | 1/10 | quiet | yes, the witness rule applies |
| blight | Blight; rot | Rots the nearest useful structure within 1.0 (well, bell tower, gate…); a gate jams; a blighted bell tower cracks the bell (bell_network.gd:93-94) | 2/36 | quiet | no; it never touches a person |
| skylift | Skylift; banish | After 1.4 s everyone within 2.5 of click 1 is set down at click 2, unhurt, keeping his goal | 1/20 | quiet, +0.5 alarm | yes if set down outside the walls (W1) |
| windfall | Windfall; lure, hold | A 3.6 line of 6 segments; crushes within 0.45 after 0.8 s and bars the walk grid until cleared | 1/25 | loud | a crush kills; otherwise a barrier |
| noleave | Leaving Is Prohibited; seal | After 0.6 s nobody within 3.0 can leave for 15 s | 1/20 | quiet, +0.5 alarm | holds him 15 s |
| breath | Breathing Is Prohibited; kill | No air within 2.5 for 8 s; 3 s inside kills, leaving saves; a sure kill inside a NO LEAVING cell | 2/25 | loud, "miasma" | a standing man dies; a runner may step out |
| whisper | Mind Whisper; lead, hold | One person within 0.6 walks to a spot up to 10 away and lingers 8 s; an order can make him attack (10 s) or burn | 1/8 | quiet | pauses only, except led outside the walls (W1) |
| discord | Discord; confuse, hold | Everyone within 1.2 forgets his task for 15 s, soldiers too | 2/30 | quiet | pauses only (banner); a confused witness can't take a relay (wd:37) |
