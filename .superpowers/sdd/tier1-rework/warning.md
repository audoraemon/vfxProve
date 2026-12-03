# The Warning (board, landed): playstyle coverage

Documentation only, 2026-11-28, revision 1. This page makes no design change: it describes the landed board Warning at feat/Develop-Main fca87afc, in the same format as the other four Tier 1 designs.

Sources:
- `.superpowers/sdd/warning/design.md`
- `.superpowers/sdd/warning/rulings.md` (W-R1..W-R16, W-Q1..W-Q12)
- `src/game/mission/starfall_director.gd`, `warning_director.gd`, `tools/dev/routes/god_t1/warning.gd`

## Revision 1 (2026-11-28)
- This file is new; it adds the coverage table for the landed Warning.
- Groundwork points the Warning at two shared pieces:
  - the Unseen reward (P13), which is behaviour-identical: see groundwork;
  - the play launcher (P14).

## The night in brief (as landed)

Three watchmen stand at three gate posts from 0:00 (Postern, Main Gate, Side Gate), each inside a quiet ring. They set off at 0:20, 0:40 and 1:00, mission seconds. One star falls at 0:01. A watchman who sets off runs to the bellkeeper. The keeper tolls the bell, which turns the Lantern (Herald), then runs to the Temple door.

- **Win:** all three warnings are stopped and none is carried.
- **Lose:** a Herald reaches the Temple, or dawn comes.
- **Bonus:** Unseen (`UnseenObjective`: the alarm never reaches Local Emergency).

## Playstyle coverage

| GDD row | Concrete route in the landed design | Gods (starters) |
|---|---|---|
| **Prevention** (make carriers unavailable before departure) | Act on a watchman at his post before his tag runs out: kill him unseen inside his quiet ring, set him down or lead him out of the walls (W1), or confuse him so he dreams it (dreams_stop). | Veil (doom), Ruin (smite; ember, which is a delayed kill and a burning run, see W-Q11), Death (deathmark), Passage (skylift out), Decree (noleave + breath, W-R10), Dominion (discord, or whisper out through his gate; the postern's key, K2/W-R11) |
| **Interruption** (interrupt movement, redirect, make delivery impossible) | Kill, banish or lead out a watchman who has set off, the bellkeeper who carries it, or a relay witness. The bell lies (W2) and the body at the gate (W3) remain unnamed extra routes (W-R2). | all six. A confuse or a lead that stays in town only pauses him (the "HE STOPS, BUT KEEPS THE WARNING" banner). |
| **Recovery** (none after a valid delivery; delay alone is no victory) | As the GDD says: a Herald at the Temple is final. A toll is not a loss: it turns the Lantern, and the Herald can still be killed before the door. A seen kill relays the warning to a witness, so it is recoverable by stopping the relay. | all six (stop the Herald or the relay) |
| **Success** (no warning can be delivered) | StarsObjective: all three stopped and none running, at once | n/a |
| **Failure** (a warning arrives, or dawn) | HeraldObjective (a Herald within TempleReport.REACH of the door), or the dawn clock | n/a |
| **Destruction** (disable a route or a receiving mechanism) | **Weak spot.** Blight on the bell tower (or the tower felled) breaks the bell. Carriers then walk to the Temple at BROKEN_PACE. **It buys time only and never wins** (the user's decision 2, W-R3). No other route or receiver can be destroyed: walls, gates and towers are KEEP_ROLES, and Smite only dents them. | Veil (blight on the tower), Ruin (smite blows, slowly) |
| **Elimination** (remove valid carriers) | Kill each watchman at his post, unseen (the main route for four types) | Veil, Ruin, Death, Decree |
| **Manipulation** (redirect or interrupt intent) | Confuse him at his post (he dreams it), or lead him out through his own gate | Dominion (and Passage's banish, which is Containment) |
| **Stealth** (no divine detection) | Quiet rings make every post kill unseen. The Unseen bonus means no Local Emergency, and three Smites at posts never raise it (tested, G4). | Veil, Death, Dominion, Decree; Ruin with care |

Other playstyles (the GDD affinities table):
- **Sabotage** (Veil, Decree, Ruin): **weak, as for Destruction.** The bell break is the only sabotage, and it buys time only.
- **Containment** (Passage, Decree): banish or lead out of the walls (W1), and Leaving Is Prohibited holds a runner. That is natural and strong.
- **Chaos** (Dominion, Death, Ruin): a seen kill relays and the toll turns the Lantern. Loud play stays valid ("the bell never loses outright"), but chaos is not a winning route by itself.
- **Divine Patronage**: **only through the wishes** (Unheard Omen, Sacred Mercy, A Father's Return, Eyes of the Crown, Peaceful Streets). The main objective has no patronage route.

There are at least three distinct outcome routes: kill, take out of the walls, and confuse at the post. The bell break is a fourth, but it delays only.

## Known weak spots (honest)
- **Destruction and Sabotage** reach only the bell, and the bell buys time only (W-R3, the user's ruling). They are not a win route.
- **Patronage** comes only through the wishes.
- **The run is short.** Veil and Ruin clear in about 22-25 s, Death in about 50 s (W-Q2, open).
- **Decree's margin is thin:** about 5 s on the third Breath (W-Q8).
- **Dominion relies on the dreams rule** for the 20 s and 40 s watchmen (W-R7).
- **W-Q12:** Blight on a watchman sends him home ill. That works as a counter, but the user has not yet ruled whether it is intended.

## Hint lines and the three-playstyles rule (revision item F)

The landed lines already name three playstyles each:

| Line | Playstyles |
|---|---|
| `warning.posts`: kill, banish, lead, confuse | Elimination, Containment, Manipulation |
| `warning.running`: kill, banish, lead | the same three |
| `warning.broken`: kill, banish, lead, confuse | the same three |
| `warning.relay` and `warning.bell` (WARNING_RELAY / WARNING_BELL, shared with the single-star Warning) | kill only: **one playstyle** |

`warning.relay` and `warning.bell` are kept unchanged under W-R1, because the single-star Warning and The Omen share those lines. Meeting F there would need board-only keys (`warning.board_relay`, `warning.board_bell`). That is a small text-only change, but it moves no ref. It is left for the user (see summary.md).
