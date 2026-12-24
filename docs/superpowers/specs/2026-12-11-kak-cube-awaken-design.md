# The Cube: Awaken as a maze rite (design)

Date: 2026-12-11. Status: APPROVED by the user 2026-12-11 (builder check done).
Discord idea: "Rework on Awaken Mission" (#ideas, post 1580690244255354910).
Spike: branch `spike/cube-maze` 661e3197 (throwaway; findings in §11).
Concept art: `docs/superpowers/specs/assets/cube-maze/` (theme C chosen).

Marks: **(user)** = the user decided it in the brainstorm. **(my call)** = the designer's proposal, open to correction.
*first guess* = a number to tune in play tests.

## 1. Intent

Today a god at its level cap (10, 20, 30, 40) presses **Awaken** on the hub and plays a rite mission in the town
(god progression spec §11; only The First Taste is built). The user wants Awaken to stop feeling like one more town
mission: it should be **a mini-game of its own, played with the god's powers**, set **outside the existing town**, and
**reused at every higher Awaken** **(user)**.

The chosen game: a **maze tower-defence around a sacred tree** **(user)**. The player shapes the maze with stone gates,
believers chant to grow the tree, and Halcyon's Lantern sends inquisitors and soldiers through the maze to stop the
rite. The god protects the rite with its learned powers.

Success looks like: Awaken feels like a ceremony and a puzzle, different from every town night; every god type can win
it with its own powers; each higher Awaken is the same game with a bigger, harder chamber.

## 2. Lore **(user)**

- **The Cube** is an old relic that stores a great deal of **Might energy**. "Cube" is only its name: inside it is a
  pocket dimension, and its look can be anything. It is not a sci-fi structure.
- To awaken, a god **plants a sacred tree** inside the Cube and **nourishes it with Might energy** through the chant of
  its believers. When the tree has grown enough, the god **consumes the tree** and awakens to the next tier.
- Each higher Awaken needs the tree raised to a **higher stage** before it can be consumed.
- The god **sends believers into the Cube**. Halcyon, the Lantern, sends inquisitors and soldiers after them.

Tree stages by Awaken **(my call, names first guesses)**:

| God level | Awaken into | Tree stage to reach |
|---|---|---|
| 10 | Tier 2 | Sapling |
| 20 | Tier 3 | Young Tree |
| 30 | Tier 4 | Elder Tree |
| 40 | Tier 5 | Ancient Tree |
| 50 | Eclipse (optional ending) | World Tree |

A new seed is planted every time: consuming the tree uses it up, so every Awaken is a full run from a seed **(my call)**.

## 3. Goals, non-goals, anti-goals

Goals
- A closed, self-contained play space with its own art, played with the god's learned powers and the Might gauge.
- One system that every Awaken (10/20/30/40, and Eclipse at 50) reuses with its own chamber and numbers.
- Clear planning (gates) followed by clear action (powers), with every loss visible in advance.

Non-goals
- No change to how levels, caps, Awaken points, stolen gifts or the Lantern Notice work (§9 keeps them).
- No change to the town, town missions or the Might gauge's numbers.
- No new god powers. The Cube may give existing powers maze-aware behaviour (§7.3), never new abilities.

Anti-goals (would make it a failure even if it works)
- It plays like a town mission in a new skin.
- A god type that cannot win with its own powers.
- Luck: random spawns, random routes, random reinforcements.
- A loss the player could not see coming (hidden timers, unseen deaths that end the run).
- Waiting: long stretches with nothing to do.

## 4. The space: the Cube, Starlit Cloister theme

- **Closed area** **(user)**: the whole play space is enclosed. No open countryside, no border woods.
- **Theme: Starlit Cloister** **(user picked concept C)**: a pale carved-marble cloister floating in a sea of night clouds
  and stars. The maze's outer edge drops away into the cloud void, which is the boundary. Moonlit blue palette with gold
  inlay; the tree is the warmest light.
- **Readability fix (my call):** the concept's walls are low and busy. In the game, maze walls are taller and plainer
  along corridors, with carving and flowers only on wall tops, corners and the clearing, so marchers stay easy to read.
- **Size (user):** not smaller than Aldermere (Aldermere's map is 60×60 world units). Tier 1 chamber: 64×64 *first guess*.
- **All new area art (user):** floor, walls, gates, tree, ritual stones, Believer Gates, entrances and the cloud edge are
  drawn new for the Cube. People (believers, inquisitor, soldiers) reuse today's people sprites and animations, with
  new robes or tints where needed **(my call)**.
- **Lighting:** always night (moonlight), using today's night look, never day/night variety **(my call)**.

### Layout parts

| Part | What it is |
|---|---|
| Clearing | Centre. The sacred tree, a ring of **chant seats** around it (8 at Tier 1, *first guess*), and the **Lantern stone** where an inquisitor lights the counter-ritual. |
| Corridors | Maze lanes about 3.5 world units wide (spike value) between solid walls. Marchers can only walk corridors. |
| Entrances | Gaps in the outer edge where Halcyon's parties enter (2 at Tier 1). |
| Gate slots | Fixed places at junctions where a stone gate can be raised to close the lane (4 at Tier 1, *first guess*). |
| Believer Gates | Small arched doors **closer to the tree than any entrance** **(user)** where replacement believers step in. 2 at Tier 1; the player chooses which one is open **(my call, §6.4)**. |

Walls cannot be damaged or destroyed by any power **(my call)**: the maze must stay the maze.

## 5. How a rite plays

### 5.1 Phases

1. **Intro plate:** the rite's name, the tree stage needed, dawn time, and the rules in three lines.
2. **Plan** (the dawn clock is stopped) **(user chose player-shaped maze)**: the player raises or lowers stone gates and
   picks the open Believer Gate. The route each entrance's party will take is drawn on the floor. **Begin** (Enter or
   Space, or a button) starts the clock.
3. **Fight:** the dawn clock runs. Believers chant and the tree grows. Halcyon's parties enter on a fixed schedule and
   walk their routes. The god casts powers.
4. **Between parties:** after each party is ended (all its members dead or routed, §6.3), the game returns to **Plan**
   with the clock stopped **(my call)**. This keeps planning honest without making the player wait.
5. **While in Plan (my call):** the dawn clock, the tree's growth and the Might gauge are all frozen (no refill), and
   no power can be cast. Waiting in Plan gains nothing, so it never pays to wait there.
6. **End:** the tree reaches its stage (win) or dawn comes (loss).

The rite is played in **one sitting** **(user)**: there is no carry-over between nights.

### 5.2 Winning and losing **(user chose the dawn countdown)**

- **Dawn time:** 6:00 of fight time at Tier 1 (*first guess*). The Faith clock upgrade lengthens it as it lengthens
  today's rite (`extra_clock()`).
- **Win:** the tree's growth bar reaches 100% of the stage before dawn. The god **consumes the tree**: today's win plate
  and rise-of-light effect (spec §11.5), now drawn from the tree into the god.
- **Lose:** dawn comes first. That is the only way to lose (until the second review: §15). Dead believers and lit counter-rituals never end the rite on
  their own; they only slow the growth, so the player runs out of time.
- The HUD always shows: `DAWN m:ss`, the growth bar with the stage name and percent, gate stones, believers in reserve,
  and a warning when growth has stopped (`THE TREE IS NOT GROWING - <reason>`).
- A loss warning follows the design rules: when the remaining growth cannot be reached at the current rate before dawn,
  the HUD says so (`AT THIS PACE THE TREE WILL NOT RIPEN`) **(my call)**.

### 5.3 The growth rule

- Each **chanting believer** on a seat adds growth per second (*first guess*: at Tier 1, 8 believers chanting with no
  counter-ritual reach 100% in about 3:30 of fight time; dawn is 6:00 of fight time).
- While a **counter-ritual is lit** (§6.2), the tree **does not grow** at all **(user)**.
- Growth never goes down **(my call)**: Halcyon stops the rite, he does not undo it. Every loss of time is visible.

## 6. The two sides

### 6.1 Believers **(user)**

- The rite starts with the ring of chant seats full.
- Believers kneel and chant; a chanting believer does not move or fight.
- **Reserve (my call):** the god brings a fixed number of believers into the Cube (Tier 1: 8 on seats + 12 in reserve,
  *first guess*). The HUD shows the reserve. The number is fixed per tier, never tied to the slot's believer count, so the
  rite cannot be lost before it starts.
- **No cost to the slot (my call):** believers who die in the Cube are not taken from the save, and the rite pays no
  believers or Faith. Winning and losing pay exactly what §9 lists.
- When a seated believer dies, a replacement walks in from the **open Believer Gate** to the empty seat, one every few
  seconds (*first guess* 4 s), while the reserve lasts. A walking believer can be attacked.

### 6.2 Halcyon's parties **(user)**

Each party is **one Inquisitor escorted by soldiers**, entering from an entrance at a fixed time.

| Member | Does | Answer |
|---|---|---|
| **Inquisitor** | Walks the route to the **Lantern stone** in the clearing and lights a **counter-ritual**. While it burns, the tree stops growing. The inquisitor must stay beside it; if they leave or die, the counter-ritual goes out. | Fragile but guarded. Fear, lure, knock-back, kill. |
| **Soldiers** | Escort the inquisitor; at the clearing they **kill chanting believers**, **guard the tree** (stand on the ring), and send one or two to **block the open Believer Gate** (killing believers as they step in). | Tough: they do not panic and ignore lures (spike finding). Gates and damage powers handle them. |

- Party schedule **(my call)**: at Tier 1 there is **one party in the maze at a time**. Each Begin sends the next party in
  at once (it appears at its entrance within 3 s), so there is no quiet stretch. When it is ended the game returns to
  Plan. All times are counted on the dawn clock, which only runs in Fight. Tier 1 has 4 parties (*first guess*); if the
  4th party is ended before the tree ripens, the parties repeat from the first, so the fight never goes quiet.
  Later chambers may send overlapping parties; their specs say so.
- Party size at Tier 1: 1 inquisitor + 3 soldiers, growing to 1 + 5 in the last party.
- Parties never spawn at random places or times. Entrances, times and sizes are fixed per tier **(my call; no luck)**.

### 6.3 Ending a party

A party is ended when its inquisitor is dead or has fled out of an entrance **and** its soldiers are dead or have left.
Soldiers whose inquisitor is gone **retreat** to the nearest entrance **(my call)** so a party cannot linger and stall the
rite. Ended parties return the game to Plan (§5.1).

### 6.4 The Believer Gate risk

A soldier standing at the only Believer Gate would kill every replacement the moment they appear. To avoid that
death spiral, each chamber has **2 or more Believer Gates** and the player chooses which one is open in Plan; the open
gate can also be switched in Fight at a Might cost (*first guess* 10 Might) **(my call)**.

## 7. The player's tools

### 7.1 Gate stones **(user: separate from Might)**

- Each chamber has fixed gate slots. A raised gate closes its lane for marchers.
- The player has a fixed number of **gate stones** (Tier 1: 3, *first guess*): at most that many gates are up at once.
  In Plan the player can raise, lower and move them freely.
- Gates move **only in Plan** **(my call)**: plan, then act. This avoids trapping exploits mid-fight.
- The game refuses a gate that would leave the clearing unreachable from any entrance, with the banner
  `THE TREE MUST STAY REACHABLE` (the classic tower-defence rule; spike-proven with `WalkGrid.reaches`).
- The drawn route updates live as gates change.

### 7.2 Powers and Might

- The god's **learned abilities** and **Might gauge** work exactly as on a town night (same costs, same refill).
- The Prepare/loadout rules of an Awaken night stay as today.

### 7.3 Powers that need maze-aware behaviour (spike findings)

| Power | Problem in the maze | Cube rule **(my call)** |
|---|---|---|
| Voice of God (flee) | Sends people to a straight-line point and snaps it to open ground, ignoring walls; marchers can end up closer to the tree. | In the Cube, flee targets follow the walk grid away from the clearing (the nearest entrance along the route). |
| Thornwall | 3.0 long; cannot close a 3.5 corridor. | Make corridors and Thornwall agree so a Thornwall can close one lane for its duration. It is temporary, so it may close the last route (marchers wait at it). |
| Will-o'-Wisp (lure) | Marchers on an errand ignore lures. | Inquisitors answer lures; soldiers do not (they are the "tough" role). |
| Any power that breaks buildings | Would open the maze. | Cube walls are indestructible. |

Every learned power must be checked in the Cube; the builder lists any other misbehaviour and gives it a Cube rule of
the same kind, never a new ability.

### 7.4 Every god type has a route

Per the user's playstyle rule, each of the six god types (ruin, passage, veil, decree, death, dominion) must have **one
proven route** to win the Tier 1 chamber with the **Tier 1 abilities** a level-10 god of that type can have
(`GodTree.keys_for(type, 1)`) and good gates. The proof is a scripted policy per type
(as the mission gates do today).

## 8. Reuse across tiers

Each Awaken uses **its own chamber** (a deeper room of the Cube) and **its own row of numbers**; the system is shared.

| Awaken | Chamber grows | New on Halcyon's side (*first guesses*) |
|---|---|---|
| 10 → Tier 2 | 2 entrances, 4 gate slots, 3 stones, 2 Believer Gates | Inquisitor + soldiers |
| 20 → Tier 3 | 3 entrances, 6 slots, 4 stones | **Lantern bearers**: a light that frees nearby lured or feared marchers |
| 30 → Tier 4 | 3 entrances, 7 slots, 4 stones, larger map | **Stone-breakers**: soldiers who lower a raised gate after standing at it for some seconds |
| 40 → Tier 5 | 4 entrances, 8 slots, 5 stones | **Halcyon's Gaze** on the clearing: a seen death of a marcher adds to it |
| 50 → Eclipse | The deepest chamber | Halcyon himself (its own short spec later) |

Each later chamber gets its own short spec (layout, numbers, schedule) for the user's approval before it is built, as
the rites did. **This design builds the system and the Tier 1 chamber, and approving it approves the Tier 1 chamber's
counts and rules.** The Tier 1 layout itself is the builder's, starting from the spike's 64×64 maze; the user sees it in
the play test **(my call)**.

## 9. What stays from today's Awaken

- The hub's **Awaken** button, when it shows and when it is dimmed, and the level cap rule (spec §8, §9.3).
- Winning: +2 ability points, the level cap lifts, the **stolen gift** for that rite (spec §11.4) is taken.
- Losing: the Lantern Notice +25% (spec §10.1). The player can try again on a later night.
- `RiteBook` stays the list of rites by level; each row now points at a Cube chamber in place of a town mission.
- The DEV tab keeps a way to jump straight into each chamber.

What goes: the town rite missions (The First Taste and the unbuilt three) and the Chain of the Forgotten power
**(my call; the user asked for Awaken to stop being a mission)**.

## 10. Art

- **Two rounds (user chose A):** the Cube system lands first with simple stand-in art (plain marble floor, plain walls,
  a placeholder tree per stage) and is play-tested. The Codex art follows as **its own round**: the user approves the
  sheets before that round lands. Stand-in art must already meet the readability rule in §4.
- Pipeline: **Codex CLI image generation** paints the sheets **(user)**; the existing GPT-building conversion pipeline
  (skill `kak-gpt-buildings`) fits them to the game's pixel grid and cuts them out. Codex output has no true transparency
  and is not a true pixel grid, so every piece goes through that conversion.
- Pieces (Tier 1): marble floor tiles (plain, gold-inlay, clearing), wall pieces (straight, corner, T, cross, end) with
  carved tops, the cloud-void edge, the entrance arch, the gate slot (lowered and raised, and a rise/fall animation of a
  few frames), the Believer Gate (open and closed), the sacred tree (one sprite per stage: Sapling to World Tree, each with
  a growth glow), the Lantern stone (cold and lit), chant seats, small dressing (lanterns, flower urns, banners).
- Later tiers reuse the set and add a few pieces per chamber.

## 11. Spike findings (spike/cube-maze 661e3197)

- A Cube map built as a `CityDef` (`CubeCity`) with a `MissionDirector` works: the walk grid, crowd, HUD, pause and
  powers run unchanged.
- Gates: `WalkGrid.stamp()` raises and lowers them; `WalkGrid.reaches()` refuses the last seal; routes redraw live.
- Town systems switched off for the Cube: citizens and soldiers (0), wishes, districts (one stand-in district, because
  sweep duty indexes them), the Citadel (parked off-map). A divide-by-zero guard was needed for 0 people.
- Town soldiers as marchers break: they don't panic, ignore lures on duty and trigger town sweep logic. The real build
  needs Cube roles for inquisitor and soldiers that do not run town duties.
- Frame rate, whole map in view, vsync off: 0 marchers 331 fps, 20 = 235, 40 = 202, 80 = 219, 160 = 153. With vsync on,
  about 115 fps up to 80. Noisy machine. Parties of up to ~40 people at once are safe.
- 167 separate wall structures cost about 1000 draw calls in the whole-map view: the real walls must be drawn in batches
  (merged chunks or tiles), not one structure per wall.

## 12. Constraints

- Godot 4.7.2, Forward+. Frame rate in the Cube no worse than Aldermere's on the same machine (bench on a quiet machine).
- Mission design rules (memory `kak-mission-design-lessons`): no waiting (no timed wait over 60 s; idle at most 45 s),
  chain pacing, spread opposition, no luck, no hidden losses, countdown tags.
- Scripted and windowed tests use their own `user://test_*` files, never the player's save.
- Lands through the queue (`stage.sh` onto `feat/staging`), with the usual gates.

## 13. Left to the builder

- How the Cube is wired in (a `CityDef` plus a director, as the spike, is the expected route), and how town systems are
  switched off cleanly instead of with stand-ins.
- The Cube roles for inquisitor, soldiers and believers (new crowd roles or a director-owned set), as long as town
  duties do not touch them.
- Batched wall drawing.
- The exact HUD layout, within today's UI theme.
- All numbers marked *first guess*, tuned with the per-type proof policies.
- The scripted policies that prove each god type's route.

## 14. First review (2026-12-23), as built

The user played Tier 1 and asked for six things. These replace the numbers above where they differ.

- **Waves.** Each Begin sends a wave: three groups 14 s apart (the fourth wave four), each an inquisitor and 3 or 4 soldiers. The
  first wave comes from the west, the second from the east, the third and fourth from both sides; then the list repeats. The strip
  counts down to the next group; an empty maze calls it in at once. Soldiers fight on until the wave's last inquisitor is dead or
  gone; then the rest rout and the Plan is back within 8 s (a straggler left alive used to buy free growth). The Plan names the next
  wave and its side.
- **Gates.** Seven slots, keys 1 to 7: shortcuts 1, 2, 3, 5 and 6, the west road 4, the east road 7. Four gate stones. No set of four
  lengthens both roads, so the plan changes with the side the wave comes from. Gate stones still move only in the Plan.
- **Numbers.** A full ring ripens the tree in 240 s (was 210 s); 16 believers in reserve (was 12). Dawn stays at 6:00.
- **Notices.** 25%, 50% and 75% each have a banner, a wave of light over the court, a sound, and the whole ring rises.
- **Believers.** The chant goes round the ring: each rises, lifts their face to the tree, kneels and bows. They cower while the
  Lantern stone burns. Look only (`CubeChant`).
- **Awakening.** A won rite ends in a scene of about ten seconds (`CubeAwakening`): the tree comes apart into light, the god rises
  from it in their own colour with their emblem, and the new tier is named. A key or a click skips it. Look only.
- **Bug.** The court's feature wall was drawn under the wall behind it; it is now cut into strips that sort one by one.

## 15. Second review (2026-12-24)

- **Losing.** The rite is also lost the moment its believers cannot finish it: the reserve is spent and nobody is left ("NO BELIEVER IS
  LEFT"), or those left could not ripen the tree by dawn even chanting unbroken ("TOO FEW ARE LEFT TO CHANT"). This replaces §5.2's
  "dawn is the only way to lose". An empty reserve is announced once, before it is too late.
- **Lantern stone.** Its rule is unchanged. It has no label until an inquisitor walks into the court; then "STOPS THE TREE IN n" counts his
  walk and the 3 s of lighting, and red dashes run from the stone to the tree. While it burns it reads "THE TREE IS STOPPED".
- **Replacements (third review).** Up to 4 believers come out together, 10 s after a seat empties and every 10 s after that (was one every 4 s).
  They wait inside while a soldier who can strike stands within 4 units of the open gate, or while nobody chants and soldiers stand in the
  court; the wait counts, so they come out as soon as it is clear. The gate shows "4 COME IN n", "GATE HELD" or "WAITING - CLEAR THE COURT".
  Measured over four nights with the player idle for 110 s: 3 die on the walk (24 with the gate rule alone).
- **Too late.** With believers in reserve the rite is lost as soon as even a full ring could not ripen the tree by dawn ("DAWN IS TOO NEAR").
- **Court.** The statue wall on the court's north side is removed (the user's request).
