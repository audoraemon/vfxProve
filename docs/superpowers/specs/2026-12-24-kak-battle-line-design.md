# Crusade War 4, round 2: The Battle Line - design

Date: 2026-12-24. Branch: feat/crusade-battle-line (from feat/staging d48efe34). Follows round 1, the Great Host (b57368b2).
Status: approved by the user, 2026-12-24.

Marks: **(user)** = the user decided it. **(my call)** = the designer's proposal, open to correction. **tune** = a first number that
the balance check, the bench or the play test may move.

## 1. Why

The user's play test of the Great Host, 2026-12-24, in their words:

- "Why don't they engage to battle? I'm confuse why our troops stand stood."
- "Our troops should be standing in front of gate and facing enemy at top left to defend the town and engage when enemy's coming."
- "Can you try to research war battle using Total War Warhammer as a reference?"

What was counted (the Capital, level 7, seed 1, no god acting, from 100 s to the end):

| Our place | Our foot soldiers alive | Of ours fighting | Halcyon on the field | Of theirs fighting | Checks with nobody of ours fighting |
|---|---|---|---|---|---|
| Hill (the user's picture) | 123 | 15 | 802 | 17 | 0 of 14 |
| Gate | 129 | 9 | 826 | 8 | 7 of 14 |
| Ford | 102 | 17 | 863 | 17 | 0 of 14 |

Three causes:

1. **The fighting rule.** Since Crusade War 3 only the front row fights, a man may go 0.5 from his place and nobody chases
   (CW3-3, CW3-4). The user chose it for armies of 50 against 150. With 1000 men it looks dead.
2. **The place.** The captains take the hill whenever Halcyon brings riders. There the army faces the bottom left, the enemy
   comes from the left, and the gate is open behind nobody.
3. **The shape.** Our army is one deep block, about as deep as it is wide, so few men can ever touch an enemy.

Success for the user: one look at the battle says "that army defends that gate", and when the enemy arrives, our troops go and
fight him.

## 2. What was taken from Total War

From player guides and a search summary of the official Total War Academy (its own pages could not be opened):

- A defending army is a wide line of infantry whose units touch, with archers behind it and a mobile reserve at the back or the sides.
- The line holds the enemy in place; other troops hit his side or rear, and that decides the fight.
- "Guard mode" keeps a unit from running after a beaten enemy.

No source said how many rows of a unit fight, or what a unit with no enemy in front does. Sections 5 and 6 answer those as the
designer's own calls.

## 3. Goals

- **A. One place.** Our army always stands before the gate and faces the enemy's camp (the top left of the screen).
- **B. A battle line.** Three companies side by side, the Prophet and a reserve behind them, the archers on the wall.
- **C. Step out and fight (user).** When the enemy comes close the line walks a few steps to meet him, the companies with nobody
  in front turn in on his side, the reserve fills holes, and afterwards everyone goes back to the gate.
- **D. Both sides fight.** Halcyon's men follow the same fighting rule.

## 4. Non-goals and anti-goals

Non-goals: orders from the player (the god is no general); new units, new art or new animations; a change to any god power; dodging,
repairs and rescue (now round 3); weather and the aftermath scene (now round 4).

Anti-goals (a failure even if the rest works):

- **A brawl.** The companies must stay readable as companies. The user rejected the free-for-all, on 2026-12-18 and again today.
- **An open gate.** Our army is never drawn away from the gate it defends.
- **A battle that plays itself.** With no god acting, our side must still lose.
- **Idle men beside a fight.** A company may wait only when no enemy is near enough to reach.
- **A slower game** than the version landed today (section 9).

## 5. Approaches

Shown to the user on 2026-12-24 as three pictures.

- **Step out and fight (chosen, user).** The line meets the enemy a few steps out, turns in on his sides, uses a reserve and goes
  back. Closest to Total War. The most work: movement rules for whole companies, and all six god types balanced again.
- **Stand and hold (not chosen).** The line never leaves its place; more rows fight. Less work and safer for the gate, but calm to watch,
  and a company with nobody in front of it still stands idle.
- **Charge out (not chosen).** The whole army runs at the enemy. The wildest look, but no formation survives and the gate stands open.

## 6. A and B: the place and the line

```
        Halcyon comes from the top left
              v v v v v v v v
   [ LEFT ][ CENTRE + veterans ][ RIGHT ]      the line, about 7 before the wall
         [ reserve ]  P  [ reserve ]           P = the Prophet
 ===archers=======[ GATE ]=======archers===    the wall
```

- **One place (user).** The hill and the ford positions go, with their advantages (uphill, crest and wading bonuses) and their rows
  in the captains' table. The hill and the ford stay on the map as ground.
- **Distance (tune).** The line's home is about 7 units before the wall (4 today), which leaves room behind it for the reserve. The wall
  archers must still reach the enemy when the line has stepped out, so they shoot about 2 farther than today (12 instead of 10).
- **Three companies (my call).** The spears are shared into left, centre and right, each with its banner. The veterans are the front of
  the centre. The companies touch: no gap wider than one man.
- **Wide, not deep (tune).** Every company stands 3 rows deep. The line is as wide as the men allow.
- **The reserve (my call).** The brawlers, who stand behind the two ends today, become the reserve: two halves behind the line, left and right
  of the Prophet.
- **The captains still choose the works** (stakes, oil, barricade) from what Halcyon brings, with the same number of works as today. Their
  banner names the works and always the gate.
- **The works stand out in front (my call).** Stakes, oil and barricade move out beyond the farthest place our line steps to, so the enemy meets the
  works first and the line second, and our own fire never burns where our men fight. The oil pot at the tower's dock stays where it is.

## 7. C: how our army fights

Each company is always in one of five states. All distances are **tune**.

| State | When | What is seen |
|---|---|---|
| **Stand** | No enemy body within 7 | At home, in rows, facing the enemy |
| **Meet** | An enemy body comes within 7 of the line | The whole line steps out together, at a walk, at most 3 from home, until it touches the enemy |
| **Fight** | Touching an enemy | The front two rows fight; men behind step into holes; a man may go 1.5 from his place |
| **Turn in** | No enemy within 5 for 3 s while the company beside it fights | The company wheels round its inner end and attacks the enemy's side, at most 7 from home |
| **Back** | No enemy within 7 for 3 s | The company walks home and forms its rows again |

- **The line goes as one.** All three companies step out together, so no hole opens between them. Only then may an outer company turn in.
- **The centre never turns in.** It stays between the enemy and the gate.
- **A company does not turn its back.** It turns in only when no other enemy body could reach its own side before it is done.
- **The reserve goes, in this order, to:** a company that broke; an enemy body at an end of the line or behind it (riders, knights, crossbows, a
  body going round); the company that has lost the most men. It goes back when that is over. One half always stays unless both ends need help.
- **Nobody runs after a beaten enemy.** A routed body is let go.
- **Broken men** run to the gate as today, with today's banner ("THE LINE BREAKS ON THE LEFT").
- **Dangerous ground.** No company steps onto a pit, a crack or burning ground. It stops at the edge, or stays home.
- **The engines stay the god's work.** Our men fight an engine's guards, never the engine.
- **A lane for the engines (my call).** Today the ram rolls straight through standing men. With the line farther out that would be in full
  view, so the company in an engine's way opens a lane as wide as the engine and its crew, and closes it again behind them. Only the engine
  and its crew get through; its guards and the Champion are stopped at the line and fight there.
- **The Prophet** stays behind the centre and steps out with it, never into the front rows.

## 8. D: how Halcyon fights

- **The same fighting rule:** the front two rows fight, holes are filled from behind, a man may go 1.5 from his place.
- **No standing beside a fight.** A body that arrives and finds the front taken goes round the nearer end of our line. This now also happens at
  the gate, which replaces the user's choice of 2026-12-24 ("no wrap at the gate"). That choice had a reason: when it was tried, the bodies going round
  were cut down under the wall, and Halcyon broke with no god acting. Section 9 says what gives if that comes back. At most one body goes round each
  end at a time, as today.
- **Through the ends, not through the line.** Halcyon's foot reaches our rear only round an end. Three smaller groups keep their places from Crusade War 2
  and 3, and the reserve answers them: the crossbows' two stands beside the gate (user, CW3-22), the riders' lane, and the knights' flank.
- **The Champion** goes with the ram as today. When it is wrecked he attacks our centre, no longer the open ground before the gate.
- **Who has no room waits as an army:** behind the fighting body, in rows, and moves up as soon as there is room.
- **Halcyon's numbers do not change (user, CW2-18):** army sizes, waves, health, blows and commanders stay as they are.

## 9. Constraints

- **Frame rate.** Measured before and after in one and the same folder, in turn, on a quiet laptop: the Capital level 7 bench is at most 10 %
  slower than the version landed today (84 fps on 2026-12-24), and its slowest 1 % is no worse than 10 % below it. If the fight cannot be made this
  lively within that limit, the user decides.
- **Fighters and ranks stay.** About 50 of ours and 150 of Halcyon's are full fighters at the start. A man who comes to blows wakes into a full
  fighter; men with nobody near go back to rest, so the total stays about as today.
- **If our side wins with no god acting,** these give, in this order (my call): the **tune** distances and times; how hard our militia strikes; how much our
  army bears before it breaks; the wrap at the gate, which goes away again. Halcyon's own numbers change only if the user agrees.
- **No luck:** every move follows from what stands where. The same battle played twice is the same.
- **Nothing hidden:** the step out, a turn in and the reserve's move are seen on the field; the first of each raises a banner.
- **The night's length** stays in today's range (the balance check's 147-221 s).
- **Only the crusade changes.** No other mission may play differently.

## 10. Left to the builder

The way the states are built on today's squads and blocks; the exact banner words; how the old hill and ford tests are replaced; which of the
**tune** numbers move, and by how much; the scripted players' changes for the balance check.

## 11. Acceptance

1. **The count**, with a tool that is kept: at the Capital level 7 and at Aldermere level 1, three seeds each, no god acting, over
   the seconds in which an enemy body is within 7 of our line: on average at least **a third** of our living foot soldiers fight (from 100 s on it was 12 % on
   the hill and 7 % at the gate), and nobody of ours fighting never lasts longer than **10 s**. Foot soldiers are the companies and the reserve, not
   the archers and the Prophet.
2. **The gate is defended:** in the same runs no company is ever more than 7 from home, and none of Halcyon's line, hold or vanguard bodies passes through our
   line while the centre stands; they come round its ends only.
3. **Balance:** each of the six god types wins 3 of 3 in every set of the crusade's balance check (level 1, levels 2-7, the commanders, the Capital, the
   pit on the ford); with no god acting every run is lost.
4. **Frame rate** as in section 9.
5. **Pictures**, day and night, at Aldermere level 1 and the Capital level 7, of: the army at home with the gate behind it, the step out, the fight,
   a turn in, the reserve filling a hole, and the return. The designer looks at each one against section 1 before the user does.
6. **The user's play test** with a launcher.
