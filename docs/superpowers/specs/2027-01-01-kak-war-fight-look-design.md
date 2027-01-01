# The fight (battle visuals, round 3 of 6)

2027-01-01. Looks only. Approved by the user the same day, with a little blood.

## Why

The user wants the battle to look realistic, and chose for this round: better blows in place of today's flat white shapes, arrows in high arcs,
wounded men who limp or are carried, horses without riders.

Today a struck man turns flat white for 0.08 s, in the same moment in which the blade only begins to rise. An arrow is a straight thin line that
lives for 0.25 s. A man is whole until he is dead, and then he lies still. A horse always dies with its rider.

## Goals

1. One sees who strikes, where the blow lands and what it hits.
2. An arrow can be followed with the eye from the bow to where it comes down.
3. The field behind the front tells what the fight costs.
4. Nothing of it changes the battle.

## Not in this round

The rules: who is hit, when, and for how much; how far men shoot; how many fall. New sounds. Burning arrows (round 4). Townspeople who carry water,
stones and arrows (round 5). Powers keep their own flashes.

It would be a failure if a battle ran differently, if the ground before our line could no longer be read for dust and sparks, or if someone took a
stretcher or a loose horse for something he must act on.

## Approaches

- **A. Today's figures, with new moves made from their own frames by the project's own makers, and one layer that draws what is only for show
  (chosen).** No credits. The horse without a rider is the rider's own gallop with the rider taken off.
- B. New moves and a new horse from PixelLab. Costs credits, and proportions differ from the figures we have.
- C. Everything as particles over today's figures. Cheapest, but men would still stand like posts while they are struck.

## What one sees

**Blows, on the War Field only**
- The blade leaves a short streak, a spear a quick thrust line.
- The sparks come when the blade is down, about 0.2 s after today's.
- He who is struck lifts his shield or holds his spear across, is thrown back two or three pixels and comes back; a faint light on him for an
  instant in place of the flat white.
- Steel on steel gives sparks, a shield or a shaft gives splinters, feet that slide give dust. In mud, clods.
- Riders who ride into a line throw up earth, and the men they hit fall away from them.

**Arrows and bolts**
- A drawn arrow with a head and feathers flies in an arc, points the way it flies, and has a small shadow on the ground. Bolts fly flatter and
  faster. Archers on the wall shoot down in a lower arc.
- The arrow leaves the bow earlier than today, so that it comes down exactly when today's blow falls. The man draws his bow before it leaves. When
  there is no time for it (the first shot of a fight), the arc is low and quick.
- When the man it was meant for is gone before it comes down, it goes into the ground.

**The wounded**
- A man with half his health or less limps when he walks. His pace stays what it was.
- About one in four of the fallen moves for a few seconds: he lifts himself on his arms and sinks back.
- Two helpers with a stretcher walk out behind the line, lay a man on it and carry him home: townspeople to our gate, servants to Halcyon's camp. At
  most two stretchers a side. They go only where nobody fights, and turn back when a fight comes near. They take only bodies that the town's
  ledger of the dead has let go of, so the powers that raise the dead lose none.

**Horses without riders**
- When a rider falls, about every second horse lives: the rider falls alone, and his horse turns away, runs off and leaves the field by the
  nearest free edge. It may stop on the way with its head down, and runs on when men come near.
- It harms nobody and is in nobody's way.

**Blood**: a little, on the Crusade's field alone (the user's choice): a few dark red spots on the cloth of a man with half his health or less, and
under the fallen. Nothing sprays, nothing runs, and the powers and the town stay without blood.

## How it holds together

- What is only for show reads the battle and is read by nothing in it, and takes nothing from the battle's dice.
- The moves are packed in the sheets that exist, so a squad stays one batch.
- The switch `--men=old` goes, as the men have passed their play test. `--fight=old` shows today's fight until this round has passed its own.

## Limits

- The frame time over the whole Capital battle at most 1 % above today's. About 3 % of the 10 % the user allows is left for rounds 3 to 6. If it
  costs more, something drawn today is made cheaper first.
- At most 40 MB more video memory.

## Proof

- A scripted battle gives the same fingerprint with the new fight and the old; all crusade references and the 258 battles as before.
- Tests: an arrow comes down in the frame in which its blow falls; a struck man is never flat white on the War Field, and still is in the town; a
  limping man covers the same ground in the same time; stretchers and horses are in no list the battle reads, and take no remain of the ledger.
- The user sees a film before it lands.
