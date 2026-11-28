# The King's Tribute (TAX_COLLECTOR): rework design draft

Status: draft for the user, revision 1, 2026-11-28. Design and code reading only; nothing built. Read on feat/Develop-Main fca87afc. **(g)** marks a first guess; "verify" marks a fact to check in code first. Every recommendation is provisional until the user signs off.

## Revision 1 (2026-11-28; the user's approved changes A, C, D, F, G, H)
- **A. Quota and timing.**
  - The crown now needs **50 of 100** (the player must deny 51), and **removing two collectors is no longer enough**: a removed collector's unvisited houses pass to a living one (new rule, §3.4). Only the last collector's removal ends collection.
  - The six gods' timings are redone; the fastest is now about 20 s (was 11 s).
  - The arithmetic limit is in the flag at the end of §4.
- **C. The core shape is interception on the move.** There are no posts, no set-off countdowns and no quiet rings at posts. All three collectors are walking their rounds from 0:00. The quiet moment is the doorstep while he knocks.
- **D. What the player sees is coin per house.** Each debtor's house is tagged with its coin ("DEBTOR - 15"), and each collector with his satchel ("SATCHEL 25"). The Harvest shows fill bars instead (see its file).
- **F.** Every hint line now names verbs from at least three playstyles.
- **G.** Unseen is now the shared Stealth reward (groundwork P13).
- **H.** The mission gets a play launcher (groundwork P14).
- **Removed.** The "forgets his ledger at his post" rule; there are no posts. The confuse-at-the-door counter stays.

## 1. The mission today, and what breaks the rules

TaxCollectorDirector (an AssassinateDirector) appoints three collectors. They start **indoors** in the counting-house. They set out at 0:35, and by 1:35 and 2:35, or 45 s after the one before dies. At each debtor a collector spends **20 s indoors, untouchable**, then walks to the Citadel's gate, and reaching it **loses at once**. You win when all three are dead (a kill count). A seen kill calls the bell (Lantern WATCH: dawn x1.5). An alarmed collector hides 30 s. God T1R added two more routes: out of the walls, and the debtors' mob (Leaving Is Prohibited at a door, with CALL THE GUARD).

What breaks the rules:
- **Waiting.** Targets are sealed indoors, visits last 20 s, and the hide 30 s.
- **A kill-count objective.**
- **The mob route names The Bell Lies**, which is not a starter now.
- **Luck.** Witnesses on the round depend on street traffic.
- **An instant loss** with no ledger the player can read.

## 2. The GDD's intent (§04 Mission 02)

Logistics: disrupt the flow, not only the collectors. Stop the crown reaching its **tribute quota**. Three teams, identifiable households and a treasury. You win when the most tribute still attainable falls below the quota. Partial delivery is recoverable, but the completed quota is final. Tier 1 has three basic teams and a fixed supply. Escorts come at Tier 2, and replacement teams at Tier 4.

## 3. The proposed design (core: intercept on the move)

**Board only, behind flags (W-R1 style).** `TierBook.board("tax_collector")` gets the rules. `MissionBook.tax_collector()` and its `tax_*` rows stay.

### 3.1 At 0:00
- **The Treasury** (red tag) is the Citadel's gate, (-10.5, -7.6) in Aldermere.
- **Three collectors** (gold) are already **walking their rounds**, one from each quarter, with no escorts (escorts come at Tier 2):

  | Collector | Starts at | His round: 3 debtor houses, coin each (g) |
  |---|---|---|
  | The Tax Collector (A) | the counting-house door (11.5, 0.4) | SE (6.5, 11.5) 15, S (-3.5, 12.5) 15, SW (-8.0, 11.5) 10 |
  | Deputy (B) | the north block (7, -8) | N (6.0, -10.4) 10, NW (-3.4, -10.4) 10, W (-10, 2.5) 10 |
  | Deputy (C) | the east block by the barracks (6.2, 5.4) | E (6.2, 5.4) 10, mid (-1, 8) 10, W (-7.6, 5.4) 10 |

  Their starts are 12-19 apart, so no Tier 1 cast reaches two of them (verify the house picks with `_house_reached()`).
- **Nine debtor houses** (orange) show their coin.
- Each collector's tag shows his satchel and his next door: "COLLECTOR - SATCHEL 15 - NEXT DOOR 0:09". He is edge-arrowed, and the countdown is honest.

### 3.2 The chain
1. He walks to his next door.
2. He knocks and stands **out of doors** for COLLECT 6 s (g). A **doorstep hush** keeps the door quiet while he knocks (a small QuietRings ring that moves with him). That is the stealth window, so a careful player is never at the mercy of traffic.
3. The house's coin moves into his satchel.
4. After his last door he carries the satchel to the Treasury, where it is **secured**.

### 3.3 The ledger (shared QuotaLedger)
- **Quota:** 50 (g).
- **Attainable** = secured + carried + coin in houses that some living collector is still due to visit.
- **Win** the moment attainable < 50.
- **Lose** the moment secured ≥ 50, or at dawn.
- **The objective row:** "Tribute 0/50 (100 left)".

### 3.4 Counters (each durable and bannered)
| Counter | Ledger effect | Banner (g) |
|---|---|---|
| Collector **killed** by any means, or **out of the walls** | his satchel is lost. **His unvisited houses pass to the nearest living collector**, appended to that man's round. The last one removed ends all collection. | A DEPUTY TAKES UP HIS ROUND / THE LAST COLLECTOR FALLS |
| **Confused while he knocks** | that house is lost: the debtor shuts his door, and he walks on | THE DEBTOR SHUTS HIS DOOR |
| **Frightened while carrying** (PANIC, FLEE, fright-SHELTER: Harvest H7's minds) | his satchel is lost; he walks on empty | THE COLLECTOR DROPS HIS SATCHEL |
| Debtor's house **burning, fallen or rotted** before its coin is taken | that house is lost | THE DEBTOR'S COIN IS LOST |
| Debtor's door **sealed** (inside a NO LEAVING law) when he knocks | that house is lost, because nobody can come out to pay | NO ONE COMES TO THE DOOR |
| Confused while walking, led a short way, or held | **time only** | why-not: HE STOPS, BUT KEEPS THE SATCHEL |

Removed: the indoor visits, the hide, the flush, the instant gate loss, and the mob.
Kept: a seen kill calls the bell (WATCH Lantern) and costs only the Unseen mark (G).

### 3.5 Doing nothing
Rough walking at about 0.6 u/s, with a 1.2x road factor:

| Collector | Road | Rounds done | Secures |
|---|---|---|---|
| B | ~40 u, ~67 s + 18 s at doors | | 30 at about **85 s** |
| C | ~38 u, ~63 s + 18 s | | 30 at about **81 s** |
| A | ~62 u, ~103 s + 18 s | | at about **121 s** |

So 50 is secured at about **1:25** (B and C), and the night is lost; the no-action case loses 3/3. The pressure is visible on the satchel tags from the first knock, at about 0:10.

## 4. The six gods
Each god removes all three collectors, or denies more than 50 coin (houses and satchels), or mixes the two.

| God | Starters | Route | Rough timing | Margin |
|---|---|---|---|---|
| Veil | doom, blight | Silent Doom on each collector in the street or at his doorstep: about 0.45 s, 10.45 s and 20.45 s. A doorstep kill is unseen. The alternative is Blight on a house (lost coin), or on a collector (he goes home ill: removed). | win at about **20.5 s** | about 60 s (the first secure is at about 81 s) |
| Ruin | smite, ember | Smite each collector at about 0.35, 10.35 and 20.35 s (loud: likely seen, so the bell rings, which is no loss). The alternatives are Ember on houses ahead of him, or Smite beside a carrying collector so he drops the satchel. | about **20.4 s** | about 60 s |
| Death | deathmark, raise | Death Mark at 0, 20 and 40. They die at 10, 30 and 50, slowed to 0.6 pace on the way. A dying collector still knocks, but his satchel is lost when he falls. Raise is spare. | about **50 s** | about 31 s |
| Passage | skylift, windfall | Skylift each collector out of the walls at 0, 20 and 40; each is out 1.4 s later. All three rounds pass near a wall at some point (verify set-down range: no limit is visible in SkyliftFx). Windfall STONE across his road only buys time. | about **41 s** | about 40 s |
| Decree | noleave, breath | Leaving Is Prohibited, then Breathing Is Prohibited, on each collector as he knocks (he stands still): A at 0/0.7 (dead at 3.7), B at 20/25.7 (dead at 28.7), C at 40/50.7 (dead at 53.7). The alternative is to seal a door before he knocks. | about **54 s** | about 27 s |
| Dominion | whisper, discord | Whisper each collector out of the walls in hops of 10: A at 0, B at 8, C at 16, then second hops at 20+, 28+ and 36+ (Mind Whisper's same-person rule). Discord at a door denies that house, a spare for a slow hop. | about **45 s** (verify: the hop counts are per round) | about 35 s |

**No god is under 5 s.** The tightest is Decree, at about 27 s.

**Flag on A.** "Denying two teams must not be enough" holds in its personnel sense: removing two collectors is never enough, because the third takes up their houses. In its coin sense it cannot hold at any quota of 34 or more: two of three teams always hold at least two-thirds of the coin, and denying them leaves the third team under any such quota. Making coin from two teams insufficient would need a quota of 33 or less, and then **any one team's full delivery loses**, the Warning's all-must-stop shape. That is question T-Q1.

## 5. Playstyle coverage
| GDD row | Concrete route | Gods (starters) |
|---|---|---|
| **Prevention** (before departure) | Rot, burn or seal a house before its collector reaches it | Veil (blight), Ruin (ember, smite), Decree (noleave), Passage (windfall OIL: verify) |
| **Interruption** (stop collection or transport) | Confuse him at the door, scare the satchel off him, kill or banish him on the road | all six |
| **Recovery** (partial delivery recoverable) | A secured satchel does not lose the night. Win by making the rest unattainable. | all |
| **Success** (attainable below quota) | QuotaLedger: attainable < 50, at once | n/a |
| **Failure** (quota received, or dawn) | secured ≥ 50, or dawn | n/a |
| **Destruction** (carts, supplies, infrastructure) | Burn, strike or rot a debtor's house | Ruin, Veil, Passage |
| **Elimination** (personnel, accounting for replacements) | Kill or banish all three; each death passes his houses on (the replacement accounting) | Veil, Ruin, Death, Decree, Passage |
| **Manipulation** (abandon duty, redirect goods) | Confuse at the door, lead him out, scare the satchel off him | Dominion, Ruin and Decree by fright |
| **Stealth** (quietly divert) | Doorstep kills and confusions, and sealed doors: the shared **Unseen** mark (groundwork P13) | Veil, Dominion, Decree, Death |

Other playstyles that fit:
- **Sabotage** (Veil, Decree, Ruin): rot or seal doors.
- **Containment** (Passage, Decree): banish, seal.
- **Chaos** (Dominion, Death, Ruin): fright makes him drop the satchel.
- **Patronage**: only through wishes.

There are at least three distinct outcome routes: remove all the collectors, deny the houses, and take the satchels.

**Not supported.** Carts (none on Aldermere's rounds; a Tier 2 add, which Skylift can lift as goods). Replacement teams come at Tier 4; the hand-over in §3.4 is the Tier 1 light version.

## 6. Steps and hints (verb-only; at least three playstyles each, F)
New board phases (the single-star lines stay): `round`, `knocking`, `carrying`, `treasury`.

| Phase | Step (counter) | Hint | Playstyles named |
|---|---|---|---|
| `round` | "Stop the tribute (gold)" (23), `n` | "Collectors (gold) knock at debtors (orange). Burn, rot or seal a house first, or kill or banish the collector; the others take up his doors." | Destruction, Sabotage, Containment, Elimination |
| `knocking` | "Confuse or kill him (gold)" (25), `s` | "He knocks (gold) for {n} s. Confuse him and the door shuts; kill him unseen here; or seal the door before he knocks." | Manipulation, Elimination, Containment |
| `carrying` | "Kill, scare or banish him (gold)" (32), `n` | "His satchel (gold) holds the tribute. Scare him and he drops it; kill him, or banish or lead him out of the walls." | Chaos, Elimination, Containment, Manipulation |
| `treasury` | "Stop him before the Treasury" (28), `n` | "He takes the tribute to the Treasury (red). Kill, scare or banish him before he gets in." | Elimination, Chaos, Containment |

Why-not banners (read-only, no RNG):
- HE STOPS, BUT KEEPS THE SATCHEL
- NOTHING TO TAKE YET (a scare on an empty satchel)
- THE DOOR IS ALREADY PAID
- HE RUNS BURNING (the shared burn_why)
- HIS DOORS PASS ON (a kill on a collector who is not the last: honest, since it counts for his satchel only)

## 7. Open questions (each recommendation provisional)
- **T-Q1. Quota shape.**
  - Option (a), recommended: 50/100 with the hand-over.
  - Option (b): quota 33/100. Coin from two teams is then never enough, but one team's full delivery loses.

  **Recommend (a).** It keeps the GDD's "partial delivery is fine" teaching, and removing collectors still needs all three.
- **T-Q2.** Rename the person tags "TAX COLLECTOR" and "DEPUTY" to "COLLECTOR"? **Recommend yes.**

## 8. Wishes (no new wish code)
| Wish | Fits? |
|---|---|
| A Poor Man's Fortune | **yes** (a house never collected and not destroyed) |
| The Corrupt Collector | **yes** (a collector led out alive) |
| The Merchant's Plea | weak (no shop on the rounds) |
| Broken Authority | **yes** (any collector stopped before the Treasury) |
| Bloodless Rebellion | **yes** (seal, confuse, drop and banish only) |

MISSION_TAGS `hunts_tax_collector` stays.

## 9. Shared code it would touch
- **New:**
  - `src/game/mission/tribute_board.gd`
  - `src/game/mission/tribute_director.gd`: a subclass of TaxCollectorDirector behind flags
  - `tests/test_tribute_rework.gd`
  - `text/tribute_text.gd`
  - `tax_board_*` rows in `god_t1_tax.tsv`
- **Flags in `assassinate_director.gd`:**
  - `visit_outdoors`
  - `no_hide`
  - `satchel`
  - `hand_over`

  All are off by default, because The Informer and The Bishop use the same director.
- **Shared (groundwork):** QuietRings (the moving doorstep ring), QuotaLedger, QuotaObjective (coin style), the text merge, burn_why, the Unseen reward, the play launcher, the god_gate marker.
- **Policy:** `tools/dev/routes/god_t1/tax.gd`.
- **Capital:** `capital_missions/tax_collector.gd` overrides (starts, rounds, coin). Reported only.
