# First Prayers (Tier 1 rework): rulings

Board only (W-R1). Binding above these: the user's T1-R1..T1-R13 (`.superpowers/sdd/tier1-rework/rulings.md`), notably T1-R2 (a guard
confused at his post forgets the watch for the night), T1-R10 (the brothers' shepherding at 1:00 and 1:30 is the pressure), T1-R11
(Decree gets no special kill-free rule) and T1-R13 (Death Mark 2.0 s cooldown, 4.5 s to death, no leap at level 1; merged from
god/deathmark-adjust, e3fd3a53). Design: `first-prayers.md` Revision 1.

## Controller rulings (plan)
- P-R1 The board director is `PrayersBoardDirector extends FirstPrayersDirector` (new file); `PrayersBoard.apply` sets it, the
  brief, goal and lose texts, the objectives (Gaze + Believers, which loses at dawn and on `lost_reason()`) and the shared Unseen
  reward. `MissionBook.first_prayers()`, `FirstPrayersDirector` and `MirasHouseDirector` are untouched.
- P-R2 The board night replaces the old flow: no walker schedule, no market or priests' windows, no brambles, no D34.
- P-R3 The board policies live in `tools/dev/routes/god_t1/prayers_board.gd`; `prayers.gd` branches to them on a
  `PrayersBoardDirector` and keeps its off-board code unchanged (so the `god_*_prayers_play_*` rows do not move). `BOARD := true`.
- P-R4 `m.stretch = 1.0` on the board: every time is a real mission second.
- P-T1-7 A guard gawking (OBSERVE, at a body or a lure) is not recalled to his post while he gawks, and is not watching. In play a
  duty guard never gawks at a Death Mark body by himself: only the death, as a wonder, turns him (LOOK).
- P-T1-8 Only the two guards see the well's door. The brothers never count for it. A brother whose afraid is answered while he
  shepherds him gives up the walk and goes back to his day.
- P-T2-D (REPLACED by P-T6-D1, T1-R11) Decree's gate route was kill-free. Leaving Is Prohibited on open ground and Breathing Is Prohibited are wonders (the design's
  §3.1 lists the amber cell and the miasma), so they turn the guards. The breath near the brother frightens him off. No special
  seal rule was added, so T1-R11 holds as written. A kill variant (seal and breath on the guards) was tried and dropped: the crowd
  round the door died with them, the Gaze filled, and a doubter walking in was killed. **Open question P-Q4 below.**
- Shared-lookup ruling: the board steps are their own list (`first_prayers.board` in `text/prayers_text.gd`), read through
  `MissionSteps.board_steps()` / `night_steps()`. That lookup and the ClarityKit hunks are copied byte-for-byte from the Tribute
  branch (7542c32c), so the batch merge is clean. The single-star night keeps its own steps and lines.

## Implementer rulings (director, task 1)
- P-T1-1 `read_seconds` (the prayer) is set to PRAY 20 s in the board director's own `_init()`.
- P-T1-2 Hint phase `guarded` (named `watched` in the design) = someone answered is walking in and a guard sees the door. `needs`
  is everything else.
- P-T1-3 WAIT_R is 3.6 (the ring's 3.0 plus margin). A walker who stands still 2 s within 5.6 of the door also waits there.
- P-T1-4 A candidate set down inside the ring (banished there) is answered and waits. Only a man led there by the god's whisper or
  light while a guard watches is reported. A man who walked in by himself, or stopped by himself to look at something by the door,
  is never reported (fix a0ee0341: only `Person.lured()` brings an OBSERVE man).
- P-T1-5 The guards are the two people nearest the door (clergy included), so the Faithful are exactly the guards and the brothers.
- P-T1-6 The card's brief is two short lines (it must wrap to 7 lines or fewer).
- Fix round: a reported man is not stuck. Once the god's hold on him ends he waits like any walker and goes down when the door is
  unseen. A guard who dreamt is let go (not held at his post). If the shrine is flushed, a man waiting below comes up unseen.

## Implementer rulings (text and why-not, task 3)
- P-T3-1 The board phase is `guarded`, not `watched`: `first_prayers.watched` is a single-star key a text file may not reuse.
- P-T3-2 The single-star step "Lead the poor (gold) to the well" is read in every phase by ClarityKit, so `lead` has a case in
  every board phase.
- P-T3-3 THEY LOOK BACK IN n: n is the wonder's delay plus LOOK (10 s). The banner shows only when every guard who sees the door is
  within LOOK_R of the cast and the nearest ready man needs longer than n to reach the door.
- P-T3-4 HE WILL SEE THEM GO IN is for a lead only (a banish into the ring is answered, never reported). HE STILL WATCHES (a seal on a
  guard) cannot fire in ordinary play: a seal is itself a wonder that turns him. It stays for a widened cast.
- P-T3-5 NO ONE SEES IT: a quiet cast that is no wonder and no kill, within SIGN_R of a doubter who still wants a sign.

## Policy rulings (tasks 2 and 4)
- Dominion whispers a doubter into the ring only while no guard sees the door; whispering him earlier was reported on every seed.
  Both brothers are whispered away first, while a guard still watches. The win near 70 s is bounded by Discord's 30 s cooldown
  plus the 20 s prayer.
- Decree's open-ground spots: Breathing Is Prohibited needs 3.0 clear of everyone, since it kills. Leaving Is Prohibited only holds,
  so it needs 0.5 clear (the guards' own ground and their midpoint allowed). Neither may reach a poor man.
- Raise is never cast at a body within the spirit's fright reach of a poor man.
- Death marks a bystander chosen first by how many unsigned doubters stand within BYSTANDER_R of him, then by the guards (a death only the
  guards see is a look, not a sign). It also marks one when a poor man walks in while a guard sees the door. The first gate lost seed 2:
  four marks fell by the guards only, and the far doubter never saw a sign before the five-mark budget ran out (fix 452cd9d2).

## Numbers (first guesses, kept; no tuning round was needed: only policies were fixed)
SIGN_R 6, LOOK_R 6, LOOK 10 s, FIRE_PULL 7, PRAY 20 s, SHEPHERD_AT 60 / 90 s, RING_R 3.0, GUARD_GAP 2.8, BROTHER_R 6, POST_R 2.5.
Doing nothing always loses, but not always early. Seed 2 loses at 107.6 s, when both afraid are taken in (TOO FEW OF THE POOR REMAIN). Seeds 1
and 3 lose at dawn (300 s), with too few believers: only one afraid is taken, because the other's brother does not get him to the Temple.

## Open questions for the user
- ~~P-Q4~~ Answered by T1-R11: Decree must kill (P-T6-D1).
- **P-Q5.** On the board, the Unseen mark is lost only through the shared rule (Local Emergency). A delivered report loses the night
  outright, so the report hook never decides the mark on a won night. Is that the intent?
- **P-Q6.** Doing nothing loses at 1:48 on seed 2, and only at dawn on seeds 1 and 3 (one afraid is never taken in), not at the design's
  ~1:30. Should both afraid always be taken, with SHEPHERD_AT moved to about 40 / 65 s, so an idle night ends early?
- **P-Q7.** HE STILL WATCHES never fires in ordinary play (P-T3-4). Drop it?
- **P-Q8.** The Capital (`first_prayers@capital`) keeps the single-star night: `TierBook.board()` does not serve the composite id.

## Night variety (T1-R14, task 6: ca761cb8 + review fixes a6d615b7)
- P-V1 The board draws its variety once at `_begin()` from `NightVariety.of(crowd, "first_prayers")`, in the order: posts layout,
  quarter, doubter count, each by `pick()` (the count by `pick([2, 3])`, so `fixed()` can force it). `variety` is public; a test sets it
  before setup. The town's own poor are noted once before the draw, so a second draw never reads its own pick as a town override.
- P-V2 Posts layouts: "either side of the door", "before and behind the door", "slanted across the door" (120 degrees; a 45 degree
  slant put a post on unwalkable ground). Each keeps both posts walkable, GUARD_GAP (2.8) apart and centred on the door, so one Skylift
  beam at the door's middle still takes both.
- P-V3 Where the poor wait: "south-west quarter" (-11, 12, the old spot), "south-east quarter" (10, 13.5), "north-west quarter"
  (-9, -8). `poor_spot` and `poor_quarter` come from the choice, so the tour names the drawn one. "West lanes" was dropped (a pair stood
  2 off a doubter). A town that sets its own poor (the Capital) keeps its spot, its name and the plain posts; the picks are still drawn.
- P-V4 Doubters: 2 or 3. Believers needed stays 3. No step, hint, brief or goal line names a place or a count (the brief now says "The
  poor wait to be answered."). Doing nothing loses on every quarter (tested at 3 doubters).
- P-V5 The gate's seeds 1-3 draw the plain posts ("either side") three times; they vary the quarter (south-west, north-west,
  north-west) and the doubters (2, 3, 2). The other posts layouts and the south-east quarter are proven by the tests (all 18 layouts
  walked with `NightVariety.fixed`) and by light runs on seeds 5, 7, 9 (all six gods won).
- P-V6 The stream never moves the crowd's rng (tested after a full `_begin`). The single-star night draws nothing; its refs did not move.

## Decree kills (T1-R11, task 6)
- P-T6-D1 Decree's route: Leaving Is Prohibited over both guards where they stand, then Breathing Is Prohibited on the same place. Both
  guards choke; the deaths are the sign and the look, and the door is unseen for good. The amber is laid only where no poor man, brother
  or bystander is in the air; after AMBER_PATIENCE (6 s) it accepts bystanders, never a poor man or a brother. An afraid is freed (the
  breath beside his brother) only while the doubters cannot make three. Gate: every Decree seed kills both guards, no poor man, Gaze 0.
- P-T6-D2 `airless_door()`: while the air of Breathing Is Prohibited lies over the door (within its radius + 1.5), answered poor men wait
  where they stand and men who have prayed wait below; both go on when it lifts (about 9 s). Without it a doubter stood on the air's rim
  and choked on one night in three. Board director only.
- P-T6-3 The policy state line prints `killed=<guards>/<poor+brothers>` and `layout=[posts|quarter|n doubters]`. Death's route kills
  one poor man or brother on every seed (`killed=0/1`, unchanged from 452cd9d2: a bystander mark); Passage kills guards (1-2).

## Gate (god_gate --only=prayers, a6d615b7): 6/6, none lost 3/3
| God | Wins | Median | Idle max |
|---|---|---|---|
| Ruin | 3/3 | 47 s | 29 s |
| Death | 3/3 | 42 s | 26 s |
| Veil | 3/3 | 108 s | 36 s |
| Passage | 3/3 | 68 s | 28 s |
| Decree | 3/3 | 65 s | 40 s |
| Dominion | 3/3 | 70 s | 29 s |

Refs: 15 of the 21 board rows re-recorded (seeds 2 and 3 draw new layouts; Decree's seed 1 now kills). The six seed-1 rows other than
Decree's kept their checksums (seed 1 draws the old layout). Guard (single-star prayers, miras, warning, digest, crowd_check, calm):
ok=96, bad=0. Previous gate (452cd9d2): Ruin 47/25, Death 43/35, Veil 72/36, Passage 53/29, Decree 44/23, Dominion 71/30.

## The old well shrine's sprite (the user's play-test request, 2026-11-30)
- P-A1 The shrine draws `gpt_well_shrine`: a sealed stone well house with a slate hip roof and a barred plank door. The user chose it from
  two Codex CLI paintings (`concepts/GPT/well_shrine_sheet_v1.png`, blockout `13_well_shrine`). It was converted by `gpt_convert.py`,
  with grow 0.8333 to fit its plinth to the shrine's 0.4 footprint (41 x 56 px, outline 0.070, 37 colours).
- P-A2 It is visual only. `SpriteArt._prayers_shrine` serves it for role `well_shrine` alone (the Capital's First Prayers too), and
  Broken Lanterns' posts keep their drawn post. The structure's footprint, height and the door spot are unchanged, so the guards' sight
  of the door ("only guards see the door") is the same. The painted door faces the lit left side, where the DOOR tag stands.
- P-A3 The set is in `CapitalPlots.SETS` (its blockout footprint and height) and `UNUSED` (never a plot), with a `BuildingTypes` row
  (SHRINE, 40 hp, like the wayside cross).
