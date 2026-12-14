# KAK Crusade War: troop roster (draft, 2026-12-14)

Source: the user's Discord #ideas post "Crusade War - Halcyon strikes back" (1581901506842726450) and the decisions of
2026-12-14 (loss drops the town to 50%; our army is a believer militia; a crusade recurs every N nights while a town holds
90%+; troops fight alone and the god only casts). The roster covers a field battle: line infantry, anti-charge, ranged,
shock cavalry, support casters, morale carriers, siege, a champion, and the god-made units (raised dead, turned squads).

Every unit is a 16 px chibi figure on the people's 24 x 24 canvas (PixelLab standard mode, low top-down, medium shading,
single black outline), the same look as the town's guard. Units move in squads of 8-12; the battle runs about 150-200
figures in all. Halcyon reads white and gold; our host reads in plain peasant browns with a coloured armband and banner that
the game tints to the god's colour (one sprite set serves all six gods).

## Halcyon's crusade (enemy, about 3 x our number)

| # | Unit | Role on the field | Look (PixelLab prompt core) | Clips |
|---|---|---|---|---|
| H1 | Crusader Footman | Line infantry; the bulk of every wave | white tabard with a gold sun, chainmail, kettle helm, sword and kite shield | idle, walk, strike, death |
| H2 | Pikeman | Anti-charge wall; slow; holds bridges and fords | padded gambeson, white sash, long pike held upright | idle, walk, thrust, death |
| H3 | Crossbowman | Ranged; shoots from behind the line, weak in melee | white hood, leather jerkin, heavy crossbow | idle, walk, shoot, death |
| H4 | Holy Knight (mounted) | Shock cavalry; charges a flank, breaks militia | armoured knight on a white barded horse, lance, sun banner | idle, gallop, charge, death |
| H5 | Flagellant Zealot | Fast fanatics; fearless (ignore morale), no armour | ragged white robe, bare arms, flail, rope belt | idle, run, flail, death |
| H6 | War Priest | Raises Sanctified Ground (a zone where god powers fizzle) and heals; the god's priority target | white and gold vestments, tall mitre, censer on a chain | idle, walk, chant, death |
| H7 | Standard Bearer | Morale aura for nearby squads; his fall drops crusade morale | white surcoat, tall gold sun banner on a pole | idle, walk, death |
| H8 | Battering Ram (+ 4 crew) | Siege; walks the road to our gate; lose if it breaks the gate | roofed wooden ram on wheels, white cloth roof with a sun (object, one facing) | roll, hit, wrecked |
| H9 | Crusade Champion | Boss; one per battle; killing him costs Halcyon 40 spirit | tall paladin in gilded plate, white cape, greatsword, glowing halo (32 px) | idle, walk, cleave, death |

## Our Faithful Host (believer militia, size from believers)

| # | Unit | Role on the field | Look | Clips |
|---|---|---|---|---|
| F1 | Militia Spearman | Our line; holds the road and the gate | farmer in a brown tunic, padded cap, long spear, god armband | idle, walk, thrust, death |
| F2 | Militia Archer | Ranged; shoots from the wall and the hill | hooded hunter, short bow, quiver, god armband | idle, walk, shoot, death |
| F3 | Zealot Brawler | Fast shock troops; brave, light | believer in a rough smock, two hatchets, god-coloured sash | idle, run, chop, death |
| F4 | Shieldwall Veteran | Heavy line; earned by winning crusades (veterans) | old soldier in battered mail, big round shield, short sword, god tabard | idle, walk, strike, death |
| F5 | Prophet (our standard) | Morale aura; his fall drops our morale | robed believer carrying the god's tall banner | idle, walk, death |

## God-made units (no new art)

- **Raised dead** (Death): any fallen figure gets up with a ghost tint and fights for us.
- **Turned squads** (Dominion): an enemy squad swaps to our side; its sprites keep their art, get our tint and armband glow.
- **Fear-broken** (Veil and others): any unit routs (runs back to its camp edge) and leaves the field.

## Clip budget

Two drawn diagonals per clip (south-east, north-east), mirrored for the other two, as the people atlas does. At 1
generation per direction a design costs about 1 (character) + 4 clips x 2 = 9 generations; 13 humanoids about 120, the
mounted knight (pro mode with a horse) and the ram (object) about 40 more. Balance on 2026-12-14: 2163 generations.
