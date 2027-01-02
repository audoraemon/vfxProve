# The night (battle visuals, round 4 of 6)

2027-01-02. Looks only. Approved by the user the same day, with many torches (1 man in 10).

## Why

The user wants the battle to look realistic, and chose for this round: torchbearers in both armies, warm light, burning arrows.

Today a night battle is the day's battle in blue and grey. Nobody in two armies carries a light. Six torch posts, the camp's fires, the bridge and the
wall give the only warm spots, and the fight itself lies in the dark between them.

## Goals

1. One sees by night that an army comes: a line of lights on the road before one sees the men.
2. The fight has light of its own, and the men near a torch are easier to tell apart than today.
3. Nothing of it changes the battle, and a day battle looks as it does now.

## Not in this round

Light that helps or hinders anybody in the battle: who sees whom, who is hit. Things set on fire by an arrow: that stays the work of the archers' volley at
a pot of oil. Halcyon's camp at work (round 5). Rain and fog (round 6). New sounds. The towns' nights.

It would be a failure if a player took a burning arrow for a power or for the volley at the oil, if the torches hid the marks on the ground, or if the field
became so bright that the night is gone.

## Approaches

- **A. Torches in the men's hands, their light painted into the light map that the towns' lamps use (chosen).** The night picture already multiplies the world
  by that map, so ground, men, walls and engines turn warm together. Tried in the real game for the photographs (night_try.png). No credits.
- B. Every torch a light of LightField, as the torch posts are. Each block of men under a moving light is drawn anew all the time, and the ranks take their
  places anew under such a light, which changes the battle. Dropped.
- C. New figures with torches from PixelLab. Costs credits, and every pose of every man would be needed again. Dropped.

## What one sees

**Torchbearers**
- In both armies a man here and there carries a burning torch in his free hand: on the march, in the line, in the fight: about 1 man in 10 (the user's
  choice; 1 in 26 was the other). Our militia has its share, the crews of the engines and the riders too.
- He holds it up beside his head; the flame stands higher than the heads round him and leans back when he walks.
- When he falls, the torch falls beside him, burns on the ground for some seconds and goes out. In the river it goes out at once.
- Helpers with a stretcher have a small lantern on it.

**Warm light**
- Round each torch the ground and the men are warm and clear; between the torches the night stays blue and dark. The light goes with the man.
- A burning engine, its wreck and ground that burns from a power light what is round them in the same way.
- Toward dawn all of it pales with the sky, as the fires do today.
- Where a dark power of Veil puts out the lights, the torches go out too, and burn again when it ends.
- The field's fires (posts, camp, wall, bridge, farms) are drawn anew, in pictures made once. Today each is put together from little boxes 15 times a second.

**Burning arrows, by night only**
- About every third arrow from our wall and from Halcyon's archers burns: a small flame at its head, two or three sparks behind it, a weak light on the ground
  under it. Bolts never burn.
- Bowls of fire stand between the archers on the wall walk.
- One that misses stands in the ground and burns for about four seconds, then smokes. One that hits goes out. In the wood of an engine or a stake it burns as
  long and leaves it whole.
- The volley at a pot of oil stays what it is, larger and with its long trail, so that the two are not confused.

**What is too bright today**
- The old puffs of dust show as light discs, and the gold of banners, of the flags' knobs and of flowers shines as if it were fire. They take the night's light
  as everything else does.

## How it holds together

- Who carries a torch comes from the man's own number, so it is the same man in the ranks, in the fight and when he falls, and it takes nothing from the
  battle's dice. No rule reads it.
- The flames, the falling torches and the light are one batch each; the card moves them, and the places are told to it once a block, not once a man.
- `--night=old` shows today's night until the play test has passed. `--fight=old` goes as soon as round 3 has passed its own.

## Limits

- The frame time over the whole Capital battle by night at most 1 % above today's, by day not above it. To pay for the torches the fires are made cheaper
  first: today they take about 1.1 ms of each redraw, about 1.7 % of the whole frame time (measured 2027-01-02, 33 fires).
- At most 20 MB more video memory.

## Proof

- A scripted battle gives the same fingerprint with the new night and the old; all crusade references and the 258 battles as before.
- Tests: the same man carries his torch in the ranks, in the fight and when he falls; no light of the round is in LightField; no arrow burns by day; a
  burning arrow sets nothing on fire; a dark power puts the torches inside it out.
- Men stand out from the ground at night at least as well as today, measured in photographs of the same second. The white army and the brown one stay as easy
  to tell apart beside a torch as away from it: in the first try the white men near one turned brownish.
- The user sees a film before it lands.

## Decided while it was built

Each of these can be turned back in one place.

- The torches' light is softer than in the first try (0.34 and 0.18 of a lamp's instead of 0.42 and 0.34), and by night on this field white cloth in firelight
  is a little brighter (`WarNight.KNEE`), so that the white army does not turn brown.
- Gold is dulled to seven tenths (`WarNight.DULL`), not taken away.
- Six bowls of fire stand on the wall, every other gap between the archers' places.
- In Veil's dusk no torch burns at all, and in Evernight none on the whole field. A torch does not go out where only a fire of the field's own is out.
- A man who is thrown to the ground or into the air loses his torch for good.
- At the win our men keep their torches, and every other bearer of those who flee throws his down.
- A burning arrow in the wood of an engine goes with the engine.
- The smoke of the burning farm and of the engines' wrecks is drawn in the game's round puffs instead of see-through boxes, by day too.

The user approved the film on 2027-01-02.

## What it costs

Measured in one battle of the Capital at level 7, in which the whole night is switched off and on every 14 frames (221 rounds): 0.11 ms of 12.2 ms a frame, 0.9 % (give
or take 0.2). The first build cost 3.4 %, all of it script and none of it light. What took it down, for whoever adds something like it:

- A MultiMesh's slots are written into one array that goes over once a frame (`WarTorches._buf`); one engine call a slot costs nine times as much.
- Where a bearer is, is looked at every frame; which way he faces and whether he still stands, every twelfth (`LOOK_EVERY`); a man's place in his block, every third.
- A block says when it goes on (`layer_moved()`), and a squad when someone in it was dressed anew (`WarSquad.looks_new`): nothing is searched for.
- Whole battles one after the other, with and without the night, scatter by more than the 1 % that was to be judged. Switching within one battle does not.
