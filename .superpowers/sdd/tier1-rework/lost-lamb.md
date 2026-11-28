# The Lost Lamb (LOST_LAMB): rework design draft

Status: draft for the user, revision 1, 2026-11-28. Design and code reading only. Read on feat/Develop-Main fca87afc. **(g)** marks a first guess; "verify" means check it in code first. Every recommendation is provisional until the user signs off.

## Revision 1 (2026-11-28; the user's approved changes C, E, F, G, H)
- **C. The core is protect and guide.** The opposition that matters now comes **to him**:
  - The Church investigator hunts him from 0:00. He searches while the acolyte hides, then pursues him on sight of his trail.
  - The patrols cross his roads.

  The wardens are now only the **state of each gate**. The god's work is to keep his road clear, draw off or stop his pursuers, and guide him (lead, banish, lure). The god table has been redone around three threats per route: the gate, the pursuer and the patrol.
- **E. Why he waits.** Each gate shows a plain map state: **WATCHED** (red) or **CLEAR** (green). The acolyte's tag says what he is doing and why ("WAITS: BOTH GATES WATCHED", "WAITS: PATROL AHEAD", "RUNS FOR THE SIDE GATE", "HIDES"). If he has not moved for STALL 4 s (g), he re-plans: first the other gate, then another road, then the nearest doorway out of sight.
- **F.** Every hint line names verbs from at least three playstyles.
- **G.** Unseen is the shared Stealth reward.
- **H.** A play launcher (groundwork P14).

## 1. The mission today, and what breaks the rules

LostLambDirector (an EscortDirector):
- The acolyte hides at the north-east fountain (11.4, -10).
- There is **one** way out, the west (Main) gate, with an inner and an outer watch post.
- Two patrols walk their beats, and searchers come at 2:30.
- A soldier seizes him on sight (2.5) and marches him to the Temple, which loses the night. Felling the seizer frees him.
- He moves only by the god's hand, or he **bolts** on a startle or **at 1:00**.
- The gate watch changes on a 30/25/45 s cycle.

What breaks the rules:
- **Waiting.** The bolt timer and the watch-change cycle are waits that the hints name. Lamb x Death needed a 60 s idle allowance (D46).
- **One route.**
- **Not autonomous.** The GDD's faithful "recognizes safe routes" and leaves when they permit.
- **Not protection.** The work is clearing a static corridor, not guarding a moving person.

## 2. The GDD's intent (§04 Mission 04)

The mission is about protecting and extracting someone by indirect help. A faithful mortal moves on his own and recognizes safe routes, while guards and a Church investigator search for him.
- **Prevention:** secure a route, and he leaves when it permits.
- **Interruption:** protect him, distract the pursuit, enable his movement.
- **Recovery:** undo a temporary capture.
- **Success:** he reaches **any declared safe point** alive.
- **Failure:** he dies, is captured for good, or dawn comes.
- Avoid escort AI stalls. Tier 1: one faithful, light patrols.

## 3. The proposed design (core: protect and guide)

Board only, behind flags (W-R1 style). `TierBook.board("lost_lamb")` takes the rules. `MissionBook.lost_lamb()`, its `lamb_*` rows and the Hunt stand-in stay as they are.

### 3.1 At 0:00
- **The acolyte** (blue) hides at the north-east fountain. His tag reads "ACOLYTE - WAITS: BOTH GATES WATCHED".
- **Two declared ways out**, each with its map state:

| Gate | Road from the fountain | Watched by | Crossed by |
|---|---|---|---|
| **Side Gate** (15.1, 9) | ~20 u, ~33 s | one warden | the **east patrol** (2 men; new beat about x 13.5, y -5..5; g, verify walkable) |
| **West (Main) Gate** (2.7, 15.5) | ~27 u, ~45 s | today's inner and outer posts | today's two patrols |

- **The Church investigator** (red, edge-arrowed) leaves the Temple door (0.8, -5) at 0:00.
  - While the acolyte hides, he searches three doorways (8 s each, g) on his way to the fountain. His tag counts down: "INVESTIGATOR - FINDS HIM IN 0:36".
  - Once the acolyte is moving, he **pursues** at pace 0.9 (g, above the acolyte's ~0.6), re-aimed every 0.5 s. His tag gives the honest catch ETA: "CATCHES HIM IN 0:3x".

### 3.2 The acolyte guides himself (safe-route evaluation, E)
- **A gate is CLEAR** when none of its watchers is on watch. On watch means alive, at his post and not blind (confused, whispered, the god's hold).
- **When a gate turns CLEAR** he sets out for it, the nearer first. The banner reads HE SEES A WAY OUT.
- **He halts** when a soldier would see him within his next few steps (SIGHT plus 1). His tag reads "WAITS: PATROL AHEAD".
- **He re-plans when stalled** for STALL 4 s:
  1. Go to the other gate if it is CLEAR.
  2. Otherwise take the grid road that avoids every soldier's sight.
  3. Otherwise hide in the nearest doorway, unseen. His tag reads "HIDES", and he leaves again as soon as a route clears.

  He never stands in sight waiting.
- **He also bolts**, as today but with no 1:00 timer, when a startle lands within 6 or the investigator comes within 6. Then he runs for the nearest CLEAR gate, or the nearer gate if both are watched. The tag says which.
- **The god can guide him directly:**
  - lead him (whisper);
  - banish him (Skylift). A set-down within 1.2 of a **CLEAR** gate's outer mouth counts as out;
  - lure him (a light or a body).

### 3.3 Capture and recovery (today's, kept)
- A seizer marches him toward the Temple.
- If the seizer is felled, blinded, banished or taken off his errand, the acolyte is freed where he stands and re-plans.

### 3.4 Win and loss
- **Win:** the moment he is out by either gate, alive.
- **Lose:**
  - he is delivered to the Temple (a threat ETA is shown);
  - he dies (DO NOT KILL);
  - dawn comes.
- **Doing nothing loses 3/3.** The investigator finds him at about 0:36 and marches him back, and he reaches the Temple at about 1:05.

### 3.5 Durable versus temporary

| Act on | Durable | For now only |
|---|---|---|
| Warden | killed, out of the walls (shared rule P4), or confused at his post (the shared "dreams" rule, if L-Q1) | whispered off, blinded, set down inside the walls |
| Patrol | killed, or out of the walls | confused, led off, held in a seal |
| Investigator | killed, or out of the walls | held 15 s in a seal (he cannot pursue: Containment), led off, slowed by a Windfall STONE across his road |

## 4. The six gods (Side Gate route)
Each god deals with three threats: the patrol, the investigator and the warden.

| God | Starters | Route | Rough timing | Margin |
|---|---|---|---|---|
| Veil | doom, blight | Doom the east patrol pair (walking within 0.8) at 0.45. Doom the investigator while he searches at 10.45; his Temple street may be busy, so the bell may ring, which loses nothing. Doom the warden at 20.45, and he sets out. **Or** Blight the warden (ill, home) for a quiet open. | win ~**54 s** | ~35 s (nothing left in his way) |
| Ruin | smite, ember | Smite the patrol at 0.35 (one Smite if both are within 0.6; else a second at 10). Smite the investigator at 10.35 (or 20). Smite the warden at 20.35 (or 30): the way clears. | ~**54-64 s** | ~30 s |
| Death | deathmark, raise | Death Mark the investigator at 0 (frail at once, 0.6 pace, so he cannot catch or find in time; dies at 10). Death Mark patrolmen a at 20 and b at 40 (die at 30 and 50). Death Mark the warden at 60 (dies at 70; the acolyte waits hidden at the fountain until then, his tag says why). Raise SPIRIT scares pursuers off, but **not within 4 of him**. | ~**103 s** | idle never over 20 s; longest run, inside 2 min |
| Passage | skylift, windfall | Skylift the warden out of the walls at 0 (gone, P4): the gate is CLEAR at 1.4 and he sets out. The investigator pursues (catch ETA ~35 s). Skylift **the acolyte himself** to the Side Gate's outer mouth at 20: out at 21.4. Windfall STONE across the investigator's road is spare. | ~**21 s** | ~14 s (vs the catch ETA) |
| Decree | noleave, breath | Seal plus breath on the warden at 0/0.7 (dead at 3.7): he sets out. **Seal the investigator** as he pursues, at 20: held 15 s, a Containment counter with no kill. Breath on the east patrol pair at 25.7: without a seal they step out choking and are off their beat for a few seconds (verify the off-errand window, as today's lamb policy uses it). He arrives at ~37. | ~**37 s** | **thin, ~5 s** on the patrol scare. Fallback: seal plus breath on the patrol first (at 0), the warden at 20/25.7, arriving at ~62 |
| Dominion | whisper, discord | Discord the warden at his post at 0: he forgets the watch if L-Q1 holds, else he is blind 15 s, enough to start him. Whisper the investigator away at 0, the patrolmen at 8 and 16, and the investigator again at 28 (the 20 s same-person rule). He arrives at ~33. | ~**33 s** | **thin, ~8 s** (patrolmen back at ~33-41). Fallback: lead the acolyte round by whisper |

Flags:
- Decree's fast route and Dominion's are thin. Both have a safer fallback in the policy, as the order of play.
- Death is the longest, at about 103 s.
- Passage can carry him out at 21 s. That is fine under "Authority is not playstyle", but it is the quickest.

## 5. Playstyle coverage

| GDD row | Concrete route | Gods (starters) |
|---|---|---|
| **Prevention** (secure a route; he leaves when it permits) | Turn a gate CLEAR; he sets out by himself | all six |
| **Interruption** (protect, distract pursuit, enable movement) | Stop, hold or lure the investigator and the patrols on his road; lead or banish him past them | all six |
| **Recovery** (temporary capture undone) | Fell, blind or banish the seizer; he re-plans | all six |
| **Success** (any declared point, alive) | Either CLEAR gate's outer mouth | n/a |
| **Failure** (dies, captured, dawn) | delivered, dies, dawn | n/a |
| **Destruction** (open a way, disrupt pursuit, never harm him) | Windfall STONE across the investigator's road; strike down a seizer. No wall breach: Tier 1 cannot open a wall | Passage, Ruin |
| **Elimination** (remove threats) | Kill the investigator, the patrols, the warden | Veil, Ruin, Death, Decree |
| **Manipulation** (redirect him or the pursuers) | Lead him; lead or confuse the pursuers | Dominion |
| **Stealth** (resolve threats quietly while he moves) | Doom, Blight, Discord, quiet lifts: the shared Unseen mark | Veil, Dominion, Passage, Death |

Other playstyles:
- **Containment** (Passage, Decree): seal the investigator, banish the warden.
- **Chaos** (Dominion, Death, Ruin): a spirit or a loud blow scares the pursuers. Honest risk near him.
- **Divine Patronage**: this is the mission's own fantasy.

Distinct outcome routes: open a gate and let him walk, carry him out, break a capture, and out-run the pursuit by holding it.

Not supported:
- **"Create a safe opening" (a breach).** Walls, gates and towers are Skylift's KEEP_ROLES, and Smite only dents them.
- **Permanent capture** is Tier 3.

## 6. Steps and hints (verb-only, at least three playstyles each)
New board phases: `hidden`, `running`, `led`, `caught`, `pursued`.

| Phase | Step | Hint | Playstyles |
|---|---|---|---|
| `hidden` | "Clear a gate (green) for him" (28), `s` | "He (blue) leaves by a gate no warden (red) watches. Kill, banish or confuse a warden; seal or kill the searcher. Found in {n} s." | Elimination, Containment, Manipulation |
| `running` | "Keep his road clear (red)" (25) | "He runs for the gate. Kill, hold, banish or lure the soldiers (red) on his road." | Elimination, Containment, Manipulation |
| `pursued` | "Stop the investigator (red)" (27), `s` | "The investigator (red) catches him in {n} s. Kill, seal or banish him, or lead him away." | Elimination, Containment, Manipulation |
| `led` | "Lead or banish him out (blue)" (29) | "He waits where you left him. Lead or banish him to a clear gate (green), or kill or hold the soldiers (red) near." | Manipulation, Containment, Elimination |
| `caught` | "Kill or hold his captor (red)" (29) | "He is caught. Kill, hold or banish the soldier taking him (red), or lead him off, before the Temple." | Elimination, Containment, Manipulation |

The gate-change lines go away on the board.

Why-not banners:
- HE WILL FIND HIS WAY BACK (a warden set down inside the walls)
- THE GATE IS WATCHED (a banish onto a watched gate)
- HE STILL SEES (a seal on a watcher: held, not blind)
- DO NOT KILL

## 7. Open questions (all recommendations provisional)
- **L-Q1. The shared "dreams" rule:** a watcher confused at his post forgets his watch for the night. Recommend **yes**.
- **L-Q2. A third way out** (the barred postern)? Recommend **not at Tier 1**.
- **L-Q3 (new). The investigator's pace** of 0.9 versus the acolyte's ~0.6 makes the pursuit real (an honest catch ETA). Recommend **yes**, tuned only after the gate runs.

## 8. Wishes

| Wish | Fits? |
|---|---|
| No One Left Behind | **yes, if trivial**: a second charge (EscortDirector supports many) |
| A Silent Departure | **yes**: no toll before he is out |
| Shelter of the Forgotten | **yes**: his hiding place stays intact |
| The Merciful God | **yes**: every pursuer alive (seal, lead, confuse, banish) |
| Freedom from Fear | **yes**: no pursuer in sight at the gate |

## 9. Shared code it would touch
- **New:** `src/game/mission/lamb_board.gd`, `tests/test_lost_lamb_rework.gd`, `text/lamb_text.gd`, and the `lamb_board_*` rows in `god_t1_lamb.tsv`.
- **Flags in `escort_director.gd`** (all off by default, because The Prisoner and Exodus share it): several ways out, each with its watchers and a CLEAR/WATCHED state; the pursuer; safe-route departure; the halt; the stall re-plan; and `watch_changes = false`, which exists already. **Read Exodus first**: it has many charges and may already hold multi-exit pieces.
- **Flags in `lost_lamb_director.gd`:** no 1:00 bolt on the board.
- **Shared:** the dreams helper (P3), the out-of-walls rule for watchers (P4), the text merge, the Unseen reward, the play launcher, and the god_gate marker (D46 dropped on the board).
- **Policy:** `tools/dev/routes/god_t1/lamb.gd`.
- **Capital:** the `capital_missions/lost_lamb.gd` overrides (two gates, beats, investigator start). Reported only.
