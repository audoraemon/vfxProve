# The Cube: the three higher Awakens (design)

Date: 2026-12-27. Status: APPROVED by the user 2026-12-27 (all three chambers in one run; a full Gaze stops the tree for 12 s, it never loses the rite).
Parent: `2026-12-11-kak-cube-awaken-design.md` (approved; §8 names these chambers, §13 to §15 are the three play-test reviews).
Marks: **(user)** = already decided by the user. **(my call)** = the designer's proposal. *first guess* = tuned by the gates and the play test.

## 1. Intent

The user asked for the Awaken mission to scale for Tier 3, Tier 4 and Tier 5. Only The Sapling (level 10, into Tier 2) exists, so a god stops
for good at level 20. This adds the rites of level 20, 30 and 40: the same maze game with a bigger tree, more roads and one new problem each.

Success: each rite feels like The Sapling grown up and not like The Sapling with more soldiers. Every god type can win each one with its own powers.

Not in this work: Eclipse (level 50), new god powers, new painted art, changes to The Sapling.

## 2. The three chambers

Higher tiers change how the Lantern behaves, never the marchers' hit points **(user, GDD)**. The first review showed that more soldiers on one road
are not harder and that attacks from several sides are, so the entrances and the new rule carry the difficulty.

| | The Sapling (today) | The Young Tree | The Elder Tree | The Ancient Tree |
|---|---|---|---|---|
| God level, into | 10, Tier 2 | 20, Tier 3 | 30, Tier 4 | 40, Tier 5 |
| Entrances | 2 | 3 | 3 | 4 |
| Maze cells | 12 x 12 | 12 x 12 | 14 x 14 | 14 x 14 |
| Gate slots, stones | 7, 4 | 8, 4 | 9, 5 | 9, 5 |
| Seats, reserve | 8, 16 | 10, 20 | 12, 24 | 12, 28 |
| Full ring ripens in | 4:00 | 4:15 | 4:30 | 4:45 |
| Dawn | 6:00 | 6:30 | 7:00 | 7:30 |
| Groups in a wave | 3 to 4 | 3 to 5 | 4 to 5 | 4 to 6 |
| New | | Lantern bearer | + Stone-breaker | + Halcyon's Gaze |

All numbers are *first guesses*. The parent's table gave 6, 7 and 8 slots; it was written before The Sapling went from 4 slots to 7, so the counts move up.
Slots stop at 9 so that keys 1 to 9 stay enough **(my call)**. No legal set of stones may lengthen every road at once; the layout check enforces it.

Everything else stays as The Sapling plays today: Plan and Fight, the Lantern stone, two Believer Gates, replacements four at a time, both ways of losing,
the notices at 25, 50 and 75%, the awakening scene.

## 3. The new rules

### 3.1 Lantern bearer (from The Young Tree)
- One soldier in a wave carries a tall lantern with a visible circle of light, radius 4.
- A marcher who is frightened, lured or asleep inside the light comes back to his senses after 2 s, where it would have lasted its full time. The bearer frees himself in 3 s.
- The bearer is as easy to kill as any soldier, and the light dies with him. Holding him, or moving a marcher out of the light, works in full.
- So fear, lure and sleep still work inside the light, but shorter **(my call)**. A full immunity would leave Veil and Dominion with nothing.

### 3.2 Stone-breaker (from The Elder Tree)
- One soldier in a wave carries a hammer. He takes the road as if every gate were down, stops at the first raised gate on it and hammers for 10 s.
- The gate shows `BREAKS IN n`. Stopping him, even for a moment, starts the count again.
- A broken gate stays down for the rest of that wave, and its stone is back in the next Plan. The drawn roads change at once.
- The Plan marks which gate each breaker will reach first, so the player can choose it.

### 3.3 Halcyon's Gaze (The Ancient Tree)
- A meter from 0 to 100. A marcher's death seen by another marcher adds 8. A death nobody saw adds nothing.
- Full, Halcyon looks into the Cube: his light falls on the tree and it stops growing for 12 s, then the meter is empty again. The HUD counts both.
- It never loses the rite by itself **(user)**. On a town night a full Gaze is a loss; here that would punish Ruin and Death for using their own powers.

## 4. Powers

- A god brings what it has learned: Tiers 1 and 2 at level 20, up to Tier 3 at level 30, up to Tier 4 at level 40.
- Every one of those powers is checked in the maze, as Tier 1's were. A power that misbehaves gets a Cube rule of the parent's §7.3 kind, never a new ability.
- Known fault to fix first (ruling M1): a road sealed for more than 8 s breaks a party. No Tier 1 god can seal a road; higher ones can. A marcher behind a
  temporary seal will wait for it instead of leaving.

## 5. Rewards

As today: the tier, +2 ability points, a raised level cap and one stolen gift. The gifts are the approved ones (god progression spec §11.4), built now
because a rite needs its gift. Each works on every later night of that god.

| Rite | Gift | Effect |
|---|---|---|
| The Young Tree | Walls that Hold | Buildings take 20% more damage |
| The Elder Tree | Plagues Stay Away | Sickness, curses and madness spread 25% faster |
| The Ancient Tree | Halcyon's Voice | Guards and clergy panic 20% sooner |

**What a Tier 3 god finds afterwards:** Endless Night still deals only Tier 1 and 2 missions (`TierBook.ENDLESS_TOP`, the user's decision of
2026-12-11). Such a god gets Tier 3 powers against Tier 2 towns until those missions are reworked. This work does not change that.

## 6. Look and sound

- The tree paintings of every stage exist already. Walls, floor and gates are reused.
- Each chamber has its own sky and light **(my call)**: Young Tree deep blue, Elder Tree violet, Ancient Tree the gold just before dawn.
- The bearer's lantern, the breaker's hammer and the Gaze's light are drawn in code on today's people. Sounds come from the library already in the game.

## 7. Approaches

- **A. One system, three rows of numbers and three switchable rules (picked, my call).** `CubeChamber` was built for it. The maze code assumes two
  entrances and must first learn any number, with The Sapling's layout proven unchanged.
- B. Only bigger numbers. Cheapest, but it breaks the GDD's rule and the first review showed it does not make the rite harder.
- C. Hand-drawn mazes with their own scripts. The most character, at about three times the layout work, and each later change must be made three times.

## 8. Proof

- The Sapling: same layout signature, and its 21 reference rows unchanged.
- Each new rite: six god types, each winning at least 2 of 3 scripted nights with its own powers; doing nothing loses; idle at most 45 s.
  Exception, decided by the user on 2026-12-28: Dominion in The Elder Tree stands at 1 of 3, because soldiers hold the court until the wave's last inquisitor is dead.
- Frame rate in the largest chamber with its largest wave no worse than Aldermere on the same machine, measured in one worktree.
- FLOW covers a level-20 god: Awaken, the rite, the result, Tier 3.
- The user plays all three (one launcher each) before anything lands.

## 9. Left to the builder

Layout seeds, schedules, the exact numbers marked as first guesses, HUD placement, and the order of work: the three chambers share the
entrance change, then each adds its rule.
