# The Broken Harvest (SPOILED_HARVEST): rework design draft

Status: draft for the user, revision 1, 2026-11-28. Design and code reading only. Read on feat/Develop-Main fca87afc. **(g)** marks a first guess; "verify" means check it in code first. Every recommendation here is provisional until the user signs off.

## Revision 1 (2026-11-28; the user's approved changes C, D, F, G, H)
- **C. Things, not people.** The granaries and their staged sacks are now the main target, so Destruction and Sabotage lead.
  - Blight now rots a granary **whatever its watch**. Watchmen only beat out fires.
  - Skylift and Windfall act on the **sacks** (goods).
  - Sealing the **granary's door** is how Decree stops it.
  - The carter counters stay. The user's H6 and H7 rulings are kept, but they now sit second.
  - The god table has been redone.
- **D. What the player sees.** Each granary shows a **fill bar** that drains (map tag ring fill: MapTag already has a 0-1 fill ring, verify it suits a stock bar). Its next load shows as a sack stack at the door. There is no coin and no household. The Tribute shows coin per house; the two share only the QuotaLedger code.
- **F.** Every hint line names verbs from three or more playstyles.
- **G.** Unseen is the shared Stealth reward (groundwork P13).
- **H.** A play launcher (groundwork P14).

## 1. The mission today, and what breaks the rules

HarvestDirector (a RazeDirector) has three granaries, each with two watchmen who beat out a fire in 3 s. **The grain arrives at 1:00, 2:00 and 3:00** (or 45 s after the one before is spoiled). Until it does, a granary cannot be spoiled. A carter takes five loads to the Citadel, and the last load emptied loses the night. The god T1R pass added the spoils H1-H7 (out of the walls, sick, Blight on an unguarded full granary, CALL THE GUARD, the dead carter replaced, held 6 s, a dropped load). You win when all three are spoiled.

What breaks the rules:
- **Targets are sealed behind a timer.** "No grain yet... The grain comes in {n} s" is a wait.
- **Everything or nothing.** One emptied granary loses the night.
- **Dead powers.** H4 is The Bell Lies, no longer a starter.
- **People first.** Most routes go through watchmen or carters, not the grain itself.

## 2. The GDD's intent (§04 Mission 03)

The crown must be kept from securing its food reserve. Production capacity and usable food are the focus, as distinct from the Tribute's delivery focus. Act on production or reserves at once, with no crop wait. Neutralize stocks before they count as secured. The player wins when the reserve becomes unattainable. Tier 1 has one small production network.

## 3. The proposed design (core: spoil the stock)

The rework is **board only, behind flags (W-R1 style)**. `TierBook.board("spoiled_harvest")` takes the new rules. `MissionBook.spoiled_harvest()` and the `harvest_*` rows stay as they are.

### 3.1 At 0:00
- **Three granaries** (gold) are full from 0:00, each tagged with its fill bar.

  | Granary | Position | Stock |
  |---|---|---|
  | SW | (-9, 12) | 40 = 2 x 20 |
  | NE | (12, -12) | 30 = 2 x 15 |
  | SE | (12, 12) | 30 = 2 x 15 |

- **The reserve** the crown needs is 60 of 100 (g). The Citadel's gate is the store (red).
- At each granary's door stands a **stack of sacks**: its next load, staged as goods (Decor crates and barrels, so Skylift can lift it).
- The **carter** (blue) loads it in LOAD 10 s (g).
- **Two watchmen** (red) stand at each granary. They **only** beat a fire out, in 3 s.

### 3.2 The chain
1. The carter takes the staged sacks (load 1) at 10 s, hauls them to the Citadel, and they are **secured** on arrival.
2. Meanwhile load 2 is staged from the granary.

The roads at about 0.6 u/s:

| Granary | Road | One way |
|---|---|---|
| SW | ~24 u | ~40 s |
| NE | ~28 u | ~46 s |
| SE | ~36 u | ~60 s |

**Doing nothing:** 20 secured at 50 s, 35 at 56 s, 50 at 70 s, 70 at 140 s. The night is lost at about **2:20**, so no-action loses 3/3. The objective row reads "Reserve 50/60" by 1:10.

### 3.3 The ledger (shared QuotaLedger)
- Attainable = secured + carried + staged + in granaries.
- The player wins the moment attainable < 60.
- The player loses the moment secured >= 60, or at dawn.

### 3.4 Counters (things first)

| Counter | Effect | Banner (g) |
|---|---|---|
| Granary **rotted** (Blight on it): the bar drains over ROT 8 s (g); **watchmen cannot stop rot** | its grain and staged sacks are lost | THE GRAIN ROTS |
| Granary **fallen** (blows, e.g. two Smites on a 50 hp dwelling: verify hp) | grain inside is lost (staged sacks outside survive) | THE GRANARY FALLS |
| Granary **burned** 10 s with no watchman beating it | grain and staged sacks are lost | THE GRANARY BURNS |
| **Sacks lifted or crushed** (Skylift takes the stack, Windfall lands on it) | that load is lost | THE SACKS ARE GONE |
| **Door sealed** while the carter loads there (H6: held 6 s in a NO LEAVING law) | the granary's grain is lost (the user's ruling) | THE LAW SEALS THE GRANARY |
| Carter **out of the walls** (H1), or **frightened while loaded** (H7, the user's ruling) | the granary's grain and his load are lost | today's |
| Carter **sick or ill** with no watchman by (H2, widened to any sickness: verify that Blight's "ill" counts) | the same | today's |
| Carter **killed** | his load only; a new carter comes 30 s later (H5) | THE LOAD IS LOST |
| Carter confused | he takes no load meanwhile: time only | why-not |

Removed: the grain schedule, the "emptied" instant loss, H4, and the rule that Blight needs an unguarded granary (H3 now rots whatever the watch).

## 4. The six gods
The player wins by denying more than 40: SW plus any load, or NE plus SE.

| God | Starters | Route | Rough timing | Margin |
|---|---|---|---|---|
| Veil | doom, blight | **Blight SW** at 0.5: it rots by about 8.5, before load 1 is taken at 10, so all 40 are lost. **Blight NE** at 20.5 (its load 1 left at 10): 15 lost by 28.5, 55 in all. Doom is spare, for the carter of NE's load on the road. | win at about **28.5 s** | about 20 s on NE |
| Ruin | smite, ember | **Smite SW** at 0.35 and 10.35: it falls, and its carter, just loaded at the door, is frightened by the bolt (H7). All 40 are lost. **Smite NE** at 20.35 and 30.35: it falls, 15 inside, 55 in all. Another way: Smite both watchmen, then Ember the granary. | about **30.4 s** | about 15 s (NE's load 2 is staged at about 102) |
| Death | deathmark, raise | Death Mark a SW watchman at 0; he dies at the door at 10. Raise his **spirit** as the loaded carter leaves (about 10.5): the carter flees and drops (H7), so 40 are lost. Death Mark NE's carter on the road at 20; he dies at 30, and that load is 15, 55 in all. **People, not things:** Death has no starter that harms a building (Authority is not playstyle). | about **30 s** | about 26 s |
| Passage | skylift, windfall | **Skylift at SW's door** at 0: it takes the sacks and the carter, set down beyond the walls (H1), so all 40 are lost at 1.4. Skylift NE's loaded carter out at 20 (lost at 21.4). Or lift NE's staged load 2 later. Windfall on a sack stack crushes that load. | about **21.4 s** | about 25 s |
| Decree | noleave, breath | **Seal SW's door** at 0 while the carter loads: held 6 s, all 40 lost at 6.6. Seal NE's carter on his road at 20 (a cell ahead of him), lost at 26.6. Breath is spare. | about **26.6 s** | about 30 s |
| Dominion | whisper, discord | Discord one SW watchman at 0 (blind 15 s). Whisper the other to **burn** his own granary at 0 (whisper's burn order). It burns 10 s with nobody beating it, so about 20 are lost inside by about 11 (verify the burner does not beat his own fire). Then whisper SE's carter out of the Side Gate at 8 (about 6 u, one hop): out at about 18, 30 lost, 50 in all. | about **18 s** | about 30 s |

No god is under 5 s.

Flags:
- Dominion's route rests on the whisper's burn order (verify).
- Death stays a people route by necessity. That is fine under "Authority is not playstyle", but it is the one exception to C.

## 5. Playstyle coverage

| GDD row | Concrete route | Gods (starters) |
|---|---|---|
| **Prevention** (production or reserves at once) | Rot, fell or burn a granary, or lift its sacks, from 0:00 | Veil, Ruin, Passage, Dominion (burn order), Decree (seal) |
| **Interruption** (processing, storage, transport) | The sacks on the road: banish, scare, sicken or seal the loaded carter | all six |
| **Recovery** (neutralize stocks before they are secured) | Secured loads stay; spoil the rest to bring attainable under 60 | all |
| **Success** (reserve unattainable) | QuotaLedger, at once | n/a |
| **Failure** (reserve secured, or dawn) | secured >= 60 | n/a |
| **Destruction** (crops, mills, storage, carts) | Fell or burn the granary; lift or crush the sacks | Ruin, Passage, Dominion |
| **Elimination** (production or transport workers) | Kill a carter (his load), or a watchman (to open the fire route) | Veil, Ruin, Death, Decree |
| **Manipulation** (redirect, abandon) | A man whispered to burn the store; the carter led out | Dominion |
| **Stealth** (quiet spoil) | Rot (Blight), seal, a quiet lift: the shared Unseen mark | Veil, Decree, Passage |

Other playstyles:
- **Sabotage** (Veil, Decree, Ruin) now **leads**: rot and seal.
- **Containment** (Passage, Decree): seal the door, banish the carter.
- **Chaos** (Dominion, Death, Ruin): fright makes him drop the load.
- **Patronage**: wishes only.

That makes four or more outcome routes: rot, fell or burn, take the sacks, stop the carter.

**Not supported.**
- **Crops.** Aldermere's fields sit outside the walls with no harvest state.
- **The mill.** See H-Q1.
- **A building blow from Death.** No Death starter has one.

## 6. Steps and hints (verb-only, three or more playstyles each)
New board phases: `stores`, `watched`, `burning`, `carrying`.

| Phase | Step | Hint | Playstyles |
|---|---|---|---|
| `stores` | "Spoil the crown's grain (gold)" (30), `n` | "The bars (gold) are the crown's grain. Burn, strike or rot a granary, or seal its door; or banish its sacks with its carter." | Destruction, Sabotage, Containment |
| `watched` | "Rot, strike or lead them off" (28) | "Watchmen (red) beat out a fire, never the rot. Rot or strike the granary, or kill, lead or confuse them first." | Sabotage, Destruction, Elimination, Manipulation |
| `burning` | "Keep it burning", `s` | "It burns (gold). Keep it burning 10 s: kill, lead or confuse a watchman (red) who comes, or strike it down." | Elimination, Manipulation, Destruction |
| `carrying` | "Stop the cart (blue) now" (24), `n` | "A carter (blue) takes a load to the Citadel (red). Scare, banish or seal him and the granary's grain is lost; kill him and only his load." | Chaos, Containment, Elimination |

Why-not banners:
- THEIR WATCH BEATS IT OUT (fire with a watchman on guard)
- HE CARRIES NOTHING YET
- THE LOAD IS LOST, NOT THE GRANARY (a kill on a carter)
- HE STOPS, BUT TAKES IT ON
- THE SACKS ARE ALREADY GONE

## 7. Open questions (all recommendations provisional)
- **H-Q1. The mill as a fourth source?** Recommend **not at Tier 1**; keep it for Tier 2.
- **H-Q2. H7 (a dropped load) spoils the whole granary**, by the user's ruling. Recommend **keeping it**.
- **H-Q3 (new). Blight now rots a guarded granary** (C: Sabotage leads). Veil's route no longer touches people. Recommend **yes**.

## 8. Wishes

| Wish | Fits? |
|---|---|
| Bread for the Poor | **yes**: a house by a granary must not burn |
| The Rival Miller | only if H-Q1 is yes |
| The Farmer's Prayer | weak: the farms are untouched; do not draw it |
| The Crown Shall Starve | **yes**: no load secured |
| An Unseen Famine | **yes**: the shared Unseen mark plus Town Suspicion |

## 9. Shared code it would touch
- **New:**
  - `src/game/mission/harvest_board.gd`
  - `tests/test_broken_harvest_rework.gd`
  - `text/harvest_text.gd`
  - `harvest_board_*` rows in `god_t1_harvest.tsv`
- **Flags in `harvest_director.gd` and `raze_director.gd`:**
  - `stock_from_start`
  - `ledger`
  - `rot_any_watch`
  - `staged_sacks`
  - `kill_loses_load`
  - `sick_any`

  All default off, because RazeDirector also serves Crown's Bread and The Armoury.
- **Verify** that Skylift's goods take accepts the staged stack (`SkyliftFx.GOODS` and `TAKES`), and that Windfall damages decor goods.
- **Shared:** QuotaLedger, QuotaObjective (reserve style) and the fill-ring tag, the text merge, the Unseen reward, the play launcher, the god_gate marker.
- **Policy:** `tools/dev/routes/god_t1/harvest.gd`.
- **Capital:** the `capital_missions/spoiled_harvest.gd` overrides. Reported only.
