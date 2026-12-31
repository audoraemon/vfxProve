# The men, not all alike (battle visuals, round 2 of 6)

2026-12-31. Looks only.

## Why

The user wants the battle to look realistic, and chose for this round: different helmets, shields, cloth and height; men who shift their feet,
look round and lift their spears; shields that go up when arrows fall.

Today every man of a kind is the same picture, and all that moves in a block that stands is its breath: the upper body sinks by one pixel and rises.

## Goals

1. In a block of 20 no two neighbours look the same.
2. One still tells at once whose man it is and of what kind.
3. A block that stands looks alive, and never in step.
4. When arrows or bolts fall, the men near them cover themselves, and one sees why.

## Not in this round

The rules of the battle: health, blows, how many men an arrow fells (a raised shield protects nobody more than today). Riders, the knight, the
Champion, the priests, the standard bearer and the Prophet keep their pictures. New sounds. Rounds 3 to 6.

It would be a failure if a side were harder to tell from the other, if a man changed his helmet when he steps out of the ranks, falls in again or
dies, or if the battle ran differently.

## Approaches

- **A. New pictures made from today's by the project's own maker, all in one sheet (chosen).** A look is a head, a shield, a cloth and a height put
  on every frame a soldier has. A man is still one piece to draw, so the looks cost next to no time. No credits.
- B. Helmets and shields drawn over each man in the game. Any mix is possible, but each man is two or three pieces to draw instead of one.
- C. New figures from PixelLab. Costs credits, and every figure comes back with other proportions and other moves.

## What one sees

- **Halcyon stays white and gold.** Footmen: round helm, kettle hat, pointed helm with a nose guard, great helm, mail hood; shields white with
  the gold cross, gold with the white cross, quartered, plain steel, scratched; surcoats white, cream, grey, muddy at the hem.
- **Ours stay brown with the god's colour.** Spearmen: felt hat, cap, hood, iron cap, bare head with a band in the god's colour; coats tan, brown,
  grey, pale. No coat comes near a god's colour, or the sash is lost.
- Eight to ten looks for the footmen and the spearmen, four or so for pikemen, crossbowmen, flagellants, our archers, brawlers and veterans. Each
  kind keeps its own weapon and outline.
- **Height:** some men one pixel taller, some one shorter (about 5 %).
- **Standing men** mostly stand and breathe, as today; now and then one looks round, shifts his feet, lifts his spear or settles his shield.
- **Under arrows:** within about 1.5 units of where one falls, men with shields hold them over the head for about a second and a half, standing or
  marching; men without duck. Nobody who is fighting does it.
- The dead, the engines' crews and the men who run at the end keep their looks.

## How it holds together

- Each man has a look of his own from the start of the battle to his end, as a rank, as a fighter and as a body on the ground. It is kept beside
  his health and his step, is read by nothing but the drawing, and takes nothing from the battle's dice.
- The looks are packed in one sheet for all foot soldiers, only with the moves they have, so a squad stays one batch.
- `--men=old` shows today's men until the play test has passed. `--engines=old` goes: that play test has passed.

## Limits

- Frame time over the whole Capital battle at most 3 % above today's, as the engines have used half of the 10 % the user allows.
- Each side's mean brightness and its contrast against the ground stay within 5 % of today's.
- At most 100 MB more video memory.

## Proof

- A scripted battle gives the same fingerprint with the new men and the old; all crusade references and the 258 battles as before.
- Tests: a man's look is the same as rank, fighter and body; no two neighbours in a fresh block share one; every frame of every look keeps its
  feet, its weapon and its outline; a stray arrow raises only the shields near it.
- The user sees a film before it lands.
