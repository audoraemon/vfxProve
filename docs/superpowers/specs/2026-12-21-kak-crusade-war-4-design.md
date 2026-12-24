# Crusade War 4 (round 1 of 3): The Great Host - design

Date: 2026-12-21. Branch: feat/crusade-war-4 (from feat/staging e220460e). Follows Crusade War 3 (26e415a4) and `--all-powers` (e220460e).

## 1. Why

The user's play-test review of 2026-12-21, in their words:

- "troops reacting to some ability or try clearing the blocked path/ find other way. I try using Light of Solaris and make a hole at cross water and they just jumping into it so it's too easy they should find other way round."
- "some asset have no animation or low animation quality like a catapult, ram can we improve that?"
- "Can we remove Buy obstacle with faith menu and let the troops build with their own proper strategy? I think it's not a god duty to do that."
- "I want it to be more like a war. Can we add more enemies troops like a thousand? Is it possible to keep the performance?"

Success for the user: the battle looks and plays like a war between two armies, the god's powers stay the deciding force but no
single power wins it by itself, nothing on the field looks frozen or slides, and the game stays as smooth as it is today.

The work is split into three rounds (user's choice, 2026-12-21). This document is round 1. Round 2: reactions to powers, dodging
telegraphed powers, repairs and rescue of the wounded. Round 3: field conditions (rain, fog, mud, wind) and the aftermath scene.
Two fronts is not planned.

## 2. Goals

- **A. The Great Host.** Halcyon fields about 600 to 1000 soldiers, our militia up to about 250, at today's frame rate.
- **B. Hazards are seen.** Both armies stop at a pit, a crack or burning ground, go round it when they can, and bridge it when
  it blocks the only way. Light of Solaris on the ford buys time; it no longer swallows the host.
- **C. Engines alive.** The ram, the catapult and the siege tower move every part that should move, and their crews work them.
- **D. The captains' works.** No Deploy panel and no Faith shop. Our captains choose where the host stands and which works to
  build, from what Halcyon brings, and the troops build them in view.

## 3. Non-goals and anti-goals

Non-goals: round 2 and 3 items; two fronts; new god powers; retuning any god power's own numbers; new Halcyon unit types.

Anti-goals (a failure even if it works):
- The frame rate drops below today's on the bench rows (section 9).
- A crowd the god cannot hit: every soldier on screen can be killed, knocked, pulled, frozen, lifted or burned by every power
  that would do it to a fighter.
- A grind: killing the host one man at a time. The host breaks by morale long before it is all dead.
- A new win button replacing the old one (one power on one spot ends the battle).
- Hidden rules or luck: every choice the captains or Halcyon make is shown on the field or in a banner; no RNG in the war sim.
- Soldiers that slide, pop or teleport (rank to fighter hand-over must be seamless).

## 4. Approaches (chosen with the user, 2026-12-21)

Measured first (throwaway build, headless, game logic only, no drawing; Halcyon count forced):

| Figures | avg fps | slowest 1% |
|---|---|---|
| 192 (today) | 144 | 60 |
| 642 | 67 | 17 |
| 1042 | 23 | 7 |

The cost is in the per-figure brain (Person, 4,341 lines) and the squads' foe search (`war_squads` 0.9 ms at 192, 24 ms at 1042).

- **Fighters + ranks (chosen).** About 200 full fighters (today's Person-based war figures) stand where the fighting is. The rest
  are rank soldiers: light, data-only figures held in their block's formation slots, drawn in batches, with no pathfinding and
  no foe search. When a fighter in a block falls, the next rank soldier steps up and becomes a fighter. Every power reaches rank
  soldiers. Keeps today's frame rate; keeps the rounds 1-3 combat code as it is.
- Make every soldier cheaper (rejected): optimise Person and the foe search for all 1000. Estimated to top out around 500-600
  before stutter; reworks the fragile combat code of rounds 1-3.
- Rewrite the battle as plain data (rejected): scales best, but rebuilds all of rounds 1-3 (136 checked battle rows); weeks.

## 5. A. The Great Host

### 5.1 Sizes (user decisions)

- Halcyon grows with its level at the town (user: "Grow with level"): about 600 at level 1 in Aldermere, rising each level to
  about 1000 at level 7, then staying at 1000. *My call:* C = min(600 + 67 x (level - 1), 1000); the Capital adds 200 (still at
  most 1000). Unit shares stay as today's (pikes, crossbows, knights, flagellants, priests, bearers, crews).
- Our militia grows to a war-sized army (user: "Grow to ~250", then "Levy most believers"): host = round(0.6 x believers),
  at least 8, at most 250. Believers are capped by the town's people, so Aldermere (220) fields about 120-130 and the Capital
  (427) about 230-250. The old 1-per-5 rule, ODDS and the FIGURES_CAP coupling between the two hosts go; the fighter budget
  (5.2) replaces the cap. Shares stay (spears, archers on the wall, veterans; the veteran cap stays a third of the host, the
  named stay at Conquest.NAMED_MAX).
- Town losses stay as today's in believers (user's choice): a won battle costs 1 believer per 5 fallen militia (rounded up),
  not 1 per fallen (Conquest.FALLEN_COST and every line that shows it).
- Halcyon's size follows its level alone; the odds are an outcome, not a rule (about 4.6 to 1 at Aldermere level 1, about 4 to 1
  at the Capital level 7). *My call.*

### 5.2 Fighters and ranks

- A *fighter* is today's war figure (a Person in a WarSquad). A *rank soldier* is a row in a per-block data store: unit, slot,
  health, facing, walk phase, state (in rank, stepping up, dead, fleeing). It has no node of its own.
- Fighter budget: at most 220 fighters on the field at once, both sides together (today's peak is about 200). The budget is
  shared out by where the fighting is: front ranks, anyone within reach of a foe, crews, the named, the Champion, priests,
  bearers, knights, riders and the Prophet are always fighters. *My call on the split; the builder tunes it.*
- Ranks fill the back of a block. A block marches, wheels, halts and charges as one; rank soldiers walk their slots with the
  same walk animation and the same art as fighters, so a viewer cannot tell which is which.
- **Stepping up:** a fighter dies or leaves; the first rank soldier behind that file becomes a fighter in place (same spot,
  same frame of the walk). No pop, no slide.
- **Powers reach the ranks:** any power that queries the field (EnemyField `in_radius`, `in_rect`, `in_rects`, `in_lane`,
  `in_cone`, `kill`, `freeze_radius`, `knock_from`, `pull`, `pull_near`, `pull_cone`) finds rank soldiers in its area. The
  builder chooses how: wake them into fighters on the spot (beyond the budget, for as long as the effect holds them) or give the
  rank store its own death, knock and burn. Either way the god sees the same thing as on a fighter.
- **Ranks do not fight** until they step up, and they are not hit by soldiers' blows (only the front fights, as in a real line).
  Crossbow bolts and arrows that land in a block hit whoever is there, rank or fighter.
- **Our ranks:** our spear line gets rank soldiers behind the front too. The wall walk holds more archers (up to the spare
  space of the wall); archers beyond the wall's room stand as a reserve behind the gate and step up to the wall when one falls.

### 5.3 The field and the waves

- Halcyon's first wave forms in the camp as today. Later waves and reserves march in along the road from beyond the west
  edge of the map, in columns with dust, so the camp is not a packed square of 1000.
- A 4-wide ford with 1000 men behind it is a real bottleneck; that is wanted. *My call:* blocks cross the ford in column and
  form again on the east bank, as CW2 already does; the builder checks the crossing time keeps a battle near today's length.
- The view must stay readable: banners, block outlines and the HUD's counts read the whole host (fighters + ranks).

### 5.4 Morale and the end

- Halcyon still breaks by morale (WarMorale), and the god's blows (Champion felled, priests, bearers, engines wrecked) stay the
  big levers. Deaths count by share of the host, so a 1000-man host is not a grind: *my call*, the builder tunes THEIRS_BREAK and
  the god-kill rules so the median battle length stays within 20% of today's (about 184 s base median) and every god's routes win.
- "Doing nothing loses" stays true at every level.

## 6. B. Hazards are seen

- A *lasting ground hazard* is any power's ground that kills or hurts whoever steps in and stays for a while: the Solaris pit,
  the Earthshatter crack and the set-2 ground fire today, and any future one (it registers itself).
- On the war field only. *My call:* town missions keep today's behaviour (citizens and town soldiers still do not know to
  avoid a pit), so their gates, references and Solaris routes do not change.
- Both armies know a hazard the moment it opens. Nobody walks into one on purpose. The walk grid marks it blocked while it lasts
  (pit, crack) or as dear-to-cross (fire: they wait for it to burn out or go round).
- Anyone standing on it when it opens still falls. Anyone a power knocks, pulls or throws into it still falls. *My call:* no
  random slips at the lip (no luck).
- Blocks halt at the lip, then take another way if one exists (open ground round the pit).
- **The bridge.** When a hazard closes the only way (the ford, a gate approach), Halcyon's crew carries timber from the camp
  and lays a plank bridge over it. A countdown tag shows over the work (*my call:* 12 s once the timber arrives; the builder
  tunes). The bridge can be broken by the god: any damaging power on it wrecks it, fire burns it, and killing the crew stops the
  work. Engines wait at the lip until the bridge stands. Our side bridges too, if it ever needs to.
- Engines (ram, tower, catapult) obey hazards: they hold at the lip as they hold at a barricade today.
- Gate: the Solaris routes that relied on the pit swallowing the host are re-proven with the new rules; Solaris must still have
  its routes, through time bought and kills at the lip, not through one cast.

## 7. C. Engines alive

The motion is driven in code from parts, so it is smooth at any speed and costs no animation frames. *My call*, the user
prefers saving PixelLab generations:

- **Ram:** wheels turn with the distance rolled; the log hangs on ropes, swings back (wind-up) and strikes the gate with a jolt
  and dust; the crew push from the sides, and two haul the swing rope.
- **Catapult:** wheels turn as it rolls (no more sliding still frame); chocks go in when it sets up; the arm is winched down over
  the reload time with a ratchet; the crew load a stone; release, the arm slams the crossbar and the frame hops.
- **Siege tower:** wheels turn, the tower sways a little as it rolls, the crew push from behind; when it docks the ramp drops
  (about 0.6 s) with a thud and the load pours over it.
- Wrecked sheets stay as they are (they are good).
- **Art:** parts are cut from today's sprites (body, wheels, log, arm, ramp); missing pieces are painted with Codex first and
  PixelLab single images as the fallback. The crews' push, haul and load moves use PixelLab character animation, capped at 150
  generations for the round (1,654 left, reset 2027-01-02). Art-directed: a written bar, every sheet reviewed, weak clips re-rolled.

## 8. D. The captains' works

User decision: "Troops pick everything". No Deploy panel, no Faith price.

- At the start, our captains read what Halcyon brings (its commander, its tools, its riders, its size) and choose:
  1. **Where the host stands:** the gate, the ford or the hill (today's three positions and their bonuses).
  2. **Which works to build and where:** stakes against riders and knights, a barricade against engines, oil where the host must
     pass. The number of works grows with our host's size (a bigger town builds more).
- The choice is a fixed table from what is seen, never random. *My call on the table; the builder writes and tunes it so each
  commander meets a fitting answer.* Example lines: engines coming, so the host holds the gate and bars it; riders coming, so
  the host takes the hill and stakes its slope; a Zealot's rush, so the host holds the ford and oils the crossing.
- The choice is told on the field: a banner at the start ("THE CAPTAINS HOLD THE FORD - STAKES FOR THE RIDERS"), and the
  same line on the Prepare and Results screens where the old deploy line was.
- The troops build in view during the opening 20 s (today's deploy time): men carry stakes and timber, works appear stage by
  stage, a countdown tag shows the time left. Works not finished when Halcyon arrives stay half-built (and weaker).
- Oil is lit by our wall archers' fire arrows when Halcyon's host is on it, and still by a god's cast. The god never pays Faith
  for works.
- What goes: the Deploy panel (crusade_deploy.gd), the works' Faith prices and every Faith plumbing for them (slot works,
  refused works, WORKS_MOST, report price), the scripted policies' deploy choices, and the deploy-based gate sets. Old saves
  with works data load without error.

## 9. Constraints

- **Frame rate:** the bench rows (Aldermere level 1, crusade level 1 DAY and NIGHT, Capital level 7 with works; `--bench-after=185`,
  windowed 1280x720, three runs, median, quiet plugged-in machine) stay within 10% of the CW3 numbers on average frame and
  slowest 1%. Draw calls may rise by at most 40 (one batch per block). Headless war logic at the biggest muster stays under
  today's 192-figure cost plus 3 ms.
- Determinism: no RNG in the war sim; the same muster gives the same battle (refs, digest).
- The full gate (`crusade_gate.sh --judge --set=all --bar=3`) stays green: every god's routes win at bar 3, doing nothing loses
  at every level. Crusade refs are re-recorded (every row changes).
- Heavy runs through heavy.sh with a seat; landing through stage.sh on feat/staging; promote.sh moves Develop-Main.
- Scripted and windowed runs use user://test_* saves only.
- No march drum and no march loop sound. Sonniss sounds never enter the public repo.
- Every test request gets a "Play - <what>.bat" in Desktop\KAK Test Builds.

## 10. Left to the builder

The rank store's data layout and how it draws (one canvas item per block, a MultiMesh, or another batch); how powers reach the
ranks (wake or rank-own effects); the fighter budget's exact split; the captains' table; the bridge's numbers; the morale and
pace tuning that keeps the battle length; part cutting and rigging for the engines; the order of tasks.

## 11. Acceptance

1. Capital level 7 shows about 1000 Halcyon and about 230-250 of ours, Aldermere level 1 about 600 against about 120-130, and the
   bench rows meet section 9.
2. A Solaris pit on the ford: the host halts at the lip, the crew bridges it with a countdown, the god can break the bridge;
   nobody walks in on purpose. Same for the Earthshatter crack; ground fire is waited out or gone round.
3. The ram's wheels and log, the catapult's wheels, winch, load and throw, and the tower's wheels and ramp all move; crews work.
4. No Deploy panel, no Faith for works; the captains' choice is shown on a banner and on Prepare/Results; works are built in view.
5. Every power that hits a fighter hits a rank soldier the same way; stepping up shows no pop or slide.
6. Gate green at bar 3, doing nothing loses, suite green (known flakes aside), refs re-recorded.
