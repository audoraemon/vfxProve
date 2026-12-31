# Larger, detailed siege engines (battle visuals, round 1 of 6)

2026-12-31. Looks only.

## Why

The user: the ram and the catapult are "too small and lack of detail. I want it to be more realistic and larger." Of the sizes shown beside the
men the user chose twice today's size, for the ram, the catapult and the siege tower, and asked for new stakes and barricades in the same round.

Today the ram is about 36 x 33 px and as long as two men; the tower is 51 px high, under the top of the wall it climbs (58 px).

## Goals

1. Next to the men and the wall each engine has its real size: ram 7 m long, catapult 5.4 m, tower 9.6 m high, for a man of 1.75 m (15 px).
2. At the closest zoom one can name its parts: beams, stays, axles, iron-rimmed wheels, the log on its ropes, the skein, the windlass, hides,
   the drawbridge, the fighting top.
3. Every part that moves today moves as well as today or better; nothing slides or turns about a wrong point.
4. Stakes and barricades look as sharp as the men beside them.

## Not in this round

The rules of the battle: speed, blows, ranges, where the engines stop, how many men make a crew. New sounds. Rounds 2 to 6.

It would be a failure if the men were harder to see or to pick, if an engine stood in the gate or the wall, or if men flickered in front of and
behind an engine.

## Approaches

- **A. The project's own maker (chosen).** Engines are modelled from solids in metres and drawn in the game's angle with the same sun, colours
  and outline as the stone landmarks. Both directions, every wheel step, every angle of the arm and the wrecks come from one model, so they always
  fit together. No credits. The user has seen the first drawings.
- B. PixelLab. Costs credits, small objects come out coarse (today's engines), and the moving parts must be cut out of a flat picture.
- C. Pictures painted by ChatGPT and converted. Rich, but each direction and state is a new painting that does not match the last.

## What one sees

- **Ram:** a gabled roof of planks under wet hides, Halcyon's cloth over the ridge, six wheels, the iron-headed log on four ropes that swings
  back and strikes.
- **Catapult:** a heavy frame on four wheels, uprights with a padded bar, the skein, the windlass with its bars, an arm drawn at every step of the
  winding, the stone in its cup.
- **Siege tower:** three floors on four great wheels, planks and hides, slits, Halcyon's cloth, a flag; the drawbridge falls onto the wall's
  battlements; two archers on the top (drawn only).
- **Crews:** today's crew at the ropes and the wheels, and up to six more men pushing who are only drawn: they stand for the crew, so they go as
  its men fall.
- **Arrows** that land where an engine stands stick in its wood, at most 14 on each, and ride along.
- **Wrecked:** it burns with real flames and smoke for some seconds, falls in on itself and stays as a large charred wreck until the end. Nobody
  is stopped by it.
- **Stakes and barricades:** rows of sharpened trunks lashed to a rail, and a barricade of trunks, a cart's wheel and earth; each half built,
  whole and broken. Same places and same size on the ground.

## How it holds together

- The ram's iron head meets the gate at the same second and place as today: the drawing is anchored near its front, so the added length lies
  behind. The tower's drawbridge ends on the walk where its men step off today; the catapult's stone leaves the cup at the new height.
- The crews are drawn further out, or they would stand in the wheels. Their places in the rules stay the old ones: only the drawing moves
  (Person.come_from), so a battle with the new engines is the same to the last man's place as with the old.
- A squad is drawn in one batch. Whoever of it passes a large engine on its other side is drawn apart (WarRankLayer.Aside), or he would walk
  over its roof.
- A long engine is drawn in slices, each sorted among the men by its own place on the ground.
- An engine still fits its lane (3.2 units) and the bridge (4.6 units): the widest is about 1.4 units.
- Shadows, hit flashes, ice and the light of fires follow the new outline.
- `--engines=old` shows today's engines until the play test has passed.

## Limits

- Frame time over the whole Capital battle at most 10 % above today's (average and slowest 1 %).
- The men's contrast against the ground does not fall.
- No new picture larger than 2048 px; the engines' sheets together under 3 MB of video memory.

## Proof

- Tests: the sheets and their table agree; the head, cup and drawbridge points lie where the rules need them; no crew place lies inside an engine's
  outline; slices sort right for a man on each side; wrecks block nobody.
- The full suite and all references on GitHub, the crusade gate's 258 battles, the speed pairs by day and night.
- On/off pictures of the same second for everything shown to the user, and a film of each engine moving before anything lands.

## Order

1. The maker and the three engines' sheets, looked at from both sides. 2. The ram in the game. 3. The catapult. 4. The tower. 5. Crews, arrows,
fire and wrecks. 6. Stakes and barricades. The user sees a film after step 4 and again before landing.
