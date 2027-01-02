# The siege and the life round it (battle visuals, round 5 of 6)

2027-01-02. Looks only. Approved by the user the same day.

## Why

The user wants the battle to look realistic, and chose for this round: stones break pieces out of the wall, townspeople in the empty streets, Halcyon's camp
at work.

Today a catapult's stone that falls on the wall leaves no trace, and one that falls among the men leaves none either. Behind the wall lies a square with six
archers and nobody else. Halcyon's camp is five tents, three fires and bare ground.

## Goals

1. One sees on the wall how the siege goes: every stone that strikes it leaves its mark, and the marks stay.
2. The town that is defended has people in it, and they help.
3. The host comes from a camp where people work for it.
4. Nothing of it changes the battle.

## Not in this round

A breach in the wall that anyone can walk through; stones that hit houses; new sounds (the sound session hears of the new things); the battle's mood, the red
sky and the field after the battle (session "Visual Upgrade", feat/war-drama); rain, fog and seasons (round 6).

It would be a failure if a player took a townsman for a soldier, or a camp hand for an enemy he must kill; if the broken battlements made the archers hard to
see; or if anything new covered the men, the marks on the ground or a power's aim.

## Approaches

- **A. The people are pictures with a small timetable of their own, and the wall's pieces are changed for broken ones (chosen).** The people stand in the
  sorted world as the helpers with the stretcher do, in no list of the battle's. The broken wall comes from the same maker as the whole one. Tried in the real
  game for the draft pictures. No credits.
- B. Real citizens of the crowd. They would take places, be seen and be counted, and the battle would end differently. Dropped.
- C. Everything painted into the ground. Costs nothing, but nobody moves. Dropped for the people; used for what only lies there.

## What one sees

**The wall**
- A stone that falls on the walk knocks a piece out of the battlements: dust, blocks that fly and fall on both sides, rubble on the walk. The next one near
  the same place takes the parapet down to the walk, breaks the walk's inner edge and leaves cracks and a heap at the foot of the wall. The walk itself stays
  whole, because the archers stand on it.
- A stone that falls among the men leaves a hollow with the broken stone in it.
- Where the siege tower docks, its bridge crushes the battlements under it.
- Each blow of the ram shakes dust out of the gate's arch. The townspeople have stacked beams, barrels and a cart against the gate from inside; the heap
  shifts with the blows and is thrown aside when the gate breaks.

**The town** (about 35 people, by day and night)
- A line of people carries water from the well to the gate; others carry bundles of arrows and stones from a cart to the foot of the stairs, and some go up
  and lay them down behind the archers.
- A smith mends weapons, a labourer splits wood, an old man points the way, children look up at the wall.
- Beside the tent the wounded lie on blankets, and women and a monk look after them. The helpers of round 3 bring theirs through the small door.
- When a stone strikes the wall, whoever is near ducks, and runs a few steps. When the gate breaks, all run into the streets and the houses. At the win they
  come back to the gate and cheer.
- By night they carry lanterns, and a fire burns by the tent.

**Halcyon's camp** (about 30 people and ten horses, in its north and south corner, where nobody of the army ever walks)
- South: a kitchen with a cauldron over the fire, men who eat, a covered wagon being unloaded, horses on a line, a boy who brings them hay.
- North: a field smithy with anvil and sparks, a rack of shields and spears, an altar where a priest prays with a few men, a tent for the wounded.
- They wear work clothes and carry no weapon and no ring, so that nobody takes them for the enemy's soldiers.
- They run from a power that strikes near. Whoever stands inside it falls. That counts for nothing in the battle, neither for the spirit nor for Might.
- At the rout they drop what they hold and flee with the army. If Halcyon wins, they cheer.

## How it holds together

- `WarSiegeMarks`: which stretch of the wall wears which picture, told by the signals the catapult and the tower send already. The broken stretches are made
  by `tools/dev/landmarks/war_wall.py`.
- `WarFolk`: the people of both places: a list of jobs, each a loop of walking, working and waiting along a fixed way, with dice of its own. It reads
  the battle (stones, gate, win, rout, powers) and nothing reads it.
- One who is not on the screen is not drawn and only his clock goes on.
- New lights are for show (`shown = true`) and never in the list the squads ask.
- `--siege=old` shows today's wall, streets and camp until the play test has passed.

## Limits

- The frame time over the whole Capital battle, by day and by night, no higher than today. The user's limit for all rounds together is 10 %, and about 9 %
  by night is used; the rest is for the mood of the war and for round 6. So something drawn today is made cheaper first, at least as much as this round costs. Measured by
  switching within one battle.
- At most 15 MB more video memory.

## Proof

- A scripted battle gives the same fingerprint with the new pictures and the old; all crusade references and the 258 battles as before.
- Tests: a stone on the walk changes the stretch it fell on and no other; the second one near it makes it worse and no stretch gets better; no person of the
  round is in a list of the crowd's or the battle's; none stands where the army walks; after the gate breaks nobody is left in the square; `--siege=old` adds
  nothing.
- The archers on the wall stand out from a broken stretch as well as from a whole one, measured in photographs of the same second.
- The user sees a film before it lands.
