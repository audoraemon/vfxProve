# First Prayers (FIRST_PRAYERS): rework design draft

Status: draft for the user, revision 1, 2026-11-28. Design and code reading only. Read on feat/Develop-Main fca87afc. **(g)** marks a first guess; "verify" means check it in code first. Every recommendation is provisional until the user signs off.

## Revision 1 (2026-11-28; the user's approved changes B, C, F, G, H)
- **B. No more bottleneck at the well.** A poor man who is ready now **slips past the well's guards when they do not see him**: while a guard looks at a wonder, turns to a fire or a body, is frightened, or is confused. That is the new "distracted" rule (§3.2). Removing the guards stays one option, not a requirement. Coming up, he waits below until the door is unseen again, so a seen exit never reports.
  - Four of six gods now have a **route with no kill**: Veil, Ruin, Passage and Dominion.
  - Death and Decree keep their kill routes; see the flag after the gods table.
  - The coverage and god tables have been redone.
- **C. The core shape is answering a need.** The work is the poor's needs (a sign, a fear). The guards are a timing problem, not a list of targets.
- **F.** Every hint line names verbs from at least three playstyles.
- **G.** Unseen is the shared Stealth reward.
- **H.** A play launcher (groundwork P14).

## 1. The mission today, and what breaks the rules

FirstPrayersDirector (a MirasHouseDirector):
- Three of eight poor must pray unseen, one at a time, for 32 s each, at the old well (-4.4, 2.8).
- **The poor walk there themselves, the first at 1:20**, then 2:50 and 4:00 (or 50 s after the one before).
- Faithful line the door in two timetabled windows. A report fills the Gaze. The night is lost if the Lantern looks, or at dawn.
- God T1R routes: fire pulls the Faithful away; brambles, and ALL IS WELL (both from powers that are no longer starters); and the door stands empty once every Faithful is dead (D34).

What breaks the rules:
- **Forced waiting.** Nobody moves before 1:20. D34 and D40 needed 60 s idle allowances.
- **Dead routes.** Two of them use powers that are no longer starters.
- **No need to answer**, which is the GDD's whole idea.
- **Luck.** The market crowd decides who witnesses a death.

## 2. The GDD's intent (§04 Mission 05)

Gain at least three new believers who **complete their first act of worship**. Potential believers and their **needs exist from descent**. Gratitude, wonder or fear moves them to worship.
- **Prevention:** resolve a need, or make worship safe.
- **Interruption:** influence, protect, assist.
- **Recovery:** make worship safe again, or turn to another mortal.
- **Success:** three worship, with **no scheduled prayer delay**.
- **Failure:** too few eligible mortals remain, or dawn.

No conversion is given for merely casting a spell.

## 3. The proposed design (core: answer a need)

Board only, behind flags (W-R1 style). `TierBook.board("first_prayers")` gets the rules. `MissionBook.first_prayers()` and its `prayers_*` rows stay.

### 3.1 At 0:00

**Four potential believers** (gold), of whom three are needed. Each one's tag names his need:

| Who | Where | Need | Answered when |
|---|---|---|---|
| **Doubter** x2 | the market, 3.5-5 from the well's door (outside every 3.0 cell around the guards) | "WANTS A SIGN" | He **sees a wonder**: any power's effect within SIGN_R 6 (g) that does not touch him. That covers a death, a building struck, burned or rotted, a beam, a falling load, the miasma, or the amber cell. A Discord or a whisper on someone else is unseen and counts for nothing. |
| **Afraid** x2 | the south-west quarter, each with his zealous brother (a Faithful, red) **3.0** from him, each pair inside a small QuietRings ring | "AFRAID - SHEPHERDED IN m:ss" | His brother **stops watching him**: dead, out of the walls, led or banished off, frightened, ill (Blight), confused (the dreams rule) or blind. Once the poor man sets out he keeps going. |

- **The well** has two **well guards** (Faithful, red), standing 2.8 apart, from 0:00. A QuietRings ring of radius 3 keeps everyone else off the doorstep. Each guard's tag shows his state: **WATCHING** or **LOOKS AWAY 0:0x**.
- **Leading or banishing a poor man to the well** (whisper, Skylift) counts as setting out.
- **Pressure.** Each brother takes his Afraid poor to the Temple at **1:00 and 1:30** (g, counted down). With both gone, only two candidates remain, so doing nothing loses 3/3 at about 1:30.

### 3.2 Worship, and slipping past (B)
- **A guard sees the door** only while he is on watch: alive, not blind (confused, whispered, the god's hold), not frightened, and **not distracted**.
- **Distracted** (new, g): for LOOK 10 s (g) after a wonder lands within LOOK_R 6 (g) of him, he turns to look at it. The same holds while a fire burns within 7 (today's F2 pull), and while a body or a lure draws him (Death Mark's gawkers, Windfall GOODS, a light). His tag counts the look down.
- **The doubters' sign can be the same wonder that distracts the guards.** They stand 3.5-5 from the door, about 6-8 s at 0.6 pace, inside LOOK 10 s. That timing is the point of the numbers (verify the pace at the market).
- **Going down.** A ready poor man at the ring's edge goes down **the moment no guard sees the door**, together with anyone else waiting (today's D34 together-prayer, widened from "no Faithful alive" to "no guard sees"). Each one prays PRAY 20 s (g).
- **Coming up.** When the prayer is done, he waits below ("PRAYED - WAITS BELOW") until no guard sees the door, then comes up a **Believer**. Nobody is ever seen coming up, so there is no hidden report.
- **Reports.** A guard on watch who sees a poor man **go in** (only possible if the poor man was led or banished in under his eyes) runs to the Temple with a report (Mira's rule). A delivered report fills the Gaze, and the Lantern looks. Kill or stop the runner to recover. That is honest, and the why-not warns of it.

### 3.3 Win and loss
- **Win:** the moment the third Believer comes up.
- **Lose:** the Lantern looks (declared on the plate; the toll adds +40, as today), fewer than three candidates remain, or dawn.

## 4. The six gods

Each row gives the kill-free route first where one exists.

| God | Starters | Route | Rough timing | Margin |
|---|---|---|---|---|
| Veil | doom, blight | **No kill.** Blight a house by the well at 0.5: a sign for both doubters, and both guards look 0.5-10.5. The doubters slip in by about 7 and pray 7-27. Blight Afraid 1's brother at 20.5: ill, he goes home, and the poor man sets out, walking 20 s to arrive at about 41. Blight the house again at 40.5 (cooldown 20): the guards look until 50.5. The doubters come up (2 Believers), Afraid 1 slips in at 41, prays 41-61, and comes up at the next Blight (60.5 + 0.5). | win about **61 s** | 40 s on the shepherding; each look covers its crossing by 3-9 s |
| Ruin | smite, ember | **No kill.** Ember a house by the well at 0: a sign, and the guards are pulled to the fire while it burns (about 13 s). The doubters slip in by about 7 and pray 7-27. Smite **beside** Afraid 1's brother at 0.35: frightened, he runs, and the poor man sets out, arriving at about 20. Ember another house at 15 (pull 15-28): Afraid 1 slips in at 20 and the doubters come up at 27. Ember again at 30 (pull 30-43): Afraid 1 comes up at 40. | about **40 s** | about 3 s on each look. **Thin**: the fallback is to Smite the guards (a kill), or chain the burning houses |
| Death | deathmark, raise | Death Mark Afraid 1's brother at 0 (dies at 10; the poor man sets out and arrives at about 30). Death Mark a **bystander** near the well at 20: his fall is a wonder and a lure, so the guards gawk at the body (verify that gawking sets OBSERVE for a Faithful) and the doubters see it. Death Mark the same way at 40 for the coming-up. Raise SPIRIT at the body scares the guards off; that is the frightened state, so they are not watching. | about **70 s** | about 20 s. **Kills a bystander or a brother**: Death has no kill-free starter (both need a death or a body) |
| Passage | skylift, windfall | **No kill.** Windfall GOODS by the well at 0: the guards are lured to the looters' heap (the "lure" verb), and the falling load is a sign. The doubters slip in at about 7. Skylift Afraid 1's brother off (out of the walls: gone, P4) at 0. The poor man arrives at about 21. Skylift **both guards** out of the walls at 20 (each is 1.4 from their midpoint): the door is clear for good, everyone prays, and the last comes up at about 41. | about **41 s** | about 20 s; no dead end needed now that P4 is shared |
| Decree | noleave, breath | Breathing Is Prohibited on the guards **without** a seal at 0: they choke and step out of the 2.5 circle (frightened, verify that it reads as fright), and the miasma is a sign. That gives a short window, about 2-4 s, so it is **not** the gate route. **Gate route (kills):** Leaving Is Prohibited, then breath, on both guards at 0/0.7 (dead at about 3.7, a sign). The doubters pray from about 12 to 32. The same on Afraid 1's brother at 20/25.7 (centred on his far side). The poor man prays 48.7-68.7. | about **69 s** | 31 s. **Decree's kill-free window is too short to rely on** |
| Dominion | whisper, discord | **No kill.** Discord well guard 1 at 0: with the dreams rule he forgets the watch; without it he is blind for 15 s. Whisper doubters 1 and 2 to the ring at 0 and 8. Whisper Afraid 1's brother off at 16: the poor man sets out and arrives at about 36. Discord guard 2 at 30: the door is clear, the three pray from 36 to 56 and come up while guard 2 is blind or forgetful. | about **56 s** | 24 s **with** the dreams rule. Without it, guard 1 is back at 15 s. The fallback is to whisper guard 1 off (8 s linger plus his walk back) |

**Flag on B.** The kill-free route is met for four of six gods.
- **Death** cannot avoid a death: both its starters need a death or a body. Its "no guard kill" route kills a bystander instead.
- **Decree's** only kill-free tool is the breath scare without a seal. Its window (about 2-4 s, verify) is too short to be a binding route.
- Both still win without killing the **well guards**. Death distracts them with a body; Decree's gate route does kill them.

That fits "Authority is not playstyle". If the user wants every god kill-free here, Decree would need a seal rule such as "a guard held in a NO LEAVING law turns to struggle with it" (see P-Q3).

## 5. Playstyle coverage

| GDD row | Concrete route | Gods (starters) |
|---|---|---|
| **Prevention** (resolve a need, or make worship safe, at once) | A wonder for the doubters; free an Afraid man from 0:00 | all six |
| **Interruption** (influence, protect, assist on the way) | Distract the guards as they cross; lead or banish a poor man in; stop the shepherding | all six |
| **Recovery** (make worship safe again; another mortal) | Wait below until the door is unseen; stop a report runner; four candidates for three | all six |
| **Success** (three worship, no scheduled delay) | Three Believers; worship starts the instant the door is unseen | n/a |
| **Failure** (too few eligible, or dawn; Gaze declared) | Fewer than three candidates, the Lantern looks, or dawn | n/a |
| **Destruction** (an oppressive dependency, or a show of power) | Strike, burn or rot a building as a wonder, which also distracts the guards | Ruin, Veil, Passage (a falling load) |
| **Elimination** (remove a threat) | Kill a brother or the guards | Veil, Ruin, Death, Decree |
| **Manipulation** (influence belief or participation) | Lead the poor; confuse the guards; lure them to goods | Dominion, Passage |
| **Stealth** (answer quietly, keep worship safe) | Slip past while they look away: the shared **Unseen** mark | Veil, Dominion, Passage |

Other playstyles:
- **Divine Patronage** is the heart of the mission.
- **Containment** (Passage, Decree): banish or hold the watchers.
- **Chaos** (Dominion, Death, Ruin): a spirit or a fire scares or pulls the guards.
- **Sabotage**: rot as a wonder.

Distinct outcome routes: show a sign, free the afraid, carry them in, and slip past or clear the door.

**Not supported.** The full belief model (the GDD itself says keep it simple), and permanent followers.

## 6. Steps and hints (verb-only, at least three playstyles each)

New board phases: `needs`, `watched`, `waiting`, `praying`, `below`, `report`.

| Phase | Step | Hint | Playstyles |
|---|---|---|---|
| `needs` | "Answer the poor (gold)" (22), `n` | "Each of the poor (gold) needs something. Strike, burn or rot a building near one, or kill, lead or banish the Faithful (red) who keeps him." | Destruction, Sabotage, Elimination, Manipulation, Containment |
| `watched` | "Draw the guards' eyes (red)" (26), `n` | "The guards (red) watch the well. Burn or rot something near, lure or confuse them, or kill them: the poor slip past unseen." | Destruction, Sabotage, Manipulation, Elimination |
| `waiting` | "Lead or banish them (gold)" (26), `n` | "The poor (gold) wait by the well. Lead or banish one in, or burn, lure or confuse to turn the guards (red) away." | Manipulation, Containment, Destruction |
| `praying` | "Keep the guards away (red)" (25), `s` | "They pray below (gold) for {n} s. Kill, lure, scare or confuse any guard (red) who comes back." | Elimination, Manipulation, Chaos |
| `below` | "Turn the guards away (red)" (26) | "They have prayed and wait below. Burn, lure, scare or confuse the guards (red) so they can come up unseen." | Destruction, Manipulation, Chaos |
| `report` | "Kill the Faithful running" (25) | "A Faithful (red) saw and runs to the Temple. Kill, seal or banish him before he gets in, or the Gaze rises." | Elimination, Containment |

"Draw the guards' eyes" is a step label and names no verb. Every verb the hints use (strike, burn, rot, kill, lead, banish, lure, confuse, scare, seal) needs a ClarityKit case. **The `report` line has only two playstyles; adding "lead" makes it three**: "Kill, seal, lead or banish him".

Why-not banners:
- NO ONE SEES IT (a quiet cast meant as a sign)
- THEY LOOK BACK IN {n} (a distraction that ends before the poor arrive)
- HE STILL WATCHES (a seal on a guard)
- THE POOR ARE IN IT (a kill whose reach takes a candidate)
- HE WILL SEE THEM GO IN (a lead or banish into a watched door)

## 7. Open questions (all recommendations provisional)
- **P-Q1.** The shared dreams rule. **Recommend yes.**
- **P-Q2.** The shepherding clock as the pressure. **Recommend yes.**
- **P-Q3 (new).** Should Decree get a kill-free route through a seal rule ("a guard held in a NO LEAVING law struggles with it and looks away")? **Recommend no.** Decree wins already, and the seal stays "holds, not blinds" everywhere else, which keeps the rule consistent.

## 8. Wishes

| Wish | Fits? |
|---|---|
| Answer My Prayer | **yes** (a named Afraid man freed and believing) |
| The Hidden Faith | **yes** (no report; it pairs with the Unseen mark) |
| Divine Proof | **yes** (both doubters see the same wonder) |
| Shared Devotion | **no** with four candidates; it would need five |
| The Abandoned Soul | **yes** (a designated Afraid man) |

## 9. Shared code it would touch
- **New files:** `src/game/mission/prayers_board.gd`, `tests/test_first_prayers_rework.gd`, `text/prayers_text.gd`, and the `prayers_board_*` rows in `god_t1_prayers.tsv`.
- **Flags in `first_prayers_director.gd` and `miras_house_director.gd`:** needs, candidates, guards from 0:00, the distracted state, slip-in, wait-below, shepherding, and no walker schedule. Every flag defaults off, because Mira's House shares the base.
- **The "a wonder he sees" and "distracted" helpers** stay in this branch (Prayers only). They read `Rules.cast_made`, `Crowd.danger_landed`, `structure_blighted` and the kills within SIGN_R and LOOK_R. **Verify** that a Faithful in OBSERVE (a gawker) is not on watch.
- **Shared:** QuietRings (the door and the pairs), the dreams helper, out of the walls for watchers (P4, so Passage no longer needs the dead end), the text merge, the Unseen reward, the play launcher, and the god_gate marker (D34 and D40 dropped on the board).
- **Policy:** `tools/dev/routes/god_t1/prayers.gd`.
- **Capital:** the `capital_missions/first_prayers.gd` overrides. Reported only.
