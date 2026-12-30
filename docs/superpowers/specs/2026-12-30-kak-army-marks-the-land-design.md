# The army marks the land

The user passed the play test of the new War Field on 2026-12-30 and asked what should come next to make the battlefield look and feel more
realistic. From four proposals (marks on the land, fire at night, weather, the field after the battle) they chose this one.

## Why

The land is real now, but a thousand men cross it and leave almost nothing behind. Wheat stands upright between their legs, the grass they fight
on stays green, arrows vanish when they land, and a marching host raises one small puff of dust for every squad.

## What the player sees

1. **Worn ground.** Grass goes in steps where feet pass: bent and paler, then thin with earth showing, then bare earth, then dark, cut-up mud where
   the lines fight. The marks follow what happened in this battle: the way the host came, where it stood, where it broke. They stay to the end.
2. **Wheat pressed flat.** Standing wheat goes down where men walk through it. It lies as flat straw first, and as chaff on bare earth where many
   passed. Wheat nobody touched still stands.
3. **Dust from feet.** Dust rises behind the men who walk, not from one spot for each squad. Dry earth gives much, grass little, mud, stone and the
   bridge none. Horses throw up more, and a charge most. It drifts with the wind, in the same drawn billows as the town's smoke and dust.
4. **Mud that flies.** Where men fight on mud, and where horses gallop, small dark clods jump up and fall back.
5. **Arrows left standing.** Some of the arrows that land stay in the ground, leaning the way they flew. Where feet pass over them they break and lie flat.
6. **Ruts.** The wheels of the ram, the catapults and the tower leave two lines in soft ground.
7. **Splashes in the river.** Most men cross by the stone bridge, but the outer men of a wide line wade beside it. Water jumps up round their legs,
   and rings spread from them. (The first version of this page said that nobody wades. That was wrong.)

## What does not change

- The rules of the battle: mud and wheat slow nobody, and arrows hit as before. Everything here is only drawn, and it takes nothing from the
  battle's random numbers, so recorded battles stay the same.
- The men stay easy to see. Dust is drawn on the ground, under every figure, so it can never cover a man. The men's contrast against the ground is
  measured as it was for the terrain, by day and by night, and may not fall.
- Pixels keep their size, and colours come from the field's own palettes. No pictures are bought.
- Sounds stay as they are.

## Ways to build it

- **A. The ground itself changes (chosen).** The game keeps a small map of the field that counts feet. The ground's shader reads it and picks the
  pixel: grass, bent grass, earth or mud. Marks have the ground's own pixels and ragged edges, everywhere on the field, at one extra texture read.
- **B. More stamps.** Today's way: dark dots are stamped along the road only. Cheap to write, but it looks like dots on top of the grass, wheat
  cannot lie down, and the stamps have a limit of 1600 places.
- **C. Paint the ground again during the battle.** The best detail, but each new painting of so large a picture makes the game stutter.

## How it works

- `WarTread` (new) holds the map, four spots to a ground unit over the whole field. It counts every living man, the drawn fighters and the ranks
  behind them alike, a part of them each frame, so that everyone is counted twice a second. A horse counts more than a man, an engine most, and
  men who fight on the spot count too. It replaces the trampling in `WarScars`; bodies, scorch, craters and crows stay there.
- The ground's shader knows from the field's own map what lies at a spot (grass, wheat, earth, stone, water), so stone and water never wear.
- `WarDust` takes its puffs from walking men, asks `WarTread` what is under them, and draws them with the town's sheet (`PuffArt`).
- `WarShots` already reports where every arrow lands. A new layer keeps the last 300 standing arrows and draws them in one call.
- `--tread=off` shows today's field, for comparing. It goes once the user has passed the play test.

## Speed

Measured like the terrain: the Capital's battle at level 7, whole length, new against old in turns, on a quiet machine. Limit: 10 % in the mean
and in the slowest 1 %, on the whole battle on screen. If it is over, the clods go first, then half of the dust.

## Checks

- Tests: who is counted, that stone, bridge and water never wear, that wheat only goes down where feet were, the limits on dust and arrows, and
  that a headless battle is the same with and without the marks.
- Photographs of the same battle at seconds 0, 60 and 170, by day and by night, before and after.
- The full suite and all references on GitHub before landing.

## Order of work

1. Worn ground and wheat. Pictures to the user, and a yes.
2. Dust, clods, splashes, arrows and ruts. Pictures to the user, and a yes.
3. Speed, full checks, landing, and a launcher for the play test.
