# Crusade War: the climax and the ending

Design, 2026-12-28. The user played the new marching ("That's better") and asked what would improve the quality of battle. Of four
suggestions they chose "Climax and ending" first, and for the climax "When spirit is low".

## Why

The battle has a build-up and no peak. Measured on 219 won battles of the gate, and on 14 battles watched second by second:

- Halcyon's spirit is locked at 1 % until the third wave (the knights, the Champion, his guard and priest) sets out at 168 s, and
  breaks at once after that. 178 of 219 wins fall within 12 s of 168 s; the Champion still lives in 159 of them.
- In none of the 14 battles did a knight or the Champion come within 3 units of our line. When the battle ended they were 41 to 59
  (knights) and 48 to 67 (Champion) units away.
- **The knights have never charged, in any version.** `CrusadeDirector._ride_knights` writes `"live": false` since 3a555b3b7
  (2026-12-14) and nothing turns it on, so `_follow_routes` skips the route: they walk to the first waypoint at the stream's west bank
  and stand there. They also walk (order MARCH) where ruling CW3-1 says that mounted men gallop. The Champion walks too, at 0.3 units
  a second along his road. Trial: with the route followed at a gallop, the Capital's 70 knights touch our line 35 s after they set out.
- After the win nobody runs. The director stops stepping (`step()` returns unless the phase is BATTLE), and the ending is 5.5 real
  seconds at 0.3 speed, which is 1.65 s of battle. In the pictures 660 men stand in their rows under "THE CRUSADE IS BROKEN", and banners
  queued before the win still cover it.

## Goals

1. Every battle builds to a last fight: the knights and the Champion ride in, strike our line, and the battle is decided while they fight.
2. Good play brings that fight sooner. The player never waits long at a locked bar.
3. A win looks like a win: Halcyon's host breaks and runs, our men cheer and give chase.

How we know (the gate's 258 battles, plus battles watched on screen):

| Measure | Now | Wanted |
|---|---|---|
| Won battles in which the knights strike before the win | 0 of 12 watched | at least 95 % |
| From the strike to the win | none | at least 12 s in 90 % of won battles |
| The spirit held at its lock without a break | 16 to 43 s | at most 20 s in 90 % of won battles |
| Time of a win | median 172 s | median 150 to 240 s, none under 130 s |
| Every god type wins, all twelve sets; no god loses | yes | yes, unchanged |
| Frame time, mean and slowest 1 %, on screen | | at most 10 % above today's, at the strike and in the rout |

## Not in this round

Halcyon's numbers (army sizes, health, blows, commanders, the share of dead that breaks them), our numbers, men's fear of powers, how blows
look and sound, the quiet first minute, the aftermath scene of round 4, and the endings of a lost battle. New art is not planned; see "Cheering".

What would make this a failure even if it works: a battle that is only longer; a bar that stands still while the player has nothing to do; a
charge that feels like a punishment for playing well.

## Approaches

**When the last wave comes** (the user chose A):

- **A. When the spirit is low.** It is called at 50 % spirit, at 2:48 at the latest. Good play brings the peak sooner. The battle's clock
  moves, so all balance is proven again.
- B. Same hour, but they really strike. Smallest change; a good player waits up to a minute at a locked 1 %.
- C. The Champion must fall. The clearest boss fight; hard for gods that are weak against one strong man, and the most balance work.

**How the rout is shown** (my call: the first):

- **The real men run.** The battle's own bodies get the order to rout and the director keeps stepping them. It matches the field as the
  player left it, and the running code exists (`Order.ROUT`, `_flee_rule`).
- A staged scene with stand-in figures. Full control, but the field would visibly jump at the best moment of the battle.

## The climax

**The call.** The first moment one of these holds:

- Halcyon's spirit is at or below **50 %**, and wave 2 set out at least **16 s** ago (so at 100 s at the earliest, 86 s against the Zealot);
- the clock reaches the hour of today's horn (160 s), so that they set out at **168 s** at the latest.

At the call the camp's horn sounds with its dust and today's banner "HORNS IN THE CAMP - THE KNIGHTS AND THE CHAMPION COME". They set out 3 s
later when the spirit called them, 8 s later (168 s) when the clock did.

**The ride.** Knights follow their drawn flank to the end and gallop all the way (CW3-1); at the last waypoint they charge what they charge
today (`charge_to`, the Hunter's hunt goal). The Champion rides at the knights' speed on his own road to his own goal (`_champion_goal`). His
guard and his priest follow on foot, at most at a run (`WarPace.ROUT_MULT` of their march), and take their places round him when they
arrive. The knights strike 30 to 45 s after the call.

The knights must stand in the camp by the earliest call. Today their walk in from the map's edge is planned for 168 s (`_plan_roads`), one body at a
time through the gateway. If the call finds them still on that road, they ride from where they are. No other body's hour may move.

**The lock.** One rule replaces "1 % until wave 3 is on the field" (CW-P21):

- From the start of the battle Halcyon's spirit cannot fall below **20 %**.
- **The strike** opens the lock: the first moment 3 or more knights fight, or stand within 2.5 units of one of ours. It also opens when
  the charge is over before it lands (two thirds of the knights are dead, fled or turned), and 50 s after they set out at the latest.
- The lock opens over **15 s**: the lowest the spirit can go falls evenly from 20 % to 0. So no single power ends the battle the moment
  the knights arrive, and the bar never stands still once they strike.

A god who destroys the knights on their way is rewarded: the lock opens without a blow on our line.

"The field is cleared" (no living Halcyon man after the third wave has come) stays a win of its own.

**What the player reads.**

- The spirit bar shows a small notch at 50 % until the call, and today's lock sign while the spirit cannot reach 0.
- The strip's row, before the call: "The knights and the Champion come - sooner at 50 % spirit", with the countdown to 168 s. After the call: "The
  knights strike", with the countdown by their road and speed.
- The banners at their setting out become two: "THE KNIGHTS CHARGE THE SOUTH FLANK", then the Champion's name with his ride in one
  ("SER CASSIAN, THE GILDED LANCE, RIDES"). Today there are three.
- The Info panel's card on the spirit bars, and the hints that name the hour, say the new rule.

## The ending of a won battle

It plays only in a real game, like today's slow motion. Scripted runs end as they do now, so no recorded battle changes because of it.

| Real time | What happens |
|---|---|
| 0 to 1.2 s | Slow motion as today. "THE CRUSADE IS BROKEN" shows at once: banners still waiting from before are dropped. Halcyon's standards fall. |
| 1.2 to 8 s | Normal speed. Halcyon's men turn and run for the west edge, the front first and the rest within 2 s, each at his own pace, not in ranks. Engines stand abandoned. |
| | Our men nearest the enemy chase up to 8 units and stop; the others cheer. The god's banner rises as it does today. |
| | The view moves from our line slowly after the fleeing host. The player's own hand on the camera wins, as today. |
| 8 s | The results. From 1.5 s on, any key or click goes there at once. |

- Nothing in the ending counts: no deaths, no spirit, no kills, no change in the report, which is fixed at the win.
- The Champion rides away with his guard if he still lives. A felled one lies where he fell.
- Priests, bearers and crews run too. Men who turned to our side cheer with us.
- The rout covers the men drawn as ranks as well as the fighters: a standing block behind a fleeing front would spoil it.

**Cheering.** No soldier has a cheering clip. First version: weapons raised with the first frame of the swing, a small hop at each man's own
time, and today's cheer effect and win sound. I look at it on film; if it reads badly, a real clip becomes a question for the user.

## Constraints

- Halcyon's numbers stay. If the balance fails, the numbers of this design may be tuned (50 %, 16 s, 20 %, 15 s, 50 s), and the scripted
  policies; anything else goes to the user first.
- Every battle changes, so all `crusade_` references are recorded anew after the gate of 258 battles passes.
- The knights' charge has never been seen in play: stakes, barricades, oil, pits, wall archers and our rear ranks have never met it. It must be
  filmed and looked at in both towns, on both flanks, before it counts as done.
- Frame rate is judged on screen, old and new in balanced order.
- The whole round is one worktree and one branch, `feat/crusade-climax`, landed through `feat/staging`.

## Left to the builder

File layout, names, how the call is told to `_stages()`, how the ranks run, the camera's path, the exact look of the notch.
