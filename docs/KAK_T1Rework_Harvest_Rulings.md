# The Broken Harvest board rework (Tier 1): rulings

Branch feat/t1-harvest (cut from the groundwork 0f78c252). Mission id `spoiled_harvest`; board only (W-R1): the single-star def in
MissionBook and its HarvestDirector play as before.

## Controller rulings (binding over the plan and the design where they differ)
- H-B1: The board night runs on its own director, `HarvestBoardDirector extends HarvestDirector` (the StarfallDirector pattern), set by
  `HarvestBoard.apply`. Base hooks default to today's behaviour, so no single-star row moves.
- H-B2: Re-staging a load moves units store -> sacks as `fill(sacks)` then `carry(store, stage key)` + `lose_carried(stage key)`, so
  attainable never dips and QuotaLedger is not edited.
- H-B3: A rot (8 s) loses what is still in the store and the staged sacks when it ends; a load the carter has already taken is his.
- H-B4: The Bell Lies' seize (H4) is not a Tier 1 starter route; the board inherits it, harmless, and neither needs nor removes it.
- H-B5: god/deathmark-adjust (1feed129) is merged into feat/t1-harvest (T1-R13) as 3fb844a9, so every Death route uses 2 s CD / 4.5 s.
- H-B6: The design's god timings were written for stale numbers (Blight is 2 DP / 36 s). Policies use the real numbers; the routes' ideas stay.
- H-B7: Board steps and hints never go under the single-star key in the shared mission_steps.gd / mission_hints.gd. Board text lives in
  `text/harvest_text.gd` under `spoiled_harvest.<phase>` keys, read through the board flag. The one shared lookup sits at the end of
  mission_steps.gd and defaults off.
- H-B8 / H-B13: A carter hauling a load walks at HAUL_PACE of his pace (through `Person.hold_pace()`, freed on delivery, drop, dismissal,
  spoil or teardown). HAUL_PACE is 0.4 (the design's 0.6 lost at 101 s): doing nothing loses at about 128.7 s, inside the required
  2:00-2:20; the test window is 115-150 s.
- H-B9: A lost reserve ends with reason "fed" (THE CROWN IS FED), a win with "spoiled", through a QuotaObjective subclass local to
  harvest_board.gd.
- H-B10: The hint shows `carrying` only when the road decides the night (secured + carried >= QUOTA, or no granary is left to act on);
  otherwise `stores` (with `watched` / `alight`). The things-first line leads.
- H-B11: A sick carter turned away by the watch goes home; any load he carries is lost like a kill (C9, THE LOAD IS LOST), and a relief
  carter comes RELIEF_AFTER later. He never secures a sick load.
- H-B12: A loading carter's tag counts down his LOAD_TIME ("LOADING 7").
- H-B14 (T1-R14, night-to-night variety; Mission Rework's ruling for the user, 2026-11-30): the board draws three things once at setup from
  `NightVariety.of(crowd, "spoiled_harvest")`, in this order, each by `pick()` from a vetted list. The single-star night draws nothing.
  - Which store is rich: RICH_CHOICES [0, 1, 2]. The drawn granary holds STOCK[0] / LOAD[0] (40 / 20); the others take 30 / 15 in turn.
    The total stays 100 and QUOTA 60.
  - How many carters: CREW_CHOICES [[1,1,1], [2,1,1], [1,2,1], [1,1,2]], so 3 or 4 in all. A second carter waits at his granary's
    door and takes over at once when the first falls or is turned away, so no relief is sent. He counts as the granary's carter for
    every counter (out of the walls, sick, held, seized).
  - Where the sacks are staged: SACK_SPOTS (before the door, left of the door, right of the door), drawn once for each granary. The
    tour names the drawn spot; no step or hint names a fixed place.
  - Fair: tests/test_broken_harvest_rework.gd `_variety` walks every rich x crew choice and every spot with `NightVariety.fixed()`.
    Each layout keeps the store, road and sacks routes open from 0:00. Doing nothing still loses in 115-150 s on each rich granary,
    on each spot and with four carters. Twenty seeds reach every choice, and the gate's seeds 1-3 give three layouts.
    On the gate's seeds 1-3 the scripted none run loses at 105-115 s, earlier than H-B13's 2:00-2:20. This is open (report Q8).
  - Today's layout ([0, 0, 0, 0, 0]: SW rich, one carter each, sacks before the doors) is what the counter tests force.

## Implementer rulings
- Blight on a granary already rotting does not take ("IT IS ROTTING ALREADY"). THE GRAIN ROTS shows when the rot ends; BLIGHT - THE
  GRAIN ROTS when it lands.
- Fire (C3) and rot (C1) leave a load already taken to the carter (H-B3 for both). The seal, out-of-walls, fright, sickness and seizure
  spoils lose the load on the road with the granary's grain.
- C5's banner is THE LAW SEALS THE GRANARY, through one new base hook `HarvestDirector._held_words()` (default: the old words).
- C8 includes `home_sick`, in the board's own `_sick_look`; the base is untouched.
- `loads[s]` is 0 on the board, so the base's last-load warning never fires; the board's threat is the loaded carter whose load secures
  the reserve.
- The loading clock runs only while the staged stack stands whole: a lifted stack pauses it, and the next stack is staged at once.
- Staged sacks are two Decor pieces added with `town._decor` / `town._decor_layer` (no public Town API exists), removed through
  `EnvironmentField.remove_decor`.
- A carter held blind (confused, whispered) or compelled at the Citadel's gate does not hand his load in until he is himself again; a
  frightened one delivers it.
- A sheltering (indoors) carter at the gate stays under C7 until he delivers.
- The burning phase key is `alight` (`burning` clashed); its hint names strike, rot and seal.
- The shared lookup (`board_steps` / `night_steps` at the end of mission_steps.gd) is byte-identical to feat/t1-tribute's copy, so that
  file merges clean. tests/clarity_kit.gd `texts()` reads board_steps for board-only phases; Harvest, Tribute and Lamb each changed it,
  so the batch merge must keep one version.
- Board ref rows are `god_<type>_harvest_board_play_N` and `harvest_board_none_N` (`--scenario=harvest --case=none --board --seed=N`,
  no `--god`), in tools/dev/refs/god_t1_harvest.tsv.
- Ruin keeps Smite on watchmen. A Smite near a door crushes the staged sacks (C4) and frightens a loaded carter (C7), so Ruin wins at
  about 10 s. Kept; an open question for review.

## Numbers
STOCK [40, 30, 30] and LOAD [20, 15, 15] (SW, SE, NE); QUOTA 60; LOAD_TIME 10 s; HAUL_PACE 0.4; rot 8 s; burn 10 s; seal 6 s; relief
carter 30 s after a kill or a sick turn-away.
